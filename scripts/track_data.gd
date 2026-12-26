class_name TrackData
extends RefCounted

## Deterministic closed-loop Hakone-Fuji Mountain Touge spline (~2.25 km).
## Shared mathematically by 3D road mesh, collision, guardrails, powerlines,
## terrain blending, tree exclusion, drift zones, and Forza-style HUD minimap.

const ROAD_WIDTH := 12.8
const ROAD_HALF_WIDTH := 6.4
const SAMPLES_PER_SEGMENT := 28

# Dense precomputed centerline samples
var points: PackedVector3Array = PackedVector3Array()
var tangents: PackedVector3Array = PackedVector3Array()
var rights: PackedVector3Array = PackedVector3Array()
var ups: PackedVector3Array = PackedVector3Array()
var distances: PackedFloat32Array = PackedFloat32Array()
var curvatures: PackedFloat32Array = PackedFloat32Array() # signed: >0 right turn, <0 left turn
var banks: PackedFloat32Array = PackedFloat32Array()      # radians
var total_length: float = 0.0

# 19 evenly-spaced scenic Japanese touge waypoints forming a flowing closed mountain loop.
# Index 0 is the iconic Forza Horizon Japan spawn overlooking Mount Fuji & Lake Ashi!
const WAYPOINTS: Array[Vector3] = [
	Vector3(   0.0, 52.0,    0.0),  # 0  Spawn: Fuji Panorama Sweeper
	Vector3(  28.0, 47.0,  -98.0),  # 1  Downhill right sweeper (Fuji left!)
	Vector3( 108.0, 42.0, -172.0),  # 2  Fuji & Viaduct panoramic apex
	Vector3( 218.0, 38.0, -206.0),  # 3  Fast panoramic crest exit
	Vector3( 332.0, 35.0, -184.0),  # 4  Braking zone into Sakura S-Curves
	Vector3( 424.0, 31.0, -112.0),  # 5  Sakura Avenue right sweeper
	Vector3( 454.0, 28.0,   -5.0),  # 6  Sakura Avenue left transition
	Vector3( 538.0, 25.0,   82.0),  # 7  Cedar Ridge hairpin entry
	Vector3( 555.0, 22.0,  192.0),  # 8  Cedar Hairpin wide drift apex
	Vector3( 454.0, 20.0,  254.0),  # 9  Hairpin exit chaining left
	Vector3( 348.0, 19.0,  204.0),  # 10 Maple Switchback left apex
	Vector3( 272.0, 18.0,  298.0),  # 11 Valley run descent
	Vector3( 212.0, 18.0,  405.0),  # 12 Lakeside Hairpin wide bend
	Vector3(  98.0, 21.0,  432.0),  # 13 Shinto Torii Gate vista straight
	Vector3( -18.0, 27.0,  388.0),  # 14 High-speed uphill drift entry
	Vector3(-118.0, 35.0,  318.0),  # 15 Misty Cedar climb S-bend
	Vector3(-158.0, 44.0,  228.0),  # 16 Summit Hairpin wide uphill turn
	Vector3(-108.0, 50.0,  132.0),  # 17 Hakone West Ridge climb
	Vector3( -28.0, 54.0,   86.0),  # 18 Ridge overlook linking to Fuji Sweeper
]

const SECTOR_NAMES: Array[String] = [
	"FUJI PANORAMA SWEEPER",
	"SAKURA AVENUE S-BENDS",
	"CEDAR RIDGE HAIRPINS",
	"TORII LAKESIDE STRAIGHT",
	"HAKONE SUMMIT CLIMB",
]


func _init() -> void:
	_build_spline()


func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _build_spline() -> void:
	var n := WAYPOINTS.size()
	points.clear()
	for i in range(n):
		var p0 := WAYPOINTS[(i - 1 + n) % n]
		var p1 := WAYPOINTS[i]
		var p2 := WAYPOINTS[(i + 1) % n]
		var p3 := WAYPOINTS[(i + 2) % n]
		for s in range(SAMPLES_PER_SEGMENT):
			var t := float(s) / float(SAMPLES_PER_SEGMENT)
			points.append(_catmull_rom(p0, p1, p2, p3, t))

	var count := points.size()
	tangents.resize(count)
	rights.resize(count)
	ups.resize(count)
	distances.resize(count)
	curvatures.resize(count)
	banks.resize(count)

	# Compute cumulative arc-length distances & tangents
	var acc := 0.0
	for i in range(count):
		distances[i] = acc
		var p_prev := points[(i - 1 + count) % count]
		var p_next := points[(i + 1) % count]
		var tang := (p_next - p_prev).normalized()
		tangents[i] = tang
		acc += points[i].distance_to(p_next)
	total_length = acc

	# Compute signed horizontal curvature (positive = turning right, negative = turning left)
	var raw_curv := PackedFloat32Array()
	raw_curv.resize(count)
	for i in range(count):
		var t_prev := tangents[(i - 3 + count) % count]
		var t_next := tangents[(i + 3) % count]
		var v1 := Vector2(t_prev.x, t_prev.z).normalized()
		var v2 := Vector2(t_next.x, t_next.z).normalized()
		var cross_y := v1.x * v2.y - v1.y * v2.x # positive = turning right in XZ (+X right, -Z forward!)
		var ds := maxf(points[(i - 3 + count) % count].distance_to(points[(i + 3) % count]), 1.0)
		raw_curv[i] = cross_y / ds

	# Smooth curvature across neighbor window for silky banking & paint zone transitions
	for i in range(count):
		var sum := 0.0
		for k in range(-5, 6):
			sum += raw_curv[(i + k + count) % count]
		var c_smooth := sum / 11.0
		curvatures[i] = c_smooth
		# Subtle realistic touge banking (max ~5.2 degrees into corners)
		var bank := clampf(c_smooth * 5.8, -0.092, 0.092)
		banks[i] = bank

		var tang := tangents[i]
		var flat_right := tang.cross(Vector3.UP).normalized()
		var flat_up := flat_right.cross(tang).normalized()
		# Rotate right/up smoothly around forward tangent by bank angle
		# Positive curvature = right turn -> tilt left edge slightly up, right edge slightly down!
		var banked_up := (flat_up * cos(bank) + flat_right * sin(bank)).normalized()
		var banked_right := tang.cross(banked_up).normalized()
		ups[i] = banked_up
		rights[i] = banked_right


func get_sample_count() -> int:
	return points.size()


func get_spawn_transform() -> Transform3D:
	# Spawn right at index 2 (Fuji Panorama Sweeper) facing forward (-Z), wheels planted on asphalt!
	var idx := 2
	var p := points[idx]
	var tang := tangents[idx]
	var up := ups[idx]
	var right := tang.cross(up).normalized()
	up = right.cross(tang).normalized()
	# Godot forward is -Z, so basis.z = -tang
	var b := Basis(right, up, -tang).orthonormalized()
	return Transform3D(b, p + up * 0.08 - right * 1.4)


func get_nearest_index(world_pos: Vector3) -> int:
	var best_i := 0
	var best_d2 := INF
	for i in range(points.size()):
		var p := points[i]
		var dx := world_pos.x - p.x
		var dz := world_pos.z - p.z
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best_i = i
	return best_i


func get_transform_at_index(idx: int, lateral_offset: float = 0.0, height_offset: float = 0.10) -> Transform3D:
	var i := ((idx % points.size()) + points.size()) % points.size()
	var p := points[i]
	var tang := tangents[i]
	var up := ups[i]
	var right := rights[i]
	var b := Basis(right, up, -tang).orthonormalized()
	return Transform3D(b, p + right * lateral_offset + up * height_offset)


func get_sector_name(idx: int) -> String:
	var frac := float(idx) / float(maxi(points.size(), 1))
	var s_idx := clampi(int(frac * SECTOR_NAMES.size()), 0, SECTOR_NAMES.size() - 1)
	return SECTOR_NAMES[s_idx]


func get_distance_at_index(idx: int) -> float:
	if distances.is_empty():
		return 0.0
	var i := ((idx % distances.size()) + distances.size()) % distances.size()
	return distances[i]

class_name CarAudioController
extends Node

## Dynamic JDM Inline-6 Twin-Turbo Audio Engine
## Blends seamless looping engine layers by RPM & load, layers turbo spool whine,
## plays authentic 'stutututu' BOV flutter on boost lift-off, overrun exhaust pops,
## slip-dependent tire screech, aerodynamic mountain wind rush, and guardrail thuds!

var car: DriftCarPhysics

var _eng_low: AudioStreamPlayer
var _eng_high: AudioStreamPlayer
var _turbo_player: AudioStreamPlayer
var _tire_player: AudioStreamPlayer
var _wind_player: AudioStreamPlayer
var _bov_player: AudioStreamPlayer
var _pop_player: AudioStreamPlayer
var _impact_player: AudioStreamPlayer

var _smooth_slip_audio: float = 0.0
var muted: bool = false


func attach_to_car(target_car: DriftCarPhysics) -> void:
	car = target_car
	_eng_low = _make_loop_player("res://assets/audio/engine_low.wav", -14.0)
	_eng_high = _make_loop_player("res://assets/audio/engine_high.wav", -40.0)
	_turbo_player = _make_loop_player("res://assets/audio/turbo_whine.wav", -50.0)
	_tire_player = _make_loop_player("res://assets/audio/tire_screech.wav", -55.0)
	_wind_player = _make_loop_player("res://assets/audio/wind_rush.wav", -55.0)

	_bov_player = _make_oneshot_player("res://assets/audio/bov_flutter.wav", -8.0)
	_pop_player = _make_oneshot_player("res://assets/audio/exhaust_pop.wav", -6.0)
	_impact_player = _make_oneshot_player("res://assets/audio/impact_thud.wav", -6.0)

	car.bov_flutter_triggered.connect(_on_bov_flutter)
	car.exhaust_pop_triggered.connect(_on_exhaust_pop)
	car.guardrail_impact.connect(_on_guardrail_impact)


func _exit_tree() -> void:
	for pl: AudioStreamPlayer in [_eng_low, _eng_high, _turbo_player, _tire_player, _wind_player]:
		if is_instance_valid(pl):
			pl.stop()


func _make_loop_player(path: String, init_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var res := load(path)
	if res is AudioStreamWAV:
		var wav := res.duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		p.stream = wav
	else:
		p.stream = res
	p.volume_db = init_db
	add_child(p)
	p.play()
	return p


func _make_oneshot_player(path: String, vol_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = vol_db
	add_child(p)
	return p


func _on_bov_flutter(boost_bar: float) -> void:
	if muted or not is_instance_valid(_bov_player):
		return
	_bov_player.pitch_scale = randf_range(0.94, 1.08) + boost_bar * 0.06
	_bov_player.volume_db = lerpf(-15.0, -5.5, clampf(boost_bar / 1.4, 0.0, 1.0))
	_bov_player.play()


func _on_exhaust_pop(intensity: float) -> void:
	if muted or not is_instance_valid(_pop_player):
		return
	_pop_player.pitch_scale = randf_range(0.88, 1.15)
	_pop_player.volume_db = lerpf(-13.0, -4.5, clampf(intensity, 0.0, 1.0))
	_pop_player.play()


func _on_guardrail_impact(strength: float) -> void:
	if muted or not is_instance_valid(_impact_player):
		return
	_impact_player.pitch_scale = randf_range(0.90, 1.12)
	_impact_player.volume_db = lerpf(-16.0, -4.0, clampf(strength, 0.0, 1.0))
	_impact_player.play()


func _process(delta: float) -> void:
	if car == null or not is_instance_valid(car):
		return
	if muted:
		for pl in [_eng_low, _eng_high, _turbo_player, _tire_player, _wind_player]:
			pl.volume_db = -80.0
		return

	var rpm := car.engine_rpm
	var rpm_norm := clampf((rpm - 900.0) / 7500.0, 0.0, 1.0)
	var load_amt := clampf(car.input_throttle * 0.75 + car.turbo_boost * 0.25, 0.0, 1.0)

	# Crossfade low-RPM rumble (ref 2000 RPM) -> screaming high-RPM inline-6 wail (ref 6000 RPM)
	var low_weight := clampf(1.0 - smoothstep(0.28, 0.72, rpm_norm), 0.0, 1.0)
	var high_weight := clampf(smoothstep(0.20, 0.70, rpm_norm), 0.0, 1.0)

	_eng_low.pitch_scale = clampf(rpm / 2000.0, 0.45, 2.35)
	_eng_low.volume_db = linear_to_db(maxf(0.001, low_weight * (0.26 + 0.30 * load_amt)))

	_eng_high.pitch_scale = clampf(rpm / 6000.0, 0.42, 1.52)
	_eng_high.volume_db = linear_to_db(maxf(0.001, high_weight * (0.24 + 0.38 * load_amt)))

	# Twin-turbo spool whine rises with boost pressure
	var boost_n := clampf(car.turbo_boost / 1.45, 0.0, 1.0)
	_turbo_player.pitch_scale = lerpf(0.72, 1.48, boost_n)
	_turbo_player.volume_db = linear_to_db(maxf(0.0005, boost_n * boost_n * 0.28))

	# Multi-band asphalt tire screech modulated smoothly by rear/front slip intensity!
	var max_smk := maxf(car.wheel_smoke_level[2], car.wheel_smoke_level[3])
	var front_smk := maxf(car.wheel_smoke_level[0], car.wheel_smoke_level[1]) * 0.65
	var target_tire := clampf(maxf(max_smk, front_smk), 0.0, 1.0)
	if car.speed_kmh < 12.0:
		target_tire *= car.speed_kmh / 12.0
	_smooth_slip_audio = lerpf(_smooth_slip_audio, target_tire, delta * 12.0)
	_tire_player.pitch_scale = lerpf(0.84, 1.18, clampf(car.speed_kmh / 150.0, 0.0, 1.0)) + _smooth_slip_audio * 0.08
	_tire_player.volume_db = linear_to_db(maxf(0.0004, _smooth_slip_audio * 0.42))

	# Mountain aerodynamic wind rush above 55 km/h
	var wind_n := clampf((car.speed_kmh - 55.0) / 160.0, 0.0, 1.0)
	_wind_player.pitch_scale = lerpf(0.80, 1.35, wind_n)
	_wind_player.volume_db = linear_to_db(maxf(0.0004, wind_n * wind_n * 0.24))

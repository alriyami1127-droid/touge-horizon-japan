class_name DriftScoringSystem
extends Node

## Authentic Forza Horizon-style Drift Skill Chain, Combo Multiplier, Callouts & Lap Tracker

var car: DriftCarPhysics
var track: TrackData

var total_score: int = 0
var best_chain: int = 0
var current_chain_points: float = 0.0
var multiplier: float = 1.0
var chain_active: bool = false
var chain_grace_timer: float = 0.0

var active_callout: String = ""
var callout_timer: float = 0.0
var banked_flash_text: String = ""
var banked_flash_timer: float = 0.0
var chain_broken_timer: float = 0.0

var current_sector: String = "FUJI PANORAMA SWEEPER"
var lap_count: int = 1
var lap_time: float = 0.0
var best_lap_time: float = 0.0
var _last_track_idx: int = 0
var _max_progress_idx: int = 0
var _prev_drift_sign: float = 0.0
var _last_callout_tier: int = 0


func setup(target_car: DriftCarPhysics, track_data: TrackData) -> void:
	car = target_car
	track = track_data
	car.guardrail_impact.connect(_on_impact)


func _on_impact(strength: float) -> void:
	if chain_active and strength > 0.48 and current_chain_points > 250.0:
		# Heavy guardrail slam breaks active drift skill chain (classic Forza thrill!)
		current_chain_points = 0.0
		multiplier = 1.0
		chain_active = false
		chain_grace_timer = 0.0
		active_callout = "GUARDRAIL HIT — CHAIN LOST"
		callout_timer = 1.8
		chain_broken_timer = 1.2


func _physics_process(delta: float) -> void:
	if car == null or track == null:
		return

	lap_time += delta
	callout_timer = maxf(0.0, callout_timer - delta)
	banked_flash_timer = maxf(0.0, banked_flash_timer - delta)
	chain_broken_timer = maxf(0.0, chain_broken_timer - delta)

	# Track sector & lap completion tracking
	var n := track.get_sample_count()
	var idx := track.get_nearest_index(car.global_position)
	current_sector = track.get_sector_name(idx)
	if idx > _max_progress_idx and idx - _max_progress_idx < n / 3:
		_max_progress_idx = idx
	if _last_track_idx > int(n * 0.85) and idx < int(n * 0.15) and _max_progress_idx > int(n * 0.75):
		if best_lap_time <= 0.0 or lap_time < best_lap_time:
			best_lap_time = lap_time
		lap_count += 1
		lap_time = 0.0
		_max_progress_idx = idx
		_set_callout("LAP %d COMPLETE!" % (lap_count - 1))
	_last_track_idx = idx

	# Drift Skill Chain scoring
	var abs_angle := absf(car.drift_angle_deg)
	if car.is_drifting:
		chain_active = true
		chain_grace_timer = 2.6 # Generous Forza link window so you can chain touge S-bends!

		# Points rate scales realistically with angle (peak sweet spot 25-60 deg) & speed!
		var angle_factor := clampf((abs_angle - 9.0) / 34.0, 0.25, 2.1)
		var speed_factor := clampf(car.speed_kmh / 75.0, 0.35, 2.4)
		var pts_rate := 740.0 * angle_factor * speed_factor
		current_chain_points += pts_rate * delta
		multiplier = minf(5.0, multiplier + delta * 0.22)

		# Detect crisp Drift Transition (switching drift direction across S-bends!)
		var cur_sign := signf(car.drift_angle_deg)
		if _prev_drift_sign != 0.0 and cur_sign != _prev_drift_sign and abs_angle > 16.0:
			current_chain_points += 1000.0
			multiplier = minf(5.0, multiplier + 0.40)
			_set_callout("APEX TRANSITION! +1,000")
		_prev_drift_sign = cur_sign

		# Dynamic Skill Callout tiers
		if abs_angle > 58.0 and car.speed_kmh > 50.0 and callout_timer <= 0.0:
			_set_callout("BACKWARDS ENTRY!")
		elif current_chain_points > 12000.0 and _last_callout_tier < 4:
			_last_callout_tier = 4
			_set_callout("TOUGE LEGEND DRIFT!")
		elif current_chain_points > 6000.0 and _last_callout_tier < 3:
			_last_callout_tier = 3
			_set_callout("ULTIMATE DRIFT!")
		elif current_chain_points > 2500.0 and _last_callout_tier < 2:
			_last_callout_tier = 2
			_set_callout("AWESOME DRIFT!")
		elif current_chain_points > 650.0 and _last_callout_tier < 1:
			_last_callout_tier = 1
			_set_callout("GREAT DRIFT")
	elif chain_active:
		chain_grace_timer -= delta
		if chain_grace_timer <= 0.0:
			_bank_current_chain()


func _bank_current_chain() -> void:
	var banked := int(round(current_chain_points * multiplier))
	if banked > 50:
		total_score += banked
		if banked > best_chain:
			best_chain = banked
		banked_flash_text = "+%s PTS BANKED!" % _format_int(banked)
		banked_flash_timer = 2.0
	current_chain_points = 0.0
	multiplier = 1.0
	chain_active = false
	_prev_drift_sign = 0.0
	_last_callout_tier = 0


func _set_callout(txt: String) -> void:
	active_callout = txt
	callout_timer = 1.65


static func _format_int(v: int) -> String:
	var s := str(v)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return out

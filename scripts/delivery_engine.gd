extends RefCounted
## Deterministic single-delivery simulation, independent of UI and scoring.
## Visual x coordinate is calibrated to the match view. All deliveries stay
## in the same vertical plane: no swing, seam movement or spin deviation.

signal released
signal pitched(length_index: int, point: Vector2)
signal arrived(result: Dictionary)

enum State { IDLE, RUN_UP, RELEASE, PRE_BOUNCE, POST_BOUNCE, COMPLETE }
const FIELD = preload("res://scripts/field_view.gd")
const RELEASE_POINT = Vector2(901, 337)
const CONTACT_X = 182.0
const LAND_Y = FIELD.PITCH_Y - 6.0
const PITCH_RETENTION = {"Hard":0.94,"Flat":0.86,"Green":0.90,"Dry":0.75,"Soft":0.64}
# Shared visual-time multiplier deliberately gives mobile players reaction time.
const GAME_TIME_SCALE = 1.45
const PX_PER_METRE = 42.0
const GRAVITY = 9.81 * PX_PER_METRE / (GAME_TIME_SCALE * GAME_TIME_SCALE)
const RELEASE_HOLD = 0.12
var state: int = State.IDLE
var elapsed = 0.0
var run_up_seconds = 0.0
var release_at = 0.0
var pitch_at = 0.0
var arrival_at = 0.0
var pre_bounce_time = 0.0
var post_bounce_time = 0.0
var length_index = 0
var release_speed_kmh = 0.0
var post_speed_kmh = 0.0
var bowling_type = "Pace"
var pitch_condition = "Flat"
var bounce_point = Vector2.ZERO
var ball_position = Vector2.ZERO
var bounce_emitted = false
var release_emitted = false
var arrival_emitted = false
var vertical_velocity = 0.0
var rebound_velocity = 0.0

func start(chosen_length: int, player: Dictionary, pitch: String) -> bool:
	if is_active() or chosen_length < 0 or chosen_length > 2:
		return false
	var kind = str(player.get("bowling","None"))
	var speed = float(player.get("pace",0))
	if kind not in ["Pace","Spin"] or not is_finite(speed) or speed <= 0.0:
		return false
	length_index = chosen_length
	bowling_type = kind
	release_speed_kmh = clampf(speed,65.0,160.0)
	pitch_condition = pitch if PITCH_RETENTION.has(pitch) else "Flat"
	post_speed_kmh = release_speed_kmh * float(PITCH_RETENTION[pitch_condition])
	# Animation differs, but the only pace/spin delivery mechanic is speed.
	run_up_seconds = 0.62 if kind == "Pace" else 0.43
	release_at = run_up_seconds + RELEASE_HOLD
	bounce_point = Vector2(FIELD.BOUNCE_X[length_index], LAND_Y)
	var horizontal_speed = release_speed_kmh / 3.6 * PX_PER_METRE / GAME_TIME_SCALE
	var after_speed = post_speed_kmh / 3.6 * PX_PER_METRE / GAME_TIME_SCALE
	pre_bounce_time = (RELEASE_POINT.x - bounce_point.x) / horizontal_speed
	post_bounce_time = (bounce_point.x - CONTACT_X) / after_speed
	pitch_at = release_at + pre_bounce_time
	arrival_at = pitch_at + post_bounce_time
	# Solve a constant-gravity arc to meet the intended pitch spot exactly.
	vertical_velocity = (LAND_Y - RELEASE_POINT.y - 0.5 * GRAVITY * pre_bounce_time * pre_bounce_time) / pre_bounce_time
	# Rebound to progressively higher contact heights for shorter deliveries.
	var target_y: float = [465.0, 425.0, 378.0][length_index]
	rebound_velocity = (target_y - LAND_Y - 0.5 * GRAVITY * post_bounce_time * post_bounce_time) / post_bounce_time
	elapsed = 0.0
	ball_position = RELEASE_POINT
	bounce_emitted = false
	release_emitted = false
	arrival_emitted = false
	state = State.RUN_UP
	return true

func is_active() -> bool:
	return state != State.IDLE and state != State.COMPLETE

func flight_seconds() -> float:
	return pre_bounce_time + post_bounce_time

func flight_progress() -> float:
	return clampf((elapsed-release_at)/maxf(flight_seconds(),0.001),0.0,1.0)

func ball_in_flight() -> bool:
	return state == State.PRE_BOUNCE or state == State.POST_BOUNCE

func time_to_contact() -> float:
	return maxf(0.0,arrival_at-elapsed)

func advance(delta: float) -> void:
	if not is_active() or not is_finite(delta) or delta <= 0.0:
		return
	elapsed = minf(elapsed+delta,arrival_at)
	if elapsed >= release_at and not release_emitted:
		release_emitted = true
		released.emit()
	if elapsed >= pitch_at and not bounce_emitted:
		bounce_emitted = true
		pitched.emit(detect_length(bounce_point.x),bounce_point)
	if elapsed < run_up_seconds:
		state = State.RUN_UP
	elif elapsed < release_at:
		state = State.RELEASE
	elif elapsed < pitch_at:
		state = State.PRE_BOUNCE
		var t = elapsed-release_at
		ball_position = Vector2(lerpf(RELEASE_POINT.x,bounce_point.x,t/pre_bounce_time), RELEASE_POINT.y+vertical_velocity*t+0.5*GRAVITY*t*t)
	else:
		state = State.POST_BOUNCE
		var t = clampf(elapsed-pitch_at,0.0,post_bounce_time)
		ball_position = Vector2(lerpf(bounce_point.x,CONTACT_X,t/post_bounce_time),LAND_Y+rebound_velocity*t+0.5*GRAVITY*t*t)
	if elapsed >= arrival_at:
		state = State.COMPLETE
		if not arrival_emitted:
			arrival_emitted = true
			arrived.emit(snapshot())

static func detect_length(x: float) -> int:
	for i in range(3):
		if absf(x-FIELD.BOUNCE_X[i]) <= 79.0:
			return i
	return -1

func snapshot() -> Dictionary:
	return {"length":length_index,"actual_length":detect_length(bounce_point.x),"bowling_type":bowling_type,"speed_kmh":release_speed_kmh,"after_bounce_kmh":post_speed_kmh,"pitch":pitch_condition,"pre_bounce_seconds":pre_bounce_time,"post_bounce_seconds":post_bounce_time,"flight_seconds":flight_seconds(),"arrival_time":arrival_at}

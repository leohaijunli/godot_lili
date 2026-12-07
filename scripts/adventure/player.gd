extends CharacterBody3D

signal tail_struck
signal paw_struck
signal pounce_landed(at: Vector3)
signal plea_cast
signal dash_started(powerful: bool)
signal burst_started
signal use_requested
signal wounded
signal fainted

enum Action { REST, WALK, WINDUP, DASH, RECOVERY, TAIL, PLEA, STAGGER, PAW, POUNCE }
const RunningLili = preload("res://scripts/adventure/running_lili.gd")
const MAX_HEARTS := 5
const STRONG_HOLD := 0.29
const TAIL_RADIUS := 1.34
const PAW_RADIUS := 1.14
const POUNCE_RANGE := 3.90

var action: Action = Action.REST
var age := 0.0
var camera: Camera3D
var rig: RunningLili
var enabled := true
var heading := Vector3(0.70, 0, 0.71).normalized()
var delta_position := Vector3.ZERO
var sniffing := false
var hearts := MAX_HEARTS
var sparks := 0
var burst_left := 0.0
var invulnerable := 0.0
var dash_power := false
var dash_number := 0
var dash_wait := 0.0
var pounce_wait := 0.0
var impact_pause := 0.0
var _dash_aim := Vector3.FORWARD
var _stagger_aim := Vector3.ZERO
var _emitted := false
var _burst_hits := 0


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var hull := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 0.90
	hull.shape = capsule
	hull.position.y = 0.45
	add_child(hull)
	rig = RunningLili.new()
	add_child(rig)


func _physics_process(delta: float) -> void:
	invulnerable = maxf(0.0, invulnerable - delta)
	dash_wait = maxf(0.0, dash_wait - delta)
	pounce_wait = maxf(0.0, pounce_wait - delta)
	burst_left = maxf(0.0, burst_left - delta)
	if not enabled:
		velocity = Vector3.ZERO
		sniffing = false
		action = Action.REST
		rig.animate(delta, 0.0, _yaw(), action, age, false, false)
		return
	if impact_pause > 0.0:
		impact_pause -= delta
		return
	var previous := position
	var direction := _input_direction()
	age += delta
	sniffing = Input.is_action_pressed(&"tale_sniff") and (action == Action.REST or action == Action.WALK)
	if Input.is_action_just_pressed(&"tale_burst") and sparks >= 3 and burst_left <= 0.0:
		sparks = 0
		burst_left = 4.25
		dash_wait = 0.0
		_burst_hits = 0
		burst_started.emit()
	if Input.is_action_just_pressed(&"tale_use") and action in [Action.REST, Action.WALK, Action.RECOVERY]:
		use_requested.emit()
	if not enabled:
		return
	match action:
		Action.REST, Action.WALK:
			_walk(direction, delta)
		Action.WINDUP:
			velocity = velocity.move_toward(Vector3.ZERO, delta * 25.0)
			if direction.length_squared() > 0.1:
				_dash_aim = direction
			heading = _dash_aim
			if not Input.is_action_pressed(&"tale_dash") or age >= 0.66:
				_begin_dash(age >= STRONG_HOLD)
		Action.DASH:
			var duration := 0.31 if dash_power else 0.215
			if age < duration:
				var speed := (11.0 if burst_left > 0.0 else 9.7) if dash_power else 7.9
				velocity = _dash_aim * speed
			else:
				_change(Action.RECOVERY)
		Action.RECOVERY:
			velocity = velocity.move_toward(direction * 1.25, delta * 22.0)
			if age >= (0.11 if burst_left > 0.0 else 0.19):
				_change(Action.WALK)
				_walk(direction, delta)
		Action.TAIL:
			velocity = velocity.move_toward(Vector3.ZERO, delta * 23.0)
			if age >= 0.088 and not _emitted:
				_emitted = true
				tail_struck.emit()
			if age >= 0.39:
				_change(Action.WALK)
		Action.PAW:
			velocity = velocity.move_toward(heading * 1.05, delta * 30.0)
			if age >= 0.072 and not _emitted:
				_emitted = true
				paw_struck.emit()
			if age >= 0.30:
				_change(Action.WALK)
		Action.POUNCE:
			if age < 0.30:
				velocity = heading * (9.4 if burst_left > 0.0 else 8.6)
			else:
				velocity = velocity.move_toward(Vector3.ZERO, delta * 26.0)
			if age >= 0.27 and not _emitted:
				_emitted = true
				pounce_landed.emit(position)
			if age >= 0.52:
				pounce_wait = 0.72
				_change(Action.WALK)
		Action.PLEA:
			velocity = velocity.move_toward(Vector3.ZERO, delta * 32.0)
			if age >= 0.27 and not _emitted:
				_emitted = true
				plea_cast.emit()
			if age >= 0.55:
				_change(Action.REST)
		Action.STAGGER:
			velocity = _stagger_aim * (3.0 * (1.0 - clampf(age / 0.22, 0, 1)))
			if age >= 0.22:
				_change(Action.REST)
	move_and_slide()
	delta_position = position - previous
	if action == Action.DASH and get_slide_collision_count() > 0 and delta_position.length() < 0.045:
		stop_dash()
	var gait_speed := delta_position.length() / maxf(delta, 0.001)
	rig.animate(delta, gait_speed, _yaw(), action, age, sniffing, burst_left > 0.0)
	# Kept readable against both river and sand, without disabling the mesh on every hit frame.
	rig.scale = Vector3.ONE * (1.0 - 0.038 * maxf(0.0, invulnerable - 0.45))


func _walk(direction: Vector3, delta: float) -> void:
	var speed := 1.67 if sniffing else (4.34 if burst_left > 0.0 else 3.87)
	velocity = velocity.move_toward(direction * speed, delta * (21.0 if direction.length_squared() > 0.0 else 28.0))
	if direction.length_squared() > 0.10:
		heading = direction
		action = Action.WALK
	else:
		action = Action.REST
	if Input.is_action_just_pressed(&"tale_tail"):
		_change(Action.TAIL)
	elif Input.is_action_just_pressed(&"tale_paw"):
		_change(Action.PAW)
	elif Input.is_action_just_pressed(&"tale_pounce") and pounce_wait <= 0.0:
		_change(Action.POUNCE)
	elif Input.is_action_just_pressed(&"tale_plead"):
		_change(Action.PLEA)
	elif Input.is_action_just_pressed(&"tale_dash") and dash_wait <= 0.0:
		_dash_aim = heading
		_change(Action.WINDUP)


func _change(next: Action) -> void:
	action = next
	age = 0.0
	_emitted = false
	if next not in [Action.WALK, Action.REST]:
		sniffing = false


func _input_direction() -> Vector3:
	var keys := Input.get_vector(&"tale_left", &"tale_right", &"tale_up", &"tale_down")
	var right := Vector3.RIGHT
	var back := Vector3.BACK
	if is_instance_valid(camera):
		right = camera.global_basis.x
		back = camera.global_basis.z
	var v := right * keys.x + Vector3(back.x, 0, back.z).normalized() * keys.y
	return Vector3(v.x, 0, v.z).limit_length(1.0)


func _yaw() -> float:
	return atan2(heading.x, heading.z)


func _begin_dash(powerful: bool) -> void:
	dash_power = powerful
	dash_number += 1
	dash_wait = (0.38 if burst_left > 0.0 else 0.98) if powerful else 0.47
	_change(Action.DASH)
	dash_started.emit(powerful)


func stop_dash() -> void:
	velocity *= 0.23
	_change(Action.RECOVERY)


func tail_live() -> bool:
	return action == Action.TAIL and age >= 0.075 and age <= 0.298


func paw_live() -> bool:
	return action == Action.PAW and age >= 0.048 and age <= 0.208


func face_toward(at: Vector3) -> void:
	var flat := Vector3(at.x - position.x, 0.0, at.z - position.z)
	if flat.length_squared() > 0.0009:
		heading = flat.normalized()


func swing_tail() -> bool:
	if action not in [Action.REST, Action.WALK, Action.RECOVERY]:
		return false
	_change(Action.TAIL)
	return true


func paw() -> bool:
	if action not in [Action.REST, Action.WALK, Action.RECOVERY]:
		return false
	_change(Action.PAW)
	return true


func pounce(at: Vector3) -> bool:
	if pounce_wait > 0.0 or action not in [Action.REST, Action.WALK, Action.RECOVERY]:
		return false
	face_toward(at)
	_change(Action.POUNCE)
	return true


func give_spark() -> void:
	if burst_left <= 0.0:
		sparks = mini(3, sparks + 1)


func landed_power() -> bool:
	if burst_left <= 0.0:
		give_spark()
		return false
	_burst_hits += 1
	return _burst_hits == 2


func hurt_from(direction: Vector3) -> bool:
	if not enabled or invulnerable > 0.0 or (action == Action.DASH and not dash_power and age < 0.20):
		return false
	hearts = maxi(0, hearts - 1)
	invulnerable = 1.15
	_stagger_aim = Vector3(direction.x, 0, direction.z).normalized()
	_change(Action.STAGGER)
	wounded.emit()
	if hearts == 0:
		enabled = false
		fainted.emit()
	return true


func restore(at: Vector3, saved_sparks := 0) -> void:
	position = at
	velocity = Vector3.ZERO
	delta_position = Vector3.ZERO
	heading = Vector3(0.13, 0, 1).normalized()
	enabled = true
	hearts = MAX_HEARTS
	sparks = saved_sparks
	dash_wait = 0.0
	pounce_wait = 0.0
	burst_left = 0.0
	impact_pause = 0.0
	invulnerable = 0.7
	_change(Action.REST)

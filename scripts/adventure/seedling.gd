extends Node3D

signal spat(origin: Vector3, aim: Vector3)

const Art = preload("res://scripts/adventure/ink_art.gd")
var health := 3
var active := false
var _cycle := 0.0
var _cooldown := 1.45
var _windup := 0.0
var _sting := 0.0
var _body: Node3D
var _kernel: MeshInstance3D
var _aim := Vector3.BACK
var _defeated := false


func _ready() -> void:
	Art.wash(self, Vector3(0, -0.021, 0), Vector2(1.65, 1.26), Color(0.41, 0.29, 0.18, 0.54))
	_body = Node3D.new()
	add_child(_body)
	var clay := Art.dye("a65e42", 0.55)
	Art.pebble(_body, Vector3(0, 0.39, 0), Vector3(0.473, 0.446, 0.424), clay, 17)
	Art.pebble(_body, Vector3(-0.19, 0.15, 0.15), Vector3(0.20, 0.154, 0.23), Art.dye("83513a"), 10)
	Art.pebble(_body, Vector3(0.19, 0.15, 0.15), Vector3(0.20, 0.154, 0.23), Art.dye("83513a"), 10)
	Art.pebble(_body, Vector3(0, 0.31, 0.367), Vector3(0.187, 0.133, 0.135), Art.dye("cf9364"), 13)
	Art.pebble(_body, Vector3(0, 0.31, 0.471), Vector3(0.090, 0.054, 0.039), Art.dye("5e3a34"), 12)
	for s in [-1.0, 1.0]:
		var eye := Vector3(s * 0.196, 0.493, 0.364)
		Art.pebble(_body, eye, Vector3(0.069, 0.089, 0.057), Art.dye("47322d"), 11)
		Art.pebble(_body, eye + Vector3(-0.018, 0.021, 0.046), Vector3.ONE * 0.018, Art.dye("fae2a7", 0, 0.36), 8)
		var leaf := Art.pebble(_body, Vector3(s * 0.182, 0.818, 0.010), Vector3(0.242, 0.069, 0.095), Art.dye("929252" if s > 0 else "79814d", 0.40), 10)
		leaf.rotation.z = s * 0.42
	_kernel = Art.diamond(_body, Vector3(0, 0.35, 0.58), Vector3.ONE * 0.113, Art.dye("ffca75", 0, 0.76))
	_kernel.hide()
	hide()


func wake() -> void:
	_defeated = false
	health = 3
	_cycle = 0.0
	_cooldown = 1.26
	_windup = 0.0
	_sting = 0.0
	active = true
	_body.scale = Vector3.ONE
	show()


func step(delta: float, target: Vector3) -> void:
	if not active:
		if _defeated:
			_body.position.y = lerpf(_body.position.y, 0.26, delta * 7.0)
			_body.scale = _body.scale.move_toward(Vector3.ZERO, delta * 2.9)
			if _body.scale.x <= 0.01:
				_defeated = false
				hide()
		return
	_cycle += delta
	_sting = maxf(0.0, _sting - delta)
	var offset := target - position
	offset.y = 0.0
	var gap := offset.length()
	if _windup > 0.0:
		_windup -= delta
		if _windup <= 0.0:
			_kernel.hide()
			spat.emit(position + _aim * 0.55 + Vector3.UP * 0.35, _aim)
			_cooldown = 1.68
	else:
		if gap > 0.1:
			_aim = offset.normalized()
		if gap > 3.45 and _sting <= 0.0:
			position += _aim * delta * 1.36
		elif gap < 1.18 and gap > 0.06 and _sting <= 0.0:
			position -= _aim * delta * 0.44
		position.x = clampf(position.x, -4.7, 4.7)
		position.z = clampf(position.z, -0.18, 6.35)
		_cooldown -= delta
		if _cooldown <= 0.0 and gap < 6.15 and _sting <= 0.0:
			_windup = 0.83
			_kernel.show()
	rotation.y = lerp_angle(rotation.y, atan2(_aim.x, _aim.z), 1.0 - exp(-delta * 10.0))
	_body.position.y = 0.022 + 0.043 * absf(sin(_cycle * 6.0))
	_body.rotation.z = sin(_cycle * 6.0) * 0.045 + _sting * 0.76
	var stretch := 0.12 * smoothstep(0.05, 0.84, _windup)
	_body.scale = Vector3(1.0 + stretch * 0.5, 1.0 - stretch, 1.0 + stretch * 0.37)
	_kernel.scale = Vector3.ONE * (0.113 + 0.043 * sin(_cycle * 29.0))


func struck(damage: int, from: Vector3) -> void:
	if not active:
		return
	health = maxi(0, health - damage)
	var away := position - from
	away.y = 0
	position += away.normalized() * 0.19
	_sting = 0.26
	if health <= 0:
		active = false
		_defeated = true
		_kernel.hide()

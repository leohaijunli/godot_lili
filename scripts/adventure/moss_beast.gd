extends Node3D

signal spat(origin: Vector3, aim: Vector3)
signal warned
signal rushed
signal exposed

enum Mode { DORMANT, WATCH, WARN, RUSH, WEAK, COUGH, PLEA, TRUST, SETTLED }
const Art = preload("res://scripts/adventure/ink_art.gd")
const MAX_HEALTH := 8
const RADIUS := 1.20

var mode: Mode = Mode.DORMANT
var health := MAX_HEALTH
var facing := Vector3.BACK
var aim := Vector3.BACK
var state_left := 0.0
var rush_id := 0
var heart_open := true
var _cycle := 0
var _time := 0.0
var _body: Node3D
var _shell: Node3D
var _head: Node3D
var _feet: Array[Node3D] = []
var _cracks: Array[Node3D] = []
var _line: MeshInstance3D
var _brows: Array[Node3D] = []
var _ouch := 0.0
var _step := 0.0
var _friend := false


func _ready() -> void:
	Art.wash(self, Vector3(0, -0.021, 0), Vector2(3.60, 3.42), Color(0.32, 0.29, 0.18, 0.57))
	_line = Art.wash(self, Vector3(0, -0.008, 0), Vector2(1.77, 4.7), Color(0.65, 0.267, 0.190, 0.53), 2)
	_line.hide()
	_body = Node3D.new()
	add_child(_body)
	var bark := Art.dye("736b51", 0.30)
	var legs := Art.dye("817b5a", 0.40)
	var cheek := Art.dye("a79c63", 0.50)
	var plate := [Art.dye("747f50", 0.34), Art.dye("909658", 0.36), Art.dye("a2a168", 0.42), Art.dye("667753", 0.57)]
	Art.pebble(_body, Vector3(0, 0.62, -0.079), Vector3(0.92, 0.64, 1.03), bark, 20)
	_shell = Node3D.new()
	_body.add_child(_shell)
	Art.pebble(_shell, Vector3(0, 0.87, -0.13), Vector3(1.074, 0.765, 1.087), plate[3], 20)
	for i in 9:
		var angle := float(i) * TAU / 9.0
		var p := Vector3(cos(angle) * 0.80, 0.89 + 0.053 * sin(i * 3.5), -0.14 + sin(angle) * 0.78)
		var piece := Art.pebble(_shell, p, Vector3(0.38, 0.33, 0.48), plate[i % plate.size()], 10)
		piece.rotation.y = -angle + 0.12
		piece.rotation.z = -0.16 * cos(angle)
		if i % 2 == 1:
			Art.pebble(_shell, p + Vector3(0, 0.24, 0), Vector3(0.28, 0.142, 0.25), plate[2], 9)
	for i in 5:
		var z := -0.87 + float(i) * 0.32
		var y := 1.36 + 0.16 * sin(PI * (i + 0.6) / 5.5)
		Art.pebble(_shell, Vector3(-0.07 + 0.05 * sin(i * 4.0), y, z), Vector3(0.38, 0.18, 0.27), plate[i % 3], 10)
		if i % 2 == 0:
			Art.stem(_shell, Vector3(-0.15, y, z), Vector3(-0.29, y + 0.29, z - 0.037), 0.029, 0.010, bark)
			Art.pebble(_shell, Vector3(-0.29, y + 0.29, z - 0.037), Vector3(0.10, 0.047, 0.074), Art.dye("c5ab62"), 9)
	for i in 4:
		var s := -1.0 if i % 2 == 0 else 1.0
		var foot := Node3D.new()
		foot.position = Vector3(s * (0.68 if i < 2 else 0.75), 0.215, 0.55 if i < 2 else -0.62)
		_body.add_child(foot)
		_feet.append(foot)
		Art.pebble(foot, Vector3.ZERO, Vector3(0.30, 0.28, 0.37), legs, 12)
		for j in 3:
			Art.pebble(foot, Vector3((j - 1) * 0.12, -0.105, 0.27), Vector3(0.081, 0.073, 0.090), Art.dye("b4a781"), 8)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.60, 0.75)
	_body.add_child(_head)
	Art.pebble(_head, Vector3(0, 0.035, 0.10), Vector3(0.60, 0.421, 0.577), legs, 18)
	Art.pebble(_head, Vector3(0, -0.12, 0.368), Vector3(0.486, 0.254, 0.421), cheek, 17)
	Art.pebble(_head, Vector3(0, -0.083, 0.669), Vector3(0.20, 0.106, 0.125), Art.dye("645238"), 12)
	Art.pebble(_head, Vector3(0, -0.215, 0.567), Vector3(0.28, 0.048, 0.099), Art.dye("66573d"), 11)
	for s in [-1.0, 1.0]:
		var eye := Vector3(s * 0.296, 0.105, 0.503)
		Art.pebble(_head, eye, Vector3(0.105, 0.110, 0.085), Art.dye("4c452f"), 12)
		Art.pebble(_head, eye + Vector3(-0.022, 0.026, 0.069), Vector3(0.032, 0.041, 0.023), Art.dye("f9d993", 0, 0.34), 9)
		var brow := Art.pebble(_head, eye + Vector3(0.022 * s, 0.086, 0.031), Vector3(0.17, 0.065, 0.080), plate[1], 9)
		brow.rotation.z = 0.33 * s
		_brows.append(brow)
		var crack := Node3D.new()
		crack.position = Vector3(1.067 * s, 0.79, -0.12)
		_shell.add_child(crack)
		_cracks.append(crack)
		var amber := Art.dye("efc775", 0.19, 0.67)
		for j in 3:
			var notch := Art.diamond(crack, Vector3(s * (-0.010 + j * 0.003), j * 0.058, (j - 1) * 0.124), Vector3(0.057, 0.069, 0.078), amber)
			notch.rotation.x = j * 0.56
		crack.hide()


func wake(at: Vector3) -> void:
	position = at
	health = MAX_HEALTH
	_cycle = 0
	_ouch = 0.0
	_friend = false
	heart_open = true
	facing = Vector3.BACK
	aim = facing
	_enter(Mode.WATCH, 1.30)


func idle_at(at: Vector3) -> void:
	position = at
	health = MAX_HEALTH
	facing = Vector3.BACK
	_friend = false
	_enter(Mode.DORMANT, 0.0)


func step(delta: float, target: Vector3) -> void:
	_time += delta
	_ouch = maxf(0.0, _ouch - delta)
	var v := target - position
	v.y = 0.0
	var dist := v.length()
	var toward := v.normalized() if dist > 0.018 else facing
	var sliding := 0.0
	state_left -= delta
	match mode:
		Mode.WATCH:
			facing = facing.lerp(toward, minf(1.0, delta * 7.2)).normalized()
			if dist > 3.25:
				position += facing * delta * 1.22
				sliding = 1.22
			if state_left <= 0.0 and dist < 8.2:
				_cycle += 1
				aim = toward
				if _cycle % 3 == 2:
					_enter(Mode.COUGH, 0.83)
				else:
					_enter(Mode.WARN, 1.18)
					warned.emit()
		Mode.WARN:
			if state_left > 0.96:
				aim = toward
			facing = aim
			_line.position = aim * 2.30
			_line.position.y = -0.001
			_line.rotation.y = atan2(aim.x, aim.z)
			(_line.material_override as ShaderMaterial).set_shader_parameter("opacity", 0.54 + 0.39 * smoothstep(1.18, 0.0, state_left))
			if state_left <= 0.0:
				_enter(Mode.RUSH, 0.61)
				rush_id += 1
				rushed.emit()
		Mode.RUSH:
			var before := position
			position += aim * (8.5 * delta)
			_clamp_world()
			sliding = 8.5
			if state_left <= 0.0 or position.distance_to(before) < delta * 1.0:
				expose(2.65)
		Mode.WEAK:
			if state_left <= 0.0:
				_enter(Mode.WATCH, 0.87)
		Mode.COUGH:
			facing = facing.lerp(aim, minf(delta * 13.0, 1.0)).normalized()
			if state_left <= 0.0:
				spat.emit(position + aim * 1.17 + Vector3.UP * 0.46, aim)
				_enter(Mode.WATCH, 1.51)
		Mode.PLEA:
			if state_left <= 0.0:
				_enter(Mode.WATCH, 0.79)
		Mode.TRUST, Mode.SETTLED:
			if dist < 4.50:
				facing = facing.lerp(toward, minf(delta * 2.5, 1.0)).normalized()
	_clamp_world()
	var yaw := atan2(facing.x, facing.z)
	_body.rotation.y = lerp_angle(_body.rotation.y, yaw, minf(1.0, delta * 18.0))
	_step += sliding * delta * 5.6
	var heavy := smoothstep(0.0, 1.0, sliding)
	var low := 0.13 if mode in [Mode.WARN, Mode.PLEA, Mode.SETTLED] else 0.0
	_body.position.y = -low + 0.038 * absf(sin(_step * 2.0)) * heavy
	_body.rotation.z = sin(_step) * 0.06 * heavy + _ouch * 0.20
	_head.rotation.x = 0.14 if mode in [Mode.WEAK, Mode.PLEA, Mode.SETTLED] else -0.03 + sin(_time * 2.6) * 0.035
	_shell.scale = Vector3.ONE * (1.0 + 0.026 * sin(_time * (5.6 if mode == Mode.WEAK else 2.15)))
	for i in _feet.size():
		_feet[i].position.y = 0.207 + 0.065 * (1.0 + sin(_step + i * PI)) * heavy
		_feet[i].rotation.x = sin(_step + i * PI + float(i / 2)) * 0.28 * heavy
	for i in _brows.size():
		_brows[i].rotation.z = (-1.0 if i == 0 else 1.0) * (0.08 if _friend else 0.33)
	for i in _cracks.size():
		_cracks[i].scale = Vector3.ONE * (1.05 + 0.15 * sin(_time * 9.1 + i * 0.89))


func _clamp_world() -> void:
	position.x = clampf(position.x, -4.50, 4.60)
	position.z = clampf(position.z, -16.10, -7.65)


func _enter(next: Mode, time: float) -> void:
	mode = next
	state_left = time
	_line.visible = mode == Mode.WARN
	for crack in _cracks:
		crack.visible = mode == Mode.WEAK


func expose(time: float) -> void:
	_enter(Mode.WEAK, time)
	exposed.emit()


func can_plead() -> bool:
	return mode == Mode.WEAK and heart_open


func listen() -> void:
	heart_open = false
	_enter(Mode.PLEA, 2.60)


func let_search() -> void:
	heart_open = false
	_friend = true
	_enter(Mode.TRUST, 0.0)


func settle(as_friend: bool) -> void:
	_friend = as_friend
	heart_open = false
	_enter(Mode.SETTLED, 0.0)


func can_chip(from: Vector3) -> bool:
	var v := from - position
	v.y = 0.0
	return mode == Mode.WEAK and facing.dot(v.normalized()) < 0.68


func chip(damage: int) -> void:
	health = maxi(0, health - damage)
	_ouch = 0.42

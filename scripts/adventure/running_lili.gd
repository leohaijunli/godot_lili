extends Node3D
## Standalone action rig; the head is the same photo-fitted sculpt as the portrait.

const PORTRAIT = preload("res://scenes/lili_ink.tscn")
const COAT = preload("res://materials/ink/lili_ink.gdshader")
const TRUNK = preload("res://art/runner_body.res")
const FORE = preload("res://art/runner_fore.res")
const HIND = preload("res://art/runner_hind.res")
const TAIL = preload("res://art/runner_tail.res")

var _pose = Node3D.new()
var _head: Node3D
var _trunk: MeshInstance3D
var _tail: MeshInstance3D
var _legs: Array[MeshInstance3D] = []
var _eyes: Array[ShaderMaterial] = []
var _time := 0.0
var _gait := 0.0
var _running := 0.0
var _crouch := 0.0
var _sniff := 0.0
var _whip := 0.0


func _ready() -> void:
	rotation.y = 0.78
	_pose.scale = Vector3.ONE * 0.515
	add_child(_pose)
	_trunk = _part("Standing body", TRUNK, Vector3.ZERO, _pose)
	var face := PORTRAIT.instantiate() as Node3D
	_pose.add_child(face)
	face.set_process(false)
	face.get_node("SeatedSculpt").hide()
	_head = face.get_node("Head") as Node3D
	_head.position = Vector3(-0.021, 1.956, 0.781)
	for path in ["EyeNegative", "EyePositive"]:
		_eyes.append((_head.get_node(path) as MeshInstance3D).material_override as ShaderMaterial)
	for i in 4:
		var front := i < 2
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector3(side * (0.381 if front else 0.343), 1.403 if front else 1.374, 0.498 if front else -0.896)
		var limb := _part("Foreleg" if front else "Hind leg", FORE if front else HIND, at, _pose, true)
		limb.scale.x = -side
		_legs.append(limb)
	_tail = _part("Magic tail", TAIL, Vector3(0, 1.638, -1.245), _pose)


func _part(label: String, mesh: Mesh, at: Vector3, parent: Node3D, limb := false) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = COAT
	mat.set_shader_parameter("coat_offset", at)
	mat.set_shader_parameter("running_limb", limb)
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = mesh
	piece.material_override = mat
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.position = at
	parent.add_child(piece)
	return piece


func whip() -> void:
	_whip = 1.0


func animate(delta: float, speed: float, yaw: float, mode: int, age: float, sniffing: bool, hot: bool) -> void:
	_time += delta
	var blend := 1.0 - exp(-delta * 14.0)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-delta * (41.0 if mode == 3 else 15.0)))
	_running = lerpf(_running, clampf(speed / 3.7, 0.0, 1.0), blend)
	_gait = fposmod(_gait + minf(speed, 5.5) * delta * 6.3, TAU)
	var crouch_target := 1.0 if mode == 6 else (0.66 if mode == 2 else 0.0)
	_crouch = lerpf(_crouch, crouch_target, blend)
	_sniff = lerpf(_sniff, 1.0 if sniffing else 0.0, blend)
	var paw_swing := 0.0
	if mode == 8:
		paw_swing = smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.13, 0.29, age))
	var pounce := 0.0
	if mode == 9:
		pounce = sin(clampf(age / 0.52, 0.0, 1.0) * PI)
	_pose.position.y = pounce * 0.30
	var bounce := cos(_gait * 2.0) * 0.033 * _running
	var lean := (0.16 if mode == 3 else 0.0) + 0.08 * _sniff
	_trunk.position.y = bounce - _crouch * 0.18
	_trunk.rotation.x = lean + _crouch * 0.073 - 0.27 * pounce + 0.17 * paw_swing
	_trunk.rotation.z = sin(_gait) * 0.038 * _running - 0.15 * paw_swing
	_head.position = Vector3(-0.021, 1.956 + bounce - _sniff * 0.27 - _crouch * 0.29 + pounce * 0.05, 0.781 + _sniff * 0.11)
	_head.rotation = Vector3(-0.065 + lean + 0.19 * _sniff + 0.26 * _crouch - 0.20 * pounce + 0.12 * paw_swing, 0.104 + sin(_time * 1.12) * 0.045 * (1.0 - _running), 0.036 + sin(_gait) * 0.027 * _running - 0.097 * _crouch - 0.09 * paw_swing)
	for i in _legs.size():
		var phase_offset := [0.0, 0.48, 0.58, 0.09]
		var t := fposmod(_gait / TAU + float(phase_offset[i]), 1.0)
		var stroke := lerpf(0.51, -0.50, t / 0.54) if t <= 0.54 else lerpf(-0.50, 0.51, smoothstep(0.54, 1.0, t))
		var foot_lift := 0.0 if t <= 0.54 else sin(PI * (t - 0.54) / 0.46) * (0.26 if i < 2 else 0.32)
		var limb := _legs[i]
		var mat := limb.material_override as ShaderMaterial
		var swing := paw_swing * (0.98 if i == 1 else 0.30)
		var leap := pounce * (0.30 if i < 2 else -0.26)
		mat.set_shader_parameter("stride", stroke * _running + (0.145 * _crouch if i < 2 else -0.09 * _crouch) + swing + leap)
		var paw := 0.27 * _crouch if mode == 6 and i == 1 else 0.0
		var lifted := paw + paw_swing * (0.94 if i == 1 else 0.26) + pounce * (0.42 if i < 2 else 0.26)
		mat.set_shader_parameter("lift", foot_lift * _running + lifted)
	var sweep := 0.0
	if mode == 5:
		var snap := smoothstep(0.015, 0.219, age)
		sweep = lerpf(1.11, -1.25, snap) * (1.0 - smoothstep(0.23, 0.40, age))
	_tail.position.y = 1.638 + bounce - _crouch * 0.15
	_whip = maxf(0.0, _whip - delta * 1.85)
	_tail.rotation = Vector3(0.19 + (0.14 if hot else 0.0) - 0.31 * _crouch, sweep + sin(_time * (8.5 if hot else 4.4)) * (0.10 + 0.13 * _running) + sin(_time * 23.0) * _whip * 0.46, 0.0)
	var blink_clock := fposmod(_time, 4.1)
	var blink := smoothstep(3.89, 3.97, blink_clock) * (1.0 - smoothstep(3.99, 4.09, blink_clock))
	for eye in _eyes:
		eye.set_shader_parameter("blink", maxf(blink, _crouch * (0.43 if mode == 6 else 0.12)))

extends Node3D
## Drop scenes/lili.tscn into another scene. Call pet() for the reaction.

signal petted

@export var idle_motion := true

@onready var head: Node3D = $Head
@onready var reaction_anchor: Marker3D = $Head/ReactionAnchor
@onready var _body: MeshInstance3D = $SeatedSculpt
@onready var _eyes: Array[ShaderMaterial] = [
	$Head/EyeNegative.material_override as ShaderMaterial,
	$Head/EyePositive.material_override as ShaderMaterial,
]
@onready var _head_rest := head.position
@onready var _rest_tilt := head.rotation

var _time := 0.0
var _next_blink := 3.3
var _blink_age := 1.0
var _pet_age := 2.0


func pet() -> void:
	if _pet_age < 0.36:
		return
	_pet_age = 0.0
	_next_blink = maxf(_next_blink, _time + 2.1)
	petted.emit()


func _process(delta: float) -> void:
	_time += delta
	var t := _time if idle_motion else 0.0
	var breath := sin(t * 2.08) * 0.0057
	_body.scale = Vector3(1.0 + breath * 0.52, 1.0 + breath, 1.0 + breath * 0.59)
	if idle_motion and _time > _next_blink:
		_blink_age = 0.0
		_next_blink = _time + 3.4 + sin(_time * 0.87) * 0.9
	_blink_age += delta
	_pet_age += delta
	var affection := smoothstep(0.0, 0.31, _pet_age) * (1.0 - smoothstep(0.98, 1.82, _pet_age))
	var nod := sin(_pet_age * 6.1) * affection
	head.position.y = _head_rest.y + breath * 0.77 - affection * 0.025
	head.rotation = _rest_tilt + Vector3(
		sin(t * 0.84) * 0.012 + affection * 0.104 + nod * 0.033,
		sin(t * 0.71) * 0.024 + affection * 0.061,
		sin(t * 0.94) * 0.008 - affection * 0.123
	)
	var blink := smoothstep(0.0, 0.066, _blink_age) * (1.0 - smoothstep(0.073, 0.168, _blink_age))
	var happy_blink := smoothstep(0.15, 0.29, _pet_age) * (1.0 - smoothstep(0.41, 0.72, _pet_age))
	for eye in _eyes:
		eye.set_shader_parameter("blink", maxf(blink, maxf(happy_blink, affection * 0.49)))


func hit_test(ray_start: Vector3, ray_direction: Vector3) -> bool:
	var p := to_local(ray_start)
	var ray := (global_basis.inverse() * ray_direction).normalized()
	return (
		_ray_hits(p - Vector3(0.0, 1.18, -0.2), ray, Vector3(0.80, 1.13, 0.96))
		or _ray_hits(p - (head.position + Vector3(0.13, 0.09, 0.37)), ray, Vector3(0.71, 0.90, 0.94))
		or _ray_hits(p - (head.position + Vector3(0, 0.86, 0.0)), ray, Vector3(0.64, 0.44, 0.24))
		or _ray_hits(p - Vector3(0.42, 0.55, 0.61), ray, Vector3(0.23, 0.56, 0.37))
		or _ray_hits(p - Vector3(-0.42, 0.55, 0.61), ray, Vector3(0.23, 0.56, 0.37))
	)


func _ray_hits(offset: Vector3, ray: Vector3, radii: Vector3) -> bool:
	var q := offset / radii
	var v := ray / radii
	var t := maxf(0.0, -q.dot(v) / v.length_squared())
	return (q + v * t).length_squared() <= 1.0

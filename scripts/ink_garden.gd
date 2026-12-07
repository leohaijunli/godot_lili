extends Node3D
## Brush-shaped leaves are actual 3D geometry: they parallax as the viewer orbits the dog.

const PIGMENT = preload("res://materials/ink/leaf_pigment.gdshader")
const OLIVE := Color("81804c")
const MOSS := Color("686d49")
const WHEAT := Color("c49a57")
const SAND := Color("d3ac6b")
const RUST := Color("a6573d")
const RUSSET := Color("bd764d")
const STEM := Color("68533c")

var _verts := PackedVector3Array()
var _uv := PackedVector2Array()
var _colors := PackedColorArray()
var _ids := PackedInt32Array()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 424061
	_grass_pocket(Vector3(-1.50, 0.013, 0.54), 1.0, 9, 0.29)
	_grass_pocket(Vector3(-1.02, 0.012, 0.98), 0.71, 6, 0.22)
	_grass_pocket(Vector3(-1.71, 0.011, -0.15), 0.83, 8, 0.26)
	_grass_pocket(Vector3(1.61, 0.013, -0.11), 1.22, 11, 0.26)
	_grass_pocket(Vector3(2.02, 0.013, -1.00), 1.12, 10, 0.21)
	_grass_pocket(Vector3(1.29, 0.011, -1.39), 0.84, 8, 0.24)
	_grass_pocket(Vector3(-0.77, 0.012, -1.73), 0.78, 9, 0.32)
	_grass_pocket(Vector3(0.84, 0.010, 0.94), 0.65, 5, 0.26)
	_sprig(Vector3(1.78, 0.015, -0.73), 0.87, 0.25, false)
	_sprig(Vector3(1.97, 0.015, -1.10), 0.56, 0.27, true)
	_sprig(Vector3(-1.42, 0.013, 0.56), 0.58, -0.27, true)
	_sprig(Vector3(-1.62, 0.013, -0.57), 0.43, 0.26, false)
	_scatter_leaves(Vector3(0.09, 0.021, 0.92), 23)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _ids
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var watercolor := ShaderMaterial.new()
	watercolor.shader = PIGMENT
	var plants := MeshInstance3D.new()
	plants.name = "Painted reeds and ginkgo"
	plants.mesh = mesh
	plants.material_override = watercolor
	plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plants)
	_verts.clear()
	_uv.clear()
	_colors.clear()
	_ids.clear()


func _grass_pocket(position_3d: Vector3, size_factor: float, count: int, spread: float) -> void:
	for i in count:
		var a := _rng.randf_range(0.0, TAU)
		var around := Vector3(cos(a), 0, sin(a))
		var p := position_3d + around * _rng.randf_range(0.015, spread)
		var h := _rng.randf_range(0.091, 0.326) * size_factor
		var lean := around * _rng.randf_range(0.070, 0.239) * size_factor + Vector3(0.087, 0, -0.025)
		var b := p + lean * 0.23 + Vector3.UP * (h * 0.62)
		var c := p + lean + Vector3.UP * h
		var ink := MOSS.lerp(OLIVE, _rng.randf()) if i % 3 != 0 else WHEAT.lerp(OLIVE, _rng.randf() * 0.7)
		var axis := Vector3(around.z, 0.14, -around.x).normalized()
		_ribbon(p, b, c, axis, _rng.randf_range(0.012, 0.025) * size_factor, ink.darkened(0.21), ink, false)


func _sprig(root_point: Vector3, height: float, lean: float, gold: bool) -> void:
	var middle := root_point + Vector3(-lean * 0.17, height * 0.64, -0.028)
	var tip := root_point + Vector3(lean, height, 0.088)
	_ribbon(root_point, middle, tip, Vector3(0.91, 0, 0.41), 0.017 * height, STEM, RUSSET if not gold else OLIVE, true)
	_ribbon(root_point, middle, tip, Vector3(-0.41, 0, 0.91), 0.014 * height, STEM, WHEAT if gold else RUSSET, true)
	for i in 5:
		var t := 0.25 + 0.146 * float(i)
		var p := _bezier(root_point, middle, tip, t)
		var signed := -1.0 if i % 2 == 0 else 1.0
		var end := p + Vector3((signed * (0.25 - 0.13 * t) + lean * 0.1) * height, (0.126 + t * 0.055) * height, signed * 0.084)
		var leaf_base := p.lerp(end, 0.55)
		_ribbon(p, p.lerp(leaf_base, 0.58) + Vector3(0, -0.017, 0), leaf_base, Vector3(0.88, 0.10, -0.33), 0.009, STEM, WHEAT if gold else RUST, true)
		var opening := (end - leaf_base).normalized()
		opening.y += 0.12
		var across := Vector3(-opening.y, opening.x, _rng.randf_range(-0.47, 0.47)).normalized()
		var base_ink := WHEAT.lerp(SAND, _rng.randf()) if gold else RUST.lerp(RUSSET, _rng.randf())
		_fan(leaf_base, opening, across, height * (0.118 + _rng.randf() * 0.043) * (1.03 - t * 0.22), base_ink)
	_fan(tip - Vector3(lean * 0.04, 0.017, 0.009), Vector3(lean * 0.84, 0.65, 0.42).normalized(), Vector3(1.0, -lean * 0.45, -0.18).normalized(), height * 0.088, SAND if gold else RUSSET)


func _scatter_leaves(where: Vector3, count: int) -> void:
	for i in count:
		var a := _rng.randf_range(-PI, PI)
		var r := _rng.randf_range(0.36, 1.0)
		var p := where + Vector3(1.88 * cos(a) * r, 0.0, 0.78 * sin(a) * r)
		if absf(absf(p.x) - 0.44) < 0.30 and p.z < 1.00:
			continue
		var facing := _rng.randf_range(-PI, PI)
		var direction := Vector3(cos(facing), _rng.randf_range(0.16, 0.46), sin(facing)).normalized()
		var width := Vector3(-sin(facing), 0.12, cos(facing)).normalized()
		var pigment := SAND.lerp(RUSSET, _rng.randf()) if i % 3 != 1 else OLIVE.lerp(WHEAT, _rng.randf() * 0.78)
		_fan(p, direction, width, _rng.randf_range(0.061, 0.127), pigment)


func _bezier(a: Vector3, b: Vector3, c: Vector3, t: float) -> Vector3:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)


func _ribbon(a: Vector3, b: Vector3, c: Vector3, axis: Vector3, width: float, from: Color, to: Color, stem: bool) -> void:
	var index := _verts.size()
	for segment in range(8):
		var t := float(segment) / 7.0
		var mid := _bezier(a, b, c, t)
		var taper := lerpf(1.0, 0.11, t) if stem else (0.32 + 0.82 * sin(PI * t)) * (1.0 - pow(t, 2.2)) + 0.017
		var wing := axis * (taper * width)
		var ink := from.lerp(to, smoothstep(0.0, 0.84, t))
		_append(mid - wing, Vector2(0, t), ink)
		_append(mid + wing, Vector2(1, t), ink.lightened(0.055))
		if segment < 7:
			var j := index + 2 * segment
			_ids.append_array(PackedInt32Array([j, j + 1, j + 2, j + 1, j + 3, j + 2]))


func _fan(root_point: Vector3, flow: Vector3, across: Vector3, length: float, color: Color) -> void:
	var i := _verts.size()
	var base := root_point + flow * (length * 0.50)
	_append(root_point, Vector2(0.5, 0.0), color.darkened(0.20))
	_append(base + flow.cross(across).normalized() * length * 0.10, Vector2(0.50, 0.52), color.lightened(0.055))
	for edge in range(15):
		var v := float(edge) / 14.0
		var a := (v - 0.5) * 2.13
		var scallop := 0.045 * sin(v * TAU * 4.0) + 0.037 * sin(v * TAU * 7.0)
		var notch := 0.113 * exp(-pow((v - 0.5) / 0.079, 2.0))
		var p := root_point + flow * (0.28 + cos(a) * (0.92 - notch + scallop)) * length
		p += across * (sin(a) * (0.80 + scallop) * length)
		_append(p, Vector2(v, 1.0), color.darkened(0.059 + 0.061 * v))
		if edge < 14:
			_ids.append_array(PackedInt32Array([i + 1, i + 2 + edge, i + 3 + edge]))
	_ids.append_array(PackedInt32Array([i, i + 1, i + 2, i, i + 16, i + 1]))


func _append(point: Vector3, uv: Vector2, tint: Color) -> void:
	_verts.append(point)
	_uv.append(uv)
	_colors.append(tint)

extends Node3D
## Deliberately separate from the portrait stage. Coordinates are shared with the quest/test.

const Art = preload("res://scripts/adventure/ink_art.gd")
const LAND = preload("res://materials/adventure/land.gdshader")
const REEDS = preload("res://materials/ink/leaf_pigment.gdshader")
const START := Vector3(-0.65, 0.012, 5.87)
const BELL := Vector3(-2.53, 0.012, 2.72)
const SEED := Vector3(1.94, 0.012, 0.95)
const CHECKPOINT := Vector3(0.10, 0.012, -7.48)
const BOSS := Vector3(0.42, 0.012, -11.81)
const CONE := Vector3(4.53, 0.012, -14.36)
const FRAGMENT := Vector3(-0.27, 0.012, -16.99)
## One bead cluster at a pine root on each bank, plus one past the river.
const RESIN_SPOTS := [
	Vector3(-4.34, 0.012, 3.44),
	Vector3(4.12, 0.012, 4.14),
	Vector3(-5.24, 0.012, -7.18),
]
## Squared distance a smeared mark keeps the neighbouring trail readable.
const SCENT_REACH := 18.5

var bell: Node3D
var cone: Node3D
var fragment: Node3D
var bell_trail: Node3D
var cone_trail: Node3D
var resin_sources: Array[Node3D] = []
var resin_taken: Array[bool] = []
var scent_marks: Array[Node3D] = []
var _barrier: Node3D
var _gate_lock: StaticBody3D
var _bell_body: Node3D
var _bell_t := 2.0
var _time := 0.0
var _rand := RandomNumberGenerator.new()
var _reeds_verts := PackedVector3Array()
var _reeds_uv := PackedVector2Array()
var _reeds_color := PackedColorArray()
var _reeds_indices := PackedInt32Array()


func _ready() -> void:
	_rand.seed = 782911
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(65, 73)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = LAND
	Art.mesh_at(self, floor_mesh, Vector3(0, -0.032, -5.5), floor_mat).name = "Paper banks and ink river"
	_walk_limits()
	_bridge()
	_groves()
	_banks()
	_props()
	_resin()
	_finish_reeds()
	bell_trail = _trail([
		Vector3(-0.43, 0.02, 6.20), Vector3(-0.73, 0.02, 5.04), Vector3(-1.18, 0.02, 4.26),
		Vector3(-2.07, 0.02, 3.68), BELL + Vector3(0.08, 0.023, 0.42)], Color("b88443"), false)
	cone_trail = _trail([
		Vector3(0.15, 0.022, -10.62), Vector3(1.98, 0.022, -10.83), Vector3(3.09, 0.022, -11.51),
		Vector3(4.13, 0.022, -12.63), Vector3(5.07, 0.022, -13.51), CONE + Vector3(0, 0.025, 0.08)], Color("cc934b"), true)


func _walk_limits() -> void:
	Art.barrier(self, Vector3(-7.085, 0.6, -5.2), Vector3(1.20, 1.46, 31.1))
	Art.barrier(self, Vector3(7.15, 0.6, -5.2), Vector3(1.20, 1.46, 31.1))
	Art.barrier(self, Vector3(0, 0.6, 9.2), Vector3(15.1, 1.46, 1.20))
	Art.barrier(self, Vector3(0, 0.6, -19.51), Vector3(15.1, 1.46, 1.20))
	Art.barrier(self, Vector3(-6.05, 0.60, -3.15), Vector3(9.72, 1.48, 4.56))
	Art.barrier(self, Vector3(6.25, 0.60, -3.15), Vector3(9.72, 1.48, 4.56))
	_gate_lock = Art.barrier(self, Vector3(0.10, 0.56, -0.70), Vector3(2.86, 1.52, 0.33))


func _bridge() -> void:
	var wood := [Art.dye("9b654c", 0.50), Art.dye("a47754", 0.6), Art.dye("ae7c5d", 0.64), Art.dye("90634d", 0.49)]
	var pillar := Art.dye("634f3b", 0.52)
	var rail := Art.dye("715d44", 0.54)
	var wrap := Art.dye("ddbd83", 0.40)
	var knot := Art.dye("a75d46", 0.26)
	for i in 17:
		var t := float(i) / 16.0
		var z := lerpf(-0.65, -5.69, t)
		var camber := sin(t * PI) * 0.045
		var plank := Art.box(self, Vector3(0.10 + _rand.randf_range(-0.038, 0.038), -0.055 + camber, z), Vector3(_rand.randf_range(2.73, 2.86), 0.138, 0.290), wood[i % wood.size()])
		plank.rotation.y = _rand.randf_range(-0.028, 0.028)
		for s in [-1.0, 1.0]:
			Art.pebble(self, Vector3(0.10 + 1.18 * s, 0.024 + camber, z), Vector3(0.032, 0.016, 0.036), pillar, 7)
	for s in [-1.0, 1.0]:
		var x: float = 0.10 + s * 1.32
		for z in [-0.64, -2.28, -4.00, -5.68]:
			Art.stem(self, Vector3(x, -0.143, z), Vector3(x, 0.79, z - 0.022), 0.111, 0.082, pillar)
			Art.pebble(self, Vector3(x, 0.78, z - 0.022), Vector3(0.115, 0.085, 0.105), wrap, 8)
			for h in [0.37, 0.412, 0.453]:
				Art.pebble(self, Vector3(x, h, z), Vector3(0.124, 0.022, 0.111), wrap, 7)
		for i in 18:
			var z := lerpf(-0.64, -5.69, float(i) / 18.0)
			var next := lerpf(-0.64, -5.69, float(i + 1) / 18.0)
			var h := 0.445 - 0.103 * absf(sin(i * PI / 6.0))
			var h2 := 0.445 - 0.103 * absf(sin((i + 1) * PI / 6.0))
			Art.stem(self, Vector3(x, h, z), Vector3(x, h2, next), 0.029, 0.027, rail, 6)
	_barrier = Node3D.new()
	_barrier.name = "Locked red bridge cord"
	add_child(_barrier)
	Art.stem(_barrier, Vector3(-1.20, 0.57, -0.66), Vector3(0.08, 0.44, -0.66), 0.031, 0.031, knot)
	Art.stem(_barrier, Vector3(0.08, 0.44, -0.66), Vector3(1.40, 0.57, -0.66), 0.031, 0.031, knot)
	for i in 5:
		var x := -0.89 + i * 0.49
		var cloth := Art.box(_barrier, Vector3(x, 0.37 + 0.040 * absf(i - 2), -0.65), Vector3(0.153, 0.223, 0.032), knot)
		cloth.rotation.z = sin(i * 1.77) * 0.16


func _groves() -> void:
	_tree(Vector3(-4.78, 0, 3.95), 1.14, false)
	_tree(Vector3(4.54, 0, 4.53), 1.04, true)
	_tree(Vector3(-5.69, 0, 7.02), 0.82, true)
	_tree(Vector3(5.73, 0, 1.20), 0.84, false)
	_tree(Vector3(-5.90, 0, -6.70), 0.98, true)
	_tree(Vector3(5.62, 0, -7.36), 1.06, false)
	_tree(Vector3(-5.18, 0, -12.75), 1.13, false)
	_tree(Vector3(5.81, 0, -14.98), 1.25, true)
	_tree(Vector3(3.94, 0, -18.42), 0.98, true)
	_tree(Vector3(-4.88, 0, -17.44), 0.84, false)
	for j in 46:
		var side := -1.0 if j % 2 == 0 else 1.0
		var x := side * _rand.randf_range(3.80, 7.45)
		var z := _rand.randf_range(-18.8, 8.4)
		if z > -5.14 and z < -1.10:
			continue
		var p := Vector3(x, 0.022, z)
		_reed_pocket(p, _rand.randf_range(0.54, 0.91), 7, j % 4 == 0)
		if j % 3 == 0:
			var size := _rand.randf_range(0.20, 0.43)
			var rock := Art.pebble(self, p + Vector3.UP * size * 0.25, Vector3(size * 1.25, size * 0.55, size), Art.dye("938678" if j % 2 == 0 else "ae9a82"), 9)
			rock.rotation = Vector3(0.16, _rand.randf_range(-2.0, 2.0), -0.20)
			Art.wash(self, p + Vector3.DOWN * 0.040, Vector2(size * 4.1, size * 2.9), Color(0.36, 0.31, 0.22, 0.30))


func _tree(origin: Vector3, s: float, autumn: bool) -> void:
	var bark := Art.dye("796145", 0.84)
	var crown := [Art.dye("b48953"), Art.dye("c69556"), Art.dye("d6ac6b"), Art.dye("a67c4d")] if autumn else [Art.dye("879066"), Art.dye("9ca271"), Art.dye("a9aa74"), Art.dye("778761")]
	var base := origin + Vector3.UP * 0.02
	var elbow := origin + Vector3(0.20, 0.91, 0.09) * s
	var fork := origin + Vector3(0.025, 1.79, 0.01) * s
	Art.stem(self, base, elbow, 0.232 * s, 0.141 * s, bark, 10)
	Art.stem(self, elbow, fork, 0.149 * s, 0.083 * s, bark, 9)
	Art.wash(self, origin + Vector3(0.27, -0.018, -0.29), Vector2(3.78, 2.64) * s, Color(0.30, 0.36, 0.24, 0.34))
	for i in 6:
		var a := 2.399963 * float(i) + 0.2
		var end := origin + Vector3(cos(a) * 0.84, 1.76 + sin(i * 2.91) * 0.22 + i * 0.092, sin(a) * 0.73) * s
		Art.stem(self, elbow.lerp(fork, 0.52), end, 0.077 * s, 0.043 * s, bark)
		var bulk := Vector3(0.70 + _rand.randf() * 0.29, 0.40 + _rand.randf() * 0.14, 0.64 + _rand.randf() * 0.24) * s
		var puff := Art.pebble(self, end + Vector3.UP * (0.14 * s), bulk, crown[i % 4], 11)
		puff.rotation = Vector3(0.22 * sin(a), -a, 0.11)
		if i % 2 == 0:
			Art.pebble(self, end + Vector3(0.26, 0.37, -0.15) * s, bulk * 0.56, crown[2], 9)
	_reed_pocket(origin + Vector3(0.22, 0.02, 0.08), 0.88 * s, 12, autumn)


func _banks() -> void:
	for i in 25:
		var x := lerpf(-8.4, 8.4, float(i) / 24.0)
		if absf(x - 0.10) < 1.79:
			continue
		for bank in [-0.62, -5.82]:
			var p := Vector3(x, 0.017, bank - 0.21 * sin(x * 0.47) + _rand.randf_range(-0.15, 0.20))
			_reed_pocket(p, _rand.randf_range(0.55, 1.04), 7, i % 3 != 1)
			if i % 3 == 1:
				Art.pebble(self, p + Vector3(0, 0.04, -0.13), Vector3(0.43, 0.17, 0.28), Art.dye("8d8b72"), 11)
		if i % 2 == 0:
			var pad := Art.pebble(self, Vector3(x + 0.10, -0.004, -3.12 + _rand.randf_range(-1.42, 1.31)), Vector3(0.27, 0.026, 0.20), Art.dye("84936a"), 8)
			if i % 4 == 0:
				Art.pebble(self, pad.position + Vector3(0.04, 0.067, -0.018), Vector3(0.073, 0.073, 0.065), Art.dye("d6b28b"), 9)
	for p in [Vector3(-3.45, 0.018, 2.26), Vector3(-2.77, 0.018, 3.20), Vector3(-2.86, 0.013, 2.32), Vector3(3.24, 0.012, -12.22), Vector3(3.72, 0.012, -14.96), Vector3(4.68, 0.02, -14.95)]:
		_reed_pocket(p, 1.22, 18, true)


func _props() -> void:
	var wood := Art.dye("71523e", 0.67)
	var metal := Art.dye("d5a353", 0.35, 0.10)
	var dark := Art.dye("654838", 0.32)
	bell = Node3D.new()
	bell.position = BELL
	add_child(bell)
	Art.wash(self, BELL + Vector3(0, -0.024, 0), Vector2(2.21, 1.55), Color(0.39, 0.29, 0.17, 0.47))
	Art.stem(bell, Vector3(-0.44, 0, 0.014), Vector3(-0.49, 1.64, -0.056), 0.097, 0.071, wood, 9)
	Art.stem(bell, Vector3(-0.54, 1.54, -0.056), Vector3(0.43, 1.54, -0.056), 0.084, 0.067, wood, 8)
	var flag := Art.box(bell, Vector3(-0.49, 1.15, 0.054), Vector3(0.217, 0.437, 0.035), Art.dye("ac674a", 0.21))
	flag.rotation.z = -0.085
	_bell_body = Node3D.new()
	_bell_body.position = Vector3(-0.01, 1.41, -0.056)
	bell.add_child(_bell_body)
	Art.stem(_bell_body, Vector3(0, -0.12, 0), Vector3.ZERO, 0.035, 0.029, dark)
	Art.pebble(_bell_body, Vector3(0, -0.19, 0), Vector3(0.19, 0.14, 0.18), metal, 13)
	Art.stem(_bell_body, Vector3(0, -0.395, 0), Vector3(0, -0.22, 0), 0.267, 0.187, metal, 18)
	Art.pebble(_bell_body, Vector3(0, -0.394, 0), Vector3(0.269, 0.039, 0.265), dark, 16)
	Art.pebble(_bell_body, Vector3(0, -0.416, 0), Vector3(0.073, 0.09, 0.072), metal, 11)
	cone = Node3D.new()
	cone.position = CONE
	add_child(cone)
	Art.pebble(cone, Vector3(0, 0.24, 0), Vector3(0.18, 0.27, 0.17), Art.dye("b57543", 0.20), 13)
	for i in 14:
		var angle := float(i) * 2.399963
		var radius := 0.126 * sin((float(i) + 1) / 15.0 * PI) + 0.037
		var p := Vector3(cos(angle) * radius, 0.09 + 0.026 * i, sin(angle) * radius)
		var scale := Art.pebble(cone, p, Vector3(0.085, 0.056, 0.095), Art.dye("d39651" if i % 3 == 1 else "9b653a"), 8)
		scale.rotation.y = angle
	cone.hide()
	var stone := Art.dye("aa9a83")
	Art.wash(self, FRAGMENT + Vector3(0, -0.026, -0.5), Vector2(4.3, 2.75), Color(0.38, 0.32, 0.25, 0.33))
	Art.pebble(self, FRAGMENT + Vector3(0, 0.13, -0.19), Vector3(1.03, 0.27, 0.72), stone, 11)
	for side in [-1.0, 1.0]:
		var p := FRAGMENT + Vector3(1.20 * side, 0.46, -0.36)
		var obelisk := Art.pebble(self, p, Vector3(0.32, 0.97, 0.29), Art.dye("8f8773"), 9)
		obelisk.rotation.z = 0.20 * side
		Art.stem(self, p + Vector3(0, 0.22, 0.20), p + Vector3(0.11 * side, 0.45, 0.15), 0.030, 0.018, Art.dye("d2ac76"))
	fragment = Node3D.new()
	fragment.hide()
	add_child(fragment)
	Art.diamond(fragment, Vector3(0, 0.76, 0), Vector3(0.198, 0.334, 0.15), Art.dye("f4cb68", 0.20, 0.57))
	Art.diamond(fragment, Vector3(0.29, 0.67, -0.06), Vector3(0.049, 0.069, 0.040), Art.dye("ffdda1", 0, 0.78))
	Art.diamond(fragment, Vector3(-0.19, 0.96, 0.12), Vector3(0.042, 0.059, 0.040), Art.dye("ffdda1", 0, 0.78))


func _resin() -> void:
	var sap := Art.dye("e0a45c", 0.18, 0.52)
	var drip := Art.dye("b6763b", 0.26, 0.34)
	for i in RESIN_SPOTS.size():
		var source := Node3D.new()
		source.name = "Pine resin %d" % (i + 1)
		source.position = RESIN_SPOTS[i]
		add_child(source)
		Art.wash(source, Vector3(0, -0.020, 0), Vector2(1.06, 0.94), Color(0.44, 0.32, 0.15, 0.33))
		Art.pebble(source, Vector3(-0.11, 0.031, 0.05), Vector3(0.083, 0.052, 0.079), sap, 9)
		Art.pebble(source, Vector3(0.04, 0.053, -0.03), Vector3(0.112, 0.079, 0.104), sap, 10)
		Art.pebble(source, Vector3(0.13, 0.026, 0.09), Vector3(0.062, 0.043, 0.058), sap, 8)
		Art.pebble(source, Vector3(-0.03, 0.019, 0.14), Vector3(0.049, 0.036, 0.055), sap, 8)
		Art.stem(source, Vector3(0.035, 0.118, -0.018), Vector3(0.012, 0.004, 0.012), 0.013, 0.035, drip, 7)
		resin_sources.append(source)
		resin_taken.append(false)


func nearest_resin(at: Vector3, within: float) -> int:
	var found := -1
	var best := within
	for i in resin_sources.size():
		if resin_taken[i]:
			continue
		var gap := Vector2(at.x - resin_sources[i].position.x, at.z - resin_sources[i].position.z).length()
		if gap <= best:
			best = gap
			found = i
	return found


func take_resin(index: int) -> void:
	if index < 0 or index >= resin_sources.size() or resin_taken[index]:
		return
	resin_taken[index] = true
	var source := resin_sources[index]
	var shrink := create_tween()
	shrink.tween_property(source, "scale", Vector3.ONE * 0.08, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	shrink.tween_callback(source.hide)


func plant_scent(at: Vector3, lift := 0.0) -> Node3D:
	var mark := Node3D.new()
	mark.name = "Own scent"
	mark.position = Vector3(at.x, lift, at.z)
	add_child(mark)
	var ring := Art.wash(mark, Vector3(0, 0.036, 0), Vector2(1.24, 1.12), Color(0.87, 0.59, 0.25, 0.66), 1)
	ring.name = "Scent ring"
	Art.wash(mark, Vector3(0.03, 0.030, -0.02), Vector2(0.66, 0.60), Color(0.72, 0.45, 0.18, 0.45))
	var bead := Art.pebble(mark, Vector3(0, 0.049, 0), Vector3(0.089, 0.024, 0.083), Art.dye("c98f4c", 0.10, 0.33), 9)
	bead.name = "Scent bead"
	var drop := Art.dye("e7ac61", 0.14, 0.62)
	for i in 3:
		var angle := 1.7 + float(i) * 2.1
		Art.pebble(mark, Vector3(cos(angle) * 0.22, 0.022, sin(angle) * 0.19), Vector3(0.041, 0.020, 0.038), drop, 7)
	mark.set_meta(&"ring", ring)
	scent_marks.append(mark)
	return mark


func clear_scent() -> void:
	for mark in scent_marks:
		mark.queue_free()
	scent_marks.clear()


func restore_resin() -> void:
	clear_scent()
	for i in resin_sources.size():
		resin_taken[i] = false
		resin_sources[i].scale = Vector3.ONE
		resin_sources[i].show()


func _reed_pocket(at: Vector3, factor: float, count: int, gold: bool) -> void:
	for i in count:
		var a := _rand.randf_range(-PI, PI)
		var radial := Vector3(cos(a), 0, sin(a))
		var root := at + radial * _rand.randf_range(0.04, 0.41) * factor
		var height := _rand.randf_range(0.16, 0.62) * factor
		var lean := radial * _rand.randf_range(0.066, 0.41) * factor
		var ink := Color("83814f").lerp(Color("a9a367"), _rand.randf())
		if gold and i % 3 == 0:
			ink = Color("a08751").lerp(Color("c59357"), _rand.randf())
		var index := _reeds_verts.size()
		var width := _rand.randf_range(0.021, 0.052) * factor
		for n in 6:
			var t := float(n) / 5.0
			var mid := root + Vector3.UP * (height * t) + lean * t * t
			var side := Vector3(-radial.z, 0.16, radial.x) * (sin(PI * t) * 0.83 + (1.0 - t) * 0.39 + 0.014) * width
			_reeds_verts.append(mid - side)
			_reeds_verts.append(mid + side)
			_reeds_uv.append(Vector2(0, t))
			_reeds_uv.append(Vector2(1, t))
			_reeds_color.append(ink.darkened((1.0 - t) * 0.18))
			_reeds_color.append(ink.lightened(t * 0.12))
			if n < 5:
				var j := index + 2 * n
				_reeds_indices.append_array(PackedInt32Array([j, j+1, j+2, j+1, j+3, j+2]))
		if gold and i % 7 == 0:
			Art.pebble(self, root + Vector3.UP * (height * 1.01) + lean, Vector3(0.033, 0.117, 0.032) * factor, Art.dye("bd8957"), 7).rotation.z = cos(a) * 0.46


func _finish_reeds() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _reeds_verts
	arrays[Mesh.ARRAY_TEX_UV] = _reeds_uv
	arrays[Mesh.ARRAY_COLOR] = _reeds_color
	arrays[Mesh.ARRAY_INDEX] = _reeds_indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := ShaderMaterial.new()
	mat.shader = REEDS
	Art.mesh_at(self, mesh, Vector3.ZERO, mat).name = "Reeds painted in 3D"
	_reeds_verts.clear()
	_reeds_uv.clear()
	_reeds_color.clear()
	_reeds_indices.clear()


func _trail(waypoints: Array[Vector3], ink: Color, dotted: bool) -> Node3D:
	var mark := Node3D.new()
	add_child(mark)
	var curve := Curve3D.new()
	for i in waypoints.size():
		var tangent := (waypoints[mini(waypoints.size() - 1, i + 1)] - waypoints[maxi(0, i - 1)]) * 0.19
		curve.add_point(waypoints[i], -tangent, tangent)
	var d := 0.0
	var mat := Art.dye(ink.to_html(false), 0.24, 0.28)
	while d < curve.get_baked_length():
		var p := curve.sample_baked(d)
		var aim := (curve.sample_baked(d + 0.11) - p).normalized()
		var mark_mesh := Art.pebble(mark, p + Vector3.UP * 0.016, Vector3(0.057, 0.014, 0.058 if dotted else 0.13), mat, 8)
		mark_mesh.rotation.y = atan2(aim.x, aim.z)
		d += 0.30 if dotted else 0.34
	mark.hide()
	return mark


func show_trails(bell_active: bool, cone_active: bool, source: Vector3, breathing := false) -> void:
	_switch_trail(bell_trail, bell_active, source)
	_switch_trail(cone_trail, cone_active, source)
	for i in scent_marks.size():
		var ring := scent_marks[i].get_meta(&"ring") as MeshInstance3D
		if not is_instance_valid(ring):
			continue
		var pulse := 0.5 + 0.5 * sin(_time * 2.35 + float(i) * 1.9)
		var mat := ring.material_override as ShaderMaterial
		mat.set_shader_parameter("opacity", 0.34 + (0.30 + 0.24 * pulse if breathing else 0.0))
		ring.scale = Vector3.ONE * (1.0 + (0.045 + 0.05 * pulse) * (1.0 if breathing else 0.4))


func _switch_trail(container: Node3D, active: bool, source: Vector3) -> void:
	container.visible = active
	if active:
		for node: Node3D in container.get_children():
			node.visible = _scented(node, source)


func _scented(node: Node3D, source: Vector3) -> bool:
	if node.position.distance_squared_to(source) < 43.0:
		return true
	for mark in scent_marks:
		if node.position.distance_squared_to(mark.position) < SCENT_REACH:
			return true
	return false


func ring_bell() -> void:
	_bell_t = 0.0


func open_bridge(open: bool) -> void:
	_barrier.visible = not open
	_gate_lock.get_child(0).set_deferred("disabled", open)


func _process(delta: float) -> void:
	_time += delta
	_bell_t += delta
	_bell_body.rotation.x = sin(_bell_t * 15.0) * maxf(0.0, 1.0 - _bell_t / 1.30) * 0.44
	if fragment.visible:
		fragment.position = FRAGMENT + Vector3(0, sin(_time * 2.79) * 0.076, 0)
		fragment.rotation.y = _time * 1.25
	if cone.visible:
		cone.rotation.y = _time * 0.64
	for i in resin_sources.size():
		if resin_taken[i]:
			continue
		var breathe := 1.0 + 0.052 * sin(_time * 2.15 + float(i) * 1.7)
		resin_sources[i].scale = Vector3(breathe, 1.0 + (breathe - 1.0) * 1.4, breathe)

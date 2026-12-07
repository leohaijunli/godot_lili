extends Node3D
## Revolved ceramic base, wool cushion, and a ring of inset stitches.

const PLINTH_SHADER = preload("res://materials/plinth.gdshader")

func _ready() -> void:
	var ceramic := ShaderMaterial.new()
	ceramic.shader = PLINTH_SHADER
	ceramic.set_shader_parameter("ceramic", true)
	_add_piece("Pressed clay base", ceramic, PackedVector2Array([
		Vector2(0, -0.278), Vector2(1.49, -0.278), Vector2(1.55, -0.275),
		Vector2(1.598, -0.269), Vector2(1.628, -0.255), Vector2(1.646, -0.235),
		Vector2(1.651, -0.212), Vector2(1.644, -0.188), Vector2(1.626, -0.170),
		Vector2(1.58, -0.152), Vector2(1.45, -0.143), Vector2(0, -0.143),
	]))
	var felt := ShaderMaterial.new()
	felt.shader = PLINTH_SHADER
	_add_piece("Pinched wool cushion", felt, PackedVector2Array([
		Vector2(0, -0.184), Vector2(1.45, -0.184), Vector2(1.555, -0.179),
		Vector2(1.621, -0.168), Vector2(1.668, -0.145), Vector2(1.693, -0.114),
		Vector2(1.700, -0.082), Vector2(1.688, -0.053), Vector2(1.655, -0.031),
		Vector2(1.611, -0.015), Vector2(1.537, -0.003), Vector2(1.444, 0.004),
		Vector2(1.188, 0.008), Vector2(0, 0.008),
	]))
	_add_stitches()


func _add_piece(label: String, material: Material, profile: PackedVector2Array) -> void:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = _lathe(profile)
	instance.material_override = material
	add_child(instance)


func _lathe(profile: PackedVector2Array) -> ArrayMesh:
	const SIDES := 160
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in profile.size():
		var a := (profile[i] - profile[maxi(i - 1, 0)]).normalized()
		var b := (profile[mini(i + 1, profile.size() - 1)] - profile[i]).normalized()
		var t := (a + b).normalized()
		for j in SIDES:
			var angle := TAU * float(j) / SIDES
			var x := cos(angle)
			var z := sin(angle)
			points.append(Vector3(profile[i].x * x, profile[i].y, profile[i].x * z))
			normals.append(Vector3(t.y * x, -t.x, t.y * z))
			if i + 1 < profile.size():
				var here := i * SIDES + j
				var next := i * SIDES + (j + 1) % SIDES
				indices.append_array(PackedInt32Array([here, next, here + SIDES, next, next + SIDES, here + SIDES]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add_stitches() -> void:
	var stitch := CapsuleMesh.new()
	stitch.height = 0.066
	stitch.radius = 0.0067
	stitch.radial_segments = 8
	stitch.rings = 3
	var thread := StandardMaterial3D.new()
	thread.vertex_color_use_as_albedo = true
	thread.roughness = 0.96
	stitch.material = thread
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = stitch
	batch.instance_count = 112
	for i in batch.instance_count:
		var a := float(i) * TAU / batch.instance_count
		var radial := Vector3(cos(a), 0, sin(a))
		var tangent := (Vector3(-sin(a), 0, cos(a)) + radial * sin(float(i) * 3.23) * 0.105).normalized()
		var radius := 1.564 + sin(float(i) * 2.91) * 0.008
		var origin := radial * radius + Vector3.UP * (-0.001 + sin(float(i) * 2.91) * 0.0018)
		batch.set_instance_transform(i, Transform3D(Basis(tangent.cross(Vector3.UP), tangent, Vector3.UP), origin))
		batch.set_instance_color(i, Color("b3ad86").lerp(Color("e3d3a3"), 0.46 + sin(float(i) * 0.73) * 0.24))
	var embroidery := MultiMeshInstance3D.new()
	embroidery.name = "Hand stitches"
	embroidery.multimesh = batch
	embroidery.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(embroidery)

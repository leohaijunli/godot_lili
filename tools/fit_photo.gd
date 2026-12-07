extends SceneTree
## Offline frontal landmark fit and photo-guided pigment. No photo leaves this project.
## godot --headless --path . --script res://tools/fit_photo.gd

const POSE_TARGET := Vector3(0.065, 2.10, 0.238)
const POSE_DIRECTION := Vector3(0.482, 0.098, 0.871)
const PORTRAIT_CENTER := Vector2(410.0, 480.0)
const PIXELS_PER_UNIT := 960.0 / 3.46
const PHOTO_SHIFT := Vector2(56, 60)
const PHOTO_SIZE := Vector2i(992, 1323)
const CROP_START := Vector2i(198, 89)
const CROP_SIZE := Vector2i(437, 670)
const KERNEL_WIDTH := 99.0

# (portrait render x, y, original photo x, y). The support is broad between landmarks
# so the fit adjusts the anatomy rather than making little dents in the surface.
const POINTS := [
	Vector4(255, 59, 305, 125), # far ear tip
	Vector4(456, 41, 480, 105), # near ear tip
	Vector4(199, 148, 252, 205), # far outer ear fold
	Vector4(510, 142, 563, 199), # near outer ear fold
	Vector4(347, 148, 403, 218), # crown between ears
	Vector4(174, 269, 223, 333), # far temple
	Vector4(559, 252, 602, 323), # near temple
	Vector4(238, 344, 294, 401), # far pupil
	Vector4(448, 335, 506, 385), # near pupil
	Vector4(345, 347, 400, 416), # centre of stop
	Vector4(167, 423, 234, 468), # far cheek silhouette
	Vector4(570, 422, 611, 469), # near cheek silhouette
	Vector4(332, 411, 400, 463), # bridge above nose
	Vector4(319, 506, 385, 559), # tip of nose
	Vector4(254, 514, 327, 564), # far nostril wing
	Vector4(377, 511, 447, 559), # near nostril wing
	Vector4(314, 545, 383, 601), # lower edge of nose
	Vector4(226, 564, 297, 624), # far flew side
	Vector4(465, 550, 510, 606), # near flew side
	Vector4(272, 660, 331, 739), # far flew tip
	Vector4(417, 648, 484, 718), # near flew tip
	Vector4(330, 609, 397, 683), # between the two flews
]

# Silhouette from the image, including cropped ears and drooping lips. Eroded
# by several source pixels before sampling, so no room or people get projected.
const FACE_HULL_POINTS := [
	Vector2(305, 122), Vector2(305, 152), Vector2(322, 194), Vector2(328, 223),
	Vector2(366, 217), Vector2(414, 215), Vector2(465, 214), Vector2(470, 183),
	Vector2(479, 151), Vector2(474, 104), Vector2(492, 106), Vector2(507, 129),
	Vector2(528, 161), Vector2(555, 187), Vector2(579, 216), Vector2(602, 258),
	Vector2(607, 289), Vector2(612, 313), Vector2(599, 335), Vector2(607, 387),
	Vector2(614, 440), Vector2(616, 479), Vector2(603, 512), Vector2(582, 549),
	Vector2(558, 584), Vector2(530, 621), Vector2(516, 658), Vector2(503, 696),
	Vector2(492, 717), Vector2(473, 732), Vector2(453, 719), Vector2(431, 698),
	Vector2(399, 684), Vector2(366, 693), Vector2(350, 722), Vector2(334, 743),
	Vector2(317, 740), Vector2(305, 717), Vector2(298, 674), Vector2(298, 621),
	Vector2(292, 580), Vector2(272, 550), Vector2(248, 519), Vector2(235, 482),
	Vector2(229, 441), Vector2(227, 395), Vector2(222, 363), Vector2(217, 345),
	Vector2(214, 325), Vector2(225, 303), Vector2(229, 261), Vector2(244, 223),
	Vector2(263, 186), Vector2(284, 145),
]

var _head_pose: Transform3D
var _right: Vector3
var _up: Vector3
var _right_local: Vector3
var _up_local: Vector3
var _forward_local: Vector3
var _coefficients: PackedVector2Array
var _face_hull := PackedVector2Array(FACE_HULL_POINTS)
var _failed := false


func _initialize() -> void:
	var original := Image.load_from_file(ProjectSettings.globalize_path("res://lili.jpg"))
	if original == null or original.is_empty():
		printerr("The frontal fit needs res://lili.jpg")
		quit(1)
		return
	if original.get_size() != PHOTO_SIZE:
		if absf(float(original.get_width()) / original.get_height() - float(PHOTO_SIZE.x) / PHOTO_SIZE.y) > 0.012:
			printerr("Reference aspect ratio differs from the calibrated photo; update the landmarks first.")
			quit(1)
			return
		original.resize(PHOTO_SIZE.x, PHOTO_SIZE.y, Image.INTERPOLATE_LANCZOS)
	var dog := (load("res://scenes/lili.tscn") as PackedScene).instantiate()
	var head := dog.get_node("Head") as Node3D
	_head_pose = head.transform
	var direction := POSE_DIRECTION.normalized()
	_right = Vector3(direction.z, 0, -direction.x).normalized()
	_up = direction.cross(_right).normalized()
	_right_local = _head_pose.basis.inverse() * _right
	_up_local = _head_pose.basis.inverse() * _up
	_forward_local = _head_pose.basis.inverse() * direction
	_coefficients = _fit_offsets()
	if _coefficients.is_empty():
		dog.free()
		quit(1)
		return
	_fit_mesh(head.get_node("Face") as MeshInstance3D, "ink_head")
	_fit_mesh(head.get_node("Nose") as MeshInstance3D, "ink_nose")
	_fit_mesh(head.get_node("EyeNegative") as MeshInstance3D, "ink_eye_negative")
	_fit_mesh(head.get_node("EyePositive") as MeshInstance3D, "ink_eye_positive")
	dog.free()
	_bake_pigment(original)
	print("Front-facing local projection: ", _forward_local)
	quit(int(_failed))


func _fit_offsets() -> PackedVector2Array:
	var rows: Array[PackedFloat64Array] = []
	var n := POINTS.size()
	for i in n:
		var origin: Vector4 = POINTS[i]
		var src := Vector2(origin.x, origin.y)
		var delta := Vector2(origin.z, origin.w) - src - PHOTO_SHIFT
		var row := PackedFloat64Array()
		row.resize(n + 2)
		for j in n:
			var other: Vector4 = POINTS[j]
			row[j] = _kernel(src.distance_squared_to(Vector2(other.x, other.y))) + (0.036 if i == j else 0.0)
		row[n] = delta.x
		row[n + 1] = delta.y
		rows.append(row)
	for col in n:
		var best := col
		for j in range(col + 1, n):
			if absf(rows[j][col]) > absf(rows[best][col]):
				best = j
		var temp := rows[col]
		rows[col] = rows[best]
		rows[best] = temp
		var divisor := rows[col][col]
		if absf(divisor) < 0.00001:
			push_error("Landmark fit is singular")
			return PackedVector2Array()
		var pivot := rows[col]
		for j in range(col, n + 2):
			pivot[j] /= divisor
		rows[col] = pivot
		for i in n:
			if i == col:
				continue
			var row := rows[i]
			var gain := row[col]
			for j in range(col, n + 2):
				row[j] -= gain * pivot[j]
			rows[i] = row
	var answer := PackedVector2Array()
	for i in n:
		answer.append(Vector2(rows[i][n], rows[i][n + 1]))
	return answer


func _kernel(radius_sq: float) -> float:
	return exp(-radius_sq / (KERNEL_WIDTH * KERNEL_WIDTH))


func _preview_pixel(face_point: Vector3) -> Vector2:
	var offset := _head_pose * face_point - POSE_TARGET
	return PORTRAIT_CENTER + Vector2(offset.dot(_right), -offset.dot(_up)) * PIXELS_PER_UNIT


func _warp(face_point: Vector3) -> Vector3:
	var forward := smoothstep(-0.39, 0.15, face_point.z)
	var ear := smoothstep(0.62, 1.04, face_point.y)
	var weight := maxf(forward, ear)
	if weight < 0.001:
		return face_point
	var pixel := _preview_pixel(face_point)
	var delta := Vector2.ZERO
	for i in POINTS.size():
		var point: Vector4 = POINTS[i]
		delta += _coefficients[i] * _kernel(pixel.distance_squared_to(Vector2(point.x, point.y)))
	delta = delta.limit_length(36.0) * weight / PIXELS_PER_UNIT
	return face_point + _right_local * delta.x - _up_local * delta.y


func _fit_mesh(instance: MeshInstance3D, label: String) -> void:
	var to_face := instance.transform
	var from_face := to_face.affine_inverse()
	var arrays := instance.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var paint_uv := PackedVector2Array()
	paint_uv.resize(verts.size())
	var eye := label.begins_with("ink_eye_")
	var far_eye := label.ends_with("negative")
	var eye_rotation := Basis(Vector3.BACK, 0.099 if far_eye else -0.118) if eye else Basis.IDENTITY
	var aperture := Vector3(0.958, 1.105, 1.0) if far_eye else Vector3(0.980, 1.062, 1.0)
	const E := 0.003
	for i in verts.size():
		var vertex := verts[i]
		var normal := normals[i]
		if eye:
			# The far and near eye openings have different outlines in the original.
			vertex = eye_rotation * (vertex * aperture) + Vector3(0, 0, 0.006)
			normal = (eye_rotation * (normal / aperture)).normalized()
		var p := to_face * vertex
		var warped := _warp(p)
		var dx := (_warp(p + Vector3(E, 0, 0)) - warped) / E
		var dy := (_warp(p + Vector3(0, E, 0)) - warped) / E
		var dz := (_warp(p + Vector3(0, 0, E)) - warped) / E
		var jacobian := Basis(dx, dy, dz)
		if absf(jacobian.determinant()) > 0.08:
			var n := to_face.basis * normal
			normals[i] = (from_face.basis * (jacobian.inverse().transposed() * n)).normalized()
		verts[i] = from_face * warped
		var photo := _preview_pixel(warped) + PHOTO_SHIFT
		paint_uv[i] = (photo - Vector2(CROP_START) + Vector2(0.5, 0.5)) / Vector2(CROP_SIZE)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = paint_uv
	var fitted := ArrayMesh.new()
	fitted.resource_name = label
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_save(fitted, label)


func _bake_pigment(source: Image) -> void:
	var soft := source.duplicate() as Image
	soft.resize(397, 529, Image.INTERPOLATE_LANCZOS)
	soft.resize(PHOTO_SIZE.x, PHOTO_SIZE.y, Image.INTERPOLATE_BILINEAR)
	var map := Image.create_empty(CROP_SIZE.x, CROP_SIZE.y, false, Image.FORMAT_RGBA8)
	for y in CROP_SIZE.y:
		for x in CROP_SIZE.x:
			var photo := CROP_START + Vector2i(x, y)
			var p := Vector2(photo)
			if not Geometry2D.is_point_in_polygon(p, _face_hull):
				continue
			var border := _border_coverage(p)
			if border <= 0.0:
				continue
			# Keep the brow and sockets, but defer the eyes and rubber nose to real meshes.
			var eyes := maxf(
				_cutout(p, Vector2(293, 401), Vector2(28, 25)),
				_cutout(p, Vector2(505, 384), Vector2(29, 22))
			)
			var nose := _cutout(p, Vector2(384, 553), Vector2(58, 42))
			var coverage := border * (1.0 - maxf(eyes, nose))
			if coverage < 0.004:
				continue
			var rgb := soft.get_pixelv(photo).lerp(source.get_pixelv(photo), 0.40)
			var brightness := 0.22 * rgb.r + 0.68 * rgb.g + 0.10 * rgb.b
			var value := pow(clampf((brightness - 0.108) / 0.568, 0.0, 1.0), 0.90)
			var pigment := Color("43312d").lerp(Color("d7ad80"), value).lerp(rgb.lightened(0.065), 0.28)
			pigment.a = coverage
			map.set_pixel(x, y, pigment)
	map.generate_mipmaps()
	_save(ImageTexture.create_from_image(map), "ink_face_pigment")


func _cutout(point: Vector2, center: Vector2, radius: Vector2) -> float:
	return 1.0 - smoothstep(0.77, 1.43, ((point - center) / radius).length())


func _border_coverage(p: Vector2) -> float:
	var nearest := 10000.0
	for i in _face_hull.size():
		var a := _face_hull[i]
		var b := _face_hull[(i + 1) % _face_hull.size()]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		nearest = minf(nearest, p.distance_squared_to(q))
	return smoothstep(3.2, 14.2, sqrt(nearest))


func _save(resource: Resource, label: String) -> void:
	var path := "res://art/%s.res" % label
	var error := ResourceSaver.save(resource, path, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		_failed = true
		push_error("Could not write %s: %s" % [path, error_string(error)])
	else:
		print("Baked ", path)

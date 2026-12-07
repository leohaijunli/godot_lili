extends SceneTree
## Offline sculpt. Rebuild with: godot --headless --path . --script res://tools/bake_lili.gd
## +Y is up, +Z is forward. Head and nose are sampled in their own pivot spaces.

const EDGES := [
	Vector2i(0, 1), Vector2i(2, 3), Vector2i(4, 5), Vector2i(6, 7),
	Vector2i(0, 2), Vector2i(1, 3), Vector2i(4, 6), Vector2i(5, 7),
	Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 6), Vector2i(3, 7),
]

var _failed := false


func _initialize() -> void:
	if OS.get_cmdline_user_args().has("adventure"):
		_bake_running_pose()
		quit(int(_failed))
		return
	var body := _surface_nets(_body, Vector3(-1.23, -0.08, -1.65), Vector3(1.23, 2.78, 1.13), 0.024)
	var head := _surface_nets(_head, Vector3(-0.93, -0.99, -0.91), Vector3(0.93, 1.39, 1.35), 0.017)
	_save("body", body)
	_save("head", head)
	_save("nose", _surface_nets(_nose, Vector3(-0.37, -0.23, -0.25), Vector3(0.37, 0.24, 0.25), 0.008))
	_save("eye", _eye())
	_save("body_nap", _felt_lint(body, false, 46513))
	_save("head_nap", _felt_lint(head, true, 61321))
	quit(int(_failed))


func _save(label: String, mesh: ArrayMesh) -> void:
	mesh.resource_name = "Lili / " + label.capitalize()
	var error := ResourceSaver.save(mesh, "res://art/%s.res" % label, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		_failed = true
		push_error("Cannot save %s: %s" % [label, error_string(error)])
	else:
		print("%s: %d vertices, %d triangles" % [label, mesh.surface_get_array_len(0), mesh.surface_get_array_index_len(0) / 3])


func _join(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


func _egg(p: Vector3, center: Vector3, radius: Vector3, boxy: float = 0.0) -> float:
	var q := (p - center) / radius
	var q2 := q * q
	var round_sq := q2.x + q2.y + q2.z
	var metric := round_sq
	if boxy > 0.0:
		metric = lerpf(round_sq, sqrt(q2.length_squared()), boxy)
	return (sqrt(metric) - 1.0) * minf(radius.x, minf(radius.y, radius.z))


func _capsule(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t) - lerpf(ra, rb, t)


func _bake_running_pose() -> void:
	# Separate sculpted sleeves meet the trunk inside the shoulders and haunches.
	_save("runner_body", _surface_nets(_runner_body, Vector3(-0.84, 0.65, -1.67), Vector3(0.84, 2.53, 1.43), 0.027))
	_save("runner_fore", _surface_nets(_runner_fore, Vector3(-0.34, -1.52, -0.38), Vector3(0.34, 0.53, 0.58), 0.022))
	_save("runner_hind", _surface_nets(_runner_hind, Vector3(-0.37, -1.50, -0.62), Vector3(0.37, 0.60, 0.56), 0.022))
	_save("runner_tail", _surface_nets(_runner_tail, Vector3(-0.26, -0.28, -1.62), Vector3(0.28, 0.60, 0.30), 0.018))


func _runner_body(p: Vector3) -> float:
	var rib := _egg(p, Vector3(0, 1.396, -0.12), Vector3(0.55, 0.60, 0.94), 0.31)
	var front := _egg(p, Vector3(0, 1.407, 0.52), Vector3(0.537, 0.627, 0.59), 0.22)
	var hips := _egg(p, Vector3(0, 1.39, -0.93), Vector3(0.473, 0.485, 0.558), 0.34)
	var waist := _egg(p, Vector3(0, 1.49, -0.56), Vector3(0.469, 0.403, 0.687), 0.26)
	var neck_point := p
	neck_point.z -= 0.52 * (p.y - 1.82)
	var neck := _egg(neck_point, Vector3(0, 1.79, 0.693), Vector3(0.49, 0.608, 0.54), 0.24)
	return _join(_join(_join(rib, front, 0.17), _join(hips, waist, 0.13), 0.14), neck, 0.175)


func _runner_fore(p: Vector3) -> float:
	var shoulder := _egg(p, Vector3(-0.047, -0.011, -0.04), Vector3(0.270, 0.465, 0.286), 0.25)
	var arm := _capsule(p, Vector3(0, -0.14, -0.043), Vector3(0.017, -0.63, 0.020), 0.178, 0.128)
	var forearm := _capsule(p, Vector3(0.017, -0.63, 0.020), Vector3(0.019, -1.225, 0.081), 0.126, 0.105)
	var foot := _egg(p, Vector3(0.019, -1.294, 0.143), Vector3(0.161, 0.107, 0.219), 0.39)
	return maxf(-1.398 - p.y, _join(_join(shoulder, arm, 0.12), _join(forearm, foot, 0.068), 0.078))


func _runner_hind(p: Vector3) -> float:
	var thigh := _egg(p, Vector3(-0.051, -0.033, 0.044), Vector3(0.268, 0.452, 0.308), 0.20)
	var stifle := _capsule(p, Vector3(0.022, -0.14, 0.041), Vector3(0.021, -0.58, 0.213), 0.194, 0.131)
	var calf := _capsule(p, Vector3(0.021, -0.56, 0.203), Vector3(0.007, -0.992, -0.142), 0.136, 0.094)
	var hock := _capsule(p, Vector3(0.007, -0.956, -0.135), Vector3(0.027, -1.222, -0.080), 0.097, 0.085)
	var foot := _egg(p, Vector3(0.027, -1.272, -0.019), Vector3(0.148, 0.103, 0.194), 0.31)
	return maxf(-1.37 - p.y, _join(_join(_join(thigh, stifle, 0.09), calf, 0.097), _join(hock, foot, 0.070), 0.063))


func _runner_tail(p: Vector3) -> float:
	var root := _capsule(p, Vector3(0, -0.018, 0.11), Vector3(0.006, 0.061, -0.57), 0.139, 0.102)
	var middle := _capsule(p, Vector3(0.006, 0.061, -0.57), Vector3(0.015, 0.197, -1.07), 0.102, 0.068)
	var tip := _capsule(p, Vector3(0.015, 0.197, -1.07), Vector3(-0.008, 0.32, -1.40), 0.067, 0.038)
	return _join(_join(root, middle, 0.041), tip, 0.039)


func _body(pos: Vector3) -> float:
	var y := pos.y
	var p := Vector3(absf(pos.x), y, pos.z)
	var d := _egg(p, Vector3(0, 0.67, -0.65), Vector3(0.662, 0.650, 0.745), 0.28)
	if y > 0.22:
		var q := p
		q.z -= (p.y - 1.17) * 0.30
		d = _join(d, _egg(q, Vector3(0, 1.17, -0.35), Vector3(0.655, 0.876, 0.688), 0.16), 0.18)
		d = _join(d, _egg(p, Vector3(0, 1.52, -0.113), Vector3(0.687, 0.714, 0.642), 0.21), 0.15)
		d = _join(d, _egg(p, Vector3(0, 1.49, 0.210), Vector3(0.570, 0.557, 0.490), 0.25), 0.16)
		if y > 0.97:
			q = p
			q.z -= (p.y - 1.92) * 0.35
			d = _join(d, _egg(q, Vector3(0, 1.92, 0.130), Vector3(0.613, 0.634, 0.563), 0.28), 0.21)
			q = p
			q.z -= (p.y - 1.47) * 0.29
			d = _join(d, _egg(q, Vector3(0.427, 1.502, 0.091), Vector3(0.355, 0.570, 0.465), 0.14), 0.19)
	if y < 1.27:
		var q := p
		q.z += (p.y - 0.477) * 0.32
		d = _join(d, _egg(q, Vector3(0.548, 0.475, -0.710), Vector3(0.372, 0.506, 0.565), 0.28), 0.18)
		d = _join(d, _egg(p, Vector3(0.639, 0.304, -0.413), Vector3(0.249, 0.277, 0.339), 0.10), 0.12)
		d = _join(d, _egg(p, Vector3(0.662, 0.137, -0.271), Vector3(0.235, 0.157, 0.390), 0.47), 0.085)
	if y < 1.76:
		var q := p
		q.x += (p.y - 1.01) * 0.055
		q.z += (p.y - 1.01) * 0.239
		d = _join(d, _egg(q, Vector3(0.474, 1.024, 0.398), Vector3(0.258, 0.561, 0.263), 0.25), 0.145)
		q = p
		q.x -= (p.y - 0.58) * 0.076
		q.z += (p.y - 0.58) * 0.10
		d = _join(d, _egg(q, Vector3(0.444, 0.565, 0.571), Vector3(0.165, 0.558, 0.172), 0.24), 0.112)
	if y < 0.49:
		d = _join(d, _egg(p, Vector3(0.426, 0.252, 0.632), Vector3(0.171, 0.217, 0.177), 0.19), 0.082)
		d = _join(d, _egg(p, Vector3(0.438, 0.129, 0.691), Vector3(0.208, 0.142, 0.245), 0.49), 0.072)
		if p.z > 0.69 and p.x > 0.17:
			for toe in 4:
				var u := float(toe) - 1.5
				var center := Vector3(0.438 + u * 0.094, 0.104, 0.850 - u * u * 0.012 - u * 0.012)
				d = _join(d, _egg(p, center, Vector3(0.066, 0.094, 0.141), 0.34), 0.021)
		if pos.x < 0.02 and pos.z < -0.94:
			# A short tail tucked around the far haunch; the photo does not show the back.
			var tail := _capsule(pos, Vector3(-0.37, 0.36, -1.198), Vector3(-0.65, 0.23, -1.343), 0.164, 0.133)
			tail = _join(tail, _capsule(pos, Vector3(-0.65, 0.23, -1.343), Vector3(-0.89, 0.15, -1.249), 0.133, 0.105), 0.082)
			tail = _join(tail, _capsule(pos, Vector3(-0.89, 0.15, -1.249), Vector3(-1.025, 0.13, -1.11), 0.105, 0.062), 0.059)
			d = _join(d, tail, 0.077)
	return -_join(-d, y - 0.009, 0.035)


func _ear(p: Vector3, side: float) -> float:
	var x := side * p.x
	var height := 0.811 if side > 0.0 else 0.771
	var t := clampf((p.y - 0.451) / height, 0.0, 1.0)
	# Inner edge is nearly straight. The outside edge tapers inward, not outward.
	var inner := 0.271 + (0.046 if side > 0.0 else 0.076) * t
	var root_inset := (1.0 - smoothstep(0.424, 0.712, p.y)) * 0.191
	var outer := 0.784 - (0.401 if side > 0.0 else 0.367) * t + 0.035 * sin(PI * t) - root_inset
	var center := (inner + outer) * 0.5
	var half_width := (outer - inner) * 0.5
	var u := (x - center) / half_width
	var dip := 0.052 * sin(PI * t) * (1.0 - minf(u * u, 1.0))
	var mid_z := 0.145 - 0.240 * t + 0.28 * (x - center) - dip - root_inset * 0.28
	var thickness := 0.122 * (1.0 - t) + 0.033
	var shell := (Vector2(u, (p.z - mid_z) / thickness).length() - 1.0) * minf(thickness, half_width)
	return -_join(-shell, minf(p.y - 0.424, 0.451 + height - p.y), 0.029)


func _head(pos: Vector3) -> float:
	var p := Vector3(absf(pos.x), pos.y, pos.z)
	var skull := p
	skull.x /= 1.0 + 0.038 * smoothstep(0.25, 0.63, p.y) - 0.107 * (1.0 - smoothstep(-0.60, -0.07, p.y))
	var d := _egg(skull, Vector3(0, 0.301, -0.093), Vector3(0.678, 0.581, 0.634), 0.59)
	d = _join(d, _egg(p, Vector3(0, 0.228, -0.285), Vector3(0.563, 0.546, 0.423), 0.27), 0.11)
	d = _join(d, _egg(p, Vector3(0.474, -0.078, 0.136), Vector3(0.243, 0.454, 0.449), 0.29), 0.139)
	d = _join(d, _egg(p, Vector3(0.391, -0.277, 0.252), Vector3(0.244, 0.348, 0.412), 0.29), 0.149)
	d = _join(d, _egg(p, Vector3(0.371, 0.326, 0.425), Vector3(0.238, 0.123, 0.143), 0.16), 0.076)
	if p.y > 0.34 and p.x > 0.17:
		d = _join(d, _ear(pos, 1.0 if pos.x >= 0.0 else -1.0), 0.078)
	if p.z > 0.09 and p.y < 0.51:
		var bridge := p
		bridge.z += (p.y + 0.157) * 0.86
		d = _join(d, _egg(bridge, Vector3(0, -0.156, 0.683), Vector3(0.259, 0.415, 0.335), 0.38), 0.098)
		d = _join(d, _egg(p, Vector3(0, -0.319, 0.800), Vector3(0.278, 0.279, 0.386), 0.55), 0.106)
		d = _join(d, _egg(p, Vector3(0, -0.483, 0.758), Vector3(0.303, 0.291, 0.355), 0.51), 0.108)
		var jowl := p
		jowl.x += (p.y + 0.502) * 0.122
		jowl.z += (-p.y - 0.45) * 0.23
		var offset := -0.017 if pos.x < 0.0 else 0.0
		d = _join(d, _egg(jowl, Vector3(0.211, -0.453 + offset, 0.784), Vector3(0.205, 0.385, 0.363), 0.42), 0.105)
		d = _join(d, _egg(jowl, Vector3(0.229, -0.718 + offset, 0.818), Vector3(0.122, 0.167, 0.228), 0.35), 0.075)
		d = _join(d, _egg(p, Vector3(0, -0.535, 0.463), Vector3(0.323, 0.228, 0.405), 0.38), 0.097)
		# Lower lip is recessed between long flews; the front lobes are not a smile line.
		var notch_width := lerpf(0.031, 0.124, smoothstep(-0.616, -0.869, p.y))
		var notch := maxf(p.x - notch_width, maxf(p.y + 0.622, 0.795 + p.x * 0.31 - p.z))
		d = -_join(-d, notch, 0.046)
		var mouth_y := -0.671 + 0.150 * smoothstep(0.271, 0.583, p.x) + 0.046 * smoothstep(0.91, 0.55, p.z)
		var crease := maxf(absf(p.y - mouth_y) - 0.010, maxf(0.304 - p.x, maxf(0.553 - p.z, p.z - 0.891)))
		d = -_join(-d, crease, 0.025)
		if p.y < -0.28 and p.z > 0.91:
			var philtrum := _egg(p, Vector3(0, -0.493, 1.137), Vector3(0.033, 0.140, 0.078))
			d = -_join(-d, philtrum, 0.035)
	if p.y > 0.039 and p.y < 0.421 and p.z > 0.31:
		var dx := p.x - 0.383
		var eye_q := Vector3(dx, p.y - 0.224 - dx * 0.16, p.z - 0.523 + dx * 0.31)
		var socket := _egg(eye_q, Vector3.ZERO, Vector3(0.119, 0.074, 0.094), 0.09)
		d = -_join(-d, socket, 0.029)
	return d


func _nose(p: Vector3) -> float:
	var ax := absf(p.x)
	var width := 0.237 * (1.0 + 0.085 * clampf(p.y / 0.162, -1.0, 1.0))
	var q := Vector3(p.x, p.y, p.z - 0.006 + 0.114 * ax + 0.22 * p.y)
	var d := _egg(q, Vector3.ZERO, Vector3(width, 0.164, 0.150), 0.35)
	d = _join(d, _egg(Vector3(ax, p.y, p.z), Vector3(0.128, -0.047, -0.004), Vector3(0.090, 0.102, 0.128), 0.23), 0.046)
	var offset := ax - 0.104
	q = Vector3(offset, p.y + 0.051 - 0.19 * offset, p.z - 0.143 + 0.23 * offset)
	d = -_join(-d, _egg(q, Vector3.ZERO, Vector3(0.062, 0.025, 0.054), 0.17), 0.025)
	return d


func _surface_nets(field: Callable, low: Vector3, high: Vector3, step: float) -> ArrayMesh:
	var dimensions := Vector3i(((high - low) / step).ceil()) + Vector3i.ONE
	var sx := dimensions.x
	var sy := dimensions.y
	var sz := dimensions.z
	var slice := sx * sy
	var samples := PackedFloat32Array()
	samples.resize(slice * sz)
	var cell_vertices := PackedInt32Array()
	cell_vertices.resize(samples.size())
	cell_vertices.fill(-1)
	for z in sz:
		for y in sy:
			var idx := z * slice + y * sx
			var point := low + Vector3(0, y, z) * step
			for x in sx:
				samples[idx + x] = field.call(point)
				point.x += step

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var values := PackedFloat32Array()
	values.resize(8)
	var corners: Array[Vector3] = []
	for i in 8:
		corners.append(Vector3(i & 1, (i >> 1) & 1, i >> 2))
	var offsets := PackedInt32Array([0, 1, sx, sx + 1, slice, slice + 1, slice + sx, slice + sx + 1])
	for z in sz - 1:
		for y in sy - 1:
			for x in sx - 1:
				var idx := z * slice + y * sx + x
				var mask := 0
				for i in 8:
					values[i] = samples[idx + offsets[i]]
					if values[i] < 0.0:
						mask |= 1 << i
				if mask == 0 or mask == 255:
					continue
				var average := Vector3.ZERO
				var crossings := 0
				for edge: Vector2i in EDGES:
					var a := values[edge.x]
					var b := values[edge.y]
					if (a < 0.0) != (b < 0.0):
						average += corners[edge.x].lerp(corners[edge.y], a / (a - b))
						crossings += 1
				var surface := low + (Vector3(x, y, z) + average / float(crossings)) * step
				var e := step * 0.42
				var normal := Vector3(
					float(field.call(surface + Vector3(e, 0, 0))) - float(field.call(surface - Vector3(e, 0, 0))),
					float(field.call(surface + Vector3(0, e, 0))) - float(field.call(surface - Vector3(0, e, 0))),
					float(field.call(surface + Vector3(0, 0, e))) - float(field.call(surface - Vector3(0, 0, e)))
				).normalized()
				cell_vertices[idx] = vertices.size()
				vertices.append(surface)
				normals.append(normal)
				if x == 0 or y == 0 or z == 0:
					continue
				var inside := values[0] < 0.0
				if inside != (values[1] < 0.0):
					_quad(indices, cell_vertices, idx, idx - sx, idx - sx - slice, idx - slice, inside)
				if inside != (values[2] < 0.0):
					_quad(indices, cell_vertices, idx, idx - slice, idx - 1 - slice, idx - 1, inside)
				if inside != (values[4] < 0.0):
					_quad(indices, cell_vertices, idx, idx - 1, idx - sx - 1, idx - sx, inside)
	return _mesh(vertices, normals, indices)


func _quad(indices: PackedInt32Array, cells: PackedInt32Array, i: int, j: int, k: int, l: int, clockwise: bool) -> void:
	var a := cells[i]
	var b := cells[j]
	var c := cells[k]
	var d := cells[l]
	if mini(mini(a, b), mini(c, d)) < 0:
		return
	# Godot front faces use clockwise winding; field gradients point outward.
	if clockwise:
		indices.append(a)
		indices.append(c)
		indices.append(b)
		indices.append(a)
		indices.append(d)
		indices.append(c)
	else:
		indices.append(a)
		indices.append(b)
		indices.append(c)
		indices.append(a)
		indices.append(c)
		indices.append(d)


func _eye() -> ArrayMesh:
	var vertices := PackedVector3Array([Vector3(0, 0, 0.033)])
	var normals := PackedVector3Array([Vector3.FORWARD * -1.0])
	var uv := PackedVector2Array([Vector2(0.5, 0.5)])
	var indices := PackedInt32Array()
	const RINGS := 13
	const SIDES := 48
	for ring in range(1, RINGS + 1):
		var r := float(ring) / RINGS
		for i in SIDES:
			var a := float(i) * TAU / SIDES
			var x := cos(a) * r
			var y := sin(a) * pow(absf(sin(a)), 0.34) * r
			vertices.append(Vector3(x * 0.104, y * 0.066, 0.033 * (1.0 - r * r)))
			normals.append(Vector3(x * 0.61, y * 0.77, 1.0).normalized())
			uv.append(Vector2(x, y) * 0.5 + Vector2(0.5, 0.5))
			var v := 1 + (ring - 1) * SIDES + i
			var next := 1 + (ring - 1) * SIDES + (i + 1) % SIDES
			if ring == 1:
				indices.append_array(PackedInt32Array([0, next, v]))
			else:
				indices.append_array(PackedInt32Array([v - SIDES, next, v, v - SIDES, next - SIDES, next]))
	return _mesh(vertices, normals, indices, uv)


func _felt_lint(surface: ArrayMesh, on_head: bool, seed_value: int) -> ArrayMesh:
	# Sparse pressed strands over a solid sculpture, not a hair/fur simulation.
	var source := surface.surface_get_arrays(0)
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var surface_normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var surface_indices: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var triangles := PackedInt32Array()
	for i in range(0, surface_indices.size(), 3):
		var ia := surface_indices[i]
		var ib := surface_indices[i + 1]
		var ic := surface_indices[i + 2]
		var a := points[ia]
		var ab := points[ib] - a
		var ac := points[ic] - a
		if rng.randf() > ab.cross(ac).length() * (375.0 if on_head else 269.0):
			continue
		var u := rng.randf()
		var v := rng.randf()
		if u + v > 1.0:
			u = 1.0 - u
			v = 1.0 - v
		var p := a + u * ab + v * ac
		if not on_head and p.y < 0.062:
			continue
		# Leave the lids and lips clean; no fibres cross the eye highlights.
		if on_head and p.z > 0.39 and absf(absf(p.x) - 0.383) < 0.135 and absf(p.y - 0.224) < 0.090:
			continue
		var n := (surface_normals[ia] * (1.0 - u - v) + surface_normals[ib] * u + surface_normals[ic] * v).normalized()
		var natural_grain := Vector3(p.x * -0.36, -1.0, 0.11) if on_head else Vector3(p.x * 0.24, -1.0, -p.z * 0.32)
		var t := (natural_grain + Vector3(rng.randf_range(-0.86, 0.86), 0, rng.randf_range(-0.65, 0.65))).slide(n).normalized()
		if t.length_squared() < 0.4:
			continue
		var side := n.cross(t)
		var length := rng.randf_range(0.010, 0.026)
		var height := rng.randf_range(0.002, 0.006) * (0.83 if on_head else 1.0)
		var curl := rng.randf_range(-0.49, 0.49) * length
		var width := rng.randf_range(0.00066, 0.00118)
		var index := verts.size()
		for segment in 4:
			var k := float(segment) / 3.0
			var bow := sin(k * PI)
			var spine := p + t * (k * length) + n * (height * bow + k * 0.0017 - 0.0010) + side * (curl * bow * k)
			var section := (side * 0.76 + n * 0.60) * (width * lerpf(0.96, 0.19, k))
			verts.append(spine - section)
			verts.append(spine + section)
			norms.append(n)
			norms.append(n)
			if segment < 3:
				var j := index + segment * 2
				triangles.append_array(PackedInt32Array([j, j + 1, j + 2, j + 1, j + 3, j + 2]))
	return _mesh(verts, norms, triangles)


func _mesh(vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array, uv := PackedVector2Array()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	if not uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

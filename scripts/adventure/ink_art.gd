extends RefCounted
## Shared, lightly faceted gouache props in world scale.

const GOUACHE = preload("res://materials/adventure/gouache.gdshader")
const WASH = preload("res://materials/adventure/washed_mark.gdshader")
static var _dyes: Dictionary = {}


static func dye(hex: String, strokes := 0.0, glow := 0.0) -> ShaderMaterial:
	var key := "%s/%.2f/%.2f" % [hex, strokes, glow]
	if _dyes.has(key):
		return _dyes[key] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = GOUACHE
	mat.set_shader_parameter("ink", Color(hex))
	mat.set_shader_parameter("strokes", strokes)
	mat.set_shader_parameter("glow", glow)
	_dyes[key] = mat
	return mat


static func mesh_at(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.position = at
	parent.add_child(part)
	return part


static func box(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh_at(parent, shape, at, mat)


static func pebble(parent: Node3D, at: Vector3, radii: Vector3, mat: Material, facets := 12) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = facets
	shape.rings = 5 if facets < 16 else 9
	var part := mesh_at(parent, shape, at, mat)
	part.scale = radii
	return part


static func stem(parent: Node3D, start: Vector3, end: Vector3, root: float, tip: float, mat: Material, facets := 7) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = root
	shape.top_radius = tip
	shape.height = start.distance_to(end)
	shape.radial_segments = facets
	shape.rings = 1
	var part := mesh_at(parent, shape, (start + end) * 0.5, mat)
	part.basis = Basis(Quaternion(Vector3.UP, (end - start).normalized()))
	return part


static func wash(parent: Node3D, at: Vector3, size: Vector2, color: Color, shape := 0) -> MeshInstance3D:
	var surface := PlaneMesh.new()
	surface.size = size
	var mat := ShaderMaterial.new()
	mat.shader = WASH
	mat.set_shader_parameter("ink", color)
	mat.set_shader_parameter("shape", shape)
	return mesh_at(parent, surface, at, mat)


static func barrier(parent: Node3D, at: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.position = at
	wall.collision_layer = 1
	wall.collision_mask = 0
	var coll := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	coll.shape = shape
	wall.add_child(coll)
	parent.add_child(wall)
	return wall


static func diamond(parent: Node3D, at: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	var gem := SphereMesh.new()
	gem.radial_segments = 4
	gem.rings = 2
	gem.radius = 1.0
	gem.height = 2.0
	var node := mesh_at(parent, gem, at, mat)
	node.scale = radii
	return node

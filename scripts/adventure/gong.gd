extends Node3D
## A hand gong on a light frame. The dog's tail does the drumming.

const Art = preload("res://scripts/adventure/ink_art.gd")

var strikes := 0
var _disc: Node3D
var _ring := 0.0
var _time := 0.0


func _ready() -> void:
	var wood := Art.dye("7d6044", 0.55)
	var bronze := Art.dye("c08a4a", 0.28, 0.10)
	var rim := Art.dye("9a6a3a", 0.34, 0.05)
	var cord := Art.dye("a44f3c", 0.24)
	scale = Vector3.ONE * 1.12
	Art.wash(self, Vector3(0, -0.019, 0), Vector2(1.34, 1.06), Color(0.35, 0.27, 0.16, 0.28))
	Art.stem(self, Vector3(-0.44, 0.014, -0.11), Vector3(-0.40, 0.93, -0.02), 0.035, 0.026, wood)
	Art.stem(self, Vector3(0.44, 0.014, -0.11), Vector3(0.40, 0.93, -0.02), 0.035, 0.026, wood)
	Art.stem(self, Vector3(-0.42, 0.92, -0.02), Vector3(0.42, 0.92, -0.02), 0.028, 0.028, wood, 6)
	Art.stem(self, Vector3(-0.31, 0.905, -0.02), Vector3(-0.12, 0.76, 0.0), 0.012, 0.008, cord, 5)
	Art.stem(self, Vector3(0.31, 0.905, -0.02), Vector3(0.12, 0.76, 0.0), 0.012, 0.008, cord, 5)
	_disc = Node3D.new()
	_disc.name = "Bronze face"
	_disc.position = Vector3(0, 0.60, 0.0)
	add_child(_disc)
	var plate := CylinderMesh.new()
	plate.top_radius = 0.272
	plate.bottom_radius = 0.272
	plate.height = 0.036
	plate.radial_segments = 28
	plate.rings = 1
	var face := Art.mesh_at(_disc, plate, Vector3.ZERO, bronze)
	face.rotation.x = PI * 0.5
	Art.pebble(_disc, Vector3(0, 0, 0.026), Vector3(0.090, 0.090, 0.042), rim, 14)
	Art.pebble(_disc, Vector3(0, 0, 0.050), Vector3(0.037, 0.037, 0.022), bronze, 10)
	for i in 3:
		var angle := 1.15 + float(i) * 2.19
		Art.pebble(_disc, Vector3(cos(angle) * 0.176, sin(angle) * 0.176, 0.024), Vector3(0.028, 0.028, 0.017), rim, 8)
	# A short baton leans on the frame, so the gong reads as something to hit.
	var baton := Art.stem(self, Vector3(0.54, 0.016, 0.13), Vector3(0.52, 0.50, 0.06), 0.017, 0.023, wood, 6)
	baton.rotation.z = 0.05


func strike() -> void:
	strikes += 1
	_ring = 1.0


func _process(delta: float) -> void:
	_time += delta
	_ring = maxf(0.0, _ring - delta * 1.85)
	_disc.rotation.x = sin(_time * 24.0) * _ring * 0.17
	_disc.rotation.y = sin(_time * 15.0 + 0.7) * _ring * 0.045
	_disc.position.y = 0.60 - _ring * 0.010

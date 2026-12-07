extends SceneTree
## godot --headless --path . --script res://tools/smoke_test.gd

const Atelier = preload("res://scripts/atelier.gd")
var _issues := 0
var _pets := 0


func _initialize() -> void:
	call_deferred("_verify")


func _verify() -> void:
	root.size = Vector2i(1440, 900)
	var use_felt := OS.get_cmdline_user_args().has("felt")
	var scene_path := "res://scenes/atelier.tscn" if use_felt else "res://scenes/storybook.tscn"
	var packed := load(scene_path) as PackedScene
	if packed == null:
		printerr("Cannot load ", scene_path)
		quit(1)
		return
	var scene := packed.instantiate() as Atelier
	root.add_child(scene)
	scene.dog.idle_motion = false
	scene.dog.petted.connect(func() -> void: _pets += 1)
	await process_frame
	await process_frame
	var original_transform := scene.camera.transform
	var original_size := scene.camera.size
	var original_tilt := scene.dog.head.rotation
	for path in ["SeatedSculpt", "Head/Face", "Head/Nose", "Head/EyeNegative", "Head/EyePositive"]:
		var piece := scene.dog.get_node(path) as MeshInstance3D
		_expect(piece.mesh != null and piece.mesh.get_surface_count() > 0, "Dog mesh missing: " + path)
	if not use_felt:
		var face_mesh := scene.dog.get_node("Head/Face") as MeshInstance3D
		_expect(not face_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2].is_empty(), "Ink face must have calibrated projection coordinates")
		var paint := face_mesh.material_override as ShaderMaterial
		_expect(paint.get_shader_parameter("face_pigment") is Texture2D, "Ink face must have the baked front pigment")

	var face := scene.dog.head.to_global(Vector3(0, 0.10, 0.59))
	var face_pixel := scene.camera.unproject_position(face)
	_mouse(MOUSE_BUTTON_LEFT, face_pixel, true)
	_mouse(MOUSE_BUTTON_LEFT, face_pixel, false)
	await create_timer(0.41).timeout
	_expect(_pets == 1, "A click on the dog sends the pet signal")
	_expect(scene.dog.head.rotation.distance_to(original_tilt) > 0.075, "Pet moves the head")

	var from := Vector2(root.size) * Vector2(0.45, 0.46)
	var to := from + Vector2(190, 32)
	_mouse(MOUSE_BUTTON_LEFT, from, true)
	var drag := InputEventMouseMotion.new()
	drag.position = to
	drag.relative = to - from
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag, true)
	_mouse(MOUSE_BUTTON_LEFT, to, false)
	_mouse(MOUSE_BUTTON_WHEEL_UP, to, true)
	await create_timer(0.31).timeout
	_expect(scene.camera.transform.origin.distance_to(original_transform.origin) > 0.35, "Mouse drag moves the orbit")
	_expect(scene.camera.size < original_size * 0.965, "Wheel zooms in")
	_expect(_pets == 1, "Dragging does not pet the dog")

	var reset_button := scene.hud.get_child(1) as Button
	var rect := reset_button.get_global_rect()
	_mouse(MOUSE_BUTTON_LEFT, rect.get_center(), true)
	_mouse(MOUSE_BUTTON_LEFT, rect.get_center(), false)
	await create_timer(0.55).timeout
	_expect(scene.camera.transform.origin.distance_to(original_transform.origin) < 0.02, "Reset button restores orbit")
	_expect(absf(scene.camera.size - original_size) < 0.01, "Reset button restores zoom")

	var pet_button := scene.hud.get_child(0) as Button
	_mouse(MOUSE_BUTTON_LEFT, pet_button.get_global_rect().get_center(), true)
	_mouse(MOUSE_BUTTON_LEFT, pet_button.get_global_rect().get_center(), false)
	await process_frame
	_expect(_pets == 2, "Pet button sends the pet signal")
	if _issues == 0:
		print("Lili smoke test passed: native meshes, picking, head reaction, orbit, zoom, both buttons.")
	quit(int(_issues > 0))


func _mouse(button: MouseButton, point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = pressed
	event.factor = 1.0
	root.push_input(event, true)


func _expect(passed: bool, label: String) -> void:
	if not passed:
		_issues += 1
		push_error(label)

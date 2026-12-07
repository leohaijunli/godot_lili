extends SceneTree
## Render a real viewport for review (not --headless). Usage:
## godot --path . --resolution 1440x900 --script res://tools/capture_lili.gd -- /path/to/preview.png [ink|ink-portrait|ink-profile|portrait|profile|back]

const Atelier = preload("res://scripts/atelier.gd")

func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Specify a destination PNG after --")
		quit(1)
		return
	var preset := args[1] if args.size() >= 2 else "ink"
	var path := "res://scenes/storybook.tscn" if preset.begins_with("ink") else "res://scenes/atelier.tscn"
	var packed := load(path) as PackedScene
	if packed == null:
		printerr("Cannot open showcase: ", path)
		quit(1)
		return
	var showcase := packed.instantiate() as Atelier
	root.add_child(showcase)
	showcase.dog.idle_motion = false
	match preset:
		"portrait", "ink-portrait": _portrait(showcase)
		"profile", "ink-profile": showcase.set_view(1.34, 0.185, 1.0, true)
		"back", "ink-back": showcase.set_view(2.67, 0.27, 1.0, true)
	for frame in 9:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null:
		printerr("No rendered viewport; run without --headless.")
		quit(1)
		return
	var error := image.save_png(args[0])
	if error != OK:
		printerr("Could not save %s (%s)" % [args[0], error_string(error)])
	else:
		print("Captured %dx%d: %s" % [image.get_width(), image.get_height(), args[0]])
	quit(int(error != OK))


func _portrait(showcase: Atelier) -> void:
	# This mode is composed for a vertical 820 x 960 canvas.
	showcase.hud.hide()
	showcase.set_process(false)
	var target := Vector3(0.065, 2.10, 0.238)
	showcase.camera.position = target + Vector3(0.482, 0.098, 0.871).normalized() * 11.0
	showcase.camera.look_at(target)
	showcase.camera.size = 3.46

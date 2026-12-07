extends SceneTree
## godot --path . --resolution 1440x900 --script res://tools/capture_adventure.gd -- res://preview/old-bridge.png [scent|arena|reward|gong|paw|pounce]

const Chapter = preload("res://scripts/adventure/old_bridge.gd")
const Land = preload("res://scripts/adventure/bridge_world.gd")

func _initialize() -> void:
	call_deferred("_view")


func _view() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Supply a PNG path after --")
		quit(1)
		return
	var world := (load("res://scenes/adventure/old_bridge.tscn") as PackedScene).instantiate() as Chapter
	root.add_child(world)
	current_scene = world
	var preset := args[1] if args.size() > 1 else "scent"
	match preset:
		"scent":
			Input.action_press(&"tale_sniff")
		"arena":
			world.land.open_bridge(true)
			world.hero.position = Vector3(-1.20, 0.012, -9.27)
			world.hero.heading = Vector3(0.70, 0, 0.71).normalized()
			world.hero.sparks = 3
			world.beast.wake(Land.BOSS)
			world.beast.expose(6.0)
			world._turn_page(Chapter.Page.BEAST, "等苔甲兽冲空，从侧面重撞，或靠近求饶。")
		"reward":
			world.land.open_bridge(true)
			world.hero.position = Land.FRAGMENT + Vector3(0.72, 0, 1.05)
			world._end_encounter(true)
		"gong":
			world.hero.position = Vector3(1.42, 0.012, 6.06)
			world.hero.heading = Vector3(-0.94, 0, 0.34).normalized()
			world._collect_resin(0)
			world.carrying_gong = true
			world._place_gong()
			world.gong.strike()
			world.hero.rig.whip()
			world._show_tip("锣就摆在尾巴旁边，尾巴一甩就铛的一声。", 4.2)
		"paw":
			world.land.open_bridge(true)
			world.hero.position = Vector3(-1.20, 0.012, -9.27)
			world.hero.heading = Vector3(0.70, 0, 0.71).normalized()
			world.beast.wake(Land.BOSS)
			world.beast.expose(6.0)
			world.hero.set_physics_process(false)
			world.hero.rig.animate(0.016, 0.0, world.hero._yaw(), 8, 0.11, false, false)
			world._show_tip("抬起前爪，朝面前的敌人拍下去。", 2.4)
		"pounce":
			world.land.open_bridge(true)
			world.hero.position = Vector3(-1.20, 0.012, -9.27)
			world.hero.heading = Vector3(0.70, 0, 0.71).normalized()
			world.beast.wake(Land.BOSS)
			world.beast.expose(6.0)
			world.hero.set_physics_process(false)
			world.hero.rig.animate(0.016, 0.0, world.hero._yaw(), 9, 0.22, false, false)
			world._show_tip("后腿一蹬，整个人扑出去。", 2.4)
	world._update_camera(1.0, true)
	for i in 18:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null:
		printerr("Run the capture without --headless")
		quit(1)
		return
	var status := image.save_png(args[0])
	Input.action_release(&"tale_sniff")
	print("Chapter capture: ", args[0], " (", image.get_size(), ")")
	quit(int(status != OK))

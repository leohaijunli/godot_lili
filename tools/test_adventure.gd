extends SceneTree
## godot --headless --fixed-fps 60 --path . --script res://tools/test_adventure.gd
## Repositions the player between beats, but uses the installed inputs and real quest rules.

const Chapter = preload("res://scripts/adventure/old_bridge.gd")
const Land = preload("res://scripts/adventure/bridge_world.gd")
const Beast = preload("res://scripts/adventure/moss_beast.gd")
const Player = preload("res://scripts/adventure/player.gd")

var game: Chapter
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var level := load("res://scenes/adventure/old_bridge.tscn") as PackedScene
	if level == null:
		quit(1)
		return
	game = level.instantiate() as Chapter
	root.add_child(game)
	current_scene = game
	await _ticks(4)
	var initial := game.hero.position
	await _hold(&"tale_up", 24)
	_expect(game.hero.position.distance_to(initial) > 0.72, "Movement input moves the four-legged rig")
	var trial := Transform3D(Basis.IDENTITY, Vector3(0.11, 0.012, -0.02))
	_expect(game.hero.test_move(trial, Vector3(0, 0, -0.95)), "Red cord physically blocks the initial bridge")
	await _resin()
	await _gong()

	if await _reach_beast():
		await _combat()
	else:
		_expect(false, "Bridge and first encounter can start")
	game._reset_start()
	await _ticks(6)
	if await _reach_beast():
		await _peace()
	else:
		_expect(false, "Bridge can be played a second time")
	if failures == 0:
		print("Adventure checks passed: movement, locked bridge, pine resin, scent marks, tail gong, scent, bell, paw, pounce, click auto-aim, seed parry, boss tells, burst, combat and peaceful endings, checkpoint.")
	quit(int(failures > 0))


func _resin() -> void:
	game.hero.position = Land.RESIN_SPOTS[0] + Vector3(0.0, 0.0, 0.62)
	await _ticks(3)
	await _hold(&"tale_use", 4)
	_expect(game.resin == 1, "F collects pine resin from the root")
	_expect(game.land.resin_taken[0], "Collected resin leaves the root")
	game.hero.position = Vector3(-3.30, 0.012, 4.90)
	game.hero.heading = Vector3(0.0, 0, 1)
	await _ticks(3)
	await _hold(&"tale_use", 4)
	_expect(game.resin == 0 and game.land.scent_marks.size() == 1, "F smears a scent mark and spends the resin")
	if game.land.scent_marks.is_empty():
		return
	var mark: Node3D = game.land.scent_marks[0]
	_expect(mark.position.distance_to(Vector3(-3.30, 0.012, 5.56)) < 0.5, "The mark lands just ahead of the dog")
	var near_cone: Node3D = _closest_dot(game.land.cone_trail, Vector3(1.10, 0, -10.70))
	var far_cone: Node3D = _closest_dot(game.land.cone_trail, Vector3(4.90, 0, -14.20))
	game.land.plant_scent(Vector3(1.10, 0, -10.70))
	game.land.show_trails(false, true, Vector3(-6.30, 0, -8.80), true)
	_expect(near_cone.visible, "A scent mark keeps the nearby trail readable")
	_expect(not far_cone.visible, "A scent mark does not reveal the whole trail")
	game.land.clear_scent()
	game.land.show_trails(false, false, Vector3.ZERO, false)


func _gong() -> void:
	game.hero.position = Vector3(0.92, 0.012, 6.42)
	game.hero.heading = Vector3(0.0, 0, -1)
	await _ticks(3)
	await _hold(&"tale_use", 4)
	_expect(game.carrying_gong and not game.gong.visible, "F lifts the little gong")
	game.hero.position = Vector3(1.60, 0.012, 6.10)
	game.hero.heading = Vector3(1.0, 0, 0)
	await _ticks(3)
	await _hold(&"tale_use", 4)
	_expect(not game.carrying_gong and game.gong.visible, "F sets the gong down again")
	_expect(game.gong.position.distance_to(Vector3(0.60, 0.012, 6.10)) < 0.22, "The gong lands right beside the tail")
	var before := game.gong.strikes
	await _ticks(96)
	_expect(game.gong.strikes > before, "The tail swings into the gong and drums on its own")
	game.hero.position = Vector3(1.60, 0.012, 2.60)
	await _ticks(4)
	var settled := game.gong.strikes
	await _ticks(64)
	_expect(game.gong.strikes == settled, "Stepping away stops the drumming")
	game.hero.position = Land.START
	await _ticks(3)


func _reach_beast() -> bool:
	game.hero.position = Land.BELL + Vector3(0.0, 0.0, 0.89)
	await _hold(&"tale_sniff", 18)
	_expect(game.page == Chapter.Page.RING_BELL, "Nose uncovers the first bell")
	if game.page != Chapter.Page.RING_BELL:
		return false
	await _hold(&"tale_tail", 25)
	_expect(game.page == Chapter.Page.SEEDLING, "Tail rings the bell and wakes the seedling")
	if game.page != Chapter.Page.SEEDLING:
		return false
	var beetle := game.seedling
	game.hero.position = beetle.position + Vector3(1.05, 0, 0.15)
	game.hero.heading = Vector3(-1.0, 0, 0)
	game.hero.velocity = Vector3.ZERO
	await _ticks(2)
	var pick := game._enemy_at(game.camera.unproject_position(beetle.position + Vector3.UP * 0.36))
	_expect(pick.is_finite(), "Clicking the opponent resolves an auto-aim target")
	await _hold(&"tale_paw", 4)
	await _ticks(12)
	_expect(beetle.health == 2, "The front paw swats the seedling")
	game.hero.position = beetle.position + Vector3(2.26, 0, 0.08)
	game.hero.heading = Vector3(-1.0, 0, 0)
	game.hero.velocity = Vector3.ZERO
	await _ticks(2)
	await _hold(&"tale_pounce", 3)
	await _ticks(36)
	_expect(beetle.health == 1, "The jump pounce lands on the seedling")
	game.hero.position = Land.SEED + Vector3(-2.92, 0, 0.32)
	game.hero.velocity = Vector3.ZERO
	var reflected := false
	for n in 184:
		await physics_frame
		if not game._shots.is_empty() and game._shots[0].mesh.position.distance_to(game.hero.position) < 1.49:
			await _hold(&"tale_tail", 25)
			reflected = true
			break
	_expect(reflected, "Seedling actually throws a seed into the parry window")
	await _ticks(32)
	_expect(game.page == Chapter.Page.CROSS and game.hero.sparks == 1, "Tail parry defeats the seedling, grants a spark, and opens the bridge")
	if game.page != Chapter.Page.CROSS:
		return false
	var path := Transform3D(Basis.IDENTITY, Vector3(0.11, 0.012, -0.02))
	_expect(not game.hero.test_move(path, Vector3(0, 0, -6.12)), "Bridge center is traversable after the cord drops")
	game.hero.position = Land.CHECKPOINT
	await _ticks(5)
	_expect(game.page == Chapter.Page.BEAST and game.checkpoint, "Crossing starts the boss and saves a checkpoint")
	return game.page == Chapter.Page.BEAST


func _combat() -> void:
	for i in 120:
		if game.beast.mode == Beast.Mode.WARN:
			break
		await physics_frame
	_expect(game.beast.mode == Beast.Mode.WARN, "Boss telegraphs the charge before moving")
	await _ticks(18)
	game.hero.position += Vector3(2.26, 0, 0)
	for i in 133:
		if game.beast.mode == Beast.Mode.WEAK:
			break
		await physics_frame
	_expect(game.beast.mode == Beast.Mode.WEAK, "Boss rush ends in a vulnerable recovery")
	for i in 4:
		if i == 2:
			_expect(game.hero.sparks == 3, "One parry and two exposed shoulder hits charge the burst")
			await _hold(&"tale_burst", 5)
			_expect(game.hero.burst_left > 0.0, "E activates the earned burst")
		game.beast.expose(3.4)
		var side := Vector3(game.beast.facing.z, 0, -game.beast.facing.x)
		game.hero.position = game.beast.position + side * 1.97
		game.hero.heading = -side
		await _hold(&"tale_dash", 22)
		await _ticks(31 if i >= 2 else 63)
		_expect(game.beast.health == 6 - i * 2, "Exposed shoulder charge %d reduces boss armor" % (i + 1))
	_expect(game.hero._burst_hits == 2, "Second burst impact produces the burst wave")
	_expect(game.page == Chapter.Page.FRAGMENT and not game.peaceful, "Combat unlocks the fragment")
	await _claim()


func _peace() -> void:
	# Verify retry does not send the player back across the river.
	game.hero.hearts = 1
	game.hero.invulnerable = 0.0
	game.hero.hurt_from(Vector3.RIGHT)
	_expect(game.lost, "Zero hearts opens the retry page")
	await _hold(&"tale_retry", 3)
	_expect(not game.lost and game.hero.hearts == Player.MAX_HEARTS, "Retry replenishes the dog's health")
	_expect(game.hero.position.distance_to(Land.CHECKPOINT) < 0.25 and game.page == Chapter.Page.BEAST, "Retry resumes at the bridge checkpoint")
	game.hero.position = Land.RESIN_SPOTS[2] + Vector3(0.36, 0, 0.48)
	await _ticks(3)
	await _hold(&"tale_use", 4)
	_expect(game.resin == 1, "The far bank also has resin to collect")
	game.hero.position = game.beast.position + Vector3(-2.63, 0, 0.20)
	game.beast.expose(4.0)
	await _hold(&"tale_plead", 35)
	_expect(game.beast.mode == Beast.Mode.PLEA, "Q makes the tired boss listen")
	await _hold(&"tale_sniff", 23)
	_expect(game.page == Chapter.Page.TRACE_CONE, "Smelling the pause reveals the missing pinecone")
	game.hero.position = Land.CONE + Vector3(0, 0, 0.63)
	await _hold(&"tale_sniff", 20)
	_expect(game.cone_found and game.land.cone.visible, "The second trail uncovers a real pickup")
	var marks_before := game.land.scent_marks.size()
	await _hold(&"tale_use", 6)
	_expect(game.page == Chapter.Page.RETURN_CONE and game.resin == 1 and game.land.scent_marks.size() == marks_before, "F still picks up the pinecone while carrying resin")
	game.hero.position = game.beast.position + Vector3(1.83, 0, 0.20)
	await _hold(&"tale_use", 6)
	_expect(game.page == Chapter.Page.FRAGMENT and game.peaceful and game.beast.health == Beast.MAX_HEALTH, "The pinecone opens the same route without combat damage")
	await _claim()


func _claim() -> void:
	game.hero.position = Land.FRAGMENT + Vector3(0.35, 0, 0.79)
	await _hold(&"tale_use", 6)
	_expect(game.page == Chapter.Page.END and not game.hero.enabled, "Fragment collection reaches the ending")


func _closest_dot(container: Node3D, at: Vector3) -> Node3D:
	var best: Node3D = null
	var best_gap := INF
	for node: Node3D in container.get_children():
		var gap := node.position.distance_squared_to(at)
		if gap < best_gap:
			best_gap = gap
			best = node
	return best


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _hold(input_name: StringName, count: int) -> void:
	Input.action_press(input_name)
	await _ticks(count)
	Input.action_release(input_name)
	await _ticks(2)


func _expect(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

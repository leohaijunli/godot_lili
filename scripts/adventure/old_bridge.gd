extends Node3D
## The whole first chapter: trace -> bell -> seedling -> bridge -> two boss routes.

enum Page { TRACE_BELL, RING_BELL, SEEDLING, CROSS, BEAST, TRACE_CONE, RETURN_CONE, FRAGMENT, END }

const Controls = preload("res://scripts/adventure/controls.gd")
const Land = preload("res://scripts/adventure/bridge_world.gd")
const Player = preload("res://scripts/adventure/player.gd")
const Seedling = preload("res://scripts/adventure/seedling.gd")
const MossBeast = preload("res://scripts/adventure/moss_beast.gd")
const Art = preload("res://scripts/adventure/ink_art.gd")
const Sound = preload("res://scripts/adventure/ink_audio.gd")
const Gong = preload("res://scripts/adventure/gong.gd")
const GOLD := Color("d89b52")
const AMBER := Color("e4bd76")
const INDIGO := Color("739886")
const RUST := Color("b55f48")
const RESIN_MAX := 3
const GONG_SPOT := Vector3(0.92, 0.012, 5.44)
const GONG_REACH := 1.22

const GOALS := [
	"循着松脂味，找到旧桥铃", "靠近桥铃，用棍尾敲响它", "打退吐籽团，打开旧桥", "穿过旧桥，去对岸看看",
	"打退苔甲兽，或让它停手", "循着气味寻找晒过的松果", "把松果还给苔甲兽", "领取风铃碎片", "第一枚风铃碎片已找回",
]

class Shot extends RefCounted:
	var mesh: MeshInstance3D
	var speed: Vector3
	var hostile: bool = true
	var boss_seed: bool = false
	var lived: float = 0.0

@onready var land: Land = $Land
@onready var hero: Player = $Lili
@onready var camera: Camera3D = $FollowingCamera
@onready var _hud = $InkOnPaper/HUD

var seedling: Seedling
var beast: MossBeast
var page: Page = Page.TRACE_BELL
var lost := false
var checkpoint := false
var peaceful := false
var cone_found := false
var shake_enabled := true
var resin := 0
var _resin_seen := false
var _scent_seen := false
var gong: Gong
var carrying_gong := false
var _gong_seen := false
var _gong_played := false
var _gong_beat := 0.34
var _bridge_nudged := false

var _shots: Array[Shot] = []
var _effects: Node3D
var _audio: Sound
var _player_shadow: MeshInstance3D
var _focus_ring: MeshInstance3D
var _tip := ""
var _tip_left := 0.0
var _sniff_progress := 0.0
var _imprint := Vector3.INF
var _shake := 0.0
var _hurt_wash := 0.0
var _clock := 0.0
var _last_dash := -1
var _last_rush := -1
var _saved_sparks := 0
var _camera_aim := Vector3.ZERO
var _charge_trail := 0.0
var _step_tick := 0.0


func _ready() -> void:
	Controls.install()
	process_physics_priority = 10
	hero.camera = camera
	_effects = Node3D.new()
	_effects.name = "Ink strokes"
	add_child(_effects)
	_audio = Sound.new()
	add_child(_audio)
	seedling = Seedling.new()
	seedling.position = Land.SEED
	add_child(seedling)
	beast = MossBeast.new()
	add_child(beast)
	beast.idle_at(Land.BOSS)
	gong = Gong.new()
	gong.position = GONG_SPOT
	add_child(gong)
	seedling.spat.connect(func(origin: Vector3, aim: Vector3) -> void: _spawn_seed(origin, aim, false))
	beast.spat.connect(func(origin: Vector3, aim: Vector3) -> void: _spawn_seed(origin, aim, true))
	beast.warned.connect(func() -> void: _audio.cue(&"step", -12.0))
	beast.rushed.connect(func() -> void:
		_audio.cue(&"rush", -10.0)
		_puff(beast.position, RUST, 1.01, 0.33))
	beast.exposed.connect(func() -> void: _puff(beast.position, GOLD, 0.99, 0.57))
	hero.tail_struck.connect(_on_tail)
	hero.paw_struck.connect(_on_paw)
	hero.pounce_landed.connect(_on_pounce)
	hero.plea_cast.connect(_on_plea)
	hero.dash_started.connect(_on_dash)
	hero.burst_started.connect(_on_burst)
	hero.use_requested.connect(_on_use)
	hero.wounded.connect(_on_hurt)
	hero.fainted.connect(_on_lost)
	_hud.retry_requested.connect(retry)
	_hud.portrait_requested.connect(_open_portrait)
	_player_shadow = Art.wash(self, Vector3.ZERO, Vector2(1.25, 2.17), Color(0.35, 0.29, 0.20, 0.59))
	_focus_ring = Art.wash(self, Vector3.ZERO, Vector2(1.39, 1.32), Color(1.0, 0.81, 0.51, 0.91), 1)
	_reset_start()
	_update_camera(1.0, true)


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"tale_retry"):
		retry()
		return
	if Input.is_action_just_pressed(&"tale_camera"):
		shake_enabled = not shake_enabled
		_show_tip("已开启镜头震动" if shake_enabled else "已关闭镜头震动", 2.0)
	if lost or page == Page.END:
		return
	if Input.is_action_just_pressed(&"tale_burst") and hero.sparks < 3 and hero.burst_left <= 0.0:
		_show_tip("起劲还没攒满。甩尾把飞来的种子打回去，攒到 3 格再按 E。", 3.4)
	var previous_rush := beast.position
	beast.step(delta, hero.position)
	seedling.step(delta, hero.position)
	if page == Page.BEAST and beast.mode == MossBeast.Mode.RUSH and _last_rush != beast.rush_id:
		if _segment_distance(hero.position, previous_rush, beast.position) < 1.06:
			if hero.hurt_from(beast.aim):
				_last_rush = beast.rush_id
	if lost:
		return
	_step_seeds(delta)
	_resolve_dash()
	_space_from_actor(delta)
	_progress(delta)
	if hero.action == Player.Action.DASH and hero.dash_power:
		_charge_trail -= delta
		if _charge_trail <= 0.0:
			_charge_trail = 0.061
			_puff(hero.position - hero.heading * 0.43, AMBER if hero.burst_left > 0.0 else RUST, 0.53, 0.32)
	elif hero.delta_position.length() > 0.037 and hero.action == Player.Action.WALK:
		_step_tick -= delta
		if _step_tick <= 0.0:
			_step_tick = 0.26
			_audio.cue(&"step", -26.0)


func _process(delta: float) -> void:
	_clock += delta
	_tip_left = maxf(0.0, _tip_left - delta)
	_hurt_wash = maxf(0.0, _hurt_wash - delta * 3.0)
	_update_camera(delta)
	_player_shadow.position = hero.position + Vector3(0.068, -0.021, -0.13)
	_player_shadow.rotation.y = hero.rig.rotation.y
	land.show_trails(hero.sniffing and page in [Page.TRACE_BELL, Page.RING_BELL], hero.sniffing and page == Page.TRACE_CONE, hero.position, hero.sniffing)
	_tick_gong(delta)
	_show_markers()


func _progress(delta: float) -> void:
	match page:
		Page.TRACE_BELL:
			if _distance(hero.position, Land.BELL) <= 1.78 and _is_sniffing(delta, 0.20):
				_turn_page(Page.RING_BELL, "找到了！贴近一点，左键敲响旧桥铃。")
			elif not _bridge_nudged and _distance(hero.position, Vector3(0.10, 0, -0.40)) < 1.30:
				_bridge_nudged = true
				_show_tip("红绳拦着桥。先按住右键闻一闻，沿芦苇边的松脂味找到旧桥铃。", 4.0)
		Page.CROSS:
			if hero.position.z < -7.27:
				checkpoint = true
				_saved_sparks = hero.sparks
				beast.wake(Land.BOSS)
				hero.hearts = Player.MAX_HEARTS
				_turn_page(Page.BEAST, "苔甲兽！点它自动扑咬，或按空格重撞。先横移躲开直冲。")
		Page.BEAST:
			var nose_near := (beast.mode == MossBeast.Mode.PLEA and _distance(hero.position, beast.position) < 3.90)
			nose_near = nose_near or (_imprint.is_finite() and _distance(hero.position, _imprint) < 2.15)
			if nose_near and _is_sniffing(delta, 0.27):
				_imprint = Vector3.INF
				beast.let_search()
				_clear_seeds()
				_puff(beast.position, INDIGO, 1.27, 0.68)
				_turn_page(Page.TRACE_CONE, "它在找晒过的松果。按住右键，跟着圆点走。", 5.4)
		Page.TRACE_CONE:
			if not cone_found and _distance(hero.position, Land.CONE) <= 1.62 and _is_sniffing(delta, 0.24):
				cone_found = true
				land.cone.show()
				_show_tip("找到晒过的松果了，按 F 拾起。")
				_audio.cue(&"parry", -13.0)
		_:
			pass


func _is_sniffing(delta: float, required: float) -> bool:
	_sniff_progress = _sniff_progress + delta if hero.sniffing else 0.0
	return _sniff_progress >= required


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if lost or page == Page.END or not hero.enabled:
		return
	get_viewport().set_input_as_handled()
	if not _click_attack(click.position):
		hero.swing_tail()


func _click_attack(screen: Vector2) -> bool:
	var pick := _enemy_at(screen)
	if not pick.is_finite():
		return false
	var gap := _distance(hero.position, pick)
	if gap <= 1.22:
		hero.face_toward(pick)
		hero.paw()
	elif gap <= 1.90:
		hero.face_toward(pick)
		hero.swing_tail()
	elif gap <= Player.POUNCE_RANGE:
		hero.pounce(pick)
	else:
		hero.face_toward(pick)
		_show_tip("太远了。先跑近一点再点它，莉莉会自己扑上去。", 2.3)
	return true


func _enemy_at(screen: Vector2) -> Vector3:
	var best := Vector3.INF
	var best_gap := INF
	var scale := get_viewport().get_visible_rect().size.y / 900.0
	var targets: Array = []
	if page == Page.BEAST:
		targets.append([beast.position + Vector3.UP * 0.55, 82.0])
	if page == Page.SEEDLING and seedling.active:
		targets.append([seedling.position + Vector3.UP * 0.36, 62.0])
	for shot in _shots:
		if shot.hostile:
			targets.append([shot.mesh.position, 40.0])
	for pair in targets:
		var at: Vector3 = pair[0]
		if camera.is_position_behind(at):
			continue
		var ahead := camera.unproject_position(at)
		var gap := screen.distance_to(ahead)
		var reach: float = float(pair[1]) * maxf(0.72, scale)
		if gap < reach and gap < best_gap:
			best_gap = gap
			best = at
	return best


func _on_paw() -> void:
	_audio.cue(&"sweep", -17.0)
	_puff(hero.position + hero.heading * 0.40, AMBER, 0.76, 0.29)
	if page == Page.SEEDLING and seedling.active and _distance(hero.position, seedling.position) < Player.PAW_RADIUS + 0.30:
		_hit_seedling(1)
		return
	if page == Page.BEAST and _distance(hero.position, beast.position) < Player.PAW_RADIUS + 0.62:
		if beast.mode == MossBeast.Mode.PLEA:
			beast.state_left = 0.0
			_show_tip("它又警觉起来了。气味还留在这里。")
			return
		if beast.can_chip(hero.position):
			_hit_beast(1, false)
		else:
			_puff(beast.position, RUST, 0.72, 0.34)
			_audio.cue(&"step", -14.0)
			_show_tip("前爪拍在硬壳上弹开了。等它冲空，从侧面拍。", 2.4)


func _on_pounce(at: Vector3) -> void:
	_audio.cue(&"hit", -13.0)
	_puff(at, AMBER, 1.36, 0.53)
	_shake = maxf(_shake, 0.09)
	if page == Page.SEEDLING and seedling.active and _distance(at, seedling.position) < 1.34:
		_hit_seedling(1)
		return
	if page == Page.BEAST and _distance(at, beast.position) < 1.46:
		if beast.mode == MossBeast.Mode.PLEA:
			beast.state_left = 0.0
			_show_tip("扑到它面前，它又警觉起来了。")
			return
		if beast.can_chip(at):
			_hit_beast(1, true)
		else:
			_puff(beast.position, RUST, 1.05, 0.40)
			_audio.cue(&"step", -11.0)
			_show_tip("扑在硬壳上滑开了。绕到侧面再扑。", 2.6)


func _on_tail() -> void:
	_audio.cue(&"sweep", -15.0)
	_puff(hero.position - hero.heading * 0.24, AMBER, 1.04, 0.35)
	if page == Page.RING_BELL and _distance(hero.position, Land.BELL) < Player.TAIL_RADIUS + 0.14:
		land.ring_bell()
		_audio.cue(&"bell", -8.0)
		seedling.position = Land.SEED
		seedling.wake()
		_puff(Land.BELL, GOLD, 1.57, 0.72)
		_turn_page(Page.SEEDLING, "吐籽团来了！点它自动扑咬，或把飞来的种子打回去。", 5.2)
	elif page == Page.SEEDLING and seedling.active and _distance(hero.position, seedling.position) < Player.TAIL_RADIUS + 0.24:
		_hit_seedling(1)
	elif page == Page.BEAST and _distance(hero.position, beast.position) < Player.TAIL_RADIUS + 0.51:
		if beast.mode == MossBeast.Mode.PLEA:
			beast.state_left = 0.0
			_show_tip("它又警觉起来了。气味还留在这里。")
		elif beast.can_chip(hero.position):
			_hit_beast(1, false)
		else:
			_show_tip("棍尾敲不穿硬壳。等它冲空，再从侧面重撞。")
	elif page == Page.RING_BELL:
		_show_tip("再靠近桥铃一点。", 1.6)


func _on_plea() -> void:
	_audio.cue(&"plea", -10.0)
	if page != Page.BEAST:
		_show_tip("莉莉抬起一只爪子，轻轻呜了一声。", 2.2)
		return
	if beast.can_plead() and _distance(hero.position, beast.position) < 3.70:
		beast.listen()
		_imprint = beast.position
		_clear_seeds()
		_puff(beast.position, AMBER, 1.66, 0.78)
		_show_tip("它停手了。现在按住右键，闻闻它在找什么。", 4.9)
	elif _imprint.is_finite():
		_show_tip("它已经听过了。回到它停手的地方闻味。", 3.0)
	elif _distance(hero.position, beast.position) >= 3.70:
		_show_tip("它听不清。等出现问号，靠近一点再求饶。", 2.6)
	else:
		_show_tip("它还听不进去。等冲撞结束、出现问号。", 2.6)


func _on_dash(powerful: bool) -> void:
	_charge_trail = 0.0
	_audio.cue(&"hit" if powerful else &"sweep", -16.0)
	_puff(hero.position, GOLD if powerful else AMBER, 0.83, 0.38)


func _on_burst() -> void:
	_audio.cue(&"parry", -7.0)
	_puff(hero.position, AMBER, 2.40, 0.75)
	_show_tip("撒欢！连续重撞，第二次命中会掀起墨浪。", 3.5)


func _resolve_dash() -> void:
	if hero.action != Player.Action.DASH or not hero.dash_power or hero.dash_number == _last_dash:
		return
	var before := hero.position - hero.delta_position
	if page == Page.SEEDLING and seedling.active and _segment_distance(seedling.position, before, hero.position) < 0.79:
		_last_dash = hero.dash_number
		hero.stop_dash()
		_hit_seedling(2)
		_power_impact(seedling.position)
	elif page == Page.BEAST and _segment_distance(beast.position, before, hero.position) < 1.28:
		_last_dash = hero.dash_number
		hero.stop_dash()
		if beast.can_chip(before):
			_hit_beast(2, true)
		else:
			if beast.mode == MossBeast.Mode.PLEA:
				beast.state_left = 0.0
			else:
				# A charge still rattles the shell; the exposed side takes double.
				_hit_beast(1, false)
			var away := hero.position - beast.position
			if away.length_squared() > 0.02:
				hero.move_and_collide(away.normalized() * 0.22)
			_puff(hero.position, RUST, 0.83, 0.41)
			_audio.cue(&"step", -10.0)
			_show_tip("弹开了，但硬壳被震掉一点。侧面裂纹伤害更高。", 2.35)


func _hit_seedling(damage: int) -> void:
	seedling.struck(damage, hero.position)
	_puff(seedling.position, RUST, 0.84, 0.38)
	_audio.cue(&"hit", -14.0)
	if not seedling.active:
		_clear_seeds()
		land.open_bridge(true)
		_audio.cue(&"bell", -13.0)
		_puff(seedling.position, AMBER, 1.83, 0.62)
		_turn_page(Page.CROSS, "吐籽团跑了。红绳解开了，沿桥走向对岸。")


func _hit_beast(damage: int, power: bool) -> void:
	beast.chip(damage)
	_audio.cue(&"hit", -8.0 if power else -15.0)
	if power:
		_power_impact(beast.position)
		_shake = 0.16
		hero.impact_pause = 0.052
		if hero.burst_left > 0.0:
			beast.state_left = maxf(beast.state_left, 1.45)
	else:
		_puff(beast.position, GOLD, 1.05, 0.38)
	if beast.health <= 0:
		_end_encounter(false)


func _power_impact(at: Vector3) -> void:
	var wave := hero.landed_power()
	_puff(at, AMBER if wave else GOLD, 3.32 if wave else 1.48, 0.61 if wave else 0.40)
	if wave:
		_audio.cue(&"bell", -9.0)
		_show_tip("墨浪爆开！", 1.8)
		_clear_seeds()
		# Neutralises any nearby seeds too, giving the burst space-control value.
		_shake = 0.23


func _spawn_seed(from: Vector3, aim: Vector3, from_boss: bool) -> void:
	var shot := Shot.new()
	shot.mesh = Art.pebble(_effects, from, Vector3(0.139, 0.125, 0.165), Art.dye("ca804c", 0.23, 0.45), 10)
	shot.mesh.rotation.y = atan2(aim.x, aim.z)
	shot.speed = aim * (4.73 if from_boss else 4.15)
	shot.boss_seed = from_boss
	_shots.append(shot)
	_audio.cue(&"step", -16.0)


func _step_seeds(delta: float) -> void:
	for index in range(_shots.size() - 1, -1, -1):
		# A hit may have cleared the rest of this volley.
		if index >= _shots.size():
			continue
		var shot := _shots[index]
		var prior := shot.mesh.position
		shot.lived += delta
		shot.mesh.position += shot.speed * delta
		shot.mesh.rotation.x += delta * 8.0
		var here := shot.mesh.position
		if shot.hostile:
			var gap := _segment_distance(hero.position, prior, here)
			if hero.tail_live() and gap < Player.TAIL_RADIUS:
				_reflect(shot)
				continue
			if hero.paw_live() and gap < Player.PAW_RADIUS + 0.18:
				_reflect(shot)
				continue
			if gap < 0.53:
				var force := shot.speed
				_discard_shot(index)
				if hero.hurt_from(force):
					_puff(hero.position, RUST, 0.72, 0.36)
				continue
			if gap < 1.72:
				shot.mesh.material_override = Art.dye("ffd186", 0.17, 0.72)
		else:
			if shot.boss_seed and page == Page.BEAST and _segment_distance(beast.position, prior, here) < 1.03:
				_discard_shot(index)
				_puff(beast.position, INDIGO, 1.23, 0.52)
				beast.expose(2.82)
				_show_tip("苔籽弹回去了！现在有破绽。", 2.2)
				continue
			if not shot.boss_seed and page == Page.SEEDLING and _segment_distance(seedling.position, prior, here) < 0.63:
				_discard_shot(index)
				_hit_seedling(3)
				continue
		if shot.lived > 3.65 or absf(here.x) > 9.1 or here.z < -20.6 or here.z > 9.2:
			_discard_shot(index)


func _reflect(shot: Shot) -> void:
	var target := beast.position if shot.boss_seed else seedling.position
	var direction := target - shot.mesh.position
	direction.y = 0.0
	shot.hostile = false
	shot.speed = direction.normalized() * 11.2
	shot.mesh.material_override = Art.dye("88b99f", 0.20, 0.50)
	shot.lived = 0.0
	hero.give_spark()
	_audio.cue(&"parry", -9.0)
	_puff(hero.position, INDIGO, 1.23, 0.47)
	if hero.sparks == 3:
		_show_tip("起劲攒满了，按 E 撒欢！", 2.8)


func _discard_shot(index: int) -> void:
	_shots[index].mesh.queue_free()
	_shots.remove_at(index)


func _clear_seeds() -> void:
	for i in range(_shots.size() - 1, -1, -1):
		_discard_shot(i)


func _space_from_actor(delta: float) -> void:
	if page == Page.BEAST and beast.mode == MossBeast.Mode.RUSH:
		return
	var target := beast.position if page in [Page.BEAST, Page.TRACE_CONE, Page.RETURN_CONE] else seedling.position
	var min_gap := 0.96 if page in [Page.BEAST, Page.TRACE_CONE, Page.RETURN_CONE] else (0.43 if seedling.active else 0.0)
	var along := hero.position - target
	along.y = 0.0
	var length := along.length()
	if length < min_gap and length > 0.006:
		hero.move_and_collide(along / length * minf(min_gap - length, 8.0 * delta))


func _on_use() -> void:
	var source := land.nearest_resin(hero.position, 1.62)
	if source >= 0:
		_collect_resin(source)
		return
	if page == Page.TRACE_CONE and cone_found and _distance(hero.position, Land.CONE) < 1.45:
		land.cone.hide()
		_audio.cue(&"parry", -15.0)
		_turn_page(Page.RETURN_CONE, "把松果带回去，靠近它再按 F。")
		return
	if page == Page.RETURN_CONE and _distance(hero.position, beast.position) < 2.3:
		_end_encounter(true)
		return
	if page == Page.FRAGMENT and _distance(hero.position, Land.FRAGMENT) < 1.68:
		land.fragment.hide()
		_puff(Land.FRAGMENT, AMBER, 2.79, 0.93)
		_audio.cue(&"win", -7.0)
		hero.enabled = false
		_turn_page(Page.END)
		return
	if carrying_gong:
		_place_gong()
		return
	if _distance(hero.position, gong.position) < GONG_REACH:
		_lift_gong()
		return
	if _smear_resin():
		return
	if page == Page.RING_BELL:
		_show_tip("桥铃用棍尾敲响，不用捡起。", 2.0)


func _lift_gong() -> void:
	carrying_gong = true
	gong.hide()
	_audio.cue(&"step", -16.0)
	_show_tip("锣拿起来了。按 F 放在身后，尾巴会替你敲。" if not _gong_seen else "锣换到你背上了。", 4.4 if not _gong_seen else 2.0)
	_gong_seen = true


func _place_gong() -> void:
	carrying_gong = false
	var spot := hero.position - hero.heading * 1.05
	var plank := absf(spot.x - 0.10) < 1.34 and spot.z < -0.62 and spot.z > -5.72
	gong.position = Vector3(spot.x, 0.086 if plank else 0.012, spot.z)
	gong.show()
	_gong_beat = 0.34
	_audio.cue(&"step", -18.0)
	_show_tip("锣就在尾巴旁边。站稳，听它敲。" if not _gong_played else "又把锣放回身后了。", 3.4 if not _gong_played else 1.8)
	_gong_played = true


func _tick_gong(delta: float) -> void:
	if carrying_gong or lost or page == Page.END:
		return
	var behind := hero.position - hero.heading * 0.95
	if Vector2(gong.position.x - behind.x, gong.position.z - behind.z).length() > 0.62:
		_gong_beat = 0.34
		return
	if hero.action == Player.Action.DASH or hero.action == Player.Action.STAGGER:
		return
	_gong_beat -= delta
	if _gong_beat > 0.0:
		return
	_gong_beat = 0.50 if hero.burst_left > 0.0 else 0.78
	gong.strike()
	hero.rig.whip()
	_audio.cue(&"gong", -11.0)
	_puff(gong.position, GOLD, 0.86, 0.44)
	_shake = maxf(_shake, 0.055)


func _collect_resin(index: int) -> void:
	var spot := land.resin_sources[index].position
	land.take_resin(index)
	resin = mini(RESIN_MAX, resin + 1)
	_audio.cue(&"parry", -13.0)
	_puff(spot, AMBER, 0.94, 0.48)
	_show_tip("松脂到手。按 F 抹在地面，闻味时它替你记住这段路。" if not _resin_seen else "又采到一份松脂。", 4.6 if not _resin_seen else 2.4)
	_resin_seen = true


func _smear_resin() -> bool:
	if resin <= 0:
		return false
	var spot := hero.position + hero.heading * 0.66
	# The old planks sit higher than the bank, so a mark laid there rides with them.
	var plank := absf(spot.x - 0.10) < 1.34 and spot.z < -0.62 and spot.z > -5.72
	land.plant_scent(spot, 0.086 if plank else 0.0)
	resin -= 1
	_audio.cue(&"step", -19.0)
	_puff(spot, AMBER, 0.72, 0.42)
	_show_tip("气味点会一直留在原地。闻味时，它周围的一段香路都会亮着。" if not _scent_seen else "又留下一个气味点。", 4.6 if not _scent_seen else 2.4)
	_scent_seen = true
	return true


func _resin_hint() -> String:
	if land.nearest_resin(hero.position, 1.62) >= 0:
		return "F 采松脂"
	if resin > 0:
		return "F 抹气味"
	return "松树根有松脂"


func _end_encounter(as_friend: bool) -> void:
	peaceful = as_friend
	beast.settle(as_friend)
	_clear_seeds()
	land.fragment.show()
	land.fragment.position = Land.FRAGMENT
	_audio.cue(&"bell", -12.0)
	_puff(beast.position, INDIGO if as_friend else GOLD, 2.10, 0.72)
	var line := "苔甲兽收下松果，让开了路。去石台领取风铃碎片。" if as_friend else "苔甲兽退到一旁。去石台领取风铃碎片。"
	_turn_page(Page.FRAGMENT, line, 5.4)


func _on_hurt() -> void:
	_hurt_wash = 1.0
	_shake = 0.17
	_audio.cue(&"hit", -13.0)


func _on_lost() -> void:
	lost = true
	_clear_seeds()


func _open_portrait() -> void:
	get_tree().set_meta(&"chapter_return", true)
	get_tree().change_scene_to_file("res://scenes/storybook.tscn")


func retry() -> void:
	if checkpoint and page != Page.END:
		lost = false
		peaceful = false
		_imprint = Vector3.INF
		cone_found = false
		land.cone.hide()
		land.fragment.hide()
		_clear_seeds()
		_last_rush = -1
		beast.wake(Land.BOSS)
		hero.restore(Land.CHECKPOINT, _saved_sparks)
		_turn_page(Page.BEAST, "从旧桥对岸继续。等苔甲兽冲空再行动。")
		_update_camera(1.0, true)
	else:
		_reset_start()
		_update_camera(1.0, true)


func _reset_start() -> void:
	lost = false
	checkpoint = false
	peaceful = false
	cone_found = false
	_imprint = Vector3.INF
	_last_rush = -1
	_saved_sparks = 0
	resin = 0
	_resin_seen = false
	_scent_seen = false
	carrying_gong = false
	_gong_seen = false
	_gong_played = false
	_gong_beat = 0.34
	_bridge_nudged = false
	gong.position = GONG_SPOT
	gong.show()
	_clear_seeds()
	land.restore_resin()
	land.open_bridge(false)
	land.cone.hide()
	land.fragment.hide()
	seedling.active = false
	seedling.hide()
	beast.idle_at(Land.BOSS)
	hero.restore(Land.START)
	hero.heading = Vector3(0.935, 0, 0.355).normalized()
	_turn_page(Page.TRACE_BELL, "长按右键闻味，跟着松脂味的彩墨线走。", 5.0)


func _turn_page(next: Page, tip := "", duration := 4.1) -> void:
	page = next
	_sniff_progress = 0.0
	_show_tip(tip, duration)


func _show_tip(tip: String, duration := 4.1) -> void:
	_tip = tip
	_tip_left = duration if not tip.is_empty() else 0.0


func _update_camera(delta: float, now := false) -> void:
	var target := hero.position + Vector3(0, 0.12, -1.45)
	var battle := page in [Page.BEAST, Page.TRACE_CONE, Page.RETURN_CONE, Page.FRAGMENT]
	if battle:
		var stage_focus := beast.position if page == Page.BEAST else (Land.FRAGMENT if page == Page.FRAGMENT else Vector3(1.45, 0, -12.62))
		target = hero.position.lerp(stage_focus, 0.23) + Vector3.UP * 0.27
	_camera_aim = target if now else _camera_aim.lerp(target, 1.0 - exp(-delta * 5.6))
	var bounds := get_viewport().get_visible_rect().size
	var ratio := bounds.x / maxf(1.0, bounds.y)
	var size_target := (11.3 if battle else 9.65) * maxf(1.0, 1.21 / maxf(0.58, ratio))
	camera.size = size_target if now else lerpf(camera.size, size_target, 1.0 - exp(-delta * 4.0))
	_shake = maxf(0.0, _shake - delta * 0.64)
	var rattle := Vector3(sin(_clock * 83.0), 0.0, cos(_clock * 64.0)) * _shake * 0.42 if shake_enabled else Vector3.ZERO
	camera.position = _camera_aim + Vector3(5.15, 9.23, 12.95) + rattle
	camera.look_at(_camera_aim + rattle)


func _show_markers() -> void:
	var at := Vector3.INF
	var label := ""
	var imminent := false
	var radius := 0.87
	match page:
		Page.TRACE_BELL:
			if hero.sniffing and _distance(hero.position, Land.BELL) < 5.2:
				at = Land.BELL
				label = "松脂味"
				radius = 1.60
		Page.RING_BELL:
			at = Land.BELL
			label = "左键 · 敲响桥铃" if _distance(hero.position, at) < 1.53 else "旧桥铃"
			imminent = _distance(hero.position, at) < 1.53
			radius = 1.6
		Page.SEEDLING:
			at = seedling.position
			label = "吐籽团 · %d" % seedling.health
			radius = 1.17
		Page.CROSS:
			at = Vector3(0.1, 0.044, -0.42)
			label = "旧桥"
			radius = 0.69
		Page.BEAST:
			if beast.can_plead():
				at = beast.position
				label = "？  Q · 求饶" if _distance(hero.position, at) < 3.7 else "？"
				imminent = _distance(hero.position, at) < 3.7
				radius = 2.00
			elif beast.mode == MossBeast.Mode.PLEA:
				at = beast.position
				label = "按住右键 · 闻味"
				imminent = true
				radius = 1.92
			elif _imprint.is_finite() and hero.sniffing:
				at = _imprint
				label = "留下的松果味"
				radius = 0.41
		Page.TRACE_CONE:
			if cone_found or (hero.sniffing and _distance(hero.position, Land.CONE) < 3.3):
				at = Land.CONE
				imminent = cone_found and _distance(hero.position, at) < 1.45
				label = "F · 拾起松果" if imminent else "松果的气味"
				radius = 0.63
		Page.RETURN_CONE:
			at = beast.position
			imminent = _distance(hero.position, at) < 2.30
			label = "F · 还给苔甲兽" if imminent else "等着松果"
			radius = 1.81
		Page.FRAGMENT:
			at = Land.FRAGMENT
			imminent = _distance(hero.position, at) < 1.68
			label = "F · 领取碎片" if imminent else "风铃碎片"
			radius = 1.30
	if not at.is_finite() and not lost:
		if carrying_gong:
			at = hero.position - hero.heading * 1.05
			label = "F · 放下锣"
			imminent = true
			radius = 0.40
		elif _distance(hero.position, gong.position) < 2.40:
			at = gong.position
			label = "F · 拿起锣" if _distance(hero.position, gong.position) < GONG_REACH else "一面小锣"
			imminent = _distance(hero.position, gong.position) < GONG_REACH
			radius = 0.72
		else:
			var source := land.nearest_resin(hero.position, 2.15)
			if source >= 0:
				at = land.resin_sources[source].position
				label = "F · 采松脂"
				imminent = true
				radius = 0.44
	_focus_ring.visible = at.is_finite() and not lost and page != Page.SEEDLING
	var screen_point := Vector2.INF
	if at.is_finite():
		_focus_ring.position = at + Vector3.UP * (0.028 if page != Page.CROSS else 0.041)
		_focus_ring.scale = Vector3.ONE * (1.0 + 0.12 * sin(_clock * 4.2))
		screen_point = camera.unproject_position(at + Vector3.UP * radius)
	_hud.present({
		"goal": GOALS[page], "page": page, "tip": _tip if _tip_left > 0.0 else "", "trace": hero.sniffing,
		"hearts": hero.hearts, "sparks": hero.sparks, "burst": hero.burst_left,
		"charge": clampf(hero.age / Player.STRONG_HOLD, 0.0, 1.0) if hero.action == Player.Action.WINDUP else 0.0,
		"tail": hero.action == Player.Action.TAIL, "plea": hero.action == Player.Action.PLEA,
		"paw": hero.action == Player.Action.PAW, "pounce": hero.action == Player.Action.POUNCE,
		"boss": beast.health if page == Page.BEAST else -1, "boss_hint": _beast_hint(),
		"lost": lost, "complete": page == Page.END, "peaceful": peaceful, "checkpoint": checkpoint,
		"mark": screen_point, "mark_label": label, "emphasize": imminent, "hurt": _hurt_wash,
		"resin": resin, "resin_hint": _resin_hint(),
	})


func _beast_hint() -> String:
	match beast.mode:
		MossBeast.Mode.WARN: return "冲撞预兆 · 横移离开红墨"
		MossBeast.Mode.WEAK: return "侧面裂纹露出 · 可重撞，也可求饶"
		MossBeast.Mode.PLEA: return "它停手了 · 闻闻它在找什么"
		MossBeast.Mode.COUGH: return "苔籽要飞来了 · 看准时机甩尾"
		_: return "回到它停手的地方闻味" if _imprint.is_finite() else "绕开硬壳，等它露出破绽"


func _puff(at: Vector3, ink: Color, radius: float, seconds: float) -> void:
	var brush := Art.wash(_effects, Vector3(at.x, 0.018 + fposmod(_clock, 0.02), at.z), Vector2.ONE * radius * 2.0, Color(ink, 0.72), 1)
	brush.scale = Vector3.ONE * 0.43
	var move := create_tween().set_parallel()
	move.tween_property(brush, "scale", Vector3.ONE, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var mat := brush.material_override as ShaderMaterial
	move.tween_method(func(opacity: float) -> void: mat.set_shader_parameter("opacity", opacity), 1.0, 0.0, seconds).set_trans(Tween.TRANS_SINE)
	move.chain().tween_callback(brush.queue_free)


func _distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _segment_distance(p: Vector3, a: Vector3, b: Vector3) -> float:
	var v := Vector2(b.x - a.x, b.z - a.z)
	var f := Vector2(p.x - a.x, p.z - a.z)
	var t := clampf(f.dot(v) / maxf(0.000001, v.length_squared()), 0.0, 1.0)
	return (f - v * t).length()

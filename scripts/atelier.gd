extends Node3D

const Lili = preload("res://scripts/lili.gd")
const Editorial = preload("res://scripts/atelier_hud.gd")
const REST_YAW := 0.505
const REST_PITCH := 0.126
const MIN_ZOOM := 0.55
const MAX_ZOOM := 1.37

@onready var dog: Lili = $Lili
@onready var camera: Camera3D = $OrbitCamera
@onready var hud: Editorial = $HUD/Editorial

var _aim_yaw := REST_YAW
var _aim_pitch := REST_PITCH
var _aim_zoom := 1.0
var _yaw := REST_YAW
var _pitch := REST_PITCH
var _zoom := 1.0
var _mouse_button := 0
var _cursor_start := Vector2.ZERO
var _dragged := false
var _touches: Dictionary = {}
var _touch_start := Vector2.ZERO
var _touch_moved := false
var _touch_command := 0
var _reaction_age := 2.0


func _ready() -> void:
	if not DisplayServer.is_touchscreen_available():
		get_window().min_size = Vector2i(485, 515)
	hud.pet_pressed.connect(dog.pet)
	hud.reset_pressed.connect(reset_view)
	dog.petted.connect(func() -> void: _reaction_age = 0.0)
	get_viewport().size_changed.connect(_place_camera)
	_place_camera()


func reset_view() -> void:
	set_view(REST_YAW, REST_PITCH, 1.0)


func set_view(yaw: float, pitch: float, zoom: float, immediate := false) -> void:
	_aim_yaw = wrapf(yaw, -PI, PI)
	_aim_pitch = clampf(pitch, 0.066, 0.69)
	_aim_zoom = clampf(zoom, MIN_ZOOM, MAX_ZOOM)
	if immediate:
		_yaw = _aim_yaw
		_pitch = _aim_pitch
		_zoom = _aim_zoom
		_place_camera()


func _process(delta: float) -> void:
	var ease_in := 1.0 - exp(-delta * 16.0)
	_yaw = lerp_angle(_yaw, _aim_yaw, ease_in)
	_pitch = lerpf(_pitch, _aim_pitch, ease_in)
	_zoom = lerpf(_zoom, _aim_zoom, ease_in)
	_place_camera()
	if _reaction_age < 1.52:
		_reaction_age += delta
		var anchor: Vector3 = dog.reaction_anchor.global_position
		hud.update_reaction(camera.unproject_position(anchor), _reaction_age)


func _place_camera() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(viewport_size.y, 1.0)
	var compact := Editorial.is_compact(viewport_size)
	var unit := maxf(5.90, 3.99 / maxf(aspect, 0.3)) if compact else 5.24
	var face_focus := smoothstep(1.0, 0.54, _zoom) * 0.98
	var target := Vector3(0.0, (1.99 if compact else 1.64) + face_focus, -0.091 + face_focus * 0.46)
	var right := Vector3(cos(_yaw), 0, -sin(_yaw))
	camera.size = unit * _zoom
	if not compact:
		target -= right * (camera.size * aspect * 0.151)
	var direction := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	camera.position = target + direction * 11.0
	camera.look_at(target)


func _input(event: InputEvent) -> void:
	if not is_node_ready():
		return
	if event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion and _mouse_button != 0:
		if _dragged:
			_orbit(event.relative)
		elif event.position.distance_to(_cursor_start) > 5.0:
			_dragged = true
			_orbit(event.position - _cursor_start)
			Input.set_default_cursor_shape(Input.CURSOR_DRAG)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_touch_drag(event)
	elif event is InputEventKey and event.pressed and not event.echo:
		var key_hit := true
		match event.keycode:
			KEY_R: reset_view()
			KEY_SPACE:
				if get_viewport().gui_get_focus_owner() is Button:
					return
				dog.pet()
			KEY_LEFT: set_view(_aim_yaw + 0.22, _aim_pitch, _aim_zoom)
			KEY_RIGHT: set_view(_aim_yaw - 0.22, _aim_pitch, _aim_zoom)
			KEY_UP: set_view(_aim_yaw, _aim_pitch + 0.087, _aim_zoom)
			KEY_DOWN: set_view(_aim_yaw, _aim_pitch - 0.087, _aim_zoom)
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: _zoom_by(0.90)
			KEY_MINUS, KEY_KP_SUBTRACT: _zoom_by(1.11)
			_: key_hit = false
		if key_hit:
			get_viewport().set_input_as_handled()


func _on_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		if event.pressed and hud.button_at(event.position) == 0:
			var gain := 0.894 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.119
			_zoom_by(pow(gain, maxf(1.0, event.factor)))
			get_viewport().set_input_as_handled()
		return
	if event.button_index != MOUSE_BUTTON_LEFT and event.button_index != MOUSE_BUTTON_RIGHT:
		return
	if event.pressed:
		if hud.button_at(event.position) != 0 or _mouse_button != 0:
			return
		var focus := get_viewport().gui_get_focus_owner()
		if focus != null:
			focus.release_focus()
		_mouse_button = event.button_index
		_cursor_start = event.position
		_dragged = false
	elif _mouse_button == event.button_index:
		if not _dragged and event.button_index == MOUSE_BUTTON_LEFT and hud.button_at(event.position) == 0:
			_pet_if_hit(event.position)
		_mouse_button = 0
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	else:
		return
	get_viewport().set_input_as_handled()


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _touches.is_empty():
			_touch_start = event.position
			_touch_moved = false
			_touch_command = hud.button_at(event.position)
		else:
			_touch_moved = true
			_touch_command = 0
		_touches[event.index] = event.position
	elif _touches.has(event.index):
		_touches.erase(event.index)
		if _touches.is_empty() and not _touch_moved and not event.canceled:
			var released_on := hud.button_at(event.position)
			if _touch_command == released_on:
				match released_on:
					1: dog.pet()
					2: reset_view()
					_: _pet_if_hit(event.position)
	get_viewport().set_input_as_handled()


func _on_touch_drag(event: InputEventScreenDrag) -> void:
	if not _touches.has(event.index):
		return
	var before: Vector2 = _touches[event.index]
	_touches[event.index] = event.position
	if _touches.size() == 2:
		for id: int in _touches:
			if id != event.index:
				var other: Vector2 = _touches[id]
				_zoom_by(before.distance_to(other) / maxf(1.0, event.position.distance_to(other)))
	elif _touches.size() == 1 and _touch_command == 0:
		if _touch_moved:
			_orbit(event.relative)
		elif event.position.distance_to(_touch_start) > 6.0:
			_touch_moved = true
			_orbit(event.position - _touch_start)
	get_viewport().set_input_as_handled()


func _orbit(motion: Vector2) -> void:
	var height := maxf(430.0, get_viewport().get_visible_rect().size.y)
	set_view(_aim_yaw - motion.x * 4.2 / height, _aim_pitch + motion.y * 2.3 / height, _aim_zoom)


func _zoom_by(multiplier: float) -> void:
	set_view(_aim_yaw, _aim_pitch, _aim_zoom * multiplier)


func _pet_if_hit(screen_point: Vector2) -> void:
	if dog.hit_test(camera.project_ray_origin(screen_point), camera.project_ray_normal(screen_point)):
		dog.pet()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_mouse_button = 0
		_touches.clear()
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

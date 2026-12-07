extends RefCounted

static func install() -> void:
	_action(&"tale_up", [KEY_W, KEY_UP])
	_action(&"tale_down", [KEY_S, KEY_DOWN])
	_action(&"tale_left", [KEY_A, KEY_LEFT])
	_action(&"tale_right", [KEY_D, KEY_RIGHT])
	_action(&"tale_tail", [KEY_J])
	_action(&"tale_paw", [KEY_K])
	_action(&"tale_pounce", [KEY_L])
	_action(&"tale_sniff", [KEY_I], MOUSE_BUTTON_RIGHT)
	_action(&"tale_plead", [KEY_Q])
	_action(&"tale_dash", [KEY_SPACE])
	_action(&"tale_burst", [KEY_E])
	_action(&"tale_use", [KEY_F])
	_action(&"tale_retry", [KEY_R])
	_action(&"tale_camera", [KEY_V])


static func _action(label: StringName, keys: Array, mouse := 0) -> void:
	if InputMap.has_action(label):
		return
	InputMap.add_action(label)
	for code: int in keys:
		var key := InputEventKey.new()
		key.physical_keycode = code as Key
		InputMap.action_add_event(label, key)
	if mouse != 0:
		var button := InputEventMouseButton.new()
		button.button_index = mouse as MouseButton
		InputMap.action_add_event(label, button)

extends Control

signal retry_requested
signal portrait_requested

const LETTERS = preload("res://art/adventure-ui.woff2")
const BRUSH = preload("res://art/adventure-title.woff2")
const SEAL = preload("res://art/ink-seal.svg")
const UMBER := Color("50392d")
const QUIET := Color("705a42")
const LINE := Color(0.42, 0.34, 0.23, 0.31)
const RED := Color("a4523b")
const OCHRE := Color("ad773c")
const GREEN := Color("547b67")
const CREAM := Color(0.98, 0.94, 0.84, 0.94)
const SOFT := Color(0.98, 0.94, 0.84, 0.84)
const KEYS := ["右键 / I", "左键 / J", "K", "L", "Q", "空格", "E"]
const WORDS := ["闻味", "棍尾", "前爪", "扑", "求饶", "冲撞", "撒欢"]

var _s := 1.0
var _frame: Dictionary = {}
var _retry: Button
var _portrait: Button
var _overlay := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_retry = _button("再走一次", true)
	_retry.pressed.connect(retry_requested.emit)
	_portrait = _button("角色展台", false)
	_portrait.pressed.connect(portrait_requested.emit)
	_retry.hide()
	resized.connect(_layout)
	_layout()


func _button(word: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = word
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", LETTERS)
	b.add_theme_color_override("font_color", Color("fcebd0") if primary else UMBER)
	b.add_theme_color_override("font_hover_color", Color("fff4e1") if primary else UMBER)
	b.add_theme_stylebox_override("normal", _panel(RED if primary else CREAM, LINE, 7, true))
	b.add_theme_stylebox_override("hover", _panel(Color("b56548") if primary else Color("fff1d7"), LINE, 7, true))
	b.add_theme_stylebox_override("pressed", _panel(Color("863e2e") if primary else Color("dacba4"), LINE, 7))
	add_child(b)
	return b


func _layout() -> void:
	_s = clampf(minf(size.x / 1440.0, size.y / 900.0), 0.48, 1.57)
	var margin := 34.0 * _s
	if _overlay:
		var x := size.x * 0.5
		var y := size.y * 0.5 + 92.0 * _s
		_retry.position = Vector2(x - 153.0 * _s, y)
		_retry.size = Vector2(147, 42) * _s
		_portrait.position = Vector2(x + 11.0 * _s, y)
		_portrait.size = Vector2(147, 42) * _s
	else:
		_portrait.position = Vector2(size.x - margin - 109.0 * _s, margin + 88.0 * _s)
		_portrait.size = Vector2(109, 34) * _s
	for b in [_retry, _portrait]:
		b.add_theme_font_size_override("font_size", maxi(10, roundi(14.0 * _s)))
	queue_redraw()


func present(frame: Dictionary) -> void:
	_frame = frame
	var open := bool(_frame.get("complete", false)) or bool(_frame.get("lost", false))
	_portrait.visible = open or int(_frame.get("page", 0)) == 0
	if open != _overlay:
		_overlay = open
		_retry.visible = _overlay
		_retry.text = "回到检查点" if bool(_frame.get("lost", false)) and bool(_frame.get("checkpoint", false)) else "再走一次"
		_layout()
	queue_redraw()


func _draw() -> void:
	if _frame.is_empty():
		return
	var hurt := float(_frame.hurt)
	if hurt > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.64, 0.21, 0.16, 0.12 * hurt))
	_header()
	_bottom()
	if not _overlay:
		_world_pin()
		var tip: String = _frame.tip
		if not tip.is_empty():
			_toast(tip)
	else:
		_end_page()


func _header() -> void:
	var m := 34.0 * _s
	var crest := Rect2(Vector2(m, m), Vector2(257, 77) * _s)
	draw_style_box(_panel(CREAM, LINE, 9, true), crest)
	draw_texture_rect(SEAL, Rect2(crest.position + Vector2(12, 14) * _s, Vector2(50, 50) * _s), false)
	_text("风信大陆  /  01", crest.position + Vector2(73, 27) * _s, 12, RED)
	_text("芦苇旧桥", crest.position + Vector2(70, 62) * _s, 36, UMBER, BRUSH)
	var width := 423.0 * _s
	var goal := Rect2(Vector2((size.x - width) * 0.5, m), Vector2(width, 71.0 * _s))
	draw_style_box(_panel(CREAM, LINE, 8, true), goal)
	_diamond(goal.position + Vector2(24, 27) * _s, 4.0 * _s, RED)
	_text("当前目标", goal.position + Vector2(36, 30) * _s, 12, RED)
	_text(String(_frame.goal), goal.position + Vector2(20, 56) * _s, 20, UMBER)
	var hp := Rect2(Vector2(size.x - m - 195.0 * _s, m), Vector2(195, 76) * _s)
	draw_style_box(_panel(CREAM, LINE, 8, true), hp)
	_text("爪力", hp.position + Vector2(14, 32) * _s, 13, UMBER)
	for i in 5:
		_heart(hp.position + Vector2(63 + i * 25, 27) * _s, 9.0 * _s, RED if i < int(_frame.hearts) else Color("c4b28f"))
	_rule(hp.position + Vector2(12, 45) * _s, hp.position + Vector2(183, 45) * _s)
	_text("松脂", hp.position + Vector2(14, 65) * _s, 12, UMBER)
	for i in 3:
		var bead := hp.position + Vector2(58 + i * 20, 61) * _s
		var filled := i < int(_frame.get("resin", 0))
		if filled:
			draw_circle(bead, 5.4 * _s, Color("c98b3f"))
			draw_circle(bead + Vector2(-1.4, -1.5) * _s, 1.9 * _s, Color("f3d7a2"))
		else:
			draw_circle(bead, 5.2 * _s, Color("b3a583"))
			draw_circle(bead, 3.9 * _s, Color(0.985, 0.949, 0.855, 1.0))
	_text(String(_frame.get("resin_hint", "")), hp.position + Vector2(112, 66) * _s, 11, QUIET)
	if int(_frame.boss) >= 0:
		_boss_meter(goal.position + Vector2(10, 83) * _s, 403.0 * _s)


func _boss_meter(at: Vector2, width: float) -> void:
	draw_style_box(_panel(CREAM, LINE, 7, true), Rect2(at, Vector2(width, 69 * _s)))
	_text("苔甲兽", at + Vector2(15, 24) * _s, 13, UMBER)
	var full := int(_frame.boss)
	for i in 8:
		var origin := at + Vector2(82.0 * _s + (width - 99.0 * _s) * i / 8.0, 14.0 * _s)
		draw_style_box(_panel(GREEN if i < full else Color("cbbd9b"), Color.TRANSPARENT, 2), Rect2(origin, Vector2((width - 103.0 * _s) / 8.0 - 2 * _s, 10.0 * _s)))
	_text(String(_frame.boss_hint), at + Vector2(15, 53) * _s, 14, QUIET)


func _bottom() -> void:
	var y := size.y - 94.0 * _s
	var m := 34.0 * _s
	var track_width := 840.0 * _s
	var x := (size.x - track_width) * 0.5
	var tray := Rect2(Vector2(x, y), Vector2(track_width, 62 * _s))
	draw_style_box(_panel(CREAM, LINE, 9, true), tray)
	for i in KEYS.size():
		var col := x + track_width * float(i) / KEYS.size()
		var active: bool = [
			bool(_frame.trace), bool(_frame.tail), bool(_frame.get("paw", false)),
			bool(_frame.get("pounce", false)), bool(_frame.plea),
			float(_frame.charge) > 0.0, int(_frame.sparks) == 3 or float(_frame.burst) > 0.0,
		][i]
		var tone := GREEN if i == 0 else (OCHRE if i == KEYS.size() - 1 else RED)
		if i > 0:
			_rule(Vector2(col, y + 12.0 * _s), Vector2(col, y + 50.0 * _s))
		if active:
			draw_style_box(_panel(Color(tone, 0.15), Color(tone, 0.31), 6), Rect2(Vector2(col + 4.0 * _s, y + 4.0 * _s), Vector2(track_width / KEYS.size() - 8.0 * _s, 54.0 * _s)))
		_diamond(Vector2(col + 15.0 * _s, y + 18.0 * _s), 3.0 * _s, tone)
		_text(KEYS[i], Vector2(col + 25.0 * _s, y + 23.0 * _s), 12, tone)
		_text(WORDS[i], Vector2(col + 14.0 * _s, y + 48.0 * _s), 19, UMBER)
		if i == 5 and float(_frame.charge) > 0.0:
			draw_line(Vector2(col + 64.0 * _s, y + 44.0 * _s), Vector2(col + (64.0 + 46.0 * float(_frame.charge)) * _s, y + 44.0 * _s), RED, 3.0 * _s, true)
	var movement := Rect2(Vector2(m, y), Vector2(234, 62) * _s)
	draw_style_box(_panel(SOFT, LINE, 8), movement)
	_text("WASD / 方向键 · 移动", movement.position + Vector2(13, 24) * _s, 13, UMBER)
	_text("F 交互   R 重来   V 震动", movement.position + Vector2(13, 46) * _s, 11, QUIET)
	var fire := Rect2(Vector2(size.x - m - 203.0 * _s, y), Vector2(203, 62) * _s)
	draw_style_box(_panel(SOFT, LINE, 8), fire)
	_text("起劲", fire.position + Vector2(15, 37) * _s, 15, UMBER)
	var enabled := float(_frame.burst) > 0.0
	for i in 3:
		var a := fire.position + Vector2(73 + i * 38, 30) * _s
		var lit := i < int(_frame.sparks) or (enabled and float(_frame.burst) / 4.25 > float(i) / 3.0)
		_diamond(a, 10.1 * _s, (Color("ca8d44") if not enabled else Color("ce6645")) if lit else Color("c7b28b"))
		if lit:
			_diamond(a + Vector2(-1.35, -1.20) * _s, 4.3 * _s, Color("efd59a"))


func _toast(line: String) -> void:
	var wrap := minf((maxf(268.0, _width(line, 16, LETTERS) / _s + 84.0)) * _s, size.x * 0.88)
	var rect := Rect2(Vector2((size.x - wrap) * 0.5, size.y - 147.0 * _s), Vector2(wrap, 36.0 * _s))
	draw_style_box(_panel(Color(0.991, 0.954, 0.859, 0.95), LINE, 7, true), rect)
	_diamond(rect.position + Vector2(20, 17) * _s, 3.2 * _s, OCHRE)
	_center(line, rect.get_center() + Vector2(10, 5.5) * _s, 16, UMBER)


func _world_pin() -> void:
	var point: Vector2 = _frame.mark
	if not point.is_finite() or point.y < 115 * _s or point.y > size.y - 152 * _s or point.x < 70 * _s or point.x > size.x - 70 * _s:
		return
	var line: String = _frame.mark_label
	var w := maxf(38.0 * _s, _width(line, 14, LETTERS) + 27.0 * _s)
	var rect := Rect2(point - Vector2(w * 0.5, 28.0 * _s), Vector2(w, 28.0 * _s))
	var loud := bool(_frame.emphasize)
	draw_style_box(_panel(Color("fff0cf") if loud else CREAM, Color(0.56, 0.34, 0.20, 0.53), 5, true), rect)
	_center(line, rect.get_center() + Vector2(0, 4.5) * _s, 14, UMBER)
	_diamond(point + Vector2(0, 3.5) * _s, 3.7 * _s, RED if loud else OCHRE)


func _end_page() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.18, 0.13, 0.47))
	var center := size * 0.5
	var panel := Rect2(center - Vector2(286, 163) * _s, Vector2(572, 326) * _s)
	draw_style_box(_panel(Color("f9eccd"), Color("a78a60"), 12, true), panel)
	var done := bool(_frame.complete)
	var kind := "风信大陆  /  01   ·   第一枚风铃碎片" if done else "风信大陆  /  01   ·   休息一下"
	_center(kind, center + Vector2(0, -110) * _s, 13, RED)
	_center("风铃归来" if done else "歇一下", center + Vector2(0, -23) * _s, 68, UMBER, BRUSH)
	_rule(center + Vector2(-144, -3) * _s, center + Vector2(144, -3) * _s)
	var story := "莉莉还回了松果。旧桥重新响起了风铃。" if bool(_frame.peaceful) else "莉莉打退了苔甲兽。对岸的香路重新亮了。"
	if not done:
		story = "莉莉累了。恢复爪力，再试一次吧。"
	_center(story, center + Vector2(0, 43) * _s, 17, QUIET)
	_center("按 R 继续" if not done else "芦苇旧桥 · 完", center + Vector2(0, 66) * _s, 11, RED)


func _panel(color: Color, edge: Color, radius: float, shade := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = edge
	box.set_border_width_all(0 if edge.a <= 0.0 else 1)
	box.set_corner_radius_all(roundi(radius * _s))
	if shade:
		box.shadow_color = Color(0.31, 0.22, 0.15, 0.15)
		box.shadow_size = maxi(1, roundi(5.0 * _s))
		box.shadow_offset = Vector2(0, 2) * _s
	return box


func _text(word: String, at: Vector2, font_size: float, col: Color, font: Font = LETTERS) -> void:
	draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(8, roundi(font_size * _s)), col)


func _width(word: String, font_size: float, font: Font) -> float:
	return font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(8, roundi(font_size * _s))).x


func _center(word: String, at: Vector2, font_size: float, col: Color, font: Font = LETTERS) -> void:
	_text(word, at - Vector2(_width(word, font_size, font) * 0.5, 0), font_size, col, font)


func _diamond(at: Vector2, width: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -width), at + Vector2(width * 0.84, 0), at + Vector2(0, width), at + Vector2(-width * 0.84, 0)]), color)


func _heart(at: Vector2, width: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 32:
		var v := TAU * float(i) / 32.0
		var sin_v := sin(v)
		var x := sin_v * sin_v * sin_v
		var y := -(13.0 * cos(v) - 5.0 * cos(2.0 * v) - 2.0 * cos(3.0 * v) - cos(4.0 * v)) / 16.0
		pts.append(at + Vector2(x, y) * width)
	draw_colored_polygon(pts, color)


func _rule(a: Vector2, b: Vector2) -> void:
	draw_line(a, b, LINE, maxf(0.7, _s), true)

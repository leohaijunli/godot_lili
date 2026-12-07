extends Control

signal pet_pressed
signal reset_pressed

const TITLE_FONT: FontFile = preload("res://art/display-serif.ttf")
const UI_FONT: FontFile = preload("res://art/atelier-ui.woff2")
const MARK: Texture2D = preload("res://art/atelier.svg")
const PAW: Texture2D = preload("res://art/ui-paw.svg")
const RESET: Texture2D = preload("res://art/ui-reset.svg")
const INK := Color("373a30")
const SECONDARY := Color("5a5649")
const MUTED := Color("6f604f")
const RUSSET := Color("835b44")
const RULE := Color(0.32, 0.27, 0.19, 0.24)

var _serif: FontVariation
var _pet_button: Button
var _reset_button: Button
var _s := 1.0
var _gutter := 64.0
var _intro_y := 250.0
var _compact := false
var _reaction_center := Vector2.ZERO
var _reaction_age := 2.0


static func is_compact(bounds: Vector2) -> bool:
	return bounds.x < 830.0 or bounds.x / maxf(1.0, bounds.y) < 1.24


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_serif = FontVariation.new()
	_serif.base_font = TITLE_FONT
	_serif.variation_opentype = {"wght": 590}
	_pet_button = _make_button("摸摸头", PAW, pet_pressed)
	_reset_button = _make_button("还原视角", RESET, reset_pressed)
	resized.connect(_layout)
	_layout()


func _make_button(text: String, icon: Texture2D, action: Signal) -> Button:
	var button := Button.new()
	button.text = text
	button.icon = icon
	button.expand_icon = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", UI_FONT)
	button.pressed.connect(action.emit)
	add_child(button)
	return button


func _box(fill: Color, stroke: Color, radius: float, width: int = 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = stroke
	box.set_border_width_all(width)
	box.set_corner_radius_all(roundi(radius))
	box.content_margin_left = 11.0 * _s
	box.content_margin_right = 11.0 * _s
	return box


func _style_button(button: Button, primary: bool) -> void:
	var normal: StyleBoxFlat
	var hover: StyleBoxFlat
	var pressed: StyleBoxFlat
	var text_color := Color("fbedd8") if primary else INK
	if primary:
		normal = _box(Color("404f43"), Color("596556"), 10.0 * _s)
		normal.shadow_color = Color(0.23, 0.22, 0.15, 0.15)
		normal.shadow_size = roundi(_s * 6.0)
		normal.shadow_offset = Vector2(0, 2.0) * _s
		hover = _box(Color("516350"), Color("5b6d55"), 10.0 * _s)
		pressed = _box(Color("333e32"), Color("404f43"), 10.0 * _s)
	else:
		normal = _box(Color(0.985, 0.947, 0.88, 0.37), RULE, 8.0 * _s)
		hover = _box(Color(0.985, 0.947, 0.88, 0.72), Color(0.32, 0.27, 0.19, 0.46), 8.0 * _s)
		pressed = _box(Color(0.858, 0.79, 0.67, 0.62), RULE, 8.0 * _s)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, Color("a87650"), 10.0 * _s, 2))
	for item in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(item, text_color)
	button.add_theme_font_size_override("font_size", roundi(_s * (16.0 if primary else 14.0)))
	button.add_theme_constant_override("h_separation", roundi(8.0 * _s))
	button.add_theme_constant_override("icon_max_width", roundi((21.0 if primary else 19.0) * _s))


func _layout() -> void:
	_compact = is_compact(size)
	_s = clampf(minf(size.x / 1440.0, size.y / 900.0), 0.69, 1.55)
	if _compact:
		_s = clampf(minf(size.x / 750.0, size.y / 850.0), 0.70, 1.15)
	_gutter = (36.0 if _compact else 64.0) * _s
	_intro_y = maxf(116.0 * _s, size.y * 0.256)
	_style_button(_pet_button, true)
	_style_button(_reset_button, false)
	_pet_button.size = Vector2(156, 51) * _s
	_reset_button.size = Vector2(129, 40) * _s
	if _compact:
		_pet_button.position = Vector2(_gutter, size.y - 109.0 * _s)
		_reset_button.position = Vector2(size.x - _gutter - _reset_button.size.x, size.y - 104.0 * _s)
	else:
		_pet_button.position = Vector2(103.0 * _s, _intro_y + 426.0 * _s)
		_reset_button.position = Vector2(size.x - _gutter - _reset_button.size.x, size.y - 66.0 * _s)
	queue_redraw()


func button_at(point: Vector2) -> int:
	if _pet_button.get_global_rect().has_point(point):
		return 1
	if _reset_button.get_global_rect().has_point(point):
		return 2
	return 0


func update_reaction(center: Vector2, age: float) -> void:
	var dirty := (_reaction_age < 1.45 or age < 1.45)
	_reaction_age = age
	_reaction_center = center
	if dirty:
		var text := "再摸一下" if age < 1.45 else "摸摸头"
		if _pet_button.text != text:
			_pet_button.text = text
		queue_redraw()


func _text(message: String, at: Vector2, points: float, color: Color = INK, font: Font = UI_FONT) -> void:
	draw_string(font, at, message, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(points * _s), color)


func _tracked(message: String, at: Vector2, points: float, spacing: float, color: Color) -> void:
	var pen := at
	var font_size := roundi(points * _s)
	for ch in message:
		draw_string(UI_FONT, pen, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		pen.x += UI_FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + spacing * _s


func _draw() -> void:
	if _serif == null:
		return
	_draw_header()
	if _compact:
		_draw_compact_intro()
	else:
		_draw_intro()
	_draw_footer()
	if _reaction_age < 1.16:
		_draw_reaction()


func _draw_header() -> void:
	var top := (25.0 if _compact else 30.0) * _s
	draw_texture_rect(MARK, Rect2(Vector2(_gutter - 2.0 * _s, top), Vector2(46, 46) * _s), false)
	_tracked("羊毛工坊", Vector2(_gutter + 59.0 * _s, top + 20.0 * _s), 16.0, 2.0, INK)
	_tracked("THE FELT ATELIER", Vector2(_gutter + 60.0 * _s, top + 38.0 * _s), 10.0, 1.67, MUTED)
	var rule_y := top + 65.0 * _s
	draw_line(Vector2(_gutter, rule_y), Vector2(size.x - _gutter, rule_y), RULE, maxf(_s, 1.0), true)
	var pill_origin := Vector2(size.x - _gutter - 106 * _s, top + 7 * _s)
	var pill := _box(Color(0.99, 0.96, 0.90, 0.37), RULE, 17.0 * _s)
	draw_style_box(pill, Rect2(pill_origin, Vector2(106, 33) * _s))
	draw_circle(pill_origin + Vector2(16.5, 16.5) * _s, 3.3 * _s, Color("758365"), true, -1.0, true)
	_text("实时 3D", pill_origin + Vector2(30, 21.5) * _s, 13.0, SECONDARY)


func _draw_intro() -> void:
	var x := 103.0 * _s
	var y := _intro_y
	draw_line(Vector2(x, y + 9.0 * _s), Vector2(x + 33.0 * _s, y + 9.0 * _s), Color("996c4f"), 1.3 * _s, true)
	_tracked("01  /  针毡肖像", Vector2(x + 46.0 * _s, y + 14.0 * _s), 12.0, 2.05, RUSSET)
	_text("Lili", Vector2(x - 7.0 * _s, y + 154.0 * _s), 164.0, INK, _serif)
	_tracked("虎斑小狗", Vector2(x + 2.0 * _s, y + 199.0 * _s), 26.0, 3.0, INK)
	_text("暖褐虎斑，安静的目光。", Vector2(x + 2.0 * _s, y + 250.0 * _s), 17.0, SECONDARY)
	_text("把照片里的它，捏进柔软的羊毛。", Vector2(x + 2.0 * _s, y + 278.0 * _s), 17.0, SECONDARY)
	draw_line(Vector2(x, y + 311.0 * _s), Vector2(x + 288.0 * _s, y + 311.0 * _s), RULE, 1.0, true)
	_tracked("毛色样本", Vector2(x + 2.0 * _s, y + 339.0 * _s), 12.0, 1.1, SECONDARY)
	_tracked("WOOL PALETTE", Vector2(x + 79.0 * _s, y + 339.0 * _s), 10.0, 1.6, MUTED)
	var swatch_y := y + 376.0 * _s
	_swatch(Vector2(x + 12.0 * _s, swatch_y), Color("4c3b32"), "炭棕", 1.0)
	_swatch(Vector2(x + 107.0 * _s, swatch_y), Color("a37352"), "蜜褐", 2.0)
	_swatch(Vector2(x + 202.0 * _s, swatch_y), Color("dbc09b"), "奶白", 3.0)


func _swatch(center: Vector2, dye: Color, label: String, seed_value: float) -> void:
	var r := 11.5 * _s
	draw_circle(center, r, dye, true, -1.0, true)
	for i in 37:
		var n := float(i) + seed_value * 7.683
		var a := fposmod(n * 2.399963, TAU)
		var t := sqrt(fposmod(sin(n * 18.544) * 17651.768, 1.0))
		var p := center + Vector2(cos(a), sin(a)) * ((r - 2.5 * _s) * t)
		var streak := Vector2(0.9, 0.5 + sin(n) * 0.8) * _s
		var fleece := dye.lerp(Color("fff0d8"), 0.16 + sin(n * 1.16) * 0.11)
		draw_line(p - streak, p + streak, fleece, maxf(0.72 * _s, 0.53), true)
	draw_circle(center, r, Color(0.22, 0.16, 0.10, 0.24), false, 1.0, true)
	_text(label, center + Vector2(21.0, 4.5) * _s, 13.0, SECONDARY)


func _draw_compact_intro() -> void:
	var x := _gutter
	var top := 116.0 * _s
	_tracked("01  /  针毡肖像", Vector2(x, top), 11.0, 1.7, RUSSET)
	_text("Lili", Vector2(x - 3.0 * _s, top + 70.0 * _s), 83.0, INK, _serif)
	_tracked("虎斑小狗", Vector2(x + 122.0 * _s, top + 66.0 * _s), 21.0, 2.1, INK)


func _draw_footer() -> void:
	var rule_height := (49.0 if _compact else 89.0) * _s
	draw_line(Vector2(_gutter, size.y - rule_height), Vector2(size.x - _gutter, size.y - rule_height), RULE, 1.0, true)
	var y := size.y - (24.0 if _compact else 45.0) * _s
	var left := Vector2(_gutter + 8.0 * _s, y)
	_draw_drag_icon(left)
	_text("拖动旋转", left + Vector2(21.0, 4.9) * _s, 13.0, SECONDARY)
	draw_circle(left + Vector2(94.0, 0.4) * _s, 1.7 * _s, RUSSET, true, -1.0, true)
	var next := left + Vector2(119.0, 0.0) * _s
	_draw_zoom_icon(next)
	_text("捏合缩放" if DisplayServer.is_touchscreen_available() else "滚轮缩放", next + Vector2(15.0, 4.9) * _s, 13.0, SECONDARY)
	if not _compact and size.x > 1040.0:
		_tracked("FELT FIGURINE  /  01", Vector2(size.x * 0.64 - 72.0 * _s, y + 4.0 * _s), 10.0, 2.0, MUTED)


func _draw_drag_icon(at: Vector2) -> void:
	for direction in [-1.0, 1.0]:
		var end := at + Vector2(8.0 * direction, 0) * _s
		draw_line(at, end, MUTED, 1.08, true)
		for height in [-4.0, 4.0]:
			draw_line(end, end + Vector2(-4.0 * direction, height) * _s, MUTED, 1.08, true)


func _draw_zoom_icon(at: Vector2) -> void:
	var box := _box(Color.TRANSPARENT, MUTED, 6.5 * _s)
	draw_style_box(box, Rect2(at - Vector2(5.5, 8.5) * _s, Vector2(11.0, 17.0) * _s))
	draw_line(at - Vector2(0, 4.5) * _s, at - Vector2(0, 0.5) * _s, MUTED, 1.05, true)


func _draw_reaction() -> void:
	var uptake := smoothstep(0.13, 0.31, _reaction_age)
	var strength := uptake * (1.0 - smoothstep(0.57, 1.16, _reaction_age))
	if strength <= 0.0:
		return
	var rise := smoothstep(0.12, 1.16, _reaction_age)
	var center := _reaction_center + Vector2(36.0 + 15.0 * rise, -9.0 - rise * 55.0) * _s
	_draw_heart(center, (11.0 + 5.0 * rise) * _s, Color(0.67, 0.36, 0.27, strength * 0.94))
	_draw_heart(center + Vector2(25, 22) * _s, 7.0 * _s, Color(0.72, 0.45, 0.33, strength * 0.67))


func _draw_heart(center: Vector2, radius: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in 40:
		var t := TAU * float(i) / 40.0
		var x := pow(sin(t), 3.0)
		var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 16.0
		points.append(center + Vector2(x, y) * radius)
	draw_colored_polygon(points, tint)

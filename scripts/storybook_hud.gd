extends "res://scripts/atelier_hud.gd"

const BRUSH: FontFile = preload("res://art/ink-brush.woff2")
const CAPTIONS: FontFile = preload("res://art/ink-ui.woff2")
const SEAL_TEXTURE: Texture2D = preload("res://art/ink-seal.svg")
const SUMI := Color("50382f")
const WALNUT := Color("655042")
const CARVED := Color("9a503c")
const FOLIO_LINE := Color(0.44, 0.27, 0.18, 0.26)

var _adventure_button: Button


func _ready() -> void:
	super._ready()
	if get_tree().has_meta(&"chapter_return"):
		var back := Button.new()
		back.text = "返回冒险"
		back.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		back.add_theme_font_override("font", preload("res://art/adventure-ui.woff2"))
		back.pressed.connect(_return_to_chapter)
		add_child(back)
		_adventure_button = back
		_layout()


func _layout() -> void:
	super._layout()
	if not _compact:
		_pet_button.position = Vector2(106.0 * _s, _intro_y + 373.0 * _s)
	var base := _box(Color("8b4938"), Color("a4644b"), 6.0 * _s)
	base.shadow_color = Color(0.34, 0.23, 0.16, 0.16)
	base.shadow_size = roundi(_s * 5.0)
	base.shadow_offset = Vector2(0, 2) * _s
	_pet_button.add_theme_stylebox_override("normal", base)
	_pet_button.add_theme_stylebox_override("hover", _box(Color("a05a43"), Color("a6684d"), 6.0 * _s))
	_pet_button.add_theme_stylebox_override("pressed", _box(Color("733c30"), Color("844733"), 6.0 * _s))
	if is_instance_valid(_adventure_button):
		_style_button(_adventure_button, false)
		_adventure_button.size = Vector2(122.0, 30.0) * _s
		_adventure_button.position = Vector2(size.x - _gutter - _adventure_button.size.x, (72.0 if not _compact else 67.0) * _s)


func _return_to_chapter() -> void:
	get_tree().remove_meta(&"chapter_return")
	get_tree().change_scene_to_file("res://scenes/adventure/old_bridge.tscn")


func _draw() -> void:
	if _serif == null:
		return
	_book_header()
	if _compact:
		_book_compact()
	else:
		_book_title()
	_book_footer()
	if _reaction_age < 1.16:
		_draw_reaction()


func _book_header() -> void:
	var top := (25.0 if _compact else 30.0) * _s
	var logo := Rect2(Vector2(_gutter - 3.0 * _s, top), Vector2(48, 48) * _s)
	draw_texture_rect(SEAL_TEXTURE, logo, false)
	_text("彩 墨 绘 本", Vector2(_gutter + 56.0 * _s, top + 20.0 * _s), 16.0, SUMI, CAPTIONS)
	_tracked("A LITTLE INK TALE", Vector2(_gutter + 57.0 * _s, top + 38.0 * _s), 10.0, 1.62, WALNUT)
	var divider_y := top + 65.0 * _s
	draw_line(Vector2(_gutter, divider_y), Vector2(size.x - _gutter, divider_y), FOLIO_LINE, 1.0, true)
	var badge := Vector2(size.x - _gutter - 122.0 * _s, top + 7.0 * _s)
	draw_style_box(_box(Color(1.0, 0.97, 0.90, 0.33), FOLIO_LINE, 5.0 * _s), Rect2(badge, Vector2(122, 33) * _s))
	var marker := badge + Vector2(15, 16.5) * _s
	draw_colored_polygon(PackedVector2Array([marker + Vector2(0, -4) * _s, marker + Vector2(3.8, 0) * _s, marker + Vector2(0, 4) * _s, marker + Vector2(-3.8, 0) * _s]), CARVED)
	_text("纸纹 / 实时 3D", badge + Vector2(28, 21) * _s, 12.0, WALNUT, CAPTIONS)


func _book_title() -> void:
	var x := 103.0 * _s
	var y := _intro_y
	_ink_rule(Vector2(x + 2.0 * _s, y + 10.0 * _s), 34.0 * _s)
	_tracked("LILI  /  01", Vector2(x + 51.0 * _s, y + 14.0 * _s), 12.0, 2.6, CARVED)
	_text("秋日", Vector2(x - 5.0 * _s, y + 137.0 * _s), 130.0, SUMI, BRUSH)
	_text("小庭", Vector2(x + 7.0 * _s, y + 251.0 * _s), 130.0, SUMI, BRUSH)
	_carve(Vector2(x + 275.0 * _s, y + 217.0 * _s), 32.0 * _s)
	_text("暖阳落在小庭里，", Vector2(x + 5.0 * _s, y + 305.0 * _s), 17.0, WALNUT, CAPTIONS)
	_text("虎斑小狗正等你摸摸头。", Vector2(x + 5.0 * _s, y + 333.0 * _s), 17.0, WALNUT, CAPTIONS)


func _book_compact() -> void:
	var top := 114.0 * _s
	_tracked("LILI  /  01", Vector2(_gutter + 3.0 * _s, top), 11.0, 2.04, CARVED)
	_text("秋日小庭", Vector2(_gutter - 2.0 * _s, top + 70.0 * _s), 78.0, SUMI, BRUSH)
	_carve(Vector2(_gutter + 325.0 * _s, top + 44.0 * _s), 24.0 * _s)


func _ink_rule(at: Vector2, width: float) -> void:
	var points := PackedVector2Array()
	for i in 13:
		var t := float(i) / 12.0
		points.append(at + Vector2(t * width, (sin(t * 6.2) * 0.73 + sin(t * 17.0) * 0.19) * _s))
	draw_polyline(points, CARVED, 1.47 * _s, true)


func _carve(at: Vector2, w: float) -> void:
	draw_colored_polygon(PackedVector2Array([at + Vector2(1, 0) * _s, at + Vector2(w, 2.0 * _s), at + Vector2(w - _s, w), at + Vector2(0, w - 2.0 * _s)]), Color("a45943"))
	draw_rect(Rect2(at + Vector2.ONE * (3.6 * _s), Vector2.ONE * (w - 7.2 * _s)), Color(0.98, 0.88, 0.70, 0.72), false, 0.8)
	_text("犬", at + Vector2(4.1 * _s, w * 0.81), 20.0 if _compact else 25.0, Color("f7e2bd"), BRUSH)


func _book_footer() -> void:
	var rule_y := size.y - (49.0 if _compact else 89.0) * _s
	draw_line(Vector2(_gutter, rule_y), Vector2(size.x - _gutter, rule_y), FOLIO_LINE, 1.0, true)
	var y := size.y - (24.0 if _compact else 45.0) * _s
	var left := Vector2(_gutter + 8.0 * _s, y)
	_draw_drag_icon(left)
	_text("拖动旋转", left + Vector2(21.0, 4.9) * _s, 13.0, WALNUT)
	draw_circle(left + Vector2(94.0, 0.4) * _s, 1.6 * _s, CARVED, true, -1.0, true)
	var next := left + Vector2(119.0, 0.0) * _s
	_draw_zoom_icon(next)
	_text("捏合缩放" if DisplayServer.is_touchscreen_available() else "滚轮缩放", next + Vector2(15.0, 4.9) * _s, 13.0, WALNUT)
	if not _compact and size.x > 1040.0:
		_tracked("AN AUTUMN INK TALE", Vector2(size.x * 0.652 - 80.0 * _s, y + 4.0 * _s), 10.0, 1.9, WALNUT)

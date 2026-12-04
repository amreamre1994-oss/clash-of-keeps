class_name UIThemeHelper
extends RefCounted

static func panel_style(bg: Color = Color(0.07, 0.10, 0.16, 0.94), border: Color = Color(0.22, 0.78, 0.96, 0.85), radius: int = 16, border_w: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

static func apply_btn_styles(btn: Button, bg: Color, border: Color, radius: int = 12) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.border_color = border
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(radius)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.14)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.16)

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.16, 0.18, 0.24, 0.7)
	disabled.border_color = Color(0.32, 0.36, 0.44, 0.5)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

static func make_btn(text: String, bg: Color = Color(0.14, 0.45, 0.75), border: Color = Color(0.32, 0.88, 1.0), min_size: Vector2 = Vector2(120, 44), font_size: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.65, 0.68, 0.75))
	b.text_direction = Control.TEXT_DIRECTION_AUTO
	apply_btn_styles(b, bg, border)
	b.pressed.connect(func(): SoundFX.play("ui_click", -8.0))
	return b

static func make_lbl(text: String, size: int = 18, color: Color = Color.WHITE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_RIGHT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.text_direction = Control.TEXT_DIRECTION_AUTO
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	return l

static func style_progress_bar(bar: ProgressBar, fill_col: Color, bg_col: Color = Color(0.10, 0.12, 0.18, 0.92), radius: int = 8) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.set_corner_radius_all(radius)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(radius)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false

class_name UI
extends RefCounted
## Chhote shared UI helpers — gehri dark theme, sunehri (gold) accent.

const INK := Color(0.93, 0.95, 1.0)
const MUTED := Color(0.62, 0.68, 0.8)
# Theme-driven rang — static vars hain taake AppTheme inhe badal
# sake (default = Royal Black + Gold). Screens rebuild par naye
# rang lagte hain.
static var GOLD := Color(1.0, 0.78, 0.35)
static var PANEL := Color(0.07, 0.09, 0.15, 0.88)
static var BTN := Color(0.13, 0.17, 0.27, 0.95)
static var BTN_PRESS := Color(0.2, 0.26, 0.4, 0.98)
static var CARD := Color(0.118, 0.161, 0.231, 1.0) # solid #1E293B

static func apply_theme(d: Dictionary) -> void:
	GOLD = d["accent"]
	PANEL = d["panel"]
	BTN = d["btn"]
	CARD = d["card"]
	BTN_PRESS = (d["btn"] as Color).lightened(0.30)

static func _style(bg: Color, radius: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

static func make_button(text: String, bg: Color = Color(-1, -1, -1), font_size: int = 30, radius: int = 16, font_col: Color = INK) -> Button:
	if bg.r < 0.0:
		bg = BTN # default = current theme ka button rang
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", font_col)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_stylebox_override("normal", _style(bg, radius))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.12), radius))
	b.add_theme_stylebox_override("pressed", _style(BTN_PRESS, radius))
	b.add_theme_stylebox_override("disabled", _style(Color(0.1, 0.12, 0.18, 0.7), radius))
	b.add_theme_color_override("font_disabled_color", MUTED)
	return b

static func make_label(text: String, font_size: int = 30, color: Color = INK, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
		l.add_theme_constant_override("shadow_offset_x", 2)
		l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func fmt_time(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d" % [total / 60, total % 60]

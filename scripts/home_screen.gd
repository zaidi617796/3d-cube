extends Control
## Cube 3D — home screen (2026-12-04 naya layout):
## upar title + subtitle, darmiyan me ALAG zone me chhota
## decoration cube (3D view peeche dikhta hai), neeche 3 bade
## solid cards (har card 2 lines: darja + Best), sab se neeche
## sound + language ke 2 chhote buttons.
## Poori screen par dark overlay layer hai — cube ka rang
## buttons/text ke andar kabhi nazar nahi aata.

signal difficulty_selected(size: int)
signal settings_requested

const Tone := preload("res://scripts/tone.gd")
const AppTheme := preload("res://scripts/app_theme.gd")

var _diff_box: VBoxContainer
var _gear_btn: Button
var _name_labels: Dictionary = {}
var _best_labels: Dictionary = {}
var _card_wraps: Dictionary = {}
var _card_btns: Dictionary = {}

# Gear icon — code se draw hota hai (font emoji ka box nahi banta).
class GearIcon:
	extends Control
	var col: Color = Color(1, 0.78, 0.35)
	var hole: Color = Color(0.039, 0.039, 0.07)
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		for i in 8:
			var a := TAU * float(i) / 8.0
			draw_set_transform(c, a, Vector2.ONE)
			draw_rect(Rect2(-r * 0.17, -r * 1.04, r * 0.34, r * 0.44), col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_circle(c, r * 0.74, col)
		draw_circle(c, r * 0.36, hole)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := AppTheme.data(Save.theme)

	# Dark overlay — cube aur UI ke darmiyan ki layer.
	var overlay := ColorRect.new()
	overlay.color = d["overlay"]
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 48
	vb.offset_right = -48
	vb.offset_top = 56
	vb.offset_bottom = -36
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 14)
	add_child(vb)

	# Upar wala expand spacer — neeche wale ke saath mil kar
	# Title + Cube + Cards ka group vertically CENTERED rehta
	# hai (Zahid QA 2026-12-04). Cards ki chaudai ~84%.
	var top_sp := Control.new()
	top_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_sp)

	var title := UI.make_label("Cube 3D", 56, d["title"], true)
	vb.add_child(title)
	var sub := UI.make_label("Twist Puzzle", 20, UI.MUTED)
	vb.add_child(sub)

	# Decoration cube ka khaali zone — 3D cube sirf yahin dikhta hai.
	var deco := Control.new()
	deco.custom_minimum_size = Vector2(0, 235)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(deco)

	_diff_box = VBoxContainer.new()
	_diff_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_diff_box.add_theme_constant_override("separation", 12)
	vb.add_child(_diff_box)
	var diff: Dictionary = d["diff"]
	_build_diff_card(2, "easy", diff[2])
	_build_diff_card(3, "medium", diff[3])
	_build_diff_card(4, "hard", diff[4])

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(spacer)

	# Settings gear — top-right corner (Round 4: Home par sirf
	# 3 cards + ye gear; Sound/Language Settings ke andar hain).
	_gear_btn = Button.new()
	_gear_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_gear_btn.offset_left = -94
	_gear_btn.offset_top = 40
	_gear_btn.offset_right = -30
	_gear_btn.offset_bottom = 104
	_gear_btn.focus_mode = Control.FOCUS_NONE
	_gear_btn.add_theme_stylebox_override("normal", UI._style(UI.CARD, 16))
	_gear_btn.add_theme_stylebox_override("hover", UI._style(UI.CARD.lightened(0.12), 16))
	_gear_btn.add_theme_stylebox_override("pressed", UI._style(UI.BTN_PRESS, 16))
	var gear := GearIcon.new()
	gear.col = d["accent"]
	gear.hole = d["sky_top"]
	gear.set_anchors_preset(Control.PRESET_FULL_RECT)
	gear.offset_left = 14
	gear.offset_top = 14
	gear.offset_right = -14
	gear.offset_bottom = -14
	gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gear_btn.add_child(gear)
	_gear_btn.pressed.connect(func() -> void:
		if Save.sound:
			Tone.play(self, 440.0, 0.08, 0.3)
		settings_requested.emit())
	add_child(_gear_btn)
	refresh()

func _build_diff_card(sz: int, key: String, bg: Color) -> void:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(0, 100)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_diff_box.add_child(wrap)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UI._style(bg, 16)
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_border_width_all(1)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", sb)
	wrap.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	panel.add_child(vb)
	var name_lbl := UI.make_label("", 32, Color.WHITE, true)
	vb.add_child(name_lbl)
	var best_lbl := UI.make_label("", 21, Color(1, 1, 1, 0.85))
	vb.add_child(best_lbl)
	_name_labels[sz] = name_lbl
	_best_labels[sz] = best_lbl

	var btn := Button.new()
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var hov := UI._style(Color(1, 1, 1, 0.08), 16)
	hov.content_margin_left = 0
	hov.content_margin_right = 0
	hov.content_margin_top = 0
	hov.content_margin_bottom = 0
	btn.add_theme_stylebox_override("hover", hov)
	var prs := UI._style(Color(1, 1, 1, 0.15), 16)
	prs.content_margin_left = 0
	prs.content_margin_right = 0
	prs.content_margin_top = 0
	prs.content_margin_bottom = 0
	btn.add_theme_stylebox_override("pressed", prs)
	btn.set_meta("size", sz)
	btn.set_meta("key", key)
	btn.pressed.connect(func() -> void:
		if Save.sound:
			Tone.play(self, 440.0, 0.08, 0.3)
		difficulty_selected.emit(sz))
	btn.button_down.connect(func() -> void: _press_card(sz))
	btn.button_up.connect(func() -> void: _release_card(sz))
	wrap.add_child(btn)
	_card_wraps[sz] = wrap
	_card_btns[sz] = btn

# Card press animation: tap par card halka sa dabta hai (scale
# 0.95), chhorne par wapis — wrap (panel + button dono) scale
# hota hai, pivot centre par.
func _press_card(sz: int) -> void:
	var wrap := _card_wraps[sz] as Control
	wrap.pivot_offset = wrap.size * 0.5
	var tw := create_tween()
	tw.tween_property(wrap, "scale", Vector2.ONE * 0.95, 0.08)

func _release_card(sz: int) -> void:
	var wrap := _card_wraps[sz] as Control
	wrap.pivot_offset = wrap.size * 0.5
	var tw := create_tween()
	tw.tween_property(wrap, "scale", Vector2.ONE, 0.13)

func refresh() -> void:
	for sz in _name_labels.keys():
		var key := ""
		match int(sz):
			2: key = "easy"
			3: key = "medium"
			4: key = "hard"
		(_name_labels[sz] as Label).text = "%s · %d×%d" % [L.t(key), int(sz), int(sz)]
		var best := Save.best_for(int(sz))
		var lbl := _best_labels[sz] as Label
		if best.is_empty():
			lbl.text = L.t("best_none")
		else:
			lbl.text = L.t("best_card") % UI.fmt_time(float(best["time"]))

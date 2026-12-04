extends Control
## Cube 3D — home screen (2026-12-04 naya layout):
## upar title + subtitle, darmiyan me ALAG zone me chhota
## decoration cube (3D view peeche dikhta hai), neeche 3 bade
## solid cards (har card 2 lines: darja + Best), sab se neeche
## sound + language ke 2 chhote buttons.
## Poori screen par dark overlay layer hai — cube ka rang
## buttons/text ke andar kabhi nazar nahi aata.

signal difficulty_selected(size: int)

const Tone := preload("res://scripts/tone.gd")
const GOLD_TITLE := Color(1.0, 0.788, 0.235) # #FFC93C

var _diff_box: VBoxContainer
var _sound_btn: Button
var _lang_btn: Button
var _name_labels: Dictionary = {}
var _best_labels: Dictionary = {}
var _card_wraps: Dictionary = {}
var _card_btns: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Dark overlay — cube aur UI ke darmiyan ki layer.
	var overlay := ColorRect.new()
	overlay.color = Color(10.0 / 255.0, 10.0 / 255.0, 18.0 / 255.0, 0.72)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 30
	vb.offset_right = -30
	vb.offset_top = 56
	vb.offset_bottom = -36
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 14)
	add_child(vb)

	var title := UI.make_label("Cube 3D", 56, GOLD_TITLE, true)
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
	_build_diff_card(2, "easy", Color(0.15, 0.5, 0.26, 1.0))
	_build_diff_card(3, "medium", Color(0.72, 0.5, 0.13, 1.0))
	_build_diff_card(4, "hard", Color(0.68, 0.24, 0.2, 1.0))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(spacer)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	_sound_btn = UI.make_button("", UI.CARD, 24, 14)
	_sound_btn.custom_minimum_size = Vector2(0, 60)
	_sound_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sound_btn.pressed.connect(_on_sound)
	row.add_child(_sound_btn)
	_lang_btn = UI.make_button("", UI.CARD, 24, 14)
	_lang_btn.custom_minimum_size = Vector2(0, 60)
	_lang_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lang_btn.pressed.connect(_on_language)
	row.add_child(_lang_btn)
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
	_sound_btn.text = L.t("sound_fmt") % (L.t("on") if Save.sound else L.t("off"))
	_lang_btn.text = L.t("language_btn")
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

func _on_sound() -> void:
	Save.set_sound(not Save.sound)
	if Save.sound:
		Tone.play(self, 520.0, 0.08, 0.3)
	refresh()

func _on_language() -> void:
	Save.set_language("en" if Save.language == "ur" else "ur")
	refresh()

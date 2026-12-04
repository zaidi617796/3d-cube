extends Control
## Cube 3D — home screen: title, teen difficulty buttons
## (Asaan 2×2 · Darmiyana 3×3 · Mushkil 4×4), har darjay ka
## best record, sound + language toggles. Peeche 3D cube
## aahista ghoomta rehta hai (main.gd ki idle spin).

signal difficulty_selected(size: int)

const Tone := preload("res://scripts/tone.gd")

var _diff_box: VBoxContainer
var _tagline: Label
var _howto: Label
var _sound_btn: Button
var _lang_btn: Button
var _best_labels: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 30
	vb.offset_right = -30
	vb.offset_top = 60
	vb.offset_bottom = -40
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 16)
	add_child(vb)

	var title := UI.make_label("Cube 3D", 84, UI.GOLD, true)
	vb.add_child(title)
	var sub := UI.make_label("— Twist Puzzle —", 30, UI.INK, true)
	vb.add_child(sub)
	_tagline = UI.make_label("", 25, UI.MUTED)
	vb.add_child(_tagline)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 26)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(spacer)

	_diff_box = VBoxContainer.new()
	_diff_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_diff_box.add_theme_constant_override("separation", 18)
	vb.add_child(_diff_box)
	_build_diff_button(2, "easy", Color(0.15, 0.5, 0.26, 0.98))
	_build_diff_button(3, "medium", Color(0.72, 0.5, 0.13, 0.98))
	_build_diff_button(4, "hard", Color(0.68, 0.24, 0.2, 0.98))

	var spacer2 := Control.new()
	spacer2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(spacer2)

	_howto = UI.make_label("", 23, UI.MUTED)
	vb.add_child(_howto)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	_sound_btn = UI.make_button("", UI.BTN, 26)
	_sound_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sound_btn.pressed.connect(_on_sound)
	row.add_child(_sound_btn)
	_lang_btn = UI.make_button("", UI.BTN, 26)
	_lang_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lang_btn.pressed.connect(_on_language)
	row.add_child(_lang_btn)
	refresh()

func _build_diff_button(sz: int, key: String, bg: Color) -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	_diff_box.add_child(box)
	var b := UI.make_button("", bg, 40)
	b.custom_minimum_size = Vector2(0, 104)
	b.set_meta("size", sz)
	b.set_meta("key", key)
	b.pressed.connect(func() -> void:
		if Save.sound:
			Tone.play(self, 440.0, 0.08, 0.3)
		difficulty_selected.emit(sz))
	box.add_child(b)
	box.set_meta("btn", b)
	var best := UI.make_label("", 23, UI.MUTED)
	box.add_child(best)
	_best_labels[sz] = best
	# Button ka text refresh() me lagta hai (language ke hisaab se)
	box.set_meta("is_diff_box", true)

func refresh() -> void:
	_tagline.text = L.t("tagline")
	_howto.text = L.t("howto")
	_sound_btn.text = L.t("sound_fmt") % (L.t("on") if Save.sound else L.t("off"))
	_lang_btn.text = L.t("language_btn")
	for child in _diff_box.get_children():
		var box := child as VBoxContainer
		var b: Button = box.get_meta("btn")
		var sz: int = b.get_meta("size")
		var key: String = b.get_meta("key")
		b.text = "%s · %d×%d" % [L.t(key), sz, sz]
		var best := Save.best_for(sz)
		var lbl: Label = _best_labels[sz]
		if best.is_empty():
			lbl.text = L.t("no_best")
		else:
			lbl.text = L.t("best_line") % [int(best["moves"]), UI.fmt_time(float(best["time"]))]

func _on_sound() -> void:
	Save.set_sound(not Save.sound)
	if Save.sound:
		Tone.play(self, 520.0, 0.08, 0.3)
	refresh()

func _on_language() -> void:
	Save.set_language("en" if Save.language == "ur" else "ur")
	refresh()

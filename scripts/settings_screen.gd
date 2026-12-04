extends Control
## Cube 3D — Settings screen (Round 4): Sound + Language +
## Theme (3) + Cube Skin (3). Home ke gear icon se khulta hai.
## Theme tabdeeli par main screens rebuild karta hai; skin
## tabdeeli par sirf cube rebuild + yahan selection refresh.

signal back_requested
signal theme_picked(name: String)
signal skin_picked(name: String)

const Tone := preload("res://scripts/tone.gd")
const AppTheme := preload("res://scripts/app_theme.gd")

const SKIN_NAMES := {
	"classic": "Classic",
	"neon": "Neon Glow",
	"gold": "Full Gold",
}
const SKIN_ORDER: Array[String] = ["classic", "neon", "gold"]

var _sound_btn: Button
var _lang_btn: Button
var _title_lbl: Label
var _theme_hdr: Label
var _skin_hdr: Label
var _theme_btns: Dictionary = {}
var _skin_btns: Dictionary = {}

func _ready() -> void:
	var d := AppTheme.data(Save.theme)
	var bg := ColorRect.new()
	bg.color = d["sky_top"]
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16
	top.offset_top = 10
	top.offset_right = -16
	top.offset_bottom = 70
	top.add_theme_constant_override("separation", 14)
	add_child(top)
	var back := UI.make_button("‹", UI.CARD, 30, 14)
	back.custom_minimum_size = Vector2(56, 56)
	back.pressed.connect(func() -> void: back_requested.emit())
	top.add_child(back)
	_title_lbl = UI.make_label("", 26, UI.INK, true)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_title_lbl)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 30
	vb.offset_right = -30
	vb.offset_top = 110
	vb.offset_bottom = -36
	vb.add_theme_constant_override("separation", 14)
	add_child(vb)

	_sound_btn = UI.make_button("", UI.CARD, 24, 14)
	_sound_btn.custom_minimum_size = Vector2(0, 60)
	_sound_btn.pressed.connect(_on_sound)
	vb.add_child(_sound_btn)
	_lang_btn = UI.make_button("", UI.CARD, 24, 14)
	_lang_btn.custom_minimum_size = Vector2(0, 60)
	_lang_btn.pressed.connect(_on_language)
	vb.add_child(_lang_btn)

	_theme_hdr = _section_label(vb)
	for tname in AppTheme.ORDER:
		var b := _option_button(AppTheme.NAMES[tname])
		b.pressed.connect(func() -> void:
			Save.set_theme(tname)
			theme_picked.emit(tname))
		vb.add_child(b)
		_theme_btns[tname] = b

	_skin_hdr = _section_label(vb)
	for sname in SKIN_ORDER:
		var b2 := _option_button(SKIN_NAMES[sname])
		b2.pressed.connect(func() -> void:
			Save.set_skin(sname)
			skin_picked.emit(sname))
		vb.add_child(b2)
		_skin_btns[sname] = b2
	refresh()

func _section_label(parent: Container) -> Label:
	var l := UI.make_label("", 22, UI.GOLD, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	parent.add_child(l)
	return l

func _option_button(text: String) -> Button:
	var b := UI.make_button(text, UI.CARD, 24, 14)
	b.custom_minimum_size = Vector2(0, 60)
	return b

func _mark(btn: Button, selected: bool) -> void:
	var d := AppTheme.data(Save.theme)
	if selected:
		btn.add_theme_stylebox_override("normal", UI._style(d["accent"], 14))
		btn.add_theme_stylebox_override("hover", UI._style((d["accent"] as Color).lightened(0.1), 14))
		btn.add_theme_stylebox_override("pressed", UI._style((d["accent"] as Color).darkened(0.1), 14))
		btn.add_theme_color_override("font_color", Color(0.08, 0.08, 0.1))
		btn.add_theme_color_override("font_hover_color", Color(0.08, 0.08, 0.1))
	else:
		btn.add_theme_stylebox_override("normal", UI._style(UI.CARD, 14))
		btn.add_theme_stylebox_override("hover", UI._style(UI.CARD.lightened(0.12), 14))
		btn.add_theme_stylebox_override("pressed", UI._style(UI.BTN_PRESS, 14))
		btn.add_theme_color_override("font_color", UI.INK)
		btn.add_theme_color_override("font_hover_color", UI.INK)

func refresh() -> void:
	_title_lbl.text = L.t("settings")
	_sound_btn.text = L.t("sound_fmt") % (L.t("on") if Save.sound else L.t("off"))
	_lang_btn.text = L.t("language_btn")
	_theme_hdr.text = L.t("theme_hdr")
	_skin_hdr.text = L.t("skin_hdr")
	for tname in _theme_btns.keys():
		_mark(_theme_btns[tname], tname == Save.theme)
	for sname in _skin_btns.keys():
		_mark(_skin_btns[sname], sname == Save.skin)

func _on_sound() -> void:
	Save.set_sound(not Save.sound)
	if Save.sound:
		Tone.play(self, 520.0, 0.08, 0.3)
	refresh()

func _on_language() -> void:
	Save.set_language("en" if Save.language == "ur" else "ur")
	refresh()

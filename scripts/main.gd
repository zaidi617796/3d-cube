extends Node3D
## Cube 3D — app shell: 3D stage (roshni, camera orbit rig,
## CubeView), CanvasLayer par home/game screens, aur un ke
## darmiyan navigation. Home par cube aahista khud ghoomta
## hai; game me rig player ke control me hota hai.

const HomeScreen := preload("res://scripts/home_screen.gd")
const GameScreen := preload("res://scripts/game_screen.gd")
const UI := preload("res://scripts/ui.gd")
const L := preload("res://scripts/strings.gd")

var _view: CubeView
var _cam: Camera3D
var _yaw: Node3D
var _pitch: Node3D
var _home: Control
var _game: Control
var _on_home: bool = true

var _splash: Control
var _tut: Control
var _tut_num: Label
var _tut_text: Label
var _tut_dots: Label
var _tut_btn: Button
var _tut_page: int = 0
const TUT_KEYS := ["tut1", "tut2", "tut3"]

## Camera doori — 2026-12-04 fix: purani doori par cube screen se
## bahar nikalta tha. Ab cube screen ka ~65% leta hai, chaaron taraf
## margin ke saath. Home par cube chhota decoration hai (door se).
const CAM_DIST := {2: 14.0, 3: 21.0, 4: 27.5}
const HOME_DIST := 40.0

func _ready() -> void:
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	_build_stage()
	var layer := CanvasLayer.new()
	add_child(layer)
	_home = HomeScreen.new()
	_home.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_home)
	_game = GameScreen.new()
	_game.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game.visible = false
	layer.add_child(_game)
	_game.setup(_view, _cam, _yaw, _pitch)
	_home.difficulty_selected.connect(_on_difficulty)
	_game.back_requested.connect(_show_home)
	_game.next_requested.connect(_on_difficulty)
	_view.build(3)
	_reset_rig(3, true)
	_build_splash(layer)
	_build_tutorial(layer)
	get_tree().create_timer(1.2).timeout.connect(_dismiss_splash)

func _build_stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.039, 0.039, 0.07) # #0A0A12
	mat.sky_horizon_color = Color(0.102, 0.102, 0.18) # #1A1A2E
	mat.ground_bottom_color = Color(0.039, 0.039, 0.07)
	mat.ground_horizon_color = Color(0.102, 0.102, 0.18)
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_BG
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, 145, 0)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	add_child(fill)

	_yaw = Node3D.new()
	add_child(_yaw)
	_pitch = Node3D.new()
	_yaw.add_child(_pitch)
	_cam = Camera3D.new()
	_cam.fov = 38.0
	_pitch.add_child(_cam)
	_cam.current = true

	_view = CubeView.new()
	add_child(_view)

func _reset_rig(sz: int, for_home: bool = false) -> void:
	_yaw.rotation.y = 0.55
	_pitch.rotation.x = -0.5
	_cam.frustum_offset = Vector2.ZERO
	if for_home:
		# Decoration cube: door se (chhota, ~200px) aur view node ko
		# yaw-axis par upar utha kar title ke neeche wale khaali zone
		# me — buttons ke peeche kabhi nahi. (Axis par hone se spin
		# ke doran cube center hi rehta hai.)
		_cam.position = Vector3(0, 0, HOME_DIST)
		_view.position = Vector3(0, 7.5, 0)
	else:
		_cam.position = Vector3(0, 0, float(CAM_DIST[sz]))
		_view.position = Vector3.ZERO

func _process(delta: float) -> void:
	if _on_home:
		_yaw.rotation.y += delta * 0.125 # aadhi speed — slow, premium

func _on_difficulty(sz: int) -> void:
	_on_home = false
	_reset_rig(sz)
	_home.visible = false
	_game.visible = true
	_game.refresh_texts()
	_game.start_game(sz)

func _show_home() -> void:
	_on_home = true
	_game.visible = false
	_home.visible = true
	_home.refresh()
	_view.build(3)
	_reset_rig(3, true)

# --- Custom splash (Godot boot splash project.godot me OFF hai) ---

func _build_splash(layer: CanvasLayer) -> void:
	_splash = Control.new()
	_splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_splash)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_splash.add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	center.add_child(vb)
	var t1 := UI.make_label("Cube 3D", 64, UI.GOLD, true)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.custom_minimum_size = Vector2(660, 0)
	vb.add_child(t1)
	var t2 := UI.make_label("Twist Puzzle", 22, UI.MUTED)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.custom_minimum_size = Vector2(660, 0)
	vb.add_child(t2)

func _dismiss_splash() -> void:
	if _splash == null:
		return
	var tw := create_tween()
	tw.tween_property(_splash, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		_splash.queue_free()
		_splash = null
		if not Save.tutorial_seen:
			_show_tutorial())

# --- Tutorial (sirf pehli dafa) -----------------------------------

func _build_tutorial(layer: CanvasLayer) -> void:
	_tut = Control.new()
	_tut.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tut.visible = false
	layer.add_child(_tut)
	var bg := ColorRect.new()
	bg.color = Color(0.039, 0.039, 0.07, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tut.add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tut.add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 26)
	center.add_child(vb)
	_tut_num = UI.make_label("1", 84, UI.GOLD, true)
	_tut_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_tut_num)
	_tut_text = UI.make_label("", 31, UI.INK, true)
	_tut_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tut_text.custom_minimum_size = Vector2(580, 0)
	_tut_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_tut_text)
	_tut_dots = UI.make_label("", 26, UI.GOLD)
	_tut_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_tut_dots)
	_tut_btn = UI.make_button("", Color(0.16, 0.42, 0.24, 0.98), 26)
	_tut_btn.custom_minimum_size = Vector2(320, 64)
	_tut_btn.pressed.connect(_tut_advance)
	vb.add_child(_tut_btn)

func _show_tutorial() -> void:
	_tut_page = 0
	_tut.visible = true
	_tut_update()

func _tut_update() -> void:
	_tut_num.text = str(_tut_page + 1)
	_tut_text.text = L.t(TUT_KEYS[_tut_page])
	var dots := ""
	for i in 3:
		dots += ("●" if i == _tut_page else "○") + (" " if i < 2 else "")
	_tut_dots.text = dots
	_tut_btn.text = L.t("got_it") if _tut_page == 2 else L.t("next")

func _tut_advance() -> void:
	if _tut_page < 2:
		_tut_page += 1
		_tut_update()
	else:
		Save.set_tutorial_seen()
		_tut.visible = false

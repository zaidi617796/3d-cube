extends Node3D
## Cube 3D — app shell: 3D stage (roshni, camera orbit rig,
## CubeView), CanvasLayer par home/game screens, aur un ke
## darmiyan navigation. Home par cube aahista khud ghoomta
## hai; game me rig player ke control me hota hai.

const HomeScreen := preload("res://scripts/home_screen.gd")
const GameScreen := preload("res://scripts/game_screen.gd")
const SettingsScreen := preload("res://scripts/settings_screen.gd")
const AppTheme := preload("res://scripts/app_theme.gd")
const UI := preload("res://scripts/ui.gd")
const L := preload("res://scripts/strings.gd")

var _view: CubeView
var _cam: Camera3D
var _yaw: Node3D
var _pitch: Node3D
var _layer: CanvasLayer
var _sky_mat: ProceduralSkyMaterial
var _home: Control
var _game: Control
var _settings: Control
var _on_home: bool = true

var _blocker: ColorRect
var _cover: ColorRect
var _transitioning: bool = false
var _loading_ui: Control
var _load_fill: Panel
var _load_pct: Label
var _loading: bool = true
var _load_t: float = 0.0
var _load_done: bool = false
const LOAD_SECONDS := 1.8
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
const HOME_DIST := 48.0

func _ready() -> void:
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)
	# Saved theme + skin sab se pehle apply — stage aur screens
	# inhi rangon se bante hain.
	UI.apply_theme(AppTheme.data(Save.theme))
	CubeView.skin = Save.skin
	_build_stage()
	_layer = CanvasLayer.new()
	add_child(_layer)
	_build_screens()
	# Transition ke doran input blocker (loading/tutorial is ke
	# upar rehte hain — ye sirf slide ke 0.65s ke liye hai).
	_blocker = ColorRect.new()
	_blocker.color = Color(0, 0, 0, 0)
	_blocker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_blocker.visible = false
	_layer.add_child(_blocker)
	# Wipe cover: transition ke doran poori screen ko dhak leta
	# hai — screen/cube ki tabdeeli is ke peeche hoti hai, is
	# liye do screens ya do cube kabhi ek saath nazar nahi aate.
	_cover = ColorRect.new()
	_cover.color = AppTheme.data(Save.theme)["sky_top"]
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_cover.visible = false
	_layer.add_child(_cover)
	_view.build(3)
	_reset_rig(3, true)
	# Loading screen: home chhupa kar, cube ko GAME wali camera
	# framing me rakho (CAM_DIST[3], view origin par) — sirf
	# auto-rotate extra hai. Qareeb wali framing par perspective
	# stretch lagta tha (Zahid ki QA, 2026-12-04).
	_home.visible = false
	_cam.position = Vector3(0, 0, float(CAM_DIST[3]))
	_view.position = Vector3.ZERO
	# Rotation window 0.35 → 1.25 rad: poori loading ke doran
	# cube hamesha 3-face corner view me rehta hai — flat/slab
	# wala angle kabhi nahi aata (wahi "stretch" lagta tha).
	_yaw.rotation.y = 0.35
	_build_loading(_layer)
	_build_tutorial(_layer)
	_restore_layer_order()

func _build_screens() -> void:
	_home = HomeScreen.new()
	_home.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(_home)
	_game = GameScreen.new()
	_game.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game.visible = false
	_layer.add_child(_game)
	_game.setup(_view, _cam, _yaw, _pitch)
	_settings = SettingsScreen.new()
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.visible = false
	_layer.add_child(_settings)
	_home.difficulty_selected.connect(_on_difficulty)
	_home.settings_requested.connect(_open_settings)
	_game.back_requested.connect(_go_home_slide)
	_game.next_requested.connect(_on_next_level)
	_settings.back_requested.connect(_close_settings)
	_settings.theme_picked.connect(_on_theme_changed)
	_settings.skin_picked.connect(_on_skin_changed)

func _restore_layer_order() -> void:
	# Pakka order: home < game < blocker < cover < loading <
	# tutorial < settings (settings sab se upar).
	var order: Array = [_home, _game, _blocker, _cover]
	if _loading_ui != null and is_instance_valid(_loading_ui):
		order.append(_loading_ui)
	if _tut != null and is_instance_valid(_tut):
		order.append(_tut)
	order.append(_settings)
	for i in order.size():
		_layer.move_child(order[i], i)

func _open_settings() -> void:
	_settings.refresh()
	_settings.visible = true

func _close_settings() -> void:
	_settings.visible = false
	_home.refresh() # language badli ho to home labels taza

func _on_theme_changed(_n: String) -> void:
	var d := AppTheme.data(Save.theme)
	UI.apply_theme(d)
	_sky_mat.sky_top_color = d["sky_top"]
	_sky_mat.sky_horizon_color = d["sky_horizon"]
	_sky_mat.ground_bottom_color = d["sky_top"]
	_sky_mat.ground_horizon_color = d["sky_horizon"]
	_cover.color = d["sky_top"]
	_rebuild_screens(true)

func _on_skin_changed(_n: String) -> void:
	CubeView.skin = Save.skin
	_view.build(3) # home decoration cube nayi skin me
	_settings.refresh()

func _rebuild_screens(show_settings: bool) -> void:
	for s in [_home, _game, _settings]:
		if s != null and is_instance_valid(s):
			_layer.remove_child(s)
			s.queue_free()
	_build_screens()
	_on_home = true
	_home.visible = true
	_game.visible = false
	_settings.visible = show_settings
	if show_settings:
		_settings.refresh()
	_reset_rig(3, true)
	_restore_layer_order()

func _build_stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	_sky_mat = mat
	var d := AppTheme.data(Save.theme)
	mat.sky_top_color = d["sky_top"]
	mat.sky_horizon_color = d["sky_horizon"]
	mat.ground_bottom_color = d["sky_top"]
	mat.ground_horizon_color = d["sky_horizon"]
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
		# Decoration cube: door se + scale 0.78 (chhota) aur view
		# node ko yaw-axis par upar utha kar title ke neeche wale
		# khaali zone me — poora cube cards se upar, saaf gap ke
		# saath (Zahid QA 2026-12-04: cube card ke peeche clip
		# ho raha tha). Axis par hone se spin ke doran cube
		# center hi rehta hai.
		_cam.position = Vector3(0, 0, HOME_DIST)
		_view.position = Vector3(0, 2.85, 0)
		_view.scale = Vector3.ONE * 0.94
	else:
		_cam.position = Vector3(0, 0, float(CAM_DIST[sz]))
		_view.position = Vector3.ZERO
		_view.scale = Vector3.ONE

func _process(delta: float) -> void:
	if _loading:
		_yaw.rotation.y += delta * 0.5 # loading cube — corner-view window ke andar rotation
		_load_t += delta
		var p: float = clampf(_load_t / LOAD_SECONDS, 0.0, 1.0)
		_load_pct.text = "%d%%" % int(round(p * 100.0))
		_load_fill.anchor_right = 0.12 + 0.76 * p
		if p >= 1.0 and not _load_done:
			_load_done = true
			# 100% par ek saaf rukawat (0.35s) — phir hi fade.
			# Tutorial is ke BAAD, loading poori tarah ghayab
			# hone par hi aata hai (koi overlap mumkin nahi).
			get_tree().create_timer(0.35).timeout.connect(_finish_loading)
	elif _on_home:
		_yaw.rotation.y += delta * 0.125 # aadhi speed — slow, premium

func _wipe(swap: Callable) -> void:
	# Cover dayen se andar (poori screen dhak jaye) → swap →
	# cover bayen bahar. Darmiyan wala har frame ya to purani
	# screen hai, ya sirf cover, ya nayi screen — overlap kabhi
	# nahi.
	var w := _home.size.x
	_cover.visible = true
	_cover.position.x = w
	var tin := create_tween()
	tin.tween_property(_cover, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tin.finished
	swap.call()
	var tout := create_tween()
	tout.tween_property(_cover, "position:x", -w, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tout.finished
	_cover.visible = false
	_cover.position.x = 0

func _on_difficulty(sz: int) -> void:
	if _transitioning:
		return
	_transitioning = true
	_blocker.visible = true
	# Cube POP: home wala cube ek dafa bara ho kar wapis aata hai
	# (home base scale 0.78 ke nisbat se).
	var base := _view.scale.x
	var pop := create_tween()
	pop.tween_property(_view, "scale", Vector3.ONE * base * 1.16, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop.tween_property(_view, "scale", Vector3.ONE * base, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await pop.finished
	await _wipe(func() -> void:
		_on_home = false
		_reset_rig(sz)
		_home.visible = false
		_game.visible = true
		_game.refresh_texts()
		_game.start_game(sz))
	_blocker.visible = false
	_transitioning = false

func _on_next_level(sz: int) -> void:
	# Win screen ka Next Level — wipe nahi, seedha switch.
	if _transitioning:
		return
	_on_home = false
	_reset_rig(sz)
	_game.refresh_texts()
	_game.start_game(sz)

func _go_home_slide() -> void:
	if _transitioning:
		return
	_transitioning = true
	_blocker.visible = true
	await _wipe(func() -> void:
		_on_home = true
		_game.visible = false
		_home.visible = true
		_home.refresh()
		_view.build(3)
		_reset_rig(3, true))
	_blocker.visible = false
	_transitioning = false

func _show_home() -> void:
	_on_home = true
	_game.visible = false
	_home.visible = true
	_home.refresh()
	_view.build(3)
	_reset_rig(3, true)

# --- Loading screen (Godot boot splash project.godot me OFF hai) ---
# Upar golden branding, centre me asal 3D cube ghoomta hua,
# neeche golden loading bar + %. Khatam → Home (phir tutorial,
# agar pehli dafa ho).

func _build_loading(layer: CanvasLayer) -> void:
	_loading_ui = Control.new()
	_loading_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_loading_ui)
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 120
	top.add_theme_constant_override("separation", 8)
	_loading_ui.add_child(top)
	var t1 := UI.make_label("Cube 3D", 58, UI.GOLD, true)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(t1)
	var t2 := UI.make_label("Twist Puzzle", 21, UI.MUTED)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(t2)
	var load_lbl := UI.make_label(L.t("loading"), 20, UI.MUTED)
	load_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	load_lbl.anchor_left = 0.0
	load_lbl.anchor_right = 1.0
	load_lbl.anchor_top = 0.80
	load_lbl.anchor_bottom = 0.80
	load_lbl.offset_top = -40
	load_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_ui.add_child(load_lbl)
	var track := Panel.new()
	track.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	track.anchor_left = 0.12
	track.anchor_right = 0.88
	track.anchor_top = 0.80
	track.anchor_bottom = 0.80
	track.offset_top = 0
	track.offset_bottom = 18
	track.add_theme_stylebox_override("panel", UI._style(UI.CARD, 9))
	_loading_ui.add_child(track)
	_load_fill = Panel.new()
	_load_fill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_load_fill.anchor_left = 0.12
	_load_fill.anchor_right = 0.12
	_load_fill.anchor_top = 0.80
	_load_fill.anchor_bottom = 0.80
	_load_fill.offset_top = 0
	_load_fill.offset_bottom = 18
	_load_fill.add_theme_stylebox_override("panel", UI._style(UI.GOLD, 9))
	_loading_ui.add_child(_load_fill)
	_load_pct = UI.make_label("0%", 30, UI.GOLD, true)
	_load_pct.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_load_pct.anchor_left = 0.0
	_load_pct.anchor_right = 1.0
	_load_pct.anchor_top = 0.80
	_load_pct.anchor_bottom = 0.80
	_load_pct.offset_top = 30
	_load_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_ui.add_child(_load_pct)

func _finish_loading() -> void:
	_loading = false
	var tw := create_tween()
	tw.tween_property(_loading_ui, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func() -> void:
		_loading_ui.queue_free()
		_loading_ui = null
		_show_home()
		if not Save.tutorial_seen:
			# Home ek lamha saaf dikhe, phir tutorial — order
			# pakka: Loading → Home → Tutorial.
			get_tree().create_timer(0.25).timeout.connect(func() -> void:
				if _on_home and not Save.tutorial_seen:
					_show_tutorial()))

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
	# Guard: loading ke doran tutorial KABHI nahi.
	if _loading or _loading_ui != null:
		return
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

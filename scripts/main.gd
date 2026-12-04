extends Node3D
## Cube 3D — app shell: 3D stage (roshni, camera orbit rig,
## CubeView), CanvasLayer par home/game screens, aur un ke
## darmiyan navigation. Home par cube aahista khud ghoomta
## hai; game me rig player ke control me hota hai.

const HomeScreen := preload("res://scripts/home_screen.gd")
const GameScreen := preload("res://scripts/game_screen.gd")

var _view: CubeView
var _cam: Camera3D
var _yaw: Node3D
var _pitch: Node3D
var _home: Control
var _game: Control
var _on_home: bool = true

const CAM_DIST := {2: 7.2, 3: 8.8, 4: 10.6}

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
	_view.build(3)
	_reset_rig(3)

func _build_stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.07, 0.1, 0.2)
	mat.sky_horizon_color = Color(0.16, 0.2, 0.33)
	mat.ground_bottom_color = Color(0.03, 0.04, 0.08)
	mat.ground_horizon_color = Color(0.12, 0.15, 0.26)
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

func _reset_rig(sz: int) -> void:
	_yaw.rotation.y = 0.55
	_pitch.rotation.x = -0.5
	_cam.position = Vector3(0, 0, float(CAM_DIST[sz]))

func _process(delta: float) -> void:
	if _on_home:
		_yaw.rotation.y += delta * 0.25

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
	_reset_rig(3)

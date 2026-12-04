extends Control
## Cube 3D — game screen: HUD + touch/mouse controls + move queue.
##
## Controls (asal imtihan yehi hai):
##  - Press kisi cubie par: drag ki dominant simt se teh (layer)
##    aur rukh tay hota hai; threshold (~26px) paar hote hi
##    quarter turn commit ho jata hai.
##  - Press khaali jagah par: drag poore cube ka nazara (orbit)
##    ghumata hai — yaw + clamped pitch.
##  - Animation ke doran ane wali chaalein queue ho jati hain,
##    state kabhi kharab nahi hota.
##
## History = scramble + player moves. Undo sirf player moves
## wapas leta hai; Hint/Auto-Solve history ko ulta chalte hain —
## is liye har scramble pakka hal ho sakta hai.

signal back_requested

const Tone := preload("res://scripts/tone.gd")
const SCRAMBLE_K := {2: 14, 3: 20, 4: 30}
const DIFF_KEY := {2: "easy", 3: "medium", 4: "hard"}
const DRAG_THRESHOLD := 26.0

var view: CubeView
var cam: Camera3D
var yaw_node: Node3D
var pitch_node: Node3D

var logic: CubeLogic
var cube_size: int = 3
var history_all: Array = []
var player_moves: int = 0
var moves: int = 0
var elapsed: float = 0.0
var timer_on: bool = false
var won: bool = false

var _busy: bool = false
var _locked: bool = false
var _queue: Array = []

# Drag state
var _drag_active: bool = false
var _drag_id: int = -2
var _drag_mode: int = 0 # 0 none · 1 orbit · 2 turn-pending · 3 turned
var _press_pos: Vector2 = Vector2.ZERO
var _last_pos: Vector2 = Vector2.ZERO
var _hit_body: Node3D = null
var _hit_normal: Vector3 = Vector3.ZERO

# UI refs
var _title_label: Label
var _moves_label: Label
var _time_label: Label
var _hint_label: Label
var _status_label: Label
var _scramble_btn: Button
var _undo_btn: Button
var _hint_btn: Button
var _solve_btn: Button
var _view_l_btn: Button
var _view_r_btn: Button
var _back_btn: Button
var _popup: Control
var _win_stats: Label
var _new_best_label: Label
var _play_again_btn: Button
var _home_btn: Button
var _fx: Control
var _confetti: Array = []

func setup(p_view: CubeView, p_cam: Camera3D, p_yaw: Node3D, p_pitch: Node3D) -> void:
	view = p_view
	cam = p_cam
	yaw_node = p_yaw
	pitch_node = p_pitch

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	resized.connect(_place_fx)

func _build_ui() -> void:
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 14
	top.offset_right = -14
	top.offset_top = 12
	top.offset_bottom = 86
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 10)
	add_child(top)
	_back_btn = UI.make_button(L.t("back"), UI.BTN, 26)
	_back_btn.pressed.connect(func() -> void: back_requested.emit())
	top.add_child(_back_btn)
	_title_label = UI.make_label("", 30, UI.INK, true)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.add_child(_title_label)
	_moves_label = UI.make_label("", 26, UI.GOLD)
	top.add_child(_moves_label)
	_time_label = UI.make_label("", 26, UI.GOLD)
	top.add_child(_time_label)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 14
	bottom.offset_right = -14
	bottom.offset_top = -268
	bottom.offset_bottom = -14
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 8)
	add_child(bottom)
	_hint_label = UI.make_label("", 25, UI.INK)
	_hint_label.custom_minimum_size = Vector2(0, 66)
	bottom.add_child(_hint_label)
	_status_label = UI.make_label("", 22, UI.MUTED)
	bottom.add_child(_status_label)
	var row_a := HBoxContainer.new()
	row_a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_a.add_theme_constant_override("separation", 8)
	bottom.add_child(row_a)
	_scramble_btn = UI.make_button("", UI.BTN, 26)
	_undo_btn = UI.make_button("", UI.BTN, 26)
	_hint_btn = UI.make_button("", UI.BTN, 26)
	_solve_btn = UI.make_button("", UI.BTN, 26)
	for b in [_scramble_btn, _undo_btn, _hint_btn, _solve_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_a.add_child(b)
	_scramble_btn.pressed.connect(_on_scramble)
	_undo_btn.pressed.connect(_on_undo)
	_hint_btn.pressed.connect(_on_hint)
	_solve_btn.pressed.connect(_on_solve)
	var row_b := HBoxContainer.new()
	row_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row_b.add_theme_constant_override("separation", 8)
	bottom.add_child(row_b)
	_view_l_btn = UI.make_button("", Color(0.1, 0.12, 0.2, 0.85), 24)
	_view_r_btn = UI.make_button("", Color(0.1, 0.12, 0.2, 0.85), 24)
	for b in [_view_l_btn, _view_r_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_b.add_child(b)
	_view_l_btn.pressed.connect(func() -> void: _rotate_view(-PI / 4.0))
	_view_r_btn.pressed.connect(func() -> void: _rotate_view(PI / 4.0))

	_fx = Control.new()
	_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx)

	_popup = Control.new()
	_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup.visible = false
	add_child(_popup)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI._style(UI.PANEL, 22))
	center.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)
	var win_title := UI.make_label(L.t("win_title"), 36, UI.GOLD, true)
	vb.add_child(win_title)
	_win_stats = UI.make_label("", 27)
	vb.add_child(_win_stats)
	_new_best_label = UI.make_label("", 27, UI.GOLD)
	vb.add_child(_new_best_label)
	_play_again_btn = UI.make_button(L.t("play_again"), Color(0.16, 0.42, 0.24, 0.98), 28)
	_play_again_btn.pressed.connect(func() -> void: _start_round())
	vb.add_child(_play_again_btn)
	_home_btn = UI.make_button(L.t("home"), UI.BTN, 28)
	_home_btn.pressed.connect(func() -> void: back_requested.emit())
	vb.add_child(_home_btn)
	refresh_texts()

func refresh_texts() -> void:
	_back_btn.text = L.t("back")
	_scramble_btn.text = L.t("scramble")
	_undo_btn.text = L.t("undo")
	_hint_btn.text = L.t("hint")
	_solve_btn.text = L.t("solve")
	_view_l_btn.text = L.t("view_left")
	_view_r_btn.text = L.t("view_right")
	_play_again_btn.text = L.t("play_again")
	_home_btn.text = L.t("home")
	if logic != null:
		_title_label.text = "%s · %d×%d" % [L.t(DIFF_KEY[cube_size]), cube_size, cube_size]
	_update_stats()

func _place_fx() -> void:
	pass # confetti spawn waqt par size parhta hai

func _process(delta: float) -> void:
	if timer_on and not won:
		elapsed += delta
		_time_label.text = L.t("time_fmt") % UI.fmt_time(elapsed)
	if not _confetti.is_empty():
		var dead: Array = []
		for c in _confetti:
			var node: ColorRect = c["node"]
			c["vel"] = (c["vel"] as Vector2) + Vector2(0, 620.0) * delta
			node.position += (c["vel"] as Vector2) * delta
			node.rotation += float(c["rot"]) * delta
			c["life"] = float(c["life"]) - delta
			if float(c["life"]) <= 0.0 or node.position.y > size.y + 40.0:
				dead.append(c)
		for c in dead:
			_confetti.erase(c)
			(c["node"] as Node).queue_free()

# --- Round flow --------------------------------------------------------

func start_game(sz: int) -> void:
	cube_size = sz
	_start_round()

func _start_round() -> void:
	_queue.clear()
	logic = CubeLogic.new(cube_size)
	view.build(cube_size)
	history_all.clear()
	player_moves = 0
	moves = 0
	elapsed = 0.0
	timer_on = false
	won = false
	_popup.visible = false
	_hint_label.text = ""
	_title_label.text = "%s · %d×%d" % [L.t(DIFF_KEY[cube_size]), cube_size, cube_size]
	_update_stats()
	_do_scramble()

func _do_scramble() -> void:
	_locked = true
	_status_label.text = L.t("scrambling")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var scr := CubeLogic.make_scramble(cube_size, int(SCRAMBLE_K[cube_size]), rng)
	for m in scr:
		await view.apply_move(m, 0.045)
		logic.apply(m)
		history_all.append(m)
	_locked = false
	_status_label.text = ""

func _on_scramble() -> void:
	if _locked or _busy or won:
		return
	_start_round()

func _update_stats() -> void:
	_moves_label.text = L.t("moves_fmt") % moves
	_time_label.text = L.t("time_fmt") % UI.fmt_time(elapsed)
	_undo_btn.disabled = player_moves <= 0

# --- Move pump -----------------------------------------------------------

func request_move(m: Dictionary, kind: String) -> void:
	if _locked or won:
		return
	_queue.append({"m": m, "kind": kind})
	_pump()

func _pump() -> void:
	if _busy or _queue.is_empty():
		return
	_busy = true
	var item: Dictionary = _queue.pop_front()
	var kind := String(item["kind"])
	var m: Dictionary = item.get("m", {})
	if kind == "undo":
		if player_moves <= 0 or history_all.is_empty():
			_busy = false
			_pump()
			return
		m = CubeLogic.inverse(history_all.back())
	await _do_move(m, kind)
	_busy = false
	_pump()

func _do_move(m: Dictionary, kind: String) -> void:
	await view.apply_move(m, 0.15)
	logic.apply(m)
	if Save.sound:
		Tone.play(self, 235.0, 0.07, 0.3)
	if kind == "player":
		history_all.append(m)
		moves += 1
		player_moves += 1
		if not timer_on:
			timer_on = true
		_update_stats()
		if logic.is_solved():
			_on_win()
	elif kind == "undo":
		history_all.pop_back()
		moves -= 1
		player_moves -= 1
		_update_stats()

func _on_undo() -> void:
	if _locked or won or player_moves <= 0:
		return
	_queue.append({"kind": "undo"})
	_hint_label.text = ""
	_pump()

func _on_hint() -> void:
	if _locked or _busy or won:
		return
	if history_all.is_empty():
		_hint_label.text = L.t("hint_none")
		return
	var m := CubeLogic.inverse(history_all.back())
	_hint_label.text = describe_move(m)
	view.highlight_move(m)
	if Save.sound:
		Tone.play(self, 660.0, 0.06, 0.22)

func _on_solve() -> void:
	if _locked or _busy or won or history_all.is_empty():
		return
	_queue.clear()
	_locked = true
	_status_label.text = L.t("solving")
	while not history_all.is_empty():
		var m := CubeLogic.inverse(history_all.back())
		await view.apply_move(m, 0.085)
		logic.apply(m)
		history_all.pop_back()
		if Save.sound:
			Tone.play(self, 195.0, 0.05, 0.18)
	player_moves = 0
	moves = 0
	timer_on = false
	_locked = false
	_status_label.text = ""
	_hint_label.text = L.t("autosolved")
	_update_stats()

# --- Win -----------------------------------------------------------------

func _on_win() -> void:
	won = true
	timer_on = false
	var is_best: bool = Save.record_best(cube_size, moves, elapsed)
	_win_stats.text = L.t("win_fmt") % [L.t(DIFF_KEY[cube_size]), moves, UI.fmt_time(elapsed)]
	_new_best_label.visible = is_best
	_new_best_label.text = L.t("new_best") if is_best else ""
	_popup.visible = true
	_spawn_confetti()
	if Save.sound:
		Tone.play(self, 523.25, 0.14, 0.32)
		get_tree().create_timer(0.12).timeout.connect(func() -> void: Tone.play(self, 659.25, 0.14, 0.32))
		get_tree().create_timer(0.24).timeout.connect(func() -> void: Tone.play(self, 783.99, 0.2, 0.34))

func _spawn_confetti() -> void:
	var cols: Array = CubeView.COLOURS
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 42:
		var node := ColorRect.new()
		node.color = cols[rng.randi_range(0, cols.size() - 1)]
		node.size = Vector2(rng.randf_range(8.0, 16.0), rng.randf_range(10.0, 20.0))
		node.pivot_offset = node.size / 2.0
		node.position = Vector2(size.x * rng.randf_range(0.2, 0.8), size.y * 0.22)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx.add_child(node)
		_confetti.append({
			"node": node,
			"vel": Vector2(rng.randf_range(-90.0, 90.0), rng.randf_range(-260.0, -60.0)),
			"rot": rng.randf_range(-6.0, 6.0),
			"life": rng.randf_range(1.4, 2.2),
		})

# --- Hint text -----------------------------------------------------------

func describe_move(m: Dictionary) -> String:
	var axis: int = int(m["axis"])
	var layer: int = int(m["layer"])
	var dir: int = int(m["dir"])
	# axis -> [neg side full, pos side full, neg base, pos base]
	var sides: Array = [
		["side_left", "side_right", "base_left", "base_right"],
		["side_down", "side_up", "base_down", "base_up"],
		["side_back", "side_front", "base_back", "base_front"],
	]
	var sign := 0
	var what := ""
	if layer == cube_size - 1:
		sign = 1
		what = L.t(sides[axis][1])
	elif layer == 0:
		sign = -1
		what = L.t(sides[axis][0])
	else:
		var dist_neg := layer
		var dist_pos := cube_size - 1 - layer
		var ord_key := ""
		if dist_neg <= dist_pos:
			sign = -1
			ord_key = "ord%d" % (dist_neg + 1)
			if L.cur() == "en":
				what = L.t("inner_fmt") % [L.t(ord_key), L.t(sides[axis][2])]
			else:
				what = L.t("inner_fmt") % [L.t(sides[axis][2]), L.t(ord_key)]
		else:
			sign = 1
			ord_key = "ord%d" % (dist_pos + 1)
			if L.cur() == "en":
				what = L.t("inner_fmt") % [L.t(ord_key), L.t(sides[axis][3])]
			else:
				what = L.t("inner_fmt") % [L.t(sides[axis][3]), L.t(ord_key)]
	var cw: bool = (dir * sign) < 0
	var dir_text := L.t("cw") if cw else L.t("ccw")
	return L.t("hint_fmt") % [what, dir_text]

# --- View rotate -----------------------------------------------------------

func _rotate_view(angle: float) -> void:
	if yaw_node == null:
		return
	var tw := create_tween()
	tw.tween_property(yaw_node, "rotation:y", yaw_node.rotation.y + angle, 0.28) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# --- Input: drag turns + orbit --------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible or won:
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_press(t.position, t.index)
		else:
			_release(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _drag_active and d.index == _drag_id:
			_drag(d.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press(mb.position, -1)
			else:
				_release(-1)
	elif event is InputEventMouseMotion:
		if _drag_active and _drag_id == -1:
			_drag((event as InputEventMouseMotion).position)

func _press(pos: Vector2, id: int) -> void:
	if _drag_active or _locked or cam == null:
		return
	var hit := _raycast(pos)
	_drag_active = true
	_drag_id = id
	_press_pos = pos
	_last_pos = pos
	if hit.has("collider"):
		_drag_mode = 2
		_hit_body = hit["collider"] as Node3D
		_hit_normal = _snap_normal(hit["normal"] as Vector3)
	else:
		_drag_mode = 1

func _release(id: int) -> void:
	if _drag_active and id == _drag_id:
		_drag_active = false
		_drag_mode = 0
		_drag_id = -2
		_hit_body = null

func _drag(pos: Vector2) -> void:
	if not _drag_active:
		return
	if _drag_mode == 1:
		var rel := pos - _last_pos
		_last_pos = pos
		yaw_node.rotation.y -= rel.x * 0.009
		pitch_node.rotation.x = clampf(pitch_node.rotation.x + rel.y * 0.009, -1.15, 0.12)
	elif _drag_mode == 2:
		var d := pos - _press_pos
		if d.length() < DRAG_THRESHOLD:
			return
		var cb := cam.global_transform.basis
		var drag_world := cb.x * d.x + cb.y * (-d.y)
		if drag_world.length() < 0.001:
			return
		drag_world = drag_world.normalized()
		var av := _hit_normal.cross(drag_world)
		var comps := [absf(av.x), absf(av.y), absf(av.z)]
		var axis := 0
		for i in 3:
			if comps[i] > comps[axis]:
				axis = i
		var comp: float = [av.x, av.y, av.z][axis]
		if absf(comp) < 0.15:
			return # simt wazeh nahi — agle motion ka intezar
		var dir := 1 if comp > 0.0 else -1
		var g := view.pos_to_grid(_hit_body.position)
		var layer: int = [g.x, g.y, g.z][axis]
		_drag_mode = 3
		request_move({"axis": axis, "layer": layer, "dir": dir}, "player")

func _raycast(screen_pos: Vector2) -> Dictionary:
	var from := cam.project_ray_origin(screen_pos)
	var to := from + cam.project_ray_normal(screen_pos) * 120.0
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collide_with_areas = false
	q.collide_with_bodies = true
	return cam.get_world_3d().direct_space_state.intersect_ray(q)

static func _snap_normal(nrm: Vector3) -> Vector3:
	var ax := absf(nrm.x)
	var ay := absf(nrm.y)
	var az := absf(nrm.z)
	if ax >= ay and ax >= az:
		return Vector3(signf(nrm.x), 0, 0)
	if ay >= az:
		return Vector3(0, signf(nrm.y), 0)
	return Vector3(0, 0, signf(nrm.z))

# --- Debug/instant helpers (headless smoke ke liye) ------------------------

func debug_start_instant(sz: int) -> void:
	cube_size = sz
	_queue.clear()
	logic = CubeLogic.new(cube_size)
	view.build(cube_size)
	history_all.clear()
	player_moves = 0
	moves = 0
	elapsed = 0.0
	timer_on = false
	won = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	for m in CubeLogic.make_scramble(cube_size, int(SCRAMBLE_K[cube_size]), rng):
		view.apply_move(m, 0.0)
		logic.apply(m)
		history_all.append(m)
	_update_stats()

func debug_player_move(m: Dictionary) -> void:
	view.apply_move(m, 0.0)
	logic.apply(m)
	history_all.append(m)
	moves += 1
	player_moves += 1
	if logic.is_solved():
		_on_win()

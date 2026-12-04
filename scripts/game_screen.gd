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
signal next_requested(size: int)

const Tone := preload("res://scripts/tone.gd")
const AppTheme := preload("res://scripts/app_theme.gd")

# Bottom-bar icons — code se draw (font emoji box ban jata hai).
# Rang = theme accent; hole = button ka bg rang.
class GameIcon:
	extends Control
	var kind: String = "undo"
	var col: Color = Color(1, 0.78, 0.35)
	var hole: Color = Color(0.118, 0.161, 0.231)
	func _draw() -> void:
		var s := minf(size.x, size.y)
		var c := size * 0.5
		var w := s * 0.10
		match kind:
			"undo":
				var r := s * 0.30
				draw_arc(c, r, deg_to_rad(-60.0), deg_to_rad(200.0), 48, col, w, true)
				var a := deg_to_rad(200.0)
				var p := c + Vector2(cos(a), sin(a)) * r
				var tang := Vector2(-sin(a), cos(a))
				var perp := Vector2(cos(a), sin(a))
				var tip := p + tang * s * 0.17
				var base := p - tang * s * 0.05
				draw_colored_polygon(PackedVector2Array([tip, base + perp * s * 0.12, base - perp * s * 0.12]), col)
			"hint":
				var bc := c + Vector2(0, -s * 0.07)
				draw_arc(bc, s * 0.25, 0.0, TAU, 48, col, w, true)
				draw_line(bc + Vector2(0, s * 0.10), bc + Vector2(0, s * 0.20), col, w * 0.8, true)
				draw_line(c + Vector2(-s * 0.11, s * 0.26), c + Vector2(s * 0.11, s * 0.26), col, w * 0.9, true)
				draw_line(c + Vector2(-s * 0.08, s * 0.37), c + Vector2(s * 0.08, s * 0.37), col, w * 0.9, true)
			"shuffle":
				var sw := w * 0.8
				var pts_a := PackedVector2Array([
					c + Vector2(-s * 0.38, -s * 0.18), c + Vector2(-s * 0.10, -s * 0.18),
					c + Vector2(s * 0.08, s * 0.18), c + Vector2(s * 0.24, s * 0.18)])
				var pts_b := PackedVector2Array([
					c + Vector2(-s * 0.38, s * 0.18), c + Vector2(-s * 0.10, s * 0.18),
					c + Vector2(s * 0.08, -s * 0.18), c + Vector2(s * 0.24, -s * 0.18)])
				draw_polyline(pts_a, col, sw, true)
				draw_polyline(pts_b, col, sw, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(s * 0.40, s * 0.18), c + Vector2(s * 0.22, s * 0.07), c + Vector2(s * 0.22, s * 0.29)]), col)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(s * 0.40, -s * 0.18), c + Vector2(s * 0.22, -s * 0.29), c + Vector2(s * 0.22, -s * 0.07)]), col)
			"home":
				var pts := PackedVector2Array([
					c + Vector2(0, -s * 0.38), c + Vector2(s * 0.38, -s * 0.06),
					c + Vector2(s * 0.27, -s * 0.06), c + Vector2(s * 0.27, s * 0.34),
					c + Vector2(-s * 0.27, s * 0.34), c + Vector2(-s * 0.27, -s * 0.06),
					c + Vector2(-s * 0.38, -s * 0.06)])
				draw_colored_polygon(pts, col)
				draw_rect(Rect2(c + Vector2(-s * 0.08, s * 0.10), Vector2(s * 0.16, s * 0.24)), hole)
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
var _menu_btn: Button
var _homebar_btn: Button
var _back_btn: Button
var _pause: Control
var _pause_restart_btn: Button
var _pause_hint_btn: Button
var _pause_sound_btn: Button
var _pause_home_btn: Button
var _popup: Control
var _win_title: Label
var _stars_label: Label
var _win_stats: Label
var _new_best_label: Label
var _next_btn: Button
var _play_again_btn: Button
var _home_btn: Button
var _fx: Control
var _confetti: Array = []
var _bar_labels: Dictionary = {}
var _bar_icons: Dictionary = {}

# Round icon button (96×96, gol — Vita size, Zahid QA
# 2026-12-04: pehle wale bohat chhote thay) + neeche 1-word
# label (18px bold). Icon circle ka ~57% bharta hai.
# Cell poori chaudi leta hai, button beech me rehta hai.
func _make_icon_button(row: Container, kind: String) -> Button:
	var cell := VBoxContainer.new()
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_theme_constant_override("separation", 2)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cell)
	var b := UI.make_button("", UI.CARD, 24, 48)
	b.custom_minimum_size = Vector2(96, 96)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cell.add_child(b)
	var icon := GameIcon.new()
	icon.kind = kind
	icon.col = AppTheme.data(Save.theme)["accent"]
	icon.hole = UI.CARD
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 14
	icon.offset_top = 14
	icon.offset_right = -14
	icon.offset_bottom = -14
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	var lbl := UI.make_label("", 18, UI.MUTED, true)
	lbl.custom_minimum_size = Vector2(0, 24)
	cell.add_child(lbl)
	_bar_labels[kind] = lbl
	_bar_icons[kind] = icon
	return b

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
	# TOP BAR (2026-12-04 fix): ek patli bar, 60px — left chhota gol
	# back button (sirf "‹"), center darja ka naam, right 2 pills
	# (Waqt / Chaal) + pause menu button. Purani layout me labels
	# squeeze ho kar vertical khamba ban jate thay.
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 14
	top.offset_right = -14
	top.offset_top = 10
	top.offset_bottom = 78
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 8)
	add_child(top)
	# Back icon button — Home ke gear jaisa size (64×64), chevron
	# theme accent rang me (Zahid QA 2026-12-04).
	_back_btn = UI.make_button("‹", UI.CARD, 42, 16, AppTheme.data(Save.theme)["accent"])
	_back_btn.custom_minimum_size = Vector2(64, 64)
	_back_btn.pressed.connect(func() -> void: back_requested.emit())
	top.add_child(_back_btn)
	_title_label = UI.make_label("", 26, UI.INK, true)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(_title_label)
	_time_label = _make_pill(top)
	_moves_label = _make_pill(top)
	_menu_btn = UI.make_button("⋮", UI.CARD, 30, 14)
	_menu_btn.custom_minimum_size = Vector2(56, 56)
	_menu_btn.pressed.connect(_on_menu)
	top.add_child(_menu_btn)

	# BOTTOM (Round 4 fix, Zahid QA 2026-12-04): status/hint ki
	# 2 patli lines + SIRF 3 ROUND ICON buttons (Undo/Hint/
	# Shuffle) — Home bottom bar se HATA diya (wapis jana ab
	# top-left Back icon se hai). Poora bar Android navigation
	# se khoob upar: bottom offset -78 (kul lift ~64px).
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 14
	bottom.offset_right = -14
	bottom.offset_top = -284
	bottom.offset_bottom = -78
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 8)
	add_child(bottom)
	_hint_label = UI.make_label("", 24, UI.INK)
	_hint_label.custom_minimum_size = Vector2(0, 40)
	bottom.add_child(_hint_label)
	_status_label = UI.make_label("", 21, UI.MUTED)
	_status_label.custom_minimum_size = Vector2(0, 28)
	bottom.add_child(_status_label)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	bottom.add_child(row)
	_undo_btn = _make_icon_button(row, "undo")
	_hint_btn = _make_icon_button(row, "hint")
	_scramble_btn = _make_icon_button(row, "shuffle")
	_undo_btn.pressed.connect(_on_undo)
	_hint_btn.pressed.connect(_on_hint)
	_scramble_btn.pressed.connect(_on_scramble)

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
	_win_title = UI.make_label(L.t("win_title"), 36, UI.GOLD, true)
	vb.add_child(_win_title)
	_stars_label = UI.make_label("", 54, UI.GOLD, true)
	vb.add_child(_stars_label)
	_win_stats = UI.make_label("", 27)
	vb.add_child(_win_stats)
	_new_best_label = UI.make_label("", 27, UI.GOLD)
	vb.add_child(_new_best_label)
	_next_btn = UI.make_button(L.t("next_level"), Color(0.16, 0.42, 0.24, 0.98), 28)
	_next_btn.pressed.connect(func() -> void:
		_popup.visible = false
		next_requested.emit(cube_size + 1 if cube_size < 4 else 2))
	vb.add_child(_next_btn)
	_play_again_btn = UI.make_button(L.t("play_again"), UI.BTN, 28)
	_play_again_btn.pressed.connect(func() -> void: _start_round())
	vb.add_child(_play_again_btn)
	_home_btn = UI.make_button(L.t("home"), UI.BTN, 28)
	_home_btn.pressed.connect(func() -> void: back_requested.emit())
	vb.add_child(_home_btn)

	# PAUSE MENU (⋮ button se khulta hai): Dobara Shuru · Hint ·
	# Auto Hal · Awaz · Home
	_pause = Control.new()
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.visible = false
	add_child(_pause)
	var pdim := ColorRect.new()
	pdim.color = Color(0, 0, 0, 0.55)
	pdim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(pdim)
	var pcenter := CenterContainer.new()
	pcenter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(pcenter)
	var pcard := PanelContainer.new()
	pcard.add_theme_stylebox_override("panel", UI._style(UI.PANEL, 22))
	pcenter.add_child(pcard)
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 10)
	pcard.add_child(pvb)
	_pause_restart_btn = UI.make_button("", UI.BTN, 24, 14)
	_pause_hint_btn = UI.make_button("", UI.BTN, 24, 14)
	_solve_btn = UI.make_button("", UI.BTN, 24, 14)
	_pause_sound_btn = UI.make_button("", UI.BTN, 24, 14)
	_pause_home_btn = UI.make_button("", UI.BTN, 24, 14)
	for b in [_pause_restart_btn, _pause_hint_btn, _solve_btn, _pause_sound_btn, _pause_home_btn]:
		b.custom_minimum_size = Vector2(320, 56)
		pvb.add_child(b)
	_pause_restart_btn.pressed.connect(_pause_action_restart)
	_pause_hint_btn.pressed.connect(_pause_action_hint)
	_solve_btn.pressed.connect(_pause_action_solve)
	_pause_sound_btn.pressed.connect(_pause_action_sound)
	_pause_home_btn.pressed.connect(_pause_action_home)
	refresh_texts()

func _make_pill(parent: Container) -> Label:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UI._style(UI.CARD, 16)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	pill.add_theme_stylebox_override("panel", sb)
	parent.add_child(pill)
	var lbl := UI.make_label("", 22, UI.GOLD)
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	# clip_text MAT lagana — wo label ki min width 1 kar deta hai
	# aur pill khaali capsule ban jata hai (2026-12-04 debug).
	pill.add_child(lbl)
	return lbl

func _on_menu() -> void:
	if _popup.visible:
		return
	_pause.visible = not _pause.visible

func _pause_action_restart() -> void:
	_pause.visible = false
	if not _locked:
		_start_round()

func _pause_action_hint() -> void:
	_pause.visible = false
	_on_hint()

func _pause_action_solve() -> void:
	_pause.visible = false
	_on_solve()

func _pause_action_sound() -> void:
	Save.set_sound(not Save.sound)
	if Save.sound:
		Tone.play(self, 520.0, 0.08, 0.3)
	refresh_texts()

func _pause_action_home() -> void:
	_pause.visible = false
	back_requested.emit()

func refresh_texts() -> void:
	_back_btn.text = "‹"
	(_bar_labels["shuffle"] as Label).text = L.t("shuffle")
	(_bar_labels["undo"] as Label).text = L.t("undo")
	(_bar_labels["hint"] as Label).text = L.t("hint")
	_solve_btn.text = L.t("solve")
	_pause_restart_btn.text = L.t("restart")
	_pause_hint_btn.text = L.t("hint")
	_pause_sound_btn.text = L.t("sound_fmt") % (L.t("on") if Save.sound else L.t("off"))
	_pause_home_btn.text = L.t("home")
	_play_again_btn.text = L.t("play_again")
	_home_btn.text = L.t("home")
	_next_btn.text = L.t("next_level")
	_win_title.text = L.t("win_title")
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
	_pause.visible = false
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
	var dim := 0.35 if _undo_btn.disabled else 1.0
	(_bar_icons["undo"] as Control).modulate.a = dim
	(_bar_labels["undo"] as Control).modulate.a = dim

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
	_win_stats.text = L.t("win_stats") % [UI.fmt_time(elapsed), moves]
	var stars := 1
	if elapsed < 60.0:
		stars = 3
	elif elapsed < 180.0:
		stars = 2
	_stars_label.text = "★".repeat(stars) + "☆".repeat(3 - stars)
	_new_best_label.visible = is_best
	_new_best_label.text = L.t("new_best") if is_best else ""
	_popup.visible = true
	_spawn_confetti()
	if Save.sound:
		Tone.play(self, 523.25, 0.14, 0.32)
		get_tree().create_timer(0.12).timeout.connect(func() -> void: Tone.play(self, 659.25, 0.14, 0.32))
		get_tree().create_timer(0.24).timeout.connect(func() -> void: Tone.play(self, 783.99, 0.2, 0.34))

func _spawn_confetti() -> void:
	var cols: Array = CubeView.palette()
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

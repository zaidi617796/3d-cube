extends SceneTree
## Cube 3D — scene smoke: main scene load, har difficulty ka
## instant round, view cubies ki tadaad, auto-solve aur asli
## player-move win path (popup tak).
## Run: godot --headless --path . -s res://tests/smoke_scene.gd

var failures := 0

func check(cond: bool, name: String) -> void:
	if cond:
		print("PASS: ", name)
	else:
		failures += 1
		print("FAIL: ", name)

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	await process_frame
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var game = main._game
	var view = main._view
	check(game != null and view != null, "screens + view mojood")
	var expected := {2: 8, 3: 26, 4: 56}
	for size in [2, 3, 4]:
		game.debug_start_instant(size)
		await process_frame
		check(view.cubies.size() == int(expected[size]),
			"size %d: surface cubies %d" % [size, view.cubies.size()])
		check(game.logic != null and not game.logic.is_solved(),
			"size %d: instant scramble ke baad solved nahi" % size)
		check(game.history_all.size() == int(game.SCRAMBLE_K[size]),
			"size %d: history = scramble length" % size)
		# Hint ka move sahi inverse hai
		var hint := CubeLogic.inverse(game.history_all.back())
		check(int(hint["dir"]) == -int(game.history_all.back()["dir"]),
			"size %d: hint inverse" % size)
		# Auto-solve ka rasta (instant): history ulta -> solved,
		# magar ye jeet nahi gini jati
		var hist: Array = game.history_all.duplicate()
		while not hist.is_empty():
			var m: Dictionary = hist.pop_back()
			game.debug_player_move(CubeLogic.inverse(m))
		# debug_player_move player-move ginta hai, is liye aakhri
		# move par win fire hona chahiye — yehi asli win path hai
		check(game.logic.is_solved(), "size %d: reverse history se solved" % size)
		check(game.won, "size %d: win flag + popup path chala" % size)
		game._popup.visible = false
		game.won = false
	print("SMOKE RESULT: ", "OK" if failures == 0 else "%d FAILURES" % failures)
	quit(1 if failures > 0 else 0)

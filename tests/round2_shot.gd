extends SceneTree
## Cube 3D — Round 2 captures: splash, tutorial 1-3, win screen.
## Fresh profile par chalao (cfg delete karke) taake splash +
## tutorial nazar aaye.
## Run: xvfb-run godot --resolution 720x1560 --path . -s res://tests/round2_shot.gd

func _init() -> void:
	_run()

func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("/tmp/r2-" + name + ".png")
	print("SNAP: ", name)

func _run() -> void:
	await process_frame
	await process_frame
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.5).timeout
	await _snap("splash")
	await create_timer(1.6).timeout
	print("TUT VISIBLE: ", main._tut.visible)
	await _snap("tut1")
	main._tut_advance()
	await create_timer(0.4).timeout
	await _snap("tut2")
	main._tut_advance()
	await create_timer(0.4).timeout
	await _snap("tut3")
	main._tut_advance()
	print("TUT SEEN SAVED: ", root.get_node("Save").tutorial_seen if root.has_node("Save") else "?")
	main._on_difficulty(3)
	await create_timer(3.5).timeout
	var game = main._game
	game.elapsed = 47.0
	game.moves = 23
	game._on_win()
	await create_timer(0.45).timeout
	print("STARS: ", game._stars_label.text)
	await _snap("win")
	quit()

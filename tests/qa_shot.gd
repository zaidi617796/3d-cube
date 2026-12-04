extends SceneTree
## Cube 3D — QA captures (phone aspect 720x1560 par chalao):
## home, 2x2, 3x3, pause menu, 4x4 + pause buttons ki list print.
## Run: xvfb-run godot --resolution 720x1560 --path . -s res://tests/qa_shot.gd

func _init() -> void:
	_run()

func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("/tmp/qa-" + name + ".png")
	print("SNAP: ", name, " ", img.get_size())

func _run() -> void:
	await process_frame
	await process_frame
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await create_timer(2.0).timeout
	await _snap("home")
	main._on_difficulty(2)
	await create_timer(3.0).timeout
	await _snap("game2")
	main._show_home()
	main._on_difficulty(3)
	await create_timer(4.0).timeout
	await _snap("game3")
	var game = main._game
	game._on_menu()
	await create_timer(0.8).timeout
	print("PAUSE VISIBLE: ", game._pause.visible)
	print("PAUSE BTNS: [", game._pause_restart_btn.text, "] [", game._pause_hint_btn.text, "] [", game._solve_btn.text, "] [", game._pause_sound_btn.text, "] [", game._pause_home_btn.text, "]")
	print("BOTTOM BTNS: [", game._undo_btn.text, "] [", game._hint_btn.text, "] [", game._scramble_btn.text, "] [", game._homebar_btn.text, "]")
	await _snap("pause")
	game._pause_action_home()
	main._on_difficulty(4)
	await create_timer(4.0).timeout
	await _snap("game4")
	quit()

extends SceneTree
## Cube 3D — screenshot helper (xvfb + x11 driver par chalao):
## home + teeno difficulties ki PNG captures /tmp me.
## Run: xvfb-run godot --path . -s res://tests/shot.gd

func _init() -> void:
	_run()

func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("/tmp/cube-" + name + ".png")
	print("SNAP: ", name, " ", img.get_size())

func _run() -> void:
	await process_frame
	await process_frame
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await create_timer(2.0).timeout
	await _snap("home")
	main._on_difficulty(3)
	await create_timer(4.0).timeout
	await _snap("game3")
	main._show_home()
	main._on_difficulty(2)
	await create_timer(3.0).timeout
	await _snap("game2")
	main._show_home()
	main._on_difficulty(4)
	await create_timer(4.0).timeout
	await _snap("game4")
	quit()

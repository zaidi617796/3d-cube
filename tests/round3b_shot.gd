extends SceneTree
## Cube 3D — Round 3 fix proof: mid-loading (~50%) + after-fade.
## Run: xvfb-run godot --resolution 720x1560 --path . -s res://tests/round3b_shot.gd

func _init() -> void:
	_run()

func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("/tmp/r3b-" + name + ".png")
	print("SNAP: ", name)

func _run() -> void:
	await process_frame
	await process_frame
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.82).timeout
	await _snap("mid")
	await create_timer(3.2).timeout
	print("LOADING: ", main._loading, " TUT: ", main._tut.visible, " HOME: ", main._home.visible)
	await _snap("after")
	quit()

extends SceneTree
## Cube 3D — Round 3: loading screen ke frames (video ke liye)
## + ek mid-loading screenshot. Fresh profile par chalao.
## Run: xvfb-run godot --resolution 720x1560 --path . -s res://tests/round3_shot.gd

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	await process_frame
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 17:
		await create_timer(0.12).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("/tmp/load-f%02d.png" % i)
		if i == 8:
			img.save_png("/tmp/r3-loading.png")
	print("FRAMES DONE, loading flag: ", main._loading)
	quit()

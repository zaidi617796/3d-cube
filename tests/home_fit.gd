extends SceneTree
## Home cube fit naap — 8 yaw angles par home ke frames,
## taake PIL se cube bbox vs Easy card top ka gap naapa jaye.

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	await process_frame
	await process_frame
	var save: Node = root.get_node("Save")
	save.set("tutorial_seen", true)
	save.set("theme", "emerald")
	var packed: PackedScene = load("res://main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)
	for i in 80:
		await create_timer(0.1).timeout
		if main.get("_loading_ui") == null:
			break
	await create_timer(0.4).timeout
	var yaw: Node3D = main.get("_yaw")
	for k in 8:
		yaw.rotation.y = float(k) * PI / 4.0
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/fit-f%d.png" % k)
	print("FIT DONE")
	quit()

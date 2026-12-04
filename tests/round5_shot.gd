extends SceneTree
## Round 5 QA — mode file /tmp/r5-mode.txt:
##   emerald_home : theme=emerald, Home screenshot
##   ocean_game   : theme=ocean, Easy/Medium game screenshot
##   settings     : Settings kholo, Emerald tap karke rebuild
##                  ke baad ki Settings screenshot

func _initialize() -> void:
	_run()

func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func _run() -> void:
	# Pehle 3 frames — autoload Save ka load_data() pehle chal
	# jaye, warna wo hamari set ki hui values overwrite kar
	# deta hai (tutorial_seen wapis false ho jata tha).
	await process_frame
	await process_frame
	await process_frame
	var f := FileAccess.open("/tmp/r5-mode.txt", FileAccess.READ)
	var mode := "settings"
	if f != null:
		mode = f.get_as_text().strip_edges()
	var save: Node = root.get_node("Save")
	save.set("tutorial_seen", true)
	if mode == "emerald_home":
		save.set("theme", "emerald")
	elif mode == "ocean_game":
		save.set("theme", "ocean")
	var packed: PackedScene = load("res://main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)
	# Loading khatam hone ka wait (home visible = done).
	for i in 80:
		await create_timer(0.1).timeout
		if main.get("_loading_ui") == null:
			break
	await create_timer(0.5).timeout
	if mode == "emerald_home":
		await _snap("/tmp/r5-emerald-home.png")
	elif mode == "ocean_game":
		main.call("_on_difficulty", 3)
		await create_timer(2.4).timeout
		await _snap("/tmp/r5-ocean-game.png")
	else:
		var home: Node = main.get("_home")
		(home.get("_gear_btn") as Button).pressed.emit()
		await create_timer(0.4).timeout
		var settings: Node = main.get("_settings")
		var btns: Dictionary = settings.get("_theme_btns")
		(btns["emerald"] as Button).pressed.emit()
		await create_timer(0.6).timeout
		await _snap("/tmp/r5-settings.png")
	print("R5 DONE: ", mode)
	quit()

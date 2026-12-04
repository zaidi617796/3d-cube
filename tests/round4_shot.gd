extends SceneTree
## Cube 3D — Round 4: card press + cube POP + slide transitions
## ki video frames. Returning-user profile (tutorial seen) par
## chalao taake flow saaf dikhe.
## Run: xvfb-run godot --resolution 720x1560 --path . -s res://tests/round4_shot.gd

var _idx := 0

func _init() -> void:
	_run()

func _frame() -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("/tmp/anim-f%02d.png" % _idx)
	_idx += 1

func _frames(n: int, step: float) -> void:
	for i in n:
		await create_timer(step).timeout
		await _frame()

func _run() -> void:
	await process_frame
	await process_frame
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	# Loading khatam + home settle hone ka intezar
	for i in 40:
		await create_timer(0.2).timeout
		if main._home.visible and not main._loading:
			break
	await create_timer(0.5).timeout
	await _frame() # home still
	var btn = main._home._card_btns[2]
	btn.button_down.emit()
	await _frames(3, 0.07) # card dabta hua
	btn.button_up.emit()
	btn.pressed.emit()
	await _frames(12, 0.07) # POP + slide-in
	await create_timer(0.5).timeout
	await _frame() # game still
	main._game.back_requested.emit()
	await _frames(8, 0.07) # slide-back
	await _frame() # home still again
	print("FRAMES: ", _idx)
	quit()

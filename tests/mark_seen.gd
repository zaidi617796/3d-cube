extends SceneTree
## Sirf Save.tutorial_seen = true set karke quit — taake agli
## run me tutorial na aaye (returning-user flow ki screenshot).

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	await process_frame
	root.get_node("Save").set_tutorial_seen()
	print("SEEN SET")
	quit()

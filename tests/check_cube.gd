extends SceneTree
## Cube 3D — headless logic checks.
## Run: godot --headless --path . -s res://tests/check_cube.gd
## Har size (2,3,4) ke liye: solved state, seeded scramble ->
## solved nahi, undo pre-move state wapas, hint = aakhri move ka
## sahi inverse, auto-solve (poori history ulta) -> bilkul exact
## solved state, aur har axis/layer par 4x quarter turn = identity.

var passes := 0
var failures := 0

func check(cond: bool, name: String) -> void:
	if cond:
		passes += 1
		print("PASS: ", name)
	else:
		failures += 1
		print("FAIL: ", name)

func _init() -> void:
	var ks := {2: 14, 3: 20, 4: 30}
	for size in [2, 3, 4]:
		var tag := "size %d: " % size
		var logic := CubeLogic.new(size)
		check(logic.is_solved(), tag + "shuru me solved")
		check(logic.state.size() == 6 * size * size, tag + "sticker count 6*N^2")

		var rng := RandomNumberGenerator.new()
		rng.seed = 12345 + size
		var scr := CubeLogic.make_scramble(size, int(ks[size]), rng)
		check(scr.size() == int(ks[size]), tag + "scramble length")
		var hist: Array = []
		for m in scr:
			logic.apply(m)
			hist.append(m)
		check(not logic.is_solved(), tag + "scramble ke baad solved nahi")

		# Hint: aakhri recorded move ka inverse hi hona chahiye,
		# aur usay laga kar baqi history ulta chale to solved.
		var hint := CubeLogic.inverse(hist.back())
		check(int(hint["axis"]) == int(hist.back()["axis"]) \
			and int(hint["layer"]) == int(hist.back()["layer"]) \
			and int(hint["dir"]) == -int(hist.back()["dir"]),
			tag + "hint = last move ka inverse")

		# Undo: ek extra move + us ka inverse -> pehli serialized state
		var before := logic.serialized()
		var extra := {"axis": 0, "layer": size - 1, "dir": 1}
		logic.apply(extra)
		check(logic.serialized() != before, tag + "extra move se state badla")
		logic.apply(CubeLogic.inverse(extra))
		check(logic.serialized() == before, tag + "undo pre-move state wapas")

		# Auto-solve: poori history ulta -> exact solved state
		while not hist.is_empty():
			var m: Dictionary = hist.pop_back()
			logic.apply(CubeLogic.inverse(m))
		check(logic.is_solved(), tag + "auto-solve ke baad solved")
		check(logic.serialized() == CubeLogic.new(size).serialized(),
			tag + "auto-solve exact solved state")

		# Har axis/layer: 4 quarter turns = identity
		for axis in 3:
			for layer in size:
				var l2 := CubeLogic.new(size)
				var mv := {"axis": axis, "layer": layer, "dir": 1}
				for i in 4:
					l2.apply(mv)
				check(l2.is_solved(), tag + "4x quarter identity axis %d layer %d" % [axis, layer])

		# Ek move solved ko torta hai (win detector ki bunyaad)
		var l3 := CubeLogic.new(size)
		l3.apply({"axis": 1, "layer": size - 1, "dir": -1})
		check(not l3.is_solved(), tag + "ek move ke baad solved nahi")

	print("RESULT: %d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)

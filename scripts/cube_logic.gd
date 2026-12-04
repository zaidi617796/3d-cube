class_name CubeLogic
extends RefCounted
## Cube 3D — pure twisty-cube logic. Koi scene/node dependency nahi,
## is liye headless tests isay seedha chala sakte hain.
##
## State: Dictionary — key "px,py,pz,nx,ny,nz" (cubie ki grid position
## 0..N-1 aur sticker ka outward normal -1/0/1) -> colour id (int).
## Sirf surface stickers store hote hain (6 * N^2 entries).
##
## Colours: 0 White (+Y) · 1 Yellow (-Y) · 2 Red (+X) ·
##          3 Orange (-X) · 4 Green (+Z) · 5 Blue (-Z)
##
## Move: Dictionary {axis: 0=x / 1=y / 2=z, layer: 0..N-1, dir: +1 / -1}
## dir = right-hand rule: +axis ke gird positive quarter turn.
## View (CubeView) bhi bilkul yehi convention use karta hai —
## pivot.rotation[axis] = dir * PI/2 logic ke dir=+1 se match karta hai.

const COL_WHITE := 0
const COL_YELLOW := 1
const COL_RED := 2
const COL_ORANGE := 3
const COL_GREEN := 4
const COL_BLUE := 5

var n: int
var state: Dictionary = {}

func _init(size: int = 3) -> void:
	n = maxi(2, size)
	state = solved_state(n)

func reset() -> void:
	state = solved_state(n)

static func key(px: int, py: int, pz: int, nx: int, ny: int, nz: int) -> String:
	return "%d,%d,%d,%d,%d,%d" % [px, py, pz, nx, ny, nz]

static func solved_state(size: int) -> Dictionary:
	var s := {}
	for x in size:
		for y in size:
			for z in size:
				if x == 0:
					s[key(x, y, z, -1, 0, 0)] = COL_ORANGE
				if x == size - 1:
					s[key(x, y, z, 1, 0, 0)] = COL_RED
				if y == 0:
					s[key(x, y, z, 0, -1, 0)] = COL_YELLOW
				if y == size - 1:
					s[key(x, y, z, 0, 1, 0)] = COL_WHITE
				if z == 0:
					s[key(x, y, z, 0, 0, -1)] = COL_BLUE
				if z == size - 1:
					s[key(x, y, z, 0, 0, 1)] = COL_GREEN
	return s

static func _rot_vec(v: Vector3i, axis: int, dir: int) -> Vector3i:
	# Centered coords par 90° rotation (right-hand rule, +axis).
	match axis:
		0: # X: (y,z) -> +1: (-z, y) · -1: (z, -y)
			if dir > 0:
				return Vector3i(v.x, -v.z, v.y)
			return Vector3i(v.x, v.z, -v.y)
		1: # Y: (x,z) -> +1: (z, -x) · -1: (-z, x)
			if dir > 0:
				return Vector3i(v.z, v.y, -v.x)
			return Vector3i(-v.z, v.y, v.x)
		_: # Z: (x,y) -> +1: (-y, x) · -1: (y, -x)
			if dir > 0:
				return Vector3i(-v.y, v.x, v.z)
			return Vector3i(v.y, -v.x, v.z)

static func moved_state(st: Dictionary, size: int, m: Dictionary) -> Dictionary:
	var axis: int = int(m["axis"])
	var layer: int = int(m["layer"])
	var dir: int = int(m["dir"])
	var c := size - 1
	var out := {}
	for k in st.keys():
		var parts := (k as String).split(",")
		var p := Vector3i(int(parts[0]), int(parts[1]), int(parts[2]))
		var nrm := Vector3i(int(parts[3]), int(parts[4]), int(parts[5]))
		var coord: int = [p.x, p.y, p.z][axis]
		if coord == layer:
			var pc := Vector3i(2 * p.x - c, 2 * p.y - c, 2 * p.z - c)
			var rc := _rot_vec(pc, axis, dir)
			var np := Vector3i((rc.x + c) / 2, (rc.y + c) / 2, (rc.z + c) / 2)
			var nn := _rot_vec(nrm, axis, dir)
			out[key(np.x, np.y, np.z, nn.x, nn.y, nn.z)] = st[k]
		else:
			out[k] = st[k]
	return out

static func state_is_solved(st: Dictionary) -> bool:
	var by_normal := {}
	for k in st.keys():
		var parts := (k as String).split(",")
		var nk := parts[3] + "," + parts[4] + "," + parts[5]
		if by_normal.has(nk) and int(by_normal[nk]) != int(st[k]):
			return false
		by_normal[nk] = st[k]
	return by_normal.size() == 6

static func inverse(m: Dictionary) -> Dictionary:
	return {"axis": int(m["axis"]), "layer": int(m["layer"]), "dir": -int(m["dir"])}

static func make_scramble(size: int, count: int, rng: RandomNumberGenerator) -> Array:
	# Solved state se random quarter turns — is liye har scramble
	# history ko ulta chala kar hamesha hal ho sakta hai.
	var moves: Array = []
	var last_axis := -1
	var last_layer := -1
	while moves.size() < count:
		var axis := rng.randi_range(0, 2)
		var layer := rng.randi_range(0, size - 1)
		if axis == last_axis and layer == last_layer:
			continue
		var dir := 1 if rng.randi_range(0, 1) == 0 else -1
		moves.append({"axis": axis, "layer": layer, "dir": dir})
		last_axis = axis
		last_layer = layer
	return moves

static func serialize(st: Dictionary) -> String:
	var keys := st.keys()
	keys.sort()
	var parts: Array = []
	for k in keys:
		parts.append(str(k) + "=" + str(st[k]))
	return "|".join(parts)

# --- Instance helpers -------------------------------------------------

func apply(m: Dictionary) -> void:
	state = moved_state(state, n, m)

func is_solved() -> bool:
	return state_is_solved(state)

func serialized() -> String:
	return serialize(state)

class_name CubeView
extends Node3D
## Cube 3D ka 3D hissa — cubies banana, pivot technique se teh
## (layer) ghumana, aur hint ke liye teh ko chamkana.
##
## Convention CubeLogic se bilkul match: move {axis, layer, dir}
## par pivot.rotation[axis] = dir * PI/2 lagta hai. Animation ke
## baad cubies wapas root me reparent hokar un ke transforms
## grid par snap ho jate hain — state kabhi drift nahi karta.

const SPACING := 1.0
const CUBIE := 0.96
const STICKER := 0.82

const COLOURS: Array = [
	Color(0.96, 0.96, 0.97), # white
	Color(0.98, 0.85, 0.2), # yellow
	Color(0.84, 0.22, 0.18), # red
	Color(0.96, 0.5, 0.14), # orange
	Color(0.16, 0.68, 0.3), # green
	Color(0.15, 0.34, 0.85), # blue
]

# Cube skins (Round 4) — Settings se badalti hain, Save.skin
# persist hota hai. Order COLOURS wala hi hai (face slots).
const SKINS := {
	"classic": {
		"colours": COLOURS,
		"emission": 0.0,
		"metallic": 0.0,
		"roughness": 0.3,
	},
	"neon": {
		"colours": [
			Color(0.95, 0.98, 1.0),
			Color(1.0, 0.95, 0.15),
			Color(1.0, 0.12, 0.25),
			Color(1.0, 0.45, 0.05),
			Color(0.15, 1.0, 0.45),
			Color(0.15, 0.45, 1.0),
		],
		"emission": 0.55,
		"metallic": 0.0,
		"roughness": 0.25,
	},
	"gold": {
		"colours": [
			Color(0.98, 0.87, 0.55), # pale gold
			Color(1.0, 0.78, 0.24), # classic gold
			Color(0.72, 0.42, 0.08), # deep bronze
			Color(0.85, 0.58, 0.12), # amber gold
			Color(0.62, 0.44, 0.10), # olive gold
			Color(0.93, 0.68, 0.18), # bright gold
		],
		"emission": 0.0,
		"metallic": 0.75,
		"roughness": 0.3,
	},
}

static var skin: String = "classic"

static func skin_data() -> Dictionary:
	if SKINS.has(skin):
		return SKINS[skin]
	return SKINS["classic"]

static func palette() -> Array:
	return skin_data()["colours"]

var n: int = 3
var cubies: Array = [] # Array[StaticBody3D]

var _body_mat: StandardMaterial3D
var _pivot: Node3D = null

func _init() -> void:
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.04, 0.045, 0.06)
	_body_mat.roughness = 0.42

func clear() -> void:
	for c in cubies:
		if is_instance_valid(c):
			remove_child(c)
			(c as Node).free()
	cubies.clear()
	if _pivot != null and is_instance_valid(_pivot):
		_pivot.queue_free()
	_pivot = null

func build(size: int) -> void:
	clear()
	n = size
	for x in n:
		for y in n:
			for z in n:
				if not (x == 0 or x == n - 1 or y == 0 or y == n - 1 or z == 0 or z == n - 1):
					continue # andar wale cubies nazar hi nahi aate
				cubies.append(_make_cubie(Vector3i(x, y, z)))

func _make_cubie(g: Vector3i) -> StaticBody3D:
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(CUBIE, CUBIE, CUBIE)
	bm.material = _body_mat
	mesh.mesh = bm
	body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(CUBIE, CUBIE, CUBIE)
	shape.shape = bs
	body.add_child(shape)
	var dirs: Array = []
	if g.x == 0:
		dirs.append([Vector3i(-1, 0, 0), CubeLogic.COL_ORANGE])
	if g.x == n - 1:
		dirs.append([Vector3i(1, 0, 0), CubeLogic.COL_RED])
	if g.y == 0:
		dirs.append([Vector3i(0, -1, 0), CubeLogic.COL_YELLOW])
	if g.y == n - 1:
		dirs.append([Vector3i(0, 1, 0), CubeLogic.COL_WHITE])
	if g.z == 0:
		dirs.append([Vector3i(0, 0, -1), CubeLogic.COL_BLUE])
	if g.z == n - 1:
		dirs.append([Vector3i(0, 0, 1), CubeLogic.COL_GREEN])
	var sd := skin_data()
	var pal: Array = sd["colours"]
	for d in dirs:
		var nrm := Vector3(d[0] as Vector3i)
		var st := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(STICKER, STICKER, 0.03)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = pal[int(d[1])]
		mat.roughness = float(sd["roughness"])
		mat.metallic = float(sd["metallic"])
		var em := float(sd["emission"])
		if em > 0.0:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = em
		q.material = mat
		st.mesh = q
		st.position = nrm * (CUBIE / 2.0 + 0.004)
		st.basis = Basis(Quaternion(Vector3(0, 0, 1), nrm))
		st.set_meta("mat", mat)
		body.add_child(st)
	body.position = grid_to_pos(g)
	add_child(body)
	return body

func grid_to_pos(g: Vector3i) -> Vector3:
	var half := float(n - 1) / 2.0
	return (Vector3(g) - Vector3(half, half, half)) * SPACING

func pos_to_grid(p: Vector3) -> Vector3i:
	var half := float(n - 1) / 2.0
	return Vector3i(
		int(round(p.x / SPACING + half)),
		int(round(p.y / SPACING + half)),
		int(round(p.z / SPACING + half)))

func layer_cubies(axis: int, layer: int) -> Array:
	var out: Array = []
	for c in cubies:
		var g := pos_to_grid((c as Node3D).position)
		if [g.x, g.y, g.z][axis] == layer:
			out.append(c)
	return out

func apply_move(m: Dictionary, duration: float = 0.15) -> void:
	var axis: int = int(m["axis"])
	var layer: int = int(m["layer"])
	var dir: int = int(m["dir"])
	var nodes := layer_cubies(axis, layer)
	_pivot = Node3D.new()
	add_child(_pivot)
	for c in nodes:
		(c as Node).reparent(_pivot, true)
	var target := Vector3.ZERO
	target[axis] = float(dir) * PI / 2.0
	if duration > 0.001:
		var tw := create_tween()
		tw.tween_property(_pivot, "rotation", target, duration) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await tw.finished
	else:
		_pivot.rotation = target
	for c in nodes:
		var gt: Transform3D = (c as Node3D).global_transform
		(c as Node).reparent(self, true)
		(c as Node3D).transform = _snap_transform(gt)
	_pivot.queue_free()
	_pivot = null

static func _snap_transform(t: Transform3D) -> Transform3D:
	var o := t.origin
	o = Vector3(round(o.x * 2.0) / 2.0, round(o.y * 2.0) / 2.0, round(o.z * 2.0) / 2.0)
	var b := t.basis
	var bx := Vector3(round(b.x.x), round(b.x.y), round(b.x.z))
	var by := Vector3(round(b.y.x), round(b.y.y), round(b.y.z))
	var bz := Vector3(round(b.z.x), round(b.z.y), round(b.z.z))
	return Transform3D(Basis(bx, by, bz).orthonormalized(), o)

func highlight_move(m: Dictionary) -> void:
	var mats: Array = []
	for c in layer_cubies(int(m["axis"]), int(m["layer"])):
		for child in (c as Node).get_children():
			if child is MeshInstance3D and (child as Node).has_meta("mat"):
				var mat: StandardMaterial3D = (child as Node).get_meta("mat")
				mat.emission_enabled = true
				mat.emission = mat.albedo_color
				mat.emission_energy_multiplier = 0.0
				mats.append(mat)
	if mats.is_empty():
		return
	var tw := create_tween()
	tw.set_parallel(true)
	for mat in mats:
		tw.tween_property(mat, "emission_energy_multiplier", 1.25, 0.16)
	tw.set_parallel(false)
	tw.tween_interval(0.03)
	tw.set_parallel(true)
	for mat in mats:
		tw.tween_property(mat, "emission_energy_multiplier", 0.0, 0.16)
	tw.set_parallel(false)
	tw.set_loops(2)

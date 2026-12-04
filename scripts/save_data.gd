extends Node
## Autoload "Save" — har difficulty ka best result (kam chaal,
## phir kam waqt), sound aur language setting. ConfigFile me
## persist — GardenQueens/Mahjong wala pattern.

const SAVE_PATH := "user://cube3d.cfg"

var bests: Dictionary = {} # str(size) -> {"moves": int, "time": float}
var sound: bool = true
var language: String = "en" # default English (Zahid 2026-12-04); "ur" = Roman Urdu toggle
var tutorial_seen: bool = false
var theme: String = "royal" # royal | emerald | ocean
var skin: String = "classic" # classic | neon | gold

func _ready() -> void:
	load_data()

func load_data() -> void:
	bests = {}
	sound = true
	language = "en"
	tutorial_seen = false
	theme = "royal"
	skin = "classic"
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		var stored = cfg.get_value("cube", "bests", {})
		if stored is Dictionary:
			bests = stored
		sound = bool(cfg.get_value("cube", "sound", true))
		language = String(cfg.get_value("cube", "language", "en"))
		if language != "ur":
			language = "en"
		tutorial_seen = bool(cfg.get_value("cube", "tutorial_seen", false))
		theme = String(cfg.get_value("cube", "theme", "royal"))
		if theme not in ["royal", "emerald", "ocean"]:
			theme = "royal"
		skin = String(cfg.get_value("cube", "skin", "classic"))
		if skin not in ["classic", "neon", "gold"]:
			skin = "classic"

func persist() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("cube", "bests", bests)
	cfg.set_value("cube", "sound", sound)
	cfg.set_value("cube", "language", language)
	cfg.set_value("cube", "tutorial_seen", tutorial_seen)
	cfg.set_value("cube", "theme", theme)
	cfg.set_value("cube", "skin", skin)
	cfg.save(SAVE_PATH)

func set_tutorial_seen() -> void:
	tutorial_seen = true
	persist()

func set_theme(v: String) -> void:
	theme = v if v in ["royal", "emerald", "ocean"] else "royal"
	persist()

func set_skin(v: String) -> void:
	skin = v if v in ["classic", "neon", "gold"] else "classic"
	persist()

func best_for(size: int) -> Dictionary:
	var v = bests.get(str(size), null)
	if v is Dictionary:
		return (v as Dictionary).duplicate()
	return {}

## Naya result record karo. Returns true agar ye pehle se behtar hai
## (kam chaal; barabar chaal par kam waqt).
func record_best(size: int, moves: int, seconds: float) -> bool:
	var cur := best_for(size)
	var better := cur.is_empty() or moves < int(cur["moves"]) \
		or (moves == int(cur["moves"]) and seconds < float(cur["time"]))
	if better:
		bests[str(size)] = {"moves": moves, "time": seconds}
		persist()
	return better

func set_sound(v: bool) -> void:
	sound = v
	persist()

func set_language(v: String) -> void:
	language = "ur" if v == "ur" else "en"
	persist()

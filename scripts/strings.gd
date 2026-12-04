class_name L
extends RefCounted
## Cube 3D strings — English (default) + Roman Urdu.
## Home screen par language toggle; Save.language persist hota hai.

const STR: Dictionary = {
	"ur": {
		"tagline": "Teh ko ghumao, rang milao — poora cube aik rang har rukh par.",
		"easy": "Asaan",
		"medium": "Darmiyana",
		"hard": "Mushkil",
		"best_line": "Behtareen: %d chaal · %s",
		"sound_fmt": "Awaz: %s",
		"on": "On",
		"off": "Off",
		"language_btn": "English",
		"howto": "Sticker par ungli ghaseeto to woh teh ghumti hai. Khaali jagah par ghaseeto to poora cube ghoomta hai.",
		"back": "‹ Wapas",
		"moves_fmt": "Chaal: %d",
		"time_fmt": "Waqt: %s",
		"scramble": "Milao",
		"undo": "Undo",
		"hint": "Hint",
		"solve": "Auto Hal",
		"scrambling": "Mila raha hai…",
		"solving": "Hal ho raha hai…",
		"hint_none": "Pehle cube ko milao — “Shuffle” dabao.",
		"autosolved": "Auto Hal ne cube wapas hal kar diya. Ab khud koshish karo!",
		"side_right": "Dayein rukh",
		"side_left": "Bayein rukh",
		"side_up": "Upar wala rukh",
		"side_down": "Neeche wala rukh",
		"side_front": "Samne wala rukh",
		"side_back": "Peeche wala rukh",
		"base_right": "Dayein",
		"base_left": "Bayein",
		"base_up": "Upar",
		"base_down": "Neeche",
		"base_front": "Samne",
		"base_back": "Peeche",
		"inner_fmt": "%s se %s teh",
		"ord2": "dusri",
		"ord3": "teesri",
		"ord4": "chauthi",
		"cw": "ghari ki sui ki simt ghumao ↻",
		"ccw": "ghari ki sui ki ulti simt ghumao ↺",
		"hint_fmt": "Hint: %s — %s",
		"new_best": "Naya record!",
		"home": "Home",
		"view_left": "‹ Nazar",
		"view_right": "Nazar ›",
		"shuffle": "Shuffle",
		"settings": "Settings",
		"theme_hdr": "Theme",
		"skin_hdr": "Cube ki Skin",
		"loading": "Load ho raha hai…",
		"win_title": "Tum Ne Kar Dikhaya!",
		"win_stats": "Waqt: %s · Chaal: %d",
		"next_level": "Agla Level ›",
		"play_again": "Phir Se Khelo",
		"tut1": "Sticker ghaseeto = Layer ghumao",
		"tut2": "Khali jagah ghaseeto = Cube ghumao",
		"tut3": "Pinch karo = Zoom",
		"next": "Agla ›",
		"got_it": "Samajh Gaya",
		"restart": "Dobara Shuru",
		"best_card": "Best: %s",
		"best_none": "Best: -- : --",
	},
	"en": {
		"tagline": "Turn the layers, match the colours — one colour on every face.",
		"easy": "Easy",
		"medium": "Medium",
		"hard": "Hard",
		"best_line": "Best: %d moves · %s",
		"sound_fmt": "Sound: %s",
		"on": "On",
		"off": "Off",
		"language_btn": "Roman Urdu",
		"howto": "Drag on a sticker to turn that layer. Drag on empty space to spin the whole cube.",
		"back": "‹ Back",
		"moves_fmt": "Moves: %d",
		"time_fmt": "Time: %s",
		"scramble": "Scramble",
		"undo": "Undo",
		"hint": "Hint",
		"solve": "Auto Solve",
		"scrambling": "Scrambling…",
		"solving": "Solving…",
		"hint_none": "Shuffle the cube first — tap “Shuffle”.",
		"autosolved": "Auto Solve put the cube back. Now try it yourself!",
		"side_right": "Right face",
		"side_left": "Left face",
		"side_up": "Top face",
		"side_down": "Bottom face",
		"side_front": "Front face",
		"side_back": "Back face",
		"base_right": "Right",
		"base_left": "Left",
		"base_up": "Top",
		"base_down": "Bottom",
		"base_front": "Front",
		"base_back": "Back",
		"inner_fmt": "%s layer from the %s",
		"ord2": "2nd",
		"ord3": "3rd",
		"ord4": "4th",
		"cw": "turn clockwise ↻",
		"ccw": "turn counter-clockwise ↺",
		"hint_fmt": "Hint: %s — %s",
		"new_best": "New record!",
		"home": "Home",
		"view_left": "‹ View",
		"view_right": "View ›",
		"shuffle": "Shuffle",
		"settings": "Settings",
		"theme_hdr": "Theme",
		"skin_hdr": "Cube Skin",
		"loading": "Loading…",
		"win_title": "You Did It!",
		"win_stats": "Time: %s · Moves: %d",
		"next_level": "Next Level ›",
		"play_again": "Play Again",
		"tut1": "Drag a sticker = Turn a layer",
		"tut2": "Drag empty space = Rotate cube",
		"tut3": "Pinch = Zoom",
		"next": "Next ›",
		"got_it": "Got It",
		"restart": "Restart",
		"best_card": "Best: %s",
		"best_none": "Best: -- : --",
	},
}

static var _save: Node = null

static func cur() -> String:
	# Autoload "Save" ko scene tree se lo — -s wale headless scripts
	# me autoload identifiers compile nahi hote.
	if _save == null or not is_instance_valid(_save):
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null and tree.root.has_node("Save"):
			_save = tree.root.get_node("Save")
	if _save != null:
		return String(_save.get("language"))
	return "en"

static func lookup(lang: String, key: String) -> String:
	var d: Dictionary = STR.get(lang, STR["ur"])
	if d.has(key):
		return String(d[key])
	var en: Dictionary = STR["en"]
	if en.has(key):
		return String(en[key])
	return key

static func t(key: String) -> String:
	return lookup(cur(), key)

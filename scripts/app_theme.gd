class_name AppTheme
extends RefCounted
## Cube 3D — theme palettes (Round 4, Zahid 2026-12-04).
## Theme POORA game badalta hai: background (sky), accent,
## title, cards, buttons, difficulty cards. UI ke rang static
## vars hain — apply_theme unhe badal deta hai aur screens
## rebuild ho jati hain.

const ORDER: Array[String] = ["royal", "emerald", "ocean"]

const NAMES := {
	"royal": "Royal Black + Gold",
	"emerald": "Emerald Vita",
	"ocean": "Ocean Blue",
}

const DATA := {
	"royal": {
		"sky_top": Color(0.039, 0.039, 0.07), # #0A0A12
		"sky_horizon": Color(0.102, 0.102, 0.18), # #1A1A2E
		"accent": Color(1.0, 0.78, 0.35),
		"title": Color(1.0, 0.788, 0.235), # #FFC93C
		"card": Color(0.118, 0.161, 0.231), # #1E293B
		"panel": Color(0.07, 0.09, 0.15, 0.88),
		"btn": Color(0.13, 0.17, 0.27, 0.95),
		"overlay": Color(10.0 / 255.0, 10.0 / 255.0, 18.0 / 255.0, 0.40),
		"diff": {
			2: Color(0.15, 0.5, 0.26, 1.0),
			3: Color(0.72, 0.5, 0.13, 1.0),
			4: Color(0.68, 0.24, 0.2, 1.0),
		},
	},
	"emerald": {
		"sky_top": Color(0.05, 0.28, 0.19), # tonemap ke baad saaf dark green
		"sky_horizon": Color(0.07, 0.42, 0.30), # Vita dark green
		"accent": Color(1.0, 0.78, 0.35), # gold
		"title": Color(1.0, 0.788, 0.235),
		"card": Color(0.055, 0.23, 0.18),
		"panel": Color(0.03, 0.16, 0.11, 0.9),
		"btn": Color(0.08, 0.33, 0.18, 0.95),
		"overlay": Color(4.0 / 255.0, 21.0 / 255.0, 14.0 / 255.0, 0.40),
		"diff": {
			2: Color(0.11, 0.55, 0.32, 1.0),
			3: Color(0.79, 0.57, 0.05, 1.0),
			4: Color(0.75, 0.28, 0.16, 1.0),
		},
	},
	"ocean": {
		"sky_top": Color(0.039, 0.102, 0.184), # #0A1A2F dark navy
		"sky_horizon": Color(0.08, 0.27, 0.43), # navy gradient neeche roshan
		"accent": Color(0.49, 0.77, 1.0), # light blue
		"title": Color(0.62, 0.83, 1.0),
		"card": Color(0.063, 0.157, 0.247),
		"panel": Color(0.02, 0.08, 0.14, 0.9),
		"btn": Color(0.07, 0.22, 0.38, 0.95),
		"overlay": Color(10.0 / 255.0, 26.0 / 255.0, 47.0 / 255.0, 0.40),
		"diff": {
			2: Color(0.09, 0.45, 0.61, 1.0),
			3: Color(0.11, 0.53, 0.79, 1.0),
			4: Color(0.22, 0.34, 0.85, 1.0),
		},
	},
}

static func data(theme_name: String) -> Dictionary:
	if DATA.has(theme_name):
		return DATA[theme_name]
	return DATA["royal"]

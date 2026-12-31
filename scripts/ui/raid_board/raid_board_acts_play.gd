class_name RaidBoardActsPlay
extends RefCounted
## Acts that any part of the raid board may ask of a unit, whatever the rules do with it: units[id]["does"] = "DAZZLED", with ["since"] = seconds since
## it began and, where it comes from somewhere, ["from"] = that place in the city (RaidBoardFigures.place). Every trooper of two or three
## that stand together does it another way. How an act is built: RaidBoardActs; what a pose may say: RaidBoardRig.
##   ABOUT     it halts, listens to its helmet and swings round over one foot (whoever asks turns `look`)
##   LOOKS     it looks round, the rifle down           DAZZLED  an arm before the eyes: a light, foam in the face
##   STUMBLES  it trips and catches itself              STUCK    its feet are held: it pulls at one, then the other
##   KNEELS    down on a knee, it holds on              THROWN   hit and thrown back, it stays on its feet or goes down on a hand
##   PUSHES    its shoulder against what is before it   BANGS    it beats on what is before it with a fist
##   LISTENS   what comes over the helmet's radio       WATCHES  how it stands when nothing happens
##   CARRIES   how it bears its rifle as it walks

const EAR := Vector3(0.17, 1.27, 0.04)

const ACTS := {
	# for any machine that has no way of its own
	"ABOUT": {"keys": [[0.0, "", {}], [0.14, "out", {"hip": Vector3(0, -0.07, 0)}], [0.42, "both", {"hip": Vector3(0, 0.03, 0)}], [0.6, "both", {}]]},
	"LOOKS": {"keys": [[0.0, "", {}], [0.4, "both", {"head": Vector3(0, 0.6, 0)}], [0.9, "both", {}], [1.4, "both", {"head": Vector3(0, -0.6, 0)}], [2.0, "both", {"head": Vector3.ZERO}]], "breath": {"head": Vector3(0, 0.5, 0)}},
	"DAZZLED": {"keys": [[0.0, "", {}], [0.12, "out", {"away": 0.12, "lean": 0.1, "hip": Vector3(0, -0.08, 0)}], [0.7, "both", {"away": 0.06, "lean": 0.05, "head": Vector3(0.3, 0.3, 0)}]], "breath": {"head": Vector3(0, 0.25, 0)}},
	"STUMBLES": {"keys": [[0.0, "", {}], [0.14, "out", {"hip": Vector3(0.04, -0.12, 0.1), "turn": Vector3(0.12, 0, -0.1)}], [0.4, "both", {"hip": Vector3(-0.03, -0.02, 0), "turn": Vector3(-0.04, 0, 0.05)}], [0.65, "both", {"hip": Vector3.ZERO, "turn": Vector3.ZERO}]]},
	"THROWN": {"keys": [[0.0, "", {}], [0.08, "out", {"slide": 0.12, "away": 0.1, "lean": 0.24}], [0.45, "in", {"slide": 0.2, "away": 0.02, "lean": 0.0, "hip": Vector3(0, -0.1, 0)}], [0.8, "both", {"hip": Vector3(0, -0.04, 0)}]]},
	"PUSHES": {"keys": [[0.0, "", {}], [0.3, "both", {"hip": Vector3(0, -0.05, 0.1), "turn": Vector3(0.06, 0, 0)}]], "pull": {"every": 1.3, "takes": 0.9, "pose": {"hip": Vector3(0, -0.02, 0.09), "shake": 0.015}}},

	"TROOPER_ABOUT": {
		"or": ["TROOPER_ABOUT_WIDE", "TROOPER_ABOUT_SHARP"],
		"keys": [
			[0.0, "", {}],
			[0.12, "out", {"hip": Vector3(0, -0.07, 0), "turn": Vector3(0.05, -0.35, 0), "gun": Vector3(-0.35, 0.15, 0), "head": Vector3(0, 0.7, 0)}],
			[0.3, "both", {"hip": Vector3(-0.05, 0.02, 0), "turn": Vector3(-0.08, 0.6, 0.1), "gun": Vector3(-0.6, 0.2, 0), "rear": Vector3(-0.1, 0.16, 0.16)}],
			[0.46, "in", {"hip": Vector3(0.02, -0.08, 0.03), "turn": Vector3(0.14, 0.15, 0), "rear": Vector3(0.04, 0, 0.1), "head": Vector3.ZERO}],
			[0.7, "both", {"hip": Vector3.ZERO, "turn": Vector3(0.04, 0, 0), "rear": Vector3.ZERO, "gun": Vector3(-0.25, 0, 0)}],
		],
	},
	"TROOPER_ABOUT_WIDE": {
		"keys": [
			[0.0, "", {}],
			[0.14, "out", {"hip": Vector3(0.03, -0.1, 0), "turn": Vector3(0.12, 0.3, 0.08), "gun": Vector3(0.5, -0.2, 0), "head": Vector3(0.1, -0.7, 0)}],
			[0.34, "both", {"hip": Vector3(0.05, 0.0, 0), "turn": Vector3(-0.02, -0.6, -0.12), "gun": Vector3(0.3, 0.3, 0), "lead": Vector3(0.05, 0.14, 0.2), "free": 0.8, "hand": Vector3(0.62, 0.95, 0.12)}],
			[0.5, "in", {"hip": Vector3(0, -0.1, 0.03), "turn": Vector3(0.18, -0.1, 0), "lead": Vector3(0.08, 0, 0.12), "head": Vector3.ZERO, "free": 0.3}],
			[0.76, "both", {"hip": Vector3.ZERO, "turn": Vector3(0.05, 0, 0), "lead": Vector3.ZERO, "gun": Vector3(0.3, 0, 0), "free": 0.0}],
		],
	},
	"TROOPER_ABOUT_SHARP": {
		"keys": [
			[0.0, "", {}],
			[0.1, "out", {"hip": Vector3(0, 0.02, 0), "turn": Vector3(-0.08, 0, 0), "gun": Vector3(-1.0, 0.35, 0), "feet": 0.4}],
			[0.26, "both", {"hip": Vector3(0, 0.03, 0), "turn": Vector3(-0.1, 0.35, 0), "lead": Vector3(-0.04, 0.22, 0.08)}],
			[0.4, "in", {"hip": Vector3(0, -0.03, 0), "lead": Vector3.ZERO, "turn": Vector3(0.02, 0, 0)}],
			[0.7, "both", {"feet": 0.0, "hip": Vector3.ZERO, "gun": Vector3(-0.8, 0.3, 0)}],
		],
	},
	"TROOPER_LISTENS": {
		"or": ["TROOPER_LISTENS_NOD", "TROOPER_LISTENS_STILL"],
		"keys": [
			[0.0, "", {}],
			[0.1, "out", {"hip": Vector3(0, 0.02, -0.03), "turn": Vector3(-0.1, 0, 0), "feet": 0.2, "head": Vector3(-0.2, 0, 0)}],
			[0.26, "both", {"turn": Vector3(0.02, 0.15, 0.1), "look": 1.0, "head": Vector3(0.1, 0.0, 0.22), "free": 1.0, "hand": EAR, "gun": Vector3(0.65, 0.1, 0)}],
		],
		"breath": {"head": Vector3(0.05, 0.12, 0)},
	},
	"TROOPER_LISTENS_NOD": {
		"keys": [
			[0.0, "", {}],
			[0.12, "out", {"hip": Vector3(0, -0.06, 0), "turn": Vector3(0.1, 0, 0), "gun": Vector3(0.3, 0, 0), "head": Vector3(0.3, 0, 0)}],
			[0.32, "both", {"hip": Vector3(0, 0, 0), "turn": Vector3(-0.05, -0.4, 0), "look": 1.0, "head": Vector3(-0.25, 0.0, 0), "gun": Vector3(0.75, 0.25, 0), "free": 0.7, "hand": Vector3(0.55, 0.62, 0.12)}],
		],
		"breath": {"head": Vector3(0.05, 0.15, 0)},
	},
	"TROOPER_LISTENS_STILL": {
		"keys": [
			[0.0, "", {}],
			[0.1, "out", {"hip": Vector3(0, 0.03, 0), "feet": 0.4, "turn": Vector3(-0.12, 0, 0), "gun": Vector3(-0.95, 0.35, 0), "head": Vector3(-0.15, 0, 0)}],
			[0.3, "both", {"turn": Vector3(-0.06, 0.1, 0), "look": 1.0, "head": Vector3(-0.1, 0.0, -0.1)}],
		],
		"breath": {"head": Vector3(0, 0.2, 0)},
	},
	"TROOPER_LOOKS": {
		"or": ["TROOPER_LOOKS_BEHIND", "TROOPER_LOOKS_LOW"],
		"keys": [
			[0.0, "", {}],
			[0.3, "both", {"gun": Vector3(0.75, 0.2, 0), "turn": Vector3(0.02, 0.35, 0), "head": Vector3(-0.05, 0.8, 0), "free": 0.8, "hand": Vector3(0.56, 0.66, 0.05)}],
			[0.95, "both", {}],
			[1.35, "both", {"turn": Vector3(0.02, -0.4, 0), "head": Vector3(0, -0.8, 0), "hip": Vector3(-0.04, -0.02, 0)}],
			[2.0, "both", {}],
			[2.4, "both", {"turn": Vector3(0.03, 0, 0), "head": Vector3(0.05, 0.1, 0), "hip": Vector3.ZERO}],
		],
		"breath": {"turn": Vector3(0, 0.2, 0), "head": Vector3(0, 0.5, 0)},
	},
	"TROOPER_LOOKS_BEHIND": {
		"keys": [
			[0.0, "", {}],
			[0.35, "both", {"gun": Vector3(0.6, -0.15, 0), "turn": Vector3(-0.04, -0.85, 0.06), "head": Vector3(-0.05, -0.9, 0), "rear": Vector3(0.1, 0, -0.16), "hip": Vector3(-0.03, -0.04, -0.02)}],
			[1.1, "both", {}],
			[1.5, "both", {"turn": Vector3(0.08, 0.5, 0), "head": Vector3(0, 0.7, 0)}],
			[2.2, "both", {"turn": Vector3(0.05, 0.1, 0), "head": Vector3(0, -0.2, 0)}],
		],
		"breath": {"turn": Vector3(0, 0.3, 0), "head": Vector3(0, -0.5, 0)},
	},
	"TROOPER_LOOKS_LOW": {
		"keys": [
			[0.0, "", {}],
			[0.35, "both", {"hip": Vector3(0, -0.16, 0), "gun": Vector3(0.15, -0.55, 0), "turn": Vector3(0.24, 0.4, 0), "head": Vector3(-0.3, 0.5, 0), "lead": Vector3(0.08, 0, 0.14), "rear": Vector3(0.1, 0, -0.14)}],
			[1.0, "both", {}],
			[1.6, "both", {"turn": Vector3(0.24, -0.45, 0), "head": Vector3(-0.3, -0.5, 0)}],
			[2.3, "both", {"turn": Vector3(0.2, 0, 0), "head": Vector3(-0.3, 0, 0)}],
		],
		"breath": {"turn": Vector3(0, 0.4, 0), "head": Vector3(0, 0.3, 0)},
	},
	"TROOPER_DAZZLED": {
		"or": ["TROOPER_DAZZLED_TURNS", "TROOPER_DAZZLED_BLIND"],
		"keys": [
			[0.0, "", {}],
			[0.1, "out", {"away": 0.08, "lean": 0.24, "shield": 1.0, "gun": Vector3(0.4, 0.1, 0), "head": Vector3(-0.2, 0, 0), "retreat": 0.12}],
			[0.4, "both", {"away": 0.05, "lean": 0.1, "hip": Vector3(0, -0.08, 0), "gun": Vector3(0.7, 0.1, 0), "head": Vector3(0.2, -0.3, 0)}],
		],
		"breath": {"turn": Vector3(0.05, 0.12, 0)},
	},
	"TROOPER_DAZZLED_TURNS": {
		"keys": [
			[0.0, "", {}],
			[0.12, "out", {"away": 0.1, "lean": 0.12, "turn": Vector3(0.1, -0.7, 0.12), "head": Vector3(0.3, -0.7, 0), "shield": 0.85, "gun": Vector3(0.2, 0.3, 0), "retreat": 0.16}],
			[0.5, "both", {"hip": Vector3(0, -0.12, 0), "turn": Vector3(0.3, -0.8, 0.1), "gun": Vector3(0.55, 0.3, 0)}],
		],
		"breath": {"turn": Vector3(0.05, 0.12, 0)},
	},
	"TROOPER_DAZZLED_BLIND": {
		"keys": [
			[0.0, "", {}],
			[0.1, "out", {"lean": 0.3, "away": 0.1, "gun": Vector3(-0.7, 0.5, 0), "head": Vector3(-0.4, 0, 0), "retreat": 0.2, "free": 0.8, "hand": Vector3(0.62, 1.2, 0.2)}],
			[0.42, "both", {"lean": 0.0, "away": 0.0, "hip": Vector3(0, -0.12, 0), "turn": Vector3(0.24, 0.3, 0), "head": Vector3(0.15, 0, 0), "gun": Vector3(0.5, 0.2, 0), "free": 1.0, "hand": Vector3(0.34, 0.98, 0.56)}],
			[1.0, "both", {"turn": Vector3(0.2, -0.4, 0)}],
		],
		"breath": {"turn": Vector3(0.03, 0.4, 0), "hand": Vector3(0.12, 0.08, 0)},
	},
	"TROOPER_STUMBLES": {
		"or": ["TROOPER_STUMBLES_HAND", "TROOPER_STUMBLES_BACK"],
		"keys": [
			[0.0, "", {}],
			[0.14, "out", {"hip": Vector3(0.02, -0.1, 0.14), "turn": Vector3(0.75, 0.2, 0.1), "gun": Vector3(-0.5, 0.4, 0), "free": 1.0, "hand": Vector3(0.6, 1.1, 0.36), "head": Vector3(-0.4, 0, 0), "lead": Vector3(0, 0.12, 0.1)}],
			[0.34, "in", {"hip": Vector3(0.02, -0.26, 0.12), "lead": Vector3(0.06, 0, 0.36), "rear": Vector3(0.04, 0, -0.18), "turn": Vector3(0.65, -0.1, 0)}],
			[0.75, "both", {"hip": Vector3(0, -0.06, 0.02), "lead": Vector3(0.02, 0, 0.12), "rear": Vector3.ZERO, "turn": Vector3(0.2, 0, 0), "gun": Vector3(0.1, 0, 0), "free": 0.0, "head": Vector3.ZERO}],
			[1.05, "both", {"hip": Vector3.ZERO, "lead": Vector3.ZERO, "turn": Vector3(0.04, 0, 0)}],
		],
	},
	"TROOPER_STUMBLES_HAND": {
		"keys": [
			[0.0, "", {}],
			[0.16, "out", {"hip": Vector3(0, -0.16, 0.1), "turn": Vector3(0.8, -0.2, -0.14), "gun": Vector3(-0.9, 0.5, 0), "free": 1.0, "hand": Vector3(0.44, 0.8, 0.5), "rear": Vector3(0.08, 0.1, -0.12)}],
			[0.36, "in", {"hip": Vector3(0, -0.4, 0.1), "turn": Vector3(1.0, 0, 0), "rear": Vector3(0.14, 0, -0.3), "lead": Vector3(0.12, 0, 0.2), "hand": Vector3(0.36, 0.62, 0.42), "head": Vector3(-0.6, 0, 0)}],
			[0.6, "both", {}],
			[1.1, "both", {"hip": Vector3(0, -0.05, 0), "turn": Vector3(0.14, 0, 0), "rear": Vector3.ZERO, "lead": Vector3.ZERO, "gun": Vector3(0.1, 0, 0), "free": 0.0, "head": Vector3.ZERO}],
			[1.35, "both", {"hip": Vector3.ZERO, "turn": Vector3(0.04, 0, 0)}],
		],
	},
	"TROOPER_STUMBLES_BACK": {
		"keys": [
			[0.0, "", {}],
			[0.14, "out", {"hip": Vector3(0, -0.04, -0.14), "turn": Vector3(-0.45, 0.2, 0.1), "gun": Vector3(-1.1, 0.4, 0), "free": 1.0, "hand": Vector3(0.68, 1.15, 0.0), "lead": Vector3(0.04, 0.22, 0.12)}],
			[0.36, "in", {"hip": Vector3(0, -0.16, -0.16), "turn": Vector3(-0.1, 0, 0), "rear": Vector3(0.1, 0, -0.34), "lead": Vector3(0.06, 0, 0.05)}],
			[0.8, "both", {"hip": Vector3(0, -0.04, 0), "turn": Vector3(0.1, 0, 0), "rear": Vector3.ZERO, "lead": Vector3.ZERO, "gun": Vector3(0.1, 0, 0), "free": 0.0}],
			[1.05, "both", {"hip": Vector3.ZERO, "turn": Vector3(0.04, 0, 0)}],
		],
	},
	"TROOPER_STUCK": {
		"or": ["TROOPER_STUCK_HANDS", "TROOPER_STUCK_BACK"],
		"keys": [
			[0.0, "", {}],
			[0.14, "in", {"hip": Vector3(0, -0.12, 0.06), "turn": Vector3(0.4, 0, 0), "gun": Vector3(-0.2, 0.3, 0), "free": 0.8, "hand": Vector3(0.64, 0.9, 0.2), "head": Vector3(0.3, 0, 0)}],
			[0.5, "out", {"hip": Vector3(-0.09, 0.03, -0.04), "turn": Vector3(-0.15, -0.35, 0.2), "lead": Vector3(0, 0.05, 0)}],
			[0.8, "in", {"hip": Vector3(0, -0.08, 0), "turn": Vector3(0.2, 0, 0), "lead": Vector3.ZERO, "gun": Vector3(0.4, 0.1, 0)}],
		],
		"pull": {"every": 1.5, "takes": 0.9, "pose": {"hip": Vector3(-0.08, 0.1, -0.04), "turn": Vector3(-0.34, -0.3, 0.18), "lead": Vector3(0, 0.05, 0), "shake": 0.02}},
	},
	"TROOPER_STUCK_HANDS": {
		"keys": [
			[0.0, "", {}],
			[0.2, "in", {"hip": Vector3(0, -0.14, 0.02), "turn": Vector3(0.3, 0, 0), "gun": Vector3(0.3, 0.2, 0)}],
			[0.55, "both", {"hip": Vector3(0.02, -0.26, 0), "turn": Vector3(0.85, 0.15, 0), "free": 1.0, "hand": Vector3(0.24, 0.62, 0.28), "gun": Vector3(-0.35, 0.4, 0), "lead": Vector3(0.04, 0, 0.1), "head": Vector3(0.1, 0, 0)}],
		],
		"pull": {"every": 1.2, "takes": 0.85, "pose": {"hip": Vector3(-0.03, 0.12, -0.05), "turn": Vector3(-0.2, 0, 0.06), "shake": 0.03}},
	},
	"TROOPER_STUCK_BACK": {
		"keys": [
			[0.0, "", {}],
			[0.16, "out", {"hip": Vector3(0, -0.04, -0.1), "turn": Vector3(-0.35, 0.2, 0), "gun": Vector3(-0.6, 0.3, 0), "free": 0.9, "hand": Vector3(0.66, 1.1, 0.15)}],
			[0.55, "both", {"hip": Vector3(0.03, -0.12, -0.12), "turn": Vector3(-0.12, 0.3, -0.12), "gun": Vector3(0.1, 0.2, 0)}],
		],
		"pull": {"every": 1.7, "takes": 1.0, "pose": {"hip": Vector3(0.06, 0.06, -0.08), "turn": Vector3(-0.25, 0.3, -0.12), "rear": Vector3(0, 0.04, 0), "shake": 0.02}},
	},
	"TROOPER_KNEELS": {
		"or": ["TROOPER_KNEELS_RIFLE", "TROOPER_KNEELS_LOW"],
		"keys": [
			[0.0, "", {}],
			[0.2, "in", {"hip": Vector3(0, -0.38, -0.02), "rear": Vector3(0.12, 0, -0.32), "lead": Vector3(0.1, 0, 0.2), "turn": Vector3(0.35, 0, 0), "gun": Vector3(0.1, -0.6, 0)}],
			[0.4, "out", {"hip": Vector3(0, -0.34, -0.02), "turn": Vector3(0.2, 0.1, 0), "shield": 0.9, "head": Vector3(-0.1, 0.2, 0)}],
		],
		"breath": {"turn": Vector3(0.04, 0.08, 0)},
	},
	"TROOPER_KNEELS_RIFLE": {
		"keys": [
			[0.0, "", {}],
			[0.24, "in", {"hip": Vector3(0, -0.4, 0), "rear": Vector3(0.14, 0, -0.3), "lead": Vector3(0.12, 0, 0.2), "turn": Vector3(0.45, 0.1, 0.08), "gun": Vector3(0.7, -0.6, 0)}],
			[0.45, "out", {"hip": Vector3(0, -0.36, 0), "turn": Vector3(0.38, 0.1, 0.06), "head": Vector3(-0.4, 0.2, 0)}],
		],
		"breath": {"turn": Vector3(0.05, 0, 0), "head": Vector3(0, 0.3, 0)},
	},
	"TROOPER_KNEELS_LOW": {
		"keys": [
			[0.0, "", {}],
			[0.22, "in", {"hip": Vector3(0, -0.42, 0.04), "rear": Vector3(0.16, 0, -0.26), "lead": Vector3(0.18, 0, 0.16), "turn": Vector3(0.8, 0, 0), "free": 1.0, "hand": Vector3(0.4, 0.6, 0.42), "gun": Vector3(-0.5, 0.2, 0), "head": Vector3(-0.3, 0, 0)}],
			[0.45, "both", {}],
		],
		"breath": {"turn": Vector3(0.05, 0.05, 0), "head": Vector3(-0.1, 0.2, 0)},
	},
	"TROOPER_THROWN": {
		"or": ["TROOPER_THROWN_KNEE", "TROOPER_THROWN_ROUND"],
		"keys": [
			[0.0, "", {}],
			[0.07, "out", {"slide": 0.1, "away": 0.14, "lean": 0.52, "retreat": 0.2, "gun": Vector3(-1.2, 0.5, 0), "free": 1.0, "hand": Vector3(0.7, 1.24, 0.15), "head": Vector3(-0.4, 0, 0), "whip": Vector3(-0.8, 0, 0)}],
			[0.2, "both", {"slide": 0.24}],
			[0.42, "in", {"slide": 0.34, "away": 0.04, "lean": 0.05, "retreat": 0.26, "hip": Vector3(0, -0.2, 0), "rear": Vector3(0.12, 0, 0), "turn": Vector3(0.3, 0.2, 0), "gun": Vector3(0.2, 0.2, 0), "free": 0.5, "whip": Vector3.ZERO, "head": Vector3.ZERO}],
			[0.8, "both", {"hip": Vector3(0, -0.12, 0), "turn": Vector3(0.24, 0.1, 0.06), "free": 0.0}],
		],
		"breath": {"turn": Vector3(0.06, 0.06, 0)},
	},
	"TROOPER_THROWN_KNEE": {
		"keys": [
			[0.0, "", {}],
			[0.07, "out", {"slide": 0.1, "away": 0.12, "lean": 0.45, "retreat": 0.2, "gun": Vector3(-0.9, 0.7, 0), "free": 1.0, "hand": Vector3(0.6, 1.3, 0.3), "head": Vector3(-0.3, 0, 0)}],
			[0.2, "both", {"slide": 0.2}],
			[0.42, "in", {"slide": 0.28, "away": 0.0, "lean": 0.0, "retreat": 0.0, "hip": Vector3(0, -0.4, -0.04), "rear": Vector3(0.14, 0, -0.32), "lead": Vector3(0.16, 0, 0.18), "turn": Vector3(0.7, 0, 0), "hand": Vector3(0.42, 0.62, 0.42), "gun": Vector3(-0.3, 0.3, 0)}],
			[0.75, "both", {"hip": Vector3(0, -0.38, -0.04), "turn": Vector3(0.55, 0.1, 0), "head": Vector3(-0.45, 0, 0)}],
		],
		"breath": {"turn": Vector3(0.06, 0.04, 0)},
	},
	"TROOPER_THROWN_ROUND": {
		"keys": [
			[0.0, "", {}],
			[0.08, "out", {"slide": 0.08, "away": 0.1, "lean": 0.3, "turn": Vector3(0, -0.9, 0.2), "gun": Vector3(-0.8, 0.6, 0), "free": 1.0, "hand": Vector3(0.66, 1.0, 0.3), "head": Vector3(0, -0.5, 0), "retreat": 0.16}],
			[0.22, "both", {"slide": 0.2}],
			[0.46, "in", {"slide": 0.3, "away": 0.0, "lean": 0.08, "turn": Vector3(0.4, -0.7, 0.16), "hip": Vector3(0, -0.18, 0), "lead": Vector3(0.1, 0, 0.12), "gun": Vector3(0.4, 0.2, 0), "hand": Vector3(0.12, 0.8, 0.26)}],
			[0.85, "both", {"hip": Vector3(0, -0.14, 0), "turn": Vector3(0.45, -0.4, 0.12)}],
		],
		"breath": {"turn": Vector3(0.06, 0.05, 0)},
	},
	"TROOPER_PUSHES": {
		"or": ["TROOPER_PUSHES_HANDS"],
		"keys": [
			[0.0, "", {}],
			[0.3, "both", {"hip": Vector3(0, -0.16, 0.14), "turn": Vector3(0.5, 0.7, 0.1), "rear": Vector3(0.06, 0, -0.3), "lead": Vector3(0.06, 0, 0.02), "gun": Vector3(-0.5, 0.35, 0), "head": Vector3(-0.2, -0.5, 0)}],
		],
		"pull": {"every": 1.1, "takes": 0.8, "pose": {"hip": Vector3(0, -0.05, 0.1), "turn": Vector3(0.14, 0, 0), "shake": 0.02}},
	},
	"TROOPER_PUSHES_HANDS": {
		"keys": [
			[0.0, "", {}],
			[0.3, "both", {"hip": Vector3(0, -0.12, 0.1), "turn": Vector3(0.45, -0.1, 0), "rear": Vector3(0.08, 0, -0.32), "lead": Vector3(0.06, 0, 0.04), "gun": Vector3(0.5, -0.1, 0), "free": 1.0, "hand": Vector3(0.3, 1.0, 0.62), "head": Vector3(-0.35, 0, 0)}],
		],
		"pull": {"every": 1.2, "takes": 0.8, "pose": {"hip": Vector3(0, -0.04, 0.1), "turn": Vector3(0.16, 0, 0), "shake": 0.02}},
	},
	"TROOPER_BANGS": {
		"keys": [
			[0.0, "", {}],
			[0.24, "both", {"hip": Vector3(0, -0.04, 0.06), "turn": Vector3(0.05, -0.35, 0), "lead": Vector3(0.04, 0, 0.1), "rear": Vector3(0.06, 0, -0.1), "gun": Vector3(0.6, 0.15, 0), "free": 1.0, "hand": Vector3(0.44, 1.46, 0.12)}],
		],
		"pull": {"every": 0.62, "takes": 0.5, "pose": {"turn": Vector3(0.42, 0.5, 0), "hip": Vector3(0, -0.07, 0.05), "hand": Vector3(-0.12, -0.7, 0.42), "head": Vector3(0.2, 0, 0)}},
	},
	# the cars of a JAM shut its way: one beats on the first, one runs into it and pushes, one puts his hands to it
	"TROOPER_JAM": {
		"or": ["TROOPER_JAM_PUSHES", "TROOPER_JAM_HANDS"],
		"keys": [
			[0.0, "", {}],
			[0.12, "out", {"face": 0.6, "slide": 0.05, "hip": Vector3(0, -0.04, -0.12), "turn": Vector3(-0.35, 0, 0), "gun": Vector3(-0.9, 0.4, 0), "shield": 0.6}],
			[0.5, "both", {"face": 0.6, "slide": -0.12, "hip": Vector3(0, -0.04, 0.06), "turn": Vector3(0.05, -0.35, 0), "lead": Vector3(0.04, 0, 0.1), "rear": Vector3(0.06, 0, -0.1), "gun": Vector3(0.6, 0.15, 0), "shield": 0.0, "free": 1.0, "hand": Vector3(0.44, 1.46, 0.12)}],
		],
		"pull": {"every": 0.62, "takes": 0.5, "pose": {"turn": Vector3(0.42, 0.5, 0), "hip": Vector3(0, -0.07, 0.05), "hand": Vector3(-0.12, -0.7, 0.42), "head": Vector3(0.2, 0, 0)}},
	},
	"TROOPER_JAM_PUSHES": {
		"keys": [
			[0.0, "", {}],
			[0.12, "in", {"face": 0.6, "slide": -0.16, "hip": Vector3(0, -0.06, 0.12), "turn": Vector3(0.7, 0.2, 0), "gun": Vector3(-0.7, 0.4, 0), "free": 1.0, "hand": Vector3(0.56, 1.1, 0.42), "head": Vector3(-0.3, 0, 0), "rear": Vector3(0, 0.12, -0.16)}],
			[0.34, "out", {"slide": 0.02, "hip": Vector3(0, -0.02, -0.08), "turn": Vector3(-0.3, 0, 0.1), "rear": Vector3(0.06, 0, -0.2), "hand": Vector3(0.62, 1.16, 0.1)}],
			[0.75, "both", {"slide": -0.12, "hip": Vector3(0, -0.12, 0.14), "turn": Vector3(0.32, 0.4, 0), "rear": Vector3(0.06, 0, -0.3), "lead": Vector3(0.06, 0, 0.02), "gun": Vector3(-0.5, 0.35, 0), "free": 0.0, "head": Vector3(-0.2, -0.5, 0)}],
		],
		"pull": {"every": 1.1, "takes": 0.8, "pose": {"hip": Vector3(0, -0.05, 0.12), "turn": Vector3(0.1, 0, 0), "shake": 0.02}},
	},
	"TROOPER_JAM_HANDS": {
		"keys": [
			[0.0, "", {}],
			[0.16, "out", {"face": 0.6, "slide": 0.04, "hip": Vector3(0, -0.12, -0.08), "turn": Vector3(-0.1, 0.4, 0), "free": 0.8, "hand": Vector3(0.5, 1.2, 0.4)}],
			[0.6, "both", {"face": 1.0, "slide": -0.12, "hip": Vector3(0, -0.12, 0.1), "turn": Vector3(0.45, -0.1, 0), "rear": Vector3(0.08, 0, -0.32), "lead": Vector3(0.06, 0, 0.04), "gun": Vector3(0.5, -0.1, 0), "free": 1.0, "hand": Vector3(0.3, 1.0, 0.62), "head": Vector3(-0.35, 0, 0)}],
		],
		"pull": {"every": 1.2, "takes": 0.8, "pose": {"hip": Vector3(0, -0.04, 0.12), "turn": Vector3(0.18, 0, 0), "shake": 0.02}},
	},
	# it runs its nose into the car, is thrown back on its hind legs, then sets a foreleg on it and shoves
	"SCOUT_JAM": {
		"keys": [
			[0.0, "", {}],
			[0.1, "in", {"face": 0.8, "slide": -0.12, "hip": Vector3(0, -0.06, 0.14), "turn": Vector3(0.16, 0, 0), "whip": Vector3(0.8, 0, 0)}],
			[0.3, "out", {"slide": 0.1, "hip": Vector3(0, 0.1, -0.16), "turn": Vector3(-0.3, 0, 0.08), "fore": Vector3(0.04, 0.3, 0.1), "whip": Vector3(-0.6, 0, 0)}],
			[0.55, "in", {"slide": 0.04, "hip": Vector3(0, -0.06, 0.02), "turn": Vector3(0.06, 0, 0), "fore": Vector3.ZERO, "lead": Vector3(-0.08, 0.3, 0.2), "whip": Vector3.ZERO}],
		],
		"pull": {"every": 0.95, "takes": 0.7, "pose": {"hip": Vector3(0, 0.02, 0.16), "lead": Vector3(0, 0.08, 0.1), "turn": Vector3(0.1, 0, 0), "shake": 0.02}},
	},
	"TROOPER_WATCHES": {
		"or": ["TROOPER_WATCHES_EASY", "TROOPER_WATCHES_KNEE", "TROOPER_WATCHES_AIMS"],
		"keys": [[0.0, "", {}], [0.5, "both", {"gun": Vector3(-0.7, 0.3, 0), "turn": Vector3(-0.03, 0.15, 0), "head": Vector3(0, 0.3, 0)}]],
		"breath": {"head": Vector3(0, 0.5, 0), "turn": Vector3(0, 0.1, 0)},
	},
	"TROOPER_WATCHES_EASY": {
		"keys": [[0.0, "", {}], [0.5, "both", {"gun": Vector3(0.7, 0.2, 0), "turn": Vector3(0, -0.2, 0.05), "hip": Vector3(-0.05, -0.02, 0), "free": 0.9, "hand": Vector3(0.5, 0.64, 0.1), "head": Vector3(0, -0.3, 0)}]],
		"breath": {"head": Vector3(0, 0.6, 0), "turn": Vector3(0, 0.15, 0)},
	},
	"TROOPER_WATCHES_KNEE": {
		"keys": [[0.0, "", {}], [0.5, "both", {"hip": Vector3(0, -0.36, -0.02), "rear": Vector3(0.1, 0, -0.3), "lead": Vector3(0.1, 0, 0.18), "turn": Vector3(0.12, 0.1, 0), "gun": Vector3(-0.25, -0.5, 0), "head": Vector3(-0.1, 0, 0)}]],
		"breath": {"turn": Vector3(0, 0.3, 0), "head": Vector3(0, 0.2, 0)},
	},
	"TROOPER_WATCHES_AIMS": {
		"keys": [[0.0, "", {}], [0.5, "both", {"hip": Vector3(0, -0.08, 0), "gun": Vector3(-0.42, -0.62, 0), "turn": Vector3(0.14, 0.2, 0), "lead": Vector3(0.04, 0, 0.14), "rear": Vector3(0.08, 0, -0.14)}]],
		"breath": {"turn": Vector3(0, 0.45, 0)},
	},
	"TROOPER_CARRIES": {
		"or": ["TROOPER_CARRIES_HIGH", "TROOPER_CARRIES_LOW", "TROOPER_CARRIES_READY"],
		"keys": [[0.0, "", {}], [0.4, "both", {"turn": Vector3(0.05, 0, 0)}]],
		"breath": {"head": Vector3(0, 0.3, 0)},
	},
	"TROOPER_CARRIES_HIGH": {
		"keys": [[0.0, "", {}], [0.4, "both", {"gun": Vector3(-0.95, 0.35, 0), "turn": Vector3(0.0, 0.08, 0)}]],
		"breath": {"head": Vector3(0, 0.4, 0)},
	},
	"TROOPER_CARRIES_LOW": {
		"keys": [[0.0, "", {}], [0.4, "both", {"gun": Vector3(0.75, 0.1, 0), "turn": Vector3(0.1, 0, 0), "free": 1.0, "hand": Vector3(0.5, 0.7, 0.16)}]],
		"breath": {"head": Vector3(0, 0.4, 0), "hand": Vector3(0, 0.03, 0.12)},
	},
	"TROOPER_CARRIES_READY": {
		"keys": [[0.0, "", {}], [0.4, "both", {"hip": Vector3(0, -0.05, 0), "gun": Vector3(-0.3, -0.6, 0), "turn": Vector3(0.22, 0, 0), "head": Vector3(-0.15, 0, 0)}]],
		"breath": {"turn": Vector3(0, 0.2, 0)},
	},
}

class_name RaidBoardActsHold
extends RefCounted
## The acts of the traps that hold (FOAM, CAR FIRE and the fire that runs along the foam), of any other hold, and how a machine stops and goes on:
## docs/storyboards/raid/flashover.md. Written for a machine whose lead foot is on its left (+x); one that leads with the other mirrors them
## (RaidBoardFigures). Heavy machines in trouble: weight first, never quick little moves.
## Seconds count from the moment it struck this one. What each word of a pose means: RaidBoardRig. How an act is built: RaidBoardActs.

const ACTS := {
	# The scout's hull stays level: its legs do the acting. Two poses are held long enough to be read: BRACED (legs wide, low) and COLLAPSED (flat
	# on the street, legs folded out).
	# it brakes, one leg comes down on what lies there, it stops and looks at it
	"SCOUT_STOP": {
		"keys": [
			[0.0, "", {}],
			[0.12, "out", {"hip": Vector3(0, 0.0, 0.06), "turn": Vector3(0.1, 0, 0), "lead": Vector3(0.0, 0.2, 0.12)}],
			[0.26, "in", {"hip": Vector3(0.02, -0.07, 0.06), "turn": Vector3(0.14, 0, -0.05), "lead": Vector3(-0.1, 0, 0.1)}],
			[0.38, "out", {"hip": Vector3(0.01, -0.02, 0.0), "turn": Vector3(0.0, 0, 0)}],
			[0.6, "both", {"hip": Vector3(0.01, -0.05, 0.04), "turn": Vector3(0.12, 0, 0), "head": Vector3(0.4, 0.3, 0)}],
		],
	},
	# startled up; BRACED; it heaves back off the leg that is stuck, lifts another and sets it down further off, heaves again with less, gives up
	"SCOUT_FOAM": {
		"heaves": [0.4, 1.2],
		"keys": [
			[0.0, "", {}],
			[0.1, "out", {"hip": Vector3(0, 0.1, -0.03), "turn": Vector3(-0.1, 0, 0), "lead": Vector3(-0.1, 0, 0.1), "head": Vector3(0.2, 0.3, 0), "whip": Vector3(-0.6, 0, 0)}],
			[0.24, "in", {"hip": Vector3(0, -0.08, 0), "feet": -0.12, "turn": Vector3.ZERO, "whip": Vector3(0.3, 0, 0)}],
			[0.34, "both", {}],
			[0.54, "out", {"away": 0.2, "lean": 0.16, "hip": Vector3(0, -0.02, 0), "shake": 0.03, "whip": Vector3.ZERO}],
			[0.86, "both", {"away": 0.22, "lean": 0.18}],
			[0.96, "in", {"away": 0.02, "lean": 0.0, "hip": Vector3(0, -0.09, 0), "shake": 0.0, "rear": Vector3(0.0, 0.2, -0.02)}],
			[1.1, "in", {"rear": Vector3(0.05, 0, -0.1), "whip": Vector3(0.4, 0, 0)}],
			[1.34, "out", {"away": 0.17, "lean": 0.13, "hip": Vector3(0, -0.03, 0), "shake": 0.03, "whip": Vector3.ZERO}],
			[1.58, "both", {"away": 0.18}],
			[1.7, "in", {"away": 0.0, "lean": 0.0, "hip": Vector3(0, -0.13, 0), "shake": 0.0, "head": Vector3(0.4, 0.2, 0)}],
			[1.95, "both", {"hip": Vector3(0, -0.1, 0), "turn": Vector3(0.0, -0.16, 0), "head": Vector3(0, -0.6, 0)}],
			[2.25, "both", {}],
			[2.6, "both", {"turn": Vector3(0.0, 0.16, 0), "head": Vector3(0, 0.6, 0)}],
			[3.0, "both", {"turn": Vector3(0.05, 0, 0), "head": Vector3(0.3, 0.2, 0)}],
		],
		"pull": {"every": 2.2, "takes": 1.1, "pose": {"away": 0.15, "lean": 0.12, "hip": Vector3(0, 0.05, 0), "shake": 0.02, "others": Vector3(0, 0.0, -0.04)}},
		"breath": {"hip": Vector3(0, 0.01, 0), "head": Vector3(0, 0.2, 0)},
	},
	# it sees the fire light, sets its legs wide (BRACED) and strains the other way; is thrown back, feet and all; gets up on its legs, and the one in
	# front gives way under it, twice; it hangs on that side (COLLAPSED) and heaves itself half up, again and again, for as long as it burns
	"SCOUT_FIRE": {
		"settles": 0.48,
		"keys": [
			[-1.0, "", {}],
			[-0.88, "out", {"look": 1.0, "head": Vector3(-0.2, 0, 0), "hip": Vector3(0, 0.05, 0), "lead": Vector3(-0.1, 0, 0.1), "others": Vector3(0, 0.12, 0)}],
			[-0.74, "in", {"hip": Vector3(0, -0.09, 0), "feet": -0.2, "others": Vector3(0.05, 0, -0.04)}],
			[-0.5, "both", {"away": 0.06}],
			[-0.3, "out", {"away": 0.18, "lean": 0.12, "shake": 0.03}],
			[0.0, "both", {"away": 0.21, "lean": 0.16}],
			[0.07, "out", {"slide": 0.06, "away": 0.1, "lean": 0.3, "hip": Vector3(0, -0.16, 0), "feet": 0.3, "lead": Vector3(-0.1, 0.12, -0.05), "rear": Vector3(-0.1, 0.05, 0.05), "others": Vector3(-0.08, 0.08, 0), "shake": 0.0, "look": 0.3, "head": Vector3(0.5, 0, 0), "whip": Vector3(-0.8, 0, 0)}],
			[0.24, "both", {"slide": 0.12, "hip": Vector3(0, -0.22, 0), "shake": 0.04}],
			[0.36, "in", {"away": 0.02, "lean": 0.0, "hip": Vector3(0, -0.24, 0), "feet": -0.1, "lead": Vector3(0.0, 0, 0.0), "rear": Vector3(-0.05, 0, 0.12), "others": Vector3.ZERO, "look": 0.0, "whip": Vector3(0.5, 0, 0)}],
			[0.48, "out", {"hip": Vector3(0, -0.2, 0), "whip": Vector3.ZERO, "shake": 0.05}],
			[0.68, "out", {"hip": Vector3(-0.08, 0.16, -0.04), "feet": 0.05, "turn": Vector3(-0.08, 0, 0.14), "head": Vector3(-0.4, 0, 0), "shake": 0.07}],
			[0.84, "in", {"hip": Vector3(0.24, -0.2, 0.08), "turn": Vector3(0.1, 0.16, -0.4), "lead": Vector3(0.42, 0, 0.2), "rear": Vector3(0.0, 0.42, 0.12), "head": Vector3(0.4, 0, 0), "shake": 0.0, "whip": Vector3(0.7, 0, 0)}],
			[0.98, "in", {"hip": Vector3(0.23, -0.15, 0.08), "rear": Vector3(-0.1, 0, 0.12), "whip": Vector3.ZERO}],
			[1.06, "both", {}],
			[1.28, "out", {"hip": Vector3(-0.06, 0.06, -0.05), "turn": Vector3(-0.05, -0.16, -0.04), "lead": Vector3(0.2, 0.3, 0.2), "head": Vector3(-0.4, 0.3, 0), "shake": 0.05}],
			[1.4, "both", {"hip": Vector3(-0.07, 0.07, -0.05)}],
			[1.56, "in", {"hip": Vector3(0.2, -0.21, 0.05), "turn": Vector3(0.05, 0.08, -0.34), "lead": Vector3(0.42, 0, 0.2), "head": Vector3(0.45, 0, 0), "shake": 0.0}],
			[1.68, "out", {"hip": Vector3(0.19, -0.17, 0.05)}],
		],
		"pull": {"every": 1.25, "takes": 1.0, "pose": {"hip": Vector3(-0.22, 0.24, -0.06), "away": 0.05, "rear": Vector3(0, 0.3, 0.05), "shake": 0.04, "head": Vector3(-0.7, 0.3, 0), "turn": Vector3(-0.06, -0.2, 0.32)}},
		"breath": {"hip": Vector3(0, 0.008, 0)},
	},
	# both feet in it: he sinks, wrenches one knee up, then the other, and stands bowed
	"TROOPER_FOAM": {
		"heaves": [0.3, 0.9],
		"late": 0.25,
		"keys": [
			[0.0, "", {}],
			[0.1, "out", {"hip": Vector3(0, 0.02, -0.03), "turn": Vector3(-0.2, 0, 0), "gun": Vector3(-0.3, 0, 0), "shield": 0.5, "whip": Vector3(-0.4, 0, 0)}],
			[0.26, "in", {"hip": Vector3(0, -0.09, 0), "turn": Vector3(0.22, 0, 0), "gun": Vector3(0.2, 0, 0), "shield": 0.0, "head": Vector3(0.35, 0, 0), "whip": Vector3.ZERO}],
			[0.52, "out", {"hip": Vector3(-0.08, 0.02, -0.05), "turn": Vector3(-0.12, -0.3, 0.16), "lead": Vector3(0, 0.05, 0), "gun": Vector3(-0.2, -0.3, 0)}],
			[0.72, "both", {"hip": Vector3(-0.09, 0.02, -0.06)}],
			[0.84, "in", {"hip": Vector3(0.0, -0.09, 0), "turn": Vector3(0.2, 0.1, 0), "lead": Vector3.ZERO, "gun": Vector3(0.25, 0, 0)}],
			[1.15, "out", {"hip": Vector3(0.06, -0.01, -0.03), "turn": Vector3(-0.05, 0.25, -0.12), "rear": Vector3(0, 0.03, 0)}],
			[1.4, "in", {"hip": Vector3(0, -0.08, 0), "turn": Vector3(0.16, 0, 0), "rear": Vector3.ZERO}],
			[1.8, "both", {"hip": Vector3(0, -0.06, 0), "turn": Vector3(0.12, 0, 0.03), "head": Vector3(0.25, 0.3, 0), "gun": Vector3(0.2, 0, 0)}],
		],
		"pull": {"every": 2.6, "takes": 1.0, "pose": {"hip": Vector3(-0.04, 0.05, -0.02), "turn": Vector3(-0.14, -0.18, 0.1), "head": Vector3(-0.1, -0.4, 0)}},
		"breath": {"turn": Vector3(0.02, 0, 0), "head": Vector3(0, 0.15, 0)},
	},
	# no two do the same (or: who is next takes the next one). One shields: he turns into it, feet wide, the free arm before his face, and stands
	"TROOPER_FIRE": {
		"settles": 0.45,
		"or": ["TROOPER_FIRE_BACK", "TROOPER_FIRE_KNEE"],
		"steps": 0.2,
		"vary": {"turn": Vector3(0.05, 0.14, 0.04), "head": Vector3(0.05, -0.1, 0)},
		"keys": [
			[-0.8, "", {}],
			[-0.62, "out", {"look": 1.0, "turn": Vector3(-0.08, 0, 0)}],
			[-0.12, "out", {"shield": 1.0, "face": 0.12, "gun": Vector3(0.3, 0.2, 0), "look": 0.6}],
			[0.08, "out", {"lean": 0.2, "hip": Vector3(0, -0.02, -0.04), "rear": Vector3(0.08, 0.06, -0.08), "whip": Vector3(-0.5, 0, 0)}],
			[0.26, "in", {"lean": -0.12, "hip": Vector3(0, -0.1, 0.0), "rear": Vector3(0.14, 0, -0.16), "lead": Vector3(0.08, 0, 0.06), "whip": Vector3(0.3, 0, 0)}],
			[0.45, "out", {"lean": -0.05, "hip": Vector3(0, -0.06, 0.0), "whip": Vector3.ZERO}],
			[1.2, "both", {"hip": Vector3(0, -0.085, 0), "turn": Vector3(0.14, 0, 0), "head": Vector3(0.2, 0, 0)}],
		],
		"pull": {"every": 0.7, "takes": 0.42, "pose": {"hip": Vector3(0, 0.03, 0.02), "turn": Vector3(-0.1, 0.22, 0.08), "shield": -0.75, "head": Vector3(-0.2, 0.3, 0), "shake": 0.03}},
		"breath": {"turn": Vector3(0.03, 0, 0.02), "shield": 0.04},
	},
	# one stumbles: driven back a long step, he overbalances, gets the other foot behind him, pitches forward over it and catches himself, bent low
	"TROOPER_FIRE_BACK": {
		"settles": 1.12,
		"steps": 0.2,
		"vary": {"turn": Vector3(0.05, 0.14, 0.04), "head": Vector3(0.05, -0.1, 0)},
		"keys": [
			[-0.8, "", {}],
			[-0.62, "out", {"look": 1.0, "turn": Vector3(-0.08, 0, 0)}],
			[-0.15, "both", {"gun": Vector3(0.1, 0, 0)}],
			[0.08, "out", {"lean": 0.42, "away": 0.1, "gun": Vector3(-0.35, -0.55, 0), "head": Vector3(-0.2, 0, 0), "whip": Vector3(-0.7, 0, 0)}],
			[0.2, "out", {"rear": Vector3(0.06, 0.14, -0.16), "slide": 0.08}],
			[0.36, "in", {"rear": Vector3(0.1, 0, -0.3), "slide": 0.16, "hip": Vector3(0, -0.09, -0.14), "lean": 0.34, "whip": Vector3(0.4, 0, 0)}],
			[0.52, "out", {"lean": 0.5, "hip": Vector3(0.05, -0.03, -0.22), "lead": Vector3(0.05, 0.2, -0.12), "shield": 0.7, "gun": Vector3(-0.5, -0.7, 0), "slide": 0.2}],
			[0.7, "in", {"lean": 0.3, "hip": Vector3(0.04, -0.14, -0.26), "lead": Vector3(0.14, 0, -0.42), "slide": 0.26, "whip": Vector3(-0.4, 0, 0)}],
			[0.92, "in", {"lean": -0.1, "hip": Vector3(0, -0.2, -0.2), "turn": Vector3(0.5, 0.15, 0), "shield": 0.0, "gun": Vector3(0.5, 0, 0), "head": Vector3(0.4, 0, 0), "look": 0.0, "whip": Vector3(0.6, 0, 0)}],
			[1.12, "out", {"hip": Vector3(0, -0.14, -0.24), "turn": Vector3(0.5, 0.1, 0.1), "whip": Vector3.ZERO}],
			[1.5, "both", {"hip": Vector3(0, -0.18, -0.22), "turn": Vector3(0.62, 0.05, 0.12), "lean": 0.0, "head": Vector3(0.1, 0, 0), "shake": 0.03}],
		],
		"pull": {"every": 2.0, "takes": 1.2, "pose": {"hip": Vector3(0, 0.08, 0.03), "turn": Vector3(-0.3, -0.1, 0), "head": Vector3(-0.2, 0.3, 0)}},
		"breath": {"turn": Vector3(0.03, 0, 0.02)},
	},
	# one goes down hard on a knee, holds on to the rifle, and keeps his back straight behind the arm he holds up
	"TROOPER_FIRE_KNEE": {
		"settles": 0.58,
		"slams": 0.46,
		"steps": 0.2,
		"vary": {"turn": Vector3(0.05, 0.14, 0.04), "head": Vector3(0.05, -0.1, 0)},
		"keys": [
			[-0.8, "", {}],
			[-0.62, "out", {"look": 1.0, "turn": Vector3(-0.08, 0, 0)}],
			[-0.1, "both", {"lean": 0.05, "gun": Vector3(0.2, 0, 0)}],
			[0.1, "out", {"lean": 0.22, "head": Vector3(0.1, 0, 0), "whip": Vector3(-0.5, 0, 0)}],
			[0.24, "both", {"rear": Vector3(0.1, 0.05, -0.3), "hip": Vector3(0, -0.08, -0.06)}],
			[0.46, "in", {"hip": Vector3(0, -0.36, -0.08), "rear": Vector3(0.1, 0.0, -0.43), "lead": Vector3(0.1, 0, 0.1), "lean": 0.0, "turn": Vector3(0.24, 0, 0), "head": Vector3(0.3, 0, 0), "gun": Vector3(0.45, 0.1, 0), "whip": Vector3(0.4, 0, 0)}],
			[0.58, "out", {"hip": Vector3(0, -0.3, -0.08), "turn": Vector3(0.12, 0, 0), "whip": Vector3.ZERO}],
			[1.1, "both", {"hip": Vector3(0, -0.42, -0.08), "turn": Vector3(-0.12, -0.25, -0.16), "head": Vector3(-0.1, 0.3, 0), "shield": 0.9, "shake": 0.03}],
		],
		"pull": {"every": 2.3, "takes": 1.3, "pose": {"hip": Vector3(0, 0.1, 0.02), "turn": Vector3(-0.15, 0.1, 0), "head": Vector3(-0.45, 0.2, 0)}},
		"breath": {"turn": Vector3(0.03, 0, 0.02)},
	},
	# its nose dives, the back wheel spins and slews about; it ends leant over
	"BIKE_FOAM": {
		"keys": [
			[0.0, "", {}],
			[0.12, "out", {"whole": Vector3(0.24, 0.0, 0), "hip": Vector3(0, -0.02, 0.04), "whip": Vector3(0.6, 0, 0)}],
			[0.28, "in", {"whole": Vector3(-0.02, 0, 0.06), "whip": Vector3(-0.2, 0, 0)}],
			[0.5, "out", {"whole": Vector3(-0.1, 0.3, 0.2), "spin": 26.0, "whip": Vector3.ZERO}],
			[0.8, "both", {"whole": Vector3(-0.06, -0.26, -0.12), "spin": 22.0}],
			[1.1, "both", {"whole": Vector3(-0.05, 0.18, 0.2), "spin": 12.0}],
			[1.5, "in", {"whole": Vector3(0, 0.1, 0.5), "spin": 0.0}],
			[1.7, "both", {"whole": Vector3(0, 0.1, 0.44)}],
		],
		"pull": {"every": 2.4, "takes": 0.9, "pose": {"whole": Vector3(-0.05, -0.16, -0.12), "spin": 18.0}},
		"breath": {"whole": Vector3(0, 0, 0.012)},
	},
	# it is stood on its back wheel, slammed down, and goes over on its side, the wheel still turning
	"BIKE_FIRE": {
		"settles": 0.82,
		"keys": [
			[-0.7, "", {}],
			[-0.5, "out", {"whole": Vector3(-0.05, 0.16, 0.1), "spin": 24.0}],
			[0.0, "both", {"whole": Vector3(-0.08, -0.2, 0.16), "spin": 30.0}],
			[0.14, "out", {"whole": Vector3(-0.62, -0.1, 0.2), "away": 0.08, "spin": 30.0, "whip": Vector3(-0.8, 0, 0)}],
			[0.38, "in", {"whole": Vector3(0.05, 0.1, 0.4), "whip": Vector3(0.4, 0, 0)}],
			[0.7, "in", {"whole": Vector3(0, 0.25, 1.0), "spin": 14.0, "whip": Vector3.ZERO}],
			[0.82, "out", {"whole": Vector3(0, 0.25, 0.9)}],
			[1.4, "both", {"whole": Vector3(0, 0.22, 0.98), "spin": 0.0}],
		],
		"pull": {"every": 2.5, "takes": 1.2, "pose": {"whole": Vector3(0, 0.08, -0.14), "spin": 12.0}},
	},
	# heavy: it runs its plough into it, rocks back and forth on its springs, and sits down on one side
	"TRUCK_FOAM": {
		"keys": [
			[0.0, "", {}],
			[0.16, "out", {"turn": Vector3(0.12, 0, 0), "hip": Vector3(0, -0.03, 0.06), "gun": Vector3(0.1, 0, 0), "whip": Vector3(0.5, 0, 0)}],
			[0.4, "both", {"turn": Vector3(-0.05, 0, 0), "hip": Vector3.ZERO, "whip": Vector3(-0.2, 0, 0)}],
			[0.7, "out", {"turn": Vector3(-0.1, 0, 0.05), "hip": Vector3(0, 0.01, -0.06), "spin": -16.0, "whip": Vector3.ZERO}],
			[0.95, "in", {"turn": Vector3(0.05, 0, 0.02), "hip": Vector3(0, 0, 0.03), "spin": 0.0}],
			[1.3, "out", {"turn": Vector3(0.07, 0, -0.05), "hip": Vector3(0, 0, 0.05), "spin": 13.0}],
			[1.7, "both", {"turn": Vector3(0.03, 0, 0.06), "hip": Vector3(0, -0.035, 0), "spin": 0.0, "gun": Vector3(0.12, 0, 0)}],
		],
		"pull": {"every": 3.0, "takes": 1.2, "pose": {"turn": Vector3(-0.07, 0, -0.03), "hip": Vector3(0, 0.015, -0.05), "spin": -12.0}},
		"breath": {"turn": Vector3(0, 0, 0.006)},
	},
	# the blow lifts one side of it on its springs; it falls back, twice, and sits low
	"TRUCK_FIRE": {
		"settles": 0.85,
		"keys": [
			[-0.7, "", {}],
			[-0.35, "out", {"turn": Vector3(-0.07, 0, 0), "away": 0.05, "spin": -14.0}],
			[0.0, "both", {"spin": -10.0}],
			[0.14, "out", {"tip": 0.24, "lean": 0.12, "away": 0.06, "hip": Vector3(0, 0.05, 0), "spin": 0.0, "whip": Vector3(-0.8, 0, 0)}],
			[0.42, "in", {"tip": -0.02, "lean": -0.12, "hip": Vector3(0, -0.06, 0), "whip": Vector3(0.5, 0, 0)}],
			[0.62, "out", {"tip": 0.03, "lean": 0.06, "hip": Vector3(0, 0.0, 0), "whip": Vector3.ZERO}],
			[0.85, "in", {"tip": 0.0, "lean": 0.0, "turn": Vector3(0.05, 0, 0), "hip": Vector3(0, -0.05, 0)}],
			[1.4, "both", {"turn": Vector3(0.04, 0, 0.07), "hip": Vector3(0, -0.045, 0), "away": 0.0, "gun": Vector3(0.16, 0, 0)}],
		],
		"pull": {"every": 2.9, "takes": 1.3, "pose": {"turn": Vector3(-0.07, 0, -0.04), "hip": Vector3(0, 0.03, -0.03), "spin": -12.0}},
		"breath": {"turn": Vector3(0.006, 0, 0)},
	},
	# it pulls one leg after another, its body level all the while, and settles
	"COMMANDER_FOAM": {
		"heaves": [0.45, 1.1],
		"keys": [
			[0.0, "", {}],
			[0.14, "out", {"hip": Vector3(0, 0.05, -0.03), "turn": Vector3(-0.06, 0, 0), "head": Vector3(0.3, 0, 0), "whip": Vector3(-0.4, 0, 0)}],
			[0.34, "in", {"hip": Vector3(0, -0.12, 0), "turn": Vector3.ZERO, "whip": Vector3.ZERO}],
			[0.7, "out", {"hip": Vector3(-0.12, 0.03, -0.1), "turn": Vector3(-0.05, 0, 0.08), "lead": Vector3(-0.03, 0.07, -0.03), "head": Vector3(0.35, 0.4, 0)}],
			[0.95, "in", {"hip": Vector3(0, -0.1, 0), "turn": Vector3.ZERO, "lead": Vector3.ZERO}],
			[1.35, "out", {"hip": Vector3(0.08, 0.0, 0.08), "turn": Vector3(0.03, 0, -0.05), "rear": Vector3(-0.02, 0.05, 0.02), "head": Vector3(0.1, -0.5, 0)}],
			[1.65, "in", {"hip": Vector3(0, -0.12, 0), "turn": Vector3.ZERO, "rear": Vector3.ZERO}],
			[2.1, "both", {"hip": Vector3(0, -0.1, 0), "head": Vector3(0.05, 0.2, 0)}],
		],
		"pull": {"every": 3.0, "takes": 1.3, "pose": {"hip": Vector3(-0.07, 0.07, -0.05), "turn": Vector3(-0.03, 0, 0.05), "head": Vector3(0, -0.5, 0)}},
		"breath": {"hip": Vector3(0, 0.008, 0)},
	},
	# it rears, one leg up before its head, is pushed back over its hind legs, comes down and stays down
	"COMMANDER_FIRE": {
		"settles": 0.58,
		"keys": [
			[-0.9, "", {}],
			[-0.7, "out", {"look": 1.0, "hip": Vector3(0, 0.04, 0)}],
			[-0.3, "both", {"away": 0.1, "lean": 0.1, "lead": Vector3(-0.1, 0.4, 0.05), "hip": Vector3(0, 0.0, 0)}],
			[0.0, "both", {"away": 0.14, "lean": 0.14, "lead": Vector3(-0.2, 0.62, 0.05)}],
			[0.14, "out", {"away": 0.26, "lean": 0.34, "hip": Vector3(0, 0.06, 0), "look": 0.4, "whip": Vector3(-0.7, 0, 0)}],
			[0.42, "in", {"away": 0.22, "lean": 0.04, "hip": Vector3(0, -0.24, 0), "lead": Vector3(-0.05, 0, -0.05), "whip": Vector3(0.4, 0, 0), "head": Vector3(0.4, 0, 0)}],
			[0.58, "out", {"hip": Vector3(0, -0.15, 0), "whip": Vector3.ZERO, "shake": 0.015}],
			[1.0, "both", {"hip": Vector3(0, -0.25, 0), "feet": 0.18, "turn": Vector3(0.06, 0, 0.05), "look": -0.2, "shake": 0.02}],
			[1.8, "both", {"away": 0.1, "shake": 0.0}],
		],
		"pull": {"every": 2.8, "takes": 1.5, "pose": {"hip": Vector3(0, 0.09, 0), "turn": Vector3(-0.05, 0, -0.04), "head": Vector3(-0.3, 0.3, 0)}},
		"breath": {"hip": Vector3(0, 0.006, 0)},
	},
	# any other hold: it is stopped short, pulls once, waits
	"HELD": {
		"late": 0.2,
		"keys": [
			[0.0, "", {}],
			[0.18, "out", {"hip": Vector3(0, -0.05, 0.05), "turn": Vector3(0.12, 0, 0)}],
			[0.5, "out", {"hip": Vector3(-0.02, 0.0, -0.08), "turn": Vector3(-0.1, 0, 0.06)}],
			[0.8, "in", {"hip": Vector3(0, -0.05, 0.01), "turn": Vector3(0.06, 0, 0)}],
			[1.1, "both", {"hip": Vector3(0, -0.04, 0), "turn": Vector3(0.04, 0, 0)}],
		],
		"pull": {"every": 2.7, "takes": 1.0, "pose": {"hip": Vector3(-0.02, 0.035, -0.05), "turn": Vector3(-0.1, 0.06, 0.04), "head": Vector3(0, 0.5, 0)}},
		"breath": {"hip": Vector3(0, 0.006, 0)},
	},
	# what held it lets go: one jerk, and it stands
	"FREE": {
		"keys": [
			[0.0, "", {}],
			[0.16, "out", {"hip": Vector3(0, 0.05, -0.05), "turn": Vector3(-0.12, 0, 0.05)}],
			[0.4, "both", {"hip": Vector3(0, -0.02, 0), "turn": Vector3(0.04, 0, 0)}],
			[0.65, "both", {"hip": Vector3.ZERO, "turn": Vector3.ZERO}],
		],
	},
	# it goes on
	"GO": {"keys": [[0.0, "", {}], [0.18, "both", {}]]},
}

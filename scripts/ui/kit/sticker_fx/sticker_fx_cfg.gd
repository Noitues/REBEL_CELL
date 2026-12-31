class_name StickerFxCfg
extends RefCounted
## STFX1 (art NF43): the one recipe every sticker wears, read from `content/config/sticker_fx.json` (the art kit's file, verbatim:
## nothing here restates a number). Read-only; the sections are the json's own ("peel", "lift", "slam", "dissolve").

const PATH := "res://content/config/sticker_fx.json"
## The shard hash channels of the json ("dissolve.channels").
const CH_JX := 0
const CH_JY := 1
const CH_DIAG := 2
const CH_DELAY := 3
const CH_SPEED := 4
const CH_DIR := 5
const CH_SPIN := 6
const CH_FADE := 7

static var _cache: Dictionary = {}


## The whole parsed json (cached).
static func data() -> Dictionary:
	if _cache.is_empty():
		var txt: String = FileAccess.get_file_as_string(PATH)
		var parsed: Variant = JSON.parse_string(txt)
		_cache = parsed as Dictionary if parsed is Dictionary else {}
	return _cache


## One section of the json ("peel", "lift", "slam", "dissolve", "reduce_motion").
static func section(name: String) -> Dictionary:
	return data().get(name, {}) as Dictionary


## STFX5: the peel's fold depth as a share of the body's shorter side `short` (px): fold = max(recipe fold, min(min_fold_px, 0.30 x short)),
## so a small sticker (SKIP GUIDE, an implant chip) still reads. `short` <= 0: the recipe share alone.
static func fold_share(short: float) -> float:
	var p: Dictionary = section("peel")
	var share: float = float(p.get("depth_share", 0.24))
	if short <= 0.0:
		return share
	var fold: float = maxf(share * short, minf(float(p.get("min_fold_px", 0.0)), float(p.get("min_fold_cap", 0.30)) * short))
	return fold / short


## The kit's shard hash: h(i, k) = fract(sin(i * 12.9898 + k * 78.233) * 43758.5453). Same as the shader and the python reference.
static func hash_ik(i: int, k: int) -> float:
	var v: float = sin(float(i) * 12.9898 + float(k) * 78.233) * 43758.5453
	return v - floorf(v)


## Eases of the json by name (t in 0..1).
static func ease_by(name: String, t: float, overshoot: float = 1.4) -> float:
	var x: float = clampf(t, 0.0, 1.0)
	match name:
		"out_cubic":
			return 1.0 - pow(1.0 - x, 3.0)
		"in_out_quad":
			return 2.0 * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 2.0) / 2.0
		"out_back":
			var c3: float = overshoot + 1.0
			return 1.0 + c3 * pow(x - 1.0, 3.0) + overshoot * pow(x - 1.0, 2.0)
		"in_quad":
			return x * x
		"out_quad":
			return 1.0 - (1.0 - x) * (1.0 - x)
	return x

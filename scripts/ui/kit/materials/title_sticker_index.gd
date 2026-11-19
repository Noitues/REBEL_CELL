class_name TitleStickerIndex
extends Resource
## A-202 title option A: the index of the baked title plan stickers (BREACH, SIMULATE with its burst frames, OVERTHROW
## with the fist), written by tools/art/title_sticker_baker.tscn next to the images. Per word: {rest: the image at rest
## (SIMULATE: its calm frame), bursts: the burst frames (same size and die-cut as rest; empty for the others),
## lettering_px: the lettering size in the image (StickerArt's convention: show it at px / lettering_px), seed}.
## The images are named as VerbSticker loads them (`<key>.png`, `<key>_burst_N.png`, TITLE1's b_title_look `verb_art`),
## with their own drop shadow, as the concept art they replace.
## Read-only at runtime; the scene layout that shows them is build's.

const DIR := VerbSticker.ART_DIR
const PATH := DIR + "title_stickers.tres"

@export var entries: Dictionary = {}

static var _shared: TitleStickerIndex = null


## The index from disk (null before the first bake).
static func shared() -> TitleStickerIndex:
	if _shared == null and ResourceLoader.exists(PATH):
		_shared = load(PATH) as TitleStickerIndex
	return _shared


## The image of `word` at rest (`burst` < 0) or its burst frame `burst`; null when there is none.
func tex(word: String, burst: int = -1) -> Texture2D:
	var e: Dictionary = entries.get(word, {})
	if e.is_empty():
		return null
	if burst < 0:
		return load(String(e["rest"])) as Texture2D
	var b: Array = e.get("bursts", [])
	return load(String(b[burst])) as Texture2D if burst < b.size() else null

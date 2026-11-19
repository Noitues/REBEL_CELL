class_name BTitleLook
extends Resource
## TITLE1: the Campaign B title's look config (content/config/b_title_look.tres). Art swaps a verb's sticker by changing
## its entry here or by replacing the baked file under VerbSticker.ART_DIR: no code changes either way.

## Verb id -> the baked sticker's key under VerbSticker.ART_DIR (`<key>.png`, `<key>_burst_N.png`). A key with no file
## falls back to the kit's drawn sticker.
@export var verb_art: Dictionary = {&"breach": "breach", &"simulate": "simulate", &"overthrow": "overthrow"}
## Verb id -> {"word": the sticker's word, "chip": the terminal chip's title}; both go through tr() where they are shown.
@export var verb_words: Dictionary = {}
## The blurred 3D city's look (CityBackdropLook) and the corporation whose HQ it frames (Solace only).
@export var city_look: CityBackdropLook = null
@export var city_corp: StringName = &"solace"
## The ON AIR ticker: the tag, then the first `ticker_lines` lines of the voice set at `ticker_set`.
@export var ticker_tag: String = "PIRATE RADIO 88.1"
@export_file("*.tres") var ticker_set: String = "res://content/voice/dj_rebel_cell.tres"
@export var ticker_lines: int = 2


## The sticker word of verb `id` ("" when the look has none).
func verb_word(id: StringName) -> String:
	return String((verb_words.get(id, {}) as Dictionary).get("word", ""))


## The terminal chip title of verb `id` ("" when the look has none).
func verb_chip(id: StringName) -> String:
	return String((verb_words.get(id, {}) as Dictionary).get("chip", ""))

class_name FxFamilyOptions
extends Resource
## ART-FX2 / FX3 (batch A): one effect family's events as data (content/config/fx/families/<family>.tres): the event in
## play when none is named (`variant`, "default") and one FxEventData per event (ids <family>_<event>). Pure data: the
## family's code (FxStickerSlap, FxStampThunk, FxPeelAway, FxRefuse) reads it; a loaded family file whose script carried
## code and statics stayed alive past exit under the content scan.

## The event in play when none is named (an event name: default, block, taken, ...).
@export var variant: StringName = &"default"
## One event per name.
@export var options: Array[FxEventData] = []

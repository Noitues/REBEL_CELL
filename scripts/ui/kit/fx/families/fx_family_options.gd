class_name FxFamilyOptions
extends Resource
## ART-FX2 (FX2-A): one effect family's options as data (content/config/fx/families/<family>.tres): the option in play
## and one FxEventData per option (ids <family>_a / _b / _c). Pure data: the family's code (FxStickerSlap,
## FxStampThunk, FxPeelAway, FxRefuse) reads it; a loaded family file whose script carried code and statics stayed
## alive past exit under the content scan.

## The option in play (the critic panel's pick: A, B or C).
@export var variant: StringName = &"A"
## One event per option.
@export var options: Array[FxEventData] = []

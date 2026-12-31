class_name RaidBTalentData
extends Resource
## What a signature or a major talent of a netrunner does in a slow-burn raid: it changes how traps behave, and brings none.

@export var id: String = ""
@export var title: String = ""
## Whose talent it is, and whether it is the class's signature: of two signatures that change the same trap the nearer post decides.
@export var cls: String = ""
@export var signature: bool = false
## It works only through whoever holds the site, not in the streets round their post.
@export var at_post: bool = false
## The trap it changes; ANY: all; COPY: those a FIXER has copied; "": none.
@export var kind: String = ""
@export var text: String = ""


## What is wrong with it, in words; empty when nothing is.
func validate() -> PackedStringArray:
	var errors := PackedStringArray()
	if id.is_empty() or title.is_empty() or cls.is_empty() or text.is_empty():
		errors.append("raid talent %s: no id, title, class or text" % id)
	if not kind.is_empty() and not kind in ["ANY", "COPY"] and not RaidBData.TRAPS.has(kind):
		errors.append("raid talent %s: no such trap %s" % [id, kind])
	return errors

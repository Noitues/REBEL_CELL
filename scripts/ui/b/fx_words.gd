class_name FxWords
extends RefCounted
## FXW1 (ART-FX1 build follow-up): the words the effects kit prints, each one through TextDb (strings.csv). The raid outcome stamps
## are the corporation speaking (designer 2026-11-28, FEEDBACK_R1 #130, #131): STILL AT LARGE (we held), TARGET CAPTURED (we lost);
## CAPTURED is a crew member's stamp; "x2" is the double activation's label. Views ask here, never hard-code the words.


## The corp's stamp when the raid was held (the target is still at large).
static func still_at_large() -> String:
	return TranslationServer.translate("STILL AT LARGE")


## The corp's stamp when the raid was lost.
static func target_captured() -> String:
	return TranslationServer.translate("TARGET CAPTURED")


## A crew member's stamp when a raid took them.
static func captured() -> String:
	return TranslationServer.translate("CAPTURED")


## The double activation's label.
static func twice() -> String:
	return TranslationServer.translate("x2")

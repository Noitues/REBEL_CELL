class_name BRoleData
extends BContentData
## A raid role (roles.json `roles`): the tag weapons, devices, mods, traits and talents carry, which chains
## read. Which item holds which role is BRaidRulesData.role_tab.

@export var icon: String = ""
@export_multiline var text: String = ""


func kind_name() -> String:
	return "role"


func validate() -> PackedStringArray:
	var errors := super.validate()
	if icon == "" or text == "":
		errors.append("Role %s: icon or text missing." % id)
	return errors

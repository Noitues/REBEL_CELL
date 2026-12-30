class_name WorldStreetMaterials
extends StreetR2Materials
## the street rules' materials in the city's own light: no lamp, no fog, no picture effect; every surface knows its own tones.

const SKIN := preload("res://shaders/world/world_skin.gdshader")
const BOARD := preload("res://shaders/world/world_sign.gdshader")

## Large lit panes shine less than a sign does.
const SHARE := {"win": 0.45, "panel": 0.45}

## Every material made, for the numbers they all share.
var all: Array[ShaderMaterial] = []


## No house of the row is plainer than another.
func surface_plain(mat: String) -> ShaderMaterial:
	return surface(mat)


## A sign board that shows `tex`.
func sign_board(tex: Texture2D, emit: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BOARD
	m.set_shader_parameter(&"board", tex)
	m.set_shader_parameter(&"emit", emit)
	all.append(m)
	return m


## A material of the street with a shader of its own.
func other(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	all.append(m)
	return m


## The rooms: they shine by themselves in their own colours.
func room() -> ShaderMaterial:
	var m := _make("neon", 0.0, 1.0)
	m.set_shader_parameter(&"is_room", 1.0)
	return m


## Sets `key` in every material made.
func give(key: StringName, value: Variant) -> void:
	for m in all:
		m.set_shader_parameter(key, value)


func _make(mat: String, use_tint: float, emit_override: float) -> ShaderMaterial:
	var row: Dictionary = StreetR2RenderConfigData.shipped().materials[mat]
	var m := ShaderMaterial.new()
	m.shader = SKIN
	m.set_shader_parameter(&"albedo_k", float(row["albedo"]))
	m.set_shader_parameter(&"emit", float(row["emit"]) * float(SHARE.get(mat, 1.0)) if emit_override < 0.0 else emit_override)
	m.set_shader_parameter(&"panes", 1.0 if mat == "win" else 0.0)
	m.set_shader_parameter(&"use_tint", use_tint)
	m.set_shader_parameter(&"glassy", 1.0 if mat == "glass" else 0.0)
	all.append(m)
	return m

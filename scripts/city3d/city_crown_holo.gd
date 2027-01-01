class_name CityCrownHolo
extends RefCounted
## S9.2 (FACADE_RULES B5): the hologram at a landmark's crown (`landmark_slot` xz, the roof's top y): a static scanline shell.

const SHADER := preload("res://shaders/city/crown_holo.gdshader")


## The hologram node for spec `spec` ({"r": radius, "h": height, "color": Color, "gain": float, "lines": float}), centred on
## `crown` (world position of the crown's top). Null when the spec is empty.
static func build(spec: Dictionary, crown: Vector3) -> Node3D:
	if spec.is_empty():
		return null
	var h: float = spec.get("h", 6.0)
	var mesh := CylinderMesh.new()
	mesh.top_radius = float(spec.get("r", 3.0)) * float(spec.get("top_k", 0.6))
	mesh.bottom_radius = float(spec.get("r", 3.0))
	mesh.height = h
	mesh.cap_top = false
	mesh.cap_bottom = false
	mesh.radial_segments = 24
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var c: Color = spec.get("color", Color(0.59, 1.0, 0.27))
	m.set_shader_parameter("holo_color", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("gain", float(spec.get("gain", 1.2)))
	m.set_shader_parameter("scanlines", float(spec.get("lines", 9.0)))
	m.set_shader_parameter("height", h)
	var mi := MeshInstance3D.new()
	mi.name = "CrownHolo"
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = crown + Vector3(0.0, h * 0.5 + float(spec.get("lift", 0.5)), 0.0)
	return mi

class_name RaidLayout
extends RefCounted
## A raid layout as plain data (PORT_SPEC 7.1, prototype `AM` v22 "a raid layout is DATA"): a `w` x `h` grid
## (x right, y down), the HQ cell, one or more paths (each an ordered list of 4-connected cells from its entry to
## the HQ), the road cells of the city sites (in claim order), no-build cells (water, rail) and spur cells (side
## streets drawn as road, plain ground to the engine). Any shape: the validator (`RaidLayoutValidator`) says why a
## layout is refused. The page form is a Dictionary `{id, name, W, H, hq: [x, y], paths: [{cells: [[x, y], ...]}],
## sites, noBuild, spur}`; `to_dict` / `from_dict` convert, `from_data` reads a library resource.

var id: String = ""
var display_name: String = ""
var w: int = 0
var h: int = 0
var hq: Vector2i = Vector2i.ZERO
## Array of Array[Vector2i] (entry first, HQ last).
var paths: Array = []
var sites: Array[Vector2i] = []
var no_build: Array[Vector2i] = []
var spur: Array[Vector2i] = []


## A layout from a library resource (`content/b/layout/*.tres`).
static func from_data(d: BLayoutData) -> RaidLayout:
	var out := RaidLayout.new()
	out.id = d.proto_id
	out.display_name = d.display_name
	out.w = d.width
	out.h = d.height
	out.hq = Vector2i(d.hq_cell[0], d.hq_cell[1])
	for p in d.paths:
		out.paths.append(_cells((p as Dictionary).get("cells", [])))
	out.sites = _cells(d.sites)
	out.no_build = _cells(d.no_build)
	out.spur = _cells(d.spur)
	return out


## A layout from the page's plain object. Call only on a dictionary the validator accepted.
static func from_dict(d: Dictionary) -> RaidLayout:
	var out := RaidLayout.new()
	out.id = str(d.get("id", "custom"))
	out.display_name = str(d.get("name", "Custom"))
	out.w = int(d.get("W", 0))
	out.h = int(d.get("H", 0))
	var q: Array = d.get("hq", [0, 0])
	out.hq = Vector2i(int(q[0]), int(q[1]))
	for p in d.get("paths", []):
		out.paths.append(_cells((p as Dictionary).get("cells", [])))
	out.sites = _cells(d.get("sites", []))
	out.no_build = _cells(d.get("noBuild", []))
	out.spur = _cells(d.get("spur", []))
	return out


## The page's plain object for this layout (what `RaidLayoutValidator.check` reads).
func to_dict() -> Dictionary:
	var ps: Array = []
	for p in paths:
		ps.append({"cells": _pairs(p)})
	return {"id": id, "name": display_name, "W": w, "H": h, "hq": [hq.x, hq.y], "paths": ps,
		"sites": _pairs(sites), "noBuild": _pairs(no_build), "spur": _pairs(spur)}


## The cell index of (x, y) on this grid (row major, as the page's `y * W + x`).
func cell_of(c: Vector2i) -> int:
	return c.y * w + c.x


## The page's cell name: column letter from A, row number from 1 (`cname`).
static func cell_name(cell: int, width: int) -> String:
	return String.chr(65 + cell % width) + str(cell / width + 1)


## The cell index of a page cell reference such as "H5" on a grid `width` wide (-1 when malformed).
static func cell_ref(ref: String, width: int) -> int:
	if ref.length() < 2:
		return -1
	var col: int = ref.unicode_at(0) - 65
	var row_s: String = ref.substr(1)
	if col < 0 or col >= width or not row_s.is_valid_int():
		return -1
	return (int(row_s) - 1) * width + col


static func _cells(arr: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in arr:
		out.append(Vector2i(int(c[0]), int(c[1])))
	return out


static func _pairs(arr: Array) -> Array:
	var out: Array = []
	for c in arr:
		var v: Vector2i = c
		out.append([v.x, v.y])
	return out

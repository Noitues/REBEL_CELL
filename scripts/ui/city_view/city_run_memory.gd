class_name CityRunMemory
extends RefCounted
## The campaign as the city showed it before the run that is open now, so that the city can tell afterwards what changed (`CityTurn`). Kept for the
## session only: a run that is taken up again from its save is remembered as it is opened, before anything of it has counted.

static var _before: CityCampaign
static var _site: StringName
static var _who: StringName
static var _run := ""


## Remembers `before` for the open run `s`, unless that run is remembered already.
static func keep(s: NetrunSession, before: CityCampaign) -> void:
	if s == null or s.run.is_over() or knows(s):
		return
	_before = before
	_site = s.run.site_id
	_who = s.run.operative.id
	_run = _key(s)


## True when run `s` is the one remembered.
static func knows(s: NetrunSession) -> bool:
	return s != null and _before != null and _run == _key(s)


## What the remembered run changed, with the campaign as it is `after`; null when there is none. It is forgotten with that.
static func take(after: CityCampaign, corp: CorporationData) -> CityTurn:
	if _before == null:
		return null
	var before := _before
	_before = null
	var i := before.people.find(_who)
	var place := CityCampaign.place_of(corp, _site)
	if i < 0 or place == CityViewModel.NOWHERE:
		return null
	return CityTurn.of(place, i, not _who in after.people, before.model, after.model)


## Nothing is remembered any more.
static func forget() -> void:
	_before = null


static func _key(s: NetrunSession) -> String:
	return NetrunArtExport.run_id(s.run)

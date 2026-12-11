class_name TagVocab
extends RefCounted
## SY18 (prototype TS-A): the closed vocabulary of the tag template as a small static helper. The words live in the generated
## resource content/b/tag_vocab/b_tag_vocab.tres (BTagVocabData, from tags.json + hooks.json). A word outside it on any
## content row is an error (tools/validate_content.gd calls check_all). Data only: no rule reads a tag yet.

const VOCAB_PATH := "res://content/b/tag_vocab/b_tag_vocab.tres"
const CONTENT_ROOT := "res://content"
## Kinds folders and the two game-owned folders next to content/b whose rows can carry tags.
const EXTRA_DIRS: Array[String] = ["talent_wheel", "cell_doctrine"]
## Template field name (the export's key) -> property name on the schema classes (`class` and `hook` are keywords / taken).
const PROP_OF: Dictionary = {"class": "tag_class", "hook": "tag_hook"}
## The most families one row names (template section 4).
const MAX_FAMILY := 2
## BEnemyData: the behavior pairs checked against axes.enemy_behavior.
const ENEMY_PAIRS: Array[String] = ["speed", "layer", "reach", "approach", "entry", "focus", "group"]

static var _cache: BTagVocabData = null


## The vocabulary resource (cached); null when it is not on disk.
static func vocab() -> BTagVocabData:
	if _cache == null and ResourceLoader.exists(VOCAB_PATH):
		_cache = ResourceLoader.load(VOCAB_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as BTagVocabData
	return _cache


## Forgets the cached vocabulary (tests that load another copy).
static func reset() -> void:
	_cache = null


## True when `word` is a value of `axis` in the vocabulary `v`.
static func has_word(v: BTagVocabData, axis: String, word: String) -> bool:
	return v.words(axis).has(word)


## The problems of one hook {trigger, filters, verb, scaler} (empty dictionary = a row with no ops: fine).
static func check_hook(v: BTagVocabData, where: String, hook: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	if hook.is_empty():
		return errors
	var keys: Array = hook.keys()
	IdSort.sort_ids(keys)
	if keys != ["filters", "scaler", "trigger", "verb"]:
		errors.append("%s: hook keys must be trigger, filters, verb, scaler." % where)
		return errors
	if not v.hook_ids("triggers").has(String(hook["trigger"])):
		errors.append("%s: hook trigger '%s' is not in the vocabulary." % [where, hook["trigger"]])
	if not v.hook_ids("verbs").has(String(hook["verb"])):
		errors.append("%s: hook verb '%s' is not in the vocabulary." % [where, hook["verb"]])
	for f in hook["filters"]:
		if not v.hook_ids("filters").has(String(f)):
			errors.append("%s: hook filter '%s' is not in the vocabulary." % [where, f])
	if hook["scaler"] != null and not v.hook_ids("scalers").has(String(hook["scaler"])):
		errors.append("%s: hook scaler '%s' is not in the vocabulary." % [where, hook["scaler"]])
	return errors


## The problems of one row's tag fields. `props` is the row's canonical dictionary (BContentData.to_canonical): every
## property whose name is a tag field is checked against its axis; an unknown word is an error; a row with an object type
## also gets the carries matrix (scope allowed, a one-word `must` field not empty, at most MAX_FAMILY families).
static func check_row(v: BTagVocabData, where: String, props: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	for f in BTagVocabData.FIELD_AXIS.keys():
		if not props.has(f):
			continue
		var spec: Array = BTagVocabData.FIELD_AXIS[f]
		var axis: String = String(spec[0])
		var val: Variant = props[f]
		if String(spec[1]) == "[]":
			for w in val:
				if not has_word(v, axis, String(w)):
					errors.append("%s: %s '%s' is not in the vocabulary %s." % [where, f, w, axis])
		else:
			var w2: String = String(val) if val != null else ""
			if w2 != "" and not has_word(v, axis, w2):
				errors.append("%s: %s '%s' is not in the vocabulary %s." % [where, f, w2, axis])
	if props.has("family") and (props["family"] as Array).size() > MAX_FAMILY:
		errors.append("%s: more than %d families." % [where, MAX_FAMILY])
	errors.append_array(check_hook(v, where, props.get("tag_hook", {})))
	var ot: String = String(props.get("object_type", ""))
	if ot != "":
		var c: Variant = v.carries.get(ot)
		if not c is Dictionary:
			errors.append("%s: object type %s has no carries row." % [where, ot])
		else:
			if props.has("scope") and not (c["scope"] as Array).has(String(props["scope"])):
				errors.append("%s: scope '%s' is not allowed for %s." % [where, props["scope"], ot])
			for m in c["must"]:
				var p: String = String(PROP_OF.get(m, m))
				var spec2: Variant = BTagVocabData.FIELD_AXIS.get(p)
				if spec2 != null and String(spec2[1]) == "*" and props.has(p) and String(props[p]) == "":
					errors.append("%s: %s must carry %s." % [where, ot, m])
	return errors


## The problems of one enemy row (BEnemyData canonical dictionary): body and every behavior pair in the vocabulary.
static func check_enemy(v: BTagVocabData, where: String, props: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	if not v.words("enemy_body").has(String(props.get("body", ""))):
		errors.append("%s: body '%s' is not in the vocabulary enemy_body." % [where, props.get("body", "")])
	var pairs: Dictionary = v.axes.get("enemy_behavior", {})
	for p in ENEMY_PAIRS:
		if not (pairs.get(p, []) as Array).has(String(props.get(p, ""))):
			errors.append("%s: %s '%s' is not in the vocabulary enemy_behavior." % [where, p, props.get(p, "")])
	return errors


## Every row of every content kind (content/b/*, content/talent_wheel, content/cell_doctrine) against the vocabulary.
## Returns the problems (empty = closed). An unreadable vocabulary is itself a problem.
static func check_all(content_root: String = CONTENT_ROOT) -> PackedStringArray:
	var errors := PackedStringArray()
	var v: BTagVocabData = vocab()
	if v == null:
		errors.append("Tag vocabulary: %s is missing (run tools/import_b/import_b.gd)." % VOCAB_PATH)
		return errors
	var dirs: Array[String] = []
	for k in DirAccess.get_directories_at(content_root.path_join("b")):
		dirs.append(content_root.path_join("b").path_join(k))
	for k in EXTRA_DIRS:
		dirs.append(content_root.path_join(k))
	IdSort.sort_ids(dirs)
	for d in dirs:
		var files: Array[String] = []
		for f in DirAccess.get_files_at(d):
			var fn: String = f.trim_suffix(".remap")  # an exported build lists x.tres.remap
			if fn.get_extension() == "tres":
				files.append(fn)
		IdSort.sort_ids(files)
		for f in files:
			var res: Resource = ResourceLoader.load(d.path_join(f), "", ResourceLoader.CACHE_MODE_IGNORE)
			if res == null or not res is BContentData or res is BTagVocabData:
				continue
			var where: String = "%s/%s" % [d.get_file(), f]
			var props: Dictionary = (res as BContentData).to_canonical()
			if res is BEnemyData:
				errors.append_array(check_enemy(v, where, props))
			else:
				errors.append_array(check_row(v, where, props))
	return errors

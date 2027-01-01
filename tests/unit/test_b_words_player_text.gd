extends GutTest
## S8f: no lever id and no v40 "socket" wording in any refusal the player reads (BWords.why / short), whatever sentence
## the rules attach: the dock codes map to view sentences, every other rules text is cleaned.

const LEAK := "A street slot holds one piece (lever slotShare). Sockets are street intersections (lever dockRadius)."


func test_no_lever_or_socket_in_a_shown_refusal() -> void:
	var codes: Array[String] = BWords.RAID_TEXT_CODES.duplicate()
	codes.append_array(["rule", "junk", "cover_limit", "kept_by_supporter"])
	for code in codes:
		var r: Dictionary = {"ok": false, "why": code, "short": "", "text": LEAK}
		for line in [BWords.why(r), BWords.short(r)]:
			var low: String = String(line).to_lower()
			assert_false(low.contains("lever"), "%s: no lever name in '%s'" % [code, line])
			assert_false(low.contains("slotshare") or low.contains("dockradius"), "%s: no lever id" % code)
			assert_false(low.contains("socket"), "%s: no v40 socket word in '%s'" % [code, line])
			assert_ne(String(line), "", "%s has a sentence" % code)


func test_site_refusal_is_the_v42_slot_sentence() -> void:
	var s: String = BWords.why({"why": "not_a_socket", "text": "x is not a socket of y: sockets are street intersections within 3 cells"})
	assert_true(s.to_lower().contains("street cells within reach"), s)
	assert_false(s.to_lower().contains("intersection"), s)

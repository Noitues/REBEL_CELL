# FWB9 (B4): the four-wedge fight in a street run, behind a switch

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/rules.md (and screens.md for the scene hand-off)
Base: port-fw @ 2c789bc3e (FWB1-FWB8: core, data, scene, playback). First merge port-campaign-b @ 621868276 into port-fw
(it carries SY36 + RF2; port-fw last took port-campaign-b at 4c3bd1ba5). Continue on port-fw.
Plan: FOUR_WEDGE_INTEGRATION_PLAN.md (claude/four-wedge-proto-abf076) B4 "the seam in street_session.gd, behind a switch;
done when a street run plays start to finish on either fight". Designer rulings: integrity mode = INTEGRITY BLOCK
(2026-12-03 Q6); Takeover stays until B7; runner loss permanent, lost netrun = lost operative + payout (11-08/11-10);
no forced health loss; HQ / boss fights stay Takeover (bosses not ported until played).
Items:
1. Switch: one config lever (campaign config, default OFF = Takeover) `netrun_fight` = takeover | four_wedge; a dev flag
   to flip it (DevLauncher / --fw). Exactly one seam: street_session start_fight / finish_fight call an adapter; neither
   fight's code knows the other.
2. Adapter (pure RefCounted): from the street node + operative (class, deck, health, talents, implants) build the FwFight
   inputs (enemy from the node's fight plan -> one of the six Solace four-wedge enemies by a deterministic table in
   content/config, seed from the run's RngService stream); on finish map back the result: won / lost, operative health
   from integrity (INTEGRITY BLOCK per ENGINE_ORDER), credits and rewards as Takeover's finish_fight does today. Where the
   mapping needs a number the export lacks, put it in config and log "OVERNIGHT default, designer to confirm" in DECISIONS.
   Talents / implants / signatures that have no four-wedge hook yet: listed, not faked (B5).
3. Scene: the street run opens scenes/fw/fw_fight.tscn for a netrun fight when the switch is on and returns to the street.
4. Tests: adapter unit tests (in / out mapping, deterministic enemy pick, seeded); a flow test that plays one full street
   run start to finish with the switch ON (scripted moves) and one with it OFF (unchanged); save / load mid-run works with
   the switch on (or is refused cleanly, said in the report).
5. DECISIONS entry "2026-12-07 FWB9".
Owns: scripts/core/street_session.gd (the seam only), a new adapter, campaign config lever, scenes/fw + scripts/ui/fw
hand-off, tests. Not: four_wedge rules, Takeover internals, content generation.
Done when: `check.py pre --base 2c789bc3e` green (after the merge); both street-run flow tests pass; the existing
campaign / takeover golden tests still pass with the switch off.
Stop when: 2.5 h or 140k context -> commit, HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.

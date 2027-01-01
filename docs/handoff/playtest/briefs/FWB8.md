# FWB8 (B3c): SEND IT playback + spin in the four-wedge fight scene

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md; skill rc-port-check; docs/process/PORT_CONTRACT.md
Base: port-fw @ d6ec19db1 (FWB7: scenes/fw/fw_fight.tscn playable, SEND IT snaps to the result). Continue on port-fw.
Read: docs/handoff/STATE_screens.md on port-fw; scripts/ui/fw (FwFightScreen / FwFightView / FwFightController,
FwWheelModel, FwWheelSvg, FwWheelPen, FwReach); the lab's SEND IT fx (scripts/ui/fw or tools/fw_lab: fw_sendit_fx,
fw_placements, fw_torn_ring, stamps).
Spec: kit sendit_motion.json (one sample turn, 24 steps, 5 camera tracks: per action t0 / contact / end; windup, travel,
flash, chromatic shake, splat, stickers, number change, push-in, spin rotation, drip grow; tolerances inside) and the
mid_sendit_* / spin_end stills (locked look, 2026-12-07). Generator source read-only: D:/rc_art/wv1.
Items:
1. Playback: SEND IT plays the core's resolve events in order (each wedge acts: windup, travel, contact flash + shake,
   splat / stamp, number change, owner flip), then the spin (rotation, THREAT arrow, buff ticks), then drips grow; the
   board ends exactly on the core's end state (the view never computes rules). Timings from sendit_motion.json.
2. Skip: a click / Space / Enter lands the whole playback at once (MotionSkip, as the end screen does). Input is locked
   while playing.
3. Motion check: sample the playback of the kit's sample turn at its 1/60 s tracks against sendit_motion.json within its
   tolerances (a test on the timeline data, not pixels); one capture strip of 6 frames across one SEND IT.
4. The flow test still reaches golden 01's end state with playback on (skipped) and off.
Owns / Not: as FWB7. Not: rules, the kit, street_session (B4).
Done when: `check.py pre --base d6ec19db1` green; motion test + flow test pass; strip D:/rc_tmp/captures/fwb8/strip.png.
Stop when: 2.5 h or 140k context -> commit, update STATE_screens.md, HANDOFF.
Report: the RESULT block of common.md, <= 15 lines.
OPUS-BECAUSE: a timeline engine driven by core events against a 24-step motion spec, plus continuity with FWB6/FWB7's
model / view seam.

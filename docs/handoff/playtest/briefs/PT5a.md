# PT5a: designer playtest 2026-11-30 (HQ boss), view fixes

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md (and combat.md for the wheel)
Base: port-campaign-b 8dd32903a. Branch port-b/pt5a.
Record: DECISIONS "2026-11-30 Designer playtest (HQ boss) + VS1 balance sheet answers" (the designer's words).
Owns: views under scripts/ui (combat wheel view, ARCHIVE, ROSTER), their kit hooks, the flow tests for those screens.
Not: scripts/core rules, generated content, art kit internals beyond turning a draw off.

Items (designer words in quotes):
1. "opening the archive or roster there is no Exit or close button". Add a close control to both, reusing the existing
   kit close or back sticker that other pages use (e.g. a VerbSticker / the HQ back pattern). Esc closes too.
2. "get rid of all yellow grease writing on the combat wheel". Remove every yellow grease-pen label or annotation drawn on
   or around the combat wheel. Keep everything else on the wheel.
3. "COuldn't play glitch and it had some illegible text underneath, don't bother with that, just remove it". Find what
   "glitch" is in the HQ boss fight (likely an element, card or control labeled GLITCH, with small text under it). Remove it
   from the screen. If it is a card or rule content, not a view element, STOP on that item and report what it is.
4. "Why are our wedges outlined in pink? Because they activate? ... lets not outline wedges if they activate". Remove the
   pink "will activate" outline from the player's own wedges (every own wedge acts each turn, PRP2). Keep the other states.
Proof: a capture sheet of the HQ boss fight + ARCHIVE + ROSTER (before | after) through tools/run_windowed.py, one window
at a time, at D:/rc_tmp/port_b/pt5a/pt5a_sheet.png. Frame-diff check that the city behind still moves.
DECISIONS: one entry "2026-11-30 PT5a".
Done when: the sheet exists; `check.py pre --base 8dd32903a` green; the flow tests for the touched screens pass.
Stop when: 2 h or 150k context -> HANDOFF with what is left.
Report: the RESULT block of common.md, <= 15 lines.

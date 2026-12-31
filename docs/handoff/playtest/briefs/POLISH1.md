# POLISH1: implant text cuts, script errors, hover card place (alpha audit M10, M12, S1, S2)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/polish1 in NEW worktree D:/rc_tmp/polish1/wt.
Audit (docs/handoff/gates/ALPHA_AUDIT.md; shots under D:/rc_tmp/alpha_audit):
- M10 implant post-its end in "..." on the class pick and the stash ("THE FIRST STICKER EACH TURN THAT...", "STICKER HITS
  DEAL +1 ON MARKED...") so the effect cannot be read (s1/shots/0015.png, cap2/10_terminal.png).
- M12 the S8a capture pack run logged 45x `Lambda capture at index 1 was freed. Passed "null" instead.` and 82 ObjectDB
  leaks at exit (cap2/cap.log L15, L199).
- S2 the street room hover card opens at the top right, far from the hovered room (s2/shots/0019.png).
- S1 under the four-wedge fight the street sometimes drew no room outlines / paths ~15 s after landing (s2/0017, 0018);
  recheck, may be timing.
Items:
1. M10: every implant / perk effect text on the class pick, the stash and the notebook shows whole at text 1.0 (fit the
   size, grow the post-it, or wrap: no ellipsis, no trim). A test over every implant and talent row in content: its
   text fits the box it is drawn in, on each screen that draws it.
2. M12: find the freed lambda capture (a signal connected to a lambda that captures a node freed before it fires);
   disconnect or guard it at the source. Fix the ObjectDB leaks you can attribute to our code (list the rest).
   A test or capture-log check: the S8a capture pack logs 0 "Lambda capture" lines.
3. S2: the hover card docks next to the hovered room (the rule the 3D stage uses); test the card rect is within N px
   of the room's screen rect.
4. S1: reproduce under the default (four-wedge) campaign; fix if real, else write "not reproduced" with the capture.
5. Captures: class pick, stash, a street hover card: D:/rc_tmp/polish1/ (tools/run_windowed.py only).
6. DECISIONS "2026-12-10 POLISH1".
Owns: the implant / talent text views, the street hover card placement, the lambda source, tests. Not: rules, content
text (do not shorten effect text; report any row that cannot fit), art.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; captures exist.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture paths, leaks left.

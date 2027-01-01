# M1AUDIO: Campaign B makes sound (alpha audit M1, minimal hook-up)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/m1audio in NEW worktree D:/rc_tmp/m1audio/wt.
Audit M1 (docs/handoff/gates/ALPHA_AUDIT.md): scripts/autoload/audio_director.gd (the old game's procedural SFX / music) is
autoloaded but nothing calls it. Coordinator default (designer to confirm): hook up the existing procedural sounds now so
alpha is not silent; real sounds come later from art-pass / the designer. No new audio assets.
Items:
1. Read audio_director.gd: its sfx names, play_music contexts, volume buses and how OPTS1's AUDIO tab sliders reach it.
2. Hooks, view side only (views call the autoload; game rules never do): UI press / confirm / refuse; four-wedge card
   pick + play, SEND IT, wedge taken / lost, fight won / lost, guided step done; raid SEND IT, a weapon firing (rate-capped),
   a site lost, raid end stamp; reward pick; map move. One central small mapping (event -> sfx name) in a kit helper, not
   string literals spread over views.
3. Music: one bed per context (title, map / HQ, netrun / fight, raid), switched on screen change; no restart if the same
   context comes back.
4. Headless and tests: no audio errors headless; a test that each mapped event names an existing sfx, and that a screen
   change sets the expected music context (spy on the autoload, no real audio).
5. Volume: the AUDIO tab's sliders change what is heard (master / music / sfx), and the values persist as they do today.
6. Check: a short windowed run (tools/run_windowed.py) through title -> map -> a fight; logs no audio errors. Keep the
   session quiet otherwise (the designer's sound rule: run_windowed only).
7. DECISIONS "2026-12-10 M1AUDIO" with the event map.
Owns: a kit audio mapping helper, view hook lines, audio_director wiring, tests. Not: rules, new sounds, art.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; the windowed run log has 0 audio errors.
Stop when: 90 min or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, the event list.

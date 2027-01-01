# OPTS1: Campaign B options screen and title dead items (alpha audit M5, L3, S3)

Rules: docs/process/agent_rules/common.md, then docs/process/agent_rules/screens.md
Base: port-campaign-b @ <BASE>. NEW branch port-b/opts1 in NEW worktree D:/rc_tmp/opts1/wt.
Audit (docs/handoff/gates/ALPHA_AUDIT.md): M5 the options screen is the old game's (Controls lists Waves bindings: Nudge
ring outer / inner, Respin, Rewind, Cycle target, Nudge wheel, pad glyphs; Accessibility shows an old-wheel Heat glitch
preview, "Assist mode: +1 free nudge", subtitles for a voice that does not exist, the deferred text-scale slider).
L3: text scale, pad glyphs and color-blind are deferred-tier (STANDING RULES: text 1.0, mouse/keyboard only): hide them.
S3: the title's CAMPAIGN SLOTS, CODEX, STATS are greyed with no reason.
Code: scripts/ui/kit/settings_panel.gd (shared with the old game on main), scripts/autoload/settings.gd, opened from
scripts/ui/b_menu/b_menu_screen.gd (show_options) and scripts/ui/b/b_title_view.gd.
Items:
1. A Campaign B mode of the panel (a flag the B callers set; the old game's panel stays as it is): tabs VIDEO, AUDIO,
   CONTROLS, EFFECTS. Controls lists only keys Campaign B reads (find them in scripts/ui/b*, fw, raid: e.g. SEND IT
   Space, UNDO Z, cards 1-9, menu Esc), rebindable where the game reads them through InputMap, else listed read-only.
   Effects keeps the real Campaign B effects settings (reduce motion, flash limiter, resolve speed if B reads it). Drop
   for B: text scale, color-blind, pad glyphs, subtitles, assist mode, the old-wheel glitch preview. Language only if more
   than one language exists.
2. Every setting shown in B mode changes something in Campaign B (a test per setting: set it, read the effect).
3. Title S3: hide CAMPAIGN SLOTS, CODEX and STATS when they do nothing in Campaign B (or show one word why); no new screens.
4. Tests: B mode builds none of the dropped rows; every shown key binding is an action Campaign B handles.
5. Capture each B tab and the title: D:/rc_tmp/opts1/ (tools/run_windowed.py only).
6. DECISIONS "2026-12-10 OPTS1".
Owns: settings_panel.gd (B mode only), the B callers, b_title_view title items, tests. Not: settings.gd persistence
format (read only), rules, art.
Done when: `check.py pre --base <BASE>` green; selected tests 0 failing; captures exist.
Stop when: 2 h or 120k context -> commit, HANDOFF.
Report: the RESULT block of common.md, <= 10 lines, head sha, capture paths.

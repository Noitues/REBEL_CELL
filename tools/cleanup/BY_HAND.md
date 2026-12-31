# English and keyboard only: how it is done, and what a hand does

## A branch with open work, to take the change over
1. Commit or put away what is open. Merge the hub up to batch 29 (1a3cbdab0) first, if it is not in yet.
2. `git checkout <the clean-up's hash> -- tools/cleanup`, then `python3 tools/cleanup/english_keyboard.py --write`, look at `tools/cleanup/LEFT.md`, commit.
3. `git merge <the clean-up's hash>`. In a file both changed, keep your own side's work; `strings.csv` stays deleted.
4. New work: words plainly in the code, no `tr()`, no pad.

The designer ruled: no gamepad, no language but English. This folder takes both out in one change. It is not used by the game and goes with the change.

## In this order
1. A clean tree, a branch of its own, everything else joined (the change touches over 200 files: whoever has open work joins it before).
2. `python3 tools/cleanup/english_keyboard.py`: counts, changes nothing. Look at `LEFT.md` it writes: is there a heading "edits.py: this stands there another number of times", code has moved since; mend that entry in `edits.py` first.
3. `python3 tools/cleanup/english_keyboard.py --write`
4. `godot --headless --path . --import`, then `godot --headless --path . -s tools/import_b/import_b.gd` and `-s tools/import_b/check_import.gd`: the content takes over the words that only the word list knew (sticker, Integrity).
5. The list below.
6. `python3 tools/run_tests.py --tier fast`, the schema smoke test and the content check; the full suite at the gate.
7. `git rm -r tools/cleanup`, delete `LEFT.md`.

## What the script does
- `tr`, `atr`, `TranslationServer.translate`, `tr_word`, `TextDb.mark`: the English text stands where the call stood, word for word as the word list (strings.csv) had it, not as the key was written. A call on a variable becomes the variable as a String.
- `TextDb.t / voice / signed / ui_text` become `ContentText.*` (new, 40 lines): the content's own text.
- `# TR`, the lines that tell a node not to translate itself, the marks of the old focus look.
- What `edits.py` names: whole files, members, exact edits. Keyboard keys, their hints and their settings stay.

## By hand
After `--write` LEFT.md should be empty but for its heading. What it names has come in since batch 28.
1. **Comments**: done by the script now (`comments.py`, 91 places by name; "(already translated)" and the like by rule). About 80 more only say "translated" or "pad" in passing (`grep -rniE "#.*\b(translat|pad\b)" scripts`): harmless, to be put right by whoever next works on the file.
2. **`scripts/ui/kit/ui_focus.gd`**: only `release`, `is_device_input` (keys now) and `first_focusable` are still used. It may stay, or move to who uses it: it is about the keyboard.
3. **CI and tools**: `.gitattributes` line `assets/text/strings.csv`; `rc-csvkeys` in `tools/git/merge_drivers.py` with its test in `tools/dev/test_dev_tools.py` (76, 81, 97); `tools/playtest/make_playtest.py` 51. The CI step "Text export is current" is taken out by the script.
4. **Docs**: GDD, TECH_SPEC, STYLE_GUIDE (564), TEST_SUITE where they speak of `strings.csv`, `tr()` or the pad; an entry in DECISIONS.
5. **`project.godot`**: the script takes out the translation section. The input map has no pad buttons in it (they came from `settings.gd`); look once in the editor.
6. `kit_demo.gd`: done by the script.
7. **A look with eyes**: title, options (all tabs), pause, tutorial, the talent page, the boss page, a fight, a raid, the map's key.
8. **Left on the disk, not in git**: `assets/text/strings.csv.import` and `strings.en.translation`; delete them.
9. **Old saves**: settings files still hold `language` and `pad_glyph_set`. They are read over and gone at the next save. Nothing to do.

## What it touches (counted on f014b351e: the hub's batch 26 with raid packages 4 and 6)
```
    41    of them another word than the key (payload -> sticker ...)
   212  calls on a variable, now String(...)
   137  calls: TextDb.mark
    14  calls: TextDb.signed
   102  calls: TextDb.t
     2  calls: TextDb.ui
     9  calls: TextDb.ui_text
     1  calls: TextDb.voice
  1136  calls: tr
    52  calls: tr_word
   436  calls: translate
   131  exact edits
   237  files changed
    13  files taken out
    57  lines about how a node translates itself
   264  lines marked # TR
    56  members taken out
     8  pad: marks of a focus look that is gone
  1503  words put where the call stood

Left for a hand: 95 places then; with `comments.py`, on the hub's batch 28: 0
```

## How the try went
On a throw-away tree of f014b351e, steps 2 to 4 and the fast tier, nothing done by hand: 3957 tests, 3 failing.
- `test_motion`: an entry for the pad's prompts was left in `ui_motion.tres`. The script takes it out now; the test was run again and passes.
- `test_city_pg2` (a digest of the city) and `test_playtest_tools` (needs Windows): they fail in the same container without the change too.
- The runner also names four `SETTINGS LEAK ... by_mouse` (shared_transitions, proto_hybrid, proto_combat, proto_lanewheel): the same without the change.
- Looked at: three of the four options tabs. Nothing else has been looked at.
- One memory note: the fast tier in 3 processes ran out of 15 GB here; `--shard K/4 -j 2`, one after the other, did not.

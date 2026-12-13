# Decision Log

Append new entries at the top of the relevant section. Never delete entries; mark them
superseded instead.

## Locked design decisions (v0.9)
- Wheel is 30 ticks / 6 slices / 5 ticks per slice (was 24). Enables a true centre tick.
- No Miss precision tier; "Miss" means the Miss slice only.
- Enemy jitter replaced by spin resistance (passive trait or Hub-sourced). Flip and
  Respin are blocked while resistance > 0.
- Flip mirrors the wheel across the horizontal axis (opposite slice to the pointer).
- Triggering: every pointer triggers its slice on End Turn. Pointer attacks hit every
  pointer of the target wheel. Satellites act as bodyguards.
- Resolution order: defensive → offensive → statuses, simultaneous.
- Three-layer progression: netrun / campaign / profile. Class unlocks are profile-level.
- Rank (runs survived) replaces veterans/Trace: wheel upgrades, netrun tier access,
  station bonus scaling. Survivors keep everything; difficulty scales to match.
- Heat is one campaign meter. Threshold events fire once; modifiers apply while at/above.
- City Grid is one shared map for netruns, territory and raids; cleared Sites are used up
  and become claimable.
- Armory (cap 6) + persistent deployed assets resolves the audit's persistence question.
- Mainframe gate: minimum 3 Exploits (Intel, Breach, Virus); extras weaken the boss.
- Story paths: 5–6 per corporation, hidden and random; beats unlock in Exploit order.
- REBEL_CELL (the handler AI) is the final unlock corporation at ICE 10 on all others.
- ICE difficulty: 20 cumulative levels, ICE 5 is the average-player tuning target.
- Visual baseline: three worlds (cyberdeck / wireframe / zine), Cell colour hot pink.
- Full voice acting; fully solvable combat preview; rewind with checkpoints at random
  events.

## Implementation decisions
_(Claude Code: add entries here as you make them.)_

### 2026-09-28 — Art pass (branch `art-pass`): designer rulings and orchestration
Governed by `docs/ART_BIBLE.md` v1.0; plan in `docs/ART_PLAN.md`. Presentation only.
1. **Branch:** the whole art effort lives on `art-pass` (from `8ddfa86`), merged into `main`
   at a date the designer picks. Workstreams branch from it as `art/w<n>-<slug>`; only the
   orchestrator merges them back. Commit and push `art-pass` regularly.
2. **Q1 card art (§16.1):** about 30 base illustrations tinted per type, plus unique art for
   rares and class cards. Briefs are written per effect family first.
3. **Q2 class accents (§16.2):** the §7.1 proposals are accepted as the token values.
4. **Q3 body face (§16.3):** IBM Plex Sans Condensed (OFL) is added for text blocks over 3 lines.
5. **Q4 HQ (§16.4):** the full DECK frame (monitor bezel, keyboard edge, cables).
6. **Q5 text scale:** the `Settings.text_scale` range goes up to 2.0 (an additive settings
   change; old settings files load unchanged).
7. **Q6 vector and concept art:** agents author SVG for baked art (logo, signs, badges,
   landmark glyphs). Concept images for painted-art briefs are made as **pixel art and vector
   concepts drawn by script** (Pillow/SVG, deterministic). They live under
   `docs/art_review/<W>/concepts/` and are never shipped as game assets without the
   designer's approval.
8. **Autonomy:** the designer reviews in parallel and asked not to be asked. The
   orchestrator answers open questions itself, logs each here citing the bible section, and
   keeps the bible's §16 list current.
9. **Review output:** every workstream writes its before/after stills, strips, contact sheets
   and a `README.md` (what changed, the §14 checklist, decisions, known gaps) to
   `docs/art_review/W<n>/`.

### 2026-09-28 — Art pass wave 1: W1 foundation, W6 VFX, W10 visual QA (merged into `art-pass`)
Review folders: `docs/art_review/W1/`, `W6/` and `W10/`. The baseline "before" pack is `W10/baseline/`; its full matrix is only local (git-ignored).

**W1 foundation (§3–§5, §15).**
- **Tokens and helpers:** the semantic, corp and class tokens, `hp_color`/`heat_color`/`contrast`/`over`, `CorpPattern`, `UiTheme.font_px` with the type scale and spacing tokens, and the IBM Plex body face with a `BodyText` variation. Views migrate their own call sites later.
- **MSDF:** on for every face, with `msdf_pixel_range` 16 so that 6–8 px outlines stay inside the field. The font `.import` files are force-tracked (`*.import` is git-ignored), and a test fails if MSDF is lost.
- **Numbers:**
  - Heat bands come from the config's MAJOR Heat levels; no copied numbers.
  - HP at exactly 50% is GAIN, and at exactly 25% it is WARN.
  - An unknown class gets the `TEXT_MID` accent.
  - Tracking is stored as a fraction of the font size.
- **Proposal for the bible (not applied):** +2% tracking rounds to 0 px below `heading`. §4.2's tracking could be given in px per step instead.
- **Orchestrator follow-up:**
  - The now-scaled HotButton pushed raid setup past 1280 px at 1.6. At `STEP_ICONS_SCALE` and above, Back to HQ now shows its icon only, with its words in the tooltip (the same pattern as the Grid's step buttons). The pass-12 width check asserts again instead of pending.
  - A wrapping row was tried first. It pushed the defence cards 1 px off screen, so it was rejected.

**W6 VFX (§8, §13).**
- **Reduce effects:** one `reduce_effects` global shader uniform, set by `Fx` from Settings, is read by every shader. The script-side zeroing stays too.
- **Removed and added:** `glow.gdshader` was unused and is removed. The new library shaders (`glass_blur`, `crt_overlay`, `paper_burn`, `glitch_dissolve`, `marker_stroke`, `halftone`) aren't yet wired into screens; W2, W7 and W8 do that.
- **Tier schema:** `UiMotionEntryData.tier` (T0–T4, default T1) is a schema change, logged here and covered by the smoke test. The limits live in `VfxTier`.
- **Flashes:**
  - `Fx.flash` defaults to T3, so a full-screen flash must pass T4 explicitly. It does nothing under reduce effects.
  - The stored `screen_flash` 0.45 and `victory_flash` 0.8 are clamped at runtime to 0.4 (T4) and 0.7 (T3).
  - Perfect and boss phase are now wheel-local bursts (`wheel_burst_perfect` 0.5 s, `wheel_burst_phase` 0.9 s, 70% peak).
- **Tier assignment:**
  - T0: loops and ambience.
  - T1: hover, focus and UI moves.
  - T2: hits, stamps, drops, buys, refusals and `raid_move`.
  - T3: Perfect, kill, phase, Heat band, claim, influence and VICTORY/DEFEAT.
  - T4: jack transitions and `screen_flash`.
- **Tier duration caps:** these bind only effects the FX layers draw. UI motion keeps §10's budgets; the 30 entries longer than their tier's VFX duration are listed in `W6/README.md`.
- **Proposal for the bible (not applied):** state in §8 that the duration column is for drawn effects only.
- **Hit shapes:** DEPLOY uses the attack slash. DEFEND and SHIELD share the hex plates. The crit's shattered glass replaces the star burst.
- **Orchestrator follow-ups:**
  - `Palette.AUTO` names the "use the element's own colour" default, so the static lint stays at zero for `combat_fx_layer.gd`.
  - `wheel_burst(..., pattern)` fills the phase ring with the boss corp's `CorpPattern`. W3 passes the pattern from `combat_scene`.
  - The shader lab's glass tint uses `Palette.SCRIM`.
  - Degenerate hit polygons (a slash on its first frame, a zero-size glow) are skipped. They raised a timing-dependent `indices.is_empty()` engine error in `test_anim_r3_combat`.
- **Open for W3:**
  - Miss static isn't triggered yet (`_land` needs `hit_vfx(..., HIT_MISS)`).
  - `slice_hit` should be called with the attacker's slice type.
  - `hit_shake` 3 px is over T2's 2 px; route it through `Fx.shake_px`.
  - `WheelView`'s hit flash goes through `Fx.request_flash`.
  - The attack slash is thin at its peak; scale hit size with damage.

**W10 visual QA (§13, §14).**
- **Harness:** `tools/visual_qa/` has 43 screens reached through clean states. Grey and deutan filters are made with Pillow by default (`--filter-mode shader` renders in-engine). Text scale is written straight into Settings, past the 1.6 clamp, until W9 raises the range.
- **Lint gate:** the static lint (`test_visual_lint_static.gd`, baseline `tools/visual_qa/lint_baseline.json`) fails when any file gains literal colours or font sizes. It never rises unless given `--reset`.
- **Runtime lint:** a report, not a gate, because it needs a renderer. It treats "from UiTheme" as a §4.2 step × text scale.
- **Top runtime lint offenders** (each owner's to-do list):
  - `terminal_window` fixed 14/15 px (W8);
  - the `fx.gd` "SAVED" label (fixed 14 px, contrast 1.6–2.9:1; W2);
  - `route_legend` shrinking to 9.8 px (W8b);
  - `crew_card` (W5);
  - clipped dialogue and `zine_note` text (W8).
- **Harness dependencies:** the harness calls some private members (`_panel`, `_show_current`, `_preview_card`, …). Screen owners keep them, or add public capture hooks.
- **City bake bug:** freeing a scene mid-bake raised a script error at `city_bake_cache.gd:183` (`_stop`). This goes to W7. It's likely also fixed by the ANIM-R5 city branch.

### 2026-09-29 — Art pass W9s: accessibility settings (merged into `art-pass`)
Review folder: `docs/art_review/W9/`. The text-scale 2.0 breakage table there is W3's and W8's to-do list.
- **Text scale (Q5):** `Settings.TEXT_SCALE_MAX` is 2.0. The 12 layout test scripts that don't fit at 2.0 yet check up to `LayoutScales.VERIFIED_MAX` (1.6, in `tests/helpers`). W8 raises that to `TEXT_SCALE_MAX` screen by screen, and the art pass isn't done until it equals 2.0.
- **Colour-blind (§12):** "remap corp and semantic hues" is done as a global LMS daltonize **correction** in linear light, on canvas layer 127, because Palette values are compile-time constants.
  - Patterns and glyphs stay the primary cue.
  - `off` means no layer at all.
  - W10's simulation filter sits above it, at 128.
  - Proposal for the bible (not applied): say "correct" instead of "remap".
- **High contrast:** `HighContrast.apply(theme)` makes filled theme boxes #000, keeps each state's tint as an opaque 2 px edge, and sets text to `TEXT_HI`, focus to 4 px `FOCUS`, disabled to `TEXT_MID`, and button edges to 3 px.
  - Views with their own `_draw` or colour overrides (paper, HUD tags, wheels, cards) must read `Settings.high_contrast` in their own workstreams: W2, W3, W4, W5, W8.
  - Proposal for the bible (not applied): state how PAPER looks in high contrast.
- **Reduce motion** is independent of reduce effects. It works through `Motion.camera_moves_allowed()`, `parallax_allowed()` and `page_transition_style()` (slide or fade). Consumers are W7 (city camera) and W8 (page transitions, map framing).
- **Resolve speed:** `x1`/`x2`/`instant`, via `Motion.resolve_time_scale()` and `resolve_instant()`.
  - Holding `resolve_fast_forward` (Shift / right stick) runs at 4×.
  - W3 wires it and must exempt the action from MotionSkip's "a press completes the motion" rule.
- **Pad glyph set:** `auto`/`xbox`/`playstation`/`switch`/`deck`. Auto-detect matches substrings of the joy name; Sony counts as PlayStation, and anything unknown is xbox.
- **Steam Deck:** the first-run default is `text_scale` 1.2 (`TEXT_SCALE_STEAM_DECK`). Test runs skip the device probe unless one is injected.
- **Deviation:** items 4–7 share one commit, because they share Settings' declarations.

### 2026-09-29 — Art pass W2: component library (merged into `art-pass`)
Review folder: `docs/art_review/W2/`. The component lab is `tools/design_lab/components_lab.tscn`.

**Focus (§6, §12)**
- `FOCUS` corner brackets (`StyleBoxBrackets`) replace the acid ring theme-wide.
- The 1.03 scale plays for **pad focus only**; mouse and keys get the brackets. Headless stays at 1.0.
- A focused plain row or menu line also colours its words `FOCUS`.
- High contrast thickens the brackets to 4 px. Orchestrator integration fix: `HighContrast.apply` now handles `StyleBoxBrackets`.

**Buttons (§6.4, §3.7, §4.2)**
- Only the named variants (Primary/`HotButton`, Secondary, Tertiary, Danger) size to label + 32 px. A plain `Button` keeps its 10 px row padding, because widening every button broke the HQ crew at 1.6.
- `MenuItem` text is at `body`, not `label`: at `label` the HQ menu pushed past the crew's two columns at 1.6.
- Disabled labels use `TEXT_MID`, because `DISABLED` is 3.9:1 on glass. The lock is a corner badge, so the button size doesn't change.
- `ConfirmDialog`: Yes is Danger, No is Secondary.

**Toast (§6.7)**
- The hold is the longer of 2.5 s and the stamp reading rule. `toast_note_hold` is retired but kept, because tests name it.
- The toast's tape is tilted; the note itself stays square.
- `Toast.spot` keeps the toast off usable controls and the prompt bar.

**Tooltips (§6.8):** 36 columns at every scale. `UiTip.for_input` replaces stray "click"/"drag" in pad text.

**Pad glyphs and colours (§12, §3.6)**
- Glyph auto-detect uses the first pad's name and falls back to Xbox.
- Glyph colours come from the §3.3 tokens.
- Asset and Daemon hues no longer use corp hues.

**Proposals for the bible (not applied):**
- Say "pad focus" for the 1.03 scale.
- Name `TEXT_MID` as the disabled label colour.

**To do for owners:**
- W3/W4/W8: switch `Palette.STATUS_GLYPHS` users to `StatIcon.draw_status`:
  - `combat_scene.gd` 2413, 2450, 2536, 2572, 3737
  - `wheel_view.gd` 1754, 1768
  - `zine_card.gd` 631
  - `codex.gd` 162
- W8/W3: replace the native controls with kit components. The call-site list is in `docs/art_review/W2/README.md`.
- W8: use `IconMark.attach(b, StatIcon.TRASH)` on real Delete buttons (the Danger X texture doesn't scale).
- W3: the RESPIN sticker's words overrun at 1.6.

### 2026-09-29 — Art pass W5: characters (merged into `art-pass`)
Review folder: `docs/art_review/W5/`. Briefs are in `docs/art_briefs/characters/` (24). Concepts are in `W5/concepts/`: 47 pixel-art busts, not game assets.

**Operatives (§7.1)**
- Eight class silhouettes and props in `Palette.class_accent`.
- The operative's tint is the accent lightened or darkened by 7%. At 12%, a dark Overclocker drifted towards Breaker's pink.
- Four expressions (`PortraitArt.Expr`; `Expression` is a native class name):
  - hurt adds two `HARM` scratches and a crack;
  - triumphant raises a fist;
  - flatlined greys everything, with a flat line.
- The closest class pair (Rigger/Botnet) differs by a mask distance of 0.142. The test's floor is 0.12.

**Polaroids and dossiers**
- The Polaroid caption is the rank ("RANK n", or "R n" when compact), so the name isn't repeated.
- Polaroid handwriting is set at `label` and steps down only to fit, never below `caption`.
- Dossier stats are icon + number fields, read-only from the campaign.

**Stamps:** FLATLINED stamps and low-HP glitch bars use `HARM` (they were pink). "ON <SITE>" stamps are ink.

**Enemies and bosses (§7.2)**
- Enemies fill the body with their corp's `CorpPattern`. Bosses also get a pattern halo.
- `Hologram` shows a bust, or a boss at 40% of the screen height dimmed to 0.5 behind its wheel.
  - The intro is T4. Under reduce effects it's a cross-fade.
  - The `crt_overlay` settings are scan 0.18, roll 0.12, flicker 0.02.
- Enemies with no corp (the summoned drones and the Mirror templates) get no brief of their own.
- Text under 12 px in the WIRE and MUGSHOT looks was removed rather than enlarged.

**Proposal for the bible (not applied):** §4.1 says handwriting is never under 16 px. That can't hold on the 60 px compact Polaroid, so suggest "16 px where the frame allows".

**Orchestrator merge:** W2's and W5's appended motion entries were combined, and `ui_motion.tres` was rebuilt from W2's version plus W5's three hologram entries.

### 2026-09-29 — Art pass W4: cards (merged into `art-pass`)
Review folder: `docs/art_review/W4/`. Briefs are in `docs/art_briefs/cards/`: 35 effect families and 12 unique cards. Concepts are pixel art, in `W4/concepts/`.
- **§6.3 faces.** Hand-size cards (112×148, unchanged) show a compact face: gem, title, 60% art and the band, with no rules text. Screens that must show every word (Modem, loot, deck view, detail at 288×320) show the full face.
- **No ellipsis anywhere (§4.3).** When text doesn't fit, the full face steps down in this order:
  1. the text shrinks one step;
  2. the art shrinks (floor 15%);
  3. the band is dropped;
  4. the card grows taller.

  Tested on all 71 cards at 1.0, 1.6 and 2.0.
- **Card type drives the card colour.** It comes from the first effect:
  - WHEEL (paper): moves wheels.
  - SYSTEM (black): defence, resources and buffs.
  - HACK (pink): damage, corrupt/parasite, breach, resistance strip and RAM drain.

  The colour no longer depends on hand position.
- **Riso stand-ins (§7.3).** Two inks, INK + `CELL_PINK`: key screen at 45°, spot at 15°, about 1.4% off register. Rares and class cards vary by a hash of the card id. Renders are cached, 2 per frame.
- **Art override.** `CardData.art`, an existing field that wasn't used, is now the final-art override. **No schema change.**
- **Rarity (§6.3).** Common is photocopy grain, uncommon a glossy die-cut sticker, rare/boss holographic foil (`shaders/foil.gdshader`, static under reduce effects). In greyscale, rarity also reads by pip (dot/diamond/star) and edge.
- **Cost gem** is `NOTE_YELLOW` (`CELL_ACID` is reserved for focus). A RAM refusal pulses `HARM`.
- **Motion constants.** Hover is 12 px + ×1.12 on `card_hover` timing. The ghost scale is 0.6. Both are named constants; there are no new motion ids.
- **Detail view (§2).** The paper card is taped *beside* a glass notes panel, never inside it. The notes never repeat the face text.
- **Orchestrator decision on W4's open gap.** In greyscale, paper and pink stock are hard to tell apart. Because §3.1 says colour is never alone, HACK stock gets a light diagonal hatch. This goes to W3/W8 as a follow-up: `zine_card.gd` is W4's file, and W4 has finished, so the orchestrator will apply it.
- **Orchestrator test fix.** `test_horizontal_pass19` now sets keyboard input itself. Earlier scripts in its shard leave the pad active, and the new shard layout exposed that (the hint showed "[LB]").

### 2026-09-29 — Art pass W7: city (merged into `art-pass`)
Review folder: `docs/art_review/W7/`, with frame times in `perf.md`.

**How it's built (§9.1, §13)**
- HDR 2D stays off. All the lighting is done in shaders, in one city composite with no screen copy: per-ink glow, three haze bands, wet streets, rim light, searchlights and territory light.
- The per-context grade is parametric (contrast, saturation, warmth, lift, dim and corp lean), not a LUT texture. Its values live in `content/config/city_look.tres`, a new `CityLookData` schema: logged, smoke-tested and self-validating.

**Dim and progress**
- A context's dim is the total darkening. The screen's own `NeonCity.dim` veil counts towards it, so combat is never darkened twice.
- Bible tension: §9.1 gives a 35% combat dim, but combat's existing veil is 0.55. The context total rules.
- Default campaign progress is the claimed + cleared weight over the corp's Site count, taken from `CityInfluence`.
- A city that follows the campaign reads Heat, territory and progress read-only. Explicit setters win.

**Territory (§9.3):** a lasting 40% wash as a `CELL_TURF` hatch, a hatch on claimed roofs, 3 spray tags per Site, and ground lean 0.06. This replaces the khaki.

**Blinks and life timing**
- Window and beacon blinks are floored at 3 s in the shader.
- Life timings live in `city_look.tres`, not `ui_motion.tres`.
- Bible tension: §8 wants a T0 period of ≥ 3 s, but §9.3 wants the FLAGGED rim flicker at ≤ 1 Hz. The flicker is a §9.3 state signal and is off under reduce effects, so it's kept at ≤ 1 Hz.

**Reduce effects:** no aircraft or drones, billboards hold on frame 0, searchlights stand still and the rim flicker is off.

**Performance (§13)**
- `crt_overlay` isn't used on the city, because it would add a second full-screen pass.
- Frame time goes up 12% (combat), 22% (grid) and 23% (title), missing the plan's 15% relative budget. **Orchestrator ruling: accepted.** The absolute cost is +0.2–0.8 ms of GPU at 1080p, and the worst scene is 4.9 ms (about 200 fps), well inside §13's 60 fps target.
- There are quality tiers 0/1/2, default 2. The Steam Deck first-run default should be tier 1; W9's final sweep adds that to `apply_first_run_defaults`. The Deck itself hasn't been measured.

**Bake fix:** the `city_bake_cache.gd` freed-painter bug (W10's finding) is fixed with `_alive_painter`. The ANIM-R5 city branch doesn't touch `_stop`. `git merge-tree` shows W7's `neon_city.gd` and `city_bake_cache.gd` hooks auto-merging with that branch.

**Screen hookups (to do)**
- W8b: `set_map_mode` on Grid, Route and Raid, and calm zones on the HQ and event pages.
- W8a: calm zones on the title panels.
- W3: `set_context(&"combat")` in place of `city.dim = 0.55`.
- Audio: sirens can hook `CityAtmosphere.state.hunted()`.

**Orchestrator tool:** new `tools/visual_qa/merge_shared_json.py` resolves the recurring merge conflicts in `tests/test_manifest.json` (the union) and `lint_baseline.json` (a three-way minimum).

### 2026-09-29 — Art pass W3: wheels and combat (merged into `art-pass`)
Review folder: `docs/art_review/W3/` (40 before/after sheets, class and corp bezel sheets, strips); the README lists 17 decisions.

**Wheels (§6.1, §7.1)**
- **Ownership by bezel:** the operative's bezel is stickered paper with a `CELL_PINK` rim and the Polaroid inset. The enemy's is its corp hue with the `CorpPattern` and a notched edge, and the W5 bust sits above it. `FOCUS` brackets mean target only.
- **Classes:** the eight bezels/hubs are pairwise distinct (tested). Ghost and Botnet move on a T0 loop.
- **HP arc:** 12 px on `hp_color`, a hatched `HARM` ghost, a two-stage drain, a heartbeat below 25%, and a 30% dim at 0.
- **HP number:** it sits under the arc on **every** wheel, not only on multi-needle bosses, so it's never under a needle.
- **Boss:** 120% with a taped nameplate, phase pips, the W5 hologram behind it and a T4 `BossIntro`. At a phase change the new needle draws on.

**The hub (§6.1, §4.3.4)**
- One stamp at a time (`HubQueue`).
- The hub's words each get their own row, in this order: inset, name, core, status. A row steps down to caption, then folds into the hub's tooltip. The inner ring's names run along its band, as 3-letter tags when they don't fit.
- W3 was sent back once for overlapping hub lines. It is fixed, and a test covers all 8 classes plus a boss at 1.0/1.6/2.0.

**Forecast and numbers (§6.2)**
- The "YOU TAKE/TAKES/BLOCKED" chips are gone from the operative's tag. One net line under its HP ("−3 ♥ (7 − 4)") equals the real result.
- Chips are `body`, not `label`, so one row holds the damage chips.
- Numbers: one per hit, `HARM` for a full hit or `WARN` with "7 − 4" for a partly blocked one. Overkill reads "(12 capped)". A fully guarded hit keeps its "0" equation, off the HP number.

**Layout and scale (§11, §12)**
- The NEXT plate reads "NEXT TURN 56". The bible's "−56" is read as a separator.
- "≤12% of the screen" is measured by area.
- Wheel lettering stops growing at 1.3, and the HP number stays at its 1.0 size, so wheels keep ≥70% of their size at 1.6/2.0.

**Resolve speed and dev pickers**
- Resolve speed works through `Engine.time_scale` during the replay. Instant shows the end state, and fast-forward is exempt from MotionSkip.
- The dev picker (TilePicker/Stepper) shows only when combat runs standalone.

**Open requests**
- W8b: the top bar is squeezed at 2.0.
- W5 (orchestrator follow-up): the Polaroid caption is clipped at 2.0 ("BREAKE").
- W6: `CombatFxLayer.stamp` could draw a StatIcon by status.
- W1: paper-ink variants of GAIN/HARM (OutcomeRow darkens them locally).
- W2: `StickerButton` grows very large at 2.0.

These go to the final sweep (W9/W10) unless a screen wave takes them first.

### 2026-09-29 — Art pass W8a: title family and shared glass (merged into `art-pass`)
Review folder: `docs/art_review/W8a/`. It includes a 43-screen regression sheet at 1.0 mouse.

**Baked art (§4.3 rule 5)**
- The logo and the NEVER SLEEP / TRUST NO ONE scrawls are original path-drawn SVGs (`tools/art/w8a_svgs.py`), rasterised at the size they're drawn.
- The scrawls are solid marker graffiti. They were sent back once because the first version was a hollow outline.
- The NEVER SLEEP subtitle shows in every locale except English.

**Title (§11)**
- The profile readout stays, but as a GLASS "UPLINK" of icon + number fields, so the page keeps exactly one PAPER note.
- The Continue glyphs are ink on the pink primary.

**Options (§6.5, §5.3)**
- A picker tile is a short name plus a meta line. A toggle has a short label with its description as a caption underneath.
- Every section is built once and shown at the largest section's size, capped by the room available. Its scroll view keeps side room for the pad focus scale and brackets. It was sent back once for clipping at 1.6, and a test now covers every row, tab, scale and input.

**Pause (§5.3):** narrow around its lines, and `MENU_SIZE` wide only while Options or the Codex are open.

**Shared APIs**
- `PageTransition.enter`, `open_modal`, `close_modal` and `after_modals`.
- `TerminalWindow.scroll_body` and `ZinePanel.scroll_content` (FitScroll + ScrollHint), and `empty_share()`.

**Orchestrator grant.** In `netrun_scene.gd` (W8c's file), LEAVE THE MODEM now sits `SP_M` under the REMOVE A CARD spinner instead of at the fixed `LEAVE_AT` y. Placing it under the window put it off screen at 1.6. W8c keeps this rule.

**Open items for W2 (final sweep)**
- `FitScroll`/`ScrollHint` can crash when content measures thousands of px tall for one frame.
- `TilePicker` should wrap long tile names.

**Known gap:** high contrast doesn't restyle the custom-drawn paper pieces (case files, receipts, badges). This goes to the W9 sweep.

### 2026-09-29 — Art pass WF: kit follow-ups (merged into `art-pass`)
Review folder: `docs/art_review/WF/`. This pass closes the open requests that W1, W2, W3, W5, W6, W8a and W9s logged against the shared kit.
- **FitScroll / ScrollHint:** a content height above 4096 px × text scale is treated as a pre-layout measure. It is waited out for up to 3 frames, then clamped. The crash itself still needs a windowed confirmation.
- **TilePicker:** names wrap at word boundaries onto up to 2 lines, stepping label → body → caption. After that the tiles grow, keeping one tile size per picker.
- **StickerButton:** the words yield before the sticker takes more than 0.2 of the page width. This is opt-in via `max_share`, and combat opts in.
- **Hand size (orchestrator):** `combat_scene.HAND_SCALE_MAX` is 1.15. Once the stickers were capped, the hand grew into their room at 2.0 and pushed the wheels under their 70% floor (§12).
- **Polaroid caption:** it steps down to caption, then abbreviates ("R n"; a name becomes first word + initials), then condenses to 70%. It never goes under 12 px and never clips.
- **Combat stamps:** `CombatFxLayer.stamp(..., icon)` now draws a StatIcon, and combat status stamps pass theirs.
- **New tokens (ART_BIBLE §3.3 row added):** `HARM_INK` #AB2E22 and `GAIN_INK` #396739. Both reach ≥ 4.8:1 on PAPER, PAPER_ALT, NOTE_PAPER and NOTE_YELLOW. They don't cover STICKER_PINK or NOTE_PINK. OutcomeRow, the CrewCard FLATLINED stamp, CaseFileCard's LOST and the toast's refusal mark use them.
- **High contrast on PAPER (ART_BIBLE §12 line added):** paper keeps its stock, words go INK at 7:1, edges are 2 px opaque INK, and tape and fills are opaque (`PaperInk`). This is applied to CaseFileCard, RunReceipt, AchievementBadge, Polaroid, Toast and CrewCard. CrewCard used to turn black; the orchestrator applied the change.
- **Steam Deck:** first run sets `Settings.city_quality` to 1 (additive setting; −1 means the look's default).
- **Tracking (ART_BIBLE §4.2 line updated):** tracking is now px per type step, via `UiTheme.TRACKING_PX`.
  - Anton: +1 at caption–title, +2 at heading/display, +3 at hero.
  - Mono caps: +1 at caption–label, +2 at title/heading, +3 at display, +4 at hero.

  No view calls `tracked()` yet; the W9 sweep does that.
- **Bug fixed on the way:** `RunReceipt.fields` raised a script error on the Stats page's run history.

### 2026-09-29 — Art pass W8c: netrun pages and run end (merged into `art-pass`)
Review folder: `docs/art_review/W8c/` (28 before/after sheets, a FLATLINED T4 strip, a shred no-reflow strip). Its README lists 24 decisions; the main ones follow.

**Loot (§11)**
- "Hover size" means at least `HOVER_SCALE`, filling the modal's row up to 1.4×.
- The picked card is stamped TAKEN (T2) before it flies.

**Modem (§4.2, §5.3, §6.7)**
- Chip tiles letter at text scale × 15/12, so W4's caption step draws at `body`.
- Two columns up to text scale 1.15, then one scrolling column. Known gap: its CARDS window is more than 25% empty at 1.6/2.0 (W9 sweep).
- BUY/SHRED stickers are always buttons, and the sign carries no decorative notes.
- Unaffordable means the paper is kept, with a DISABLED edge, a lock and "NEED n · HAVE m".

**Raid interlude (critique 28):** the asset is picked once per interlude, and each node row has its own "Deploy here".

**Events (§11):** a leading "SPEAKER:" is dropped from the event title and story, so the speaker plate is the only mention.

**Run failed (§11, §8 T4)**
- The grey is a desaturate-and-dim shader inside the run-end page, because W7 has no grey context. W9 sweep: add a `flatline` context to CityAtmosphere so it also covers the subtitle band.
- The sequence is `run_end_flatline` (2.4 s, skippable). Under reduce effects the end state shows at once.

**Overlaps with the unmerged ANIM-R5 netrun branch, to resolve at its merge**
- B1: shares `EventText` and `VC_CHARS_AFTER_SHAPING`.
- B3: keep `RunEndStage` and feed its `end_fate()`/`heat_reason()` into `stage.fate_label`.
- B5: the loot hold is extended by the stamp.
- B9: `_ahead_row` keeps its node names.
- B11: keep `SlotPicker` and take its SOCKET_TIP words.
- B4: `words_typing()` must ignore `RunEndStage`'s `Typing.META` tween.

**Open requests, for W8b or the W9 sweep**
- A generic `PageTransition.settle` hook: today the run end rides `Typing.META`.
- The price on UPGRADE and the marker circle reveal in `spinner_view.gd`.
- DeckView's "Left click / Right click" wording, and it running off the canvas at 2.0.
- The top bar is two rows at 2.0 (W8b).

### 2026-09-29 — Art pass W8b: HQ, new campaign, Grid, raid, maps, top bar (merged into `art-pass`)
Review folder: `docs/art_review/W8b/`. It holds 64 before/after sheets, strips of the ring swap and the crew stamp, and the README with the §14 checklist.

**Top bar and subtitles (§6.9, §5.2)**
- The top bar is always one row. Its height depends only on the text scale. Values step down instead of wrapping.
- From text scale 1.3, the tag labels, the page title and VIEW LOADOUT fold into tooltips.
- CARDS and DAEMONS show `FOCUS` brackets while a matching item is dragged (`HudBar.watch_drops`).
- The subtitle band is two lines above 1.0.

**Screens (§2, ruling Q4, §5.3)**
- The HQ gets the full DECK frame (`DeckFrame`, `DeckMonitor`). Other pages don't; they use the city's map mode.
- The raid setup re-lays out at text scale 1.3 and again at 1.8, so START DEFENSE is the one primary on its first screen.

**Words, maps and raid (§4.3 rule 3, §11, §10.2)**
- Wrapping is whole-word only (`AUTOWRAP_WORD`, including UiWrap). A chip grows rather than breaking a word.
- The raid map shows no tier pips. Its zoom floor is 0.36, or 0.2 at big text.
- Home hits that land together fly as one summed number.

**Edits outside W8b's files (minimal):** `raid_fx_layer.gd` and `ui_wrap.gd`.

**Handed to the final sweep (W9F)**
- Calls to add in `netrun_scene.gd`:
  - `hud.watch_drops(drops)`;
  - `route_legend.set_opened(...)` in `cycle_target`;
  - interlude START DEFENSE as `UiTheme.PRIMARY` with PLAY;
  - `city_overlay.corp_id` in the grid-zoom view.
- `crew_card.gd:107/126` uses WORD_SMART, which splits "BREAKE/R" at 2.0.
- The Polaroid's "R0" caption overlaps.
- The `spinner_view` hub name clips ("BREAKER COR").
- `dialogue.gd` `_fit_page` can shrink text below caption.
- The W10 runtime lint should measure scaled subtrees on screen and not measure contrast through modal scrims.
- The empty subtitle band is tall at 2.0.

### 2026-09-29 — Art pass W8d: campaign end (merged into `art-pass`)
Review folder: `docs/art_review/W8d/`. It has 8 before/after sheets, the WON and LOST T4 strips, and the landmark art sheet.

**WON (§11)**
- The target corp's landmark (a new 200×300 SVG per corp) tips 20° and sinks 10%, so its shape still reads.
- It is then crossed out by two `CELL_PINK` `marker_stroke` strikes at ±48°, followed by baked overspray.
- CORP DOWN appears in `GAIN` at hero size.
- The crew wall shows survivors TRIUMPHANT and the dead FLATLINED. The cards are taped, with fixed tilts within ±4°.
- The city leans from its current campaign progress to 1.0 (`city_lean` signal). A new campaign resets it to 0.

**LOST (§11)**
- The Cell's hexagon (a ring with an upward chevron) cracks in `INK` from the top, then the halves part.
- CELL BURNED appears in `HARM`.
- The grey reuses W8c's run-end grade.
- Survivors on the wall are HURT and the dead FLATLINED.

**Contrast (§2):** a full-stage GlassScrim sits behind the stage, because the stamp met the lit city at under 3:1.

**Story text (§4.2, §5.3)**
- Story text is folded at word boundaries to 70 characters. Plex is narrow, so a width limit alone let about 85 characters through.
- At 1.0 a long story scrolls inside its paper. At 1.6 and 2.0 the page stacks and scrolls; never a scroll inside a scroll.
- The full ICE records sentence is the receipt's tooltip.

**Motion:** `campaign_end_won` and `campaign_end_lost` (T4, 2.4 s, skippable).

**Merge note for main:** `main` has its own ANIM-R5 `show_end` (`81f1a5f`). When art-pass merges into main, keep `CampaignEndStage`.

**Open, for the W9F sweep**
- `CityAtmosphere.clear_campaign_progress()` is missing.
- The grey and the scrim don't cover the subtitle band or the prompt strip (the same as W8c).
- The runtime lint should clip by scroll view.

### 2026-09-29 — Art pass W9F: final accessibility sweep (merged into `art-pass`)
Review folder: `docs/art_review/W9F/`. It holds contact sheets of all 53 screens at 2.0 mouse, 2.0 pad, 1.0, grey, deutan, high contrast, reduce effects and reduce motion, plus the final runtime lint and the §12/§14 table (every item passes, with evidence).

**Text scale 2.0 is the verified maximum.** `LayoutScales` is gone, so every layout test now runs at `Settings.TEXT_SCALE_MAX`.

**Runtime lint findings at 2.0, mouse / pad:**

| Finding | Before | After |
|---|---|---|
| Font | 33 / 36 | 0 / 0 |
| Overlap | 34 / 71 | 0 / 4 |
| Clipped | 2 / 2 | 3 / 3 |
| Contrast | 76 / 101 | 7 / 5 |

Before covers 43 screens; after covers 53. The remaining findings are low-confidence (a mid-fade sticker, high-contrast button edges) or by design (the codex MORE BELOW tag).

**Decisions made in the sweep:**
- **§4.3.3:** a word that can't fit makes its label grow to the longest word. A width-driven font step-down was tried first and dropped: it looped the layout, and once filled the disk.
- **§5.2 / §10.5:** an empty subtitle band holds one line and grows once per screen, when the first line arrives.
- **§9 / §11:** `flatline` is an additive `CityLookData` context with an optional `lean` grade key. This is a schema change, covered by the smoke test. `CityAtmosphere.blend_context(ctx, mix)` and `clear_campaign_progress()` are new; a new campaign clears the lean. FLATLINED and campaign LOST both grey the whole city. The campaign end's scrim is HQ-level, full screen.
- **Motion settling:** `PageTransition.settle` calls `settle_motion()`, and the end stages no longer ride `Typing.META`.
- **Critique `55`:** the button reads "UPGRADE · n CYCLES", with NEED/HAVE in `HARM` when short. The marker circle draws on (`upgrade_circle_draw`).
- **§5.2.4 / §12 in fights:** the pad prompt bar sits in the status row with caption-size verbs. The Settings button hides on pad, and SEND IT draws its button glyph.
- **§12:** reduce motion also removes shake and turns the jack zoom into a cross-fade.
- **§6.10:** the raid playout and report map keys fold above 1.3.
- **§3.7:** the subtitle paper's speaker name is ink (pink read 2.3:1), and the pad prompt bar gets glass behind it.
- **Whole-word wrapping:** no `WORD_SMART` or `ARBITRARY` remains anywhere in `scripts/**` (tested). All mouse-worded strings have pad variants, and FocusTip filters out mouse words on pad.
- **Tracking:** `UiTheme.track_label` is applied to Anton and to mono caps labels.

**Open for the designer:**
- On a pad at 2.0, the SAVED toast can sit over an event's story for 2.5 s.
- Text drawn in `_draw` isn't linted, only checked by eye.
- Colour-blind support stays a daltonize correction (ART_BIBLE §12 says "remap").

### 2026-09-28 — Test suite: bounded waits
Tests that started a motion and then waited a fixed time (a timer, `wait_seconds`, a fixed
frame count, the wall clock) before asserting kept flaking under parallel shards (a few
were fixed one by one in "Test suite optimization" and "Animation pass — bake crash").
Audited every script under `tests/`; only the scripts that force live motion
(`Motion.force_live`) and the netrun scene test wait on motion (headless, everything
else shows its end state at once and waits frames only for layout). No game code changed.
- **Helper** `tests/helpers/bounded_wait.gd` (`BoundedWait`; not `test_`-prefixed, so GUT
  never collects it): `until(tree, cond, limit)` polls the real condition once a frame
  and gives up only after `limit` seconds of **game time** (the frames' deltas, the clock
  tweens and timers run on) **and** `MIN_FRAMES` (60) frames, so neither a few stalled
  frames nor many fast ones cut a tween chain short; it returns at once when the
  condition holds, so the generous `SLACK` (2 s over the Motion table's seconds,
  `motion_limit`) costs nothing on a passing run. `timed` returns the game time less the
  two longest frames (each link of a chain may end on an overshooting frame) for "ends in
  its time" asserts. `frozen_frames(tree, n)` runs `n` frames at `Engine.time_scale` 0
  for asserts that a motion is still under way after the layout's frames (the opposite
  flake: one slow frame finishing the motion first); layout, redraws and deferred calls
  still run. Existing view-side queries sufficed (`motion_busy()`, `_seq`,
  `PageTransition.running()`, `FlightFx.active_count()`, `WheelView.tag_flips`,
  `drop_t`, `banner_alpha`, `Fx.transitioning()` ...); no hook was added.
- **Converted** (assertions kept; each waits on the state it then asserts):
  anim2 `test_the_sequence_plays_out_by_itself` (both loops), `test_a_spin_ends_on_the_exact_core_tick`,
  `test_the_nudge_queue_never_desyncs_under_rapid_input`, `test_intent_tags_flip_only_when_their_content_changes`
  (counts `tag_flips`; was two frames then "flipping or mid-flip");
  anim3 `test_a_cancelled_drag_returns_the_card_to_its_slot`, `test_ram_chips_drain_with_a_tick_and_settle_on_the_state`,
  `test_the_hand_keeps_a_gap_while_a_card_flies` (frozen);
  anim4b `test_motion_plays_live_and_input_completes_it` (waits for the shred strips, not half the feed);
  anim5 `test_heat_pulse_fires_once_per_crossing_and_never_on_a_steady_value`, `test_a_netrun_move_ends_with_the_marker_on_the_chosen_node`,
  `test_an_asset_drops_onto_its_node_with_a_stamp`, `test_the_folding_key_slides_and_frames_for_its_folded_line`,
  `test_playout_ends_on_the_resolved_campaign_and_speed_scales_it` (frozen),
  `test_jack_transitions_never_show_both_scenes` (the reduce-effects fade drops its four
  overhead frames: two held frames and each fade's last);
  anim6 `_until` (all five timed motions; game-time ceiling instead of 10 s of wall
  clock), `test_end_state_layout_is_the_instant_layout_at_every_text_size`,
  `test_a_press_mid_entrance_completes_it` (frozen), `test_hq_idle_runs_live_and_rests_headless` (frozen);
  R1 campaign `test_a_second_press_during_the_jack_does_nothing` and
  `test_netrun_leave_buttons_ask_once_during_the_jack` (were unbounded loops),
  `test_saved_switched_off_shows_still_then_goes_at_once` (every alpha seen is 1 or 0,
  then 0; was two fixed looks), `test_a_heat_crossing_rolls_the_number_and_stamps_a_banner_then_goes`,
  `test_the_event_choices_wait_for_the_words` (frozen),
  `test_placement_loops_end_on_geometry_that_is_not_finite` ("returns at once" = the same
  frame, not under 500 wall ms);
  R1 combat `test_the_forecast_and_the_turn_wait_for_the_replay`, `test_the_result_holds_under_this_turn`
  (waits for THIS TURN itself), `test_a_number_travels_into_the_hp_counter_which_rolls_down`;
  R2 city `_until` (game time), `test_a_threaded_bake_builds_in_slices_and_lets_the_slot_go`
  (20 s of game time and 600 frames), `test_the_jack_says_where_it_connects_while_the_screen_builds`
  (was 240 frames), `test_an_asset_drop_waits_for_the_camera_then_lands_with_its_name`;
  R2 combat `_entrance` (both users), `test_held_choices_read_and_carry_a_typing_mark`,
  `test_the_entering_plate_never_hides_the_forecast`, `test_the_crt_roll_waits_for_the_glass_to_show` (frozen);
  netrun scene `test_a_whole_run_plays_through_the_scene_and_autosaves` (waits for the
  page after the combat end hold instead of 1 s).
- **Kept, marked `# fixed-wait-ok:`**: the 0.3 s / `SETTLE_WAIT` waits that only let
  motion run before a skip, `finish_all` or settle (anim2, anim3, anim4, anim4b, anim6
  game-state tests) and the resolver's performance bound (layout rules, best of 20
  batches; TECH_SPEC 10).
- **Suite rule** (`test_suite_integrity.gd`, `test_no_fixed_wait_gates_an_assertion`): a
  `create_timer(`, `wait_seconds(` or `Time.get_ticks_msec/usec(` in a test script is
  flagged when an assertion (`assert_*`, `pass_test`, `fail_test`, `pending`) follows it in
  the same test, or when it sits in a helper function (its caller asserts after it),
  unless the line or the comment line above carries `# fixed-wait-ok: <reason>`. Strings
  and comments are not code. Fixed frame counts are not flagged (a frame count is right
  for layout, and a rule could not tell the two apart); the review rule is in
  `docs/TEST_SUITE.md` ("Waiting on motion").
- **Left as is:** the R2 city multi-band Heat rise reads the banner at the first frame
  after each pulse; one frame long enough to carry the roll over both 25 and 50 would
  still miss the first banner (no flake seen). The combat scene's
  `motion_seconds_left()` measures wall time (game code; tests only use it for a limit
  plus slack).
- **Evidence** (969 tests; other agents ran Godot on the machine meanwhile): 10
  consecutive `python tools/run_tests.py -j 4` runs, all passing, 0 pending (176-305 s);
  5 consecutive `-j 8` runs, all passing, 0 pending (158-199 s); one more `-j 4` run after
  merging main; `tools/schema_smoke_test.gd` and `tools/validate_content.gd` pass. (Two
  last mid-motion looks, anim3 hand gap and anim5 playout, were frozen while the first
  `-j 4` run was under way; runs 2-10 and every `-j 8` run ran the final tests.)

### 2026-09-27 — Designer rulings on the open questions (resolved by the designer)
Answered by the designer as a numbered list against the open-questions digest. Defaults
accepted unless noted; the items that need work are scheduled in MILESTONES
("Queued passes").
1. **Late-campaign Grid labels** keep off other nodes' icons too (built in ANIM-R1).
2. **Grid at 1.6**: keep the folding map key, icon-only step buttons and LABEL_REACH 110 px.
3. **Subtitles outside combat** stay in the top band.
4. **Toasts** stay for refusals, saves and unlocks.
5. **Drag pick-up** is X / Space; A keeps each button's meaning.
6. **Recall** is a drop on CORE.
7. **Changed:** a drop on JACK IN does *not* start a run ("drag and drop to start is not
   intuitive"). Select the operative, then press JACK IN. Crew drags only select (ANIM-R1).
8. **Motion values** as chosen from the strips.
9. **Changed:** cards upgrade. Cards are in the shop and upgrades are a balance lever; a
   new horizontal pass designs and builds card upgrades (Queued passes).
10. **Changed:** players may rearrange wheel slices at any time outside combat (a new
    horizontal pass; Queued passes).
11. **Changed:** the daily run changes more than the seed. A horizontal pass builds a list
    of daily modifiers and tests that each one works (not exhaustive combinations).
12. **Pacing**: raise rewards slightly (not lower enemies); tune by simulation.
13. **Rigger at ICE 0**: a small buff to its hub or deck.
14. **Final Rack**: an extra Schematics payout; ICE 0 length is fine.
15. **REBEL_CELL difficulty**: leave the Mirror factor.
16. **Ghost**: leave until playtest.
17. **Rigger speed**: leave its Atk 16 slices.
18. **Changed:** each corporation unlocks differently. Beat Solace to open Meridian;
    Halcyon is bought with Schematics; REBEL_CELL opens after ICE X on each other
    corporation; Orbital's rule is set in the unlock pass (Queued passes).
19. **Meridian difficulty**: no change; the ICE ladder handles it.
20. **Boss stalls**: add a soft enrage.
21. **Solace**: no guaranteed Cleanse-type card.
22. **Enemy damage scaling**: leave 1.2 per tier.
23. **Patrol runs**: no cap.
24. **Schematics surplus**: add more sinks (boosts and unlocks).
25. **Confirmed as built**: Perfect-hook burst for every class, hooks repeat per resolution,
    alternatives cost 60 with no base unlock, the freeze cooldown, custom-handler Daemons
    not mirrored, and Meridian without raid music of its own for now.

### 2026-09-27 — Test suite optimization
The designer asked to look for overlapping tests and to speed up the suite (about 49 min
single-process for 858 tests, over 60 min on a busy machine). Details, the profile, the
coverage mapping and the commands: `docs/TEST_SUITE.md`.
- **The cost was the city, not the tests.** Profiling (GUT's JUnit times per test) showed
  that about 87% of the suite's test time was the headless neon city: its procedural geometry
  was rebuilt in GDScript (2-4 s a build) on every scene open, camera move and resize.
  Two test-run-only switches on `NeonCity`, both on only when the process runs GUT
  (`gut_cmdln.gd` on the command line) and off in the game:
  - `geometry_memo_enabled`: a built geometry is kept (at most `GEOMETRY_MEMO_CAP`, least
    recently used out), keyed by every input the build reads (seed, district, net mode,
    inks, face texture, cultures, exact creep and influence, colour, size and camera), and
    reused by a redraw with the same inputs.
  - `emit_triangles` off: the build skips emitting the triangles the dummy renderer never
    shows, and still places every roof, window light, trail, beacon and sign the overlays
    and tests read. `test_city_geometry_memo` builds every district, physical and net,
    both ways and checks the placed geometry is identical; it also keeps the drawing code
    running with triangles on.
- **Consolidation, coverage kept.** The four every-corporation Grid sweeps of H21-H24 city
  (50 settled Grids) are one sweep, `test_city_map_sweeps` (30 Grids: every corporation,
  text size 1.0/1.3/1.6, early and late), running every check the four made; the H21 and
  H22 route sweeps are one route sweep; the H23 SAVED-stamp screen sweep is covered by
  H24's. Every removed assertion is mapped to the test that keeps it in
  `docs/TEST_SUITE.md`. No UI sweep was sampled down: each corporation has its own Grid
  (per-corporation bugs have happened), 1.3 is `MapLegend.FOLD_SCALE`, early and late are
  different layouts, and after the city fix the whole sweep costs about a minute.
- **Isolation for parallel runs.** Under GUT, `SaveService.save_dir` is the run's own
  folder `user://saves/gut_<pid>` (removed when the run ends), as Settings already had
  `user://gut_settings_<pid>.json`; the tests' own temp files carry the process id. The
  parallel runner also gives each shard its own user:// (APPDATA / XDG_DATA_HOME).
- **Parallel runner and tiers.** `tools/run_tests.py` splits the scripts into N shards
  balanced by the times in `tests/test_manifest.json` (longest first), merges the JUnit
  results and fails on any failing test, crash, timeout or script that did not run (GUT
  skips a script that fails to parse and still exits 0). The manifest gives each script
  its tier: `fast` (the rule guards, every pure-core script and the cheap screen scripts,
  under 2 minutes) or `full`. The full suite stays required before work is declared done.
  `test_suite_integrity` checks every test script is listed once with a tier, holds a
  test, and that the fast tier keeps the preview, rewind, replay, RNG, wheel math, raid
  resolver, map generator and save guards.
- **Order and timing robustness** (shards run scripts in another order, and fast frames
  change timing): pad reachability now restores the pad state it switches on (it made a
  later key-hint test read "R3"); the anim6 motion checks and the anim5 jack fade measure
  game time less the longest frame, with slack of the motion's own length, instead of
  fixed waits or wall time; the anim6 event stamp compares with the row's own size (it
  caught the row mid-pop once frames were fast); the resolver timing takes the fastest
  of 20 short batches (same 300 turns, same 1 ms limit).
- **Result** (busy machine, 864 tests): one process 10-12 min (was about 49); the runner
  at N=4 about 4.7 min (median of three), N=2 about 7 min; the fast tier 1-2 min.

### 2026-09-27 — H24 combat: every drawn word translates once, text that fits at big sizes, turns that explain themselves
From pass 24 (both audits, a first-time player and a player who can't read English;
GAP_ANALYSIS H24). New standing rule from the designer: nothing is deferred. Every
finding gets a slice, and motion is now its own dedicated Animation pass.
- **Translate once**: the slice, aim and status words (`Palette.*_WORDS`), "YOU", SEND IT
  (drip lettering), the RAM bar, the Heat poster (WANTED, the ransom-note letters of the
  translated word, capped at `RANSOM_LETTERS_MAX`), "+N MORE", "? RANDOM STATUS", RESPIN
  and UNDO stickers, the aim hint and refusal toasts all go through `tr()`. Labels that
  get pre-translated text (the status line, the aim hint, the toast) and the combat
  stickers (`StickerButton.pre_translated`) don't translate it again. "%+d" keys became
  "%s" with `CombatScene.signed()`: Godot's pseudolocalisation override doesn't skip "%+d"
  and dropped the numbers.
- **Fit at big text**: the status line shrinks its font to its width (floor
  `STATUS_MIN_FONT`, re-entry guarded). The dev fight picker is one dropdown, so the line
  has its room in the standalone fight too. The aim hint sits above both the hand and
  the RAM row and shrinks to the room to the screen's edge. It is sized from its font,
  because a Label's minimum lags a font change by a frame.
- **HP block layout**: one `hp_layout()` places the HP number, the NEXT plate and the LAST
  TURN plate. Drawing, satellite tokens and satellite HP plates all use it. Tokens that
  would meet the block move beside it. Plates try sideways first under the disc and keep
  clear of the tag and the block.
- **LAST TURN** is a dark plate across the view's width. It first shrinks on one line to
  its text-scale-1.0 size, then takes a second line where the view has room, and only
  then goes smaller. The wheel keeps its size; a second reserved line had cost 10 px of
  radius at 1.6. The line also shows the RAM a new turn brings back ("RAM +4"), a
  satellite's or drone's block on its host ("GUARD +3 BLOCK"), and shield actually gained.
  `gain_shield` now reports the gain after the cap, with the request kept as
  `requested`.
- **Readable results**: a loss chip is followed by what block and shield soaked ("3
  BLOCKED", from a new `soaked` count in `CombatOutcome`). A hovered card or nudge puts
  "IF JOLT" / "IF NUDGE" first on the tag of the wheel it acts on. The hub tooltip says how
  the fight is won or lost. The tag tooltip explains the aim dots.
- **Hit-testing**: the nearest satellite or arrow within reach takes a click. At 1.6 the
  inner ring's arrow had answered as the outer one, and a drone beside an arrow took its
  clicks.
- **Hub names** shrink to their 1.0 size, then split onto two lines at the best space,
  and only then shrink further.
- **Toasts** (refusals and the respin note) sit at the foot of the right column under the
  subtitles, wrapped to its width. Over the hand they covered the cards (H21 had moved
  them off the HP arcs). They are re-anchored a frame later, when a wrapped label knows
  its height.
- **Aim line** is drawn under the UI root, so the wheels' HP and NEXT stay on top.
- **H23 wheel-size figures corrected**: 126 → 97 px was the standalone fight. In a run the
  wheel is 108 px at 1.0 and 81 px at 1.3 and 1.6 (75%). `BIG_TEXT_RADIUS_KEEP` is the
  bound the tests hold.
- Tests: `tests/unit/test_horizontal_pass24.gd`. Updated on purpose: pass-21 (the toast
  sits in the right column) and pass-23 (tokens measured against the real HP block).
  Views only, plus the shield event's amount: the balance numbers stand.

### 2026-09-27 — H24 city: a folding map key, runs that say what they give, one icon per concept
Pass-24 items K1-K8 (City Grid screen, map overlay, HQ mini-map, the icon set). Views
(`scripts/ui/kit/`, the Grid page of `hq_scene.gd`) and one pure preview in
`CampaignRules`; no rule or content change. This entry also answers the H23 city open
questions (the Grid at 1.6, the key's size, LABEL_REACH), removed from the list below.
- **The Grid at big text keeps its map (K1).** From text scale `MapLegend.FOLD_SCALE`
  (1.3) the Grid's key folds to one line, its MAP KEY button (StatIcon "more"); pointing at
  it or pressing it opens the rows over the map (pointer: they fold again when it leaves;
  press: until pressed again), and on a pad Y (`cycle_target`, prompt "Y Key" on the Grid
  at big text) does the same. The map is framed for the folded line (`MapLegend.fit_size`),
  so opening the key never reframes it. At 1.0 the key stays open as before (it took ~18 %
  of the map's height; at 1.3 about a third, at 1.6 over 40 %). From the same scale the
  step buttons show their icon only (PREV / NEXT keep "<" / ">" with the map icon of the
  Site they go to, Back to HQ its arrow), their words in the tooltip. Measured over all
  five corporations, early and after six runs: the Grid now keeps its own framing (city
  zoom 0.72, was ~0.4-0.57 at 1.6) at every text size.
  Labels are laid out inside the map area itself (`screen_rect` = the GridMapArea: below
  the top bar and the subtitle band, left of the column; "Kill-Switch Authority" sat at
  y≈86 on the top bar). A long name with no room on one line tries two lines
  (`CityMapOverlay.wrap_lines`) before it is left out.
- **LABEL_REACH stays 110 screen px, now measured, and it binds every label (K1).**
  Distance from a label's nearest point to its node, all Grid labels placed in the test
  above: x1.0 n=121 median 21 p90 67 max 98; x1.3 n=104 median 21 p90 75 max 76; x1.6
  n=89 median 21 p90 86 max 86. The one-line candidate rings reach at most ~91 px at 1.6
  (big icon 17 + gap 4 + two rings of a 31 px label + gaps), so 110 keeps every one-line
  spot and every placement measured, with room for an inward move; a two-line label's
  outer rings (up to ~135 px, seen before the cap) are now refused (`_free_spot` checks
  the reach too).
- **Every Site with room gets a label (K1).** The test checks, for every corporation,
  early and late, at 1.0 / 1.3 / 1.6, that no Site with a label to show is left out while
  a spot near it is free (`CityMapOverlay.unplaced_with_room`), labels never overlap,
  stay on the map area under the top bar, and within reach. Labelled of named Sites at
  1.6: 7-12 of 10-16 (the rest have tooltips, and the run rows light them, K4).
- **The step row stays in the column (K2).** The row sits in a MarginContainer that keeps
  it off the column's scroll-bar strip (Back to HQ reached x≈1275, past the windows'
  border); a button whose translated words are wider than the column takes its short
  form, and if still too wide wraps its words inside the column (`_fit_steps`). Tested
  pseudolocalised (accents, doubled vowels, fake bidi) at 1.0 and 1.6 with a raid pending.
- **GRID_FITS_MAX is 4 (K3).** The code has had 4 since H23; the H23 entry said 3 and is
  corrected (the code stands: four passes settle a 1.6 raid layout). A test reads the
  constant and the log.
- **Run rows say what clearing gives and risks (K4).** `CampaignRules.clear_preview(c,
  corp, cfg, site, lookup)` applies `on_run_completed` to a copy of the campaign (so the
  preview is the real result; tested for every open run of every corporation, early and
  late) and returns the Heat change, the Exploit, a raid queued, Schematics, the win, the
  Sites it opens and whether it becomes claimable. Under each RUNS OPEN NOW row a line of
  badges says it with icons (EXPLOIT, HEAT -n with the cooling icon, RAID, WIN, +n
  Schematics, OPENS n with the Sites named in the tooltip, CLAIM; "NO GAIN" for a
  patrol), and the row's tooltip says it in words. The ten opening T1 rows now differ by
  what they open. Hovering a row or giving it the pad's focus lights its node on the map
  (a paper ring with four ticks, and its name label even for an unnamed Site:
  `CityMapOverlay.hover_id`); pointing at a node lights its row (`node_hovered`, the row
  takes its hover look).
- **One icon per concept (K5).** Each map kind is a silhouette plus a symbol
  (`CityMapOverlay.KIND_SHAPES` / `KIND_SYMBOLS`, `icon_id`); no two kinds share a
  silhouette. The Heat reduction Site is a drop with a new StatIcon, COOLING (a small
  flame and a down arrow): the snowflake is ICE's only. The Modem shop is a price tag with
  the shop's bag (StatIcon SHOP), no longer the Exploit's diamond; the Exploit Site draws
  the Exploits StatIcon inside its diamond (as on the top bar); the Rack became a tall
  box (it shared the plain Site's hexagon). The key rows carry and draw the map's icon
  (`icon_id` meta), the HQ mini-map floats the same icons (it drew font glyphs ◈ ❄ ✦ ⌂),
  the Site card's heat badges use COOLING, and new StatIcons CLAIM (spray ring) and LINKS
  (Sites opened) serve the run rows. STYLE_GUIDE 4 lists the kinds. Words: the map
  screens use no SHD / shield wording (tested); the combat words DEFEND / ATTACK / EVADE
  are the ones to use there.
- **Grid icons never overlap (K6).** An icon's box now includes its tier pips (the pips of
  one icon sat on the icon below); a crowded icon takes the first free column beside its stalk
  at its height (ICON_FAN 0, +1, -1 icon widths; ±2 as well cost labels), then a step higher, up to
  ICON_STACK_MAX steps, then floats higher (up to ICON_STACK_LIMIT). Sideways first keeps
  a crowd low: stacking the taller boxes first pushed a Rebel Cell raid map at 1.6 past
  its frame (the H23 raid-framing test caught it). Same order, front to back, ties by node id. Tested: no
  two icon boxes overlap at 1.0 / 1.3 / 1.6 for every corporation, early and late.
- **Map words translated once (K7).** Words drawn with draw_string go through
  `CityMapOverlay.tr_word` (the TranslationServer): kind words, "CORE", the tier ("T%d":
  the letter translates, the number and pips carry it), the mini-map's labels and HOME
  line, the Site card's status badge and tag. Labels and buttons that get pre-translated
  text (key rows, run rows, the card's tag) have auto-translate off, so nothing is
  translated twice. Tested with pseudolocalisation on (and restored).
- **Mini-map labels keep off the Site blocks (K8).** The last-resort pass that let a label
  lie over other blocks is gone: a label shortens (name, "T2", the pips) or is left out
  (the Site keeps its tooltip). Tested against every Site's block and icon rect
  (`GridMapView.icon_rects`) at 1.0 / 1.3 / 1.6 for every corporation.
- Test expectation changed on purpose: pass21 city's "bigger boxes at a bigger text size"
  compares a label's height per line (a label may now take two lines at one size and one
  at the other). The H23 city test's label checks now also see two-line labels (still
  apart and in reach) and pass unchanged.
  Tests: `tests/unit/test_horizontal_pass24_city.gd`.

### 2026-09-27 — H24 screens: every word to the translators and translated once, a key that makes room, pages that carry words, lines that end with their screen
Pass-24 screens items S1-S17 (the audits, a first-time player and a player who can't read
English looking at the pass-24 storyboards, the scrambled one included). Views and tools
only: no rule, content number or balance changed.
- **The code's words reach the translators (S1).** `tools/export_text.gd` also exports
  every string literal passed to `tr`, `atr`, `TranslationServer.translate` or the new
  no-op marker `TextDb.mark` under `scripts/`, and every literal on a line ending in the
  marker `# TR` (words kept in constants: node words, map key rows, verbs): their English
  is the key itself (`TextDb.code_keys`, `TextDb.unescape`). `strings.csv` regenerated (the
  `.translation` is rebuilt by the import). **After merging another branch's new tr()
  words, run the export again** (a test checks every code key is in the CSV).
- **Signed numbers (S2).** `TextDb.signed(n)` ("+3", "-2", "0"); a translated line takes
  the number as `%s` (Godot's pseudolocalisation accents the `d` of `%+d` and the format
  broke). None of the H24 screens' translated lines has `%+`; the combat's
  (`combat_scene.gd`, `wheel_view.gd`, other owner) still do.
- **Translate exactly once (S3, S4), the rule:** a page translates its words where it
  builds them (`tr` for code words, `TextDb` for content) and shows them as given
  (`TextDb.shown_as_given`: auto-translate and tooltip auto-translate off for the page's
  tree). Applied to the HQ, Grid, raid setup and playout, the netrun pages but the fight,
  the title, the top bar, the pause and settings menus, the confirm dialog, the deck and
  spinner viewers, the Daemon tray, the raid playout panel, the MORE BELOW tag and the
  SAVED stamp. Parts that show their own fixed words as keys translate themselves
  (`TextDb.translates_itself`: the city agent's `MapLegend`, found by class name). Drawn
  words (Badge, ZineNote and ZinePanel titles, GraffitiTag, GraffitiScrawl, HudBar's
  title, CrewCard, route and raid map labels) come translated; kit parts that translate an
  internal key use `tr`, not `atr` (HudStats names, AssetCard HP/LEFT, StickerButton,
  ForecastStamp, BuyButton's verb, PadPrompts' verbs). The Modem sign draws its translated
  words in the cybernetic face when it has every letter (`CyberType.can_draw`), else in the
  display font. The route and raid overlays show the node tips the screens build as given.
  The REBEL_CELL tag on the title and start screens stays as the brand mark (not
  translated). `TextDb.t` / `ui` / `voice`: a key no catalogue has (a generated Mirror
  elite) gives the content's own text, pseudolocalised once, never the key
  (`TextDb.has_message`). Dialogue's speaker name is translated once (`speaker_name`), the
  name label shows it as given.
- **Late-campaign raid map (S5).** The raid key starts as the column at the map's left;
  when the nodes cannot fit beside it without zooming out past `RAID_MIN_ZOOM` (now 0.45,
  was 0.6), it becomes the Grid's strip key along the map's foot (`_use_raid_strip`), and
  the map is framed above it. The choice holds for the layout (`raid_layout_key`: text
  size, screen, network size), so redraws of the same setup keep it.
- **B-back (S6).** Only a pad's B (`InputEventJoypadButton`) leaves the Modem, the Grid
  and the raid setup; a keyboard's Esc is `ui_cancel` too and left when `open_settings`
  was rebound off Esc.
- **SAVED (S7).** `Fx.show_saved` places the stamp a frame later (a save runs before the
  new page is built: after a new campaign it sat on the Daemons button, stale geometry)
  and places it again every frame while it shows, so a pad prompt row or a late layout
  never ends up under it. `Fx.saved_screen` lets tests give the 1280x720 page.
- **Pager (S8).** `_wrap` takes the inline speaker's name as `lead`: a word that does not
  fit after the name fills the rest of the first line by characters, so page one always
  carries words (it showed "[SOLACE]:  …" alone).
- **Event (S9).** The choice column keeps `EVENT_RIGHT_GAP` (16 px x text size) from the
  screen's right edge. A choice that changes nothing shows a neutral empty-set mark and
  "no change" (`OutcomeRow.no_change`, kind `NO_CHANGE`) and says so in its tooltip.
- **Modem (S10).** Tiles lay out from `ZineCard.tile_parts`: the foot is the buy
  sticker's real height (`buy_room`), the icon shrinks (to `CHIP_ICON_SHRINK`) and centres
  in the room above the names, the effect lines fit between; shop tiles at 1.0 use the same
  layout when they carry a buy sticker. A shop card's corner chip mark is dropped under
  its buy sticker. The buy sticker's words go on two lines (verb over price) when one line
  would shrink under `TWO_LINES_BELOW` (85%) of the text size; slice tiles widen with the
  text as far as the SLICES window holds them (`slice_tile_size`). The shop items' effect
  text no longer carries an untranslated "firmware: " prefix.
- **HQ (S11).** From text scale `CrewCard.COMPACT_FROM` (1.3) dossiers are compact (the
  card grows only to `CARD_MAX_SCALE`, the Polaroid shrinks to 70%), so the crew sits side
  by side; every dossier fits the page view and is reached by the page scroll (mouse) and
  by focus (pad). The share code left the Pirate Radio note: it is in the note's tooltip and
  on the pause menu's seed line (`PauseMenu.code_line`).
- **Route (S12).** The route map is fitted into the area left of the ROUTE column
  (`fit_route_map`, at most `ROUTE_FITS_MAX` passes, never under `ROUTE_MIN_ZOOM`), as the
  Grid is. The Route Key lists what the node colours mean (here, next, later, visited, the
  corporation's). Each route choice says where it leads ("Fight > Event · Shop") and its
  tooltip what it pays (the fight's Cycle range) and what is after it: the enemy is rolled
  on entry, so what differs between two fights is the route beyond them.
- **Title (S13).** Continue is one word, with the saved campaign as a line of stat icons
  under it (`IconLine`: the corporation, Heat, ICE, runs, the state), the tooltip in words.
  Supersedes H23 S12's "left as is": the storyboard's title shows its own private slot
  (`title_scene.continue_slot`), created before the title shot, so it matches its HQ.
- **Raid setup (S14).** Defence cards carry a pictogram (crosshair: it shoots; snowflake:
  it holds threats; a lure: it pulls their routes) and a one-line effect built from the
  asset's numbers ("HITS 4 x2 · REACH 1", "HOLDS 2 STEPS", "LURES, PULL 3";
  `AssetCard.effect_of`). RUN THE RAID is START DEFENSE (and `ui.raid_intro`). The HQ badge
  and the DEFENSE LOADOUT title both read `armory_words()` ("ARMORY 3/6": assets waiting in
  the Armory, not those deployed, of its room) with the same tooltip.
- **Screen-tied lines (S15), the rule:** a line may be said with a `scope` (a screen); it
  ends when the player enters another screen (`Dialogue.enter_screen`, called by every
  page change), queued or showing; lines without a scope (Heat thresholds, raid warnings
  from a run, barks) play out. The briefing and the jack-in line belong to the route, the
  event text to the event, the Rack line to the loot, run end lines to the run's end, the
  raid warning to the raid setup.
- **Top bar (S16).** HudStats draws small captions before tag groups ("CAMPAIGN" at HQ;
  "CAMPAIGN" then "THIS RUN" in a run), each with a tooltip, outside a fight; every tag has
  a tooltip.
- **Whole text on focus (S17).** Loot stickers now carry `FocusTip` (the Modem's had it)
  and a tooltip with the name and the whole description. The combat hand's cards are the
  combat owner's.
- Notes for the other owners: the combat's translated lines still use `%+d` (use `%s` and
  `TextDb.signed`); the city files' constant words (`CityMapOverlay.KIND_WORDS`,
  `CityLayout.KIND_TIPS`) can take the `# TR` marker to be exported (the Grid page wraps
  them in `tr` already).
- Tests: `tests/unit/test_horizontal_pass24_screens.gd`. Updated on purpose: pass23's raid
  words test expects START DEFENSE; pass23's zero-outcome test lets the neutral "no
  change" item through; pass23's combat translation test uses a locale of its own (the
  English catalogue now holds the code's keys and answered first); `test_settings_extras`
  awaits `Fx.show_saved()` (placed a frame
  later).

### Motion pass
Motion choices (ANIMATION_HANDOFF 5), newest first. Timings live in
`content/config/ui_motion.tres`; each entry below says what was picked and why.

#### 2026-09-28 — Animation pass — ANIM-R5 combat
The fifth fix batch of the Animation pass review, combat part (items 1-13 of fix agent A).
Views only: no rule, no schema field changed (one new motion id is data). Every call below was
the implementer's (the standing rule: nothing deferred). Tests: `tests/unit/test_anim_r5_combat.gd`
(full tier). Strips recaptured in `docs/timeline/motion/` (CHOSEN on top, a variant under it,
quantized to 128 colours; raw frames never entered the repo): `combat_outcome` (new),
`resolve_sequence`, `enemy_break`. Every visual change was checked in windowed Movie Maker
captures (`netrun_scene --demo-combat --demo-end=lose|win|hover`, new dev flag; the lab's
`send_lose` for `defeat_stamp`), logs free of ERRORs.
- **1 the outcome at its beat.** The state is final at once, but a SEND IT that ends the fight
  now holds its outcome (`_outcome_held`) until the replay lands it: the status line's VICTORY /
  DEFEAT, the next-step button (SEND IT stays, spent, until then), the Heat poster, and in the
  netrun the top bar (HP, CYCLES, CARDS, RANK, BANKED, VIEW LOADOUT) and the run's report (its
  DISPATCH line) wait for `outcome_landed` (as the raid feed gates Heat, H11). The outcome lands
  at the end beat but never before every HP roll of the resolve has ended (`outcome_time`: DEFEAT
  stamped while the HP still read 1); a skip or the replay's end lands it too; reduce effects and
  headless show it at once. The VICTORY / DEFEAT bark moves to that beat.
- **2 a lost fight looks lost.** The operative's disc goes dark under a DEFEAT stamp with a
  skull that stays until the fight is left (`WheelView.flatlined`; `defeat_stamp`, new: 0.3 s
  BACK out from 1.6x; it replaces the transient DEFEAT word). The next step after a loss says
  JACK OUT (the netrun names it; `TextDb.mark("JACK OUT")`) in paper lettering without drips
  (SEND IT's pink drips read as the fight going on). No "hurt" bark on the hit that flatlines
  (`hurt_bark_due`). The FLATLINED summary page's words are the netrun screens' (agent B).
- **3 LETHAL by the HP.** The 6 px red cross over the hub (it struck through the name and read
  as "disabled") is gone. A turn that takes a living wheel (the operative's or an enemy's) to 0
  turns its NEXT plate solid red with a skull and LETHAL (tooltip "LETHAL: this turn takes you /
  it to 0 HP."), readable without colour; the plate shifts left rather than leave its view. The
  operative's tag says DEFEAT once (the DOWN chip beside it is merged into it, ranked first).
- **4 ticks off the words.** A held forecast keeps `tick_room` at each chip's end and the tick
  sits there (`chip_layout`); tested at 1.0 / 1.3 / 1.6 that no tick meets its chip's words.
- **5 a dead enemy never acts.** The engine resolves simultaneously (GDD 2.2) and is unchanged;
  the replay reorders its beats (`ResolveBeats.doomed_first`): a wheel that goes down in the
  resolve plays its own actions (and its satellites') before the hit that takes its HP to 0,
  keeping their order, each marked `same_moment`; every `hp_after` is recounted in the new
  order (the end HP is the engine's; tested). **Decided:** reorder rather than mark "same
  moment" with a badge: the replay then reads cause before effect with no new words.
- **6 NO DAMAGE off the name.** `stamp_slot(text, icon)` checks the stamp as drawn (tilted) fits
  above the name inside the hub; when it can't (BLOCK / SHIELD lines push the name up) it stands
  beside the HP number, in the NEXT plate's place, which is empty while a replay plays.
- **7 was → now.** A hover (card, nudge arrow, RESPIN) that changes a tag shows what it said
  before on the tag's tape, "WAS" and the old title and chips struck through (where IF YOU SEND IT
  stood), and in the tag's tooltip ("Before this play: ..."). **Decided:** the tape, not a row of
  its own: the tag keeps its size (a new row had no room under the screen's top at 1280x720).
  The "YOU PLAY X" chip isn't a change (`play`).
- **8 tags that say who gets what.** A random status chip says who gets it ("☠ YOU GET
  CORRUPTED" / "☠ GETS CORRUPTED"), and its odds follow a lead chip "ON A RANDOM SLICE:"; an
  AFFLICT names what it puts on whom on its own tag ("PUTS ☠ CORRUPTED ON YOU", from the
  replay's beats, in the colour of whose win it is; `afflict_chips`).
- **9 translated once.** Every combat tooltip is translated where it is built and shown as given
  (`shown_tip`: the status line, Settings, the Heat poster, SEND IT, the portrait, the cards,
  UNDO, RESPIN, the RAM bar, the wheels' `_get_tooltip` with TextDb names, the tag tooltip's
  lines, the random / respin chips, "Guarded by"). The tutorial's titles and texts are keys
  (`# TR`), filled in and then pseudolocalised once (its {placeholders} survive the scramble);
  Next / Skip tutorial / Finish and its title translate. A scan test flags any `tooltip_text = "`
  or `_get_tooltip` `return "..."` literal under `scripts/ui/` that isn't tr'd or `# TR`; it
  found two outside combat, fixed minimally: the Daemon row's empty tooltip and the spinner
  pads' "%s\n%d CYCLES". strings.csv re-exported (RANDOM SLICE dropped).
- **10** `_for_continue` asks `MotionSkip.button_at` (shown, not covered, the clicking button
  in its mask): a right-click on the next step during the replay is consumed like any press.
- **11** The Perfect inversion's two frames are one-shot connections to the scene's own method
  (dropped with the scene; the tree is checked before the next), no `await` on a freed scene.
- **12** STYLE_GUIDE 5.2's icon row uses the ANIM-R4 notation (sword 6 − shield 5 = 1); 5.2 gains
  "The outcome at its beat (ANIM-R5)".
- **13** Reduce effects for the R4 combat motions tested: no replay (so no side / attacker gaps),
  nothing busy, no card forecast hold, the RAM refill at once without a float, loot taken with no
  hold.
- New id (data; REQUIRED_IDS and the lab's `send_lose` demo): `defeat_stamp`. New dev flag:
  `netrun_scene --demo-combat --demo-end=win|lose|hover` (demo run only).
- Test expectations changed on purpose: `test_anim_r3_combat`
  `test_after_a_win_the_next_step_replaces_send_it_at_once` (the next step shows once VICTORY
  lands, not at the press); `test_anim_r4_combat` exports "ON A RANDOM SLICE:" (RANDOM SLICE gone).

#### 2026-09-28 — Animation pass — ANIM-R4 combat, input and screens
The fourth fix batch of the Animation pass review, combat, input and screens part (C1-C7).
Views only (no rule, no schema field changed; new motion ids are data). Every call below was
the implementer's (the standing rule: nothing deferred). Tests: `tests/unit/test_anim_r4_combat.gd`
(full tier). Strips recaptured in `docs/timeline/motion/` (CHOSEN on top, a variant under it,
quantized to 128 colours; raw frames never entered the repo): `resolve_sequence` (both rows),
`number_float`, `enemy_break`, `card_play`, `loot_pick`.
- **C1 LOOT / CONTINUE translated once.** The netrun names the next step with the key
  (`TextDb.mark("LOOT")`), the drip lettering translates it once where it draws it, and the
  tooltip is that translation shown as given (`TextDb.shown_as_given` on the button). A
  DripButton measures what it draws: `lettering_room` is the source word's width or the
  translation's at the smallest size, whichever is wider, and `drawn_width` is the words as
  drawn (tests: under pseudolocalisation and with an "xx" catalogue). Found on the way and
  fixed the same way: LEAVE THE MODEM, the graffiti tag and the graffiti scrawl (they arrive
  translated; `draw_drip_text(..., translate)` false draws them as given).
- **C2 one press rule everywhere (`MotionSkip.verdict`).** IGNORE while a PauseMenu is open
  (the motion plays on; the press is the menu's), PASS for a press that works the screen,
  CONSUME otherwise. Applied to PageTransition, FlightFx, DropLayer, the route move and the
  combat replay (Typing, Dialogue and the raid playout already followed it). `works_ui`
  trusts the hovered control when it holds the point (a button under a panel is not
  clicked), requires the clicking button in `button_mask` (a right-click works no left-click
  button) and searches rects only when nothing hovered holds the point. **Decided:** the
  replay keeps the presses on the fight's own controls (`replay_keeps`: SEND IT, the
  stickers, the hand): such a press ends the replay and does nothing else, so a double tap
  never plays the next turn blind (the next-step LOOT / CONTINUE still works at once).
  `MenuMotion.works_menu` passes the Settings key; a menu behind an open pause menu leaves
  it its presses. STYLE_GUIDE 5.1 says so.
- **C3 leaks and orphans.** `SettingsPanel.show_section` frees what a section made (labels,
  the Controls grid, the note, Reset: queued, Reset calls it from its own press) and the
  built widgets waiting off the tree go with the panel (`NOTIFICATION_PREDELETE`); tested
  with Options opened and closed five times (node and orphan counts unchanged).
  `_build_hand` frees the old cards at once (queued only while a card's own press or a drag
  is being handled). The pass23 / pass24 tests call the scene script's statics instead of
  instantiating the scene for them.
- **C4 nudge key hints** (`WheelView.arrow_hint_rect`): above the arrow as before unless that
  touches the tag (at 1.3 / 1.6 a two-row tag reaches past the arrows), then beside the arrow
  on its outer side, then under it; `layout_violations` reports a hint on any tag.
- **C5 motion numbers in the table**: `hit_line_flight` (0.6; was the inline 0.5),
  `ride_swap` (0.45), `ride_shrink` (0.6), `ride_perfect` (1.35), `break_crack` (0.22),
  `modem_sign_strike` (0.45), `modem_sign_flicker` (0.25). Kept inline and documented as
  drawing, not motion: the tick's radius share (`TICK_SHARE`), the crack line's alpha and
  width, the flicker's lit chance, the equation's spacing. STYLE_GUIDE 5.2's "stamps
  BLOCKED or EVADED on impact" now says what the replay does.
- **C6 SEND IT for a beginner and a non-English reader.**
  - a. Beats carry their `side` and `wheel_source`; the schedule makes the first projectile
    of the other side wait until every HP roll so far has ended and every hit has landed,
    plus `resolve_side_gap` (new, 0.35 s), and another attacker on the same side (a drone
    after its wheel, a satellite after its host) wait `resolve_attacker_gap` (new, 0.15 s)
    after the last arrival. The engine already orders the operative, its drones, then each
    enemy and its satellites within a pass, so nothing is reordered (the HP a beat shows is
    the engine's order's). Turns with hits from both sides run longer (any press skips).
  - b. A hit's number, its equation and its HP change appear only at the impact (they did;
    now tested for every kind). The source slice is the landing of the needle's own
    resolution (`_landing_for`, a SHUNT / MIRROR neighbour resolves as a second entry under
    one needle), and the projectile leaves from that slice's band right under the needle
    (`needle_slot_spot`; the slice's middle when a neighbour rule resolved the slice beside it).
  - c. One notation everywhere: `hit_equation` (sword and the raw hit, minus the shield or the
    evade mark and what it took, = what got through; `CombatFxLayer.draw_equation`) is the
    mark where a guarded hit strikes and the LAST TURN icon row (no arrow; an HP change the
    hits don't explain follows after a dot). Any soak (block or shield) wears the shield
    glyph (DEFEND). What gets through pops fresh in the hub `hit_absorb` after the impact
    and travels; the raw number no longer morphs into it and no separate guard number shows
    for a soak. The raw hit value rides every projectile, the enemies' included.
  - d. Colours were already by side (acid, red), checked for drones too. The projectile is
    seen: `hit_line` 0.45 s (was 0.3) flying 60 % of it (0.27 s, was 0.15 s), a bigger head
    ringed in paper so the acid shot reads over the operative's acid wheel.
  - e. After a card or a respin that turns a wheel the forecast tags hide until the turn
    lands (`_card_hold`, released by the spin's end or a skip; `play_turn` / `play_pointers`
    return when they land). **The "MISS · half power" tag with a 14 hit was a demo
    artefact**: the lab's `numbers` demo played made-up beats over a live fight whose own
    forecast said MISS. The demo now plays a real SEND IT (the Breaker's ring makes its own
    hits pierce, so the guarded hit is the enemy's: a fight where the enemy hits, the
    operative given a block of a third of that hit, lab only, the forecast refreshed), so the
    tag says what happens. Regression test: over three enemies and three seeds the tag's landing
    slices equal the resolve's (no preview≠result found).
  - f. A status lands as its glyph in green (good for you) or red (bad for you:
    `WheelView.status_good_for_you`; OVERCLOCKED and ENCRYPTED help their slice's owner,
    CORRUPTED and PARASITE hurt it), and the slice's mark, its landing ring and rim and the
    tag's status chips wear the same colours; the slice's tooltip starts "Bad for you:" /
    "Good for you:". A random status's chip says which and whose ("☠ CORRUPTED · RANDOM
    SLICE", red on your wheel, the note in the tag's tooltip).
  - g. DEFEATED and its skull wear the beaten wheel's own colour (`defeated_color`); VICTORY
    stands in the room above the first enemy's disc (`room_above_disc`, fitted there by
    `CombatFxLayer.word_fit`), never over the crack.
  - h. A refusal ends any RAM float (it read as a loss; NEED / HAVE says it); the turn-start
    refill floats "+N RAM" in cyan (`ram_refill_float`, new); the float starts above the
    count's words and rises from there (`spend_rect` never meets `label_rect` at 1.0-1.6).
    The lab's refusal demo no longer floats the RAM it set to 0.
- **C7 screens.** The loot page stays, inert (a blocker, focus released), until the offers not
  taken have fallen inside its window (`loot_reject`; a press lands them and the page goes),
  then the route shows: they floated over the route map. The loot's graffiti tag shrinks to
  fit the loot row (`GraffitiTag.fit_width`, down to 22 px) and draws its words as given. A
  focus tip never folds under 20 columns (it folded to 16 at 1.6: a word a line); a crowded
  one tries the screen's top and bottom edges and corners, then steps its lettering down
  (0.85, 0.72 of the tooltip size) before covering anything, and keeps off the MODEM sign. A shop card's text keeps clear of its BUY sticker's flap (its reach
  is in `buy_room`). A price refusal under a tag narrower than its words wraps at its dot
  (NEED 53 over HAVE 5). An event's story types within 0.8 s (`event_type`, new: 0.02 s a
  character, the whole text within its amplitude; `Typing` caps any entry with an
  amplitude) and its paper is as tall as its words (no 200 px floor).
- New ids (data; REQUIRED_IDS and lab demos): `hit_line_flight`, `ride_swap`, `ride_shrink`,
  `ride_perfect`, `break_crack`, `modem_sign_strike`, `modem_sign_flicker`,
  `resolve_side_gap`, `resolve_attacker_gap`, `ram_refill_float`, `event_type` (188
  entries). Retuned: `hit_line` 0.45 s. Lab: `send_both` (both sides hit), `numbers` is a
  real SEND IT.
- Words (exported once, strings.csv): RANDOM SLICE, Good for you: %s, Bad for you: %s, +%d
  RAM; dropped: RANDOM STATUS.
- Test expectations changed on purpose: `test_anim_r1_combat` and `test_anim2_combat_motion`
  (the budget allows the arrival waits and the side and attacker gaps; the shared-predicate
  check accepts the verdict), `test_anim_r2_combat` (the hit's equation where it struck,
  no raw number in the hub, the HP number after `hit_absorb`), `test_anim_r3_combat` (the
  guard is in the equation; the icon row's `dealt`; the MODEM sign's shares from the table;
  the continue button carries the key), `test_horizontal_pass23` / `pass24` (the script's
  statics without an instance).

#### 2026-09-28 — Animation pass — ANIM-R4 city, raid, heat, route and HQ
The fourth fix batch of the Animation pass review, city, raid, Heat, route and HQ part
(H1-H11). Every call below was the implementer's (the standing rule: nothing deferred).
Views, save three small data additions named where they are (H4 the resolver's events carry
the threat's content id; H5 `HeatThresholdData.id`; H11a Heat events carry `before` /
`after`): no rule changed. Tests: `tests/unit/test_anim_r4_city.gd` (full tier, 14 tests), a
no-crew / raid-pending HQ case in `test_pad_reachability` and the rules' new forms in
`test_suite_integrity`; expectation changes at the end. Strips recaptured in
`docs/timeline/motion/` (CHOSEN on top, a variant under it, the whole screen at 0.4,
quantized to 128 colours, raw frames deleted): `raid_playout`, `influence_spread`,
`heat_pulse`, `jack_in`, `route_pulse`, `asset_drop`.
- **H1 the HQ menu by pad.** `UiFocus.link_layout` read a horizontal container as one row
  (a control per child: the menu column gave only City Grid, whose down led to the Black
  Market; RAID PENDING, Scrub Heat, Codex, Settings and Save were left to Godot's geometric
  search, which found none of them with no crew alive). Now a horizontal container whose
  children hold more than one row each is a block of columns: up / down walk a column item
  by item, left / right cross to the same row (clamped) of the next column, a column's last
  item goes down to the block below (its first up to the block above). A container whose
  children are one row each links as before (every other panel's paths unchanged). Tested
  with no operative alive, with and without a raid pending, at 1.0 / 1.3 / 1.6.
- **H2** the feed names operatives (`operative_word`: the roster's name; "an operative" when
  unknown), never "op_1 returns to the reserves"; tested with an operative stationed.
- **H3 one raid verdict.** `RaidVerdict` holds the words: ALL HOLD only when the raid costs
  nothing (home loses no integrity, no node Disabled or Seized), else the losses one per line
  in the words the nodes' labels and stamps use ("HOME -5", "1 DISABLED", "1 SEIZED"), and
  CAMPAIGN LOST when home falls. "HOME HIT" is gone (it sat beside home's "HOLDS" banner):
  home's loss is its number everywhere, and the map's banner is "HOME -5 · HOLDS" / "HOME
  HOLDS" / "CAMPAIGN LOST". The setup's and the interlude's forecast stamps, the playout's
  resolved stamp, the report's stamp (it said BREACHED for a raid home never felt: now the
  resolved verdict stamp) and the forecast's tooltip use it; `ForecastStamp` draws a verdict
  of several lines (one per loss) and shows a composed verdict as given (translated once).
  Swept over every corporation x every home variant x ICE 0 and 20 x three setups (150
  raids): the forecast's verdict is the result's, ALL HOLD exactly when nothing is lost.
- **H4 threat names translate.** Every resolver event naming a threat carries
  `threat_content` (its ThreatData id; the names were parsed from the English log line and
  run through tr, which had no key); the feed, the playout's markers and the node tooltips
  read `TextDb.t(ThreatData, "display_name")`.
- **H5 Heat consequences.** `HeatThresholdData` gains `id` ("heat_25"; schema change, logged
  here, `validate` requires one, unique; the smoke test checks it): its `event_text` has the
  key `HeatThresholdData.heat_25.event_text`, exported. The texts are whole sentences ("The
  corporation raids the Cell. While Heat stays at 25 or more, elites are more frequent.", not
  "Raid. While Heat stays at 25 or above..."); the poster reads them through TextDb.
- **H6 the Heat banner.** It says the Heat now, the band and where the band starts: "HEAT
  30 · NOTICED (25+)" ("HEAT 5 · COOL" below the first threshold). The band word under the
  number follows the number shown (`shown_band`: it said NOTICED while the roll still showed
  21). The banner is laid out in its room (`banner_layout`, worked out once per change): the
  wanted poster's header, the small poster's paper under its bar (the combat poster is 170 x
  134: its banner spilled 23-63 px over the Daemon row at 1.0-1.6); the words keep one line
  down to 12 px, then wrap at " · " and at spaces, a word too long for a line broken between
  letters, down to 8 px; the consequence shrinks with them and goes to the tooltip only when
  even the floor would not fit; a short small poster takes its bar too. The whole tilted box
  (sub-lines included) is tested inside its poster and its room, never over the number, with
  a long German translation, at 1.0 / 1.3 / 1.6, and in a live fight above the Daemon row.
- **H7** the map tooltips' sentences ("You are here.", "Raid: %s.", "Threats here: %s.", the
  kind names...) are keys translated once where the tip is built; the overlay shows its tip
  as given.
- **H8 integrity rules.** Frame lambdas: tests/ and tools/ are scanned too (the anim5 test's
  held lambda is a method now); a connect whose line ends open ("process_frame.connect(" with
  the `func` on the next line) is read with the lines after it; `Signal(obj, "process_frame")
  .connect(func` is caught; string literals are emptied first (a test's quoted example is not
  code). Fixed waits: an awaited `tween_interval`, `Timer.new()` / `wait_time`, `OS.delay_msec`
  / `delay_usec` and `get_unix_time` are caught; an interval nothing awaits (one that keeps a
  sequence running) and a sleep inside a poll's lambda (load, not a wait) are not; an inner
  class's methods are functions of their own. No false positive on the code base.
- **H9** B6's colour claim corrected in place (acid is at least 40 degrees of hue from every
  corporation, Meridian's orange the nearest; it said "furthest"), and in `Palette`.
  `CHANGE_FADE_SHARE` (1/3 inline) is `forecast_change_fade`'s amplitude.
- **H10 performance** (this machine's display, 1280x720, RX 6700 XT; min / median of 5 runs,
  the baseline aa51ad2 measured in the same session, the machine busy with other test runs):
  - the Grid opened from the HQ page (`--demo-grid-open=150`): 136-170 ms, median 149
    (baseline 243-268, median 255; R2 measured 161). What its frame spent (instrumented): the
    Grid's music built on the main thread 59 ms (now built ahead on the worker pool:
    `AudioDirector.prewarm_music`, from the HQ page, the Grid and the route), the open runs'
    clear previews 44 ms (`CampaignRules.clear_preview` copies the campaign per Site: now
    cached by the campaign state's hash and worked out ahead on the HQ page, a Site a frame);
    the re-open 94-109 ms, median 101 (baseline 129-146);
  - the route after a jack at 1.6 (`--demo-grid --demo-anim=jack_in`): its 58-72 ms frame
    was the route view's bake landing, ~14 ms of it a GPU texture made and filled to copy the
    bake's viewport into; now the viewport is kept (never updated again) and shown as it is
    (`BakedTexture.held`): the landing frame 54, 56, <50, <50, <50 ms over five runs (before
    58-67 here, the baseline 54-89). No frame after the cover lifts over 50 ms in three runs of
    five; the rest single frames of 51-85 ms not tied to the map (the machine's load: frames
    before the jack showed the same). The jack itself is longer by design with a raid queued
    (the RAID INCOMING stamp's 1.2 s).
- **H11 a raid reads true.** The top bar's Heat and RAIDS change with the line that changes
  them (`RaidPlayoutPanel.event_shown`: Heat at its "Heat +5 for the lost raid: 1 → 6." line,
  RAIDS at the raid's end line and at a threshold's line that queues one); the Heat line says
  from and to (it said "now" with the campaign's final Heat: "+5 ... now 5" from 1; the Heat
  event carries `before` / `after`); a threshold crossed gets its own line with what it brings.
  A hit's line says the HP it really took and where it left the node ("Wearable Telemetry
  Farm takes 5 damage: HP 30 → 25."), the numbers the map's labels and floats show (a hit stops
  at 0, as the map's numbers do). A threat token stands on an opaque dark halo with a paper rim
  (its red glow over a pink node read pinkish): tested at WCAG's 3:1 for non-text on every node
  colour. RAID INCOMING is a stamp of its own under CONNECTING: large amber Anton (34 px x the
  text size) in a ruled box, tilted, naming the corporation ("RAID INCOMING" over "SOLACE
  BIOSYSTEMS"), held `raid_incoming_hold` 1.2 s (a reading time: under reduce effects too).
- **H11 b the drop and the forecast.** A landed defence sends a pulse along the threat road
  from its node to CORE (`forecast_road_pulse` 0.55 s, the road as threats take it: the Grid's
  next hops to home), then the forecast numbers it changed rise; CORE's label and its float
  show the same number (tested). Every forecast change reads "45 → 50 ▲" (green, a gain) or
  "50 → 45 ▼" (pink); the raid setup's, the interlude's and the report's HP badges and the map's
  result tags read "a → b" too. Share Tech Mono has no arrows: text that writes one (a
  badge, a map tag, the raid feed) uses `Palette.mono_arrows()`, a FontVariation over the file
  with Anton as its fallback (the file is untouched). Only that text: a first try gave every
  mono text the fallback, which raised the face's line height and broke 28 layout tests.
- **H11 c the route.** A move shows the new choices as it starts (`view_choices`: while the
  entered node plays, the nodes it leads to): the map's [1] / [2] labels and the ROUTE
  window's buttons (rebuilt in place; the old ones hidden and freed, one of them is the button
  pressed) at once, the marker travelling the link (never on a choice: tested along the move);
  the walked route stays as a faint solid trail (the Cell's pink at 0.4, 2.2 px). The capture
  demo is a real move now (the demo run stands on its first node, then moves on).
- **H11 d territory.** A CLAIMED / SEIZED stamp takes the first spot round its Site (above,
  below, right, left) whose tilted box covers no node label or icon (`NeonCity.stamp_rect`,
  the map's `stamp_avoid_rects`), the least covered when all do: it hid "Patch Distribution
  Node". The side panel's "RAID SETU" and "PRICING MEMO AR" were the ANIM-R3 strip's crop, not
  the game: the strips now show the whole screen, and a test checks that no word of the Grid's
  and the raid setup's side panels is cut at 1.0 / 1.3 / 1.6.
- **New ids:** `forecast_change_fade`, `raid_incoming_hold`, `forecast_road_pulse` (the lab
  plays each).
- **Expectation changes:** `test_anim5_map_motion` (the verdict is RaidVerdict's; the held
  lambda is a method), `test_horizontal_pass20_screens` (the verdict; "HP a → b"),
  `test_horizontal_pass22_screens` (no HOME HIT: home's loss is "HOME -N"),
  `test_anim_r3_city` (the jack note names the corporation), `test_pad_reachability` (the HQ
  case added), `test_suite_integrity` (the new forms and false-alarm cases).

#### 2026-09-28 — Animation pass — ANIM-R3 city, raid, jack, heat and route
The third fix batch of the Animation pass review, city, raid, jack, Heat and route part
(B1-B13). Views only (no rule or schema field changed). Every call below was the
implementer's (the standing rule: nothing deferred). Tests: `tests/unit/test_anim_r3_city.gd`
(full tier, 18 tests) and a lambda-rule test in `test_suite_integrity`; expectation changes
listed at the end. Strips recaptured in `docs/timeline/motion/` (CHOSEN on top, a variant
under it, quantized to 128 colours, raw frames deleted): `raid_playout`, `influence_spread`,
`heat_pulse`, `jack_in`, `route_pulse`, `asset_drop`. Measured on this machine's display
(1280x720, RX 6700 XT, Vulkan Forward+) with `tools/design_lab/profile_frames.gd --timeline`.
- **B1 the jack's first frame.** Two causes, both fixed. (1) The HQ's JACK IN built the run
  (`RunManager.start_run`: the map, the session, its autosave: ~44 ms measured in place) in
  the frame the cover started; now `RunManager.go_to_netrun(before_switch, site_id)` runs it
  at the scene switch, under the opaque cover (at once when no jack plays: tests, reduce
  effects' fade, switching off), and the cover names the Site from its id before the run
  exists. (2) The cover's and the Heat distortion's shaders compiled on their first draw:
  `Fx._warm_materials` draws both, invisibly (progress 0, intensity 0), for `WARM_FRAMES` (2)
  frames at start. Measured (`--demo-grid --demo-anim=jack_in`): before, the jack's frame
  took 92 ms (f94); after, no frame over 50 ms from the press to the switch (the switch
  frame itself, 148 ms, is under the opaque cover, as before).
- **B2:** `_hold_connect` is a reading time, not an effect: it holds under reduce effects
  too (the fade showed CONNECTING ~2 frames); only the entry switched off skips it.
- **B3 route twins.** "(same as N)" now means the same whole road: `subgraph_signatures`
  interns, from the last layer back, each node's kind, Heat and the multiset of its
  successors' signatures (linear, no unfolding), and `choice_twins` compares those. Checked
  against a plain recursive comparison on 60 generated maps (every same-layer pair; some
  real twins, and pairs the old next-layer label called twins that now differ). A choice
  that is not a twin shows a row under its button: its entering Heat as an icon and number
  (it was only words) and the icons of what only it reaches further on (Elite, Shop, Event,
  Rack, Heat: `choice_differences`, the kinds some but not all choices reach), each with its
  word as a tooltip; the map label carries the Heat too.
- **B4 never an empty map.** While a view bakes, NeonCity draws the city's silhouette on a
  layer of its own (`CitySilhouette`, under the veil): each building's footprint cell from
  the placement (`_front_of`, cheap; the buildings are not built) as a dim lifted block with
  a faint outline, from the view's middle outward, `SILHOUETTE_BUDGET_USEC` 8 ms a frame
  until every lot is known (the first Grid frame shows the middle; ~1 s fills the rest). The
  veil draws it too, so a landing image fades in from the silhouette, not from black, over
  `city_bake_fade` 0.8 s (was 0.35 s: the arena "popped in" mid-fight). A first attempt drew
  roofs (`placed_roof`): too slow per lot (the view filled over seconds) and it re-laid the
  maps each redraw (it drew on the view, whose redraw emits `rebuilt`); a deferred redraw
  from inside a draw looped in one frame. Both avoided by the layer and `_process` stepping.
- **B5 raids read true.**
  - One verdict per node: every node's stamp is its resolved outcome (`nodes[id].outcome`,
    the word its label says); home gets no stamp: its verdict is the banner ("HOME -5 -
    HOLDS", "HOME HOLDS", "HOME BREACHED" when the campaign is lost). The old code stamped
    home BREACHED whenever it lost anything, beside a label that said HOLDS.
  - Numbers: one per hit, the integrity it really took (a cascade or a hit on home stops at
    0); the hit that disables a node shows what was left, a Site seized with integrity left
    shows its loss, so a node's numbers add up to its before - after (checked for every
    corporation, three setups each). Node numbers rise on the node's right, a shot's on the
    threat's left (the -4 on the threat standing on CORE sat on home's -5), stacked when
    several show at once, drawn over the stamps.
  - The banner is placed clear of every stamp, node label and icon and inside the map
    (`banner_rect`: above home, below its bar, left, right, the least covered), so at 1.6 it
    no longer covers the stamps and labels; it stamps on `raid_result_banner`'s delay (now
    read: 0.2 s) after the last outcome flips, fading in over `stamp_fade_in`'s share.
  - The RAID FEED speaks in translated sentences with display names (`feed_line`: CORE, the
    Site's name, the threat's and defence's names), never an id ("Turret at t1_a"); the end
    is "Raid over after 2 step(s). Threats destroyed: 0. Reached home: 1. Disabled: 0.
    Seized: 0."; a Heat line only when Heat moved.
  - The playout page shows whole at once (no page entrance: its first frames were a dim,
    half-drawn map).
  - A landing defence falls 56 px (was 24) from x2.2 its size (`asset_drop_grow`), its stamp
    ring is thicker with a pink flash, and each forecast number it changed rises off its node
    ("25 > 30", green when better, pink when worse; `forecast_change` 1.4 s, fading over its
    last third); the HQ passes the forecast before the change (`forecast_values`).
  - The mid-run raid interlude is set up like the raid setup (the raid's warning, the dashed
    forecast stamp, HOME a > b and STOPPED badges, a badge per node with HP now > after and
    the outcome word) instead of a form of text lines; `--demo-interlude` opens it. The jack
    into a run that opens on it says "CONNECTING TO <SITE>" and "INTERRUPTED: RAID INCOMING"
    (`jack_note`: a raid queued on the campaign).
  - The jack's dissolve is a calm wave from the CRT: `jack_dissolve` (spread 0.9 of a cell's
    turn from its distance, 0.1 from its hash; each cell fades in over 0.08 of the progress)
    instead of scattered hard cells (spread 0.6, a step) that read as corruption.
- **B6 territory.** The CLAIMED / SEIZED stamps draw on the map's top layer, over the
  labels, right over their Site (`MARK_LIFT` 26, was 70 up a leader); the district is hatched
  (`MARK_HATCH` 9 px, alpha 0.5) over a 0.2 wash, and the lasting tint is 0.45 (`influence_tint`,
  was 0.3). The Grid's Site card rebuilds in place when a claim is seen (`refresh_site_card`):
  CLAIMED with the claim mark, no CLAIM offer. **Colour:** the Cell's territory (claimed Sites,
  its links, the tint, the marks, the spray ring and the key's rows) is `Palette.CELL_TURF`,
  the Cell's acid #D4FF00, never `cell_pink` (pink is damage and hits everywhere). Acid
  (hue 70) is at least 40 degrees of hue from every corporation's colour: Meridian's orange
  #FF8C1A (hue 30) is the nearest, at 40; Solace's mint 74, REBEL_CELL's red 73, Orbital's
  pale blue 159, Halcyon's violet 178. (Corrected in ANIM-R4 H9: this entry first said acid
  was *furthest* from every corporation, which is wrong for Meridian.) Hue alone does not
  carry it, so every territory mark carries a non-colour cue (spray ring, hatch, stamp word).
  STYLE_GUIDE 2 and 5.3.
- **B7 Heat.** The crossing's banner no longer sits on the number: on the wanted poster it
  covers the WANTED header and mugshot, on the small poster it hangs under the bar; it fades
  after its hold as before. Its colour is the band's warning (amber NOTICED, orange FLAGGED,
  red HUNTED), with a drawn eye before the words; the band's consequence (the threshold's own
  text) is under it when it fits and always in the tooltip. Long translations wrap to two lines
  (at " - ", else the middle space) before the lettering goes under 12 px (it was one line
  down to 8 px, 168 px in 164).
- **B8 route framing.** The route fits the whole route down to `ROUTE_FIT_FLOOR` 0.4 (icons
  keep their screen size), else the part the player decides on (where they are and the next
  choices), inside a `ROUTE_MARGIN` of 36 px x the text size; the you-are-here marker stands
  at the street before the first node (`here_at`: it was drawn nowhere at a run's start) and
  is kept in frame.
- **B9 cleanups.** `net_creep`, `net_creep_recede`, `corp_creep.gdshader` and the Fx creep path
  are gone (REQUIRED_IDS, the table, the lab); the lab's heat demo is the local pulse;
  `--demo-text-scale=` no longer saves the player's settings; `raid_result_banner`'s comment
  says what it does and its delay is read; the banner's fade-in share comes from
  `stamp_fade_in` (was `u * 3.0`); the drop's camera wait is `asset_drop_wait` (was
  DROP_WAIT_MAX); HeatPoster's `mouse_filter` is set in `_init` (it sat after a return).
- **B10 bakes.** `CityBakeCache.drop_stale()` (on every request and when the slot is wanted)
  drops queued bakes whose every waiter is gone and stops a building one (its slot given back:
  records carry `holding`): the HQ's Grid and playout prebakes no longer hold the one build
  slot after the jack into a run. A bake's coroutine checks its own record (`is_same`), never
  just the key (after `shutdown` a new request for the key has a record of its own).
- **B11 lambda rule.** `frame_lambda` now reads `<sig> .connect ( func`, `connect("<sig>",
  func` / `connect(&"<sig>", func`, `Callable(func` and a lambda held in a variable of the same
  script and then connected (`frame_lambda_lines`); method callables (and bound ones), other
  signals, comments, awaits and disconnects pass.
- **B12 orphans.** `PadPrompts` freed its old labels with `queue_free` after removing them:
  a text size change relabels twice (changed, hints_changed), so a page torn down in the same
  frame left 6 orphan Labels. They are freed at once now. **Not mine, seen in passing:**
  `test_netrun_scene.test_resume_restores_the_identical_run_mid_combat` leaves 5 orphan hand
  buttons (combat) and `test_accessibility.test_settings_panel_toggles_write_to_settings` 49
  (the settings panel's controls): both pre-existing, left to their owners.
- **B13.** SAVED keeps off the screen title (`HudBar.title_box`) and window titles and, when
  every edge spot covers something, searches a grid over the whole screen (`SAVED_INNER_STEP`
  40 px) (at 1.0 the least covered edge spot was over UNDO). The Grid's side column ends above
  the first run row it would cut (`ScrollHint.snap_rows`: the room under the view takes the
  cut row's height at the top of the content). The snap is worked out at most once a frame
  and `SNAP_PASSES` (3) times per page: unbounded, the room it set brought a scroll bar in or
  out, which rewrapped the rows it had measured, and the layout chased itself through deferred
  calls until the message queue ran out (`test_city_map_sweeps` crashed with signal 11 in the
  full run); a re-entrant refresh is refused too. The Site card also rebuilds only when what it
  shows changed (`refresh_site_card` compares the card's Site and status).
- **New ids:** `asset_drop_wait`, `asset_drop_grow`, `forecast_change`, `jack_dissolve`.
  Removed: `net_creep`, `net_creep_recede`. Retuned: `asset_drop` 56 px, `city_bake_fade` 0.8 s,
  `influence_tint` 0.45, `raid_result_banner` delay 0.2 s (now read).
- **Expectation changes:** `test_anim5_map_motion` (home's stamp is gone: the banner; the
  creep), `test_anim_r1_campaign` (the creep; the mark's colour), `test_anim_r2_city` (the
  outcomes stamp every node but home; the Heat banner's width is its widest line),
  `test_horizontal_pass20_city` (territory colour), `test_suite_integrity` (the rule's
  helper renamed `_frame_code` next to the bounded-wait rule's `_code_of`).

#### 2026-09-28 — Animation pass — ANIM-R3 combat, input and screens
The third fix batch of the Animation pass review, combat, input and screens part (A1-A8).
Views only (no rule, no schema field changed). Every call below was the implementer's (the
standing rule: nothing deferred). Tests: `tests/unit/test_anim_r3_combat.gd` (full tier, 33
tests); strips recaptured in `docs/timeline/motion/` (CHOSEN on top, a variant under it,
quantized to 128 colours; raw frames never entered the repo): `resolve_sequence` (with a
second CHOSEN row: an enemy hit soaked whole), `number_float`, `enemy_break`, `card_play`,
`drag_buy_card`, `loot_pick`.
- **A1 drone numbers.** `numbers_for`, `_play_beat`, `_source_spot` and `hit_color` look a
  combatant up in the state the resolve ends on when the state it started from doesn't have
  it (a drone deployed, a satellite launched mid-resolve): its hits fly in the operative's
  colour and its HP changes show at its token. The "every HP change has exactly one number
  of its size, and a combatant's numbers add up to its HP roll" sweep now runs every class
  (8) against every enemy in content (seed 3, three turns; spawned combatants start from
  their spawn HP), and a live `_play_beat` check finds a Botnet drone deployed and hit (or
  hitting) in the same resolve.
- **One press rule, third revision (A2-A4, `MotionSkip.works_ui`).** Outside menus too, a
  press that works the screen completes a motion and passes on: a focus move, the Settings
  key, accept on the focused usable button, a click on a usable button (the hovered one,
  else the topmost button under the point). Only presses aimed at the motion are consumed.
  - A2 the raid playout: such presses pass (so keys and the pad walk to Skip and 1x/2x/4x,
    now named `Speed1x`..., and press them); while a PauseMenu is open (group `pause_menu`,
    `MotionSkip.pause_open`) every press is the menu's; any other press skips one step.
    `_for_own_button` stays as the ANIM-R2 name for `works_ui`.
  - A3 ambient typing (`Typing`) and the Dialogue subtitle: a press shows the words whole;
    one that works the screen passes on (the first click on City Grid or JACK IN while the
    pirate radio types, accept on a focused button); a click on the words or a key that works
    nothing is consumed. An event's held choice still only shows its words on that press (its
    hold is released a frame later), so E1's pad flow is unchanged.
  - A4 `MotionSkip.consume(node, event)` hands the event to `Settings.observe_device` (the
    old `_input` body) before marking it handled: a pad press that ends a motion switches the
    prompts to the pad. Every helper passes its event.
- **A5 the result never shows mid-roll.** `_show_result` first lands every number still on
  its way (`CombatFxLayer.arrive_all`), ends every HP roll on its value
  (`WheelView.finish_hp`) and sets each wheel to the HP its resolve ends on. **Decided:** the
  snap, not slack in the table (slack shortens the hold and still loses to a long frame).
  Tested with every frame of the replay stalled 12 ms.
- **A6 SEND IT legibility (the naive reviewers' final push).**
  - a. A hit that gets nothing through shows where it struck (the arrowhead on the HP ring,
    or the token): its glyph (a shield when soaked whole, the evade mark when evaded) and "0"
    in a small box (`impact_mark`, new: 0.6 s, pops from x1.5). A wheel all of whose hits
    were soaked stamps ALL BLOCKED on its last hit's impact (the schedule marks that beat),
    NO DAMAGE still at the result; both carry a drawn mark (a shield over the empty-set sign,
    `CombatFxLayer.GUARD_NULL`). The red projectile to the HP ring with its arrowhead was
    already there (ANIM-R2); checked in the new `send_block` lab capture.
  - b. The forecast stays through the replay: the tag showing when SEND IT is pressed (the
    end-turn preview, never a hovered card's) is held on its view (`replay_tag`); each chip
    names the beats that make it happen (`ForecastTicks.filter`: kinds, source, target) and
    ticks (an acid check disc on its top-right corner, `forecast_tick`, new: 0.18 s from x1.6)
    once its last beat has landed (a hit on impact, an HP change once its number has settled);
    a chip no beat makes (RAM, Heat, odds) ticks when the result holds. The tape then reads
    THIS TURN (the plate caption is used only when no tag was held), and the tag fades
    (`forecast_fade`, new: 0.25 s) as the wheels turn on, before the next forecast flips in.
    **Decided:** a tick, not a strike-through (a struck line is harder to read and, preview =
    result, no line is ever contradicted); nothing is struck.
  - c. The riding number shows the aim: at half power the slice's own value rides first and
    shrinks into the dealt value marked ½ ("12" -> "6 ½", `RIDE_SWAP_SHARE` 0.45 of the flight,
    to x0.6); a PERFECT landing rides x1.35. `ResolveBeats` beats carry `source_tier`.
  - d. A projectile never launches before the last HP-changing hit's number has entered its
    counter (`ResolveBeats.arrive_after`: impact, absorb, `number_to_hp` hold and travel;
    `beat_timing().arrive`); one HP roll per hit (`play_hp` ends a running roll on its own value
    first). Turns with several hits now run longer (any press skips).
  - e. A guard is a glyph and its number from the blocker: the wheel's own guard under its
    hub lines (shield "5", "+3" block, "+1" evade), a satellite's or drone's beside its token;
    no "N BLOCKED" word badge in the replay (LAST TURN keeps the words).
  - f. An icon row left of each HP number after a turn (sword 6 -> shield 5 = -1; "-0" when
    soaked whole; a heal without hits shows the heal icon and +N), with LAST TURN, kept until
    the player acts (`last_turn_icons`, the resolve phase only); shrinks to 8 px to fit; the
    satellite tokens and plates keep off it.
  - g. The break cracks the real wheel: each slice piece keeps its fill, rim, icon and value,
    the dark hub cracks into a wedge per slice, white cracks draw along the borders for the
    first 22 % (`CRACK_SHARE`) with the pieces in place, then they fall. A skull (drawn) sits
    under DEFEATED on the beaten side.
  - h. Once the fight is over SEND IT, RESPIN and UNDO go at once and a CONTINUE drip button
    takes their place; the netrun names it (LOOT when a payout waits, else CONTINUE) and moves
    on when it is pressed (click, accept, or SEND IT's key; a press during the replay that is
    meant for it ends the replay and presses it). The `combat_end_hold` wait still moves on by
    itself; a generation counter stops it acting after an early leave.
  - i. A played card's effect (and so its wheel's spin) waits for the card's dissolve or burn
    (`play_card` returns fly + stamp + dissolve): it never covers a spinning wheel.
  - j. Words: "YOU PLAY JOLT" (PLAYING read as the enemy playing it); "NEED 3 · HAVE 2" for a
    RAM refusal and the same for a price refusal; NEXT, the HP number, LAST TURN and the icon
    row have tooltips (LAST TURN explains each status it names: GOT CORRUPTED says what
    corruption does); a status landing on a slice marks it at once on the view's own copy of
    the wheel (its mark rings out and the slice's rim lights, `status_mark`, new: 0.6 s, 10 px);
    the tag is never narrower than its tape's words and the tape stands above the title
    (`tape_width`, `tape_height`, `TAPE_INSET`).
- **A7 screens.** The Modem's first focus is its first item a player can afford (else its first
  item), never the socket list (`FIRST_FOCUS_META`). The MODEM sign: each tube strikes within
  the first 45 % of the warm-up, flickers 25 %, then holds lit, and the warm-up is 0.45 s (was
  0.8 s: a still mid-way showed one lit letter). A flight of a card flies a fresh copy of it
  (`FlightFx.picture_of`; the snapshot of a card still dealing in was the empty slot, a grey
  blank card); loot not taken falls clipped to its window (`FlightFx.fly(..., clip)`,
  `loot_window_rect`). The empty-set mark's slash ends on its ring. The loadout's swap chips
  wear a ring pictogram badge on their corner (`SegmentMark`: the segment it swaps in lit; the
  class default with its hub lit), so they keep their size. Every event choice shows outcome
  icons (tested over every event; they all did). Discards land inside the hand's row, clear
  of RESPIN / UNDO. The drag ghost of shop and loot drags already used the 0.92 alpha
  (ANIM-R2); only its strip was old: recaptured.
- **A8** `test_the_crt_roll_waits_for_the_glass_to_show` keeps main's frozen-frames check and
  then judges the roll frame by frame on the transition's own clock (`PageTransition.progress`).
- New ids (data; REQUIRED_IDS and lab demos): `impact_mark`, `forecast_tick`, `forecast_fade`,
  `status_mark` (175 entries). Retuned: `modem_sign_warmup` 0.45 s. Lab: `send_block` (a fight
  whose enemy hits the operative, soaked whole; lab only).
- Words (exported once, strings.csv): YOU PLAY %s, NEED %d · HAVE %d, LOOT, CONTINUE, the NEXT
  and HP tooltips, the LAST TURN icon note; dropped: PLAYING %s.
- Test expectations changed on purpose: `test_anim_r1_combat` (a blocked or evaded hit shows 0
  with its glyph, not a word stamp; NEED/HAVE; token numbers are not hub numbers),
  `test_anim_r2_combat` (the guard is a glyph and a number; the fully blocked hit's mark;
  NEED/HAVE; YOU PLAY; the sweep passes the end state), `test_anim2_combat_motion` (token
  numbers skipped by the hub rule), `test_horizontal_pass24` (YOU PLAY JOLT).

#### 2026-09-28 — Animation pass — bake crash
The parallel runner's shard holding `test_anim_r2_city.gd` sometimes died with "signal 11"
right after `test_the_route_and_the_raid_setup_draw_their_nodes_before_any_bake` (1 run in
3; the ANIM-R2 implementer saw it once too and suspected the bakes). Every call below was
the implementer's.
- **Not the bakes.** Headless, `can_bake()` is false; under `CityBakeCache.simulate` (that
  test) `request` frees each painter at once, so no worker task, SubViewport or
  RenderingDevice texture exists during it. Only two tests start real sliced builds (on
  purpose, by calling `request`), and `shutdown()` in their `after_each` joins them.
  Nothing to gate. (docs/TEST_SUITE.md "What bakes or threads run headless".)
- **Root cause: a lambda connected one-shot to `process_frame`.** ANIM-R2 R9 made
  `CityMapOverlay._queue_top` / `_queue_tags` defer a second redraw in a frame with
  `get_tree().process_frame.connect(func(): _top_later = false ..., CONNECT_ONE_SHOT)`. A
  GDScript lambda that uses self (`GDScriptLambdaSelfCallable`) keeps a raw `Object *`
  and reads it in `get_object()` / `is_valid()`. The engine drops one-shot slots from the
  signal (and from the target's connection list) before calling them, from a copied slot
  list. A test resumes from `await get_tree().process_frame` inside that emission, ends,
  and GUT's autofree `free()`s the HQ right there; the emission then reaches the overlay's
  slot, which its destructor could no longer disconnect, and reads freed memory: nothing
  when the block is untouched, a lambda run on whatever object took the block, or an access
  violation. Reproduced deterministically: with the old overlay the new test's lambda ran on
  other objects in every round (12 "Trying to call a lambda with an invalid instance", 2 on
  a fresh overlay); a method callable in the same place never did.
- **Fix:** those two, and `HqScene._scroll_to_top`'s next-frame reset (a lambda capturing
  the scroll: it logged "Lambda capture at index 0 was freed" in the suite), connect
  methods (`_redraw_top_later`, `_redraw_tags_later`, `_reset_scroll`); a method callable
  holds the object's id and is skipped once the object is gone. **Rule:** no lambda is
  connected to `process_frame`, `physics_frame`, `frame_pre_draw` or `frame_post_draw` in
  scripts/ (`test_suite_integrity.test_no_lambda_is_connected_to_a_frame_signal`). Other
  signals keep lambdas: a normal connection is removed by the destructor, and a one-shot
  one on a signal the freed view's own subtree emits (`tree_exiting`) runs before the free
  completes.
- **Tests:** `tests/unit/test_bake_crash.gd` (full tier): an overlay whose redraw waits for
  the next frame is freed inside that frame's emission, then 64 fresh overlays take its
  memory (fails on the old code, see above); the route and the Grid / raid setup opened and
  freed with `free()` mid-frame six times. Also `test_a_multi_band_rise_...` in
  test_anim_r2_city waits for each crossing (bounded at 4x its motion) instead of
  `number_roll + 0.08 s`: under four loaded shards one frame outlasted the slack (1 of 60
  loops failed there, no crash). Two more waits of that kind failed once each in the full-run
  evidence below and now poll too (bounded): `test_anim_r1_combat` number-to-HP arrival and
  `test_anim_r1_campaign` Heat crossing (it keeps the number's peak scale up to the stamp).
- **Stress tool:** `tools/design_lab/bake_stress.gd` (real display; `--simulate` headless)
  opens the route and the Grid and raid setup over and over while their bakes run and frees
  them mid-bake three ways in turn (`free()` inside process_frame, `queue_free`,
  `shutdown()` then `free()`).
- **Evidence** (this machine, 6 cores, RX 6700 XT, Vulkan Forward+). Before: 60 runs of
  test_anim_r2_city, four at once: 1 signal 11 (right after the route/raid test, as reported)
  and the Heat flake once. After: 50 runs, four at once, all clean (no crash, no failure, no
  "capture was freed" error); `python tools/run_tests.py -j 4` 15 times (968 tests), no crash:
  the first 10 had one timing failure each in two runs (the two waits above, then fixed), the
  last 5 all passed; `bake_stress.gd` on the display: 40 and 60 cycles, 41 and 60 bakes landed,
  13 and 20 shutdowns mid-bake, no error. **Uncertain:** the display stress does not reach the
  overlay's deferred redraw at the moment of a free (it ran clean on the old code too), so it
  covers the bake paths, not this bug; `test_bake_crash.gd` covers the bug.

#### 2026-09-28 — Animation pass — ANIM-R2 city, maps and transitions
The second fix batch of the Animation pass review, city, maps and transitions half (items
R1-R13 of the four reviewers). Views only. Every decision here was the implementer's (the
designer's standing rule: nothing deferred). Tests: `tests/unit/test_anim_r2_city.gd` (20),
two new checks in `test_city_geometry_memo` (the split build, the placement), a print guard
in `test_suite_integrity`. Measurements: `tools/design_lab/profile_frames.gd --timeline
--probe-map` on this machine's display (1280x720, 6 cores); "before" is a755e2d, run the same
way.
- **R1: a map is never empty.** A baked city's placement (where its buildings stand, its street
  grid and the fist) is now answered lot by lot the moment a map asks (`NeonCity._placement`: a
  world-space twin that runs the same building code with nothing emitted; `roof_of`,
  `nearest_building`, `is_street`). It is the bake's own geometry (`test_the_placement_places_the_roofs_a_build_does`:
  every lot of every district's view, the same roof), so nodes and labels draw on a map's
  first frame and do not move when the image lands. The baked city had never built its street
  grid: in the game the map's links cut straight across blocks (headless tests followed the
  streets); they now follow the streets everywhere. While a view's bake runs it shows the night
  sky under the drawn map (a finished bake of the look stands in only when it covers
  `STANDIN_COVER` 0.9 of the view, or the image on screen until now still covers it: a 245 px
  strip over the wheels read worse than the dark); the image fades in over the sky when it
  lands (`city_bake_fade` 0.35 s; at once headless and under reduce effects). A bake is asked
  for only after the camera has held still `BAKE_SETTLE_FRAMES` (3) frames (a fit's passes no
  longer each start one: the route asked for a 1792x1152 bake at frame 0), and a view that a
  running bake will cover waits on it (`CityBakeCache.find_pending`). On a baked city a map's
  fit passes measure at once under the new camera (`update_camera` places it), instead of one
  redraw per pass all inside the first frame. Prebakes: the HQ page bakes the Grid's last
  framed region (view memory per campaign) and works out its placement and routes; the route
  bakes the default frame (the Modem, event and loot backdrops and a fight's arena, at the
  scene's and the page's sizes and the sizes that frame was last drawn at); prebakes wait for
  the city's own view (they took the build slot first: the raid setup sat 3.5 s on the sky).
  **Builds are sliced**: a painter's lots run in `BUILD_SLICES` (12) slices plus the fist roads
  on the worker pool at once, joined in draw order without copying (the chunks are handed to
  the renderer from the slices' own arrays, `SUBMIT_BUDGET_USEC` 6 ms a frame); triangles are
  pushed one by one (`append_array` of a literal Array built a temporary per triangle: 4.5 s ->
  2.1 s for a 1280x720 build before slicing). Measured (after vs before):
  - first Grid (`--demo-grid`): nodes 32/32 on frame 1 (before: 0/32 until the bake, 4.0-4.2 s
    by the reviewers; within 300 frames here never); the city covers the view ~1.4 s after
    the first frame (a 2176x1536 region, 5.4M vertices: lots 60 ms, slices ~0.8 s, submission
    ~0.4 s); the landing frame under 50 ms (before 97-120 ms);
  - the Grid opened from the HQ page (`--demo-grid-open=150`): its frame 161 ms (before
    204 ms, and that drew no node), the HQ page back 113 ms (140), the re-open 96 ms (141;
    the reviewers' 325-340 ms);
  - route (`--demo-run`): 15/15 nodes on frame 1 (before 0/15 for its whole visit); a fight
    entered 1.4 s after it has its arena ~1.0 s after entering (before ~2.9 s here, ~5 s by the
    reviewers), dark sky meanwhile, never a strip;
  - raid setup after a claim (`--demo-raid`): 3/3 nodes on frame 1, covered 1.3 s in (before
    3.5 s; not within 300 frames here);
  - the only frames over 50 ms are a scene's first two frames (its page build: 150-205 ms,
    before 170-210 ms) and a page switch's first frame (Grid open 161 ms, a fight's page 177 ms).
  The jack lands once the page and its placement are there (`arrival_ready` no longer waits for
  the image): the arrival wait fell from ~3 s to the CONNECTING line's 0.35 s.
- **ANIM-R1 M2 corrected:** "the ~0.5 s the bake now takes" was wrong: measured, a map view's
  bake took 2.4-4.2 s on its worker thread then (the 3.5 s raid setup, the 4 s first Grid); after
  R1 1.0-1.5 s, and the map is drawn meanwhile.
- **R2:** the arena is covered by R1's rules (no strip stand-in, the backdrop prebake, the view
  bake ahead of prebakes); tested by `test_a_partial_stand_in_never_shows` and measured above.
- **R3: the jack blocks input first.** `_input` reaches nodes in reverse tree order, so Fx (an
  early child of the root) saw a press after the scene's own handlers. `JackInputGate` is added
  last under the root and moved back behind any node the root gains (the arriving scene), so it
  sees every event first; while a jack runs it stops each (but pointer motion). Tested with
  `get_viewport().push_input` through the real propagation, a node added under the root after
  the jack started included. Main's `MotionSkip.is_press` also returns false during a jack.
- **R4:** the `print("SBDBG ...")` on every bake request is gone. Rule (test_suite_integrity):
  scripts/ may only `print("<tag>` a frame-capture marker the strip tooling reads (`anim4: `,
  `anim4b: `, `anim5: `, `MotionDemo: `); any other print, prints, printt, print_raw, print_rich
  or print_debug under scripts/ fails. tools/ and tests/ may print.
- **R5:** "CONNECTING TO <SITE>" (the run's Site, translated; HQ on the way out; "the net"
  without a run) and a bar filling over `jack_arrival_wait` show on the opaque cover, whole at
  once, at least `jack_connect` 0.35 s (to be read), and lift with the cover. Reduce effects:
  the words on the black fade, no bar. Cap as before (4 s).
- **R6: raids at map scale.** Threat tokens x3.0 (was 2.2), a white diamond ringed in red on a
  dark keyline with the corporation's colour as a dot (Solace's green threats were green on
  green), a fading red trail of 7 dots behind a moving one. A step's beats set off 35 % of the
  way through its camera ease (`FRAME_WAIT_SHARE`; they waited all of it) and a step with no
  beats is not framed at all. The end's outcomes stamp node after node (`raid_outcome_stagger`
  0.3 s each, 0.12 s apart, home last) and a "HOME -5" / "HOME HOLDS" banner stamps over home
  (`raid_result_banner`) and stays. The log is a 330x150 strip that follows its newest line (it
  was 330x330). A deployed asset waits for the camera to settle (at most 1.5 s), drops, stamps a
  x2.4 ring (`asset_drop_stamp` 0.35 s) and keeps its name under its marker. The step skip now
  uses `_input` with `MotionSkip.is_press` / `consume`; a click on a button (the panel's or any
  under the pointer) and accept on a focused panel button stay the buttons'.
- **R7:** the spreading front's band at 0.9 (was 0.5), and the district it crosses keeps a
  lasting tint in the new owner's colour (`influence_tint` 0.3 alpha, faded in 0.6 s after 0.2 s)
  until the next change; with no spread (headless, reduce effects) the tint is the end state.
  The CLAIMED stamp and the SITES counter's bump stay.
- **R8: the Heat crossing in order.** Per threshold crossed going up: the number rolls to the
  threshold (`number_roll`), the "HEAT 25 - NOTICED" banner stamps, the poster distorts briefly
  round itself only (`Fx.heat_pulse_at`, `heat_pulse` 0.3 s, was 0.45 s full-screen), the letters
  shake; the next threshold after it; then the number rolls on to the Heat. No corporate
  wireframe creep on a crossing any more (it lingered and read as a display fault). **Decided:**
  a multi-band jump shows one banner per band crossed, in order (the DECISIONS line "one per
  crossing" and the code now agree); a drop across a band re-stamps the band word only (no
  banner, no distortion). The banner's lettering follows the text size and shrinks until the
  tilted banner fits the poster (to 8 px; French-length words ran 8-9 px past it at 18 px).
- **R9:** the Grid re-open is back under 150 ms (96 ms): a map's roofs, icons and labels are
  worked out once per frame change (`CityMapOverlay._frame_cache`, the label layout keyed by
  what it reads), the labels are a layer of their own (a sliding column redraws only them),
  the node and label layers draw at most once a process frame, a motion value (the selection's
  draw-on, a drop, a move) redraws only its layer (`MotionValues`), street routes are kept per
  placement, and a bake landing no longer re-lays the map (its placement did not change).
- **R10:** `CityBakeCache.shutdown()` (Fx on exit and on the window's close request) stops every
  running build (slices included), joins its worker tasks, frees its painter, slices and
  viewport and drops the queue and every texture; `clear()` lets go of every texture (tested
  with weak refs).
- **R11:** one bake builds at a time (`MAX_BUILDING`, the rest queue, a view's own bakes ahead
  of prebakes): geometry memory is bounded to one region's. A painter copies the influence
  (`_twin`). A painter no longer draws the live layer (signs, window lights) into its image: the
  synchronous path did, so the two paths differed; `tools/design_lab/bake_compare.gd` (real
  display) now finds the sliced threaded GPU-copy bake pixel-identical to the synchronous one on
  three regions (solace 1792x1152, rebel_cell 2048x1536 with signs and the fist, meridian
  2400x1500: 0 pixels differ).
- **R12:** the move's trail is a 7 px acid line with a white core over a dark keyline (it was a
  row of small dots) and the node it heads for pulses (`route_target_pulse`). The choice labels
  move to the new next nodes when the pulse lands (M7, seen in the live route). **Decided:**
  equal choices (the same kind, Heat and nodes beyond: the enemy is rolled on entry) are
  genuinely identical, so they say so: "(same as 1)" on the button and on the map label.
- **R13 (1.6):** the raid setup's key is the Grid's folding strip at `MapLegend.FOLD_SCALE` and
  up (Y opens it, as on the Grid); compact dossiers put the class tags beside a half-size
  Polaroid so the whole dossier and its Loadout are on the first screen; SAVED keeps off the top
  bar's captions. The route key sits under the ROUTE window in its own room (checked at 1.6).
- **New ids (data; REQUIRED_IDS and the lab):** `city_bake_fade`, `jack_connect`,
  `raid_outcome_stagger`, `raid_result_banner`, `asset_drop_stamp`, `influence_tint`,
  `route_target_pulse`. Retuned: `heat_pulse` 0.3 s.
- **Expectation changes:** `test_anim_r1_campaign` (a beatless step is not framed and beats set
  off at 35 % of the ease; the Heat banner comes after the roll and names the threshold),
  `test_horizontal_pass21_city` / `pass22_city` (the labels' own redraw hooks).
- **Input helpers that must check `Fx.transitioning()`:** `MotionSkip.is_press` (done on main),
  and so everything built on it (DropLayer carry and drops, PageTransition / Typing / MenuMotion
  / FlightFx / Dialogue skips, the combat replay skip, the netrun route travel skip, this
  playout's step skip). The gate already stops their `_input` during a jack; the check is the
  second line of defence for code that reads Input directly (`Input.is_action_just_pressed` in
  `_process`), which the gate cannot stop.
- Strips (`docs/timeline/motion/`, recaptured, quantized, raw frames deleted): `raid_playout`,
  `influence_spread`, `heat_pulse`, `jack_in`, `route_pulse`, `asset_drop`.

#### 2026-09-28 — Animation pass — ANIM-R2 combat, events and screens
The second fix batch of the Animation pass review (four reviewers), combat, events and
screens part (E1-E10). Views only; every call below was the implementer's (the standing
rule: nothing deferred). Tests: `tests/unit/test_anim_r2_combat.gd` (full tier, 28 tests);
strips recaptured in `docs/timeline/motion/` (CHOSEN on top, one variant under it, quantized):
`resolve_sequence`, `number_float`, `enemy_break`, `drag_ghost_follow`, `loot_pick`.
- **One press rule, revised (MotionSkip, STYLE_GUIDE 5.1).** (a) *Menus pass their own
  presses (E3):* in a MenuMotion menu a focus move, an accept (ui_accept: Enter, Space, pad A)
  and a click on one of the menu's lines complete the line's motion **and pass on**; only
  presses that don't work the menu are consumed (`MenuMotion.works_menu`). R1 consumed every
  non-focus press while a line typed, so Down then Enter the next frame never activated and a
  click on another line within 0.18 s was eaten. (b) *Words together (E2):* a press that
  completes typing shows every word typing on screen at once — all `Typing` labels and the
  Dialogue subtitle (`Typing.finish_all`, from both helpers) — so an event's story and its
  subtitle take one press, not two. (c) *Under the jack:* `MotionSkip.is_press` is false while
  `Fx.transitioning()` (looked up at run time: the kit compiles in `-s` tools), so no helper acts
  under the jack's cover (the other agent's input blocker swallows the press itself).
- **E1 pad-only events.** Held choices are no longer disabled: they stay enabled and
  focusable, so the entrance's focus lands on the first choice; a press on a held choice only
  shows the words (`_press_choice`), and when the words are whole the choices are released and
  the first takes focus if nothing on the page has it. Tested with the pad alone: A shows the
  words, the D-pad walks the choices, A takes one.
- **E2 held choices read.** A held choice keeps its paper note and outcome icons, its words at
  ink 0.7 and a "typing" mark (`EventHeldMark`: three paper dots just above the note's top-right
  corner, in the gap between choices, so never on its words). Root cause found on the way:
  `OutcomeRow` read the button's boxes before the button was in the tree, so it copied Godot's
  default grey boxes and **every event note had lost its paper** since R1 (disabled or not); it
  now reads them once the button is in the tree and again on a theme change. At 1.6 the top bar
  wrapped onto two rows because of the event's long title: the event screen is now titled
  "TERMINAL EVENT" (as short as the Modem's), so the bar keeps one row and the choices show.
- **E4 SEND IT reads.**
  - a. Hits play one at a time: after a beat that flies (a hit, a status put on a slice) the
    next waits `hit_line` (0.3 s; never squeezed), so two projectiles never fly at once. Every
    hit flies — a fully blocked or evaded one too (R1 drew none; the stamp now lands on impact),
    since who hit whom is the point. The projectile is thick (`hit_line` 6 → 8 px, a dark
    outline), leads with an arrowhead, is coloured by side (`PLAYER_HIT_COLOR` acid for the
    operative and its drones, `ENEMY_HIT_COLOR` red for enemies and satellites; R1 used the
    wheel colour, pink like the ATTACK slices), and the hit's raw number rides beside its head.
    The impact is at half its time (`CombatFxLayer.LINE_DRAW_SHARE`); numbers, stamps and
    satellite HP land then.
  - b. Numbers add up: a partly blocked hit lands its raw number ("-14"), the guard's part comes
    off as a chip under the hub's lines ("5 BLOCKED", existing words) and after `hit_absorb`
    (new, 0.3 s) the number pops to what got through ("-9"), which is what travels into the HP
    counter. A satellite's or drone's HP change now shows at its own token (in the hub it read as
    the host's HP, which didn't move: the likely source of "−14 → 21 lost", a drone and the
    wheel both hit). The "−6 with +3 block → 6 lost" still: the +3 BLOCK was the collections
    drone's own guard (a satellite guards itself), not the agent's; the hit took 6 as shown. No
    demo was wrong. Rule tested over 4 enemies × 6 seeds × 4 turns: every HP change has exactly
    one number of exactly its size, and each wheel's (and satellite's) numbers sum to its HP roll.
    Overkill: the raw number can exceed what got through plus the guard (the HP ran out); the
    travelling number is still the HP lost.
  - c. The result waits for every HP roll to finish (`ResolveBeats.settle_after`: impact,
    absorb, the number's travel, `hp_drain`), then THIS TURN holds `resolve_result_hold`
    (0.5 s) before the respin. The squeezable gap still fits `resolve_sequence` (2.0 s) beside
    the lead, hold, deaths and tail; the hits' spacing and the settle come on top, so a turn with
    hits runs about 2.5-3.5 s (any press skips). Test budgets changed on purpose (below).
  - d. The forecast tag's tape reads "IF YOU SEND IT" (before and after a resolution: the
    forecast always means what SEND IT does now); "NEXT TURN" read as "not this turn" and is
    gone from the tag (the word is dropped from the export).
  - e. The landing beats are at 0 with the discard alongside (checked in the capture: the
    landed slices pulse from the first frames); unchanged.
  - f. `result_stamps` stamps NO DAMAGE / ALL BLOCKED only on a wheel that took **no** HP-changing
    beat: damage and an equal heal net to zero but no longer say NO DAMAGE.
- **E5 the break.** The full-screen acid flash at VICTORY is gone: the breaking wheel gets a
  short local white disc flash (`victory_flash` retuned: amplitude 0.3 → 0.8, now the disc's
  alpha, 0.15 s) drawn by the fx layer (the wheel itself goes clear as it breaks). VICTORY lands
  centred over the enemies' side (`end_word_spot`), DEFEAT over the operative. When the fight
  ends on a break, the result (THIS TURN, NO DAMAGE on the operative) shows `enemy_break`'s
  delay before the last break, then the break and VICTORY.
- **E6 the Modem at big text.** Chip and Daemon tiles grow until their whole effect text fits
  at 10 px or more (`fit_chip_tile`: wider first — a microchip up to its window's share, a
  Daemon by a quarter of the text scale's growth — then taller, up to the lower row's tile
  height), measuring with the BUY sticker refitted at each width (its second line was the
  foot the old fit missed). Swept: seeds 1-6 × English and pseudolocalised × 1.0 / 1.3 / 1.6,
  every tile whole (was 14 of 72 at 1.6). A slice tile shows one price, what most slots cost
  ("BUY 100", not "BUY 100-150" wrapping onto three lines); the UPGRADE viewer shows the exact
  price of the slot picked before anything is paid and the tip names the pricier slot.
- **E7 big text combat.** The entering enemy's name plate shows only when it has no forecast
  (the tag slides in with the wheel; the name is in its hub). At big text (one chip row) the
  chips shrink down to their 1.3 size before any fold into "+N MORE" (`chip_font`); the fold
  order stays R1's (damage to you, dealt, HP, the rest), so what folds is odds and statuses.
  Satellite tokens dock past the slice value at their angle (the value's box is wider than
  tall: `satellite_out(a)`, two digits, the token's radius, a 3 px gap) and turn round the rim
  away from the top when they would sit on the tag (`SAT_TAG_STEP` 0.06 rad, at most 16).
- **E8 loot.** The stickers keep their rest tilt's reach apart (`ZineCard.REST_TILT_MAX` 4°:
  the gap is 14 px plus the card's height × sin 4°; CACHE lay on JAM's cost badge). A focus tip
  shows only when a key or pad moves focus (or pad mode is on), never on the page's own first
  focus for a mouse player; when every spot covers something the tip is folded narrower (0.7,
  0.5, 0.35 of its columns, at least 16) and may go to the screen's side margins, the spot
  covering least wins (at 1.6 a middle card's tip now sits clear of Skip and the other cards).
  The half-drawn band on loot_pick's first frame was the glass entrance's CRT roll firing while
  the page was still clear: the roll now comes once the glass is fully shown.
- **E9.** A long refusal note takes its size again a frame later (a wrapped label reports its
  height late: "…has no f"). A drop on a target that only picks (the crew chip on JACK IN) lands
  beside the button, never on its words (`DropLayer.LAND_BESIDE_KINDS`, left of it, else right).
  The drag ghost's alpha 0.6 → 0.92 (`drag_ghost_follow`). The Modem's wallet mirrors the top
  bar's CYCLES and redraws on its roll steps (`HudStats.mirror`, `rolled`): a redraw asked from
  _process drew the step before (the 119 vs 120). Spent RAM floats "-N RAM" off the count
  (`ram_spend_float`, new: 0.8 s, 22 px) on respins, card plays and extra nudges. A purchase
  refused for want of Cycles (a drag, the rules' refusal, or a click / A on an item out of
  reach) flashes the top bar's CYCLES tag and the wallet red with "PRICE > CYCLES"
  (`price_refusal`, new: 0.6 s, 2 pulses; static until the next change with motion off). The
  preview chip reads "PLAYING JOLT" (was "IF JOLT").
- **E10.** `combat_fx_layer.gd`'s inline fractions are named: `GROW_FROM` 0.6, `CRIT_POP_SCALE`
  1.35, `TRAVEL_FADE_TO` 0.6, `LINE_DRAW_SHARE` 0.5, `RIDE_FONT_SHARE` / `RIDE_OFFSET`.
- New ids (data only; REQUIRED_IDS in `scripts/data/ui_motion_data.gd` — a constant list, no
  field changed, the schema smoke test reads it — and motion lab demos): `hit_absorb`,
  `ram_spend_float`, `price_refusal` (164 entries). Retuned: `hit_line` width 8, `victory_flash`
  0.8 (local), `drag_ghost_follow` alpha 0.92. The lab's `number_float` demo plays two real hit
  beats (a partly blocked one), and `--demo-scale=<x>` on the netrun scene captures at a text
  size.
- Words (exported once, strings.csv): IF YOU SEND IT, PLAYING %s, -%d RAM, TERMINAL EVENT;
  dropped: NEXT TURN, IF %s, TERMINAL EVENT & DISPATCH.
- Test expectations changed on purpose: `test_anim_r1_combat` (a blocked or evaded hit flies;
  hit colour by side; the budget allows the hits' spacing and the settle; a fight ending on a
  break shows its result before the break), `test_anim2_combat_motion` (the same budget),
  `test_anim_r1_campaign` (held choices are held, not disabled), `test_horizontal_pass24`
  (PLAYING JOLT).

#### 2026-09-28 — Animation pass — ANIM-R1 combat and input
The first fix batch of the Animation pass review (four reviewers), combat and input part
(C1-C10). Views only, except two facts added to engine events (C4). Tests:
`tests/unit/test_anim_r1_combat.gd` (full tier); strips recaptured:
`docs/timeline/motion/resolve_sequence.png`, `number_float.png`, `enemy_break.png`
(chosen on top, one variant under each; README rows marked ANIM-R1).
- **C2 One press rule.** New kit class `MotionSkip`: `is_press` (a key going down, not an
  echo; mouse buttons 1-3 going down, never the wheel's scroll buttons; a pad button going
  down) and `consume`. The rule: *a press that completes a motion is consumed and does
  nothing else*. Applied in every helper that ends its motion on a press: the combat
  replay skip, DropLayer (it used to finish its flights and let the press act: a pad B
  during a shred landing closed the viewer and then left the Modem), FlightFx (mouse
  clicks now complete flights too), MenuMotion, Typing, the Dialogue subtitles,
  PageTransition and the netrun's route move (moved to `_input` so no button sees the
  press first; pad buttons skip it now). Decided exceptions: in a menu, a focus move
  (arrows, D-pad, Tab) completes the line's motion and is let through, since moving on
  ends it anyway and a menu must never drop a fast tap; the Dialogue subtitles follow the
  rule too (a line types for about a second; the press only shows it whole), accepted for
  one predictable rule. A second motion running on another layer at the same time needs a
  second press (each helper consumes the press it completed).
- **C1** `_perfect_feedback` shows the end state when `precision_perfect` isn't live
  (reduce effects, headless, entry off): no inversion, flash or freeze (headless used to
  call `Fx.freeze_frames`).
- **C3** `WheelView.stop_motion` also settles the kit's one-shot helpers on the view (the
  Partial shake, the Miss blink; the migration flicker is the scene's loop and stays) and,
  on a skip, takes the tag's content as shown so it lands without a flip;
  `motion_busy()` counts those helpers. Only a replay that plays out flips the tags in.
- **C4 Beats for every combatant.** `satellite_spawn` and `deploy` events now carry the
  newcomer's `hp`; `boss_phase` carries `spawned` ([{id, hp, slot}]) and `ticks` (its
  needles after the phase). Values the resolver already had; results, hashes and
  replays unchanged (engine events aren't part of any hash). `ResolveBeats` seeds those
  HPs, makes `spawn` and `phase` beats, sets HP 0 on `died` (satellites going down with
  their host get no damage event), and marks a whole wheel's death (`wheel`). Tested for
  every enemy in content (two seeds, six turns, cards played): the beats end on every
  combatant's HP, drones and satellites included. On the replay a satellite's token goes
  on its death beat, a launched satellite or deployed drone docks on its spawn beat, a
  boss phase stamps PHASE N (with its alarm and flash, moved from the state change to the
  beat) and MULTIPLY's needles fan out; satellite HP plates follow their beats.
- **C5 The SEND IT replay's legibility** (only the engine's own events):
  - a. Landing: the landed slices pulse in their colour (`landing_pulse`, 0.3 s, keeping a
    0.35 glow until the wheel turns on), a MISS slice gets a big grey X, and nothing
    resolves for `resolve_landing_hold` (0.3 s).
  - b. Hits: a thick projectile (`hit_line` width 3 → 6 px, with a bright head) in the
    attacker's colour from its landed slice (`source_slot` on the beat) to the victim's
    HP ring where its HP ends; none when nothing is dealt: a fully blocked hit stamps "N
    BLOCKED", an evaded one "EVADED N" (existing words) at the victim (`result_stamp`).
  - c. Numbers: HP changes (damage, heals) sit above the name, guards (block, shield,
    evade, what a partly blocked hit's guard soaked) under the hub's lines; each is sized
    so every corner stays inside 0.9 of the hub (at 1.6 they spilled over the slices) and
    never over the hub's words; a new number in a band sends the resting one on (never on
    each other). A damage or heal number holds 0.22 s, then travels 0.22 s into the HP
    counter (`number_to_hp`, arrives at x0.5); the HP rolls down with the white lag bar
    as it arrives and a loss flashes the disc (`hit_flash`) and shakes the wheel
    (`hit_shake` 3 px; none under reduce effects, where nothing replays).
  - d. A wheel whose HP the resolve didn't change stamps NO DAMAGE, or ALL BLOCKED when it
    was hit and nothing got through (new words), in its hub above the name.
  - e. After the beats the result holds `resolve_result_hold` (0.5 s) under a THIS TURN
    plate where the tag goes (new word), with LAST TURN sliding up then (it used to slide
    up after the spin); only then do the wheels spin to the next landing. The next turn's
    forecast (tags, NEXT plates) is withheld while the replay runs and flips in at its
    end; the tag's tape now reads NEXT TURN (new word). The status line's TURN counter
    shows the turn played until the replay ends. A skip puts the forecast on at once,
    without a flip.
  - f. A wheel's death waits for its HP to be seen at 0: the killing number's travel, the
    HP roll (`hp_drain`) and `enemy_break`'s new delay (0.15 s) come first. After the
    break a beaten enemy's view is its empty spot (dashed rings, its name, a red DEFEATED
    stamp; new word), during the replay and after it. A new fight's enemies enter from the
    right edge with their name on the tag's plate (`enemy_enter`, 0.35 s, 260 px), so a new
    enemy on the same view never reads as the beaten one coming back.
  - g. `resolve_sequence` 1.45 → 2.0 s (the beats' gap is squeezed to fit, as before).
    Variants shown: 1.6 s with holds 0.15 / 0.3 s lost the result before it read. A turn
    that kills a wheel and goes on (another enemy still up) can run to about 2.4 s: the
    HP-at-0 wait is not squeezed (tested budget: single-enemy fights).
- **C6 RAM refusal**: the RAM chips flash red and "COST > RAM" (e.g. "3 > 2") shows beside
  the count with a drawn RAM chip, pulsing (`ram_refusal` 0.6 s, 2 pulses); the refused
  card's cost circle pulses red, a refused respin pops the respin sticker
  (`ram_refusal_pop`). With motion off the red shows until the next RAM change. The
  toast stays.
- **C7 SEND IT's mark**: a drawn ▶▶ by its key hint (no layout change); it pulses gently
  (`send_it_ready`, x1.18 over 0.6 s each way) while no RAM is left; still under reduce
  effects.
- **C8 Chip order**: chips carry a rank (damage to you, damage dealt, HP, the rest) and are
  sorted stably; the fold keeps that order (rows fill in order, the first chip that no
  longer fits and all after it fold into "+N MORE", room for which is kept), so at 1.6 the
  damage chips always show.
- **C9 Inline numbers moved** (data only): `victory_flash`, `boss_phase_flash` (the three
  `Fx.flash(..., 0.3)` calls), `drag_ghost_tilt_speed` (1200 px/s), `ram_refusal` (the
  0.6 s flash), `toast_note_hold` (3.5 s, read raw: reading time is never sped up or cut),
  `stamp_fade_in` (FlightFx's 0.5 share), `send_it_drips_share` (the drips' 0.5 split).
  `UiMotionEntryData`'s doc comment now lists every amplitude unit in use (px, scale,
  alpha, degrees, frames, ticks per second, tenths of a tick, a seconds cap, shares, px
  per second, counts); STYLE_GUIDE 5.1 too. Comment-only change in `scripts/data/` (no
  field changed; the schema smoke test is unaffected).
- **C10 Menu typing is drawn**: `MenuMotion` no longer rewrites `Button.text`; the line's
  font colours go clear while the menu draws the typed part on top, so the text stays
  whole for screen readers and tests and nothing re-lays out.
- New ids (18, REQUIRED_IDS and motion lab demos; 152 entries): `resolve_landing_hold`,
  `landing_pulse`, `resolve_result_hold`, `result_caption`, `result_stamp`,
  `number_to_hp`, `hit_flash`, `hit_shake`, `enemy_enter`, `victory_flash`,
  `boss_phase_flash`, `ram_refusal`, `ram_refusal_pop`, `send_it_ready`,
  `send_it_drips_share`, `drag_ghost_tilt_speed`, `toast_note_hold`, `stamp_fade_in`.
  Retuned: `resolve_sequence` 2.0 s, `hit_line` 6 px, `enemy_break` delay 0.15 s. The
  lab's SEND IT capture now nudges the operative's wheel until the preview hits
  (`send_hit`) and `send_kill` starts the enemy at 3 HP (lab only).
- Words added (translated once; strings.csv exported): NEXT TURN, THIS TURN, NO DAMAGE,
  ALL BLOCKED, DEFEATED.
- Test expectations changed on purpose: `test_anim6_screen_motion` (menu typing: the
  line's text stays whole while `typed_count()` grows; a key press completes the typing
  and the slide together).

#### 2026-09-27 — Animation pass — ANIM-R1 campaign and screens
The first fix batch of the Animation pass review, campaign and screens half (items M1-M16
of the four reviewers). Views only, but for one rule (M1). Every decision here was the
implementer's (the designer's standing rule: nothing deferred). Tests:
`tests/unit/test_anim_r1_campaign.gd` (24); strips: `docs/timeline/motion/` (README rows
marked ANIM-5 / R1).
- **M1: one jack, one run, one scene change.** `CampaignRules.launch_error` takes
  `run_in_progress` and refuses ("A run is already in progress: finish it first.");
  `RunManager.launch_error` passes `has_active_run()` (pure rule, tested). `Fx._transition`
  ignores a jack asked for during one; while a jack runs its cover takes the mouse and
  `Fx._input` swallows every press. `RunManager.scene_change_pending()` (= `Fx.transitioning()`)
  guards `go_to_netrun` / `go_to_hq` / `go_to_title`, `hq_scene.launch` / `resume` and the
  netrun's Save & quit and Go to HQ; `change_scene` asks once per frame. A run saved and left
  (Save & quit goes to HQ) used to be overwritten by the next JACK IN; now the rule refuses
  that and the HQ's JACK IN stamp goes back into the saved run instead of opening the Grid.
- **Designer ruling (2026-09-27, "prefer select, then jack in"), applied:** a crew chip
  dropped on a Site card's JACK IN picks that operative in the list (`pick_operative`, focus
  on JACK IN); only the press launches. `test_anim4_drag_drop` changed on purpose (the drop
  starts no run; the pick then the press starts the same run as the list and the button).
- **M2: no bake freezes the raid flow.** A bake's geometry (seconds of GDScript) is built on a
  `WorkerThreadPool` task before the painter enters the tree (`NeonCity.prebuild`), submitted
  CHUNK_VERTS (240,000) vertices a frame (`submit_chunk`: one `canvas_item_add_triangle_array`
  of 4M vertices took ~190 ms), rendered once, and copied on the GPU into a `BakedTexture`
  (`Texture2DRD`; the readback and upload took ~60 ms; the Compatibility renderer falls back
  to the readback). Each chunk draws in order under the painter with its sketch material; a multi-chunk bake is pixel-identical to the old path (compared on a 1536x1024 region, threaded + GPU copy vs the synchronous readback). The raid setup bakes the
  playout's whole area behind itself (`_prebake_playout`, every node as the fight's focus at
  the widest fight zoom) and START DEFENSE bakes the post-raid look while the raid plays (the
  pre-raid one stays pinned), so the result spreads at once. `profile_frames.gd --timeline`
  (1280x720, `--demo-raid --demo-playout-delay=300`): before, max 1894 ms at the playout's end
  and 80-97 ms at its first frame; after, nothing over 50 ms but the scene's first two frames
  and the START DEFENSE press itself (65-70 ms: the raid resolves and the page builds, before any
  motion). Trade-off: a camera that leaves every baked region shows its stand-in (or the sky)
  for the ~0.5 s the bake now takes in the background instead of freezing for it. (ANIM-R2:
  wrong, measured 2.4-4.2 s then; see "ANIM-R2 city, maps and transitions".)
- **M3: switched-off entries.** `Fx.jack_in` / `jack_out` (switch at once), `heat_pulse`,
  the creep, `show_saved` (shown still for its hold and fade time, then gone at once) and the
  map's selection ring gate on `Motion.live`. The inline halves became entries:
  `jack_arrive` (the reveal, 0.4 s; `jack_in` / `jack_out` are now the 0.4 s push: 0.8 s in all
  as before; its amplitude 0.15 replaces JACK_ARRIVE_SHARE), `net_creep_recede` (0.6 s; `net_creep`
  0.6 s), `jack_fade_reduced`'s amplitude (0.5: the share spent going dark), the raid hit (it
  lands when the trace arrives, M4) and `select_ring_pulse` (3 px over 1.571 s, the old 4 rad/s).
- **M4: raids read at fight scale.** Each step first eases the camera to its fight
  (`RaidBeats.focus_sites`: where threats enter and move, the guns firing and their targets,
  the nodes hit; `WireframeBackground.frame_points` fits them into the map's free part beside
  its key, zoom 1.2-1.9 at HQ, 0.85-1.6 in a run) and its beats wait for the ease; the camera
  never cuts. A shot is strictly shot, hit, number: the trace flies to the threat over
  `turret_trace` from a ringing gun, the hit lands on arrival, the damage rises after it, and
  a threat breaks up only after its killing hit. Tokens 2.2x (was 1.5x), stamps 21 px (was
  14), numbers 28 px, traces thicker; threat routes carry chevrons pointing home (the Cell's
  links stay solid); placed defences stay on their node as map-icon-size markers. Each hit on
  home flies its red number into the top bar's HOME (`home_number_fly` 0.55 s after 0.15 s),
  which rolls down (the bar shows the value before the raid while it plays); the end is the
  resolved raid (tests unchanged and green).
- **M5: territory changes leave marks.** After a change spreads, each Site that changed hands
  keeps an outline and a tint and a CLAIMED / CLEARED / SEIZED / DISABLED stamp on a leader
  (`InfluenceSpread.marks`, `influence_mark` 0.3 s after 0.6 s, from 1.6x), on the city and over
  the map (under nodes and labels), until the next change. The CELL STATUS gains a SITES n
  badge (claimed Sites besides CORE): it bumps when a change lands (`territory_marked`).
- **M6: the Heat crossing on the number.** `heat_pulse` 0.45 s at peak 0.25 (was 0.7 s at 0.5;
  strip variants 0.5 / 0.25 / 0.15 now differ frame by frame). The poster's number rolls from
  the Heat last seen (`number_roll`), grows and flashes white on a crossing (`heat_number_pop`
  1.6x, 0.4 s), and a "HEAT 30 - NOTICED" banner stamps across the Heat block, holds 1.4 s and
  fades (`heat_banner`); one per crossing, nothing stays on.
- **M7: the route after a move.** When the pulse lands the map takes the run's new state (the
  [1] / [2] labels on the new next nodes, the edges out of the new node live); a node passed
  through is drawn at `visited_dim` with a tick, apart from the unreachable dim.
- **M8: the jack lands on a built screen.** After the switch the cover stays opaque, its
  scanlines rolling, until the new scene's `arrival_ready()` (a page on screen, the whole view
  drawn from a finished bake of the current look, the camera settled, no fit, legend or map
  framing pass waiting), at most `jack_arrival_wait` (4 s of game time; a bake of a whole
  Grid takes ~3 s on its worker thread). Same for the reduced fade. The mid-run raid
  interlude, a dark page of text before, is now a window beside the raid's map on the city
  (the Grid and the threats' routes, framed into the free part): a jack into it lands on the
  setup with its map.
- **M9: the event's words first.** While the story types in, its choices are disabled (shown so)
  and a press completes the typing (Typing's own rule: no skip handling of ours); the choices act
  once the words are whole. Outcome rows wrap inside their choice (six items at 1.6 ran past it).
- **M10: whole text.** Shop and loot cards (`ZineCard.fit_whole`) shrink the body, and chip tiles
  their icon (to 0.3) and then the lettering (to 8 px), until the whole description shows; the
  focus tip stays. A long refusal toast wraps inside the screen. (The raid dispatch's typing is
  the input agent's.)
- **M11: the Modem keeps its places.** A bought item stays as a SOLD stub (dimmed, stamped, no
  button) in its place for the visit; the others keep their spots and colours (`shop_slots`).
  The loot offers not taken fall away (`loot_reject` 0.45 s, 240 px) as one is picked. The loot
  fans from inside its row (it crossed the Skip bar at 1.6) with a gap above Skip. Focus tips go
  where they cover no button, tag or title (`FocusTip.spot`). The cyan band on loot_pick's first
  frame was the page roll band spanning a page of windows: it now crosses the windows only
  (`PageTransition.GLASS_META`, set by both scenes for pages over the city).
- **M12: HQ at 1.6.** SAVED keeps off the top bar's tags; a compact dossier shows HP right under
  the name; the Schematics icon sits right after "pay 25".
- **M13:** see the resolved open question: a focus label searches round its node (16
  directions out to LABEL_REACH), then takes a spot clear of other icons (one word a line, then
  cut short with an ellipsis), else is left out (the Site card names it); only YOU ARE HERE and
  threat tags may still cover an icon. The sweeps assert it in the late campaign and for every
  selected Site.
- **M15 (the full-suite hang):** not reproduced (20 runs of `test_horizontal_pass23_screens.gd`
  and 3 full suites pass after the fix; before it, the loops were reviewed). Loops that
  depend on measured geometry are bounded now: the raid map's framing per page
  (RAID_PASSES_MAX, RAID_CHECKS_MAX: a free rect that kept changing reset the per-layout count,
  each pass a new camera and city build), `LegendSpot.place` (maxf / minf with NaN never ended;
  at most SPOTS_MAX spots an axis), route dashes and lure dashes (DASHES_MAX, finite lengths),
  face hatching (HATCH_STEP_MIN) and the SAVED spot search (finite, SAVED_SCREEN_MAX).
- **M16:** the Heat poster's ransom strips close up (to 14 px a letter) so the number and
  "/100" stay on it with a long or pseudolocalised word. The SEND IT lettering's cut under
  pseudolocalisation is the combat agent's (drip_button.gd).
- **SAVED:** two saves in one frame each started a fade; the first one's now dies with the second.
- **New ids (data only; REQUIRED_IDS and the lab):** `net_creep_recede`, `jack_arrive`,
  `jack_arrival_wait` (4 s), `select_ring_pulse`, `loot_reject`, `home_number_fly`, `influence_mark`,
  `heat_number_pop`, `heat_banner`. Retuned: `jack_in` / `jack_out` (0.4 s push), `net_creep`
  (0.6 s, OUT), `jack_fade_reduced` (amplitude 0.5), `heat_pulse` (0.45 s, 0.25).
- **Expectation changes:** `test_anim4_drag_drop` (the ruling), `test_anim6_screen_motion`
  loot pick (two loot_reject falls beside the pick), `test_city_map_sweeps` (labels clear of
  icons asserted in the late campaign and per selection).

#### 2026-09-27 — Animation pass — ANIM-4b: drag and drop in the run
The designer's "drag and drop anything", run side: every item a netrun moves between
places now drags there as well, with ANIM-4's kit and feel. Views only: no rule changed.
Tests: `tests/unit/test_anim4b_run_drag_drop.gd`; strips: `docs/timeline/motion/drag_buy_*.png`,
`drag_shred.png`, `drag_loot.png` (README rows marked ANIM-4b).
- **Same kit as the HQ.** `netrun_scene` owns a `DropLayer` over every page (reset when a
  page is rebuilt; flights in the air keep going) and wires it as `hq_scene` does: `check`
  = `drop_error`, which runs **the button's own rule call** on `dry_session()` (a
  `NetrunSession.from_dict` of the run with its RNG streams, over
  `campaign.duplicate_state()`: the real run and campaign are never touched) and reads its
  refusal; `dropped` → `_on_dropped` makes the same call the button makes. Refusal texts
  name content and Sites as the screens do (the rules speak in ids). Views that open over
  the page (the REMOVE deck viewer, the UPGRADE spinner viewer) get a layer of their own
  added **after** them by the scene (`_modal_layer`), so it draws on top and outlives the
  viewer (it frees itself when done, `DropLayer.retire`). A drop there makes the call the
  viewer's UPGRADE / REMOVE makes at once (the state is final), and the viewer closes as
  that button closes it **once the landing on its wheel or shredder has played** (a
  flight's `on_done`; at once headless / reduce effects; any press ends it): closing first
  left the copy squashing over the Modem page (first capture). Focus then lands on the
  Modem's first control.
- **What drags, and the button path each mirrors:**
  - Modem: a card onto the top bar's CARDS tag = its BUY; a Daemon onto the DAEMONS icon =
    its BUY; a microchip onto a slot of the new small spinner = "Socket into Slot N" in
    the socket list, then BUY (the list stays and aims the carry: a chip picked up with
    the keys starts on the listed slot); a slice upgrade onto a slot of the small spinner
    = the UPGRADE viewer's select that slot + UPGRADE (`overwrite_slice`, the call the
    viewer's UPGRADE makes). In the UPGRADE viewer the slice being installed sits beside
    the wheel (`InstallSlice`) and drags onto a slot = select + UPGRADE. In the REMOVE
    viewer every card drags onto a new SHRED tile beside Close = select the card + REMOVE
    (`remove_card`; pressing the tile is REMOVE too).
    A click on BUY keeps ANIM-6's SOLD + flight; a drag doesn't also fly (`_buy` /
    `_choose_reward` take `fly`), its copy lands on the target instead.
  - The **small spinner** (`SpinnerMini`, new kit piece) sits in the REMOVE A CARD window
    beside the wallet: the slots as wedges in their slice colours with their icons, a cyan
    square where a chip is socketed, SPINNER under it, each slot's pad tooltip named as the
    socket list names it. It is no focus stop (the carry's reticle reaches the slots).
  - Loot: a card onto CARDS, a Daemon onto DAEMONS, a Firmware chip onto a slot of the
    small spinner (shown beside a chip offer; the offer's row gives it its width) = the
    sticker's press (with the slot list's slot). Skip stays a button.
  - Event: a choice that hands over a card or a Daemon drags onto CARDS / DAEMONS = pressing
    the choice. No second place (logged, no drag): a Firmware reward goes on to the loot
    (where it drags onto its slot), an asset reward is carried until a Rack banks it (no
    place on screen), a rescued operative joins the roster at HQ; choices without an item
    are decisions, not items.
  - Mid-run raid interlude: the run's assets and the Armory's are chips (`RunAsset_i`,
    `Armory_i`) above the node rows; a chip onto a node's row = its row's "Deploy run
    asset" / "Deploy armory asset" with that asset picked; a placed asset's Withdraw drags
    onto another row (`raid_move` there) or onto the ARMORY chips (= Withdraw). The lists
    and buttons stay.
  - Not drags (why): the netrun's VIEW LOADOUT and the Daemon tray only show (no rule
    moves anything there); combat cards are ANIM-3's; the route moves the operative, not an
    item (ANIM-5's travel); Rack payouts are the loot above (Schematics and assets bank
    by themselves).
- **Keys, pad, clicks** as ANIM-4: X / Space picks up the focused item; A keeps buying /
  taking / choosing on buttons and picks up the items that only move (raid chips, the
  slice beside the viewer's wheel); the D-pad walks the reticle, A drops, B puts it back
  (and does not leave the Modem while carrying); the pad prompts add "X Pick up" on the
  Modem, the loot, the raid interlude and an event with an item, then "A Drop / B
  Cancel". Click-select-click on move-only items. Tooltips name the drag. After a drop
  the rebuilt page's focus lands on its first control, as after a click purchase.
- **Motion** (ANIM-4's ids reused; two new): a purchase, loot pick or event reward travels
  from where it was let go onto its target **shrinking into it** (`drop_buy` 0.22 s CUBIC
  out, arriving at x0.45: the targets are small top bar tags and slots), a purchase with
  SOLD stamping on the copy as it goes (`sold_stamp`, ANIM-6's), then ANIM-4's settle and
  stamp ring. A deck card dropped on the shredder travels to its mouth and **squashes
  into it** while paper strips run out below (`shred_feed` 0.3 s QUAD in, strips 28 px;
  six strips of fixed lengths, no randomness). Raid chips land with ANIM-4's
  `loadout_swap`. Refusals (not enough Cycles, a chip that fits no slice there, a full
  node) are ANIM-4's: the no-entry mark shakes, the item glides home, the rules' reason is
  a toast. Variants shown (strips): `drop_buy` 0.16 s / x0.35, **0.22 s / x0.45**, 0.32 s
  / x0.6 (card to deck, chip to slot, loot to deck); `drop_reject` 0.12/3, **0.20/6**,
  0.35/10 (not enough Cycles); `shred_feed` 0.2 s / 18 px, **0.3 s / 28 px**, 0.45 s / 40
  px. Picked: the snappy middle, matching ANIM-4's landing; the slow ones held the item
  over the top bar after the Cycles had already rolled, the fast shred read as a vanish.
- **Rules of the pass kept**: the state is final when the drop's call returns. Reduce
  effects and headless: no pulses, flights, marks or strips, the end state at once. Any
  press during a landing completes it. Layout at 1.0 / 1.3 / 1.6 checked: the small
  spinner inside its window and clear of the wallet, SHRED and LEAVE; the REMOVE viewer's
  card grid gives the SHRED tile its room (the window keeps its height); the viewer's
  slice beside the wheel over no slot; a chip offer's spinner in its row with Skip on
  screen; the raid chips wrap inside the 1280 width.
- New ids (data only; schema unchanged; REQUIRED_IDS and the motion lab updated):
  `drop_buy`, `shred_feed`. Frame capture: `netrun_scene --demo-shop
  --demo-anim=drag_buy_card | drag_buy_chip | drag_buy_refuse | drag_shred` and `--demo-loot
  --demo-anim=drag_loot`, with `--demo-set` for variants.

#### 2026-09-27 — Animation pass — ANIM-4: drag and drop, HQ side
The designer's "drag and drop anything (loadout changes, card use, etc)", HQ side: every
item the HQ, the City Grid, the raid setup and the loadout view move between places now
drags, as interaction and motion. Views only: no rule changed. Tests:
`tests/unit/test_anim4_drag_drop.gd`; strips: `docs/timeline/motion/drag_*.png` (README
rows marked ANIM-4).
- **One kit: `DropLayer`** (`scripts/ui/kit/drop_layer.gd`), a full-screen layer over the
  HQ scene (and one inside the loadout view). A screen registers drop targets (id, the
  item kinds they take, a locator for their rect) and sources (`add_source`: Godot's drag
  forwarding, so any control drags, buttons included). A drop is an intent: the layer
  emits `dropped` / `refused` and `hq_scene._on_dropped` makes the **same call the item's
  button makes** (Signal Up, Call Down). Whether a target takes an item is asked of the
  rules themselves: `hq_scene.drop_error` runs the button's own rule call on
  `campaign.duplicate_state()` and reads its refusal (never a copy of a rule); a target
  where the item already is is not offered. Rule texts name Sites by their names there.
- **What drags, and the button path each mirrors:**
  - Raid setup: an Armory card onto any claimed node, on the map or its YOUR NODES row =
    pick the node, then press the card (`deploy_asset`); the node's ANIM-5 asset drop
    (`play_asset_drop`) is the landing and the forecast stamp shows the new projection. A
    placed asset (its badge in YOUR NODES, its Withdraw / "> Site" buttons, or the picked
    node itself on the map) onto another node = its "> Site" button (`move_asset`, the drop
    plays on the new node), onto DEFENSE LOADOUT = Withdraw. Picking the picked node again
    no longer rebuilds the page (so a press on it can go on into a drag).
  - HQ: a crew dossier onto a claimed node of the CITY GRID monitor = Station on it; onto
    CORE = Recall (refused, with the reason, when they are at HQ already). Black Market: a
    Recruit button onto CREW // ROSTER = the button; a next-run boost onto the next run's
    kit (a "queued: ..." slot now always shown) = the button. A click on either buys as
    before and the item flies (`market_fly`: 0.45 s, 60 px arc) to where it went; the new
    dossier or kit line shows as its copy lands.
  - City Grid: the Site card lays the living crew out as small Polaroids (`CrewChip`) above
    JACK IN; one dropped on JACK IN = picking them in the list (`pick_operative`; the
    designer's ruling of 2026-09-27, applied in ANIM-R1: "prefer select, then jack in", so
    the drop no longer launches). Only pressing JACK IN starts the run. The list stays.
  - Loadout view, SPINNER tab, Rank 3: the class's ring segment swaps (and "Class default")
    sit beside the wheel as chips; one dropped on an inner ring segment = the dossier's
    "seg k" list (`swap_segment`).
  - Not HQ-side drags (why): the HQ has no rule that moves cards, Firmware, Daemons or
    slices (they change in the netrun's Modem and loot, ANIM-4b's), so the deck viewer and
    the Daemon tray stay view-only; the roster has no order to drag.
- **Keys and pad**: X (keyboard Space, the `end_turn` action, unused on these screens) picks
  up the focused item (a dossier's own order buttons pick up its operative); A picks up an
  item that only moves (crew chips, swap chips) and keeps its meaning on buttons that do
  something (an Armory card still deploys to the target, a Recruit still buys). While an
  item is carried the D-pad / arrows step a reticle through every target in screen order
  (the item follows, `drag_follow` 0.12 s CUBIC out), A drops, B (or X again) puts it back.
  The pad prompts say "X Pick up", then "A Drop / B Cancel". The mouse also clicks an item
  that only moves, then clicks its target (click-select-click); the old click-the-node-then
  -the-card path is unchanged.
- **Motion** (all in `ui_motion.tres`; ANIM-3's card drag reused for consistency): pick-up
  pops (`drag_pickup` 0.1 s x1.06) and the slot dims while the item is away; the ghost
  trails the pointer with ANIM-3's lag and tilt (`drag_ghost_follow`, `drag_ghost_tilt`);
  targets that take the item pulse corner brackets (`drop_zone_pulse`), the hovered one
  lights fully; a refusing target under the item shows the drawn no-entry mark (the refusal
  toast's); the pad reticle is ANIM-3's (`target_snap`). A drop snaps the copy from where it
  was let go onto the target (`loadout_swap` 0.2 s, operatives `crew_assign` 0.2 s BACK),
  dips and springs back (`drop_settle` 0.15 s / 6 px) and stamps a ring (`drop_stamp`
  0.25 s / +18 px, new) as it fades; an operative's dossier pops (`crew_assign` x1.1). A
  refusal shakes the no-entry mark on the target (`drop_reject` 0.2 s / 6 px), the item
  glides home (`drag_cancel_return`, ANIM-3's 0.15 s) and the rules' reason shows as a
  toast; a drop on nothing just glides home. Variants shown (strips): `drop_settle`
  0.10/4, **0.15/6**, 0.25/10; `drop_stamp` 0.18/12, **0.25/18**, 0.35/26; `drag_pickup`
  x1.00, **x1.06**, x1.14; `drop_reject` 0.12/3, **0.20/6**, 0.35/10 (picked in bold: the
  handoff's "zine, tactile, 0.2-0.35 s" and ANIM-3's snappy card drag).
- **Rules of the pass kept**: the state is final when the drop's call returns; motion plays
  on top. Reduce effects and headless: no pulses, flights or marks, the end state at once.
  Any press during a flight completes it. The layer adds nothing to layout (new pieces:
  the Site card's crew chips, the next run's kit slot, the swap column beside the wheel;
  checked at 1.0 / 1.3 / 1.6). Tooltips name the drags; focus lands on the target after a
  pad drop.
- New ids (data only; REQUIRED_IDS, the lab and the schema unchanged otherwise):
  `drop_stamp`, `market_fly` (124 entries). Retuned: `drag_follow` (0.12 s CUBIC, the
  carried item's glide), comments of the ANIM-1 drag ids now say what each drives.
- Frame capture: `--demo-anim=drag_asset`, `drag_asset_refuse` (`--demo-raid`),
  `drag_crew`, `drag_crew_cancel`, `drag_crew_refuse` (`--demo-grid`), `drag_loadout`,
  `drag_loadout_cancel` (`--demo-hq`) on the HQ scene; `--demo-tune` for variants.

#### 2026-09-27 — Animation pass — ANIM-6: screens, menus and ambience
Roadmap 4.13 (the HQ's non-map panels), 4.17-4.24. Strips with variants:
`docs/timeline/motion/` (README table). Every value is in `ui_motion.tres`.
- **Screen transitions** (`PageTransition`, 4.17): terminal glass slides in from an edge
  (`panel_in` 0.22 s, 48 px, CUBIC out) with a one-frame CRT roll (`panel_crt_roll`: the
  glass drops 6 px and a bright scan band crosses it for its first frame); paper drops in
  and settles on its tape (`panel_drop` 0.22 s, 24 px, BACK out). A page's look comes from
  its surface (`look_of`: a zine paper panel or note = paper). Snappy 0.14 s / 32 px read
  as a cut; heavy 0.24 s / 96 px dragged on every page change; BOUNCE made paper jelly.
  Used by the netrun (`_set_panel`: route, Modem, loot, event, raid, end), the HQ (home
  from the left when coming back, Grid, raid, codex...), the title's pages (title → HQ is
  the HQ's first page entering), the pause menu (drops), Options and the Codex inside it,
  the confirm dialog and a newly recruited dossier. The helper moves the page by an
  offset from wherever its container lays it out, so it works in any container; the page
  is clear for its first frame (before layout). **A page rebuilt on the same screen does
  not re-enter** (the Modem after a purchase, the HQ after every action): only a new
  screen does (`entering`). **Focus lands when it ends**; any key, button or click during
  it completes it (and the fans, drips, typing and the sign under it,
  `PageTransition.settle`) and does nothing else, like a SEND IT skip.
- **Menus** (`MenuMotion`, 4.18) on the title's main menu, the HQ deck menu and the pause
  menu: the focus box slides from the old line to the new (`menu_highlight` 0.12 s QUAD
  out), the new line types in (`menu_type` 0.02 s a character, at most 0.18 s a line: its
  new amplitude; 0.4 s felt like waiting on the menu), and a block caret blinks after the
  focused line's words (`menu_cursor_blink` 0.5 s half-period; we read "the `> ITEM`
  cursor" as the terminal caret on the selected line). Typing holds the line's size, so
  nothing moves; a key press completes it; the first focus after a page opens shows at
  once (the page entrance is the motion then). The caret is steady under reduce effects.
- **Modem** (4.19): on entering, the neon tubes warm up (`modem_sign_warmup` 0.8 s: each
  tube lights at hash-picked steps, unlit = its colour darkened) and the circuit traces
  light one after another from 0.35 s, CYBER SHOP last (`modem_trace` 0.6 s). 0.45 s
  missed the flicker; 1.2 s left the sign dark while the player shops. A purchase: SOLD
  stamps on the item (`sold_stamp` x1.5 → 1, 0.14 s BACK), then a picture of it flies to
  its top bar icon (`buy_fly` 0.4 s CUBIC in-out, arriving at x0.35: cards to CARDS,
  Daemons to DAEMONS, chips and slices to VIEW LOADOUT) while Cycles roll down. The BUY /
  SHRED stickers flap on their tape while their item is hovered or focused (`note_flap`
  4°). **`FlightFx`** is the shared flight / stamp layer (a CanvasLayer on the screen, so a
  page rebuilt under it does not cut it): `fly(screen, source, to, id, stamp, lift)`,
  `fly_node(...)` for a node copy, `stamp_on(...)`, `finish_all`, `active_count` — open to
  ANIM-4 (asset drops). The picture is the source's last drawn frame (one viewport read
  on the click); headless it is a paper card of the same size.
- **Loot** (4.20): the stickers fan in from the foot of their row (`loot_fan` 0.3 s CUBIC
  out, 0.06 s stagger, 8° a card; drawn offsets, the slots never move); the picked card
  lifts 12 px and flies to the CARDS tag (`loot_pick` 0.35 s, its amplitude is the lift);
  Cycles and Schematics **count up** on the top bar when they rise (`count_up` 0.6 s).
- **Subtitles** (4.21): each page types in at 0.025 s a character (40 cps: ahead of
  reading, so it never holds the reader back; 0.045 s felt slow on long DISPATCH lines),
  the inline speaker's name shows at once, the bar slides in from above (`subtitle_bar_in`
  0.2 s, 40 px) when it appears. **Paging respects the typed text**: a page's time starts
  once its words are all shown. Any press shows the page whole. Options → Accessibility has
  "Subtitles type in (off: each line shows at once)" (`Settings.subtitle_typing`, on by
  default, saved). Only `visible_characters` changes, so `current_text()` and tests read
  the whole page at once. The Terminal event's text types in the same way (`Typing`).
- **Drip lettering** (4.22): the drips grow from the letters the first time a tag appears
  this session (`drip_grow` 0.6 s QUAD out; a page rebuilt with the same tag does not
  regrow it), then hold; hovering or focusing gives one halo pulse (the jitter reaches out
  to twice and back, `drip_halo` 0.4 s), then the steady halo. Nothing loops. ELASTIC
  wobbled like jelly; 0.35 s was missed.
- **City ambience** (4.23): the live dashes now show only on the busiest streets
  (`city_traffic` amplitude 0.55 of the street's traffic, 2.8 s along a lot; they were
  every recorded spark at 0.3 / 1.4 s) as short bright dashes with a white core; only a
  third of the HQ name signs flicker (`city_sign_pick` 0.34, `hq_sign_flicker` period
  3.2 s, a 0.22 s dip to 0.45 alpha). Both stop under reduce effects. The city stays one
  baked draw plus the light FX layer. **Profile** (`tools/design_lab/profile_frames.gd`,
  600 frames after 120 warm-up, vsync off, RX 6700 XT, 1280x720): title (the whole-screen
  panning city) mean 1.07 ms before and 1.07 ms after (p95 1.39-1.58 → 1.45-1.50), 0.77 ms
  with reduce effects; HQ `--demo-hq` (city through the window plus the HQ idle) 2.08 ms
  before → 1.89 ms after (p95 2.52-2.74 → 2.23-2.40, GPU 0.90-1.11 → 0.95-0.99 ms), 1.70 ms
  with reduce effects. The ambience costs nothing measurable.
- **Top bar** (4.24): a tag whose value changed bumps (`sticky_bump` x1.08, 0.12 s BACK)
  and its number rolls from the old value (`number_roll` 0.3 s; `count_up` for rising
  Cycles / Schematics). Tags are matched by name, so only a changed value moves; drawn
  only (rects never move). The CAMPAIGN / THIS RUN captions cross-fade when the set
  changes (`caption_crossfade` 0.2 s). x1.15 over 0.2 s shouted on every purchase.
- **HQ idle** (4.13): the deck monitor hums (`CrtHum`: a faint band rolls down the glass
  once per 2 s, 0.06 alpha), JACK IN's rings breathe (1 ↔ 1.04 over 2.4 s each way), the
  pirate radio types in on arrival (`radio_type` 0.03 s a character), a crew Polaroid
  tilts 3° further while its dossier is hovered (`polaroid_tilt`, from wherever the
  dossier lays it out), a new recruit's dossier drops in on its tape, and a Black Market
  boost or unlock stamps SOLD where its button was. The strong hum (0.14) read as a fault.
- **Event** (4.19-4.21 family): a choice's outcome icons pop when it is hovered or
  focused (`event_outcome_pop` x1.15); the chosen outcome stamps down over the next screen
  as it comes in, holds and fades (`event_choice_stamp` 0.6 s).
- **Small pieces**: the pad prompt row fades in when its prompts change
  (`pad_prompts_in`), a focus tip fades in (`focus_tip_in`), the SAVED stamp stamps down
  (`saved_stamp_in` x1.35 → 1) before its hold and fade.
- **Text size / language changes**: nothing animates (checked: a settings change re-lays
  the page out with no entrance, flight or bump; tested).
- **Reduce effects / headless**: every piece shows its end state at once (no helper node
  is even created), focus is given at once as before, flights and stamps are skipped.
  Scene captures take `--demo-set` / `--demo-speed` (`MotionDemo`), and the netrun has
  `--demo-buy`, `--demo-pick`, `--demo-choose` to act 30 frames in.
- New ids (data only, required by content validation): `saved_stamp_in`,
  `pad_prompts_in`, `focus_tip_in`, `event_outcome_pop`, `event_choice_stamp`,
  `sold_stamp`, `caption_crossfade`, `city_sign_pick`. Retuned meanings (comments in the
  .tres): `menu_type` amplitude = most seconds a line, `buy_fly` amplitude = every
  flight's arrival scale, `loot_pick` amplitude = lift px, `city_traffic` = seconds a lot
  and the traffic a street needs, `hq_sign_flicker` delay = dip seconds, `modem_trace`
  delay 0.35 s. No schema change. Words added: "SOLD", the typing switch's label.

#### 2026-09-27 — Animation pass — ANIM-3: card targeting and execution
- **Hover** (`card_hover`, 0.15 s, 12 px): the sticker lifts, tilts from its resting
  angle to 0 and glows. The lift and the deal-in offset are *drawn* offsets
  (`ZineCard.lift`, `draw_offset`, `draw_tilt`): the card's rect never moves, so the hand
  never shifts under the cursor and layout checks are unaffected. Every ZineCard gets it
  (loot and shop stickers too: one card kit).
- **Pick-up / drag** (`card_pickup` pop; `DragGhost`): the drag preview trails the cursor
  with an exponential lag (`drag_ghost_follow`: duration = time constant 0.08 s, amplitude
  = ghost alpha 0.6) and tilts with the cursor's speed (`drag_ghost_tilt`: 0.12 s smoothing,
  8° most). Variants tight 0.04 / loose 0.16 / 0.08: 0.08 reads as "carried" without
  feeling late.
- **Aiming** (mouse, keys and pad alike): valid zones pulse (`drop_zone_pulse`, the
  unhovered ones between 0.55 and 0.28 alpha; the hovered one stays full); the aim line
  draws in from the card each time the aim moves (`aim_line_draw`); a bracket reticle on
  the motion layer glides to the aimed zone with a snap pop (`target_snap`); the RAM cost
  chips blink while aiming (`ram_pending_blink`).
- **Cancel** (drop on nothing / on no legal target): a copy glides from where it was let
  go back to the card's slot (`drag_cancel_return`, chosen snappy 0.15 s over 0.3 heavy
  and 0.22 back-eased), the slot's card shows again when it lands. Key / pad cancel never
  moved the card, so nothing flies.
- **Play**: the card copy flies from its slot (or the drop point, upright) to the centre
  of the zone the action used (captured before the engine call), grows, stamps down
  (`card_stamp`) and dissolves into an acid burst (`effect_burst`) — or, with `exhaust`,
  curls flat and darkens with embers (`card_exhaust`). Chosen snappy: `card_play` 0.22 s,
  `card_stamp` 0.1 s (heavy 0.4 / bouncy 0.3 back-eased shown). The effect (spin, nudge,
  numbers, deaths) waits for the stamp.
- **No reflow under the cursor**: while the card flies, the hand keeps a gap in its slot
  at the old card scale; the gap closes (`hand_reflow`) only once the cursor is off the
  hand. Hand lookups go by `drag_index`, never child index.
- **Draw / discard**: SEND IT sends the old hand to a discard pile at the hand's right
  end (`card_discard` arc, staggered by `card_draw`'s delay); the new hand deals in from a
  deck pile at its left end with a fan (`card_draw`: 0.25 s, 0.04 s stagger, 6° fan) on
  the turn-start draw beat. The piles are drawn only while cards move (`card_pile`), so
  the static layout gains nothing.
- **RAM** (`ram_tick`): the chips drain / refill one chip per 0.05 s with a pop; the number
  is always the state's. SEND IT holds the old RAM until the turn-start RAM beat.
- New ids: `drag_ghost_tilt`, `card_pile`, `hand_reflow`, `ram_tick`, `ram_pending_blink`
  (data only, required by content validation).

#### 2026-09-27 — Animation pass — ANIM-2: spinners and end-turn resolution
- **The replay rule.** The engine's state is final when an action returns; motion replays
  the same `events` array on top (GDD 2.10: preview = result). `ResolveBeats.build(before,
  events)` turns events into beats (one per damage / heal / block / shield / evade /
  status / corrupted / death / breach / spin / orbit / migrate / RAM / draw / combat end,
  in event order) and tracks HP only by subtracting the events' own numbers, so the beats
  end on the state's HP (tested). It never runs a rule; the pulsing needle of a beat is
  picked from the landing events (the next needle of the actor on a slice of that kind).
  Views are overridden, never the state: `WheelView.shown_state` (a snapshot the scene
  took before SEND IT), `anim_rotation`, `anim_pointers`, `anim_hp`, `lag_hp`...
- **SEND IT sequence** (`resolve_sequence` = 1.45 s budget at 1x; variants 1.2 / 1.8 / 1.45
  shown, 1.45 kept: beginners asked to *see* what happened and it still fits "under
  ~1.5 s"). Press: the drip lettering squashes (`send_it_press`) and the drips run
  (`send_it_drips`). Then: needles latch (precision landings, all at 0); beats one gap apart
  in resolve order (defensive, offensive, statuses; a gap more at each pass), the gap being
  `resolve_beat` squeezed so everything fits; each beat pulses its needle (or satellite
  token), draws a hit line attacker → victim (`hit_line`), pops a number, drains the HP arc
  with a white lag bar (`hp_drain`, `hp_lag`), stamps statuses on their slice
  (`status_stamp`), cracks dead wheels; then the turn start: both wheels spin to the next
  landing (`wheel_respin`; enemies `enemy_turn_spin` 0.15 s later), needles orbit / migrate,
  RAM refills, the hand deals in; the LAST TURN plate slides up last (`last_turn_reveal`).
  The tags and NEXT plates hide while it plays (they forecast the *next* turn) and flip back
  in at the end. **Any press** (key, mouse button, pad button) skips to the end state and
  does nothing else (so a double click on SEND IT never ends two turns).
- **Numbers** float inside the victim's hub (inner disc x 0.62), stepping left / right when
  several land together: needles only reach the slice band and satellites sit outside the
  rim, so a number never covers the next resolving needle (tested for every beat at
  1.0/1.3/1.6). Damage red "-N", soaked hits "N BLOCKED", guard gains cyan "+N BLOCK /
  SHIELD", heals green "+N HP"; crits (a CRIT slice or a Perfect needle) are 1.5x with a star
  burst. Existing word keys only (no new translation keys).
- **Spin** (`wheel_spin` card spins, `wheel_respin`, `enemy_turn_spin`): the ring runs the
  exact ticks the core moved (rotation is unbounded, so the distance is exact) with the
  entry's ease, overshoots by amplitude x 0.1 tick and settles over the last 30%; its time
  scales with sqrt(distance in half turns) within 0.55x-1.35x of the entry (the handoff's
  0.25-0.6 s). Chosen snappy (0.35 s card spin, 0.4 s respin, overshoot 0.2 tick, CUBIC)
  over heavy (0.55 s QUART) and bouncy (BACK: its built-in overshoot grows with distance and
  showed a wrong slice on a 70-tick respin). Slices blur (faint trailing copies) above
  `wheel_spin_blur`'s 12 ticks/s.
- **Nudge** (`wheel_nudge` 0.08 s, 2 px recoil; `inner_ring_turn` for the inner ring): each
  step travels 70% of its time then the disc kicks back. Steps queue; a queue of n steps
  runs each at 1/n speed so it catches up; the last queued step is forced onto the core's
  tick (`sync_nudges`), so rapid input never desyncs (tested).
- **Precision landings**, distinct in greyscale: Perfect = inversion + 2-frame freeze + a
  limited `Fx.flash` + needle pop; Good = a clean white ring off the rim; Partial = stutter;
  Miss = static flecks over that slice only (it replaced the whole-wheel blink).
- **Pointers**: migrations glide the short way round (`pointer_migrate`); orbits leave a
  fading dashed trail arc (`orbit_trail`). The flicker stays.
- **Intent tags** flip on their tape (`intent_flip`, 90°) only when their text or chips
  change: the content signature is compared at draw time, so re-setting the same chips on
  every hover doesn't jitter.
- **Rewind**: VHS bands over the arena and a 5-step tape stutter of the rings and HP back
  to the restored state (`rewind_scrub`); every shown value stays between the two states,
  so it never crosses the checkpoint.
- **Death / breach / end**: a dead wheel falls apart into its slices (`enemy_break`,
  chosen heavy 0.75 s / 160 px: the climax of a fight) and its dim ghost fades back
  (`dead_wheel_fade`); a hub breach shatters the hub glass (`hub_shatter`); defeat breaks
  the operative's wheel; VICTORY / DEFEAT stamps over the arena (`victory_stamp`), the
  victory flash moved onto that beat. The netrun now waits for the replay (`motion_settled`)
  and then holds `combat_end_hold` (0.8 s, the old inline number).
- **FLIP** squashes the disc to a line and back (`wheel_flip`).
- **Reduce effects / headless**: nothing is captured or played; the end state shows at
  once. Tests drive the live path with `Motion.force_live`.
- Frame strips with variants: `docs/timeline/motion/` (README table).

#### 2026-09-27 — Animation pass — ANIM-5: campaign, map and raid motion
Handoff items 4.1, 4.12, 4.14, 4.15, 4.16, the city influence change the designer asked
for, and the HQ mini-map. Views only: no rule changed; the resolver's `move` event gained
two facts it already computed (below). Every value is in `content/config/ui_motion.tres`.
Reduce effects and headless show every end state at once (the jack: one short fade under
reduce effects). Tests: `tests/unit/test_anim5_map_motion.gd`. Frame strips:
`docs/timeline/motion/` (README rows marked ANIM-5).
- **City colour influence (the designer's ask).** A change of territory no longer jumps.
  The city still bakes once per look (H20's static image stays): the new look is baked
  while the old image stays on screen, then the new image shows through the old one as
  the tint spreads from the Site(s) whose pull changed (`InfluenceSpread`, pure; mask
  shader `shaders/influence_reveal.gdshader`). Distance is Manhattan along the street
  grid in lots, plus a per-block hash jitter, so whole blocks turn along the streets; a
  light band in the new owner's colour (the Cell's pink, or the corporation's) rides the
  front. Whatever changed beyond the front's reach (a raid's sway over the whole
  territory) cross-fades in behind it. A sway-only change spreads from the corporation's
  HQ. Values: `influence_spread` 1.0 s OUT CUBIC, reach 10 lots (CityInfluence.RADIUS is
  7.5); `influence_crossfade` 0.6 s after 0.4 s, IN_OUT SINE, front edge 1.5 lots. The
  bake happens BEFORE the spread (not at its end, as first sketched): then the end state is
  pixel-exact (the real bake) and the bake's hitch never lands mid-motion. It plays
  wherever the change is first seen: each city family (net/physical, district, campaign)
  remembers the influence it last showed (`NeonCity._seen`), so a Site cleared in a run
  spreads when the HQ backdrop shows it on return (and on the netrun's summary). Headless
  never spreads (no bake); an old image evicted from the cache leaves the light front only.
- **Raid execution (4.15).** The playout is built from the events the resolver returned
  (`RaidBeats`: grouped by step, beats in the resolver's phase order: enter, move/held,
  ICE LOCK and ghost holds, shots one after another half a trace apart, then damage,
  Disabled, Seized; the raid's end is its own group) and drawn on the city map by a
  `RaidFxLayer`: threats travel the street route between nodes (`raid_move` 0.5 s IN_OUT
  SINE), gun traces (`turret_trace` 0.15 s) with a hit ring (`raid_hit_effect`), ICE
  LOCK rings close from 2.2x (`ice_lock_ring` 0.25 s) and leave a frost ring while
  held, a DECOY's gold lure line pulls a threat 8 px aside (`decoy_fire`), numbers rise
  24 px off nodes (`node_damage_number` 0.6 s), HOLDS / DISABLED / SEIZED / BREACHED
  stamps flip in from 90 degrees (`raid_flip` 0.2 s), home integrity drains with a white
  lag bar (`home_lag` 0.45 s after 0.2 s), a rest of `raid_step_gap` 0.2 s after each
  step, and a Seized node spreads a corporate tint disc until the city's own tint lands.
  At 1x a typical step reads in about 1.2-1.8 s. The playout starts from the Grid as it
  stood (a view copy of the campaign), and the city holds its pre-raid tint
  (`NeonCity.pin_influence`) until the end, then lets the result spread (one bake). The
  end is snapped to the resolved raid (`last_raid.home_after`, node outcomes), never a sum
  of the beats. The setup's ForecastStamp rides along in the feed and resolves into the
  real verdict ("RAID / RESULT:", solid ring, `forecast_stamp_resolve` pop). Speed:
  1x / 2x / 4x set `Motion.speed` for the playout (the panel's clock and every motion it
  builds), back to 1x when it ends. Skip jumps every beat to its end and goes straight to
  the summary (HQ) or on (netrun). A click or accept press ends the current step's motion.
  The mid-run raid (netrun) plays the same way. Resolver facts: `move` events now carry
  `target` and `decoy` (whether a DECOY's pull chose the target), the values the routing
  already used (`_decoy_site` factored out; results and hashes unchanged, tested).
- **Answer to the ANIM-1 open question (does a sped-up raid hurry the city?): no.** The
  city backdrop (window lights, beacons, traffic, rain) keeps its own clock at every
  speed; 4x beacons would strobe. Everything that belongs to the raid (tokens, traces,
  numbers, stamps, the map's route dashes and packets) runs at the chosen speed.
- **City Grid / raid setup (4.14).** Selecting a Site draws its roof outline on (stroke
  reveal with a bright head, `site_outline_draw` 0.4 s OUT CUBIC) and its ring eases in
  from 1.8x (`select_ring_ease` 0.25 s OUT BACK). The camera eases instead of jumping: the
  net city hangs from a camera rig (`WireframeBackground.rig`). The camera itself always
  changes at once, so every H22-H24 fit and label layout reads the real frame (fits run
  with the rig at rest, `unrigged`); the rig only holds the old picture while the page
  refits and then eases it to the new one (`map_camera_ease` 0.5 s IN_OUT CUBIC). The
  camera leans toward the selected Site (`grid_lean`): at most 90 px, and only inside the
  slack that keeps every node in the fitted area, so the H23/H24 framing holds at the end
  state (tested). The raid playout's follow camera eases the same way, and the raid setup holds its map still while it rebuilds after a deploy or a new target (then eases to the refit). Threat route
  dashes crawl toward home at `route_crawl` 30 px per 1.0 s (the old DASH_SPEED, now in
  the table). Deploying an asset: it drops 24 px onto its node with a stamp ring
  (`asset_drop` 0.25 s BOUNCE); the hook for ANIM-4's drag and drop is
  `hq_scene.play_asset_drop(site_id)` (`CityMapOverlay.drop_asset`). The folding map key
  (H24 K1) slides its rows 14 px in and out with a fade (`legend_fold` 0.18 s); the map
  is framed for the folded line throughout, and the rows hide when they have slid out.
- **Heat thresholds (4.12).** `Fx.heat_pulse` is wired: `HeatPoster` remembers the Heat
  each campaign last showed (`_seen_heat`, view memory) and plays, once the poster shows
  and no jack runs: one pulse per threshold crossed going up (two at once play a pulse
  apart), the ransom letters shake once (`heat_letters_shake` 3 px), and the band word
  stamps on from 1.3x with an ink box (`poster_stamp`). The pulse also sends the
  corporation's wireframe creeping in from the screen edges over the zine layer to 30 %
  of the half-height and back (`net_creep` 1.2 s; `shaders/corp_creep.gdshader`). A
  steady value plays nothing; a crossing down (Heat bought off) only stamps the band (no
  pulse: the corporation's attention fading is not a threat event). Nothing stays on.
- **Netrun route (4.16).** Choosing a node applies the rule at once, then the route map
  plays the move before the node's screen opens: a light pulse with a fading trail runs
  the street route and carries the "you are here" marker (`route_pulse` 0.4 s), the new
  node pops from 1.2x with the marker on it (`node_pop` 0.25 s BACK) while the node left
  behind dims to 0.5 (`visited_dim` 0.3 s). About 0.65 s; any input (or another choice)
  skips it. The route map's "you are here" ring eases in when the map opens.
- **Jack in / jack out (4.1).** The real version (`Fx._transition`): the HQ scene scales
  2.6x about its deck CRT (the monitor on the HQ page, or the Site card's JACK IN;
  `Fx.JACK_FOCUS_GROUP`) while the screen dissolves cell by cell from that point into the
  wireframe city (the net's iso lattice) with scanlines rolling (`jack_scanlines` roll
  0.45 s, strength 0.35; `shaders/jack_cover.gdshader`); the scene changes under the
  opaque cover, and the net arrives from 1.24x as the cover clears. Jack out is the
  exact reverse (the net pulls back, the HQ comes out of the CRT from 2.6x). 0.8 s
  (`jack_in` / `jack_out`, IN_OUT CUBIC: the push eases in, the arrival out). No frame
  shows both scenes (tested at the switch). Reduce effects: a 0.2 s fade through black
  (`jack_fade_reduced`). Headless: the switch at once. The old growing CRT rect is gone.
- **HQ mini-map.** A Site whose status changed since the mini-map last showed (a run
  cleared it, a raid Seized it) pulses once, a ring growing 18 px as it fades
  (`minimap_pulse` 0.6 s); the home "you are here" rings (and a selected ring) ease in
  (`select_ring_ease`). Only the HQ's mini-map remembers (the Grid page's hidden model
  never counts as seen).
- **New ids (data only; REQUIRED_IDS and the lab updated):** `jack_scanlines`,
  `raid_step_gap`, `home_lag`, `minimap_pulse`, `select_ring_ease`, `legend_fold` (111
  entries). Retuned: `jack_in` / `jack_out` (0.8 s, zoom 2.6), `net_creep` (reach 0.3),
  `map_camera_ease` (lean 90 px), `heat_pulse` (peak 0.5, was 0.85), `route_crawl` (30 px per s), `ice_lock_ring` (start
  2.2x), `influence_spread` / `influence_crossfade` (above).
- **Variants shown (frame strips, docs/timeline/motion):** influence_spread 0.7 / **1.0** / 1.4 s (1.4 lingers after the panels have settled); raid_move 0.35 / **0.5** / 0.7 s (0.35 skips past the route, 0.7 drags a four-step raid past 6 s); heat_pulse peak 0.85 / **0.5** / 0.3 (0.85, ANIM-1's value, tore the UI apart; 0.3 barely reads as a threat; retuned); jack_in 0.6 / **0.8** / 0.9 s (the handoff's "heavy"); route_pulse 0.3 / **0.4** / 0.6 s; site_outline_draw 0.25 / **0.4** / 0.6 s. Picked values in bold; the owner may swap any of them in the table.
- Frame capture: `--demo-anim=<id>` on the HQ scene (`site_select`, `influence_spread`,
  `raid_playout`, `asset_drop`, `heat_pulse`, `jack_in`; with `--demo-grid` /
  `--demo-raid` / `--demo-hq`) and on the netrun scene (`--demo-run
  --demo-anim=route_pulse`) play one motion once the city has baked and print "anim5: <id>
  starts on frame N"; `--demo-tune=<id>:<duration>[:<amplitude>]` plays a variant from a
  duplicate of the table.

#### 2026-09-27 — Animation pass — ANIM-1: motion foundation
The designer made motion its own Animation pass ("nothing should be deferred"). ANIM-1
makes motion tunable before any new effect
is built (ANIMATION_HANDOFF 3).
- **Schema (CLAUDE.md rule 8):** two new resources in `scripts/data/`.
  `UiMotionEntryData` holds `id`, `duration`, `delay`, `ease` (Tween.EaseType), `trans`
  (Tween.TransitionType), `amplitude` and `enabled`. `UiMotionData` holds `entries` and
  `REQUIRED_IDS`. The table is a sub-resource per entry, so one entry reads as one
  block in the .tres and the lab prints paste-ready lines. `amplitude` has no unit of
  its own; the helper and the entry's comment name it (px for slides, lifts and shakes, a
  scale for pops, an alpha for fades and blinks, degrees for tilts, frames for the hit
  freeze). The schema smoke test round-trips both classes and checks that the shipped
  table has every required id.
- **One table, loaded by path.** `ContentRegistry` records the `UiMotionData` it scans
  (`motion`, `MOTION_PATH`), like the campaign config. A missing table fails content
  validation (`tools/validate_content.gd`) but not `ContentRegistry.validate()`. That
  keeps the registry's existing tests exact, and rules never read motion. Entry ids
  share the content id namespace, so the registry's duplicate check guards against clashes.
- **105 entries**: every roadmap item 4.1-4.24 has at least one id, plus the shared ones
  (`screen_flash`, `hit_freeze`, `saved_stamp`, `toast`). 33 more cover the pass scope the
  designer added beyond the roadmap. Raid execution: `ice_lock_ring` (not `ice_lock`, an asset id), `decoy_fire`,
  `raid_hit_effect`, `node_damage_number`, `forecast_stamp_resolve`. Card targeting:
  `card_pickup`, `drag_ghost_follow`, `drop_zone_pulse`, `aim_line_draw`, `target_snap`,
  `drag_cancel_return`. Card execution: `card_stamp`, `effect_burst`, `card_discard`.
  End-turn resolution: `resolve_beat`, `block_number`, `heal_number`, `hp_drain`,
  `status_stamp`, `last_turn_reveal`. Spinners: `wheel_respin`, `inner_ring_turn`,
  `pointer_migrate`, `pointer_orbit`, `enemy_turn_spin`. Drag and drop: `drag_pickup`,
  `drag_follow`, `drop_settle`, `drop_reject`, `loadout_swap`, `crew_assign`. City
  influence: `influence_crossfade`, `influence_spread`. Screen transitions, number rolls
  and top-bar bumps already had ids (4.17, 4.24). Ids are data: adding one needs no
  schema change. Where the handoff gives a
  range, the pick is its middle or the existing value. `jack_in` / `jack_out` keep 0.7 s
  (range 0.6-0.9). `wheel_spin` is 0.45 s for a half turn (range 0.25-0.6). `wheel_nudge`
  is 0.1 s (under 0.12). `card_*` run 0.15-0.35 s (0.2-0.35). `panel_in` is 0.22 s (under
  0.25). `intent_flip` is 0.15 s. `drip_grow` is 0.6 s. `sticky_bump` is 1.08 over
  0.12 s. `resolve_pass` stays 0.35 s: a full resolution of four passes plus statuses
  stays under 1.5 s. Values for effects later slices build are starting points; those
  slices may add ids.
- **`Motion` kit** (`scripts/ui/kit/motion.gd`): `run`, `fade`, `pop`, `slide_in`,
  `shake`, `blink`, `loop_pulse`, `number_roll` and `stop`, plus `seconds` / `delay_of` /
  `amplitude` / `live` for code that builds its own tweens. It returns null and applies
  the end state at once under reduce effects, under a headless display server and for a
  disabled entry (`force_live` lets tests and captures animate headless; reduce effects
  still wins). A helper started again mid-motion settles on the true rest value, which
  node meta records. `Motion.speed` (`set_speed`, clamped to 0.25x-4x) divides every duration
  and delay the kit hands out. It serves the lab (0.25x-2x) and raid playback (1x/2x/4x). Ambient loops (beacon
  period) read the raw duration, so a raid at 4x doesn't strobe the city.
- **Inline numbers moved**: `Fx.flash` (strength/seconds default to `screen_flash`),
  `freeze_frames` (`hit_freeze` frames), `show_saved` (`saved_stamp`: hold 0.6, fade
  1.2), `heat_pulse` (`heat_pulse` duration and peak), `jack_in` / `jack_out` (durations;
  the CRT rect runs between `jack_out`'s 0.3 and `jack_in`'s 1.2 of the viewport, eased by
  the entry). In combat: PASS_DELAY (`resolve_pass`), the Perfect flash
  (`precision_perfect`), the Partial stutter (`Motion.shake` on the wheel's `shake`, now
  redrawn each step, so it shows), the miss blink (`precision_blink`) and the migration
  flicker (`pointer_flicker`, looping). The NeonCity beacon uses `beacon_blink`: its
  period, with amplitude as the lit share. The DripButton hover halo takes its jitter
  reach from `drip_halo`, and the Toast its hold and fade from `toast`. Behaviour is
  unchanged at 1x. The one change: headless runs now show the migration telegraph's
  static state (pointer alpha 0.6, as under reduce effects) instead of a loop no one sees.
- **Motion lab** (`tools/design_lab/motion_lab.tscn`, not exported): it tunes a
  duplicate of the table (`Motion.use_config`), so the loaded resource never changes.
  Each id has a demo kind and a piece in `DEMOS`: the pieces are a ZineCard, a WheelView
  showing a real breaker fight, a StickerButton, SEND IT, a ZinePanel and a number.
  "Copy values" prints the entry's .tres lines and copies them to the clipboard.
- **Capture**: `--demo-anim=<id>` (plus `--demo-speed=<x>`) plays one motion once, on
  frame 6, then holds. `tools/design_lab/frame_strip.py` (Pillow) montages the Movie Maker
  frames into a strip labelled in ms. Verified on this Windows machine; the command is in
  ANIMATION_HANDOFF 6.
- **Tests**: `tests/unit/test_motion.gd` (18 tests) covers the table, reduce effects,
  headless, disabled entries, speed, config-driven values, `stop`, game state and a lab
  demo for every id.

### 2026-09-27 — H23 combat: subtitles that don't blank, wheels sized from the room below, turns that say what happened
From pass 23 (both audits, a first-time player and a player who can't read English
looking at the pass-23 storyboards; GAP_ANALYSIS H23).
- **Subtitle refit** (P1): a line already on screen is re-paged and refitted whenever the
  bar docks somewhere new (`dock_at`, `dock_default`). Zeroing the label's minimum height
  on the move back to the strip had left an empty framed box at almost every fight start.
- **Wheel size**: the centre is no longer fixed at 0.56 of the view. It rises when the HP
  number and the LAST TURN line need room below (`WheelView._center`, `_bottom_need`).
  The radius is the largest that fits the tag, the disc and that block. Below that, the tag
  may clamp under the arrows down to `RADIUS_FLOOR` of the unconstrained size, provided
  its title row still fits. At the biggest text the wheel keeps at least
  `BIG_TEXT_RADIUS_KEEP` (75%) of its 1.0 size. The view's height is fixed and the title
  row and HP block grow with the text, so 80% could not be promised (a fight at 1280x720:
  126 px at 1.0, 97 at 1.6; before, 91, and 60 inside a run). Hub lines shrink, then
  ellipsise, to fit the hub.
- **LAST TURN** splits the resolve from the next turn's start: "-6 HP · +6 AT TURN START"
  (a boss's Auto-Renew heal had cancelled the damage into "NO CHANGE" and disagreed with
  NEXT). It also counts block and shield gained, statuses put on the wheel ("GOT
  CORRUPTED") and statuses an Encrypted slice stopped. A turn that defended and was
  afflicted no longer reads "NO CHANGE".
- **Respin** says what it bought: a note over the hand ("RESPIN -4 RAM: DEFEND · GOOD AIM",
  with "AGAIN" when it landed on the same thing). The sticker reads "RESPIN 4 RAM". The
  toast gains a note mode without the no-entry mark.
- **Status line**: one nudge pair, "Q/E NUDGE YOUR WHEEL", then what the switches switch
  *to* ("W: NUDGE THE TARGET", and "R: INNER RING" only when the nudged wheel has an inner
  ring). "YOURS [W] OUTER [R]" had read as a second nudge pair.
- **Words**: a loss on a tag reads "YOU TAKE 11 HP" / "TAKES 8 HP", not "-11 HP" under DEFEND.
  The folded chip reads "+4 MORE" (the tag tooltip lists every chip). Satellite plates use
  " >2" like the wheels. The aim hint moves over the enemy side, off the RAM row; on a pad
  it names the D-pad and buttons, not "Drop". The tutorial takes its keys from Settings
  and says GOOD AIM / HALF POWER.
- **Satellite tokens** in the bottom sector sit beside the HP block, not on it; their target
  ring and crosshair scale with the token. Tokens are drawn after the tag and the arrows (they are
  hit-tested first), and a token's HP plate goes outward, else to a side, else inward,
  whichever first keeps clear of the tag (at 1.3+ the plate sat under it).
- **Drawn words translate**: the combat's drawn text (tag chips, LAST TURN, the status
  line, NEXT, hub lines, ring segment and wheel names) goes through `tr()`, and through
  `TranslationServer.translate` in static helpers, with format strings as keys. Before,
  only the subtitles translated, and the scrambled storyboard showed these words in
  English. Tooltips and sticker labels are left to translate where they are shown.
- Tests: `tests/unit/test_horizontal_pass23.gd`. Updated on purpose: the pass-21 LAST TURN
  test (resolve plus turn-start parts sum to the real change, now including Renewal
  Engine), the pass-21 pad status test (the switch key rather than "[LT]") and the pass-22
  big-text radius test (`BIG_TEXT_RADIUS_KEEP`, and no fallback clause). Views only: the
  balance numbers stand.

### 2026-09-27 — H23 screens: nothing over a control, speakers once, a key per map, words for every number, buy buttons, pad prompts
Pass-23 screens items S1-S18 (reviewers at text 1.0 and 1.6 with a pad; the horizontal
audit's S14-S18). Views only: no rule or balance changed.
- **SAVED** (S1): `Fx.place_saved` puts the stamp at the first spot along the screen's
  edges (bottom right to left, then the top, then the sides) that covers no usable
  control, map legend or pad prompt row on screen (`Fx.saved_spot`, pure), at the text
  size; the least covered spot when none is clear.
- **Subtitles** (S2, S3, S17): a line that opens with its own sender tag in capitals that
  starts with the speaker's name ("SOLACE COLLECTIONS: ...") keeps that tag as the name
  (`Dialogue.own_speaker`; it was "SOLACE: SOLACE COLLECTIONS: ..."). A page that goes on
  ends in " …" (`CONTINUED_MARK`); a line that pages is wrapped with room for the mark on
  each page's last line (a line that fits in one page is wrapped as before). The raid line
  at 1.6 was paging, but its first page ended mid-sentence with no cue. `say(...,
  translated = true)` skips the second translation: voice lines and event text come
  translated (they were pseudolocalised twice).
- **Voice lines translate** (S15): a voice line's key is `LineSetData.<set id>.lines.<n>`
  (a VoiceLineData has no id); `TextDb.collect` exports them and `tools/export_text.gd`
  regenerated `assets/text/strings.csv`; `Dialogue.speak` says `TextDb.voice(...)`; the
  corporate speaker's name is the first word of its TextDb name. Screen sentences that
  are not content live in `TextDb.UI_TEXT` (exported too; `TextDb.ui_text`).
- **Drawn words translate** (S16): ForecastStamp caption and verdict, HudStats tag names,
  AssetCard numbers' words, StickerButton lettering and the buy button's verb are drawn
  and measured through `atr` / `tr` (accessors `shown_verdict`, `tag_name`,
  `integrity_text`, `shown_text`).
- **Raid map** (S4, S14): one legend, listing only what the raid map shows
  (`MapLegend.show_only(MapLegend.keys_of(graph, grid))`: marks, statuses, link / threat
  edges and node kinds). Framing acts only on a settled measure (the free rect and the node
  icons' box unchanged for `RAID_STABLE_FRAMES` frames: the icons follow the camera a
  redraw or two late, the old pass aimed with stale positions and moved the camera twice
  as far): each pass zooms out as far as needed (never past `RAID_MIN_ZOOM` 0.6, never in)
  and moves the box into the map area right of the legend's column, the area as far as it
  is on screen; a move's size is corrected by how far the last move really took the box;
  at most `RAID_REFRAMES_MAX` (6) passes per layout. Tags make way for the legend as before
  (`avoid_controls`); the test checks node icons, pips, tags and labels against it.
- **Raid words** (S5): an opening sentence (`ui.raid_intro`: "The corp is raiding your
  CORE. Place defences to cut the damage, then RUN THE RAID."); the facts read "HOME 50 >
  40", "STOPPED 0/2", "STRENGTH +0%", "10 ENTRY SITES"; node rows "HP 50 > 40 HOLDS" (the
  map tag keeps "50 > 40 HOLDS" and its tooltip says it is HP and what HOLDS / BREACHED
  mean); asset cards "HP 10" and "1 LEFT", explained in their tooltips. Every badge keeps
  a tooltip.
- **ForecastStamp** (S18): icon, caption and verdict are stacked from their measured
  heights, centred, and shrink together when taller than `STACK_ROOM` of the ring.
- **HQ** (S6, S13): the wanted poster is as tall as its band word (it hung under the paper,
  under the radio note); PIRATE RADIO grows to its words (at least `RADIO_LINES`), no
  scroll bar. Scrub Heat reads "Scrub Heat -5 · pay 25" with the Schematics icon at the
  button's right end ("price_kind" meta) and a tooltip naming the currency and what you
  have.
- **Route key** (S7): `RouteLegend` lists the node kinds the route has (fight, elite,
  event, shop, rack; map icons from `CityMapOverlay.draw_icon`) and what each does; it is
  placed by `LegendSpot` in the room under ROUTE; the zoomed-out GRID VIEW keeps the
  campaign map's MapLegend. Node tooltips start with the same words ("Rack: fight, then
  bank Schematics and assets.").
- **Modem** (S8): every item carries a `BuyButton` (a StickerButton kind: coin, "BUY 45",
  "SHRED 50", "BUY 100-150" for a slice whose price depends on the slot) over where its
  price tag hung; the item stays the pad's focus stop and the sticker shows the pad button
  ("BUY 45  A") while it has focus; clicking the sticker presses the item. Microchip and
  Daemon tiles draw their effect text under the name (the chip icon shrinks for it), in
  the text colour (the disabled shade now dims the art only). `FocusTip` shows a focused
  item's tooltip (the whole text) under it when the focus did not come from the mouse.
- **Outcomes** (S9): `OutcomeRow.shown` drops zero amounts from the row and the button's
  words ("(+0 Heat) +0"); the tooltip says "HP: no change (HP is full)".
- **Event** (S10): the paper's title follows the text size (`ZinePanel.scale_title`) and
  the panel starts `EVENT_TOP_GAP` under the subtitle band; the bar is hidden with no line
  (the dock refit on main keeps a line's label its height).
- **Pad prompts** (S11): `PadPrompts`, a row under the page (it covers nothing), shown
  while a pad is in use: HQ "A Select / Menu Settings", Grid and raid setup add "B Back"
  (B goes to the HQ), route "A Go", Modem "A Buy / B Leave" (B leaves the Modem), loot "A
  Take", event "A Choose"; relabelled on `Settings.hints_changed`. On a keyboard Esc stays
  the settings key (B's action runs only for an event that is not also `open_settings`).
- **Title Continue vs HQ Heat** (S12): not a bug. The title's Continue line summarises the
  newest of the three player slots (`RunManager.latest_slot`); the storyboard plays its
  campaign in its private slot `gut_storyboard`, so its title shot shows the designer's
  own slot 1 (Heat 14) and its HQ shot a new campaign (Heat 0). Left as is.
- Tests: `tests/unit/test_horizontal_pass23_screens.gd`. Updated on purpose: pass20's
  raid order badge expects "HP 50 > 40 HOLDS"; pass21's event row test compares with
  `OutcomeRow.shown`; pass22's route legend test expects the RouteLegend.

### 2026-09-27 — H23 city: mini-map labels apart, labels by their nodes, the key on the map, nodes beside the column
Pass-23 items K1-K7 (the City Grid screen, the map overlay, the HQ mini-map). View-only
(`scripts/ui/kit/`, the Grid page of `hq_scene.gd`); no rule or content change.
- **Mini-map labels are placed (K1).** `GridMapView` no longer stamps a label under every
  block: labels go by priority (selected, CORE, claimed, the rest; ties by Site id) to the
  first free spot round their block (below, above, right, left, corners) inside the view,
  never on another label (the tier pips are part of the label, so they never cover one),
  preferring spots off the other blocks. A crowded label drops to a shorter variant (name
  and detail, name, "T2 glyph", the pips alone) and is left out when none fits; every Site
  keeps a tooltip (`_get_tooltip`: name, tier, kind, status). `label_rects` for checks.
- **A label stays by its node (K2).** "Renewal Engine" floated over PREV SITE because its
  node sat under the side column and the H22 inward move shifted its focus label up out of
  the column, far from anything. Now a node off the visible map (outside the label area or
  under a blocked control) gets no label, and a moved label must stay within LABEL_REACH
  (110 screen px, to its nearest point) of its node.
- **No two map labels overlap (K4).** A focus label with no clear spot used to take the
  first moved spot even over another label; it now takes one clear of every label (it may
  cover an icon) or is left out. Order unchanged: priority, then node id (= Site content id).
- **The key sits on the map (K3).** The Grid's MapLegend left the scrolling column (it was
  its last item, below the fold): it is a *strip* legend (`MapLegend.pin_to(area, corp,
  true)`) along the foot of the map area, as wide as the map, rows in as many columns as
  fit (`set_strip_width`), with shorter row words (STRIP_ROWS). Its text is the compact
  size x text scale (rebuilt live). The Settings switch hides it and the map refits.
- **Nodes stay beside the column (K5).** `hq_scene.fit_grid_map` fits the Grid map into the
  map area above the key, once the page's layout has settled (next frame): when a node's
  icon or pips lie outside it, the camera pans and zooms out (never in past the Grid's
  own framing, now GRID_ZOOM 0.72 at GRID_ANCHOR (0.31, 0.54), was 0.85 at (0.4, 0.56):
  at text scale 1.0 the Grid then fits above the key with no refit). `LegendSpot.fit_into` works the frame out from where the icons
  are now (only the spread between icon centres scales; icons and pips keep their screen
  size), aiming FIT_INSET (8 px) inside so drift never asks for another pass; it is
  checked again once the city has drawn under the new camera (`NeonCity.camera_settled`,
  new: the camera inputs of the last draw), at most GRID_FITS_MAX (4) passes (H24 K3: this entry said 3; the code has had 4 since the change landed, and 4 stands). A resize,
  a text size change or the legend switch fits again. At text scale 1.6 the map is
  smaller (the column and the key take more room), never clipped, and never below
  GRID_MIN_ZOOM (0.3). The step row (PREV / NEXT SITE, Back to HQ, RAID SETUP) wraps
  inside the column (an HFlowContainer): as one row at 1.6 with a raid pending it widened
  the column over most of the map.
- **Tooltips name the kind (K6).** `CityLayout.KIND_TIPS`: each Site tooltip says its kind
  word and icon shape and what it does ("Exploit Site (diamond): clearing it gives an
  Exploit for the boss breach."), then its status; `CityMapOverlay.KIND_WORDS` /
  `kind_word`, `CityLayout.site_kind`. Used by the map, the mini-map and the run rows.
- **Run rows and steps carry their Site's icon (K7).** RUNS OPEN NOW lists one run a row
  (wrapping long names), each with its Site's map icon and tier pips and, for an objective
  Site, its kind word ("· EXPLOIT"); the tooltip adds what the kind does. PREV SITE /
  NEXT SITE show the map icon of the Site they step to (no pips, to keep the row narrow)
  and name it in the tooltip. Both controls kept (decided before).
- Test expectation changed on purpose: none of the H20-H22 tests changed; the Grid legend
  is still one MapLegend that follows the switch live.

### 2026-09-27 — H22 combat: now vs next, satellites that read, wheels that stay big
From pass 22 (both audits, a first-time player and a player who can't read English
looking at the new storyboards; GAP_ANALYSIS H22).
- **Now vs next**: the HP number under a wheel is the HP now (it agrees with the top bar);
  the forecast after SEND IT is a separate dashed plate with an arrow ("▸ NEXT 49"); the
  greyed LAST TURN line is the past. LAST TURN comes from the real HP change since SEND IT
  (CORRUPTED bites, heals and turn-start effects count), plus what block soaked, evades and
  hits a bodyguard or drone took; it shrinks to fit its box.
- **Satellites** dock past the slice values (they sat on them), are hit-tested before the
  nudge arrows (a drone near the top couldn't be aimed at 1.3+), and show their own
  needle's landing slice in a hex token with their HP (the name and the landing in words
  are the tooltip).
- **Big text**: the wheel keeps at least 80% of its size (the tag clamps to the view's top
  and the arrows draw over it); one chip row above 1.3; ring names scale a little.
- **Words and marks**: tags carry aim-quality pips; odds chips use whole words; satellite
  chips and hub lines say BLOCK / SHIELD / status words; names go through TextDb (runtime
  names kept for generated Mirrors). RESPIN and UNDO stickers carry drawn icons, SEND IT's
  key sits big under its lettering, the reticle has a crosshair mark, the ghost arc runs on
  the rim clear of the values, and an aiming hint says what to do.
- **Pad and keys**: the status line names the wheel and ring the nudges drive and their
  switches (LT / RT on a pad, W / R on keys); the ring switch refuses (with a toast) on a
  wheel without an inner ring, and switching wheels drops back to the outer ring. Aiming
  steps left to right across the screen. The tutorial teaches the switches, LAST TURN and
  NEXT, and uses the new words.
- Scripted cards (Calibrate, Momentum, Ring Lock, Steady Hand, Undock) get pictogram tags;
  the drag ghost carries the pictograms.
- Tests: `tests/unit/test_horizontal_pass22.gd`; LAST TURN totals checked against the real
  HP change in `test_horizontal_pass21.gd`. Views only: the balance numbers stand.

### 2026-09-27 — H22 screens: subtitles for any language, raid forecast wording, readable defences, labels that stay
Pass-22 items H22 #7, #9, #10, #12 and the screens' part of #14 (GAP_ANALYSIS). Direction
as before: nothing the player must read, tooltips, big text reaches everything, pad
players reach everything.
- **Subtitles page what is shown** (#7): `Dialogue` translates a line once
  (`shown_text` = `tr`, pseudolocalised when that is on) and pages that; the label's own
  auto-translate is off (a page would be translated again). Lines break at spaces, and a
  word wider than the band (Japanese / Chinese have no spaces, a long German word, a
  narrow dock) breaks by characters (pages joined without a space there, so no character
  is added or lost). A paged dock's label is as tall as its page's wrapped lines (the
  fallback font's height counted); a page still taller than the dock (accents stacked by
  pseudolocalisation) is drawn one size smaller, and the label clips to the dock as the
  last resort. BBCode brackets in the words are escaped. `dock_at(rect, lines)`,
  `pages_of` and the paging contract are unchanged.
- **Raid forecast** (#9): the raid card's stamp is a `ForecastStamp` (dashed ring like
  combat's NEXT plate): "IF THE RAID RUNS NOW:" over ALL HOLD / HOME HIT / CAMPAIGN LOST
  (BREACHED read as if the raid had run, beside "50 > 40 HOLDS"); its tooltip says it is a
  forecast, exact, and how to change it. The result screens keep REPELLED / BREACHED.
- **Raid layout** (#9): the side column takes the full height (the node list fills the
  spare height, `ORDERS_MIN_HEIGHT` at least) and the DEFENSE LOADOUT sits under the map
  beside it, so the asset cards are whole on screen at 1.6. The cards (`AssetCard`) scale
  their lettering with the text size (their size follows half of it), their numbers sit
  on a dark plate in light lettering and the disabled shade is lighter. Deploy cue: "1
  Pick a node" (map icon), "2 Press a card" (Armory icon) and "> <target>" beside the
  cards, each with a tooltip.
- **Legends clear of nodes** (#9, #14): `LegendSpot.place` puts a pinned legend at the
  first spot of its area (columns left to right, bottom up) that covers no node icon or
  tier pips, scaling it down only if it is bigger than the area; the screen registers the
  legend with `CityMapOverlay.avoid_controls`, so labels make way. On the raid setup, when
  every spot covers a node (threat routes cross the city), the camera frames the map
  beside the legend's column (`LegendSpot.fit_beside`: moved, zoomed out as far as that
  needs, at most `RAID_REFRAMES_MAX` passes). The route view (not zoomed) mounts the map
  legend in the room under the ROUTE choices (it had none). `avoid_controls` is wired for
  the Grid column, the ROUTE window, the raid setup (side, loadout, legend), the raid
  playouts and the raid report.
- **MORE BELOW over no control** (#10): `ScrollHint` puts a room of its own
  (`ScrollHintRoom`) after its ScrollContainer in the box container; while the content
  overflows, the room takes the tag's height and the view ends above it (kept while the
  content overflows, so the view does not jump as the tag comes and goes).
- **Crew by pad** (#10): the HQ links each dossier's orders top to bottom, left / right to
  the same line of the dossier beside it (JACK IN after the last), and down from a
  dossier's last order to the next dossier, then the Black Market (the page's row links
  only saw each column's first control, so the second Loadout was unreachable). At 1.6 the
  second dossier wraps under the first; MORE BELOW (in its room) says so.
- **Event outcomes** (#12): `OutcomeRow.of_choice` reads the amounts the choice will apply
  now, in the order the session applies them, without changing anything: a heal stops at
  max HP (+0 at full HP), Heat stops at 0 and at the maximum (a sink of 3 at Heat 1 shows
  -1); capped items say why in the tooltip. A rescue names no class ("rescue an
  operative": the class is rolled from the roster). The choice button's words come from
  the same items (`OutcomeRow.words`), so words, icons and result agree.
- **Words that stay** (#14): outside a fight the stat tags never go icon-only: when the
  fixed-width full tags don't fit, tags are fitted to their own words (name over icon and
  value) and shrink as a row, wrapping to two rows only below `FULL_MIN_FIT` of the text
  size (a narrow window). A fight (`max_height`) still goes compact to keep its height.
- **Icons** (#14): route buttons draw their node's map icon with the map's own painter
  (`IconMark.attach_map` -> `CityMapOverlay.draw_icon`, the map's colour for a next node;
  the StatIcon kind stays in the "icon_kind" meta); Grid RUNS OPEN NOW rows carry the
  Site's map icon (objective or tier, the map's colour) and the map's tier pips
  (`CityMapOverlay.draw_tier`) before "T1 <name>"; the operative dropdown has the
  operative icon beside it; the HQ JACK IN stamp carries the plug (`ZineStamp.icon_kind`);
  dossier Loadout / Recall / Station buttons carry cards / back / shield icons.
- Tests: `tests/unit/test_horizontal_pass22_screens.gd` (CJK, a long word and
  pseudolocalised text page inside the HQ band and a narrow combat-like dock at 1.0/1.6;
  the page shown is the translated one; the forecast stamp's words and tooltip; the raid
  legend covers no node and stays in its area at 1.0/1.6; the asset cards whole on screen
  with the deploy steps; MORE BELOW over no control on the HQ, Grid and raid at
  1.0/1.3/1.6; every dossier Loadout reachable by D-pad; rescue wording and capped
  amounts equal to the applied result; stat tags keep words at 1.6 on HQ, Grid, raid,
  route, Modem and event; the route legend on screen; route buttons draw the map icon of
  their node; Grid runs with map icon and tier). Updated on purpose: pass21's event
  outcome test expects the capped amounts.

### 2026-09-27 — H22 city maps: labels stay on screen, translated names, scaled legend, tier pips
Pass-22 items H22 #11 (map labels off the screen edge / under the Grid column; labels
skip TextDb), #9 part (legend and mini-map labels don't scale) and #14 part (no tier
difficulty cue). View-only (`scripts/ui/kit/`), no rule or content change.
- **Labels stay on screen.** `CityMapOverlay` now places labels only inside its label
  area (the overlay's own rect, or `screen_rect` within it, less EDGE_MARGIN 4 screen px)
  and off the screen areas a scene names: `avoid_controls([Control])` (their on-screen
  rects are read at each layout; the labels redraw when those controls move or resize)
  or `set_blocked_rects([Rect2])` (viewport px). A focus label (selected, you are here,
  threats) or a landmark's (CORE, the boss Site: `big`) with no free spot near its node
  takes a candidate moved inward (clamped into the area, then shifted the least way out
  of a blocked area) with its leader line; focus labels always show, landmarks show when
  a moved spot is clear; other labels with no spot are left out as before. The scenes
  call it once after mounting the map (screen owners' files): the Grid page
  `city_overlay.avoid_controls([column])` (the `GridColumn`), the route and zoomed Grid
  in the netrun `city_overlay.avoid_controls([win])` (the ROUTE window), the raid maps
  their side panels. Tested with the Grid column blocked, every node of every
  corporation (REBEL_CELL included) selected in turn at text scale 1.0 and 1.6, and the
  route's YOU ARE HERE.
- **Translated names.** `CityLayout.grid_graph` takes Site names through
  `TextDb.t(sd, "display_name")` (labels and tooltips); so does `GridMapView`.
- **Legend and mini-map follow the text size.** `MapLegend` rows are plain Labels (not
  fit-content RichTextLabels) at COMPACT_FONT 12 (pinned) / FULL_FONT 15 x text scale,
  with icon swatches and title scaled; the legend rebuilds when the text scale changes.
  Labels report their minimum size at once, so a pinned legend grows upward from its
  corner (and shrinks back) and never runs off its area; the full legend in a column
  keeps its 230 px width and wraps its text. `GridMapView` (the HQ mini-map) draws its
  labels at 9/10 px x text scale and redraws on `Settings.changed`.
- **Tier pips.** "T1-T4" is jargon, so every Site but CORE gets a non-verbal difficulty
  cue: a row of TIER_PIPS_MAX (4, SiteData.tier's range) pips under its map icon, `tier`
  of them lit in the node's colour, the rest hollow. One painter,
  `CityMapOverlay.draw_tier(ci, at, tier, col, scale, alpha)` (with `tier_pips_size`),
  is used by the map, the MapLegend's tier row ("Site tier: more lit pips, harder") and
  the mini-map (pips lead each label); the Grid Site list can use it too. Labels keep
  clear of the pips; the Site tooltip says "T2: difficulty 2 of 4".
- Not done here (other owners' files): the one-line `avoid_controls` calls in
  `hq_scene.gd` / `netrun_scene.gd`; the raid setup's pinned legend covering CORE is
  framing.

### 2026-09-26 — H21 combat: pad triggers, turn results, odds for random picks, words and pictograms
From pass 21 (vertical and horizontal audits, a first-time player, a player who can't read
English; GAP_ANALYSIS H21).
- **Pad**: LT switches the wheel the nudge buttons drive (yours / the target), RT the ring;
  one toggle per squeeze; the status line names them on a pad. A switch between mouse and
  pad keeps focus on the card that had it (the hand used to be rebuilt without it).
- **What SEND IT did** stays under each HP number ("LAST TURN: -3 HP · 5 BLOCKED",
  "NO DAMAGE") until the player acts; the motion pass (ANIMATION_HANDOFF 4.7) adds floating
  numbers on top.
- **Random picks during the resolve** (DOSE, Citations, Solar Flares, the Handler's
  corrupt) show "? RANDOM STATUS" and the slice odds, no ghost on the rolled slot (GDD
  2.10). The preview after a card uses the card's own RNG draws, so a reshuffling draw
  (Pull, Data Surge, Scrap Code, Tailspin) previews the real resolve.
- **HITS** counts the damage that lands per pointer (multi-pointer targets were
  under-reported), per victim: "HITS YOU 14" on an enemy's tag.
- **Satellites and Undock**: a nudge card or Undock dropped on a satellite takes its way
  from the side it is dropped on (arrowheads mark both sides); a custom handler declares
  `USES_DIRECTION` and `SCREEN_SIGN` (Undock's slot + 1 is anticlockwise on screen).
- **Room at big text**: the wheel shrinks so its tag (title + two chip rows; more fold into
  a "+N" chip) and its HP number and last-turn line stay inside its view at every text
  scale; `layout_violations` checks it. The refusal toast sits over the hand (it covered
  the HP arcs) with a drawn no-entry mark, and the RAM bar flashes when RAM was short.
- **Words**: tags read "DEFEND · good aim", chips BLOCK / SHIELD / CORRUPTED (Palette
  SLICE_WORDS, STATUS_WORDS, TIER_WORDS); the reticle says TARGET.
- **Cards show what they do**: `ZineCard.pictos_of` draws spin / nudge / flip / respin
  arrows, slice icons for damage, block, shield, evade, heal, deploy, statuses, and short
  tags (RAM, DRAW, SNAP, 2x NUDGE...) on every card; the focused card on a pad shows [A].
  While a card is aimed the other cards dim and a dashed line runs to the aimed zone.
- **More chips**: PHASE n, +n NEEDLE, NEW SLICES, 2x NUDGE CARDS NEXT, satellites' block,
  shield, healing, statuses and moves; the inner ring gets its own ghost arc.
- The Modem / Loadout spinner lays slots out the same way round as combat. Retired
  keybinds in an old settings.json are dropped on load; Heat chips are scaled per change as
  the netrun applies them; hub names go through TextDb.
- Tests: `tests/unit/test_horizontal_pass21.gd`. No rule changed (views, and the preview's
  RNG), so the balance numbers stand.

### 2026-09-26 — H21 city maps: node tooltips, you-are-here, readable labels, influence on each corporation's Sites
Pass-21 audits and naive-player reviews (H21 #14, #15, #22): map nodes showed nothing on
hover; the route had no "you are here" and every node looked reachable; node icons were
tiny, alike font glyphs; labels were ~8 px and overlapped; Halcyon's raid sway missed most
of its own Grid. View-only throughout (`scripts/ui/kit/`), no rule or content change.
- **Tooltips.** `CityMapOverlay._get_tooltip` hit-tests the node under the pointer (its
  icon first, then its roof) and returns `UiTip.fold(tip_of(id))`. A node's tip is its
  "tip" key (the route's NODE_TIPS; the Grid and raid maps' `CityLayout.site_tip`: name,
  tier, status, objective, CORE's loss rule) or, when missing, one built from its label,
  icon kind and mark. The overlay adds the route state ("You are here." / "You can move
  here now." / "Out of reach from here."), the raid result and the threats on the node.
  Clicks use the same hit test, so an icon is clickable too.
- **You are here, dimmed nodes.** Route nodes carry `here` (the current node) and `next`
  (open now) — a two-line hunk in `netrun_scene.route_graph`, beside the tip. The current
  node gets a pink ring and a pin, and its label reads YOU ARE HERE. On any graph with
  route state, nodes that can no longer be reached along the directed edges from here
  (and the open nodes) are drawn at DIM_ALPHA with no label; the Server Rack ahead stays
  lit. Grid and raid graphs carry no route state, so nothing dims there.
- **Icons.** Node icons are drawn shapes, not font glyphs (a stray glyph fallback showed
  a "y"): route — fight (circle, crossed blades), elite (8-point star), Modem shop
  (diamond, $), Terminal event (square, ?), Server Rack (hexagon, server blades); Grid —
  exploit (diamond), heat reduction (circle, snowflake), boss (star), CORE (house), tier
  (hexagon, T1-T4). Each kind has its own silhouette on its map. Icons are 13 px (17 px
  for CORE / boss) on screen whatever the city zoom, float over the roof on a stalk, and
  an icon that would sit on a nearer one floats up a step (front to back, ties by id,
  cached per camera). The selection ring now circles the selected icon. `MapLegend`
  draws its icon rows with the same painter (`CityMapOverlay.draw_icon`).
- **Labels.** TAG_FONT 13 screen px x `Settings.text_scale` (redrawn on
  `Settings.changed`, never per frame). Placement is greedy and deterministic: priority
  selected / you are here / threats, then reachable, claimed and landmark nodes, then the
  rest, ties by id; each label takes the first spot round its icon (right, left, above,
  below, corners, then further out, with a leader line) that overlaps no placed label,
  no icon and not the selection ring; non-focus labels with no free spot are left out
  (their node keeps its tooltip). The raid result is a second line of the node's label.
- **Influence follows the Sites (H21 #22).** Per the audit, 18 of Halcyon's 32 Site points
  fall outside its district. Rather than move the Grid layout (every map, route and the
  Site-to-building mapping would shift), the raid sway now applies inside the
  corporation's territory *and* within SWAY_REACH (4.5 lots, fading over 1.5) of any of
  its own Sites, whatever territory they stand in (`CityInfluence.sway_share`). Site
  pulls were already centred on the Sites. The influence carries its Site points, and
  their hash is part of the signature, so the bake key stays correct for generated
  (REBEL_CELL) Grids. The bake cache and live lights are unchanged.
- Not done here (other owners' files): the route (non-zoomed) view mounts no legend, and
  the raid setup's pinned legend can cover CORE at the left of the frame (hq_scene
  framing).

### 2026-09-26 — H21 screens: icons for every stat, wallet and price tags, event outcome icons, subtitles clear of the stats, big text everywhere
Naive-player reviews (first-time player; player who can't read English) of the
storyboard: GAP_ANALYSIS H21 #10-15, #19, #21 on the HQ, Grid, raid, route, Modem,
event, loot and title screens. Direction: nothing the player must read; tooltips on
everything; big text reaches everything; pad players see pad buttons.
- **One icon set** (`StatIcon`, STYLE_GUIDE 4.1): line-drawn vector icons (no font glyphs
  or emoji), `StatIcon.draw(ci, centre, radius, kind, colour)` from any draw pass, so the
  combat scene can use them too. Every stat tag carries its resource's icon (`HudStats`
  item's 5th field, else `StatIcon.kind_for(name)`): flame Heat, blueprint Schematics,
  house Home, diamond Exploits, shield Raids, snowflake ICE, people Crew, heart HP, coin
  Cycles, cards Cards, chevrons Rank, vault Banked (+ run end and profile tags). The same
  icon wherever the resource shows: CELL STATUS badges (`Badge.with_icon`), Modem price
  tags and wallet (coin), event choice outcomes, the Site card's Exploit / Heat badges,
  raid home badges.
- **CELL STATUS** badges name what they count: `HOME 50/50`, `EXPLOITS 0/3`,
  `ARMORY 3/6`, each asset kind as `Turret x1` (asset icon + short name + tooltip), no
  bare "x1".
- **Stat tags follow the text size**: full tags (name, icon, value) while they fit at the
  text scale (down to 85 % of it); otherwise compact tags (icon + value, the name as the
  tooltip's title) scaled to fill the row, up to the text scale. The HUD band grows with
  them, except in a fight (`HudStats.max_height`: the band keeps 56 px so the arena keeps
  its height; tags there scale to at most ~1.04 full / 1.27 compact). The screen title in
  the band takes only its own width.
- **Subtitles** (#11): a `SubtitleStrip` of their own, laid out like any row, so no
  control and no stat tag can sit under it: under the top bar on the HQ and netrun screens
  (one line, the full 1264 px width: ~140 characters a line at 1.0, ~88 at 1.6, so most
  lines need no paging and the "Rack." stale fragments are gone), beside the tag in the
  title's header (two lines). The strip registers its rect (`Dialogue.set_default_rect`);
  `dock_default` / `dock_bottom` use it (DEFAULT_DOCK is only the fallback), so a fight's
  exit comes back to it. It hides during a fight (combat docks its own). `dock_at`'s
  signature and paging are unchanged. Cost: about 32 px of height at 1.0 and 42 px at 1.6
  on those screens. Modal viewers (DeckView, SpinnerView, DaemonTray) open under the band
  (`SubtitleStrip.top_below`).
- **The Modem shows the wallet** (coin + Cycles) beside the shredder, whatever covers the
  top bar; LEAVE THE MODEM moved up into that quadrant's free corner so the Modem ends on
  screen at 1.6.
- **Price tags** (#12): `ZineCard.with_price(p, from)` hangs the price on a yellow tag with
  the coin (pink when out of reach); a card's circle is its real RAM cost; shop tiles
  (Firmware, Daemons, slices "100+" since the slot sets the price, SHRED) show their tag.
  `ZineCard` changes are additions (`price`, `price_from`, `with_price`, `tile_text`,
  `price_tag_rect`, `_draw_price_tag`, `_draw_tile_scaled`); `_draw` calls the tag and
  picks the scaled tile drawing only when `text_scale != 1`. The socket lists name slots
  ("Socket into Slot 1: CRIT 12 + Barbed Wire", `slot_name`), never ids. `with_card` on
  every card sticker built from CardData (Modem, loot, deck view and its detail).
- **Event outcomes** (#13): `OutcomeRow.of_choice(session, choice)` reads the choice data
  the way `NetrunSession` applies it (Cycles cost, HP loss, Cycles / Heat through
  `HeatRules.scaled_delta` / heal / Schematics, the reward's kind) and draws icon + signed
  number under the choice's words (green helps, red costs); the tooltip says it in words.
- **Menu icons** (`IconMark.attach(button, kind)`: a transparent icon slot sized to the
  button's font, the icon drawn in it; in terminal menus it replaces the chevron): title
  menu and slots, HQ CYBERDECK and start menus, Grid nav, raid, run start, route
  (GRID VIEW, Save & quit), Skip, Back to HQ, Continue; LEAVE THE MODEM gets an exit icon
  beside it. Every one has a tooltip.
- **Route** (#14, my part): each button reads "[1] Fight" on the keyboard and "1 Fight" on
  a pad (index on every device, the map label carries the same index), the node type in a
  word (Fight, Elite fight, Event, Shop, Rack) and its icon (crosshair, crown, terminal,
  bag, rack); the route graph's nodes carry `"kind"` (the icon) and a tip that starts with
  the word, for the city worker's map.
- **Big text** (#15): crew dossiers scale lettering and width; Modem cards scale to what a
  quadrant holds (1.31 at 1.6) and tile lettering scales inside the tile; loot cards scale
  to a 900 px row; deck view cards scale while a row keeps 4; PIRATE RADIO shows whole
  lines (4, the rest scrolls); the title's plan note fits its three lines; the Grid side
  column is a ScrollContainer (wheel, pad focus), the card over the full width, RUNS OPEN
  NOW before the map legend; a `ScrollHint` "MORE BELOW" tag sits at the foot of the HQ
  page (the Black Market) and of the Grid column while there is more below (press to
  scroll on). A long RAID PENDING item wraps in the menu instead of widening the HQ.
- **TextDb** (#19): recruit, boost and unlock buttons, asset / node badges and pickers,
  raid card title and warning, station orders, segment names, story beats, corporation /
  class / home names, the netrun raid interlude (it showed raw ids).
- **Naming** (#21): the Site card's launch button is JACK IN (as the HQ stamp, whose
  tooltip says: pick a Site on the Grid, then JACK IN on its card); the title's Continue
  line names the corporation; profile values show "—" (`HudStats.ice_value`), never
  "none" (also the HQ profile and Stats notes).
- Tests: `tests/unit/test_horizontal_pass21_screens.gd` (icons on every tag, badges,
  dock clear of controls and tags on HQ, Grid, raid, route, Modem, event, loot and title
  at 1.0 and 1.6, wallet, price tags vs RAM circles, socket names, outcome icons vs the
  data with `HeatRules.scaled_delta`, menu icons, route buttons on both devices, heights
  at 1.6, TextDb, naming). Updated on purpose: pass20 (pad route index, the dock rect,
  JACK IN), vertical pass 2 (price tag, JACK IN).

### 2026-09-26 — H20 combat: drag to target, nudge arrows, the outcome on the spinners
Designer direction (H20): ditch the nudge and card-target buttons for card drag-and-target
as in Slay the Spire; nudge arrows round each spinner; no text logs the player must read;
tooltips; spinner nudges and card results must read the right way round.
- **Cards are aimed, not toggled.** `CardTargeting.options` lists every legal play of a
  card (wheel, and for nudge cards the ring and the way, for chosen-slice cards the slice).
  Dragging a card lights its drop zones (a wheel, a nudge arrow, a slice, a docked
  satellite) and dropping plays it there; a click, 1-9 or pad A picks the card, then a
  click on a zone, or arrows / Tab / D-pad and Enter / A, confirms; Esc / B / right-click
  cancels. A card with one legal play plays at once. The card-target (T), direction (D) and
  slice (F) toggles are gone from play and from the Controls list (their input-map entries
  stay in project.godot, which holds the designer's uncommitted editor changes).
- **Nudge arrows on every wheel**: curved arrows at the top left (anticlockwise) and top
  right (clockwise), a second pair for an inner ring. The nudge keys' hints sit on the
  arrows of the wheel they drive (W / R still switch wheel and ring from the keyboard).
- **Direction reads the right way round**: the wheel is drawn mirrored so rotation +1 turns
  it clockwise on screen: a right nudge / E / RB moves the top of the wheel to the right
  (it used to move it left). The ghost arc now runs from the arriving slice (its icon) to
  the needle with an arrowhead the way the rim moves, in place of "-> tick N". View only:
  the rules, the preview and the tick maths are unchanged.
- **The full outcome is on the spinners** (GDD 2.10): `CombatOutcome.between` diffs the state
  before and after the resolve (plus campaign effects). Each tag shows what the needles
  land on, then chips: HITS n (damage dealt), -n HP / +n HP, +n BLK / SHD / EVADE,
  RESIST a→b, HUB BREACH, status glyphs (and dashed ghosts on the slice), DOWN, docked
  satellites' hits and losses, and on the operative RAM, DRAW, HEAT (as
  `HeatRules.scaled_delta` applies it), CYCLES, SCHEMATICS, FREE NUDGE NEXT, DAMAGE,
  +DRONE, VICTORY / DEFEAT. HP arcs show the predicted loss in red; the RAM bar shows the
  pending change. Hovering a card or a nudge arrow, or aiming a card, shows that play's
  result; random effects (Respin, random slice picks) show odds chips on the wheel they
  roll. The preview wall and log strip stay hidden records for tests.
- **Refusals toast** over the hand ("Not enough RAM..."); the **target wears a reticle**
  (a targeted satellite a ring on its host).
- **Right column**: Polaroid (operative name) and Heat, the Daemons as sigils with tooltips
  (the DAEMONS / INSPECT note is gone; pad inspect opens a popup beside the thing), then the
  combat subtitles (paged at up to 3 lines, fewer while the tutorial needs the room) and
  the tutorial under them. The top-of-arena dock covered the tags. RESPIN and UNDO stand
  between the hand and SEND IT.
- **Text scale** reaches the tags, chips, hub text, values, HP numbers, stickers, RAM bar and
  hand cards (the hand shrinks cards to fit beside SEND IT; long card text ends in an
  ellipsis, the whole text is the tooltip and the inspect).
- **Tooltips** on every combat control (slices, arrows, satellites, hubs, tags, cards,
  stickers, SEND IT, RAM, Heat, Polaroid, Daemons). `RamBar` ignored the mouse, which is
  one reason tooltips never showed.
- **Hints follow the device** (H20 1/n): pad players see pad buttons on the stickers,
  arrows, SEND IT and in the tutorial, which was rewritten for the new controls.
- `layout_violations` checks everything against each wheel's full drawing (radius + 66:
  values, satellites, HP arc) as a circle, tags against other wheels, and the subtitles
  against the tags.
- Tests: `tests/unit/test_horizontal_pass20.gd` (combat), updated layout, keyboard, pad
  and tutorial tests (the design changed on purpose).

### 2026-09-26 — H20 city backdrop: baked image, live lights, territory influence
Designer: "the performance is slow due to the backdrop... take a static image... add
blinking lights... the city should change colour as we or the corporation gain or lose
ground in the raid battles".
- **Measured cause.** NeonCity built its city in GDScript as one triangle array: 2.2-4.4
  million vertices, 0.9-2.9 s per build, redone on every camera change (Grid mount, every
  raid-playout camera follow step: ~0.9-1.1 s hitches) and, on the title, on *every
  frame* (the menu pan moved four offsets separately, so the size jittered and each
  resize rebuilt: 2.6-3.5 s per frame). Steady frames also re-rasterised the whole mesh
  through the sketch shader, and the Grid overlay redrew every node, tag and route each
  frame.
- **Baked image** (`CityBakeCache`, static, shared by every scene): a painter copy of the
  city renders the camera's view grown by 160 px (snapped to 128) once into a SubViewport,
  the pixels are read back into an ImageTexture and every view of that look draws the
  texture. Key = look (seed, district, net/physical, ink set, texture, sketch params,
  cultures, Heat creep in 0.05 steps, territory influence signature, window stretch) +
  region; any camera whose view fits inside a baked region of its look reuses it
  (backdrop, netrun and combat share one; the zoomed playout sits inside the Grid's).
  Bake scale 1.5 for net maps (zoom up to 1.9), 1.0 for backdrops, times the window's
  stretch, capped at 12 Mpx per bake; cache of 8 entries / 160 MB, least recently used
  out. Painters draw in world space (world-anchored hashes), so bakes of one look match;
  they set a custom cull rect (they draw outside their control rect). While a bake runs
  the last image of the look (or the previous look) stands in. Headless has no renderer:
  `can_bake()` is false and the procedural path runs as before (tests unchanged); an
  empty readback marks the entry failed and the city falls back the same way.
- **Live layer** (all positions from layout hashes, no RNG): blinking window lights (3 %
  of lit windows, 2.4-7.4 s periods, lit 70 %) and beacons blink on the GPU
  (`shaders/city_lights.gdshader`, geometry built once per camera); traffic sparks on busy
  streets and a short sign flicker dip (7 % of a 3.2 s period) are the only per-frame
  drawing (caps: 220 lights, 240 beacons, 120 sparks visible). Reduce effects freezes it
  all (shader `animate` 0, no redraw). Scanlines and flicker stay live in
  `shaders/city_live.gdshader`. The CityMapOverlay is layered: static under-layer and
  nodes redraw only on change; only flowing dashes, packets and the selection pulse
  redraw per frame. The title pan moves the city (`position`) instead of resizing it.
- **Territory influence** (`CityInfluence`, pure, Sites in id order): claimed +1 (a
  disabled claimed Site -0.6 back), cleared +0.45, Seized -1, falloff (1 - d/7.5 lots)^2;
  raid balance sways the corporation's whole territory 0.08 per net raid (cap 0.32).
  Positive leans lines (up to 55 %) and ground (16 %) toward the Cell pink, negative
  toward the corporation. Backdrops follow `RunManager.campaign` (`follow_campaign`, read
  every 0.5 s and at each re-frame); a change re-keys the bake once.
- **Measured** (1280x720, RX 6700 XT, vsync off, 8 s after 120 warm-up frames,
  `tools/city_perf_probe.gd`), frame avg / max: HQ 6.06 / 10.7 ms -> 1.46 / 2.8; Grid
  16.90 / 29.1 -> 2.12 / 7.6; raid setup 7.70 / 12.6 -> 1.34 / 11.9; raid playout 5.73 /
  1108 (camera-follow rebuilds) -> 0.98 / 11.3; combat 5.91 / 11.6 -> 1.36 / 18.4; netrun
  Grid view 4.80 / 12.3 -> 0.68 / 2.4; title 2600-3500 ms per frame -> 1.10 / 8.3. GPU
  time 2.0-3.8 ms -> 0.3-0.9 ms. First bake of a view costs about what one build did
  (scene start 2.5-3.5 s -> 3.0-5.2 s including the bake's margin and readback); later
  visits cost nothing. Bake memory 7.6-22.5 MB per view; total VRAM 159-324 MB ->
  157-316 MB (the old per-view vertex buffers were larger than the textures).
- **H20 #14**: REBEL_CELL's colour is now #E8141E (deep red; was #FF2A6D next to the Cell
  pink). Claimed Sites carry a spray ring (with drips) and Seized ones a cross on every
  city map; MapLegend rows use their own glyphs (○ claimed, ✕ seized). The palette
  change also recolours REBEL_CELL's enemy wheels (wheel_view.gd reads Palette only).
  STYLE_GUIDE §2 updated to match.
- **H20 #22**: raid setup, playout and summary maps pin a compact MapLegend to the map's
  bottom-left; the HQ Grid's Site list resizes with the legend switch live
  (`MapLegend.link_size`); the mid-run raid playout plays on the city overlay (whole Grid,
  zoom 0.85, feed at the side) instead of the old GridMapView.

### 2026-09-26 — H20 screens: no text logs, tooltips, subtitles clear of controls, pad reach
Designer: "ditch any text logs that we expect the player to use" and "there are no
tooltips". GAP_ANALYSIS H20 items 7, 9, 10, 13, 16, 21, 23, 24 (ModemSign, unused kit),
25 (demo profile, STYLE_GUIDE 7), 15 (kit tests) on the non-combat screens.
- **What went and where each fact shows now**:
  - HQ `SYSTEM ONLINE` readout -> `CELL STATUS` badges (`Badge`, a hex glyph or asset
    icon + a short value + a tooltip): home integrity with a meter, each Exploit found (or
    `0/N`), each Armory asset kind by icon and count, every rule a crossed Heat threshold
    added ("Raid strength +10%", no enum names). Heat, Schematics, Home, Exploits, Raids,
    ICE and Crew stay on the top bar's tags, which now say what they mean on hover; the
    wanted poster's tooltip gives the next threshold and the rules in force.
  - Grid `THE PLAN` note and the `SITES // NODE STATUS` list (raw ids, raw links) -> the
    picked Site's card (`SelectedSite`: status, objective, node + integrity meter,
    upgrade level, assets, the stationed operative as badges; launch / claim / repair /
    upgrade under them), `RUNS OPEN NOW` (one button per launchable Site and patrol, the
    old plan's "->" lines), `< PREV SITE` / `NEXT SITE >` (every Site by pad), Back to HQ
    and, with a raid pending, RAID SETUP. The first open run is picked when nothing is.
    Links, statuses and objectives are on the map (unchanged). Dropped: "ICE switched
    off: ..." as a list (the Site card shows "off" on such a Site) and the plan's
    Exploit/ICE/Heat line (top bar).
  - Raid setup `THREAT ROUTE` text wall -> the raid card: the projected result as a stamp
    (HOLDS / BREACHED / LOST), badges for home before > after (meter), threats destroyed of
    all, strength %, one badge per entry Site, link changes (text in the tooltip); the
    raid's warning in the card's tooltip. `NODE ORDERS` text rows -> `YOUR NODES`: per node
    a target button (name) and its exact projected outcome badge ("30 > 22 HOLDS", GDD 9.3
    still visible per node, also on the map), its assets as icons; the target's row
    carries Withdraw / move buttons with names.
  - Raid report lines -> badges with Site names; the netrun end note -> the run's numbers
    as paper tags (`HudStats`); the title's SYSTEM ONLINE line -> profile tags.
  - The log strip stays behind its Options switch (off by default) as a record. What the
    player must see once (refusals, launch errors, "Saved.", unlocks) now also pops a
    `ToastNote` at the foot of the screen for 3.5 s (mouse- and focus-transparent).
- **Tooltips**: Godot's tooltip popup is parented to the hovered control, so it takes
  the screen theme (`TooltipPanel`: dark glass, pink edge; `TooltipLabel`: scaled mono);
  its label never wraps, so every long tooltip goes through `UiTip.fold` (56 columns at
  1.0, fewer at larger text). Kit controls that draw themselves build a titled body
  (`UiTip.make`, `_make_custom_tooltip`): badges, HUD tags (per tag, `_get_tooltip`),
  the wanted poster, crew dossiers. Tooltips on: HQ menu, market, dossiers and their
  orders, JACK IN, the monitor; Grid card actions, open runs, nav; raid card, targets,
  asset cards (with the target they deploy to), moves; route node buttons (what each node
  type holds, Heat); Modem firmware slot, LEAVE THE MODEM; reward skip and slot; deck
  stickers, spinner pads (with the slot's price), hub / ring pads, Daemon sigils.
  Mouse filters: the tags and the poster pass hover (they ignored it before).
  City map nodes: the route graph now carries a `"tip"` per node; drawing it on hover is
  CityMapOverlay's (city worker's file).
- **#7 subtitles**: the default dock (`Dialogue.dock_default`, `dock_bottom` kept as its
  alias for the combat scene's exit) is the top band `DEFAULT_DOCK` (8,2)-(972,54) over
  the screen title and the stat tags: every control on the HQ, Grid, raid, Modem, netrun,
  title, pause menu and viewers sits below it or right of it (VIEW LOADOUT, Daemons).
  The speaker's name leads the line ("DISPATCH: ...") and long lines page to the lines
  that fit at the current text size (`lines_fitting`; 2 at 1.0, 1 at 1.6). Paging reads
  the text size at each line. The HQ, netrun and title scenes dock on `_ready`; combat's
  own dock is unchanged. Trade-off: while a line is up it hides the stat tags.
- **#9 modals**: `UiFocus.hold(view)`: while DeckView, SpinnerView, LoadoutView or
  DaemonTray is open its siblings' `focus_behavior_recursive` is off (the D-pad, Tab and
  A can't reach the Modem or HQ behind), key / pad events stop at the view (no route
  1-9 behind the loadout), and on close the siblings come back and focus returns to the
  control that opened it. Views keep Godot's geometric D-pad search inside.
- **#10**: raid setup target by pad: each claimed node's target button in YOUR NODES
  (`select_target`), focus stays on it; asset cards then deploy there.
- **#13**: the Modem's UPGRADE A SLICE title has no price; `SpinnerView.set_prices`
  shows the picked slot's own price beside UPGRADE (pink and UPGRADE off when short);
  each pad's tooltip names its price (Miss 150 vs 100, config).
- **#16**: `Settings.hint()` everywhere outside combat, refreshed on
  `Settings.hints_changed`: HQ Settings / Options, Resume, the Close buttons of DeckView,
  SpinnerView and SettingsPanel, the viewers' "Left click / Right click" line (pad: its
  buttons), the route's node numbers (none on a pad) and the route map labels. ZineStamp
  has an optional `hint` (default ""): JACK IN shows none; result stamps are
  `display_only()` (no focus, no clicks), so Back to HQ gets the netrun end's first focus.
  The pad can inspect a deck card or slice with its inspect button.
- **#21**: Site display names everywhere (`site_name`; the home server is CORE as on the
  Grid): raid map labels, crew stamps "ON <SITE>", station / recall orders, raid orders
  and moves, the raid report; asset and node type display names; queued boosts by name.
- **#23**: `selected_operative`: a dossier's Loadout opens its operative and makes them
  the one the top bar's VIEW LOADOUT and DAEMONS show; LoadoutView's NEXT OPERATIVE tab
  cycles the living crew; the Daemon tray names its operative. The loadout spinner draws
  the hub core and the inner ring (rank rewards and Rank 3 swaps applied,
  `LoadoutView.core_of`) as pads with details. Faces: `PortraitArt.operative_subject(
  class_id, operative_id)` / `draw_operative(ci, rect, class_id, operative_id, name)` hash
  class + operative id (no RNG) into hair, visor and tint; `Polaroid.set_operative`,
  `CrewCard.set_operative`; the wanted poster shows the selected operative through
  PortraitArt (`Polaroid.draw_silhouette` removed). Combat can call the same API.
- **#24**: ModemSign's notes read BUY / SHRED (nothing is sold back) and its pink is
  `Palette.CELL_PINK`. Unused kit classes deleted: RaidBoardView, DripLabel, NeonSign,
  NeonTag, ScreenHeader (none served the redone screens). Netrun's `corp_creep` uses
  `heat_max`.
- **#25**: slots starting with `demo` keep a private profile like the `gut_` test slots
  (`RunManager.is_private_slot`), so `--demo-*` captures never bump the player's
  campaigns. STYLE_GUIDE 7 describes PortraitArt instead of grey placeholders.
- Tests: `tests/unit/test_horizontal_pass20_screens.gd` (with the bar-vs-control overlap
  measurement at 1.0 and 1.6 on HQ, loadout view, Grid, raid setup, HQ start, pause
  Options, Modem, title Codex and Controls). `test_layout_rules` checks the Site card
  instead of THE PLAN; `test_visual_merge` checks that the default dock pages.

### 2026-09-26 — Merge: visual/UI pass into main (H17-H19 behaviour kept)
The visual branch (`claude/game-visual-ui-update-pkc0aj`, forked at H16) is merged. Its
look wins; main's H17-H19 behaviour is kept or remapped onto the new controls:
- **Pause menu**: the branch's terminal-glass panel over main's full-screen click-eating
  `Backdrop` (H17), focus trap, Esc handling and `MENU_SIZE`.
- **Options**: the branch's map legend and system log switches (Display section) plus
  main's `bind_error` refusals in the wrapped `BindNote`, `reset_keybinds()` keeping pad
  buttons and `UiWrap.fit`. Settings serialise every field of both sides.
- **Combat key hints (H19 on the new UI)**: every sticker names its bound key
  (`[Q]`, `[W]`...) and SEND IT's drip lettering shows the bound End Turn key under it;
  both refresh on `Settings.changed`. The hidden dropdown row keeps its hint text (the keys
  still drive it and tests read it).
- **Stickers never lie on a slice (GDD 9.2)**: the branch placed them round the spinner,
  where they covered the value labels and the ring (worse with key hints and at text
  scale 1.6). They now stand in one column left of the player spinner and the spinner
  centres in the rest of its column (`WheelView.left_reserve`, shrinking if needed).
  Sticker lettering follows the text scale. `layout_violations` checks the stickers and
  the intent tags against every wheel.
- **Combat subtitles**: the dock spans the arena above the spinners and pages long lines
  at two lines (`Dialogue.dock_at(rect, max_lines)`), so at text scale 1.6 the longest
  line never reaches a wheel; the bottom bar grows upwards as in H18. History keeps the
  whole line.
- **Log strip, preview wall, dropdown row**: the visual pass wins (hidden; the intent
  tags carry the preview). H13's "tutorial over the log strip" is superseded by the
  branch's tutorial fit between the inspect note and SEND IT.
- HQ keeps main's `Settings.key_text` hints on the branch's CYBERDECK menus; recruits
  (with `rookie_price`) moved to the branch's market.
- Test: `tests/integration/test_visual_merge.gd`. Timeline: `13_merge`.

### Visual pass: readability and portraits (2026-09-26)
- The system log strip (HQ, netrun) shows only when "System log strip" is on in Options
  > Display (`Settings.system_log`, off by default). Test: `test_layout_rules`.
- Dripping pink lettering (every `DripButton.draw_drip_text` use: title and HQ tags,
  scrawls, SEND IT, LEAVE THE MODEM, deck/spinner actions, loot) has a thin white
  outline round letters and drips (`DripButton.OUTLINE_PX`).
- Terminal panels are more opaque with a soft dark halo, so text reads over the city.
- Combat docks the DISPATCH / corporate subtitle bar in the top strip
  (`Dialogue.dock_at`), clear of the hand and SEND IT; the tutorial note fits between
  the inspect note and SEND IT.
- Zine paper panels: the drop shadow no longer darkens the whole sheet, and the halftone
  is spaced in pixels (the event panel read as flat grey before).
- Portraits: `PortraitArt` draws every Polaroid until final art, in four review styles
  (`--demo-portrait=N`: 0 neon bust (default), 1 xerox zine, 2 wire scan, 3 mugshot) for
  operatives, corporate agents, machines, bosses and corporation faces; sheets from
  `tools/design_lab/portrait_concepts.tscn`. Enemies, bosses and corporations have no
  portrait slot on screen yet; the owner picks a style first.
- Motion roadmap handed off in `docs/ANIMATION_HANDOFF.md`.
- Godot note: a `const` typed as `Array[PackedVector2Array]` built from nested literals
  sometimes read back garbage coordinates at runtime (seen as a hang: a stroke millions of
  px long). `FIST_POLYS` is a plain nested Array, and `_stroke` caps its step count.

### Visual pass: spinner slices (2026-09-26)
- Slice colours: attack/crit neon pink (`CELL_PINK`), defend/shield cyan (`NET_CYAN`);
  evade/heal, afflict and deploy unchanged. Wedges are translucent (the city shows
  through) with a bright rim.
- Slice icons are solid black with a white outline (`SliceIcon.draw_on_slice`). Review
  styles behind `--demo-iconstyle=N` in combat: 0 black & white, 1 badge, 2 inverse
  badge, 3 glow, 4 bold. Owner's pick: 4 bold is the baseline.

### Visual pass: landmarks and the Cell's fist (2026-09-25)
- The Cell has no HQ tower on the city. Its territory builds like the Sprawl (its own
  colour kept) and its roads etch a raised fist (traced from the owner's reference icon;
  `NeonCity.FIST_*`). No ordinary street runs inside the fist's silhouette
  (`FIST_HULL`): streets end on its outline and the blocks inside are built up at the
  usual heights; only lots on the fist roads stay empty. `hq_of(&"rebel_cell")` still
  marks the fist's centre, so camera framing and the city layouts are unchanged.
- The city now draws all ground first (streets, plazas, lot floors), then the fist
  roads, then everything standing, back to front.
- Solace's HQ is a wide DNA double-helix tower in neon-outlined tubes with base-pair
  bridges on a plain podium; the Egyptian HQ's pyramid is lower on a flat terrace, with
  colonnades, gold hieroglyph friezes on the base and the pyramid, braziers and a doorway.
- Wall texture options (`NeonCity.face_texture`, `--demo-texture=N` on the title
  screen): none (default), panel seams, dark pen hatching, grime stipple, concrete grain,
  matte stone, brushed metal, hatching on stone, hatching on metal (4-8 in the sketch
  shader's `wall_mode`). (Superseded below: strong tinted slate is the baseline.)
- Added 9 painted slate and 10 dark slate, modelled on the reference sheet's panel 6:
  blue-grey walls lit from above and falling into shadow at the base, panel detail drawn
  in face space (ledges, recessed panels, ribs, vent grilles, amber light slots), roofs
  with a raised rim, a recessed deck and the odd plant box, a soft painted grain and a
  gentler saturation boost on the walls (shader `wall_mode` 4). Round towers keep only
  their silhouette and front edge lines so they read as one shaded mass. HQs keep their
  own look.
- Added 11 tinted slate and 12 strong tinted slate: the painted slate leans 30% / 50%
  toward each building's line colour (`SLATE_TINT`) with full saturation and the same
  painted grain (shader `wall_mode` 5), so territories keep their colour identity.
- Owner's pick: strong tinted slate (12) is now the baseline wall look everywhere the
  city is drawn (`NeonCity.DEFAULT_TEXTURE`); the other options stay behind
  `--demo-texture=N` for review.

### Visual pass: combat and Modem built (2026-09-25)
- Combat (owner's picks): spinners as neon gauge bars with drawn slice icons in the
  wedge, values outside (full slice text on hover), white in-slice "perfect" arrows, white
  gauge-needle pointers, HP as a segmented arc with the numbers in its gap, a bare RAM
  chip bar. What will resolve is a taped tag over each spinner (from the same end-turn
  preview as before, so tag = real result). The log strip and the preview wall are no
  longer shown (kept hidden as the text record the tutorial and tests read). Nudge,
  respin, undo and the old dropdown toggles are stickers around the player spinner (keys
  unchanged). Click an enemy spinner to target it. SEND IT is drip lettering.
  `test_layout_rules` updated to these rules.
- Modem: the vertical circuit-board MODEM CYBER SHOP sign on the left of the quadrants.
- City: HQs doubled (10x10 plazas) with added detail; streets without traffic dashes.

### Visual pass: owner picks (2026-09-25)
- City: sketch jitter 0; Cool Haze palette default; busy streets drawn as re-stroked bands.
- The Grid, raid setup, raid playout, raid summary and netrun route are drawn ON the city
  (CityMapOverlay): Grid = rest of the city greyed; raid setup greyed; raid live zoomed on
  the fight with the camera following the threats (no inset); route = blueprint look with
  a GRID VIEW toggle zooming out to the Grid. The floating summary maps remain for the
  HQ monitor only.
- Top bar: neon title + ransom-note stat tags + VIEW LOADOUT (deck and spinner).
- Deck / spinner views: left click selects (hand-drawn X to remove, drippy circle to
  upgrade), right click shows details; drip-lettered action beside Close.

### Visual pass: neon city (2026-09-25)
Directed by the project owner from `docs/reference/ChatGPT Image Sep 24, 2026, 08_08_40 PM.png`.
View code only; no rules, content or schema changed.
- **Backdrop:** `NeonCity` (scripts/ui/kit) replaces the flat window and wireframe skyline in
  both worlds. It draws an isometric city with dark masses (black, dark grey-blue, dark grey)
  inked in amber, purple, pink, cyan and green, over an irregular street grid. The
  `city_sketch` shader adds vertex wobble, grain, a saturation boost and faint scanlines.
  Each corporation has a district profile (building mix, height, colour share) and a
  unique landmark HQ; the backgrounds follow `campaign.corporation_id`.
- **CRT:** the screen-wide overlay keeps only a faint vignette and flicker (its uniforms
  remain for reduce-effects). Scanlines are applied locally, only to the city and terminal
  glass (`crt_panel` shader via `UiTheme.crt_material()`), never to paper, Polaroids or stamps.
- **Theme:** controls are terminal glass (navy, thin cyan edge, pink hover, acid focus).
  Type variations: MenuItem, TerminalPanel, GlassPanel, HudLabel, LogText, HotButton,
  NoteButton. New kit: TerminalWindow, ScreenHeader, HudBar, GraffitiScrawl, NeonSign,
  NeonTag, CrewCard, AssetCard, AssetIcon, RaidBoardView.
- **Screens:** HQ (menu, City Grid monitor, crew dossiers, wanted, radio), Modem (reference
  cyber shop), raid war table for setup, playout and summary, Terminal events with
  taped-note choices, and system dialogs as terminal glass.
- Screenshot shortcuts added: `--demo-event`, `--demo-dispatch`, `--demo-loot`,
  `--demo-playout`, `--demo-codex`, `--demo-stats`, `--demo-district=<corp>`.

### 2026-09-25 — Horizontal pass 19 fixes (GAP_ANALYSIS H19)
- **A refused rebind is explained in a wrapped note under the Controls grid** (the key
  button keeps its width), so Options never runs off the screen at text scale 1.6.
- **Every combat key hint follows the binds** (nudge wheel, ring, card target, direction,
  slot, nudges, Undo, Respin, Settings) and refreshes on `Settings.changed`; the HQ
  Options / Settings buttons show the bound Pause key.
- **A Mirror copy keeps a Parasite** (halved): H18 only meant to drop the Overclock boost.
- README lists all nine autoloads.

### 2026-09-25 — Horizontal pass 18 fixes (GAP_ANALYSIS H18)
- **Reset to defaults keeps the pad buttons** (it re-applies the controller binds).
  Rebind refusals name the action as the Controls list does.
- **The combat pause menu uses the game theme** (a CanvasLayer cuts theme inheritance, so
  it gets `UiTheme.apply`): the game font and the text scale reach it again.
- **Subtitles follow the text scale** (speaker 12, text 15 at 1.0), and the bar grows
  upwards.
- **A Mirror copy drops the slot's temporary statuses** (see the H17 entry); **Stolen
  Intent swaps slices without permanent statuses** (no Burner Overclock without its Heat).
- Balance after H18: Breaker ICE 5 2/8 in 48.8 runs.

### 2026-09-25 — Horizontal pass 17 fixes (GAP_ANALYSIS H17)
- **The pause menu blocks the mouse**: a full-screen backdrop (`MOUSE_FILTER_STOP`, dim)
  sits behind it, so clicking SEND IT, a map node or an HQ button behind the menu does
  nothing (H15 blocked keys and pad only).
- **A Shunt resolution is the landing everywhere**: its slice's CORRUPTED bite and
  OVERCLOCKED burn-out apply, Stolen Intent fires on a shunted Miss, and the operative's
  drones follow the slot that actually resolves (GDD 5.2).
- **A copy resolves the neighbour's slice, not its Firmware** or the permanent status
  that Firmware grants (Burner's Overclock without its Heat). H18/H19: a Mirror copy of an
  Overclocked slot is not boosted (the boost belongs to the landing that burns it out);
  other statuses still apply to the copy (a Parasite halves it; a copy never bites). A
  Shunt resolution is the landing and keeps them all.
- **Rebinding refuses 1-9, Enter and Esc and any key another action holds**
  (`Settings.bind_error`); the button says why and keeps waiting for another key.
- Balance after H17: Breaker ICE 5 3/8 in 48.1 runs (was 4/8 in 42.8).

### 2026-09-25 — Horizontal pass 16 fixes (GAP_ANALYSIS H16)
- **A landing is the pointer's slice, or what a Shunt resolves instead**
  (`CombatResolver.is_landing`). A Mirror copy of a neighbour is not a landing: Daemons
  don't fire on it (a Mirror Perfect used to fire Kernel Sync, Clean Signal, Botnet Seed
  three times), and a copied Miss doesn't resolve the Miss for Cold Exit, Zero Day or the
  consecutive-Perfect count. The copies still resolve the slice and the Hub (H17: not the
  neighbour's Firmware or the permanent status it grants).
- **A MULTIPLY or MIGRATE phase stops an earlier orbit**: Commons Array's 33% readers
  "lock on" as its phase line says.
- **Rebinding captures every key** in `_input` (arrow keys, Tab), before focus navigation.
- **The combat pause menu is on its own CanvasLayer**, centred on the viewport, so the
  netrun scroll can't clip it.
- **Esc in the pause-menu Codex returns to the menu** (as Esc in Options does).
- Balance after H16: Breaker ICE 5 4/8 in 42.8 runs (was 5/8 in 36.4; the bot's Mirror
  Firmware had been tripling its Daemons). See the pacing open question.

### 2026-09-25 — Horizontal pass 15 fixes (GAP_ANALYSIS H15)
- **Daemons fire once per landing.** A Perfect resolves two or three times (every Hub
  Core retriggers, Echo adds one), and each extra resolution used to fire the Daemons
  again: Clean Signal gave -4 Heat for "-2", Zero Day was a 6x Crit for "3x", Kernel Sync
  +2 for "+1". Now the slice, its Firmware, segment and Hub repeat with every resolution
  (the M1/M6 rulings stand) and Daemon listeners fire once after the resolutions. The Hub
  Core texts now say "on each resolution" for their hook effects.
- **Nothing acts behind the pause menu**: while it is open it swallows unhandled keys and
  pad buttons (Space, 1-9, Q/E, LB/RB, Tab), in combat, on the map and at HQ.
- **The pause menu is 760x520** and its Options panel reports its content's size, so the
  menu's scroll reaches Close, Reset and every rebind button at text scale 1.6.
- **Intel's phase reveal shows the real layouts** (`CombatResolver.phase_layout`: Breach
  removal and the ICE extra pointer), plus the orbit speed of an ORBIT phase.
- **Firmware per-combat limits: one counter per Firmware id, the limit times the copies
  socketed.** H14 keyed it by slot, and a Flip moves Firmware between slots, which gave
  fresh charges (Skimmer fired four times). Two copies still have two charges each.
- **Repair shows its price** (`CampaignRules.repair_cost`, ICE 13 included).
- **The End Turn preview shows odds only for random status picks** (DOSE); a fixed slot
  (Overclock burnout, a Perfect Parasite, the Corrupt segment) says which slot.
- **Config**: `achievement_ice_low` 5 and `achievement_ice_high` 10; the Rack tier index
  is bounded by the Rack tables. TECH_SPEC 8 lists the quit and window-close saves.
- **Balance after H15** (Daemons no longer doubled): Breaker ICE 5 5/8 in 36.4 runs;
  Ghost ICE 0 6/8 in 27.1; Botnet ICE 0 8/8 in 22.1; Rigger ICE 0 5/8 in 36.5 (was 7/8 in
  19.8: it leaned on doubled Daemons). Kept on the harder side; see the open question.

### 2026-09-24 — Horizontal pass 14 fixes (GAP_ANALYSIS H14)
- **Boss phases keep their layout and ICE extras**: an ORBIT phase that lists pointers
  sets them before orbiting (Commons Array 66%: two readers; Civic Core 33%: two). The ICE
  16-20 extra pointer and the ICE / Heat bonus resistance are stored at setup and re-added
  after every MULTIPLY / MIGRATE layout and wheel swap.
- **Heat-gated effects can ride attacks only** (`HeatGatedEffectData.offensive_slices_only`,
  schema change): Compliance Officer's Audit drains RAM on its Attack and Crit slices only.
- **Mirror elites run their own Daemons**: enemy hubs fire ON_COMBAT_START effects (Shield
  Cache), and enemy Perfect hooks need no streak (the consecutive-Perfect counter is the
  operative's; an enemy hook with consecutive_required > 1 never fires).
- **Rig Core's free nudge arrives**: free nudges earned while resolving are banked in
  `CombatState.free_nudges_next_turn` and added at the next start of turn.
- **Ghost Core covers card nudges**: the first N nudges on enemy wheels each turn, from an
  action or a card, ignore resistance (one shared counter).
- **Firmware per-combat limits count per slot**: two Coolant Loops have two charges.
- **Text fixed to match the rules**: Nanite Mesh "cleanses itself after resolving"; Snap
  "your outer ring"; Locked Ward rescues "another runner"; The Old Crew "Open the cells"
  (no rescue); the Armory sabotage no longer claims weaker raids; Returns Desk result.
- **Terminal Firmware that fits no slice is refused** (button disabled, reason shown);
  zero-Cycle filler effects no longer print "+0 Cycles".
- **Modals trap focus** (`UiFocus.trap`): confirm dialogs (Yes and No reach each other)
  and the pause menu, its Options and Codex. The pause menu scrolls vertically and wraps.
- **Text scale 1.6 fits**: the netrun and HQ status bars wrap, the standalone combat top
  row flows and hides the dev fight picker in the Tutorial, and the tutorial note starts
  at the top and scrolls by pad.
- **Achievement thresholds from config** (`achievement_racks` 10, `achievement_raids` 20,
  `achievement_perfects` 500); Purge Survivor tracks the top Heat threshold.
- **Closing the window saves** (`NOTIFICATION_WM_CLOSE_REQUEST`), so a fight resumes where
  it was; a resumed run's outcome is recorded in history and stats.
- Balance after H14: Breaker ICE 5 5/8 in 31.6 runs, Ghost ICE 0 7/8 in 24.0, Rigger ICE 0
  7/8 in 19.8.

### 2026-09-24 — Horizontal pass 13 fixes (GAP_ANALYSIS H13)
- **Cards move the ring they name**: a NUDGE effect with ring_scope INNER (Ring Tap,
  Ratchet, Inner Drift, Gear Shift) always moves the inner ring. An outer-ring nudge card
  (Fine Tune's "one ring", Jam, Tap Tap) follows the ring toggle, and falls back to the
  outer ring on a wheel without an inner one instead of spending the card for nothing.
  Snap's text now says it snaps the outer ring (Inner Snap does the inner one).
- **Resistance changed while the turn resolves lasts**: a change made during RESOLVE
  (Ghost Core strip on a Perfect, Tracer, an enemy's own +resistance slice) carries into
  the next turn's restore (`CombatantState.resistance_carry`), then full resistance
  returns a turn later. Changes made in the player phase (the Strip card) work as before.
- **A kill outside resolution ends the fight**: after a card play and after start-of-turn
  effects, deaths are settled and the outcome checked (Static Shock and friends no longer
  leave a 0-HP enemy standing).
- **Terminal choices show their real costs**: the button text uses the choice's data
  (Cycles, HP, Heat as it will apply at the current ICE, rewards) in place of the
  hand-written summary. A choice is refused, and its button disabled, when it costs
  Cycles you don't have, would flatline the operative, or grants a Daemon already
  installed. Returns Desk's "Return a Bug" (it never took a Bug) became "Trade in store
  credit".
- **Rack Heat labels include Scrubber's override**.
- **The tutorial sits over the log strip** (right column, never on a wheel), is part of
  the layout check, and names the bound keys; the combat buttons do too.
- **Momentum**: Spin `amount` (2), or amount x multiplier (5) after a spin, from the card.
- **Width tests restore the text scale in after_each**, so a failed run can't leave the
  player's settings at 1.6. Netrun panels wrap like HQ panels (`UiWrap.fit`).

### 2026-09-24 — Horizontal pass 12 fixes (GAP_ANALYSIS H12)
- **One profile for every campaign slot** (GDD 3.4, TECH_SPEC 8): slots 1-3 and the default
  slot share `profile.json`; deleting a slot's campaign keeps it. Test slots (`gut_` prefix)
  keep a private profile. A per-slot profile from before H12 is read when the shared one
  is missing.
- **The final Rack's rewards are claimable**: its card (and any Firmware) offer now waits
  in the REWARD phase and the run completes once it is resolved. **The final Rack offers
  no Daemon**; the layer-4 Rack is the Rack Daemon source. With a Daemon at both Racks the
  bot carried 12-13 Daemons into the boss and won ICE 5 in 8.8 runs (GDD 11.8: about 24).
  Raising elite and boss HP x1.3 and output x1.25 barely changed that (9.5 runs). Without
  the final Daemon: ICE 0 7/8 won in 31 runs, ICE 5 5/8 in 32.9 (H11: 4/8 in 30.1), on the
  harder side of the target (the "when in doubt, stronger" rule).
- **A patrol stays a patrol**: `RunState.patrol` is set at launch, so a raid Seizing the
  Site mid-run doesn't turn the completion into a clear. An Exploit already held is never
  extracted again (no second copy, Heat or story beat).
- **Long labels wrap on every HQ and title panel** (`UiWrap.fit`): labels stacked in a
  column wrap, and any row label or button wider than 560 px wraps at 560. Title slot rows
  are flow rows. Tested at text scale 1.0 and 1.6.
- **Tuning moved to content and config**: `DaemonData.amount` (schema change) holds Cold
  Exit 3, Scrubber 1, Kernel Sync 1, Zero Day 3 and Botnet Seed 2. Config gains
  `raid_wave_interval` 5, `raid_heat_scaling_step` 10, `dispatch_drift_mid` 3 and
  `dispatch_drift_late` 6.
- **Any player read head resolving the Miss spoils Cold Exit**, Twin Pointer's second
  one included. The consecutive-Perfect count stays on the first pointer.
- **Racks captured are counted** (`RunState.racks_captured`), no longer estimated from
  banked Schematics.

### 2026-09-24 — Horizontal pass 11 fixes (GAP_ANALYSIS H11)
- **Stationed operatives leave their post to run** (GDD 5.4, "instead of running"):
  launching a stationed operative recalls it (the launch picker says "leaves <site>"), and
  a death frees the post.
- **An empty roster can always recruit**: with no living operative a rookie costs
  `emergency_rookie_cost` (0), so the campaign can't stall with no operative and fewer
  than 15 Schematics.
- **Heat labels show the applied Heat**: map nodes, Scrub Heat and Heat-objective Sites
  use `HeatRules.scaled_delta` (ICE gain and sink modifiers included). A Daemon override
  of Rack Heat still applies only on capture.
- **ICE 13 raises home repairs** as well as node repairs (REPAIR_COST_PCT).
- **HQ boosts apply to the final breach and Reclaim runs** (Cycles, run-only cards, max
  RAM), and are spent there.
- **A Firewall Relay shares every station bonus** (GDD 3.2): hold, regen and turrets from
  an adjacent stationed operative, the best of each, as well as the Breaker damage bonus.
  This supersedes the M3 Breaker-only ruling.
- **Config**: `ice_base_cap` 3, `ice_unlock_step` 3, top ICE from the ladder
  (`max_ice_level()`), Modem stock `shop_card_stock` 3, `shop_firmware_stock` 2,
  `shop_daemon_stock` 1; Steady Hand's +2 RAM is the card effect's amount.
- **Large text scales wrap**: the combat controls row is a flow row, Grid Site labels
  wrap; widths are tested at `TEXT_SCALE_MAX`.

### 2026-09-24 — Horizontal pass 10 fix (GAP_ANALYSIS H10)
- **Netrun screens fit 1280**: the mid-run raid row wraps (HFlowContainer) and the netrun
  panel host scrolls vertically (horizontal scrolling disabled, follows focus), matching the
  H9 HQ rule.
- **Entering a fight focuses the hand**: the netrun scene calls `CombatScene.focus_hand()`
  (first playable card, else SEND IT) instead of linking or focusing the combat panel generically.

### 2026-09-24 — Horizontal pass 9 fix (GAP_ANALYSIS H9)
- **HQ panels fit the 1280 screen**: button rows (start panel, actions, boosts, unlocks,
  roster, Site rows, raid rows, codex tabs) are HFlowContainers that wrap; the HQ scroll
  area never scrolls sideways; long profile/unlock/record lines word-wrap. A test opens the
  start panel, HQ, codex and Grid with everything unlocked and all eight classes recruited
  and checks every panel is at most 1280 px wide.

### 2026-09-24 — Horizontal pass 7 fixes (GAP_ANALYSIS H7)
- **Settings sections relink**: `show_section` relinks the panel after swapping controls,
  `link_layout` clears old neighbour paths first, and sliders count as linkable, so every
  Options section (title and pause) is D-pad complete.
- **Reference notes are readable by pad**: codex, stats, run history and lines-heard notes
  start at the top, stop auto-following, and take focus (`ZineNote.make_reference`). H8: a
  focused note handles ui_up/ui_down itself (a RichTextLabel only scrolls on keyboard
  arrows), a quarter page per press, and passes focus on at the top or bottom edge.
- **Netrun combat** links its own hand; the netrun panel no longer links it before the
  fight pickers are hidden.

### 2026-09-24 — Horizontal pass 6 fixes (GAP_ANALYSIS H6)
- **Every panel is D-pad complete**: `UiFocus.link_layout` groups a panel's focusable
  controls into rows (a horizontal container is a row, a lone control is its own row),
  chains left/right within rows and up/down to the same column of the next row; SpinBox
  text fields are skipped (their -/+ buttons are used). HQ, title and netrun panels link on
  open, so reward and Modem stickers, the corporation picker and every Grid row are
  reachable; the Grid list scrolls to follow focus. Left from SEND IT returns to the hand.
- **Reward stickers** no longer show number-key hints that do nothing.
- **Assist label** reads its numbers from the config.
- `tests/unit/test_pad_reachability.gd` walks focus neighbours from the starting focus and
  asserts every usable control is reached (start panel, Grid, rewards, Modem, combat).

### 2026-09-24 — Horizontal pass 5 fixes (GAP_ANALYSIS H5)
- **Card previews follow navigation only**: a card shows its preview when the player moves
  focus onto it (D-pad, arrows, Shift+Tab); nudges, card keys and the automatic refocus
  after a refresh keep the End Turn preview the tutorial points at.
- **D-pad walks the hand**: explicit left/right neighbours between cards (tilted stickers
  confused Godot's geometric search), the last card leads to SEND IT.
- **Confirm dialogs give focus back** to whatever opened them.
- **Esc leaves the share-code field** instead of being swallowed.
- Tests drive real key events through the viewport (E, Right, Esc).

### 2026-09-24 — Horizontal pass 4 fixes (GAP_ANALYSIS H4)
- **Focus survives card plays**: a control queued for deletion no longer counts as focused,
  so the rebuilt hand takes focus; with no playable card, focus falls back to the controls
  row (SEND IT). Card previews follow focus only after keyboard or pad input (auto-focus at
  fight start keeps the End Turn preview).
- **Tab is Cycle target again**: Tab is removed from `ui_focus_next` (like Space from
  `ui_accept`); Shift+Tab still moves focus back.
- **Modals take focus**: the pause menu focuses its first button and gives focus back on
  close, the settings panel focuses itself, confirm dialogs focus "No".
- **Start panel for pads**: ICE -/+ and seed +1 buttons (SpinBoxes ignore the D-pad).

### 2026-09-24 — Horizontal pass 3 fixes (GAP_ANALYSIS H3)
- **Lost-raid Heat** names the next raid for the corporation: `CampaignRules.fight_raid`
  renames its own events (HQ, netrun interlude and simulator paths all go through it).
- **REBEL_CELL elite pool** = this campaign's Mirrors only (`corporation.elites`), sorted;
  netrun pools are rebuilt once the corporation is set. Before, Mirrors from earlier builds
  in the session leaked in and a resume in a fresh session could play differently.
- **Pad-only play**: every panel focuses its first usable button (`UiFocus`), the combat
  hand refocuses when focus is lost (H4: also after a card play frees the old hand), pad
  inspect inspects the focused control. Pad
  layout reworked: LB/RB nudge, Y target, X end turn, Back rewind, L3 inspect, R3 respin,
  Start options; the D-pad, A and B drive focus (`UI_PAD_BINDS`), so the combat pickers and
  cards are reached as on-screen buttons. Space no longer presses the focused button (it is
  End Turn). Confirm on real hardware.
- **More Mirror numbers in the config**: `mirror_resistance`, `mirror_deploy_base`,
  `mirror_threat_min_integrity`, `mirror_threat_min_damage`, `mirror_decoy_speed`; the
  designer's tuning knob is `config.mirror_output_factor`.

### 2026-09-24 — Horizontal pass 2 fixes (GAP_ANALYSIS H2)
- **Raid names per corporation**: `CampaignRules.name_pending_raids` rewrites HeatRules'
  "Raid incoming" text with the corporation's own raid (HQ report, netrun Heat, run end).
- **Raid warning keys**: mid-run interludes carry the queued (shared) raid id, so the
  corporation's specific warning plays on both screens.
- **Event speakers** carry their corporation (label and colour); "lines heard" too.
- **Held at home = no damage while held**; the damage lands on the step the hold ends.
- **Boss launch message**: with enough Exploits it now says the boss needs a cleared or
  claimed Site next to it (it used to repeat "needs 3 Exploits (3 held)").
- **Share codes** encode the campaign's starting class (`CampaignState.start_class_id`), so
  the code stays valid after that operative dies.
- **ICE records** skip a locked REBEL_CELL (no spoiler) and hint "something opens at ICE
  10 everywhere"; the stats screen shows records per corporation and assisted wins; run
  history names corporations.
- **No magic numbers**: Heat bands come from the config's MAJOR thresholds
  (`major_heat_levels()`); Mirror factors and the "final final" ICE moved to the config
  (`mirror_output_factor`, `mirror_threat_integrity`, `mirror_threat_damage_bonus`,
  `final_final_ice`; code keeps the same defaults for tools).
- **Colours**: Halcyon #8C7BFF (was too close to Solace), Orbital #DDE3FF (was too close to
  resist_gold); every corporation colour is in STYLE_GUIDE. Dead `CLASS_COLORS` removed.
- **Shared text**: the Medbay and DISPATCH ping events and two Breaker barks no longer name
  Solace.
- **Unlock matching by id** (bug found by the full suite): after a REBEL_CELL campaign the
  built corporation replaces the template in the lookup, and `unlock_for` compared objects,
  so REBEL_CELL looked open to everyone for the rest of the session. Unlocks now also match
  by content id.

### 2026-09-24 — Horizontal pass 1 fixes (GAP_ANALYSIS H1)
- **Corporation-aware everywhere**: the win text and end screen name the corporation's own
  boss; corporate subtitle lines carry the corporation's short name ("MERIDIAN") and colour
  (`Dialogue.speaker_name`); the boss-phase flash and the Heat poster use the corporation
  colour; the HQ pirate radio has DJ sets per corporation (generic lines kept apart).
- **Music per corporation**: `AudioDirector.CORP_CONTEXTS` maps generic contexts to a
  corporation's (Solace/Meridian/Halcyon/Orbital raids get their own loop; REBEL_CELL plays
  its slowed lo-fi at HQ and on the Grid). New code-generated loops for the three raids.
- **ICE records**: HQ and end screen list the best ICE for every corporation and the
  road to REBEL_CELL (n/4 cleared at ICE 10). The Target list is ordered open first, then
  by unlock price, REBEL_CELL last, and the ICE box starts from the first entry's cap.
- **Codex**: enemies appear once met (`RunManager.record_seen`, profile stat
  `use_seen:<id>`); REBEL_CELL shows as "???" until reached; new Classes, Corporations and
  Home servers sections; AFFLICT and PARASITE text generic; lexicon adds Tariff, Citation,
  Solar Flare, Inertia, Mirror.
- **Rescue**: every corporation has a rescue event; a rescued operative is one of the
  classes already on the roster (seeded draw, never bypasses class unlocks).
- **Built-in ICE Locks hold threats** (bug): raid holds only looked at deployed assets;
  built-in node and home assets now hold too, and a threat held at the home server does
  not damage it while held (the home defences keep firing). This makes the Ghost home work.
- **Raid warnings** use the queued (shared) raid id on both screens, so corporation lines
  play. **DISPATCH speaks its boss line** when a boss run starts.
- **Assisted wins** count in `stats.assisted_wins`, not `campaigns_won` (no "Breach").
- **Share codes for REBEL_CELL** are marked local on the HQ radio (it is built from your
  own profile; another player's code builds from theirs).
- **Breaker's second exclusive**: Shatter (breach the Hub 1 turn, strip 1 resistance),
  shared with the Wrecker; every class now has two exclusives.
- **Events per corporation**: target lowered to about 30 rollable (own + shared): the new
  corporations have 21 of their own plus 7 shared; Solace keeps 40. Writers can add more.
- Tests for Overclocker and Mk2 cores, home servers in raids, Mirror threat routing,
  REBEL_CELL resume mid-netrun, and every corporation's events in its own campaign.

### 2026-09-24 — M12 Polish and reach (GAP_ANALYSIS P1 10, P2 11-13)
- **Home-server variants 2 -> 5** (Profile unlocks, `tools/content_gen/gen_home.py`): Relay
  Nest (50 integrity spread over two nodes, 5 asset slots; 50 Schematics), Ghost (50
  integrity, 2 slots, built-in ICE Lock holding a threat 2 steps; 60), Fortress (100
  integrity, 2 slots, no gun; 80).
- **Skins deferred to art integration (M13)**: with placeholder art a skin would only be a
  palette swap; UnlockKind.SKIN stays for when portraits and card art arrive.
- **Controller support** (P2 11): `Settings.CONTROLLER_BINDS` adds a pad button to every
  combat action at startup (shoulders nudge, Y target, X end turn, Back rewind, B nudge
  wheel, D-pad toggles, stick clicks inspect/respin, Start options). Menus use Godot's pad
  ui_* bindings. Rebinding a key keeps the pad button. No pad rebinding UI yet.
- **Share codes and the daily run** (P2 12): `CampaignCode` encodes seed, corporation, ICE,
  home and class as RC1-<corp>-<ice>-<seed>-<home>-<class>; the core is deterministic, so a
  code replays the same campaign. HQ start panel: Daily run (seed YYYYMMDD from the system
  date, read in the UI only) and Start from code; the HQ radio shows the running code.
  Locked parts of a code fall back like the start panel.
- **Assist mode** (P2 13): an Accessibility option; campaigns started with it get
  `config.assist_free_nudges` (1) extra free nudges a turn and `config.assist_hp_multiplier`
  (1.25) operative HP, saved on the campaign. Assisted wins count as wins but set no ICE
  records and earn no campaign achievements; the HQ shows ASSIST. "Preview-only" from the
  GDD list is already how the game plays (every action previews before it commits).

### 2026-09-24 — M11 REBEL_CELL (GAP_ANALYSIS P1 9, GDD 8.5)
- **Built from the profile.** `ProfileState` now counts usage (stats `use_class:`,
  `use_daemon:`, `use_node:`, `use_asset:`) at the end of every run: the operative's class
  and Daemons, and the node types and assets standing on the Grid.
  `RebelCellBuilder.snapshot` takes the top 2 classes, 3 Daemons, 3 node types and 3
  assets (ties by id; starter fallbacks when empty). `RebelCellBuilder.build` deep-copies
  the template (never touches the loaded Resource) and:
  - replaces the elites with **Mirrors** of your classes: your wheel, each slice swapped
    for the closest plain slice of its type at 1.5x output (Deploy becomes Attack), one
    pointer, resistance 1, and a hub running the combat effects of your data Daemons
    (custom-handler Daemons cannot be copied);
  - prefixes Site names with your node types;
  - rebuilds every raid with **Mirror** threats made from your assets (1.5x integrity,
    +2 damage; turrets hunt the weakest node, ICE Locks freeze links, decoys run fast at
    the highest-value node).
- **Rebuilt on resume**: the campaign saves its snapshot (`CampaignState.generated`), so the
  enemy does not change when the profile moves on. The built corporation is registered in
  the lookup (`RunManager.build_generated`).
- **Unlock**: free, and opens by itself once every other corporation is cleared at ICE 10
  (`requires_all_corporations_at_ice = config.rebel_cell_unlock_ice`); free unlocks are
  not shown in the HQ buy row. Own ICE ladder (per-corporation caps already existed).
- **Static template** (`tools/content_gen/gen_rebel_cell.py`): normal enemies using every
  corporation's signature affliction (Dose, Tariff, Citation, Solar Flare); mini-boss The
  Handler; boss **DISPATCH** (460 HP; Root Access hub repairs 4 and shields 4 unless
  breached). Six reveal paths (The Handler, Every Collapse, The Buyer, Your Own Hands, The
  Founders, Final Final): DISPATCH is the rogue AI and the buyer behind every collapse.
  DISPATCH briefs the Cell as the enemy. Template elites have no corporation id so pools
  never draw them. Colour #FF2A6D.
- **"Final final"** achievement: REBEL_CELL and every other corporation at ICE 20
  (`Achievements.check` now takes the corporation list).
- **Balance** (8 seeds; the simulator builds REBEL_CELL from a profile that played the
  simulated class with the starter assets): first pass the Mirrors used two pointers and
  2x slices and killed rookies (Breaker 2/8); now one pointer and the closest 1.5x slice.
  Final: Breaker ICE 0 5/8 (27.5 runs), ICE 5 4/8, ICE 10 1/8; Rigger ICE 0 6/8; Botnet
  ICE 0 8/8. The hardest corporation by design.

### 2026-09-24 — M10 Orbital Commons (GAP_ANALYSIS P1 8)
- **Orbital Commons** (GDD 8.4 names): privatised orbital infrastructure (satellite
  internet, positioning, weather). Mechanical identity: **Solar Flares** (new AFFLICT slice:
  OVERCLOCK a random non-Miss player slice: 1.5x on its next trigger, then CORRUPTED, a
  double-edged status), fast orbits and heavy debris. Enemies Uplink Relay, Orbital Debris,
  Tracking Station, Weather Satellite (orbit 4), Ground Control, Launch Pad; elites Station
  Commander and Geostationary Guard; mini-boss Mission Director; boss **The Commons Array**
  (420 HP; Station Keeping hub repairs 3 and shields 3 a turn unless breached; 66% two
  pointers orbiting 4; 33% three pointers, Crit wheel, drones). Threats Lander, Debris
  Field, Signal Jammer; eight raids. Exploits: Launch Codes, Ground Station Override, Open
  Spectrum. Six story paths: The Enclosure, Blackout Weather, Positioning Tax, Final
  Transmission (DISPATCH clues; foreshadows REBEL_CELL, the satellite that names itself),
  Dead Satellites, The Commons. Twenty events, briefings, voice, colour gold #FFE14F.
  Unlock 160 Schematics.
- **Balance** (8 seeds): first pass easy (Breaker ICE 5 7/8 in 14.5 runs); as the fourth
  corporation it was strengthened: elites +10% HP, boss 380 -> 420. Final: Breaker ICE 0
  7/8 (14.3 runs), ICE 5 8/8 (18.4), Ghost ICE 5 8/8 (14.1), Botnet ICE 0 8/8 (13.3),
  Rigger ICE 0 8/8 (17.6).

### 2026-09-24 — M9 Halcyon Civic (GAP_ANALYSIS P1 8)
- **Halcyon Civic** (GDD 8.4 names): smart-city services contractor. Mechanical identity:
  **Citations** (new AFFLICT slice: PARASITE on a random non-Miss player slice, half output
  until cleansed), healing and shielding enemies, evasive surveillance masts. Enemies
  Parking Warden, Utility Meter, Transit Controller, Surveillance Mast, Patrol Unit, Permit
  Office; elites Riot Control and Zoning Board; mini-boss City Manager; boss **The Civic
  Core** (360 HP; Emergency Powers hub heals 4 and blocks 4 a turn unless breached; 66%
  three pointers; 33% orbit, Crit wheel, civic drones). Threats Inspector, Bailiff, Tow
  Truck; eight raids replacing the shared threshold raids. Exploits: Council Minutes,
  Emergency Override, Open Data Leak. Six story paths: Water Rights, Predictive Policing,
  Transit Blackout, The Census (DISPATCH clues), Orbital Uplink (foreshadows Orbital
  Commons), Smart Meters. Twenty events, briefings for every Site, corporate voice, colour
  mint #4FFFB0. Unlock 140 Schematics.
- **Shared generator**: `tools/content_gen/gen_corp_lib.py` builds a whole corporation from
  a spec dict; the M6-M9 generators now live in `tools/content_gen/` (README there).
- **Balance** (8 seeds): first pass the Civic Core killed Breakers (25 boss deaths at ICE 5,
  4/8 won); HP 400 -> 360 and heal 5 -> 4. Final: Breaker ICE 0 7/8 (19.0 runs), ICE 5
  6/8 (15.8), Rigger 7/8 (17.9), Ghost ICE 5 8/8 (10.3), Botnet 8/8 (11.9 before the boss
  change).

### 2026-09-24 — M8 Corporation selection and Meridian Freight Systems (GAP_ANALYSIS P0 3, P1 8)
- **Corporation selection** (P0 3): corporations with a `ProfileUnlockData` (kind
  CORPORATION) need it; the rest (Solace) are always open. `CampaignRules.available_
  corporations` / `corporation_available`; `RunManager.new_campaign` falls back to Solace
  for a locked one. The HQ start panel has a Target picker; the ICE spin box follows the
  chosen corporation's own ladder (GDD 3.4). The start button reads "New campaign".
- **Meridian unlock**: 120 Schematics (implementer's call; classes are 80). Buying it at HQ
  works like the other Profile unlocks.
- **Per-corporation raids** (schema): `RaidData.corporation_id` and `replaces`. The
  Heat-threshold raids live in the shared config; a corporation's raid with `replaces =
  raid_heat_25` stands in for it in that corporation's campaigns. Pending raids now carry
  the campaign's corporation id; old saves without it keep the shared raid. Claim, node,
  story and retaliation raids already came from `CorporationData.raids`.
- **Meridian Freight Systems** (GDD 8.4 names): logistics megacorp. 32-Site Grid mirroring
  Solace's shape (ten T1, eight T2 with the three Exploits, eight T3, four Heat objectives,
  The Manifest at T4). Site ids are global content ids, so Meridian's are prefixed (m_home,
  m1_a..). Enemy family: Customs Scanner, Cargo Hauler (resistance 2), Conveyor Warden
  (orbit 3), Route Optimizer (two pointers), Drone Dispatcher (courier drones), Tariff
  Collector (RAM drain); elites Port Authority and Last-Mile Enforcer; mini-boss Logistics
  Director; boss The Manifest (400 HP, Priority Routing hub: +4 shield a turn unless
  breached; 66% two pointers; 33% orbit, a Crit wheel and courier drones). New slices
  Tariff (AFFLICT: drains 3 RAM) and Attack 8 +1 resistance (Inertia). Threats Courier,
  Hauler, Customs Agent; eight raids. Exploits: Shipping Manifests, Customs Override Keys,
  Rogue Routing Table (same effects as Solace's three). Six story paths: Lost Cargo, The
  Night Shift, Customs Hold, Ghost Freight (DISPATCH clues), Civic Contract (foreshadows
  Halcyon Civic), Last Mile. Twenty Meridian events; DISPATCH briefings for every Site and
  a Meridian corporate voice for raids. Corporation colour amber #FF8C1A.
- **Tuning** (8 seeds, `tools/simulate_campaign.gd -- 8 <ice> class=<id> corp=meridian`):
  first pass Meridian was easier than Solace (Rigger won in 9.6 runs) and the boss stalled
  (95 fights at the turn cap: shield regen outpaced damage at low HP). Normal enemies +20%
  HP and +2 attack, elites +15% HP and +2 attack, Tariff drains 3, boss 400 HP but 4
  shield a turn (was 6). Final:

  | Class | ICE | Won | Mean runs | Stalls |
  |---|---|---|---|---|
  | Breaker | 0 | 7/8 | 18.4 | 40 |
  | Breaker | 5 | 7/8 | 16.8 | 49 |
  | Ghost | 0 | 8/8 | 10.6 | 12 |
  | Botnet | 0 | 8/8 | 13.3 | 3 |
  | Rigger | 0 | 7/8 | 22.6 | 68 |

- Dev shortcuts: `--demo-start` (the start panel) and `--demo-corp=<id>` with the HQ demo
  flags (campaign-only, bypasses Profile unlocks).

### 2026-09-24 — M7 Pools and Solace depth (GAP_ANALYSIS P1 6–7)
- **Only existing effect types.** Every new card, Firmware, Daemon, asset and event is data
  on the M1–M6 effect set; no new mechanics. Numbers are placeholders.
- **Shared cards 22 → 60** (38 new): rotation (Whirl, Backspin, Flick, Spin Cycle, Gear
  Mesh, Inner Drift, Ratchet, Tailspin), precision (Tap Tap, Feather Touch, Inner Snap,
  Lock On, Deep Calibrate, Nudge Driver), enemy control (Deep Strip, Short Circuit, Double
  Jam, Cold Snap, Corrupt Packet, Malware Drop, Leech Worm, Flip Switch, Reroll), defence
  (Firewall, Bulwark, Shield Wall, Duck, Patch Up, Sanitize, Armor Plate, Stim Patch) and
  utility (Hot Patch, Power Tap, Data Surge, Scrap Code, Static Shock, Overload, Arc
  Flash). Direct-damage cards stay small (the wheel is the damage engine, GDD pillar).
- **Firmware 6 → 18**: Overvolt, Bulkhead, Siphon, Static Coat, Barbed Wire, Tracer,
  Coolant Loop, Skimmer, Counterstrike, Nanite Mesh, Power Cell, Recycler. Heat and Cycle
  Firmware have per-combat limits.
- **Daemons 10 → 24**: Warm Boot, Shield Cache, Idle Armor, Adrenal Loop, Fail Forward,
  Feedback Loop, Tuning Fork, Static Field, Cascade, Salvager, Field Medic, Bounty Code,
  Rack Skimmer, Log Wiper.
- **Run-level Daemon hooks apply their data effects.** `NetrunSession._apply_hook_effects`
  applies Heat, Cycles, banked Schematics and healing for ON_COMBAT_END (now fired after a
  won fight), ON_SERVER_RACK_CAPTURE and ON_NETRUN_COMPLETE hooks. Before, only custom
  handlers and netrun-complete Heat worked.
- **Defense assets 3 → 8**: Railgun, Flak Array, Sentry, Tar Pit, Honeypot, using the
  existing targeting modes (highest damage, lowest integrity) and range 0 (own node).
- **Shop slices 7 → 12**: Atk 10, Crit 16, Heal 6, and new Shield 8 and Evade 2 (GDD 11.2's
  examples). Heal 6 gives the Nanite Mesh Firmware a slice to live on.
- **Events 19 → 40**: 21 written events. Nineteen are Solace-only; two (Rival Crew, Ghost
  Market) are corporation-neutral so later corporations share them. Every choice resolves
  (test), rewards include the new cards, Firmware, Daemons and assets.
- **Balance** after the pools (8 seeds, `tools/simulate_campaign.gd`):

  | Class | ICE | Won | Mean runs | Deaths |
  |---|---|---|---|---|
  | Breaker | 0 | 8/8 | 14.8 | 1.8 |
  | Breaker | 5 | 7/8 | 26.4 | 3.5 |
  | Wrecker | 0 | 8/8 | 14.6 | 1.8 |
  | Ghost | 0 | 8/8 | 22.6 | 1.6 |
  | Phantom | 0 | 8/8 | 23.6 | 1.5 |
  | Rigger | 0 | 8/8 | 20.3 | 1.9 |
  | Overclocker | 0 | 8/8 | 20.3 | 1.9 |
  | Botnet | 0 | 8/8 | 20.6 | 3.0 |
  | Hivemind | 0 | 7/8 | 18.0 | 0.8 |

- **Why the bot changed.** With 3x the pools the bot's "take option 0" policy stopped
  finding what beats Solace, and its campaigns fell to 2-5 wins in 8. A ranking run
  (every Daemon and card against the T4 boss, 12 seeds each) showed what matters:
  anti-corruption cards (Sanitize 9/12, Hot Patch 8, Cleanse and Armor Plate 7; the boss's
  Dose corrupts your wheel), Adrenal Loop 11/12, Kernel Sync 9, Zero Day 7, and the Heat
  sinks (Clean Signal alone removed 116 Heat per M6 campaign). `CampaignSimulator` now
  drafts cards, Firmware and Daemons by those measured values, skips self-damage and
  random cards, and spends surplus Schematics on Heat scrubs (keeping two recruits in
  reserve). It logs deaths and stalls with the enemy, and the boss loadout.
- **Enemies strengthened** ("when in doubt, up elite and boss strength"): the smarter bot
  finished campaigns in 12-16 runs. Elites +25% HP (Claims Adjuster 90 -> 112, Recall Unit
  85 -> 106, Account Manager 120 -> 150), Renewal Engine 300 -> 360 HP, and enemy damage per
  tier 1.2 -> 1.3. ICE 5 now matches GDD 11.8 pacing (26 runs vs 24); ICE 0 is the easier
  entry. GDD A.3 is annotated.
- **Ghost ring back to Pierce / x2 / Echo.** Against the boss Pierce did not help (the stall
  is damage against the heal, not block): Pierce / Echo / blank won 4/12 boss fights,
  Pierce / x2 / Echo 9/12.
- **Hive Core keeps the half retrigger** (like the Swarm Core) with 4 drones (Mk2 5) that
  do not persist; without it the Hivemind stalled against the boss.
- **Feedback Loop fixed**: it hit "the target", which is you when the card targets your own
  wheel; it now hits every enemy.

### 2026-09-24 — M6 Class roster: Ghost, Rigger, Botnet and four alternatives (GAP_ANALYSIS P0 1–2, P1 5)
- **Recruitment by class** (P0 1): `CampaignRules.available_classes` / `class_available`
  read the Profile unlocks; the Breaker is always available. HQ shows one Recruit button
  per available class and a "Crew:" picker on the new-campaign panel;
  `RunManager.new_campaign` falls back to the Breaker for a locked class.
- **Unlock costs**: base classes 80 Schematics (GDD 3.4), alternatives 60 (implementer's
  call: a variation is worth less than a new class). Alternatives do not require their
  base class to be unlocked first.
- **Botnet drones persist** (P0 2): `HubCoreData.drones_persist`; living drones are saved
  on `RunState.drones` after a victory and re-docked (with their HP) at the next fight of
  the run through the "drones" combat override.
- **New hub fields**: `max_ram_bonus` (Rigger) and `free_resistance_nudges` (Ghost: the
  first N nudges on an enemy wheel each turn ignore resistance, event "ghost_nudge").
- **PARASITE** is a new `RC.Status` (value 4): the slice resolves at
  `config.parasite_multiplier` (0.5) until cleansed. The Swarm Core hook plants it on the
  target's slice under the matching pointer after a Perfect on a DEPLOY slice.
- **Station bonuses** (GDD 5.2) from the class's `station_bonus` effect type:
  FREEZE = hold (Ghost: a threat entering the node is held once, 1 step), HEAL = regen
  (Rigger: +5 integrity after each wave and at raid end), DEPLOY_DRONE = free turrets
  (Botnet: `config.station_deploy_asset`, the Turret, for this raid). Rank scales each by
  `station_bonus_multiplier`, counts rounded.
- **Freeze cooldown** (found by the class simulation): a wheel that skipped its respin
  because it was frozen cannot be frozen again until it has respun
  (`WheelState.respin_skipped`, event "freeze_blocked"). Without it an Anchor segment
  landing a Perfect on a non-damage slice locked the wheel forever: a stalemate.
- **Every class needs burst** (found by the simulation): the Renewal Engine heals 10 a turn
  and only the Breaker could outpace it (its Perfect resolves the slice twice). GDD 5.2 is
  extended, not replaced: the Ghost Perfect also resolves the slice twice; the Rigger and
  Botnet Perfects also resolve it again at half (Botnet on any slice). Hook effects fire
  once per resolution (the existing Breaker Mk2 rule), so a retriggered Botnet Deploy
  plants its Parasite twice and a Rigger Perfect refunds twice.
- **Wheels are interleaved** so neighbouring slices differ and a one-tick miss does not
  land on the same slice type. Values are placeholders tuned by simulation:
  Ghost Atk 14, Def 6, Atk 14, Evade, Def 6, Miss; Rigger Atk 16, Def 6, Atk 14,
  Shield 5, Def 6, Miss; Botnet Atk 16, Deploy, Atk 16, Deploy, Def 8, Miss.
- **Rank 1 rings**: Ghost Pierce / Echo / blank; Rigger Accelerator / x2 / Echo; Botnet
  Echo / Corrupt / x2. Rank 3 swap options are the remaining segments. The Anchor moved out
  of the Ghost's default ring into its options.
- **Exclusive cards** (two each): Ghost Step, Blind Spot; Torque Wrench, Hot Swap; Spawn
  Drone, Parasite Pulse. **Mk2 cores** at Rank 2 for every class. Barks for every class.
- **Alternatives** (GDD 3.4, "same deck + different core"): `ClassData.alternative_of`;
  `pool_class_id()` makes an alternative draw its base class's exclusive cards and speak
  its barks.
  - *Wrecker* (Breaker): no spin bonus; Perfect resolves again at 1.5x.
  - *Phantom* (Ghost): a free nudge at each turn start; Perfect evades and resolves twice.
  - *Overclocker* (Rigger): +2 max RAM; Perfect gains 2 RAM and resolves again at half.
  - *Hivemind* (Botnet): up to 5 drones that do not persist; Perfect docks a drone and
    resolves again at half.
- **Balance** (`tools/simulate_campaign.gd -- 8 0 class=<id>`, ICE 0, greedy bot):

  | Class | Won | Mean runs | Deaths |
  |---|---|---|---|
  | Breaker | 8/8 | 25.9 | 4.9 |
  | Wrecker | 8/8 | 25.8 | 5.3 |
  | Ghost | 7/8 | 25.5 | 4.4 |
  | Phantom | 7/8 | 23.5 | 2.9 |
  | Rigger | 8/8 | 15.4 | 1.8 |
  | Overclocker | same as Rigger (see below) | | |
  | Botnet | 8/8 | 19.1 | 3.0 |
  | Hivemind | 8/8 | 24.0 | 3.8 |

  The bot never spends free nudges or RAM above what its hand costs, so the Rigger and
  the Overclocker play identically in simulation (every seed matched). Their difference
  (free nudges vs banked RAM) only shows with a human. Single slice values swing the
  results a lot (Rigger Atk 14/14 took 36 runs, 16/16 takes 15), so 8 seeds is a coarse
  tool.

- Dev shortcuts: `--demo-classes` (HQ roster with every class) and `--demo-class=<id>`
  (netrun) bypass Profile unlocks in the demo save slot only.
- The simulator logs which enemy a stuck fight was against.

### 2026-09-24 — Vertical-slice fixes, batch 5: gap analysis pass 2 and the balance simulation
- **Rank gating uses the operative's own class** (V1): `RunManager.launch_error` passes the
  operative's ClassData; `CampaignRules.launch_error` refuses a mismatched class instead of
  silently gating with the wrong Rank table.
- **Grid map clicks select a Site** (V2): the Site's row (status and every action) is
  listed first under "SELECTED >" and the Site gets a cell_acid ring on the map.
- **Netrun panels are zined** (V3): rewards and Modem stock are zine stickers (cards show
  RAM cost, stock shows the Cycle price in the cost circle, Firmware/Daemon offers show
  none), street/corporate events sit on a ZinePanel, DISPATCH events on a clean dark strip
  (never zined), the run end is a stamp plus a torn note.
- **Balance simulation** (V4): `CombatBot` plays greedily from the End Turn preview (the
  information a player has) and never plays random-outcome cards; `CampaignSimulator`
  plays whole campaigns with fixed policies; `tools/simulate_campaign.gd -- <seeds> <ice>
  [verbose]` prints pacing. A campaign takes 3-25 s. The first runs found four real
  problems, fixed as below; the numbers after the fixes (8 seeds each):

  | | GDD 11.8 | ICE 0 | ICE 5 |
  |---|---|---|---|
  | bot wins | — | 8/8 | 6/8 |
  | runs | ≈ 24 (fast 8) | 25.9 (fastest 9) | 21.0 |
  | raids | ≈ 7 (fast 3) | 5.3 | 6.1 |
  | Heat peak | 85-90 at ICE 5 | 78 | 84 |
  | hours | 6 h 35 m | 6.9 | 5.8 |

- **Home server patch** (found by the sim: home damage was permanent while Schematics
  piled up): HQ "Patch home" restores integrity at `home_repair_cost_per_point` (1)
  Schematics per point; partial patches buy what the Schematics allow. GDD 3.3 annotated.
- **Retaliation raids narrowed** (found by the sim: 8 raids in 8 runs): only Exploit
  extraction at Heat ≥ `retaliation_min_heat` (50) provokes one; Heat objectives never do
  (they are sinks). Supersedes the batch 2a rule. GDD 4.4 annotated.
- **Patrol runs** (found by the sim: a soft-lock when every Site is used up and no
  operative has Rank 3): any cleared or claimed Site except home and the boss can be run
  again as a full netrun with normal loot, Heat and Rank but no objective; completion leaves
  the Grid unchanged (node passives still apply). Launch kind "patrol"; the Grid lists them.
- **Enemy damage scales separately from HP** (found by the sim: every Rank 3 Breaker died to
  the T4 Renewal Engine, whose Crit at 1.6^3 hit for 98 against 60 HP): HP keeps
  `enemy_scale_per_tier` 1.6; slice outputs use `enemy_damage_scale_per_tier`, tuned to
  **1.2** by simulation (1.6: 2/8 wins and 41 runs; 1.35: 3/8; 1.2: 8/8 at 26 runs). The
  designer's ruling stands: both scales hit normal enemies, mini-bosses and the boss.
  `CombatantState.hp_scale` lets satellites inherit the host's HP scale. GDD 11.6 annotated.
- **The bot skips Burner Firmware** (Heat per trigger); a player weighs that cost too.
- **M5 "Vertical completion"** is recorded in MILESTONES.md with its acceptance list.
- **Schema changes**: `CampaignConfigData.home_repair_cost_per_point / retaliation_min_heat /
  enemy_damage_scale_per_tier`, `CombatantState.hp_scale`. Smoke test batch 5 extended.

### 2026-09-24 — Vertical-slice fixes, batch 4: menus, platform and onboarding (GAP_ANALYSIS §2.5)
- **Title scene** (`scenes/menu/title_scene.tscn`) is the main scene: Continue (the most
  recently saved numbered slot), Campaigns (three slots with corporation / Heat / ICE /
  runs / state, New / Load / Delete with a confirm), Tutorial, Codex, Stats &
  achievements (profile numbers, achievement list, the last 20 runs), Options, Quit
  (confirm). Saves carry `saved_at`; `SaveService.list_campaign_slots()` scans the save
  directory; test and demo slots are never offered.
- **Pause menu** (`PauseMenu`) replaces the bare accessibility popup on Esc in every
  scene: Resume, Options (the full `SettingsPanel` inline), Codex, Save & quit to title,
  Quit to desktop (confirm). The scene variable keeps its `_settings_panel` name so the
  keyboard test still checks it toggles.
- **Options** in five sections: Accessibility (unchanged), Display (windowed /
  fullscreen / borderless, resolution presets, v-sync, fps counter), Audio (master, music,
  SFX), Controls (rebind the twelve combat/menu actions by pressing a key; card keys stay
  1-9; Escape cancels; Reset restores the project defaults; bindings persist in
  `Settings.keybinds` and are applied to the InputMap at start-up), Language (locales
  with a loaded translation). Display changes are no-ops headless.
- **Autosave indicator**: Fx shows a marker "SAVED" that fades whenever SignalBus reports
  a completed save; **fps counter** in cell_acid top-right when enabled.
- **Tutorial** (`TutorialOverlay`): seven zine steps over the first fight (wheel, precision,
  resistance, cards & preview, rewind, End Turn, Heat & banking); steps with a trigger
  advance on the matching engine event (nudge, card, rewind, turn_start), the rest on
  Next; Skip or Finish sets `Settings.tutorial_done`. Starts automatically on a new
  profile's first fight (never headless) and from the title's Tutorial button
  (`RunManager.pending_tutorial` → the combat scene).
- **Achievements** (`Achievements.DEFS`, evaluated in `sync_profile_with_campaign`): First
  Blood, Banked (10 Racks), Breach, Clean Hands, Average Is a Lie (ICE 5), Cold Storage
  (ICE 10), Purge Survivor, The Wall (20 raids), Perfectionist (500 Perfects), Final Final
  (defined, unreachable until REBEL_CELL). The narrator announces new ones through
  Dialogue. `ProfileState.stats` (perfects, racks, cycles, runs per tier) and
  `run_history` (20 entries) feed the stats screen.
- **CI and export**: `.github/workflows/ci.yml` runs import, GUT, the schema smoke test,
  content validation and checks that `assets/text/strings.csv` is current, then exports
  Windows and Linux builds as artifacts (Godot 4.7.2 via setup-godot). `export_presets.cfg`
  (Windows, Linux, macOS; no credentials) is committed, so it left `.gitignore`.
  `application/config/version` is 0.9.0 and the title shows it.
- **Controller support** stays out of the vertical slice (GDD 9.5: PC mouse + keyboard);
  it remains a P2 horizontal item.
- **Performance**: TECH_SPEC's 1080p target still needs a human run; the fps counter is
  the tool for it. The core stays under 1 ms per turn in the automated check.

### 2026-09-24 — Vertical-slice fixes, batch 3: narrative, dialogue, subtitles, codex, text export (GAP_ANALYSIS §2.4)
- **Line database** (`LineSetData` of `VoiceLineData`): lines are keyed by moment
  (`site:<id>`, `raid:<id>`, `threshold:<heat>`, `boss/win/loss`, `run_start/complete/died`,
  `rack`, `bark:<trigger>`, `dj`) and carry a `drift_stage` and `dispatch_clue`. The
  **Dialogue** autoload picks a line deterministically (hash of key + salt, ties by text)
  and never uses global RNG; **DISPATCH drift** (GDD 8.2) is a profile stage: 0 for the
  first two campaigns started, 1 from the third, 2 from the sixth; a higher stage replaces
  the human line and those lines are the clues (impossible timestamps, evenly spaced
  breaths, "the projection allowed for it").
- **Subtitle bar** (GDD 9.6): bottom-centre CanvasLayer; speaker name; DISPATCH and Corpo
  on a dark strip in amber/corporate colour (clean system text, STYLE_GUIDE 3), everyone
  else on paper. Honours `Settings.subtitles`; `line_spoken` fires regardless for voice-over
  later; `history` feeds the codex's "lines heard". Queue of six, timed by text length.
- **Content**: 55 DISPATCH lines (a briefing for all 32 Solace Sites, boss/win/loss with
  drift variants, threshold lines, run lines), 8 Solace Collections raid warnings, 14
  Breaker barks (perfect, miss, hurt, victory, defeat, deploy, jack_in, boss; at most one
  per trigger per turn, never in headless/reduce-effects), 8 pirate-radio DJ lines at HQ
  (two carry stage-1/2 clues). Barks are per class (`LineSetData.class_id`), so each new
  class ships its own set.
- **Six written Solace story paths** replace the placeholders: Recall Notice, Clinical
  Trial, Terms of Service, The Cure, Ghost Patient (every beat a DISPATCH clue; beat II
  triggers the STORY raid; foreshadows `dispatch`) and Hostile Takeover (foreshadows
  `meridian`). Each has a premise, 3 beats in Exploit order, 2 bonus beats and a finale.
- **Corporations 2–4 named** (open question from the gap analysis, my call): **Meridian
  Freight Systems** (autonomous logistics; threats are fleet drones; Exploits: manifests,
  routing keys, fleet firmware), **Halcyon Civic** (municipal surveillance contractor;
  threats are wardens; Exploits: camera keys, warrant authority, the civic ledger) and
  **Orbital Commons** (satellite data commons gone private; threats are uplink hunters;
  Exploits: ephemeris, ground-station keys, the commons charter). Hostile Takeover points
  at Meridian. Horizontal work builds them.
- **Codex** (GDD 8.1): an HQ/start-screen panel built from `Codex.entries()` (slices,
  statuses and precision, cards, Firmware, Daemons, ring segments, enemies, nodes, assets,
  threats, lexicon) plus the last six lines heard.
- **Text externalisation** (GDD 10): `TextDb.key_for(res, field)` gives every content string
  a stable key (`CardData.jolt.description`); `tools/export_text.gd` writes
  `assets/text/strings.csv` (`keys,en`, 389 strings) keeping any locale columns already
  there; Godot's CSV importer produces the `.translation` files; `TextDb.t(res, field)`
  returns the loaded translation or the content text, so untranslated builds never show
  keys. `Settings.language` sets the locale. UI strings go through `TextDb.ui(key,
  fallback)` as they are touched. Voice recording stays out of scope for code (the
  `audio_path` field on lines is the hook).
- **Schema changes**: `VoiceLineData`, `LineSetData` (new), `Settings.language`, the
  `Dialogue` autoload (after Fx).

### 2026-09-24 — Vertical-slice fixes, batch 2b: Solace at size, events, map and raid presentation
- **Solace City Grid is 32 Sites** (GDD 4.1: 30-40), generated by a script and checked in:
  home → ten T1 Sites (all touch home, so the opening offers ten runs); eight T1 open one
  T2 each (Intel, Breach, Virus among them), every T2 opens a T3, every plain T3 reaches
  the Renewal Engine (minimum path stays T1 → T2 → T3 → boss); four Heat objectives
  (Scrub Records −5 off t1_a, Purge Camera Logs −5 off t1_i, Wipe Biometrics −8 at T2 off
  t1_j, Burn the Ledger −8 at T3 off t2_e, so ICE 2 switches off Wipe Biometrics first);
  eleven locked cross-links opened by the Intel Exploit or an Icebreaker. Slice ids
  (`t1_a`, `t2_intel`, `t3_core`, `scrub_records`, `renewal_engine_site`) are unchanged so
  saves and tests carry over. GDD A.6 is now historical.
- **Terminal events: 19** (5 placeholders kept + 14 written): corporate memos (Continuum
  pricing, clause 44, the silent recall), street-merc trades, an auditor on break, the
  dosage cabinet, a honeypot, a Daemon broker and a Burner vendor, the Patient 0000-0000
  ghost record, **a rescue** (Locked Ward: 12 HP or 60 Cycles for a runner of a roster class) and the
  **DISPATCH clue chain** (Early Reply at T1, Escrow Receipt at T2, Voice Note at T3, all
  `dispatch_clue` + `foreshadows = dispatch`). Events honour `min_tier` (the pool filters
  on the run's tier). Original slang only (leash, subbie, bricked, ghosting).
- **Netrun map as a wireframe graph** (`NetrunMapView`): layers left to right, glyph per
  node type, current node cell_pink, reachable nodes cell_acid with a glow, visited nodes
  dimmed, Heat cost labelled; click a reachable node or press 1-9.
- **Raid playout** (`RaidPlayoutPanel`, GDD 7.2/9.3): the precomputed events are grouped
  by step (setup = link freezes/openings), shown at 0.9 s per step with 1×/2×/4× and Skip;
  threat markers move on the `GridMapView` (corporate dots + names), frozen links draw in
  resist_gold. Instant (straight to the summary) when headless or under reduce-effects,
  so the integration tests and the accessibility toggle both skip the wait. HQ and the
  mid-run interlude share the panel.
- **HQ screens**: start panel picks the ICE level (0..cap, with the cumulative ladder text)
  and the home-server variant; HQ sells next-run boosts and Profile unlocks and offers
  Rank 3 segment swaps per operative; the Grid lists every installable node type (locked
  ones disabled), an Upgrade button with its cost, switched-off objectives and ICE.
- Dense grids (> 16 Sites) draw smaller blocks with "T<n> <glyph>" labels.

### 2026-09-24 — Vertical-slice fixes, batch 2a: netrun and campaign rules (GAP_ANALYSIS §2.2-2.3)
- **Every remaining `RuleModifierType` is applied**: `HEAT_GAIN_PCT` scales positive Heat
  deltas and `HEAT_SINK_PCT` negative ones inside `HeatRules.add_heat` (a non-zero delta
  never rounds to zero); `PURGE_THRESHOLD` (ICE 17, value 90) makes the PURGE threshold
  fire at 90 (recorded as 100 in `thresholds_fired`); `HEAT_OBJECTIVE_SITES` (ICE 2, −1)
  switches off that many Heat-objective Sites at campaign start, the last by id
  (`CampaignState.disabled_objectives`, read through `CampaignRules.site_objective`);
  `DEATH_HEAT` and `EXPLOIT_HEAT` add to the base amounts before gain scaling;
  `CYCLE_PRICE_PCT` scales every Modem price including removals and overwrites;
  `REPAIR_COST_PCT` scales repairs; `SEIZED_RAID_STRENGTH_PCT` adds to raid strength when
  any entry Site is Seized; `RAID_EXTRA_WAVE` repeats the raid's last wave 5 steps later.
  Modifiers stack multiplicatively with ICE 1's gain (a death at ICE 8 is (10 + tier + 5)
  × 1.1), which is how a cumulative ladder should feel.
- **Node types complete** (GDD 3.2): Compiler Rack (a run launched next to an active one
  starts in the REWARD phase with one 1-of-3 card offer per adjacent Rack), Vault Terminal
  (+3 Schematics per completed run via `passive_effects`, +2 more next to a Firewall Relay
  via `adjacency_bonuses`, raid_priority 2, building it queues the NODE_BUILT raid) and
  Proxy Relay (−1 Heat per completed run; counts as a Relay for reach). Passives and
  adjacency bonuses with trigger ON_NETRUN_COMPLETE are evaluated in
  `CampaignRules.on_run_completed` for active nodes in id order; Disabled nodes give
  nothing. The three new nodes are **Profile unlocks** (30 Schematics each,
  `content/unlocks/`); `claim_error` refuses a locked node when a profile is passed.
- **Node upgrades** (GDD 11.4): `upgrade_node` costs `node_upgrade_costs[level]` (30, 60);
  each level adds `node_upgrade_integrity_pct` (50%) of the base integrity and
  `node_upgrade_asset_slots` (1) slots (`GridState` site `upgrade_level`). Home is not
  upgradable this way (variants cover it).
- **Home-server variants** (GDD 3.1): internal nodes fold into the home server's capacity
  (integrity, asset slots, built-in defenses in `GridState.home_asset_slots /
  home_built_in`) rather than becoming Grid sites; the Bunker variant (40 + 30 integrity,
  1 + 2 slots, built-in turret) is a 40-Schematic Profile unlock. `RunManager.new_campaign`
  takes the ICE level and the variant.
- **Netrun boosts** (GDD 11.4): `NetrunBoostData` (cycles, run-only cards, max RAM bonus)
  listed in `config.netrun_boosts`; bought at HQ into `CampaignState.pending_boosts`, all
  consumed by the next run (`RunState.temp_cards` leave the deck on completion). Warm
  Cache 10 (+40 Cycles), Overclocked Deck 15 (two Jolts), Field Kit 20 (+2 max RAM).
- **Routers drop common Firmware** with `router_firmware_chance` (0.35), 1-of-2 from
  Firmware of rarity COMMON; elites keep 1-of-2 of any rarity.
- **Raid triggers** (GDD 4.4): RETALIATION raids follow every Exploit and Heat-objective
  run and enter from the Site just cleared; STORY raids fire from beats marked
  `StoryBeatData.triggers_raid` (Ghost Patient II); NODE_BUILT raids from nodes with
  `triggers_raid` (Vault Terminal), falling back to the claim raid when a corporation has
  no such template. Solace gained three raid templates and two threats: **Icebreaker**
  (`alters_edges`: opens the first locked link, by id, touching its entry; the route
  stays open) and **Lockdown Unit** (`freezes_edges`: freezes the link between home and
  the neighbour holding the most deployed assets for that raid only; nothing routes or
  shoots across a frozen link). Both resolve in setup so the projection shows them.
- **Stationed operatives** return unharmed from Disabled nodes too (cascade included).
- **Rank counts full netruns only**: Reclaim runs (one fight) no longer raise Rank; the
  breach ends the campaign. `runs_completed` still counts them.
- **ICE progression** (GDD 3.4): `ProfileState.ice_cap_for` = max(3, best on that
  corporation + 3, global best − `new_corp_ice_offset`), capped at 20. A fresh profile
  chooses ICE 0–3.
- **Schema changes**: `NetrunBoostData` (new), `CampaignConfigData.netrun_boosts /
  node_upgrade_integrity_pct / node_upgrade_asset_slots / router_firmware_chance /
  router_firmware_choices`, `StoryBeatData.triggers_raid`, `GridState.home_asset_slots /
  home_built_in / frozen_links / upgrade_level`, `CampaignState.pending_boosts /
  disabled_objectives / home_variant_id`, `RunState.temp_cards`. Smoke test batch 5.

### 2026-09-24 — Vertical-slice fixes, batch 1: combat rules (GAP_ANALYSIS §2.1)
Designer instruction: "make calls on every decision". Every call below is logged here
and annotated in the GDD where it changes a rule.
- **ICE/Heat combat modifiers are applied through `NetrunSession.rule_overrides()`**:
  `ENEMY_RESISTANCE` adds passive resistance to every non-satellite enemy (satellites are
  nudged individually and stay at 0); `BOSS_STRENGTH_PCT` multiplies HP and output of the
  final boss **and mini-bosses** (the designer's "up the boss numbers"); `BOSS_EXTRA_POINTER`
  adds pointers to the final boss only, evenly spaced (offsets 15, 10, 20, 5, 25 from
  pointer 0, first free wins) and survives phase changes via the trim/add rules;
  `NO_FIRST_TURN_FREE_NUDGE` zeroes the free nudge on turn 1 only; `STARTING_BUG_CARD`
  puts N **Bug** cards (0 RAM, drains 1 RAM, exhaust, `CardData.offered = false` so it is
  never a reward or Modem stock) into the working deck at run start — a Modem removal
  is the counterplay, and the roster copy only inherits them on completion.
- **HeatGatedEffectData is live**: an enemy's `heat_effects` join its listeners while the
  Heat at combat start (`CombatState.campaign_heat`) is at or above `min_heat`. Content:
  Compliance Officer at Heat 50+ drains 1 RAM per attack ("Audit"); Account Manager at
  Heat 75+ heals 5 per turn ("Retainer").
- **Satellite spawns**: `ON_TURN_START` spawns count every start of turn (turn 1
  included), fire every `every_n`, and only while fewer than `max_active` satellites of
  that template are alive on the host.
- **MIGRATE is telegraphed**: entering a MIGRATE phase stores the layout in
  `WheelState.pending_pointer_ticks` (event `boss_migrate_telegraph`); the pointers move at
  that wheel's next start of turn (event `boss_migrate`). The view draws the pending
  pointers dashed in cell_acid with a "next" tag and flickers the current ones. Account
  Manager gained a 25% MIGRATE phase (pointers 5 and 20).
- **`BossPhaseData.wheel_override`** swaps slices, Firmware, statuses (reset) and passive
  resistance; rotation, pointers and pending migrations are kept; the override's hub
  applies unless `hub_override` is set. The Renewal Engine's ORBIT phase now swaps its
  second Atk 14 for a Crit 24.
- **Player drones (GDD 5.2)** live in `CombatState.drones` as satellites with
  `is_player = true`, host `player`. A DEPLOY slice docks the Hub's `drone` template
  (new `HubCoreData.drone`) on the Deploy slice itself or the next free slice clockwise,
  up to `max_drones`; `DEPLOY_DRONE` effects may pick the slice (`slice_pick`). A drone
  resolves only in a turn where the slice it docks on resolves (any player pointer), at
  full output, against the player's target; enemy attacks aimed at a guarded slice hit
  the drone (same bodyguard rule as enemy satellites). Drones respin with the wheel, do
  not get Kernel Sync or Daemon listeners, and die like satellites (deaths of combatants
  spawned mid-resolve are reported the same turn). Drones persisting between combats
  (Botnet passive) is left to the Botnet class work.
- **Rule-breaking Daemons**: Linked Bus echoes nudge *actions* (not nudge cards) on
  enemy wheels to your wheel, free, ignoring resistance; Stolen Intent fires automatically
  once per combat when your first pointer would resolve Miss and the target's first
  pointer would not, swapping the two slices (own tiers kept) through the new
  `ON_RESOLVE` trigger that hands handlers the collected resolutions; Twin Pointer adds a
  pointer 15 ticks from yours at combat start (`ON_COMBAT_START` Daemon hooks now run in
  `begin_combat`) and halves max RAM rounding up (`CombatState.max_ram`, 12 → 6); Botnet
  Seed docks a 1-HP `seed_drone` on the Perfect slice, max 2 seed drones alive.
- **Ring segments** Corrupt (ON_SLICE_TRIGGER → CORRUPTED on the target's slice under the
  matching pointer, clamped to its last pointer), Anchor (ON_PERFECT → FREEZE own wheel),
  Accelerator (ON_SLICE_TRIGGER → `DOUBLE_NUDGE_CARDS`: nudge cards resolve twice next
  turn, `CombatState.double_nudge_cards[_next]`), Echo (RETRIGGER ×0.5) are data. **Rank 3
  swap flow**: `RankRewardData.ring_segment_options` (Breaker: all four),
  `OperativeState.ring_segment_ids`, `CampaignRules.swap_ring_segment()` (free, any time
  between runs, empty id restores the default), passed to combat as the
  `ring_segment_ids` override.
- **RAM Respin action** (GDD 2.5 lists Respin as a card, 11.3 prices it at 4 RAM; the card
  pool has none): `CombatAction.RESPIN` respins your own wheel for `respin_ram_cost`, is a
  random event (checkpoint) and previews exactly. Key X.
- **Combat UI**: chosen-slice picker (F cycles, auto = none) and card direction picker (D)
  feed `CombatAction.slot_index` / `direction`; random effects (Respin, random slice picks)
  show **odds** as the slice-type mix of the wheel instead of the roll; right-click
  **inspect** describes the slice, Firmware, status and guard under the cursor (or the
  hub/segments at the centre) via the new `Codex` helper, in the left-column note that
  otherwise lists the installed Daemons; revealed boss phases (Intel) print on the enemy
  wheel; the log strip plays the three passes with a 0.35 s beat between them (instant
  under headless or reduce-effects; the wheels always show the final state at once).
- **Schema changes** (rule 8): `CardData.offered`, `HubCoreData.drone`,
  `RC.Trigger.ON_RESOLVE` (appended), `CombatAction.Type.RESPIN` (appended),
  `WheelState.pending_pointer_ticks`, `CombatState.drones/max_ram/campaign_heat/
  double_nudge_cards[_next]`, `OperativeState.ring_segment_ids`. Smoke test batch 4.
- **Timeline captures** (`docs/timeline/`): the designer asked for screen captures per
  system over time; each batch adds dated frames.

### 2026-09-24 — M4 Look, Feel & Accessibility
- **No approved mockups are in the repo** (STYLE_GUIDE points at a private canvas), so the
  screens follow the style guide's component rules literally: three worlds per screen,
  colour tokens in `Palette`, the three fonts, zine kit elements by name (Polaroid,
  ransom-note Heat, marker RAM tally, torn-paper log strip, SEND IT stamp, card stickers,
  graffiti tag, wanted poster, pirate radio, JACK IN, THE PLAN sidebar). Automated
  layout rules: zine elements never intersect a wheel's disc; player wheel `cell_pink`,
  enemy wheels `corp_*`; each screen shows its world background.
- **Fonts** (Permanent Marker — Apache 2.0, Anton and Share Tech Mono — OFL 1.1) are
  vendored from github.com/google/fonts with their licences in `assets/fonts/`.
- **Effects architecture:** one `Fx` autoload (CanvasLayer) owns the scanline / flicker /
  chromatic overlay (all three are shader uniforms), the Heat distortion pulse, screen
  flashes and the jack-in / jack-out transition. `Settings.reduce_effects` hides the
  overlay, zeroes the distortion, freezes background animation and skips freeze frames and
  stutter shakes. The glow and paper shaders are static and stay on.
- **Flash limiter** is a pure sliding-window class (`FlashLimiter`, 3 per rolling second)
  used by `Fx.flash()` and by the automated event-stream check, which maps the flash-worthy
  combat event types (Perfect retrigger, boss phase, Heat threshold, combat end, Zero Day)
  onto a timeline and asserts no one-second window holds more than three.
- **Without-colour readability:** a distinct glyph per slice type (▲ ✦ ■ ◇ ⬢ ⬡ ✚ ◈ ✕) and
  per status (☠ ⚡ ⌗) plus text tags; the Miss slice has a dashed outline; resistance is
  labelled, not only gold.
- **Keyboard play:** 1–9 play cards, Q/E nudge, W nudge wheel toggle, R ring toggle, T card
  target toggle, Tab target, Space end turn, Z / Ctrl+Z rewind, Esc settings; cards and the
  stamp are focusable.
- **Placeholder audio is generated in code** (`AudioDirector`): ratchet ticks, spins as
  decelerating click runs, flip clack, latch/click/stutter/static precision feedback, and
  4-second loops per music context with a Heat layer for combat. Real assets swap in behind
  the same API.
- **Performance:** fps at 1080p cannot be measured headless; the core budget is enforced
  by test (< 1 ms per resolved turn including state duplication) and every effect is a
  cheap 2D shader or `_draw` call that reduce-effects can disable.

### 2026-09-24 — M3 Campaign & Raids
- **Grid runtime state** (`GridState`) records per Site: status (corporate / cleared /
  claimed / Seized), installed node id, integrity, condition (OK / Disabled), deployed
  assets and the stationed operative; plus home integrity and Intel-opened links. Layout
  stays in `CityGridData`. `NetworkNodeData` gained an `id` so nodes are content ids.
- **Heat thresholds** (`HeatRules`): events fire on upward crossings not yet in
  `thresholds_fired`; the MAJOR/PURGE raid goes to `pending_raids`, MINOR complications to
  `pending_complications` (consumed by the next netrun: shop stock −1, elite +25%).
  Modifiers are read live (`CampaignState.rule_modifier`), so they switch off by
  themselves below the threshold. ICE levels ≤ `ice_level` stack with them.
- **Raids resolve at HQ** (between runs). Threshold raids reached mid-run wait in the
  queue until the operative returns; the "mid-run interlude" of GDD §4.4 is deferred
  (open question). Setup projection and playout are the same pure `RaidResolver.resolve`
  on copies, so projection always equals the result.
- **Raid step rules** (TECH_SPEC §7 filled in): threats spawn wave *k* at step 1 + 5*k*
  at the entry Sites (corporate or Seized Sites adjacent to the territory; the boss Site
  as a last resort). Movement follows shortest paths (ties by Site id) toward the routing
  target: home, the highest-value node (`raid_priority`, then install cost) or the weakest
  node; a Decoy overrides the target. Entering a live claimed node (or home) ends the
  step's advance; Disabled and unclaimed Sites are passed through. A threat camps on its
  target node until it falls. ICE Locks hold each threat once per lock. Assets and
  built-in defenses fire per node in Site-id order (FIRST_IN_PATH = nearest to home,
  ties by content id then threat id). Node damage: 0 → Disabled, `floor(excess ×
  cascade_ratio)` to each adjacent claimed node (no chaining); a threat ending a step on a
  Disabled node Seizes it; a Seized Site loses its node, assets and station; damage at
  home reduces integrity, 0 = campaign lost; a threat that reaches home is done. Step cap
  30 then Seizes every node still occupied. Win = every threat destroyed → RaidData
  reward; otherwise +5 Heat. RAID_STRENGTH_PCT scales threat integrity and damage.
- **Claiming** needs a cleared Site adjacent to home or to a live Relay/Firewall Relay
  ("Relay lets you claim Sites beyond it"), costs the node's install cost, and provokes a
  TERRITORY_CLAIM raid when the Site touches a corporate or Seized Site (GDD §4.4).
- **Node slots** (content): Relay 1 asset slot, Firewall Relay 2 (+ built-in 3-damage
  turret), Safehouse 1 (+1 station slot), home 2. Station bonuses are recorded but not
  yet applied in raids (open question on scaling).
- **Special runs:** the final breach and Reclaim runs are one-node `NetrunSession`s
  (`kind` boss / reclaim) so save/resume and the netrun scene work unchanged. Reclaim pays
  the 10–20 "Combat" Cycles and offers nothing else.
- **Boss phases** (`CombatResolver._check_boss_phases`) enter after deaths each turn;
  MULTIPLY/MIGRATE set the pointer layout, ORBIT sets `pointer_orbit`, phase spawns dock,
  hub overrides swap the Hub. Breach removes pointers in every layout but never below one;
  Virus corrupts two random non-Miss boss slices at the start; Intel only flags
  `reveal_phases` for the HUD.
- **Story:** one path is picked at campaign start from the corporation's weighted list
  using the `events` stream of the campaign seed; each Exploit reveals the next beat; the
  finale is shown on the win. Solace ships five placeholder paths of 3 beats + finale.
- **Profile** (`ProfileState`, `profile.json`): campaigns started/won/lost, runs completed,
  operatives lost, raids won/lost, best ICE overall and per corporation.
- **State dictionaries are JSON-normalised on `to_dict()`** (`RunState`, `CampaignState`)
  so a saved-and-reloaded state hashes identically (ints become floats either way).
- **Breaker Rank 2/3 rewards** exist only for tier gating (T3 / T4); the Rank 2 Hub
  upgrade and Rank 3 segment options are content for later (CONTENT_SLICES.md).
- **Scenes:** the HQ scene is the main scene (start → HQ → City Grid → launch → netrun
  scene → back to HQ; raids from HQ). RunManager owns profile, campaign, corporation and
  run; scene switching can be disabled for tests.

### 2026-09-24 — M2 Netrun Loop
- **Run randomness** comes from the run's own `RngStreams` (pure core class; `RngService`
  now wraps it) seeded from a run seed drawn from the campaign `map` stream: `map` builds
  the map, `combat` picks enemies and seeds each fight, `rewards` rolls Cycles, asset drops,
  offers and shop stock, `events` picks Terminal events. Stream states are saved with the
  run, so a resumed run continues identically.
- **Map generator** follows TECH_SPEC §6 with non-crossing edges built as monotone chains
  (each node 1–2 forward edges; every next-layer node covered; provably reachable both
  ways). New config: `map_modem_layers` (3–5), `map_elite_layers` (3–6),
  `map_elites_per_layer` (1), `map_terminal_ratio` (0.25). Elite Heat (+1) is charged on
  entering the node; Server Rack Heat is charged on *capture* (11.5 says "capture", and
  Scrubber needs to replace it).
- **Cycles per node:** Router 15–25 (`cycles_router_range`), Elite Router and Server Rack
  30–40 (`cycles_elite_range`); "Combat 10–20" is reserved for non-node fights (Reclaim,
  events). Rewards scale ×1.7^(tier−1); enemy HP and slice outputs ×1.6^(tier−1) via
  `CombatantState.output_scale`.
- **Rewards:** every won fight offers 1-of-3 cards from the shared pool plus the class's
  exclusives (no duplicate within an offer; skip allowed); elite Routers add 1-of-2
  Firmware (the player picks the socket; must fit the slice type); Server Racks add 1-of-3
  Daemons not yet owned, bank `rack_schematics_by_tier` and any unbanked assets. Asset drop
  chance 0.4 per fight from the A.5 assets; assets are unbanked until a Rack.
- **Modem stock:** 3 cards, 2 Firmware, 1 Daemon (prices rolled in the §11.2 ranges), card
  removal at 50 (+25 per removal), slice overwrite 100 (150 for the Miss slot). The
  overwrite options are the distinct non-Miss slices already on the operative's wheel
  (open question: a real slice catalogue).
- **Enemy pools** are derived from content, not a CorporationData (arrives with the City
  Grid in M3): EnemyData with `corporation_id == "solace"`, 6-slice wheel, not boss;
  `is_elite` splits normal/elite. Terminal events: `TerminalEventData` with matching or
  empty corporation, weighted pick.
- **Operative state** (`OperativeState`) carries the current wheel layout (slice ids +
  Firmware sockets), deck, Daemons, HP and Rank; a run works on a copy written back to the
  roster only on completion (death: permadeath, the roster entry is marked dead).
- **Daemon hooks.** Data-driven Daemons are plain listeners in TECH_SPEC order after the
  Hub. Rule-breakers use `custom_handler` scripts with
  `handle(context, state, rng) -> Array[Dictionary]`; combat handlers get every trigger with
  `context.trigger`, run-level handlers get ON_SERVER_RACK_CAPTURE / ON_NETRUN_COMPLETE with
  the RunState. Kernel Sync's +1 applies from the *next* attack after the Perfect.
  Zero Day = 3 × the wheel's best Crit output (else best Attack) at the pointer target.
- **Custom card effects** (`EffectType.CUSTOM` + handler): Ring Lock, Momentum, Calibrate,
  Steady Hand, Undock. Per-combat markers live in `CombatState.flags` / `ring_locked` /
  `ram_bonus_next_turn` / `damage_bonus` so they save, preview and replay like everything
  else.
- **Firmware neighbour rules** add derived resolutions before the passes: Mirror copies the
  neighbour on the landed side (both on Perfect) at the landing's tier; Shunt resolves that
  neighbour instead at ×1.5 and does nothing special on Perfect. Positive offset = landed
  clockwise = neighbour slot +1.
- **Billing Daemon** drains RAM through DRAIN_RAM slice effects (`atk_7_drain`,
  `crit_12_drain`); **Recall Unit** orbit is a new `WheelData.pointer_orbit_per_turn` (+2,
  applied from turn 2 on); **Care Swarm** drones dock on random free slots.
- **Save file:** one JSON per campaign slot (`user://saves/campaign_<slot>.json`) holding
  the campaign, the run (with its live combat session, checkpoint and streams) and the
  campaign RNG. Autosave on entering a node, after each combat, after every reward/event/
  shop step and on quit. A combat's `setup` is JSON-normalised on creation so a resumed
  session hashes identically.
- **Scenes:** the netrun scene is the main scene (start screen → map → embedded combat →
  reward/event/shop → summary). The combat scene keeps its standalone picker for M1-style
  testing (`auto_start`).

### 2026-09-24 — M1 Combat Core
- **Designer rulings applied (from the M0 review):** Godot pin moved to **4.7** (GUT
  9.7.1); elite frequency placeholder 25% confirmed; `BOSS_PHASE_EARLY` dropped in favour
  of a new `RuleModifierType.BOSS_STRENGTH_PCT` (boss HP and damage +25% at ICE 9; the
  old enum value stays so stored numbers keep meaning; GDD §11.9 "bosses change pointers
  earlier" is superseded); minor Heat complications alternate shop stock −1 (10/30/60/80)
  and elite frequency +25% (20/40/70/90); RAM cap is **12** as GDD §2.2/§5.2 already state,
  carried by `ClassData.max_ram` (`ram_regen_per_turn` removed from the config so RAM has
  one source of truth).
- **Flip math.** GDD §2.3's code block and TECH_SPEC §5.1 both say
  `tick = (rotation + pointer + 15 if flipped) mod 30`; the prose ("mirrors… slice order
  reverses") would be `pointer + 15 − rotation`. The code block is implemented; the
  discrepancy is logged as an open question.
- **State references content by id.** `WheelState` stores slice / Firmware / Hub / ring
  segment ids and resolves them through a `ContentLookup` handed to the resolver, so the
  core never touches the ContentRegistry autoload and tests can inject in-memory content.
- **One status per slice.** ENCRYPTED absorbs the next status and clears; OVERCLOCKED
  becomes CORRUPTED after its trigger; permanent Firmware statuses (Hardened, Burner) come
  from the Firmware, not the status slot. CORRUPTED self-damage ignores block/shield and is
  applied in the status pass for every corrupted slice that resolved this turn.
- **Simultaneity.** All pointers are collected before any pass; a combatant reduced to 0 HP
  still resolves the rest of the turn; deaths and the outcome apply after the status pass.
  A dead host takes its satellites with it.
- **Pointer rule.** Every attack instance hits once per pointer of the target wheel; the
  bodyguard check uses the target's slice under *that* pointer. Pierce ignores satellites
  and block but not shield (shield is a separate resource; open question).
- **Retrigger.** RETRIGGER effects (Breaker Perfect hook, Echo) are counted before the
  slice resolves; each extra instance repeats the base action and the slice's listeners.
- **Output rounding:** `roundi(base × multipliers)` (Partial 0.5, Overclock 1.5, ring ×2).
- **Breaker "+1 spin on all cards"** is data: a PASSIVE-trigger SPIN effect on the Hub
  Core; the interpreter adds its amount to every SPIN a card performs.
- **Slice selection for slice-level effects** is a new `EffectData.slice_pick`
  (UNDER_POINTER / RANDOM_NON_MISS / CHOSEN). DOSE = RANDOM_NON_MISS, never an
  already-corrupted slice. Convention: a NUDGE effect with `multiplier 0.0` ignores
  resistance (Jam). Fine Tune's ring and direction come from the action.
- **Enemy targeting:** enemies and satellites always attack the operative; the operative's
  pointer attacks and cards aim at `CombatState.target_id` (Tab / target list), which may
  be a satellite.
- **Checkpoints are detected, not declared:** `CombatSession.apply()` compares the RNG
  state before and after; any action that consumed RNG (End Turn respins, DOSE's random
  slice, Respin, a reshuffle on draw) becomes the new checkpoint. Rewind restores the
  checkpoint and replays the rest. Preview clones the RNG, so the preview of a random
  effect is exact in the engine; the scene deliberately shows DOSE as "random non-Miss
  slice" rather than the exact slot (GDD §2.10 says random effects show odds).
- **Respin** adds `2×30 + rand(0..29)` ticks so views can animate direction and distance;
  the inner ring respins independently; a Respin clears `flipped`.
- **Hub Breach** removes the hub's resistance from the pool at once and disables hub
  passives; the breach counter decrements at the next start of turn (one full turn).
- **Combat scene starts the Breaker at Rank 1** (ring installed) so every M1 mechanic is
  visible; the rank-0 path is covered by tests.
- **Breaker slice values** are placeholders (Crit 12 / Atk 6 / Def 5, matching the schema
  smoke test) because GDD §5.2 lists types only.

### 2026-09-24 — M0 Foundation
- **Engine used for verification: Godot 4.7.2** (only 4.6.2 / 4.7.x are installed on the
  dev machine). M0 kept the 4.3 pin; _superseded in M1_: the designer moved the pin to 4.7,
  so `*.uid` sidecars are now committed.
- **GUT 9.4.0** was vendored in M0; _superseded in M1_ by GUT 9.7.1 (the Godot 4.7 tag).
  `.gutconfig.json` enables `include_subdirs` so `-gdir=res://tests` picks up `unit/`,
  `integration/` and the non-test `helpers/`.
- **Fresh clone needs one import** before the `-s` tools work:
  `godot --headless --path . --import` builds the global script-class cache.
- **`-s` tool scripts compile before autoloads exist.** `tools/validate_content.gd`
  preloads `content_registry.gd`, so the registry looks SignalBus up by node path instead
  of naming the singleton. Other autoloads may name singletons directly.
- **ContentRegistry:** ids are collected from every `.tres/.res` under `res://content`
  *and* from resources nested inside them (Hub Cores, cards, slices…). The same instance
  reached twice is fine; two different instances with the same id is a duplicate and fails
  validation. Files are visited in sorted path order (rule 7: no dictionary-order ties).
  `validate()` runs every resource's `validate()` and prefixes problems with class + id.
- **RngService:** stream seed = `hash([campaign_seed, stream_name])` (TECH_SPEC §4). Save
  representation stores seeds and states as decimal strings because JSON round-trips
  integers exactly only up to 2^53 and `RandomNumberGenerator.state` is 64-bit.
- **SaveService skeleton:** every file gets a top-level `"version"`; `migrate()` walks a
  table of `from_version -> Callable` steps. JSON numbers come back as floats, so loaders
  must `int()` what they read; 64-bit values travel as strings (see RngService).
- **CampaignConfigData schema additions** so every GDD §11 number lives in
  `content/config/campaign_config.tres` (rule 5): `exploit_heat`; Cycle reward ranges
  (`cycles_combat_range`, `cycles_elite_range`, `cycles_router_range`); new group
  **Shop** (card/firmware/daemon price ranges, card removal price + increment, slice and
  Miss-slice overwrite prices); new group **Schematic costs** (rookie, node base, node
  upgrade costs, netrun boost range, Heat purchase amount/cost/increment, class unlock);
  Combat `ram_regen_per_turn` and `respin_ram_cost`. Ranges use `Vector2i(min, max)`.
  `validate()` checks min ≤ max and non-empty upgrade costs. Smoke test batch 3 covers it.
- **Heat thresholds in data (GDD §4.3):** MINOR at 10/20/30/40/60/70/80/90, MAJOR at
  25/50/75, PURGE at 100. MAJOR ongoing modifiers: 25 → ELITE_FREQUENCY_PCT, 50 →
  ENEMY_RESISTANCE +1, 75 → RAID_STRENGTH_PCT +25. MINOR one-time complications alternate
  the two examples the GDD gives (shop stock −1 / extra elite). `event_raid` stays null
  until M3 authors RaidData.
- **ICE ladder in data (GDD §11.9):** one change per level, in the order the GDD lists them
  within each band (ICE 1 = Heat gain +10% … ICE 6 = Heat sinks −15%, matching the schema
  README example). Bands 6–10, 11–15 and 16–20 list four changes each, so levels 10, 15 and
  20 carry no modifier and are marked "Reserved" in their description.
- **Input map (GDD §9.5):** actions `nudge_left` (Q), `nudge_right` (E), `cycle_target`
  (Tab), `end_turn` (Space), `rewind` (Z and Ctrl+Z), `inspect` (right mouse). Physical
  keycodes, so layouts other than QWERTY keep the key positions.
- **Display:** 1280×720 viewport, `canvas_items` stretch, `keep` aspect (TECH_SPEC §10).

### 2026-11-15 — Art pass: Takeover fight look is Deface v3 (designer rulings)
Presentation only, with no rule change. Mailbox A-118 / A-119. Spec: `docs/concepts/takeover_board/TAKEOVER_PORT_SPEC.md`.
1. **Card type words stay** (CONTROL, VIRUS, FIRE, BLOCK, DELAY).
2. **The forecast shows on the wedges and in the HUD.**
   - At rest: the outcome marks and a totals line.
   - On hover: the numbered arrows on the wheel and the same steps listed in the HUD.
3. **Layout:** option A, with the wheel centred, the runner side on the left and the corp on the right (build, B-089).
4. **Look:** Deface v3.
   - Programs are deface-shaped vinyl stickers on the glass.
   - Grease pencil does the aim, the target loops and the forecast.
   - A play is peel → slap on the wedge → dissolve into bits → effect.
5. **Grease pencil may carry forecast numbers.** This is an exception to ART_BIBLE 1.2; live values stay engraved or terminal.
6. **A status is a sticker, and its value is in grease pencil.**
7. **Words:** NAME_MAP section E (B-090). Art keeps SEND IT as the commit sticker, over the system word `COMMIT`.

### 2026-11-15 — Art pass: raid in Deface v3 (designer rulings)
Presentation only, with no rule change. Concept set: `docs/concepts/raid_v3/` (NOTES.md).
1. **The raid and the netrun play on the 3D city.** The prototype's 2D grid was for testing and design only. The raid's
   placement cell grid is drawn on the city, faintly visible for the whole raid.
2. **Corp units stay as ART_BIBLE 4.8** (vehicle models and v4 icons, health fill, status ring with pips). Raid unit statuses
   use the ring pips, not ruling 6's sticker + pencil (that stays a fallback).
3. **INCOMING stays the bible's intercepted work order.**
4. **Drag model follows Takeover, not bible 4.8:** the held sticker follows the cursor and leaves a liner outline (bible 4.8
   parked it above its slot). To fold into the bible when the raid look locks.
5. **CREW keeps the full roster, option B** (`docs/concepts/raid_v3/crew_options/crew_B.png`): a placed operative's sticker
   stays in full colour with its cell and a tick in pencil under it; on the city the operative is its R3 class beacon.
6. **Low-text UI: direction C, happy medium** (`docs/concepts/raid_v3/low_text/`). Pictograms and numbers for everything live;
   the work order is the one corp document with text, folded to a corner and unfolded on hover. Remaining text is at least
   16 px cap height. Item 3 still holds: the work order is the corp document that keeps INCOMING.

### 2026-11-15 — Art pass: Campaign B netrun street shape and node words (designer + build B-098)
Presentation only, with no rule change. Plates: `docs/concepts/netrun_cel/street_b/`.
1. **The street is drawn as the web the generator makes** (designer: "Keep the web"): rooms on 4 floors, forks and
   rejoins, with no persistent lanes. A two-room fork is a lane pair only where the data makes one.
2. **The six node words on screen** (build B-098): ROUTER, ELITE ROUTER, TERMINAL, MAINFRAME, SERVER RACK and BLOCK
   SERVER. "Cache" is stale.
3. **Depth:** 8 layers for a site street and 10 for the HQ street. The zoom window is to be re-checked for both.
4. **Pick B highlight: B, next room only** (designer, 2026-11-15; `street_branch_B_next.png`). Pick B sits on the hovered
   next room; the rest of the lane shows as plain "ahead". Variant A (band to the rejoin) was not taken.

### 2026-11-15 — Art call: route DECISION camera fits its options; zoom window for 8 / 10 layers (B-099, B-098 item 6)
View only; art's own calls, for the designer's morning review.
1. **The street route DECISION camera dollies back until every offered room's sticker is in the usable area** (art
   branch `art/chain-click-fix`). Before, the pose used a fixed distance. On the chain's city, a run's rooms spread wider
   and two stickers fell under the 300 px ROUTE window at 1280 x 720, so test_v1h_bugs B2 failed.
   - The usable area's left margin never drops below `frame.left_min_px` 320, because the ROUTE window keeps its px
     width at any height.
   - The dolly steps are `frame.fit_step` 1.05, up to `frame.fit_max` 1.8 times the distance, in `street_route.tres`.
2. **Zoom window:** the street camera shows 1920 / 38 = 50.5 BU (8.4 lots, ~101 m) of frontage. At most 3.5 layers fit
   inside the 8% edge margins when the layer pitch is 2 lots or less.
   - At that pitch an 8-layer street is 16 lots and a 10-layer street is 20 lots. The staged target segment
     (`CityZoomTarget.half_len_lots` 6, so 12 lots) must grow with depth when S8 puts the Campaign B street on the city.
   - Up to 4 rooms per layer gives as many as 14 rooms in frame, against ZOOM_RULES' "at most 6". The proposal: dim every
     room that is not an option or the current room, and count only those toward the 6. That waits for S8.

## Open questions for the designer

- **Motion starting values (Animation pass ANIM-1, 2026-09-27):** the 105 entries in
  `content/config/ui_motion.tres` are guesses inside the handoff's ranges. None has been
  reviewed as a frame strip yet. Guesses that matter most: `wheel_spin` 0.45 s per half
  turn with BACK overshoot, `card_play` 0.3 s, `resolve_pass` 0.35 s between passes and
  `number_float` 28 px over 0.6 s. Each will be offered as snappy / heavy / bouncy
  variants when its slice is built.
- **Motion speed and ambience (Animation pass ANIM-1):** answered in ANIM-5 (decided by
  the implementer, as the designer asked): no. The city backdrop keeps its own clock at
  1x / 2x / 4x (sped-up beacons would strobe); the raid layer and the map's route dashes
  run at the chosen speed. See "Animation pass — ANIM-5".
- ~~**Drag and drop, HQ side (Animation pass ANIM-4, 2026-09-27):**~~ resolved: see "Designer rulings on the open questions" (items 5-7). Original note: decided by the
  implementer, confirm in playtest. (1) The pad and keyboard pick-up button is X / Space
  (the `end_turn` action, free on the HQ, the Grid and the raid setup), so A keeps every
  button's meaning; items that only move (crew and swap chips) also pick up with A. (2)
  Recall is a drop on CORE (the Cell's home) on the HQ's CITY GRID monitor. (3) The HQ drags only what HQ rules can
  move; card, Firmware, Daemon and slice moves live in the Modem and loot (ANIM-4b). See
  "Animation pass — ANIM-4".

- **The Grid at text scale 1.6 (H23 city, 2026-09-27):** with the side column and the map key along the map's foot (about 280
  px tall at 1.6), the Grid map is framed small enough that every node shows, and only the
  labels that fit are drawn (the rest keep tooltips); in the densest cluster (ten T1 Sites
  side by side) some icons touch, as the overlay stacks at most ICON_STACK_MAX (4) deep.
  Alternatives: a key that folds to
  its title (open on hover or a button), or a narrower column at big text (the steps as
  icon-only buttons). Which do you prefer? LABEL_REACH (110 px) is a guess too.

- **Subtitles over the stat tags; toasts (H20, 2026-09-26):** outside combat the subtitle
  bar now sits in the top band over the screen title and the stat tags (the only strip
  with no control on any screen), so the tags are hidden while a line is up. Refusals,
  saves and unlocks show as a toast at the foot of the screen for 3.5 s (it lets clicks
  through but can sit over a bottom control for that time). Alternatives: a reserved band
  under the HUD on every screen (costs ~50 px of the screens), or refusals shown on the
  control itself (disabled with the reason in its tooltip). Which do you prefer?

- **Deck / spinner viewers (2026-09-25):** added as look-and-pick views (DeckView,
  SpinnerView), used by the Modem and the HQ crew cards. The GDD has no card upgrades and
  no player rearranging of a wheel, so the viewers show card details and, for slices, the
  stronger same-type slices in the Modem catalogue. Needed from design: do cards upgrade
  (how, where, what changes)? When may a player rearrange slices (HQ only? cost?)?

- **Daily run modifiers (2026-09-25):** the start screen now has a TODAY'S RUN panel with
  room for the day's modifiers (`hq_scene.daily_modifiers`). Today the daily run fixes
  only the seed, so the list reads "none today". What should a day change: a forced
  corporation, ICE rules, a starting-deck or wheel twist, a boost? Needs a config table.

- **Pacing after H15/H16.** With Daemons firing once per landing the bot's Breaker needs
  about 43 runs at ICE 5 (4/8 won), 48 after H17 (3/8), 49 after H18 (2/8), against the GDD 11.8 average of 24. Should enemies
  come down, or Daemons / rewards go up, now that the multi-fire bugs are gone?
- **Rigger at ICE 0 (H15).** With Daemons firing once per Perfect the bot's Rigger wins
  5/8 at ICE 0 in about 36 runs (other classes 6-8/8). Should the Rigger's hub or deck
  get a buff, or is ICE 0 meant to be this hard for it?
- **Final Rack Daemon (H12).** The final Rack offers a card, not a Daemon (a Daemon at
  both Racks made campaigns about three times faster). Should the final Rack get something
  else, such as a rare Daemon on T4 only or an extra Schematics payout? ICE 0 now runs about
  31 runs: is that too long for the entry level?
_(Claude Code: add questions here instead of guessing on design.)_

### From M11, REBEL_CELL (2026-09-24) — decided by the implementer, confirm in playtest
- **REBEL_CELL is hard** (Breaker bot 4/8 at ICE 5, 1/8 at ICE 10). It opens only after
  ICE 10 everywhere, so a human arrives experienced; raise or lower the Mirror factor
  (`config.mirror_output_factor`) after playtests.
- **Custom-handler Daemons** (Kernel Sync, Zero Day...) are not mirrored: their code runs
  on the player's side only.
- **Music** (resolved in H1): each corporation now selects its own contexts.

### From M9, Halcyon Civic (2026-09-24) — decided by the implementer, confirm in playtest
- **Ghost is strongest against the new corporations** (about 10 runs vs 20 for the others);
  Pierce / x2 / Echo plus a full retrigger. Revisit in the horizontal analysis.
- **Halcyon unlock** 140 Schematics (Meridian 120).

### From M8, corporations (2026-09-24) — decided by the implementer, confirm in playtest
- **Meridian vs Solace difficulty**: the bot finds Meridian's ICE 0 about as hard as
  Solace's; as the second corporation it could be harder. The ICE ladder already starts a
  new corporation at (best - 5), which may be enough.
- **Meridian unlock price** 120 Schematics, or should it unlock by beating Solace?
- **Boss stalls**: the bot still reaches the turn cap against The Manifest (Hub Breach and
  Pierce are the counters; the bot does not time them). A soft enrage is an option.
- **Music**: Meridian has no raid music context of its own yet (Solace has solace_raid).

### From M7, pools and Solace depth (2026-09-24) — decided by the implementer, confirm in playtest
- **Solace's key counter is anti-corruption** (Cleanse, Encrypt, Sanitize, Hot Patch). In a
  60-card pool it is offered less often; consider a guaranteed Cleanse-type card in the
  first Modem of a Solace campaign if human players struggle with the boss.
- **Boss stalls**: lower-damage builds still reach the 60-turn cap against the Renewal
  Engine now and then (the bot rarely times Hub Breach). A human can respin or breach; a
  hard turn limit or an enrage is an option if playtests show stalls.
- **Enemy numbers raised** (elites +25% HP, boss 360 HP, damage 1.3 per tier) because the
  smarter bot won too quickly. GDD A.3 still shows the original values with an annotation.

### From M6, the class roster (2026-09-24) — decided by the implementer, confirm in playtest
- **Perfect hooks now carry burst for every class** (Ghost resolves twice; Rigger and
  Botnet again at half). GDD 5.2 listed only the utility part of those hooks. Without the
  burst no class but the Breaker beat the Renewal Engine.
- **Rigger is the fastest class in simulation** (15 runs vs about 25). Trim its Atk 16
  slices if human play agrees.
- **Hook effects repeat per resolution** (inherited from Breaker Mk2): a Rigger Perfect
  refunds RAM twice, a Botnet Perfect Deploy plants two Parasites.
- **Alternatives cost 60** and need no base-class unlock.
- **Freeze cooldown**: a wheel cannot be frozen on consecutive turns.

### From the vertical-completion loop (2026-09-24) — decided by the implementer, confirm in playtest
- **Enemy damage per tier 1.2 instead of 1.6** (HP stays 1.6). Chosen by simulation so a
  greedy bot wins every ICE 0 campaign in about 26 runs; a human with rewind should do
  better. Raise it if playtests find T3/T4 too soft.
- **Patrol runs** exist to prevent a soft-lock; they also let cautious players farm Rank at
  a Heat cost. Cap patrols per campaign if that feels cheap.
- **Late-campaign Schematics surplus**: the bot ends campaigns with 300-700 unspent. Class
  unlocks and more node/boost content (horizontal) are the planned sinks.

### From M1 (2026-09-24) — resolved by the designer on 2026-09-24
- **Flip** is a true mirror, implemented as a rearrangement: slot i's slice (with its
  status and Firmware) moves to slot −i mod n on both rings, docked satellites move with
  their slice, and the rotation is remapped (`r' = −r − 15`) so the tick under the top
  pointer becomes `15 − t` as GDD §2.3 states. Orientation stays clockwise, so nudges and
  spins need no special case; flipping twice restores the wheel. The `flipped` flag is gone
  from WheelState and the GDD code block no longer carries a `+15` term.
- **Breaker slice numbers** Crit 12 / Atk 6 / Def 5 confirmed.
- **Pierce ignores block and shield, not satellites** (GDD §2.7 and §6.4 updated). The
  bodyguard rule applies to piercing hits; the drone takes them.
- **Corrupted self-damage** straight to HP confirmed.
- **DOSE preview** stays hidden from the player (the engine still predicts it exactly).

### From M3 (2026-09-24) — resolved by the designer on 2026-09-24
- **Tier scaling hits everything**, including the final boss (T4 ×4.1) and the new
  **mini-bosses**: every netrun's final Server Rack is guarded by a corporation mini-boss
  (`EnemyData.is_mini_boss`, may have phases). Solace: *Account Manager* (120 HP, Atk 10,
  Def 8, Crit 16, Dose, Shield 5, Miss; resistance 1; at 50% multiplies to two pointers).
  Playtest risk noted: a T4 Renewal Engine Crit is 98 damage against 60 HP operatives.
- **Mid-run raid interludes** are in: whenever a run would return to the map with a raid
  queued, `RunState.Phase.RAID` opens the setup inside the netrun scene (projection, the
  run's own assets and the Armory both deployable, playout). Losing the home server there
  ends the run as ABORTED. Runs that launch with a raid already queued fight it first.
- **Station bonus scaling** (made up): the class `station_bonus` is a DEAL_DAMAGE effect
  whose `multiplier` is the asset damage factor (Breaker 1.5); Rank scales the bonus part
  by `RankRewardData.station_bonus_multiplier` = 1.25 / 1.5 / 2.0 at Ranks 1 / 2 / 3, so a
  Rank 3 Breaker doubles asset damage. It applies to the stationed node and to adjacent
  Firewall Relays.
- **Raid movement details** confirmed as a starting point.
- **Breaker Core Mk2** (Rank 2 Hub upgrade, made up): +2 spin on all cards; Perfect
  resolves the slice twice and refunds 1 RAM per resolution. Operatives fight with the
  highest hub upgrade their Rank has earned (`OperativeState.hub_id`).

### From M2 (2026-09-24) — resolved by the designer on 2026-09-24
- **Shop slice catalogue:** `CampaignConfigData.shop_slices` (Atk 6/8, Crit 12, Def 5/8,
  Shield 5, Evade) with `shop_slice_choices = 3` per Modem; new slices go in the catalogue
  rather than repeating the wheel. Tracked as a horizontal slice in
  `docs/CONTENT_SLICES.md` (new running list: vertical first, horizontal later).
- **Cycles ranges:** implementer's call stands (Router nodes 15–25, elites/Racks 30–40,
  10–20 reserved for non-node fights). Revisit in human playtest.
- **Elite frequency:** node combat type is always known before entering. ELITE_FREQUENCY_PCT
  adds a fraction of an elite per band layer at map generation; when the fraction reaches a
  whole node, one more Router in that layer is flipped to elite (never in place, never after
  the map is shown; each layer keeps a non-elite route). Elite Terminals are a horizontal
  backlog item.
- **Rescued operatives** become a free fresh rookie in the roster (as implemented).

### From M0 (2026-09-24) — resolved by the designer on 2026-09-24
- Godot version → 4.7 pin, GUT 9.7.1. "More elites" → 25% confirmed. ICE 9 → boss
  strength (+25% HP/damage) instead of BOSS_PHASE_EARLY. Minor Heat complications →
  alternate shop stock −1 / elite +25% (implementer's call). RAM cap → 12 (GDD §2.2).
- Still open: **ICE levels 10, 15 and 20** have no listed change; `REPAIR_COST_PCT = 25`
  (ICE 13) and `SEIZED_RAID_STRENGTH_PCT = 25` (ICE 14) are placeholders ("when in doubt,
  up elite and boss numbers" applied); MAJOR-threshold RaidData arrives in M3.

## 2026-11-25 Designer rulings (art-pass A-225)
- S9e city look (beacon_share 0.34, corp tint 0.10..0.45) accepted as is; ship it.
- ART-NB1 notebook look: the graffiti title letters come from one free OFL font (Sedgwick Ave Display), with fill, outline and drips made in Godot. Own glyph drawing was the rejected option.

## 2026-11-26 Designer ruling: ART-NB1 first pass
- On the NB1 sheet (reference | current | new art): "Yes, fix them" before it goes to build: the slot cover rendering white, the sparse cover (needs a dense tag wall like the references), and chip names cut off. Slice NB1b.
- Same day, on the graffiti titles: "the current drip effect isn't reading right. Need to be thinner, more of them and match the outline color." "The graffiti art on the white title boxes need a darker black outline." "The graffiti art font needs more complex shapes and form, yours looks like comic sans font enlargened." Added to NB1b as .5 (drips), .6 (black outline), .7 (wildstyle form built in Godot on the Sedgwick base: extrusion, tilt/overlap, highlights, flourishes).
- On the NB1b sheet: "One more round" (NB1c): covers become a graffiti tag wall with icon stickers as a minority accent, ROSTER and ARCHIVE covers clearly different, drips read as running paint (tapered, beaded, varied), the title node gets the same form, and an in-place capture with build's patches applied temporarily.
- On the NB1c sheet: "One more round" (NB1d): more drips (about 1.5-2 per letter), cover titles fill the label box, cover wall fills edge to edge with no bare black.

## 2026-11-26 Designer ruling: NB1d ruling (fifth notebook round, NB1e)
- Verbatim: "One more round. Make the drip beads smaller, we want drips to clump in groups of varying length and more, Get rid of the stars ont he ROSTER and ARCHIVE, we want the book cover to be a mix of graffiti words like the title, stickers, colored letters like you have, AND painted art like faces, skulls, gears, chips, lightning bolts, and other hacking and cyberpunk images. We want the title box to be higher on the notebook. I want the black binding to be untouched and a little wider on the left side. I don't want the cover to be quite as busy as you have in your last round. Refer to the reference for clutter amount. Lastly, and most importantly, I want the entire look to be procedurally generatable by the code base."
- Reading of "faces": the standing no-people rule holds, so painted heads are robot / mech / mask heads like nb_ref_1, no human faces (designer to say if they want human faces).
- Procedural: covers and titles are generated at runtime from (book, seed) by code; baked PNGs are only an optional cache from the same generator.

## 2026-11-26 Designer ruling: NB1e ruling (sixth notebook round, NB1f)
- Verbatim: "1. The base color of the cover is just black. Composition notebook black and white marbling should be what it is 2. Images should be of varying sizes 3. No lone letters 4. Make the binding a bit bigger"
- Applied as: procedural black-and-white composition marble base; painted images in big / mid / small sizes; no single-letter tags; binding about x1.6-1.8 of the original; density between NB1d and NB1e.

## 2026-11-26 Designer ruling: NB1f ruling (seventh notebook round, NB1g)
- Verbatim: "Another round. Beside your fixes, ensure drips are attached to the letter, look at the drips under the A in ARCHIVE and how they arent attached. Wondering if we just make the drip effect a shader pass instead so it can act on a per pixel basis. Your call on best way to achieve the result. Also on the drips make the drops a little smaller still"
- Orchestrator's call (delegated by the designer): drips become a per-pixel shader pass over the rendered title, so a drip only starts under letter pixels (always attached). Plus fine composition-marble grain and a big painted anchor on every cover.

## 2026-11-26 Designer ruling: NB1g ruling (eighth notebook round, NB1h)
- Verbatim: "Drips look great. The big images need a ton of polish and definition. Look at the reference skull with the circuit board lines and cracks. Its not basic shapes stitched together. We need the same. For the big robots/bot images we can take inspiration from transformers and other scifi. Want any image to be more than just basic shapes"
- Drips accepted. Painted images get a procedural illustration pass (shading, highlights, linework, cracks, circuit traces). Robots draw on transforming-robot / sci-fi style only, with no recognisable character or insignia.

## 2026-11-26 Designer ruling: NB1h ruling (ninth notebook round, NB1i)
- Verbatim: "Yes another round. Make one extra large image, rest your current size. Then reduce the clutter a little"
- Applied as: one hero painted image per cover at about 40-50 % of cover width (others unchanged), a grittier hero skull, and about 15-20 % fewer cover pieces.

## 2026-11-26 Designer ruling: NB1i ruling (skull teeth, image categories)
- Verbatim: "1. Skull teeth is biggest issue. Give the overall teeth group a C shaped like the reference. Make the teeth go from bigger to littler from center out. Gove each tooth a tooth shaped instead of sharp box. 2. Are there other images we can do beside the robot and skull. Medical symbols, computer and hacking symbols, rebel symbols, gothic symbols, etc. i would like roughly 10 different categories of images to choose from for the big, medium, and small images, and then like minded words. Each category should have 3-8 different types in it. All at the quality of the robot and skull"
- Applied as: NB1j fixes the teeth, builds a category registry (one file per category, 3-8 types and 8+ themed words each) and the first two categories (hacking, medical), and proposes the other eight. NB1k slices build those in parallel. Content guard: no people, no real hate / political / religious-org / protected emblems (no Red Cross), no new red.
- NB1j approved as a base. Verbatim: "Build the eight. For the no people, replace the wanted poster with anon face, guy fawkes, bots, robots, skulls, etc. something humanoid". Applied: the wanted poster shows a seeded humanoid non-human face: an original smiling "anon" mask (generic, not a copy of the Guy Fawkes / V-for-Vendetta design), a bot, robot or skull. Masks and skulls are allowed under the no-people rule. The eight categories (rebel, gothic, street, gear_kit, corporate, space, nightlife, glitch) are built in four parallel slices NB1k-a..d.
- Corp seals on notebook covers: verbatim "All corporations are good here for this". The corporate category keeps its four invented seals (HALCYON sun, MERIDIAN globe, ORBITAL orbit, SOLACE drop). This widens the Solace-only scope for the notebook cover art only.
- On the NB1l sheets, verbatim: "Your second full notebook render had big colored rectangles almost like it didnt remove something after a cutout. Wanted poster i didnt see a more recent render, but the other one didnt say WANTED, but some garbled word. Fix those and good to ship over". Ship approval is conditional on NB1m fixing both; then art/notebook-nb1 goes READY to build.

## 2026-11-28 Designer rulings: game-wide animation philosophy (art-pass A-226)
- Philosophy page (art/fx1 docs/handoff/art_fx1/ANIMATION_PHILOSOPHY.md) approved. Answers verbatim: "1. B 2. A, but no boil. When you draw something the something shouldn't move. I like the imperfection of the line straightness, but not hte line moving after drawn 3. A 4. A 5. A 6. A 7. A". So: punchy but readable; drawn things draw on at 12 fps with imperfect lines and then hold still; hit-stop 50-80 ms on Punch, up to 120 ms on Moment; cell things shed paper/ink/spray, corp/net things holo/glitch; screen-wide only for Moments; seeded variation; raid effects lit like the city with zine marks on top. Tiers map to VfxTier T1-T4, whose shake / hit-stop caps rise to the approved table.
- On the FX1a draft, verbatim: "1. Attack: I like the new FX1a but drop the line showing movement. I like the wedge slamming into the other, the small effects from that 2. Shatter: So the effect is good in FX1a, but its wrong shape and scale. I want the whole wedge to gain a glassy overlay that you then shatter in half and the pieces dissolve into bits quickly 3. Card Play: FX1a looks good, in that I want the sticker to slap down, but instead of turning into the aim target as it fades, I want it to fade into bits. The idea is that stickers are the hacker executing a piece of code and the sticker should manifest into the bits that are the code". Slice FX1b.
- Option scope, verbatim: "Per family (rec.)". About 145 of ~340 inventory items need work; they are grouped into 18 effect families (art/fx1 docs/handoff/art_fx1/FAMILIES.md). Each family gets three options, a critic panel picks one, and the winner is applied to every event in it; then one review page with every GIF. Built in five parallel batches FX2-A..E.
- Card play, on the FX1b GIF, verbatim: "For the card play, still slap the sticker down on the target wedge and then have it dissolve, not dissolve from the hand directly." The sticker travels to the target wedge (hub if untargeted), slaps down on it, then dissolves into code bits there (FX2-B code_bits).

## 2026-11-28 Designer notes on the motion reel, round 1 (art-pass A-226)
- 60+ numbered notes on the reel (https://claude.ai/artifact/AUcYshqwcMadzWbbyJzt2E), recorded verbatim in art/fx4 docs/handoff/art_fx1/FEEDBACK_R1.md with the rulings drawn from them. Headlines: no motion lines / paper reactions / tear lines on slaps, presses, peels; peels from the top-right corner in the sticker's own shape; code bits in the owner's colour, no boxes or circles; wedge flips resolve as owner-colour bits filling the wedge like rising water (corp: from the rim inward, corp wedge left underneath), no TAKEN / RETAKEN stickers (RETAKEN = green pen circle); damage is just the hit then the new number; HUD changes on the HUD (Heat +1 on the HEAT bar, credits +N sticker dissolving); pen paths radial on the wheel; SEND IT peels, slaps on the core, dissolves, then resolves; page turn left / right with the splayed page lifting across; SAVED stamp, nothing_picked, TAKEN stamp removed; loss stamp reads ACQUIRED.
- Verbatim: "Most of these raid effects are near impossible to understand, and everythign is so small its difficult to read it happening. Pause the raid effect work till we can rework Raid visuals at the basic level". Raid FX work is paused.
- Raid outcome voice, verbatim: "Let's change to Corporate voice: 1. We win raid: STILL AT LARGE (Or something liek that) 2. We lose raid: TARGET CAPTURED". Both outcome stamps are the corporation speaking (corp colour, holo stamp): STILL AT LARGE when we hold, TARGET CAPTURED when we lose. Supersedes "ACQUIRED" (reel note #22).

## 2026-11-28 Designer notes on the motion reel, round 2 (art-pass A-226)
- Verbatim: "R1-stamp_thunk/turn: Nneeds a different color for contrast / R1-code_bits/take_us: Almost, need more bits above the surface so it reads as bits / R1-moment_outcome/raid_held: Green / R1-moment_outcome/raid_lost: Red / R1-stamp_thunk/target_acquired: Just CAPTURED".
- Applied: TURN stamp in a colour that contrasts with the wheel core; the rising-water flip shows more bits floating above the water line; raid outcome Moment is green for STILL AT LARGE and red for TARGET CAPTURED (the designer's explicit choice: an exception to "no new red except beacons" for the raid-lost Moment only); the loss stamp (stamp_thunk) reads just CAPTURED.

## 2026-11-28 Designer: real-city netrun spacing (PZ2L sheet)
- Verbatim: "So the room size seems fine, but we are having issues with the spacing making it hard to read. Then I suggest we adjust our netrun start point to be closer to the end point so each room is not as far apart. Also I don't think each netrun room needs to be aligned in the same columns."
- Applied: room size stays (PZ2L). The netrun's stretch of street gets shorter (start point moved toward the target) so rooms sit closer together, and rooms no longer have to line up in shared columns (each room uses its real building's own position). Lot selection is build's (PZ2); art re-frames once it lands.

## 2026-11-28 Designer: ship the effects (art-pass A-226)
- Verbatim: "Ship to build". The effects (combat, HUD, notebook; reel rounds 1 and 2) go to build as one branch with one seam patch. Raid world effects stay paused and are left out of the seam patch.

## 2026-11-29 Designer review relayed by build (art-pass A-227: HQ art pass, dock sketches)
Logged by build on port-campaign-b at adfc271da ("2026-11-29 Designer review of the overnight build"); art-pass items:
- E, verbatim: "HQ updates need an art pass. New stickers, rework the circuitry lines to from the side panels, dont want those
  just straight across. No directly line from repair to a wedge." Applied: brief HQ1 (art/hq1 @ 088c48b08): new stickers for
  the six doctrines on /root, the REPAIR wedge pick and the BENCH tag; side-panel circuitry routed PCB-style around panels
  (not straight across); no trace from REPAIR to a wedge.
- C, verbatim: "The docked roster and archive look off. You matched my direction, just need a new design. Love the comp notebook
  approach, but getting to it in a visual and thematic way is awkward. Open to ideas." Applied: the open comp notebook stays;
  brief DOCK1 (art/dock1 @ 963696316) sketches four ways in on the map screen: 1 index tabs at the screen edge, 2 messenger bag
  at a corner, 3 rubber-banded stack of spines, 4 bulldog clip. Sketches only; nothing built until the designer picks.
- Also in that review, answer 1, verbatim: "A" = rooms shown smaller across a cross street (kept). This settles build's
  cross-street question for PZ2.

## 2026-11-29 Designer picks the notebook dock: index tabs (art-pass A-227, relayed by build)
- Relayed by the build coordinator (not the designer's own words): the designer picked option 1, INDEX TABS. Colored ROSTER / ARCHIVE
  index tabs stick out of the screen edge; the comp book slides in from off screen when a tab is pressed. Options 2-4 dropped.
  Keys: R = ROSTER, V = ARCHIVE (was A / Tab); tab letters R and V.
- Applied: art/dock1 builds the tabs as a procedural kit (no BHudBooks edit; build wires it). Sheet: map, fight, HQ x parked /
  hover / sliding in / open.

## 2026-11-29 Designer: netrun close-up rooms keep today's size (art-pass PZ2L)
- Verbatim: "keep today's size" (asked: make the netrun close-up rooms about 1.4x bigger, or keep the size?).
- Applied: no 1.4x scale; PZ2L2 framing (art/pz2-look @ 57c35adde) stands. Remaining before READY: fix the black block in the
  seed 7 overview towers and recapture (brief PZ2L3).

## 2026-11-29 Designer notes on the HQ art pass round 1; index tabs approved (art-pass A-227)
Verbatim:
"HQ art pass is still rough:
1. Circuitry lines should run down through the lower grouping point then up to the wheel
2. Stickers for the HQ wheel needs to be wedge shaped and take over the wedge on the wheel
3. Those stickers should have no words, just the icons
4. No repair sticker. We select repair and then select a wedge. No need for added line
5. The odd roundabout yellow circuitry is odd, just dongenerally straight lines
6. Remove the 17 of 20 sectors intact UI.
Tabs are good
On the nettun:
1. Whats with the big blue spot light thing in several screenshots"
Applied:
- HQ round 2 (brief HQ2, art/hq1): side-panel traces run down to the bus point under the wheel, then up into the wheel; straight
  runs with plain right-angle turns, no loops or roundabout detours (replaces HQ1's PCB router look). Doctrine stickers are wedge
  shaped and fill their wedge, icon only, no words. No REPAIR sticker and no line: the player selects REPAIR, then a wedge. The
  "N of 20 sectors intact" line under the HQ header is removed.
- Index tabs (art/dock1) approved: READY to build.
- Netrun: the blue beam is the vault marker beam (the netrun's goal room, NetrunB4Marks VaultBeam). Asked the designer what to do
  with it.

## 2026-11-29 Designer: remove the netrun vault beam (art-pass PZ2L)
- Verbatim: "C" (asked: the big blue beam marks the netrun's goal room; A shorter and thinner, B keep, C remove).
- Applied: art/pz2-look, config `zr_b4_vault_beam_on` (default off) gates NetrunB4Marks' vault searchlight; the vault keeps its
  ring and label. Test test_vault_beam_is_off. Netrun look (rooms at today's size, black block fixed, no beam) READY to build.

## 2026-11-29 Designer review of the real-street netrun look (relayed by build) -> PZ2L4
Logged by build on port-campaign-b at a6ab01425 with the designer's words; copied here. Verbatim:
1. "why are there orange boxes with numbers? That was never part of the design, don't add things that weren't approved."
2. "When framing the netrun for focus, centering the current isn't the goal, but left side of the screen is the focus. Generally I
   don't want a ton of wasted space in any part of the view. For the full netrun view, that is difficult to accomplish, and can be
   acceptable there as the temporary view."
3. "The zoom out view we lose the building window coloring and some of those details. We may want to break the zoom out rule for LOD
   for full netrun looks to ensure a cohesive view of the netrun"
4. "the non-netrun room nodes scenery (building windows, facades, etc) need to be darkened when we reveal the netrun room nodes"
5. "I want more flavor showing up on my streets. Signs are tiny, few lamp posts, no holograms"
6. "Where did the car model come from? Again, don't add things. We had a hover car model way back when, use that or not at all. Stop
   inventing new things"
7. "The underground flavor seems to be missing or maybe these seeds just show none. Some variation in the ground look would be useful."
8. "if we have no underground and in areas not near an underground, we should not be revealing the underground, and just keep the road
   and such view. If we have a ton of foreground, we can show the ghosted buildings as long as they don't interfere with the netrun room
   view"
Applied: brief PZ2L4 (art/pz2l4 @ 26db4979f, base 70deb14c0): remove the numbered orange boxes; focus frame anchors the current room
left with the next rooms filling the rest; netrun overview keeps close-LOD windows; non-room scenery dims on reveal; bigger signs,
more lamp posts, holograms from existing kit pieces; old hover car or none; underground dressing and ground variation; section cut
only near underground rooms, foreground ghosts only where it does not cover rooms. Standing: nothing new that was not approved.

## 2026-11-29 Designer notes on the HQ art pass round 2 (art-pass A-227)
Verbatim:
"1. ok with circuit lines running behind the headers and such
2. Circuit lines running downard should be closer to their UI panels, not jutting out into space
3. ditch the leak label
4. ditch the blue arc next the leak label.  If you are trying to indicate adjacency synergy between doctrines, then do that at the
   wedge shared borders, not as outside arcs
5. Why have we not seen the operative talent tree rework set?"
Applied: brief HQ3 (art/hq1 @ 84446c6be): lanes may run behind headers; drop columns hug their own panels; combo name tab and the
outer combo arc removed; an adjacent doctrine combo shows as a bright seam on the two wedges' shared border only.
Item 5: the talent-view prototypes (PTT1, routed to build on 2026-11-28: (a) netrun-style boxes, (b) talent sticker wheel) have not
been run; raised with build.

## 2026-11-29 Designer: index tabs v2 (relayed by build) -> DOCK2
Logged by build on port-campaign-b ("2026-11-29 Designer: index tabs v2"); verbatim:
1. "Ditch the black marbling addition. Just the cyan and magenta tabs is enough."
2. "they should be on the same part of the screen at all times. You don't seem to like the side so lets try a top right. Just two
   overlapping tabs like the reference. It would be like the note book is turned sideways and we are only seeing the very bottom right of
   the notebook where the tabs show. Then a click has the notebook drop down and rotate into view"
3. "This way the HUD uses the empty space, and the main screen is untouched."
References: D:/rc_tmp/port_b/dock2_ref/avery_ultratabs.webp, notebook_tabs.jpg.
Applied: brief DOCK2 (art/dock2 @ 560c5a8fa, base 3bc15d788): cyan R / magenta V tabs only, overlapping at a fixed top-right anchor;
click drops the notebook from the corner and rotates it upright into the open book (reverse on close). Build removes the per-screen
avoid / left-edge / HQ pull-in after READY (PHB5).

## 2026-11-29 Designer: talent wheel shape (PTT1b)
- Verbatim: "your renders of the wheel version are rough and difficult to say if the fit the ask.  Something like this reference.  We
  have a Core (ultimate talent maybe?), we have concentric rings going outward, and each ring has multiple segments, where each is
  positioned to overlap 2 inner ring segments.  Then that overlap created the synergies"
- Reference (pasted image, described): glowing core; three concentric rings of separate rounded arc segments (inner 4, then 8, then 8)
  in a brickwork offset, each segment straddling the gap between two inner segments.
- Applied: art/ptt1 redoes option (b): core = ultimate talent slot; rings of segment-shaped talent stickers (wedge-sticker language,
  icon only); a synergy shows on the shared arc border between an outer segment and an inner one it overlaps.

## 2026-11-29 PZ2L4 result (art/pz2l4 @ 49b1ac494) and open picks for the designer
- Done: numbered orange tags off (zr_pz2_num_tags_on); focus anchors the current room left (zr_pz2_focus_left 0.08); overview keeps
  close LOD (zr_pz2_over_close); non-room scenery dims on reveal (lot face plane); signs 1.7x and a lamp every 18 m (existing kit
  blade_sign / lamp); box car removed (no car); section cut only near underground rooms (zr_pz2_under_near_m 14 m).
- Open, asked: street holograms (no street-level holo piece exists), ground variation (which existing material), the old flying car
  (assets/city/vehicles/flying_car.glb) or none. Every seed scanned has underground rooms on all but the vault layer.

## 2026-11-29 Designer: talent wheel round 2 notes; netrun picks
- Verbatim: "wheel is better.  I don't like the asthetic of it, we didn't need to copy the blue shininess of the reference.  Need to
  match it to our asthetic. I think I want 3 segments per ring, not the higher numbers.  Make each segment filled a sticker that is the
  segment size/shape.  Any added tags should be aligned on the segment sticker."
- Applied (PTT1c, art/ptt1): zine look on the notebook page (grease-pen ring outlines on paper, no dark navy disc, no cyan glow);
  3 segments per ring, each ring turned half a segment so every outer segment overlaps 2 inner ones; a filled segment is a sticker of
  the segment's exact shape; tags (BENCH etc.) sit on the sticker, aligned along it, not sticking out.
- Netrun, verbatim: "1A 2A 3A" = (1) street holograms reuse the existing sky billboard hologram (FarHolo) at street level; (2) ground
  varies by alternating existing ground / strata materials along the street; (3) the old flying car (assets/city/vehicles/flying_car.glb)
  hovers over the street. Applied: PZ2L5 on art/pz2l4.

## 2026-11-29 Designer: HQ art pass, last fixes then ship (art-pass A-227)
- Verbatim: "for the HQ build, thin out the synergy border on the wheel, and our UI panels are crossing eachother on the right, can you
  fix that?  Once fixed, send it over to build"
- Applied: HQ4 (art/hq1 @ 23267ccff brief): merge build 3bc15d788, thinner combo seam, right-hand panel stack without crossing frames;
  then READY to build without another designer look (designer's go-ahead).

## 2026-11-29 Designer: the talent sticker wheel is the talent approach (PTT1d -> build PTT2)
- Verbatim: "1. drop the synergy arrow and synergy text tag 2. BENCH sticker would be beside the icon so we can still see it 3. The
  sticker segment needs a black border instead of white I think 4. Good with the highlighter synergy bordering between rings. With those
  fixes, send it to build as the talent approach"
- Applied: art/ptt1 PTT1d: no synergy arrow or label; BENCH beside the icon on the segment sticker; black die-cut border on talent
  segment stickers (variant; HQ doctrine wedges unchanged); highlighter seam on the shared ring border kept. Then READY to build as the
  talent approach (option (b): core + 3 rings of 3 segments, half-segment offset), with a PTT2 handoff note.

## 2026-11-29 Designer review of index tabs v2 (relayed by build) -> DOCK3
- Verbatim: "on the tags at the top, good with those, but when pulling down, the tags should come with the book. It should be a fluid
  motion of tags turning with the incoming book and then flipping open. Let's keep a touch of black marbling edge of the notebook above
  the tabs like we are seeing the edge of the actual notebook (maybe actually position the notebook there?)"
- Applied: DOCK3 on art/dock2: parked tabs unchanged; the parked dock is the real closed notebook just off the top-right edge, turned
  sideways, a thin marbled edge above the tabs; open = one motion (drop, turn upright with the tabs, flip open), close = reverse; one kit
  node with set_pose(t) for build (PHB5).

## 2026-11-29 Designer on the HQ final sheet (relayed by build) -> HQ5
- Verbatim: "center the HQ wheel, and with the tabs moved to top right we should be good"
- Applied: HQ5 on art/hq1 (fast-forwarded to build 423b633ee, PHB5 merged): /root wheel centred horizontally on the HQ screen, circuitry
  re-routed by HqPcbRouter; READY with 1920x1080 and 1280x720 captures.

## 2026-11-29 Designer: index tabs fit inside the top HUD bar (relayed by build)
- Verbatim: "why are the tabs oversized? just size them to fit in the HUD area up there"
- Cause: kit sizes were written in 1920x1080 pixels; the game's logical frame is 1280x720 (stretch canvas_items), so they drew 1.5x.
- Applied: DOCK3 first sizes the parked tabs and book edge inside the top bar's height, in its empty right end, in the 1280x720
  logical frame, covering none of its content on any screen; READY on sizing first, then the drop / turn / flip motion.

## 2026-11-29 Designer: netrun close-up rooms keep today's size (second time)
- Verbatim: "Keep today's size.  Stop changing decisions I made."
- Context: PZ2L5 had lowered the focus frame's least width to 70 m (rooms ~1.3x) to cut empty space, against the 2026-11-29 ruling
  "keep today's size". Reverted: zr_pz2_focus_fit_min_m = zr_pz2_focus_min_m (92 m), guard test test_focus_keeps_the_approved_room_size.
- Process: a later note (e.g. "little wasted space") never overrides an earlier ruling; when two conflict, ask, and keep the ruling
  until answered. Briefs name the standing rulings that constrain the work.

## 2026-11-29 Designer: art-pass makes the art for overnight new items (relayed by build, logged at 19024b6d5 on port-campaign-b)
- Verbatim: "No need to consult me on new things, also engage the art pass for any new art you need for those new items.
  We have a place for all things so new items should slot right in. If you find you need new things like new animations or mechanics,
  implement them but note whats new to me in the AM brief"
- Applied in art: new art goes into the existing kits and slots only (talent / card / weapon pictograms and stickers, boss pieces),
  in the approved look. Earlier rulings still hold (see the PTT1d talent wheel rulings, stickers icon-only, no people, Solace only).
  Everything new is listed for the AM brief.
- First job (PTT3): the talent wheel stand-ins from PTT2_HANDOFF NEEDS 1, 4, 6: one talent pictogram per talent tag (the 10 tags in
  b_talent_wheel_config.tres, so new talents slot in by tag), the round core sticker in HqStickerKit, and the rotated-tag and
  pen-polygon helpers in the kit.

## 2026-11-30 Designer: talent wheel and stickers need a better look; show alternatives
- Verbatim: "can you have several agents built better looking talent wheels and stickers?  I want to see alternatives, because this
  version isn't cutting the visual threshold I want"
- Applied: PTT4 builds four look directions as Godot sketches (same wheel state, same frame), shown side by side for a pick.
  Kept as hard limits (earlier rulings): core + 3 rings of 3 segments, each ring turned 60°; segment-shaped stickers with a black
  die-cut border; icon only; BENCH beside the icon; highlighter seam for synergy, no arrow or label; our zine look, not the
  reference's blue shininess; stickers never holo; no people. The in-game view is untouched until a direction is picked.

## 2026-11-30 Designer: art critic on the talent wheel looks, palette, revised versions of each
- Verbatim: "run these optiosn through an art critic. Also look to have it comment on color pallette for this design.  THen render
  me a version of each with the proposed changes from the art critic, and give me all 10 side by side"
- Applied (PTT5): one critic pass over the five options (the in-game wheel and PTT4 A-D) with a palette review; each option is then
  re-rendered with the critic's changes (palette changes included, as sketches only); the 10 are shown side by side. Hard limits
  from earlier rulings stay (PTT4 brief); the game is untouched until a pick.

## 2026-11-30 Designer: another talent wheel round, varied sticker colours
- Verbatim: "Another round.  Give me each of the styles with a vareity of colors across the stickers (prefer pink, teal, dark neon
  green, electric purple, black)"
- Applied (PTT6): the five PTT5 revisions (NOW, A-D) re-coloured with a five-colour sticker set mapped by talent tag (default
  below; the designer may remap): pink #FF3DA8 (cell_pink) DAMAGE, SHRED; electric purple #B04DFF (neon_violet) SNIPE, BOMBARD;
  teal #00B3A4 (new) SLOW, SUPPORT; dark neon green #19C43A (new, darker than corp_solace #3DFF8B) MEND, ECON; black #111111
  BLOCK, KIT, untagged. Core pink. Seam stays acid highlighter. Class-own talents keep the non-colour signal (halftone/marker).
- Open question for the designer: the two new hex values (teal, dark neon green) and the tag mapping.

## 2026-11-30 Designer: talent wheel picks D's stickers; clearer icons; dashed lines on the notebook, no white fill
- Verbatim: "D stickers, need clearer icons, and dashed lines against the actual composition notebook lines not filled white"
- Read as (PTT7): stickers are D's (kiss-cut: raised, lip, shadow, black die-cut, printed surface) in the PTT6 tag colours.
  Icons bigger and bolder so they read at 1x. No white backing card and no white fill: the wheel sits on the ruled notebook
  page, and empty slots and the wheel's outlines are dashed ink lines over the notebook's own lines.
- Not changed: wheel geometry and size, tag colours, pink core, acid seam with ink edge, BENCH beside the icon, icon only.

## 2026-11-30 Designer: ship the PTT7 talent wheel (D stickers on the notebook)
- Verbatim: "Ship it"
- Approved look: PTT7 (art/ptt4-d @ 78c0dea2a; D:/rc_tmp/critic/ptt7/ptt7_sheet.png): D's raised die-cut stickers, coloured by
  talent tag (pink #FF3DA8 DAMAGE SHRED; purple #B04DFF SNIPE BOMBARD; teal #00B3A4 SLOW SUPPORT; dark neon green #19C43A MEND ECON;
  black #111111 BLOCK KIT untagged), pink core with ink bullseye, acid seam with 1.5 px ink edge, no white card or fill: the wheel
  sits on the ruled notebook page; empty slots are dashed ink guides; 11 bold icons (36/40/44 px by ring, core 40).
- The two new hex values and the tag-to-colour map are now approved with it. PTT8 ports it into the game (kit + view seam).

## 2026-12-01 Raid unit looks for the four new Solace units (RU1), routed by build
- Relayed by the port session (designer's answer "A" = route now, 2026-12-01), under the standing ruling "engage the art pass
  for any new art you need for those new items. We have a place for all things so new items should slot right in".
- Units: A Aegis Walker (robot, shield pool), Z Shade Rover (vehicle, stealth: hidden + revealed), K Crawler (vehicle, slow,
  armored), N Scrap Swarm (robot, 3 small bodies). Machines only, no people.
- Art plan (RU1, brief 42567fe8f on art/ru1): four new types in the approved v4 raid icon grammar (shape = type, Solace fill
  draining with hp, dashed corp ring), baked by the existing pipeline; state variants: walker shield up/down, rover
  hidden/revealed, swarm 3/2/1 bodies. Existing icons unchanged. Designer review of the sheet before it is final.

## 2026-12-01 Designer: doctrine visuals must be distinct from talents (DV1 mock-ups)
- Verbatim (game-v2 docs/DECISIONS.md "2026-12-01: Designer rulings on the wheels summary", relayed by the port session,
  checked there): "We also need to think about visual distinction between the reward that gives talent options and the
  reward that gives doctrines, to ensure its not confused. The shapes are different which help, but we should engage the art
  pass session to mock up some doctrine visuals that are distinct from talents but still thematic to our art bibile."
- Context from the same entry: /root becomes 6-8 doctrine wedges, each split into integrity sub-wedges (e.g. 6 x 6); one
  corrupted sub-wedge disables its doctrine. Numbers not ruled: mock-ups keep them parametric.
- Art plan (DV1, brief 2c3c0accb): three mock-up directions, each differing from talents in material, edge and colour logic:
  A spray stencil, B embroidered patch, C photocopied zine clipping. Each shows the /root wheel (healthy, one doctrine
  corrupted) and the doctrine reward page beside today's talent reward page. Designer picks; nothing ships before that.

## 2026-12-01 Designer: iterate doctrine looks C and B, add "Doctrine"-themed directions (DV2)
- Verbatim (user, art-pass session): "Iterate the C zine clipping, ok if instead of a literal tear off its just a
  deactivated subwedge dotted lines. Iterate the B patch idea as well but make it more like rebel jacket patches with
  embroidered outer line edges. Then consider a couple ideas where we lean into the word Doctrine. LIke Warhammer 40k
  influence and whatever else you come up with"
- Read as: C2 = zine clipping, a corrupted sub-wedge shows as an empty dotted-line outline (no literal tear needed);
  B2 = punk/rebel jacket patches (bold, sewn-on look) with a raised embroidered border line, not muted military twill;
  A (stencil) dropped from this round. New: D = WRIT & SEAL (grimdark-liturgical influence: wax seals, parchment strips,
  blackletter; influence only, no copied iconography, no skulls or people), E = ROSE WINDOW (the /root wheel as a
  cathedral rose window, doctrines as leaded glass lights). No red (reserved). Designer picks; nothing ships before that.

## 2026-12-01 Designer: writ & seal round 2 (stickers, binary) and three more doctrine ideas (DV3)
- Verbatim (user, art-pass session, after the DV2 comparison sheet): "can I see the writ and seal, but make the wax seals
  stickers, and make the writs have binary on them. Then for missing health, remove a writ on the wedge and gray it out.
  Any other doctrine related ideas? try 3 more"
- Read as: D2 = writ & seal where each wax seal is a die-cut sticker (wax-blob outline) instead of a painted seal; the
  parchment streamers carry binary (0/1) lines instead of fake verse; a lost sub-wedge = that streamer is gone from the
  wedge (removed, not dotted) and the whole doctrine greys. No designer pick yet among C2 / B2 / D / E.
- Three new directions (art pass's own ideas, for review only): F WAR BANNER (hanging cloth standards with tassels),
  G CREED CARD (tarot-like arched cards), H TATTOO FLASH (the cell's creed as a flash sheet on paper; no skin, no people).
  No red; no talent colours.

## 2026-12-01 Designer: the Prism Laser beam is red (exception to the red reservation)
- Verbatim (user, art-pass session): "prism laser beam is red.  Ok to bypass the red restriction here"
- Scope: only the PRISM weapon's beam in raids. Red stays reserved everywhere else (glyphs, statuses, doctrines unchanged).
- Art pass proposes Palette SIGN_RED #FF2A2A (neon red) for the beam, not PENCIL_THREAT #FF1C2C, so the beam does not
  read as the grease-pencil threat mark. No beam colour field exists yet (RW1 handoff); wiring is build's.

## 2026-12-01 Designer: concepts to tell netrun combat-wheel wedge types apart, with per-type action animations (NW1)
- Verbatim (user, art-pass session): "in parallel to all of this, can you develop some concepts for distinguishing the
  type of wedges on the netrun combat wheel? Right now its just a letter, and that letter dictates the whole behavior of
  it. In addition it would be nice to have unique animations for the wedge types...for instance a Turret wedge doing a
  damage attack doesn't do the rotate slam, but instead lifts and fires bullets around the wheel at the target."
- Art plan (NW1): concept mock-ups only, for designer review: a few directions for per-type wedge looks (shape, material,
  icon, not only the letter) and a per-type action animation set (e.g. Turret lifts and fires rounds around the wheel at
  the target instead of the rotate slam). Nothing ships before a pick; rules/state code unchanged.

## 2026-12-01 Designer: doctrines may be projected holograms (exception to "holo = stolen corp intel"); mock up every concept as holo (DV4)
- Verbatim (user, art-pass session): "what about a projected hologram for doctrine wedges? Can you try each of our
  concepts over the several passes as the hologram effect?"
- Conflict raised: ART_BIBLE.md (Decrypted holo row) keeps holo for hacked corp intel, never for anything the Cell owns.
  Designer's answer to that question: "Exception for doctrines (Recommended)" = mock up all doctrine concepts as projected
  holograms; if one is picked, doctrines become a logged exception to the holo rule. Stickers elsewhere still never holo.
- Art plan (DV4): one shared holo projection treatment (Godot shader) applied to each concept so far: C2 zine clipping,
  B2 jacket patch, E rose window, D2 writ & seal v2, F war banner, G creed card, H tattoo flash.

## 2026-12-01 Designer picks W2 (edge profile + pattern) for netrun wedge types (NW1 -> NW2)
- Verbatim (user, art-pass session, answering "1. Netrun wedges: A W1 toppers / B W2 edge and pattern / C a mix; 2.
  Doctrine look"): "1B". Item 2 (doctrine look) not answered; the hologram pass (DV4) is still running.
- Next (NW2, art pass): develop W2: make TURRET / FIREWALL / SPAWNER edge profiles clearly different at 1x (today all
  notched), add the corp-side protocol animations, render on the real BFightView via the FX lab, list the seams for
  build's port (edge polygon + rim headroom, per-type FX families, ui_motion timing ids). W1 toppers parked.

## 2026-12-01 Designer: doctrine wheel on a composition-notebook cover, "ritual sticker bomb" art on paper cutouts (DV5)
- Verbatim (user, art-pass session, with a Gemini concept board saved at
  docs/handoff/art_dv5/ref/designer_gemini_doctrine_concepts.webp): "I mocked up some ideas with Gemini. I am likeing the
  idea of a composition notebook with the wheel on the front and use the art style of the bottom middle option but on
  the paper cutouts of the top right option. Think you could mock that up?"
- Read as: the /root doctrine wheel sits on the front of a marbled composition-notebook cover; each doctrine wedge is a
  cut/torn paper cutout (board "Concept 3", top right) carrying the "Ritual Sticker Bomb" art (bottom middle: neon spray
  fills, graffiti-line motif, drips, overspray, small sticker-bomb scraps, scratched metal rim). The board is mood only:
  our six doctrine motifs replace its religious icons, no people/angels/hands/skulls, no red (reserved).
- Still open from earlier sheets: holo or not; the lost-part rule stays the designer's "remove a writ on the wedge and
  gray it out" (here: that paper strip torn off, the doctrine greys).

## 2026-12-01 Designer: iterate W2 wedge looks and animations through 5 art-critic rounds before build (NW3)
- Verbatim (user, art-pass session, answering "hand the netrun wedge look (W2) to build now?"): "no, iterate the W2
  animations and such more. Utilize art critics for 5 rounds of their suggested fixes, as long as we don't violate our
  design principles"
- Plan (NW3): 5 rounds of judge (read-only Sonnet critic; rubric = type read at 1x without hue, animation cause -> target
  -> effect clarity, ours vs corp, timing, zine/sticker/grease-pen fit) -> fix by the W2 agent on art/nw1-w2. The
  orchestrator drops any suggestion that breaks docs/DESIGN_PILLARS.md, the standing rules (no people, no red, stickers
  never holo, no walls of text, mouse and keyboard) or STYLE_GUIDE §5 motion rulings, and lists what was dropped.
  No hand-off to build until after round 5 and the designer's review.

## 2026-12-01 Designer review of the notebook doctrine wheel (DV5 -> DV6)
- Verbatim (user, art-pass session, on D:/rc_tmp/critic/dv5/dv5_sheet.png): "should say "/root" in a stylized way like
  the image. I think you missed the art ask here: 1. the art target is a like colored layering of splattered paint. They
  should be in roughly complementary or similar shades of colors 2. The icons are stencil spray painted on not rigid
  lines 3. We should apply the drip shader pass to the icons and the bottom part of all wedges matching the color at that
  specific pixel 4. Need clearer divisions between the wedges 5. Marbling effect of the notebook needs to be smaller, like
  we took your image zoomed out and replicated that scale 6. Ditch the comp notebook title white box 7. center the wheel
  on the comp notebook marbled area, don't overlap the black binding 8. Change the wedge backgrounds to be torn pieces of
  paper, some as if they were torn from a spiral notebook 9. No individual sub segments, I want to rethink how we capture
  that, just the base wedge art. 10. Leave off the upgrade stickers (circle and stars) we can addresst hat later 11. Make
  all the icons black, no white"
- Target states (art pass restatement): hub = "/root" in sprayed graffiti lettering with drips (board's DOCTRINE hub
  style), not a font label. Each wedge = a torn paper piece (some with spiral-notebook perforation holes on one edge)
  covered in layered splattered spray paint, several tones of one hue family or close/complementary hues per wedge (not
  a flat fill). Icons = black stencil spray (soft overspray edges, stencil bridges), never white, never crisp vector
  lines. One drip pass over the icons and the bottom edge of every wedge; each drip takes the colour of the pixel it
  starts from. Clear gaps/edges between wedges. Notebook marble at a much finer scale (the earlier cover zoomed out);
  no white title box; wheel centred on the marbled area, clear of the black spine. No sub-wedge strips, no upgrade
  stickers. Sub-wedge integrity display is reopened by the designer (open question, not drawn this round).

## 2026-12-01 Notebook doctrine wheel: hub letters and weak stencils (DV6 -> DV7); netrun wedges on hold
- Verbatim (user, art-pass session, on D:/rc_tmp/critic/dv6/dv6_sheet.png): "1. White core letters 2. Your default for
  the weak stencils I have comments of the netrun wedges. Do not ship it yet"
- Hub "/root" letters: white (not neon); sprayed graffiti lettering and drips unchanged.
- Weak stencils (LEAK, HARDLINE): art pass default taken = draw purpose-made stencil versions of these two motifs
  (bold shapes with stencil bridges that read as spray stencils), not the HqStickerKit vector outlines.
- Netrun wedge look (W2, art/nw1-w2 7f8fa6b17): NOT handed to build; designer comments pending.
- FYI from build (G2, game-v2 e95d25363): doctrines are now 12 campaign-wide (new: EARLY WARNING, SUPPLY LINES,
  DEEP BENCH, SAFEHOUSE, BLACK BUDGET; LEAK now plain). Stickers for the new ones not started; waits for the
  notebook direction ruling.

## 2026-12-01 Notebook doctrine wheel round 3 review (DV7 -> DV8)
- Verbatim (user, art-pass session, on D:/rc_tmp/critic/dv7/dv7_sheet.png): "Yes redo leak by just removing the pipe.
  Lets remove the tear out of a spiral notebook paper edge. Its doesnt read very well. Overall the effect looks amazing,
  but... How will it look in godot and how does it align with the rest of the game visuals? If we pulled that visual
  effect onto the archive, roster, staicker stack notebooks it might work here Thoughts on its cohesion?"
- LEAK stencil = the drop alone (pipe removed), kept large enough to read at 1x.
- No spiral-notebook perforation edges on any wedge: every piece is plain torn paper.
- Cohesion question open: the designer floats carrying the spray/drip/torn-paper look onto the other HQ notebooks
  (archive, roster, sticker stack). Not decided; art pass answered with a proposal (cohesion test sheet).

## 2026-12-01 Notebook doctrine wheel round 4 accepted for a cohesion test (DV8 -> DV9)
- Verbatim (user, art-pass session, after D:/rc_tmp/critic/dv8/dv8_sheet.png and the art pass's cohesion proposal):
  "Do the cohesion test sheet"
- Proposal being tested: the spray paint / drip / torn-paper look belongs to the cell's own notebooks only (doctrine
  wheel, archive, roster, sticker stack), at one paint density; UI chrome (panels, buttons, credits) stays neon;
  stickers stay stickers (sit on top of the paint, never painted). Mock-up in capture code only; no game kit change.
- Not decided yet: whether the look is adopted. That waits for the designer's read of the sheet.

## 2026-12-01 HQ as a table of composition notebooks (DV10 mock-up)
- Verbatim (user, art-pass session): "I mean, do we try a version where HQ is a different look completely and is just a
  table of composition notebooks closed or splayed open. Can you do a quick mock up of what that might look like with
  roster as a comp notebook cover and clicking opens the roater notbook and has roater in the title box. Make the HQ
  wheel down below a title box that says /root, and change center core words to doctrine, and them find a notebook for
  the right side stuff. Slap a sticker on the root notebook for repair. Get the idea?"
- Target state (art pass restatement), mock-up only: the HQ screen becomes a tabletop seen from above with composition
  notebooks lying on it, closed or splayed open, in place of the neon panel layout. ROSTER = a closed notebook whose
  cover title box reads ROSTER; clicking it shows the roster notebook opened. The doctrine notebook's cover has a title
  box reading "/root" with the wheel below it; the wheel hub now reads DOCTRINE (sprayed, white core). The right-side
  HQ functions (build / inventory, depot / vault, city services) get their own notebook. A REPAIR sticker is stuck on
  the /root notebook.
- This reverses two earlier rulings for this version only, by the designer's explicit words: DV6 point 6 ("ditch the
  comp notebook title white box") -> the /root cover has a title box again; DV7 hub "/root" -> hub reads DOCTRINE and
  "/root" moves to the title box.
- DV9 (paint look on the existing neon HQ) keeps running as the comparison; the designer picks between the two.

## 2026-12-01 HQ direction: the notebook table (DV10 review)
- Verbatim (user, art-pass session, on D:/rc_tmp/critic/dv10/dv10_sheet.png): "1. Notebook table 2. Ok with the lable
  stickers for HUD. A change to those should see a new sticker slap fown on the old, not just update the value in the
  sticker 3. Slide to center 4. What is the purpose of those UI panles on the right again? All raid and Heat related? If
  so could we just make it something like Battle Stash or something"
- HQ direction = the table of composition notebooks (DV10), not the neon HQ with painted notebooks (DV9).
- HUD = label-maker stickers. Any value change slaps a NEW label sticker down on top of the old one (the old stays
  under it), never an in-place number update.
- Opening a notebook slides it to the centre of the screen (picked up), not opened in place.
- Right-side notebook name: open. Art pass answer: inventory = more ARMORY slots in raids, depot = more raid SHOP slots,
  vault = higher raid interest cap, Repair HQ = heals HQ integrity (raids damage it), Deflect heat = Heat -5; the
  safety net is the once-per-campaign netrun save (not raid). Name proposed in the reply; waits for the designer.

## 2026-12-01 HQ raid notebook name: WAR CHEST
- Verbatim (user, art-pass session): "I like war chest"
- The notebook-table HQ's right-side notebook (inventory, depot, vault, Repair HQ, Deflect heat) is titled WAR CHEST.
- Art-pass proposal, not ruled: the safety net indicator moves into the ROSTER notebook (it saves an operative in a netrun).

## 2026-12-01 Notebook-table HQ round 2: original graffiti covers, splatter word backgrounds (DV10 -> DV11)
- Verbatim (user, art-pass session): "Yes do the next mock up. Pull the original notebook covers with the graffiti on
  it. For the addition of the new art style on the covers dont do it for the title area, but make it a background for
  some of the words, and ensure the background shape is not a rectangle square but a sort of paint splatter"
- Target state: the table's notebooks use the game's original covers (marble, white title box, graffiti words and
  stickers as on the ARCHIVE / ROSTER / SLAP STACK covers today), not plain marble. The title box stays as the
  original (no paint behind or in it). The doctrine-wheel spray style appears only as backgrounds behind some of the
  graffiti words on the covers, each shaped as an irregular paint splatter (blobs, spatter dots, drips), never a
  rectangle or square. Not every word gets one.
- Carried in: WAR CHEST title, HUD label stickers that slap a new sticker over the old on change, books slide to the
  centre to open.

## 2026-12-01 Notebook-table HQ round 3 (DV11 -> DV12)
- Verbatim (user, art-pass session, on D:/rc_tmp/critic/dv11/dv11_sheet.png): "Another round.  Shrink the title boxes
  to a comon size that still fits all the titles.  War Chest should be done angled at an upward slant (down left to up
  right direction) in order to fit. 1. remove the subject and line from the title box (makes it less real, but better
  for us) 2. don't let the repair sticker cover the wheel 3. we should put workshop in the war chest since its raid 4. I
  disagree with your issues, I think the covers look great now.  Don't add the extra stuff to the /root cover, just
  title and the wheel and the repair sticker 5. Now with just books, we need a better arrangement view of the books.
  Could you iterate a bunch of ideas for that? 6. For the sticker slap down on the HUD, generally ok with it, but let's
  fade the behind sticker to binary bits. Keep the new one askew is fine."
- Target state: one shared, smaller title-box size on every cover that still fits every title; WAR CHEST title lettered
  on an upward slant (lower left to upper right) to fit. No "SUBJECT" label or rule line in the title box. REPAIR
  sticker placed clear of the wheel. The workshop moves into WAR CHEST (no workshop sheet on the table). Covers
  (ROSTER, ARCHIVE, WAR CHEST) stay as DV11; /root cover = title + wheel + REPAIR sticker only (no scrawl words, no
  splats). Several table-arrangement ideas for the books, side by side. HUD: the covered label dissolves into binary
  bits (0/1 glyphs) after the new askew label lands.
- Art pass did not raise further cover issues; the existing ROSTER cover's skull stickers stay as the game has them
  for now (standing no-skulls rule flagged to the designer).

## 2026-12-01 Notebook-table HQ layout: the starburst fan, full screen (DV12 -> DV13)
- Verbatim (user, art-pass session, with an idea board of 10 layouts, saved as
  docs/handoff/art_dv5/ref/designer_layout_ideas.webp): "I like the option 10 in this idea sheet. Problem I see now is
  wasted space on the screen.  Can you mock up this option at full screen view, and then figure out ideas for us to
  fill the space"
- Layout = board option 10, "the starburst fan": one book upright in front at the centre, the others fanned behind it
  radiating out (one tilted left, one straight up behind, one tilted right). Art pass default: /root is the front
  centre book (it was the centrepiece in every earlier ruling); the board's frame shows WAR CHEST there because it was
  drawn from the open-WAR-CHEST row.
- Target: the fan scaled to use the 1280x720 screen (books large, titles readable), then several ideas for filling the
  remaining table space, each tied to something the HQ already shows or does (no new mechanics).
- Still open from DV12 (unanswered): taller shared title box for WAR CHEST, safety net into ROSTER, ROSTER cover skulls.

## 2026-12-01 Notebook-table HQ: three open points from DV12 answered
- Verbatim (user, art-pass session): "1. no its fine 2. yes 3. keep them"
- 1. Shared title box stays the DV12 size (192x84); WAR CHEST's slanted title stays smaller. No taller box.
- 2. The safety net (once-per-campaign netrun save) moves into the ROSTER notebook (out of WAR CHEST).
- 3. The ROSTER cover keeps its existing skull stickers: a designer exception to the standing no-skulls rule, for
  that existing game cover only (no new skulls anywhere).

## 2026-12-01 Notebook-table HQ: a tagged desk instead of props (DV13 -> DV14)
- Verbatim (user, art-pass session, on D:/rc_tmp/critic/dv13/dv13_sheet.png): "no, lets try some stickering, grease
  pen, graffitti art, etc all over the desk.  darken it some so our bright books still read on top"
- DV13's prop fills (thermometer, phone, map, pager, tin, crew sheet, notes, mug) are not taken. Fill the space by
  covering the desk itself in stickers, grease-pen marks and graffiti, all over; the desk is darkened so the bright
  books still read on top. Layout stays the DV13 full-screen starburst fan; HUD stays the label-sticker strip.

## 2026-12-01 Tagged desk wash picked; netrun wedge look rejected, redesign from planning (NW3 -> NW4)
- Verbatim (user, art-pass session, on D:/rc_tmp/critic/dv14/mid/wash_sheet.png and the NW3 W2 wedges): "24 percent.
  On the netrun wedges: 1. The design of the edge shapes make no sense 2. How they execute their animation is
  powerpoint like 3. We want high quality visuals and animations. I wanted wedges that clearly define their identity.
  You gave me jagged edges and capsule projectiles. 4. Put some actual design planning based on the projects themes and
  other designs to find a eay to relay the purpose of each wedge both in static and animated ways"
- HQ desk: dense tagged desk at the middle darken (saturation 0.75, value 0.8, vignette 0.2) plus a near-white
  translucent wash at 24 % over the desk only (variant m_wash2, art/dv10 db030545f).
- Netrun wedges: the W2 look (edge profiles + patterns, NW1-NW3, art/nw1-w2 7f8fa6b17) is rejected and is not handed
  to build. Do not reuse its edge-profile language or capsule projectiles; tweened primitive shapes are not acceptable.
- Target: wedge identity planned from the project's themes and existing designs (zine mixed media, stickers, grease
  pen, spray stencils, the city, corp vs cell), so each type's purpose reads at rest and in its action; animation at a
  high quality bar (anticipation, contact, follow-through, timing), not slide-style moves. Planning and key frames
  come first, for the designer's pick, before any animation build.

## 2026-12-01 Queued: design plan + mock-up renders for the HQ fight (HF1)
- Verbatim (user, art-pass session): "Heading to bed so I will see it in the AM. When that wraps queue up a similar
  design plan and mock up renders for the HQ fight."
- Art pass reading (designer asleep, not confirmed): "the HQ fight" = the Solace corp HQ boss fight (docs/design/
  campaign_b/HQ_BOSSES.md; AUTOCLAVE is the boss being prototyped: barrier, quarantine outline, seals, cleanse, three
  phases, bench assists). The other reading, the raid on the cell's own HQ, is not taken; the designer can redirect.
- Same shape as NW4: planning first (themes, what the fight does, two directions, beat-by-beat key moments, quality
  bar), then Godot key-frame renders. Starts after NW4 hands back; wedge identity builds on NW4's recommended direction,
  pending the designer's pick.

## 2026-12-02 City look fixes taken as an art slice (CY8), overnight, not merged
- Source: build session (port coordinator) asked the art pass to take the three look fixes from the CEN3 check (dark rock
  hills, map grade, zoom-road asphalt) under the standing lanes ("Art-pass owns the Godot look", 2026-10-19; A-041).
  Not a designer ruling: a lane handoff. Fast traffic at the jack-in zoom and generator changes stay with build (NEEDS line sent).
- Branch art/cy8-city-look from port-campaign-b 8786c0ce7; before / after sheet against the title plate for the designer's
  morning review; nothing merged before the designer's OK.

## 2026-12-02 RW2: C6b raid weapon glyphs (POD, ORBIT) taken from build, strike marker stays grease pen
- Source: build session (port coordinator) asked for two raid weapon glyphs in the RW1 grammar for the C6b weapons
  (prototype game-v2 21d854ab2, sync SY33): POD "Micro-Missile Pod", ORBIT "Strike Marker"; the device BEACON keeps its look.
  Lane handoff under the standing ruling "engage the art pass for any new art you need for those new items", not a new
  designer ruling.
- Build offered a sticker instead of its grease-pen strike marker on the marked cell; the art pass keeps grease pen, per the
  standing look rule "grease pen for paths and marks". Branch art/rw2 from e0e7c8fc1; brief docs/handoff/art_rw2/briefs/RW2.md.

## 2026-12-02 Designer rulings: netrun wedges (NW4), HQ boss fight (HF1), city fixes (CY8), jack-in zoom road (CY8B)
Designer's words, then what we do.

### Netrun wedges (NW4)
- "generally getting closer. I think individual icons need work, the animations need work, but your approach is better"
- Q1 Direction: "B Spray Stencil". Q2 spray stencils on the fight wheel: "Yes spray stencils" (exception to ART_BIBLE 1.2,
  like the doctrine wheel DV8). Q3 orientation: "Turn with the wheel". Q4 type word: "Hover only". Q5 NODE arcs (1 a side
  ours, 2 corp): "Yes". Q6 FIREWALL rail tick on shielded seams: "Yes for now". Q7 action lengths 0.5-1.0 s at 1x, halved at
  2x: "yes".
- "Make the changes, show me a panel of us taking a corp wedge and them taking one back. I envision a spray paint on it,
  and a wipe away effects."
- "Iterate the animation concepts, first textually with me for each type, then we can iterate the visuals."
- "For the icons: I would like to have them be 2D at rest, but 3D when executing its animation. For example on the turret,
  we would see the barrels tilt upward as the top does a little spin back and forth as if its readying its aim, then will
  fire seeing the barrels compress inward a little as the bullets fire outward toward their target. (also on the turret,
  it looks like a face so make the yes a line)" -> read as: the turret's two round "eyes" become one line (no face).
- "Let's do a textual review of each icon should be in 2D, in 3D, its animation, then we can iterate the visuals"
- Process: text review per type (2D rest / 3D in action / animation) before any per-type visuals; NW5 does only the
  static B board with Q2-Q6 applied and the take / retake panel.

### HQ boss fight (HF1)
- Q1: "Corp Boss = HQ Fight".
- Q2 direction: "I don't htink we have found our fight visuals yet. Lets do a textual concept review, then we can iterate
  the visuals" -> neither A nor B taken; text concept review first.
- Q3 marks colour: "Pink".
- Q4 seals: "Thinking more like a quarantined area with the biohazard caution sign like attached. Make it a hologram
  effect and corporate clean cut sharpness, not hacker styles" (reference: a yellow-and-black triangular biohazard
  warning sign; we draw our own in that language; Solace pink per Q3 is to be confirmed in the text review).
  Note: this is the corp's own mark, so holo is allowed (stickers never go holo; this is not a sticker).
- Q5 hub gauge: "No, the center hub stays normal. Why do we need a number to track held number? Its visually obvious".
- Q6 backdrop reacts to phase: "Backdrop as in the city? No not yet."
- Q7 shared frame: "What is the door frame? LIke the wheel border frame? No let's make that unique per boss, not Corp.
  Corp colors should be the only consistency."

### City (CY8, art/cy8-city-look d2b2c94ef)
- Hills: "Hills look better, approved".
- Map: "Map lighting is better, but agreed a bit hazy. Would like the same brightness but with the city a little sharper"
  -> keep the CY8 luma (~66), cut the haze: deeper blacks / more local contrast, crisper edges; streets still uncolored.
- Jack-in zoom road: "Let's try the camera tilt and see how it all looks" -> option A, as a capture for review, not merged.

## 2026-12-02 City map sharpness halfway; jack-in road 12 degree tilt (CY9 -> CY10)
- Asked: CY9's map is sharper but speckled; dial back halfway? Road: 12 degree tilt plus lowering the rock cut face
  under the street (default), or keep as is?
- Designer: "Map: Dial it back to your halfway point". "Street: do your 12 degree tilt" -> read as the offered default:
  a 12 degree tilt of the jack-in zoom camera plus the netrun kit's rock cut face (Strata) lowered or removed under the
  street at that zoom so the road shows. Other netrun poses keep the section look.
- Branch art/cy8-city-look; review capture before any merge.

## 2026-12-02 Corp netrun wedges act like yours (ruled in the build session, port DECISIONS 1664f78e8)
- Designer (to the art pass): "It should be a general all wedges act every round, and wedges under pointers execute their
  enhanced version (usually act twice or at double strength)." Ruled Option B in the build session: "I thought that was
  clear before. It will be clear and obvious every turn this way."
- Rule: every corp wedge acts once each END TURN; one under a pointer acts twice (two full activations). Replaces "a
  pointer on the corp arms its type". Prototype first behind a lever, then port sync. NW5 text review updated.

## 2026-12-02 CY10 review: netrun street road and cut, map saturation (CY11)
Designer's words, then the target state.
- Road: "Road is too cartoony road looking, dirty it up, add puddles, reflect light, etc. beautify it." -> grimy wet asphalt:
  grime / patch / crack variation, puddles that reflect the neon and windows, worn faded lane paint; not a clean flat strip.
- Cut: "For the underground cutouts, cut it from the camera perspective, so instead of the vertical slice through the earth
  which with our camera makes it look like 90 degree turn, we want it to be a straight down line. ... don't want our
  cutout effect to move the room position, and don't want that L-bend effect" -> the section cut reads on screen as a
  straight vertical line at the tilted camera (cut plane follows the view, no L-bend); room positions unchanged by the cut.
- Map: "is this a representative in game view of the city? Its so over saturated in the whites and greens". Then: the
  central park around Solace gets green variations and colour variation in bushes and trees; "for the highlighted raid
  paths we find a way to desaturate that some...so agressive" -> softer, less saturated path highlight, still readable.

## 2026-12-02 CY11 review: netrun road redo (CY12)
- CY11 road read as water (whole street a mirror, horizontal streaks, lane paint gone). Asked: "Redo the road with dry
  asphalt and only scattered puddles?" Designer: "Yes try the dry asphalt and scattered puddles that reflect light".
- Target: dry, grimy, lit asphalt with visible worn lane paint; reflections of the neon / windows only inside scattered
  puddle patches (well under half the road); no full-road mirror, no horizontal streaks. CY11 cut, park and paths kept.

## 2026-12-02 Netrun wedge (NW5) and HQ boss (HF2) concepts on hold
- Designer: "For the netrun wedges, I am investigating a new design for combat which would obsolete that work, so putting
  on hold till that comes back. Boss is sort of in the same boat."
- NW5 text review (4 questions) and HF2 text review (5 questions) stay open, unanswered; no visual iteration on either
  until the designer returns with the combat design. City: designer reviews CY11/CY12 then gives the merge OK.

## 2026-12-02 CY12 review: road puddles and lane lines (CY13)
- Designer: "Vlump the puddles into big blobs, make the reflections fuzzy a little and address the lane lines as you
  suggest" ("vlump" read as "clump").
- Target: puddles merged into a few big irregular blobs (not many small speckles); reflections inside them slightly
  blurred / soft, no blocky rectangles; lane lines less tidy and less busy: fewer marked lanes, uneven worn dashes with
  grime over them, not crisp evenly spaced white bars across every lane. Dry base, coverage ~10-25 %, no streaks kept.

## 2026-12-02 CY13 review: city work approved to ship after two fixes (CY14)
- Designer: "smooth the puddle edges and dim the near edge line, then good to ship"
- Target: puddle edges smooth (no stair-stepped / pixel-blocky outline on the mask or the reflection), near road edge
  line dimmed to match the other worn lines. Then the city work on art/cy8-city-look (CY9-CY14: map grade halfway, park
  greens, softer raid paths, camera-aligned cut, 12-degree tilt, lot road) is approved to ship: hand to build as READY.

## 2026-12-04 FW1 review: four-wedge cards and wheel (FW2)
Designer, verbatim:
"1. Cards: No way to find a way to make the existing card sticker approach look like the current stickers. I want to keep
our punkrock netrunner hacker vibe.
2. For the wedge-wheel design, I like the clearness of the inner arcs on the prototype. Can we make it grease pen though?
Its clear what is happening. How we tag things, track statuses, values, health, icons, etc are all fair game to change.
We just need their info somewhere and recognizable.
3. So let's see how you might adapt your last round of wedge design here."
Target state:
- Cards: the four-wedge card faces are built in our existing in-game card-sticker look (the punk-rock netrunner hacker
  sticker the game uses today), carrying the four-wedge info. Not the FW1 clean UI plates / paper slips.
- Wheel: keep the prototype mock's inner arcs through the hub (not FW1's ring lanes), redrawn as grease pen. Tags,
  statuses, values, health and icons may be redesigned freely as long as each piece of info is present and recognizable.
- Wedges: apply the NW5 Direction B (spray stencil: ours on torn paper with acid overspray, corp a clean printed plate)
  to the twelve four-wedge wedges (ATTACK, DEFEND, HEAL, STATUS).
- Signature correction from the four-wedge session stands (VIRUS, REFLECT etc. are common signature cards).

## 2026-12-04 FW2 references corrected by the designer (cards = slap stickers, wedge fill = DV8 spray)
- Designer: "those are not the current sticker cards..." then, on the in-game netrun hand
  (D:/rc_tmp/port_b/js1/netrun_boss/f00000014.png, the "STICKERS / Slap Stack" page): "yes, those are the stickers (slap
  stickers)". -> Four-wedge cards use the slap-sticker look: hot-pink die-cut burst stickers, white cut border, heavy white
  outlined name, small type tag, cost coin, icon poking out, number chip, tilted on a lined notebook page. Not
  assets/cards/face_*.png, not the benday concept, not FW1's plates.
- Designer, showing the DV8 doctrine wheel sheet (D:/rc_tmp/critic/dv8/dv8_sheet.png): "and I thought we were using this art
  style for the wedge fill?" -> four-wedge wedges use the DV8 fill: torn-paper wedge, multicolor watercolor spray with
  speckle and drips, black stencil icon, marble notebook ground, splatter hub. Replaces NW5's green-acid fill. Corp side
  default: clean printed plate (to confirm).

## 2026-12-04 FW2 review: four-wedge stickers, background, our vs corp wedges (FW3)
Designer, verbatim: "for the stickers we should find a way to make the 4 categories in obvious places. Since the sticker
is round, we could distribute them around the edge. Looking to have attack in the same spot on each sticker, etc
Also ditch the composition notebook cover background.
Be sure to utilize grease pencil in addition to the paint stencil. And recall that the corporate wedge should be a clean
crisp clinical design and font, while our netrunner versions are chaotic and paint and stickers and pen"
Target state:
- Card stickers: the four category marks (ATTACK, DEFEND, HEAL, STATUS) sit around the sticker's edge, each at a fixed
  position that is the same on every card (not a row of tiny marks under the name).
- No composition-notebook marble behind the wheel.
- Our wedges: DV8 paint stencil plus grease pencil marks on them; chaotic: paint, stickers, pen.
- Corp wedges: clean, crisp, clinical design and font.
- FW2 questions 1-5 not answered; defaults stand for now.

## 2026-12-04 FW3 review: card badge layouts, powers, empty categories (FW4)
Designer, verbatim, answering the FW3 questions:
"1. Van [Can] we try a bunch of configurations. NW/NE/SE/SW, star pattern with top point being cost. Our positioning of
words, cost and the actual shape can change, but want to keep it yo [to] a minimalist style
2. Whats that specific power description? We need to find a home for power buffs that wont love [live] on the wedges.
Generally if a power changes a card, then that card should just be updated, no extra symbols. If the effect is added
then just let the effect happen
3. No badge at all
4. Wait to address after the rework. Hope is we dont protride [protrude] beyond a sticker area
5. Yes"
Target state:
- Cards: a set of category-badge layouts to compare (corners NW/NE/SE/SW; a five-point star with cost at the top point;
  others), with free placement of name, cost and sticker shape; minimalist.
- MOMENTUM (power, per the four-wedge rules: FOLLOW-UP gives two more actions instead of one): powers get a home that is
  not on the wedges. A power that changes a card updates that card's face (e.g. FOLLOW-UP x2 printed), no extra symbol;
  a power that adds an effect just plays the effect.
- A category the card does not touch: no badge at all.
- Badges should stay inside the sticker's footprint (overlap in the hand revisited after the rework).
- Corp wedges: no pen marks, fully clean.

## 2026-12-04 FW4 review: clover card layout chosen, variations next (FW5)
Designer, verbatim: "1. Agree C with D numbers 2. Iterate a bunch of ideas that generally maintain the clover layout but
different ideas. Like different shapes for each clover leaf, layered over a spiky circle, etc 3. Rail 4. Yes 5. Yes"
Target state:
- Four-wedge card = clover layout (option C: each lobe is a category, fixed place, coloured only when the card touches it)
  with D's numbers only (one big number or word per lobe, no glyph plates).
- Next: many clover variations (a different shape per leaf, clover layered over a spiky / burst circle, etc.).
- Powers live on the rail at the edge of the hand's notebook page.
- Dropped from the face: the icon above the sticker, rarity dots, slot number.
- Real per-category text for DRAIN and VIRUS (and the other cards) comes from the four-wedge session.

## 2026-12-04 FW5 review: stacked-sticker clover, leaf shapes, unique stickers (FW6)
Designer, verbatim: "1. I like 9, but the shapes need more work to look right. I think they are supposed to be a sword,
ahield [shield], spike ball, and cross. The sword and shield dont quite read enough
2. None of them. Lets make the range and spike cards unique. Then for follow up just have a big x2 or x3 or whatever. No
need for a special tag
3. See 2. Lets give them unique stickers.
4. Yes
5. See comment 1. Maybe some rotation? Or overlap?"
Target state:
- Card = variation 9 (each leaf its own small sticker, stacked). Leaf shapes: ATTACK a sword, DEFEND a shield, STATUS a
  spike ball, HEAL a cross; sword and shield must read clearly (try rotation and overlap).
- No centre chip / tag for a non-category effect. RANGE and SPIKE get their own unique stickers (not the clover).
  FOLLOW-UP shows a big x2 / x3 (the repeat count), no special tag.
- Shortened lobe words (CLEAN, WOUND) accepted.

## 2026-12-04 FW6 addition: cyberpunk-hacker leaf shapes, less solid colour
- Designer, verbatim: "Can you consider some clover leaf shapes in a cyberpunk hacker style of shapes? And maybe also a less
  solid color approach?"
- Target: alongside the sword / shield / spike ball / cross arrangements, cyber versions of the four leaves (data blade,
  hex firewall shield, malware orb, circuit patch cross; chamfers, pixel steps, traces) still readable as the four
  categories, and leaf fills that are not flat solid colour (halftone / dither, spray gradient, scanlines, neon outline,
  stencil, glitch offset without red). Sheet fw6_cyber.png.

## 2026-12-04 FW6 review: not cyberpunk enough; reference emblems; shape picks (FW7)
Designer, verbatim (with a reference sheet of four emblem ideas: 1 "Netrunner's D-Pad", 3 "Broken Seal" sticker-bomb,
5 "Ritual Circuit", 9 "Katana & Guard"; copy at D:/rc_tmp/critic/fw7/designer_ref_emblems.jpg):
"Still not getting cyberpunk vibes. What do you think about these options?
As for shapes I like: Sword: S3 buster sword like / Shield: A / Status: S1 / Heal: S1 / Spike: S3 status symbol /
Range: none of them. Maybe a set of three wedges side by side with the wedges getting slightly smaller from left to right?
None of the color effects read. You didnt try very hard on the cyber ounk themeing."
Target state:
- Card leaves rendered with real cyberpunk material, as in the reference: bevelled / enamel-and-chrome emblems, dark
  metal hub, emissive neon rims and glow, circuit traces, hazard stripes; not flat vector fills. FW6 fills rejected.
- Shapes: ATTACK = a buster sword (big wide notched blade, from FW6 S3); DEFEND = the heater shield of arrangement A;
  STATUS = the S1 virus orb; HEAL = the S1 patch plus. SPIKE card = the S3 status symbol (spiked chip orb / star) as its
  sticker (our reading). RANGE card = three wedges side by side, getting slightly smaller left to right.
- Reference colours put ATTACK in red; red stays reserved (standing rule), so ATTACK keeps a non-red hue unless the
  designer rules otherwise.

## 2026-12-04 Designer: red is allowed (ATTACK on the four-wedge cards)
- Designer, verbatim: "Why is red so taboo? I am fine with red"
- Where the reservation came from: red was kept as the one danger / harm signal (HARM_INK #AB2E22 for damage and
  refusals, red ring = danger / locked, raid TARGET CAPTURED, a refused card's cost circle pulsing red), so it would never
  be confused with decoration; the Prism beam was the only exception (2026-12-01).
- Now: ATTACK on the four-wedge cards and emblems is red (neon crimson), as in the designer's reference. Keep it visibly
  apart from the HARM red so damage marks still read. Whether red is lifted everywhere else is not ruled yet (ask).

## 2026-12-04 FW7 review: D-pad emblem cards, sword up, RANGE / OVERCLOCK symbols, paint + stencil (FW8)
Designer, verbatim: "1. D pad but rotate sword to pointed up
2. Reach is meant for the wedges to be edge touching like they are in a wheel to indicate we can reach further. Reach and
number should go on the wedge wheel symbol not separate words
3. Overclock should be circular arrow symbols. Wide and oroborous like.
4. Now lets iterate that sticker concept pulling in the paint splat, dripping, etc into our solid colors. Stencil art for
the lettering and numbers
Answers: 1. Yes 2. Shorten, maybe rotate with sword? 3. Yes 4. Yes 5. As is"
Target state:
- Card = FW7 composition 1 (D-pad) with the sword pointing UP (ATTACK at the top); the other arms follow the reference
  (HEAL right, DEFEND down, STATUS left). Sword words shortened and running along the upright blade.
- RANGE = three wedges edge to edge like a slice of the wheel (a fan), with REACH and the number ON that symbol; no
  separate word plate.
- OVERCLOCK = wide circular arrows, ouroboros-like (an arrow loop eating its tail).
- Emblems become the sticker concept: keep the emblem shapes and solid category colours, add paint splat, drips and
  spray into them; all lettering and numbers in stencil type.
- Dropped: the BUFF / SIGNATURE tag under the name. Unique-sticker colours OK. ATTACK crimson #ff2a5f as is.

## 2026-12-05 FW8 review: paint rejected; textures, no words, three parallel tracks (FW9)
Designer, verbatim: "Nope this isnt it. Can we try more color textures instead? Dots, caution lines, zine styles.
Our goal is to not have any words on the sticker beaides [besides] the title and numbers. Ditch the plus signs, we will
only add negative signs if needed. Long term I want the titles to be stylized words too. Rotate the sword icon to be 45
degrees. Add a circle around the dpad area, icons can extend beyond it.
We are looking for several different sub solutions at the same time. Icon shape and positions, color and texture, and
words and lettering."
Target state:
- FW8 paint / drips / spray rejected. Fills explore colour textures: halftone dots, caution / hazard stripes, zine print
  styles (photocopy grain, risograph, cut paper, ransom-note).
- On the sticker: the title and numbers only. No lobe words (an effect that is a word today becomes a pictogram or a
  number). No plus signs; a minus sign only where a value is negative.
- Long term: each title is a stylized word (logotype).
- D-pad: sword rotated 45 degrees; a circle around the D-pad area, icons may extend past it.
- Work in three independent tracks presented side by side, so each can be picked separately: (1) icon shapes and
  positions, (2) colour and texture, (3) words and lettering.

## 2026-12-05 FW9 review: card look locked per track; pictogram rulings (FW10)
Designer, verbatim: "Agree with your defaults for 1 - 4.
5. Heal self: just a heart. Same status: just an equals sign. Has block: just shield. Immune: just no sign. Still hurt:
same as wounded. Hurt foes: sword icon. All foes: a circle with 6 slices. Draw: rectangle with plus sign(its own
outline). Make sure all icons have the black outline same as stenciled numbers"
Locked (FW9 defaults): layout A (ring the icons break, sword at 45 degrees pointing NE); fine halftone fill for all
categories; stencil numbers; sticker-bomb tag titles for all cards.
Pictograms: HEAL SELF = a heart; SAME STATUS = an equals sign; HAS BLOCK = a shield; IMMUNE = a "no" sign (circle with a
slash); STILL HURT = the same icon as WOUNDED; HURT FOES = a sword; ALL FOES = a circle cut into 6 slices; DRAW = a
rectangle (card) with a plus sign, in its own outline. Every pictogram carries the same black outline as the stencil
numbers.

## 2026-12-05 FW10 review: clover rework, pictogram audit, non-clover sheet, power shapes, NOW marking (FW11)
Designer, verbatim: "1. Overall clover is still not good. Lets up the size of all the icons so they overlap slightly, make
the center part black zine style pattern, ditch the doad [D-pad] circle. Make the card lettering slanted from bottom left
to top right direction across the middle of the center black area overlapping the icons if needed.
2. explain each of the abilities that have a new pictograph. We can dramatically consolidate or eliminate most of them i
think, but i want to understand the purpose first. Generally we can rely on card title plus the numbers on each leaf to
be good enough
3. Designer rulings are good.
4. Overclock needs a giant number like the others in the middle not some random sticker tag.
5. You suddenly show timebomb, salvo, etc as unique non-clover cards. Please out [put] all non-clover cards as one full
sheet so i can review.
6. Powers can have their own unique family, but a stop sign is bad. Can you spec up shape options? Silhouette of rebel
fist, battery, arcing tesla coils, etc.
7. Not sure now cards need their own type. We likely need to find a way to indicate that its different on the clover,
maybe title color and center background color. Iterate aome [some] ideas."
Target state:
- Clover: all four icons bigger, overlapping each other slightly; the centre a black disc with a zine pattern; no ring /
  circle round the D-pad; the title slanted bottom-left to top-right across the middle of the black centre, overlapping
  the icons where needed.
- Pictograms: the eight ruled ones stand. The 26 proposals are explained to the designer before any are kept; the
  default is title + leaf numbers, few or no extra pictograms.
- OVERCLOCK: a giant number in the middle (like RANGE and SPIKE), not a tag.
- One sheet with every non-clover card, for review.
- Powers: their own sticker family, not an octagon / stop sign; shape options (rebel fist, battery, tesla coils, ...).
- NOW cards: probably not their own family; mark "plays now" by title colour and centre background colour; iterate.

## 2026-12-05 FW11 review: clover pile order, power symbol, NOW mark, grease-pen cost, non-clover icons (FW12)
Designer, verbatim (with a reference sheet of computer power symbols, copy at D:/rc_tmp/critic/fw12/designer_ref_power_symbol.jpg):
"Pile on size and clustering, but the overlap order is sword and shield over status and heal, all over black center. So
black center behind all. Halftone is good.
For power cards lets do a big computer power symbol.
Now symbol of the double >> is good. Put it in top right corner
Cost is a grease pen in top left.
Pictograms, still reviewing.
Non clover cards: 1. Delay, stopwatch 2. Bomb, dynamite with lit fuse 3. Hot, flame 4. Battery: a battery 5. Balst
[Blast]: explosion 6. Salvo: ground explosion with several missile still falling into the explosion from a top left angle
7. Momentum: isnt this a power card? 8. Haywire: exposed wires with mini lightning bolts 9. Lockon: targetting aim
10. Payload: biohazard symbol 11. Detonate: remote detonator with big red button 12. Bootstrap: boot 13. Fortify: steel
riveted shield 14. Anvhor [Anchor]: anchor 15. Nudge quarter wheel with turn arrow around the arc 16. Paint: paint brush
17. Blackout: black light bulb 18. Puppet: puppet X angled with thick strings hanging down
I missed some, so can you vonsolidate [consolidate] what I missed so I can review those 19. Triage: first aid kit"
Target state:
- Clover: icons bigger and clustered tighter; stacking order sword + shield on top, virus orb + patch plus under them,
  the black halftone centre BEHIND all four. Halftone centre kept.
- POWER cards: a big computer power symbol (circle broken at the top with a vertical bar) as the sticker shape.
- NOW cards: the double chevron ">>" in the top right corner (replaces the acid-centre idea as the mark).
- Cost: a grease-pen number in the top left of every card.
- Non-clover icons as listed (TIME BOMB = dynamite with a lit fuse). MOMENTUM is a power card (yes: POWER in the card
  data), so it takes the power symbol.
- Not covered by the list (art pass default proposals, for the designer to review): FIRE NOW, FIRESTORM, SCRAMBLE,
  OVERDRIVE, STAND DOWN. RANGE fan, OVERCLOCK loop, SPIKE star keep their shapes.
- Pictograms still under review: no proposal pictograms on leaves.

## 2026-12-05 FW12: the five proposal icons ruled
Designer, verbatim: "1. Firenow: card shapped as the Now symbol >> 2. Firestorm: wall of flame 3. Scramble: show some
mockups 4. Overdrive: agree with tachometer 5. Standdown: agree white flag"
- FIRE NOW: the sticker is shaped as the NOW ">>" chevron. FIRESTORM: a wall of flame. OVERDRIVE: tachometer in the red.
  STAND DOWN: white flag. SCRAMBLE: open; four mockups (fw12_scramble.png) for the designer to pick.

## 2026-12-05 FW12 review: pictogram set ruled, card layout (8 positions), non-clover fixes (FW13)
Designer, verbatim (with a detonator reference image, copy at D:/rc_tmp/critic/fw13/designer_ref_detonator.png):
"Pictogram: 1. Move good 2. Cleanse good 3. block heals good 4. Return good 5. See good 6. Turns into: None are good.
make into wedge shape with wedge Icon on the wedge. Tempted to make these a unique card style that is just the wedge
shape, color, and icon. Disabling a wedge type is the same, just grayed out. 7. Mark good 8. Again good 9. Now good
10. Spill: not good. rework a couple options (if still applicable to keep) 11. Per break: I think remove and just make it
a again symbol 12. What is dmg/hits? I think just a "+" next to your symbol there will work, unless its plus per attack,
then make it the + with the sword icon 13. Reach: I don't think I want an icon for this, but if we do we make it same
shape as the unique Range card 14. Take/Taken good 15. Bounce: make it parabolic like a bouncing ball, one full arc and
starting the next one 16. Jam: Audio mute symbol 17. energy good 18. buff/debuff good 19. spreads/carries on: its ok,
not great 20. needle: make it an arc (like looking at a zoom in on the wheel) with the needle icon on the outside 21. I
don't think I want status and virus to be synonamous. The icon is good for status, matches our clover symbol. Maybe
biohazard for virus? 22. late/wait good 23. stays: looks like needle. Lets make it a stop sign. make sharp so doesn't
read as circle 24. survives: Don't like the life ring, and hoping we remove this entirely.
Show me all the cards that use the above symbols and number them. I want to review each on in context.
1. Scramble: B 2. Grease pen color: Navy Blue, no circle around it, make it bigger 3. Black circle: This circle size
looks good 4. Fire now: Yes no redundant corner >> 5. Power Number: Center and bigger. 6. Title Size: increase the size
of all titles. On the clover is can go the entire black circle diameter 7. Clover numbers: put them at the 12, 3, 6, and
9 o'clock positions. So now the clover and card design is as follows: NW: Card Cost in Navy Blue grease pen (no circle)
N: Attack Number and Icon NE: Now or Delay symbol (no symbol means will actu [act] during send it normal phase) E: Heal
Number and Icon SE: Multiplier number for how many times this will activate S: Shield Number and Icon SW: Duration (not
used often, but good to have for future design). Will be the number of turns it is active for W: Status Number and Icon
8. Non clover cards: 1. Delay good 2. Hot good 3. Blast good 4. Haywire: Just the top outside lightning bolts, remove
the middle and bottom one. Then ensure everything is attached so its one single sticker, nothing detached, title
included. 5. Range good 6. Overclock good 7. Time bomb good 8. Salvo: Mostly good, but ensure the missiles are not
detached 9. Lock on good 10. Payload: Can we add black internal lines to the biohazard symbol to make it read more?
11. Detonate: Red button on the front of the detonator (see attached for sinpiration). Except I want ours to stay more
orthographic head on view, not isometric view. 12. Battery, make it vertical not horizontal 13. Bootstrap: Make it more
like a military boot, and add some laces untied 14. fortify good 15. firenow good 16. spike: do we need the black
circle? ditch it 17. Firestorm good 18. Paint: Can it just be a wide paint brush, pink paint is good 19. Blackout:
ditch the black light beams. Move the title up some so we see the bottom of the lightbulb screw at the bottom underneath
20. Scramble: use our chosen option B. Ensure its all attached. 21. Nudge: change arrow shape color to cyan 22. Anchor
good 23. Overdrive: Don't make complete circle just the pacman shape (mouth open down). Add different color bands
(green, yellow, red) 24. Puppet: Stop the strings at the Title, otherwise good 25. Triage: Center the number/icon. Can
overlap the + on the picture 26. Stand down good 27. Generally we need to size everything so the NOW symbols are
attached and roughly the same spot when stickers are lined up on a row"
Target state (summary):
- Card layout, eight fixed positions round the centre: NW cost (navy-blue grease pen, bigger, no circle); N ATTACK
  number + icon; NE NOW (>>) or DELAY (clock) symbol, none = acts in the normal SEND IT phase; E HEAL; SE multiplier
  (times it activates); S DEFEND (shield); SW duration (turns active, rare); W STATUS. Clover leaf numbers at 12 / 3 / 6 /
  9 o'clock. Titles bigger; on the clover up to the full black-centre diameter. Centre size as FW12. Power number centred
  and bigger. FIRE NOW has no extra corner >>. NOW marks sit attached, at the same spot across a row.
- Pictograms kept: MOVE, CLEANSE, BLOCK HEALS, RETURN, SEE, MARK, AGAIN, NOW, TAKE, ENERGY, BUFF / DEBUFF, LATE / WAIT;
  SPREADS kept for now ("ok, not great"). Changed: TURNS INTO = a wedge shape in that type's colour with its icon (maybe
  its own card style; a disabled type = the same, greyed); SPILL reworked (2-3 options, if still needed); PER BREAK
  removed, use AGAIN; DMG = a plus next to the symbol, or plus + sword icon if it is per attack (see open question on
  plus signs); REACH preferably no icon, else the RANGE fan shape; BOUNCE a bouncing-ball parabola (one full arc, the next
  starting); JAM an audio-mute symbol; NEEDLE an arc (zoomed wheel rim) with the needle icon outside; STATUS keeps the
  virus-orb icon, VIRUS becomes a biohazard; STAYS a sharp-cornered stop sign; SURVIVES: life ring rejected, designer
  hopes the effect is removed.
- Non-clover fixes as listed; SCRAMBLE = option B.

## 2026-12-05 Designer: plus sign meaning, red lifted everywhere, TARGET ALL, SPREADS rework
Designer, verbatim: "1. Damage Icon: This is why I didn't want plus signs for normal stuff. +Spike or +Sword icons
should indicate I am increasing the damage by the amount of hits or attacks on this wedge. make sense?
2. Lift he [the] red rule. 3. Target all: Ok 4. Split [SPREADS / CARRIES ON]: rework it, show me options"
- Plus sign: never on a plain value. "+" only joined to the SPIKE or SWORD icon, meaning damage grows by the number of hits
  / attacks on this wedge (per-hit bonus). Consistent with the no-plus ruling of 2026-12-05 (FW8 review).
- Red: the reservation is lifted everywhere (supersedes 2026-12-01 and the 2026-12-04 ATTACK-only exception). Red is a
  normal palette colour now; damage / danger marks no longer own it.
- TARGET ALL: the six-slice circle for both ALL FOES and ALL YOURS is OK.
- SPREADS / CARRIES ON: rework, options to the designer.

## 2026-12-05 FW13 review: layout scope, NE activation marks, pictogram fixes, 61-card read-back (FW14)
Designer, verbatim below (also kept as docs/handoff/art_fw1/FW13_DESIGNER_REVIEW.md, the file the four-wedge session reads).
Art target: N/E/S/W slots only on clover cards; non-clover cards centre their number + icon. Every card has an NE mark:
NOW, player activation, enemy activation or delayed activation. Stencil numbers and icons get a slight spray (partly
transparent). Pictogram, card-art and per-card changes as listed. Rules points (merges, new behaviour, unknown cards) go to
the four-wedge session; art waits on their answer for those.

Sheets reviewed: D:/rc_tmp/critic/fw13/ (layout, pictos, context 1-61, non-clover, hand).

1. For the 8 position layout, the N,E,S,W directions only apply to the clover style, For the non-clover style, they will just say centered with their number-icon.
   1. Thinking about it, let's add a player activation and enemy activation icon. This will mean every card gets something in the NE corner (NOW, Player Activation, Enemy Activation, Delayed Activation)
2. Pictorgrams:
   1. Redrawn are good except: Stays (Lets try a stop hand like the crosswalk hand). Sword-per-hit (there is a random line connecting the + and sword, remove that)
   2. Spill: None of those options work. Can you try the cup tilted over and a drip falling?
   3. Spreads/Carries on: None are great. D is decent, but the bottom arrow just needs to be a circle like an origin point.
3. Cards in Context Review: Going to state what I see back to you and if I am off we didn't do a good design job.
   1. Drain: Cost 1. Attack will heal you, Heal will damage, Shield will heal on block, and status target wedge statuses will swap with neighbors
   2. Virus: Cost 1. Attack increases by 1 (we should change this to a virus icon instead of 1), Heal cleanses virus, Shield blocks virus, and Status doubles the Virus status it applies.
   3. Jam: Cost 1. Attack increases by 1 (we should change this to jam icon), Heal cleanses jam, Block stops Jam, Status applies double jam stacks.
   4. Mark: Similar to Virus and Jam. Use Mark symbol on attack.
   5. Reflect: Cost 1. Attack gives us block for dmg done, heal will spill over, defend will return damage to attacker for what's blocked, status will bounce the statuses of its targets to its next neighbor.
   6. Recycle: Cost 1. Power card. Buffs return to you. (Likely needs a x1)
   7. Probe: Cost 1. Attack draws a card, Heal draws a card, Shield draws a card, Status tells you the next spin location.
   8. Deep Scan: Cost 1. Power Card. Always see next spin location.
   9. Turret Mode: Cost 1. Attack dmg plus 1, heal/defend/status wedge turns into attack wedge. (This, field medic, wall mode, and signal mode should all be the new unique change wedge card, not clovers. This means we lose the attack wedge +1 on attack wedges, I am ok with that)
   10. Field Mode: see turret mode
   11. Stand DOwn: Cost 1. Now card. Change wedge into defend card. (how is this different from the wall mode? Combine the two, change to change wedge unique card, and name it Wall mode)
   12. Wall Mode: See turret mode and stand down
   13. Signal Mode: See turret mode
   14. Kill List: Cost 1. Power Card. Mark statuses stay and don't get used up (Pretty sure its supposed to be only the first one, so let's add a x1 next to stay icon)
   15. Paint: Cost 1. Now card. Add 2 mark. (The card picture isn't working. Maybe a spray can painting a Mark Target Icon?)
   16. Execute: Cost 1. Only usable on Attack wedges. Heals for damage caused, if its marked and we take it? (This one is confusing. I suggest we change this to a NOW card, and it only works on wedges below 3 HP (placeholder value), and it kills them outright, no healing. Icon should be just be "<3 [Heart Icon] [Take Icon]"
   17. Overclock: Cost 2. Target wedge activates +1 time.
   18. Delay: Cost 1. Activates during Delay phase. Target wedge will act again but during the Delay phase.
   19. Salvo: Cost 2. Target wedge will increase its damage for every buff it has (not sure we need the repeat icon)
   20. Belt Feed: Cost 1. Power. Something is repeated for free? (I know its overclock first played free, but this icon set doesn't read that way. May just have to be "Overclock (x1): [New Line] 0 [Energy Icon]". Got better idea?)
   21. Momentum: Cost 1. Power. Something is repeated three times? (Again I know what its suppsoed to be, but this doesn't read as follow-ups are x3 instead of x2. Maybe "Follow-up: [New Line][strike-through]x2[End Strike-through] x3")
   22. Rampage: Cost 1. Attack wedge gains another activation, only usable on attack wedge. (Is this just a cheaper attack-only overclock?)
   23. Blast: Cost 1. Usable only on attack wedges. Gains 1 damage for every target hit, hits all enemy wedges. (We may only need the +sword and can just put it next to the target all wheel in the center)
   24. Feedback: Cost 1. Power. Gain 1 damage on every attack? (This doesn't read as what it is supposed to. We need a corporation symbol and a friendly fire icon. What do you think would work?)
   25. Range: Cost 1. Extend range on wedge activations by 1.
   26. Wide Band: Cost 1. Power. All wedges have +1 range. (Would like to change icon to range card shape)
   27. Breach: Cost 1. Power. Every takedown acts now. (I'll be honest it took me a little to decipher what this meant. Maybe we use the new player activation icon)
   28. Spoils: Cost 1. Power. Gain 1 energy on every takedown.
   29. Exposed: Cost 1. Power. Jammed Takedowns...take 1 damage? (Not clear. Just a "[Jammed Icon] [Plus Damage Icon]")
   30. Countermeasure: Cost 1. Only works on shields. Blocking will jam the attacker.
   31. Blackout: Cost 1. Now. Cause 1 Jam. (Center the Jam icon. Remove the number)
   32. Scramble: Cost 1. Now. Cause 1 Jam? (Wrong read. Need to center the icons and change to "[Jammed Icon] [Spread Icon]")
   33. Battery: Cost 0. Now. Gain 1 energy (Remove the number, just the icon)
   34. Surge X: Cost X. The wedge played on gains value increase equal to the remaining energy. (ditch the energy icon in the middle)
   35. Capacitor: Cost 1. Power. Energy Holds.
   36. Overdrive: Cost 0. Now. Gain 2 energy. (We don't have an exhaust symbol. Candidate for adding to the SW corner when made)
   37. Hardwire: Cost 2. Power. Buffs Hold.
   38. Cascade: Cost 1. Target wedge will carry its activation to the target beyond the target size, and target wedge value is +1. (I think I want the carry on symbol next to each 1, so repeated NESW. Actually let's make this a unique card since it acts the same on every type)
   39. Carrier: Cost 1. Power. Virus carries. (which isn't accurate, the virus spreads on death. So better being "[Virus icon][Carry icon][Taken icon]")
   40. Aim: Cost 1. Move needle to target wedge. (We can make this a unique since it acts the same on every wedge. Actually looking at Lock-on, I am not sure what AIM does.)
   41. Lock-on: Cost 1. Add needle to target wedge. (Not sure this is right either. It makes a friendly only needle, and is only different from overclock as it synergizes with needle effects)
   42. Focus: Cost 1. Power. Needles do 3 activations instead of 2.
   43. Payload: Cost 1. Now. ?? (We should put the Virus symbol and Now symbol)
   44. Incubate: Cost 1. Power. Virus carries, which I think means it doesn't tick down.
   45. Amplifier: Cost 1. Power. Add 1 extra status every time you apply it
   46. Time Bomb: Cost 1. Delayed. Activates twice in delayed activation phase? (This is not reading as it behaves. Need a next turn icon, then "[Current turn icon] 0 [New Line] [Next Turn Icon] x2")
   47. Detonate: Cost 1. Now. Delayed activation happen now?? (nothing to read really. I would want "[Delay icon][Now icon]")
   48. Deadline: Cost 1. Power. Delay turn +1? (I think we want the delayed phase icon top right and "x2")
   49. Fortify: Cost 1. Now. 3 Shield. (move icon to center, remove the stays. The block doesn't stay it just is on the wedge at activation and is removed at start of turn)
   50. Bulwark: Cost 1. Power. Block carries.
   51. Solder: Cost 2. Power. somethign carries? (I don't know what this pwer card does, so truly have no idea how to fix it)
   52. lifeline: Cost 1. Power. 1 something (I don't know what this power card does, so truly have no idea how to fix it)
   53. Bootstrap: Cost 0. Now. Draw 2 cards (Move picture laces to the right along boot top edge)
   54. Fire now: Cost 1. Now. Target Wedge Activates now.
   55. Spike: Cost 1. Now. 2 attack (Move number + icon to center of picture)
   56. Firestorm: Cost 1. Now. 1 Attack on all enemy wedges. (Move number and icon to center with target all)
   57. Nudge: Cost 1. Now. Move wheel 1 step. (This is unique, and I make assumptions based on the picutre not the icon)
   58. Anchor: Cost 2. Now. No spin? (Need an icon here I think)
   59. Haywire: Cost 1. Now. No idea. (Nothing to read. I may be ok if the player just has to learn what haywrie is, like nudge, anchor, fire now, etc)
   60. Puppet: Cost 1. Now. No idea. (How is this different from Fire now? I think this is meant to make a corporate wedge act on our side for the turn. So "[Corp Wedge icon] -> [Player Wedge Icon]")
   61. Triage: Cost 1. Now. Heal for 3. (Why weakest, can't we just target it?)
4. For the numbers and icon in the stencil format, can we add a slight spray paint effect to it? So some pieces will be not fully opaque.

## 2026-12-05 Four-wedge card rulings after the FW13 read-back (ruled in the four-wedge session; relayed)
Source: four-wedge branch docs/DECISIONS.md "2026-12-05 — Four-wedge card rulings after the FW13 read-back" (verbatim
there); v14 CARD_FACE_TEXT regenerated, 65 cards. Art consequences:
- STAND DOWN removed. WALL MODE goes on any wedge, ours or the corp's (change-wedge card style).
- EXECUTE: NOW card, only on a corp wedge under 3 health, takes it. Icon per the designer: "<3 [heart] [take]".
- RAMPAGE kept: take, then again (per wedge it breaks).
- LIFELINE kept as a power, new effect: +1 integrity shield for this fight (no life ring).
- PUPPET kept; designer to art: "[Haywire icon]: [Now icon]".
- OVERDRIVE: +2 energy, exhausted when played (first exhaust card; SW exhaust mark needed).
- TRIAGE: targeted, heal 3 on one of your wedges.
- TURRET MODE: no +1 on ATTACK; a change-wedge card cannot go on a wedge already of that type.
- FORTIFY line is "3 BLOCK" (no "stays").

## 2026-12-05 FW14 review: marks and spray approved, NOW points down, corp / rebel icons, per-card fixes (FW15)
Designer, verbatim below (also docs/handoff/art_fw1/FW14_DESIGNER_REVIEW.md). Approved: the activation-mark family, the
spray stencil lettering. Mark set now: NOW = double chevron pointing DOWN (FIRE NOW card reshaped to it); CURRENT TURN =
down arrow; NEXT TURN = >>; PLAYER = >; ENEMY = <; DELAYED = stopwatch. FIRE NOW and powers carry no NE mark; REFLECT,
DRAIN, COUNTERMEASURE get the ENEMY mark. STAYS plain hand. DEADLINE may show +1. AIM and AMP become unique cards.
Open: the corp icon (tie person vs building) and the rebel fist touch the standing no-people / no-hands rule; asked.


1. I like the activation marks
2. I like the spray effect stencil lettering
3. The current turn, next turn, etc icons may run into issues sharing the >> with NOW. Wondering if we change Now to be >> but pointing down. Then our current turn is down arrows, next turn is >>, player activation is still >, enemy is <, and delayed is the stopwatch. It would involve changing the Act NOW card to the updated symbol.
4. Spill icon is bad. Let's use this one attached.
5. For the corporate icon, how about the hex person in a tie or this building instead?
6. Rebel fist for player, see attached
7. range icon, make the left wedge taller, and the right wedge smaller, so it matches the card shape better
8. Feedback, maybe its just Corp target Corp. None of your icons were working, and I didn't come up with a better option
9. Belt Feed: I like the overclock word one. But think we move the (x1) to after the energy symbol
10. Paint picture is still weak. I added a reference for the spray can we should mimic. Target symbol is fine, just the can and spray of paint is weak.
11. Salvo: Maybe more like "[Repeat icon] / [Buff icon]"
12. Blast: Similar to salvo, add the "/" for the "per" part
13. Scramble: Why does the icon have a border box around it and hides the card picture? Remove that bordered box
14. Aim: Is a card that does the same on every wedge. I recommend we make it a unique card art then
15. Amp: is a card that does the same on every wedge. I recommend we make it a unique card art then
16. Lock on: can we make the picture center of the target filled, so it doesn't compete with the icons placed over it there
17. Payload: Has the same bordered box like scramble. remove it.
18. Detonate: Why do you have stickers instead of our normal stencil icons? Fix that
19. Boot strap: Laces I meant the x-criss-crosses move the the right on the boot edge. Honestly we can ditch the loose laces above the X's.
20. Nudge: Since we added the wheel lock icon, can we add a wheel icon with an arrow turning it for nudge?

Answers:
1. Fire now: No mark.
2. Powers: No mark
3. React in corp attacks: give enemy mark, yes
4. Commented on most above. Stays: Plain.
5. Deadline: Ok with +1 here.

## 2026-12-05 Designer: the no-people rule is city-only; people allowed in icons and card art
- Designer, verbatim: "The no person rule was only to keep from the city decoration from adding people models to the city.
  I am also considering alternative options for operative portraits, so that is on pause. I don't care if we use people.
  So it is approved use in this case"
- Rule now: no people models in the city decoration. People, hands and faces in icons and card art are allowed (corp
  tie-badge person, rebel fist, stop hand, the SEE eye). Operative portraits: on pause. STANDING_RULES.md "Look" line
  updated to match.

## 2026-12-05 FW15 review: exhaust = recycle bin, NOW also = current turn, building corp, references used as given (FW16)
Designer, verbatim below (also docs/handoff/art_fw1/FW15_DESIGNER_REVIEW.md). Target: EXHAUST a recycle bin; the down
arrow means DEBUFF, CURRENT TURN uses the NOW symbol; corp icon = building; the rebel fist and spill icons follow the
designer references closely (FW15 restyled them too far); bigger icon area on power cards; WALL MODE without the side
icons; PUPPET strings without sticker borders and a new HAYWIRE icon; sticker border width back to the FW12-FW13 width;
EXECUTE options incl. a guillotine blade; PAINT no drops, the earlier target symbol; AIM icon over the needle; LIFELINE =
the health-gained-on-block icon, integrity shield = shield + rebel fist, no number. AMP guitar amp approved; current turn
cyan / next turn orange approved; FEEDBACK bullseye ok with bigger icons.

a. Change exhaust to recycle bin icon
b. Down arrow makes sense as a debuff not current turn. Can we just use NOW symbol for current turn?
c. New amp looks good
d. why didn't you use the rebel fist icon I gave you?
e. Corp icon is better as building.
f. Why didn't you use the spill icon I gave you?
g. We can increase the icon usable area on Power cards, so feedback for instance can have the icons increased in size
h. Why does wall mode need the rebel/corp icon at all?
i. Puppet: Don't add the sticker bordering effect to the strings, it makes it look like lots of strings. Haywire isn't reading well on puppet picture. Might need a new haywire icon
j. Did you up the white sticker bordering effect over the last two rounds? Can we revert to before width?
k. Execute picture change. Let's try some more options. I think a guillotine blade. see attached for reference
l. Paint: remvoe the drops, and revert the target symbol (not this pink on brown badness)
m. Aim looks good (but move icon over the picture needle)
n. icon for lifeline show health gained on blocking icon. For integrity shield, we should do shield with rebel icon. Ditch the number.

answers:
1. see above. building
2. Feedback target ok, just increase the size of all the icons
3. see above
4. yes
5. Yes

## 2026-12-05 FW16 additions: OVERDRAW cost, same-on-every-type cards become unique
- Designer, verbatim: "Overdraw: Make the Cost (grease pen) the 2 heart instead of on the card
  Look for cards that do the same effect on all wedge types, and make them unique cards, not clovers."
- OVERDRAW: the NW grease-pen cost reads "2 [heart]" (pay 2 health); no pay-health token on the face.
- Every card whose four lobes are identical leaves the clover for its own unique sticker art (like AMP and AIM), the
  shared value centred.

## 2026-12-05 HAYWIRE icon direction
- Designer, verbatim: "for haywire, I am thinking just make it a confused icon, or a question mark target"
- HAYWIRE pictogram (and PUPPET's "[haywire]: [now]"): a question mark in a target reticle, or a confused / dizzy mark.

## 2026-12-05 FW16 review: picks and fixes (FW17)
Designer, verbatim: "a. Player wedge is using the old rebel fist b. Execute option A is best c. Haywire option A is best
d. overdraw, add the red blood tube line extend below the overdraw words a little e. cascade: I like the dominoes but just
show them falling from the side, we don't need to see the domino faces to know what it is f. Lifeline option shield fist.
g. Puppet lost the outline but not [now] the string width went down, which I didn't want. I want clear strings, just the 3.
answers: 1. A 2. A 3. B 4. Thin all to 5px 5. I am ok with spill as is"
Target: PLAYER WEDGE uses the new rebel fist; EXECUTE = guillotine (A); HAYWIRE = question mark in a target (A); OVERDRAW's
red blood tube runs on below the title a little; CASCADE dominoes seen side-on, falling, no faces; LIFELINE = shield with
the fist; PUPPET exactly 3 strings, back to their earlier width, no sticker border; every sticker's white border thinned
to 5 px; SPILL kept as is.

## 2026-12-05 FW17 review: PUPPET accepted; CASCADE number, HAYWIRE card layout (FW18)
- Designer, verbatim: "Puppet is fine. Fix cascade. For haywire card, have the wires bend up away from the title, then
  put icon in that new gap."
- CASCADE: the "1" sits with the dominoes (centred on or in the row), not floating above. HAYWIRE card: the two wires
  bend upward away from the title; the "?" target icon sits in the gap that opens between the wires and the title.

## 2026-12-06 FW18 review: CASCADE number, HAYWIRE picture joins its title
- Designer, verbatim: "Cascade: move number to centered above title. Haywire: move the wire picture down. Recall we need
  the card picture and title to be connected."
- Rule (all cards): the picture and the title touch / overlap so the sticker reads as one piece. CASCADE: the "1" centred
  just above the title. HAYWIRE: the wire picture lower, touching the title.

## 2026-12-06 FW19 review: CASCADE layout; lock the cards; wedge wheel mockups overnight
- Designer, verbatim: "Cascade: overlay the number on the dominoes picture roughly over the middle falling domino. Which
  means mobe [move] the dominoes picture down. Lock the cards first. Heading to bed, so after you wrap that i want some
  wedge wheel mockups in the AM. I am looking for clear wedge identity, clear statuses applied, vlear [clear] target
  forecast, and strong visuals that match the splot [splat] painting approach we took with the notebooks"
- Plan: docs/handoff/OVERNIGHT_2026-12-06.md. Cards locked after the CASCADE fix (CARD_LOCK.md); then wheel mockups.

## 2026-12-06 OVERNIGHT defaults, designer to confirm (WV1 wheel mockups)
- Direction A (paint-heavy) as the pick, with C's big sprayed type icon. Demo turn adds corp DEFEND block 2 and our HEAL
  immune to VIRUS so helpful statuses show. No "-n" damage at reach-line ends. Unplayable hand cards dimmed. Corp wedges
  keep small type labels. Sheets: D:/rc_tmp/critic/wv1/; morning report docs/handoff/OVERNIGHT_2026-12-06.md.

## 2026-12-06 Overnight review: wheel direction A; PAYLOAD icons; SEND IT animation question (WV2)
- Designer, verbatim: "A for next pass. Also shoft [shift] the payload card icons up so they are fully visible. Currently
  its vlipped [clipped] by the title, so move just above the title. Also, now that we sinplified the wedge types, how do you
  see the idea of advanced animations to resolve the send it phase for each wave?"
- Wheel: direction A taken for WV2 (other overnight defaults stand unless the designer says otherwise). WV2 fixes A's weak
  spots: hub reach-line knot, low-contrast pen on paint, empty corp wedges; plus a SEND IT playback strip.
- PAYLOAD (card 43): its icon row moves up, fully visible, just above the title (not clipped by it).
- SEND IT animation: answered in chat; a text review first if the designer wants to pursue it.

## 2026-12-06 WV2 review: wheel defaults confirmed; SEND IT animation text review started
- Designer, verbatim: "Defaults look good. Lets start the animation text"
- Confirmed: (1) ARCHES reach (each hit a short inner-rim arch with an arrowhead; helps drawn as exact "+n" on the helped
  wedge, no line); (2) playback dims the wedges a beat leaves alone; (3) TAKEN / LOST pen words kept in playback. The
  overnight WV1 defaults stand as well (demo statuses, no "-n" at line ends, unplayable cards dimmed, corp type labels).
- Next: SEND IT animation text review, docs/handoff/art_fw1/SENDIT_TEXT_REVIEW.md; visuals only after the text is agreed.

## 2026-12-06 SEND IT animation text review r1: RULED, all defaults
- Designer, verbatim: "All defaults"
- Ruled (docs/handoff/art_fw1/SENDIT_TEXT_REVIEW.md): 1A flat paint on the wheel, no 3D lift; 2A same-type ripple
  clockwise from the top needle, 0.15 s apart, a take / loss pauses the ripple; 3A forecast ink-in (each arch goes full,
  the effect travels it, then it is crossed off; end board = forecast); 4A 1x / 2x toggle (remembered) + click anywhere
  jumps to the end board; 5A grease-pen beat captions YOURS / CORP / LATE / VIRUS / SPIN; 6B slight push-in (~3%) on
  take, loss and THREAT; 7A corp gestures stay clinical (thin lines, printed tags, scan bars, squeegee; never paint).
- The rest of the text stands as written (per-type gestures, big moments, 0.5 s per action at 1x, 6-10 s per turn).

## 2026-12-06 WV3 review: SEND IT animation defaults; corp effects need more flash
- Designer, verbatim: "All default. The corp effects are not very flashy. Can we see a version with a little more flash?"
- Ruled (WV3 questions, all defaults): 1A a turn with 2+ big moments may run longer (take / loss stay ~1 s); 2A faint
  forecast arches at 30 % during playback; 3A beat caption top-left of the wheel.
- Corp flash: a WV4 variant gives the corp gestures more flash while staying clinical (no paint, per SENDIT 7A): bright
  light, glow, flare and crisp impact, shown side by side with WV3 so the designer picks.

## 2026-12-06 WV4 review: flashier corp taken; THREAT scan ring on its own wedge
- Designer, verbatim: "1 A / 2 B / 3 A"
- 1A: the WV4 corp gestures are taken (laser beam + flare + white impact flash + sparks; light-bar prints with sweep,
  glint and flash ring; STATUS tag flash ring + scanline glitch; brighter THREAT rim pulse + hard stamp flash; squeegee
  with a bright leading edge ending on a flare). Still clinical, no paint; timings unchanged.
- 2B: the THREAT scan ring plays only on the THREAT wedge, not across the whole wheel.
- 3A: WV4 is the corp's SEND IT look for the Godot port (generator art/wv1 633ef7e7d, tools/art_pipeline/wheel/wv4.js).
- Agent default kept, not asked: the chromatic shake on our hit wedge stays at 7 px.

## 2026-12-06 Next steps: card updates + wheel polish in parallel; gravity drips and wet-paint spin; port this evening
- Designer, verbatim: "1. Let's do the quick card updates 2. Wheel polish: (make changes in parallel to card updates)
  1. Ok with the busy arches 2. Ok with small marks for now 3. Status wedge is good 4. Ok, do it. 5. Other: The paint
  drips need to downward due to gravity, meaning they will conflict with other wedges and color. Can you show that to
  me? Then what I want is a spin effect where the paint drips follow the spin like wet paint on a fast moving lazy
  susan. The paint lines and smears this makes can be faded out for the new wedge placement to create its drips
  3. Godot handoff: 1. let's settle the two poitns above, and likely start it up this evening."
- Cards (FW20): the card lock's open items: art for v15 text changes after the lock, SOLDER face, token-size readability
  (SPILL, "<3", EXECUTE interior), per-family title colour options.
- Wheel, accepted as is: busy reach arches, small "+n" marks, STATUS wedge contrast.
- Wheel (WV5): the spin frame points at the new THREAT and the corp's new buffs. Drips run straight down the screen
  (gravity), crossing onto neighbouring wedges and colours: show it. Spin: wet paint on a fast lazy susan, drips and
  paint smear along the spin; the smears fade out and the wedges in their new places grow fresh downward drips.
- Godot hand-off: after these two rounds are settled; likely starts this evening.

## 2026-12-06 FW20 review: SOLDER row, "<3", guillotine, title colour per family
- Designer, verbatim: "1A 2A 3B 4A but make the interior black zine 5C"
- 1A SOLDER keeps [mode wedge] [stays] side by side (now ruled, no longer only the four-wedge suggestion).
- 2A SPILL stays as is.
- 3B "<3" (EXECUTE) becomes a chevron + a heart holding the 3 (FW20 fix A), on the card and the wheel token.
- 4A EXECUTE guillotine: steel blade, no basket, on both card and token, but the interior is the black zine (the clover
  black halftone centre), not pale.
- 5C title colour = the family's type colour: CLOVER hub white, UNIQUE the card's own colour, CHANGE-WEDGE the wedge's
  colour, POWER orange, NOW its NOW colour (FW20 sheet C). Known weak case: crimson title on a crimson wedge
  (TURRET MODE); the designer picked C knowing it.

## 2026-12-06 WV5 review + EXECUTE token: drips pool at the edge, spin as is, ticks only, titles as is
- Designer, verbatim: "1. Execute: revert the image to before version. Increase the size of the heart with the number
  inside so it reads better. Basically normal 3 size yhen add a heart 2. For the drip effect, make sure we use the shader
  approach developed previously when in godot. 3. For the spin drip effect, dont fling the paint as far out
  Answers: 1. A 2. A 3. B 4. B"
- EXECUTE: the guillotine image goes back to its pre-FW20 version (this replaces FW20 ruling 4A: steel blade / no
  basket / black zine). "<3": the 3 at the normal stencil number size, with the heart grown around it (chevron stays).
- Gravity drips: 1A, drips run down and stop at the wedge's die-cut edge, pooling there.
- In Godot the drips use the per-pixel drip pass from the notebook rounds (NB1g, `DripPass`,
  scripts/ui/kit/notebook_art/drip_pass.gd on art/notebook-nb1 @ 9eca36563): a drip starts only under paint pixels, in that
  pixel's colour. Port note; the concept clips only need to match that behaviour.
- Wet-paint spin: fling outward less (streaks stay near the rim). 2A spin length as is (no extra turn).
- Spin end: 3B new corp buffs get a pen tick only (no arrows); the THREAT keeps its circle + arrow.
- Card titles: 4B leave as is (no lighter tint for CASCADE, ANCHOR, HAYWIRE, SIGNAL MODE).

## 2026-12-06 WV6 + FW22 review: no THREAT circle; 3 lower in the heart; start the Godot hand-off
- Designer, verbatim: "1. Ditch the circling of threat. 2. Execute is fine, except the number in the heart needs to move
  down a few pixels so it doesnt touch the top of the heart. No additional pass needs to come to me. Make the updates.
  Start the godot hand off"
- Spin end: no pen circle on the new THREAT (the arrow from its needle stays; new buffs keep their tick).
- EXECUTE accepted (guillotine reverted, normal-size 3 in a bigger heart); the 3 moves down a few px so it clears the
  heart's top. The heart-tip notch in the guillotine window is accepted as is.
- WV6 accepted otherwise (pooled drips, a third of the fling). No review round for these two fixes.
- Godot hand-off of the locked cards (FW22) and the wheel (direction A, SEND IT spec, WV4 corp, WV6) starts now.

## 2026-12-06 Godot port of the four-wedge look: fonts and parity rulings
- Designer, verbatim: "Fonts yes, all defaults"
- Fonts: OK to download the free OFL fonts Bungee (card titles), Big Shoulders Stencil Display (card and wedge
  numbers), IBM Plex Mono (corp plates) for the port (port session's lane: it fetches them into its branch).
- 1A Paint randomness: Godot places its own spray blobs / specks with its own seeds; parity is by bands (PK2 metric v2:
  blur sigma 4 + edge SSIM, bands = worst of 3 reseeds x 1.25), not pixel-exact.
- 2A Card edges / textures: Godot draws each card once to a texture; torn edges, stencil roughness and halftone in the
  same style, not pixel-identical.
- 3A Sticker die-cut stays the ruled 5 px (the generator renders 5.9 px; Godot uses 5).
- Orchestrator rulings in the same hand-off (no designer input): the pen layer is drawn from the kit's stroke data with
  the grease-pen kit; paint filters reach Godot as reusable textures + a recipe and splats as a stamp atlas + spawn rule,
  never per-still baked composites. Godot passes go to the designer only from pass 3.

## 2026-12-07 Godot port pass 4 (FW4) ruling: one more pass
- Designer, verbatim: "Need another pass 1. Virus Symbol appears to be color inverted on godot 2. Some numbers in godot
  are drawn with grease pen when reference has a stencil stamp.  Stencil is easier to read, let's do that. 3. The
  reference and godot are too dark on the corp jammed wedge icon, need to make the gray disable icon brighter
  4. generally paint effect and paint drips and paint pooling seem fine to me 5. Ok with the brighter send it glow
  outline 6. Agree with your issues on the fortify card.  If the answer is a shader, that is fine, lets address in
  fight screen build."
- Port pass 5 (port session): fix the VIRUS icon colours to match the reference; draw wedge numbers as the stencil
  stamp wherever the reference has one (not grease pen); brighter grey jammed icon on corp wedges.
- Art side: the reference itself gets the brighter jammed corp icon (wheel generator + port kit re-export).
- Accepted as is: paint effect, drips and pooling; Godot's brighter SEND IT glow outline (no longer a parity gap).
- Moved to the fight screen build (shader work, B3): FORTIFY card chevron / gem dots and the "1" sticker texture.

## 2026-12-07 Godot port pass 5 (FW5) review: pass 6
- Designer, verbatim (on the FW5 sheet, with circles): "1. Card: The shield doesn't have the zine effect (red circle)
  2. Wheel: See White Circles 1. Can we make the biohazard symbol more crisp and less blurry. 2. Circled is one of the
  grease pen vs stencil number that is difficult to read 3. The red biohazard is super blurry, can we sharpen that up
  too.  And reference a real biohazard symbol, currently it looks a little off."
- Card: the FORTIFY gem (blue shield shape) lacks the halftone dot "zine" texture in Godot. Pass 6 draws it if it can be
  done with the kit's textures; only if it truly needs the B3 shader does it stay deferred (2026-12-07 FW4 item 6).
- Wheel: every biohazard (wedge glyph, status tags, red SEND IT stamp) drawn crisp, no blur.
- The SEND IT number circled on mid_sendit_ours_attack (next to the shield tag) is a stencil stamp, not grease pen.
- Art side (orchestrator ruling): the VIRUS symbol is redrawn to the real biohazard construction as one mask-free vector
  path (cards and wheel generators, port kit), so Godot and the references share one exact shape.

## 2026-12-07 Godot port pass 6 (FW6) rulings
- Designer, verbatim: "1. I am not sure I am seeing SEND IT anywhere in the crops...maybe you didn't send it to me.
  2. A 3. A"
- 2A: the soft dark halo behind the wedge biohazard comes back in Godot (as a soft shape / sprite behind the symbol,
  matching the reference), so the symbol stands out on bright paint.
- 3A: once the open items are fixed, the orchestrator checks them and locks the four-wedge card + wheel look on the
  Godot build; nothing more goes to the designer unless something breaks.
- Q1 (red SEND IT stamp: crisp real symbol bigger / bolder vs the torn solid blob) re-asked with the full SEND IT frame.

## 2026-12-07 Red SEND IT stamp: crisp real biohazard, bigger and bolder
- Designer, verbatim: "A, crisp and bold"
- The red stamp on a wedge hit during SEND IT draws the BIO1 real biohazard symbol crisp (no torn / blob filter),
  bigger (filling most of the stamp ring) and bolder (thickened body), in the reference generator and the port kit;
  Godot draws it from the kit. Replaces the torn solid red blob.

## 2026-12-07 LOCK: four-wedge card + wheel look, proven in Godot (port contract step 6)
- Authority: designer 2026-12-07 "3. A" (orchestrator checks the last fixes and locks; nothing more to the designer
  unless something breaks).
- Locked on: port-b/fw-lab @ 2514adf2a (FW9), port kit art-pass @ a852e7c4 (sources art/fw1 @ b72ec0269,
  art/wv1 @ 28030eb68). Checked by the orchestrator against the FW5-FW9 rulings: VIRUS colours, stencil numbers,
  brighter corp jammed icon (#8d9aa5), real biohazard everywhere (BIO1-3, mask-free), crisp bold red SEND IT stamp with
  torn ring, soft halo behind wedge glyphs, FORTIFY gem halftone, paint / drips / pooling accepted.
- In band at lock (bands v3): wheel idle 3, idle_clean 14, corp_attack 1, ours_attack 5, spin_end 13 of 18; cards 0.
  The remaining band misses are accepted by ruling (paint randomness 1A, card edges 2A, brighter glow outline).
- Moved to B3 (fight screen build, shader work): card textures: FORTIFY chevron / gem-adjacent sticker texture, the
  "1" cost sticker texture, halftone / wax on card art, title and cost, the dark newsprint behind VIRUS; the ref's
  slightly rougher stamp ring edge.

## 2026-12-08 NF1: faces for the 20 v21 cards without one (OVERNIGHT default, designer to confirm)
- Authority: relayed by the port session (local_675ea8e1): the designer, going to bed, told it to "act un my nehalf for
  those sessions". Plan: docs/handoff/OVERNIGHT_2026-12-08_art.md; brief briefs/NF1.md. Sheet D:/rc_tmp/critic/nf1/sheet.png.
- OVERNIGHT default, designer to confirm: families by the CARD_LOCK rules: 15 power rings (the 14 Q cards except MASTER
  KEY, plus SIDE EFFECT, SHORT CIRCUIT), MASTER KEY = NOW with exhaust bin (brass key), GLITCH = NOW, grey cracked monitor,
  WEAKENED and TOXIN = status clovers (JAM layout), EXPLOIT = unique (crowbar on steel plate).
- OVERNIGHT default: two new pictograms, POWERS (power symbol; ECHO CHAMBER) and TOXIN (flask + skull). AMP, OVERCLOCK,
  RANGE, SPIKE match their v21 text: not redrawn. The 65 locked faces are unchanged (checked byte-equal in the kit).
- Open for the designer: the Q cards' COST clauses are on no face (no-words rule); v21 EXPOSED is now a status clover
  but its locked face is still the old power (SHORT CIRCUIT now uses that face); WILDFIRE shows EXPOSED as +SWORD.
- Commits: art/fw1 be9cd1c93, art-pass d6723054 (port kit now 85 cards).

## 2026-12-08 NF2: EXPOSED v21 status clover as a proposal; POWERS + TOXIN icons (OVERNIGHT default, designer to confirm)
- The port session (acting for the designer overnight) proposed as default: redraw EXPOSED as a status clover per v21,
  SHORT CIRCUIT keeps the old power face. The orchestrator did not replace the locked EXPOSED face (CARD_LOCK #29, a
  designer lock; an overnight default never overrides a ruling): the clover is in the kit as proposal `EXPOSED_V21`
  (`"proposal_for": "EXPOSED"`), the locked EXPOSED entries are unchanged. Designer to pick.
- EXPOSED_V21: status clover in the WEAKENED / TOXIN layout: N MARK crosshair, E cleanse, S immune, W x2. "Fades by 1 each
  turn" has no glyph (no words). If taken, WILDFIRE could show EXPOSED as MARK instead of +SWORD (not redrawn).
- refs/icons gets picto_POWERS and picto_TOXIN (135 icons; the other 133 unchanged).
- Commits: art/fw1 bd457316d, art-pass b71cbea6 + 9d26878e. Sheet D:/rc_tmp/critic/nf2/sheet.png.

## 2026-12-09 Designer: morning review of the NF1/NF2 cards and the FWB15 fight capture (five rulings)
Designer's words:
> 1. exposed is a power card though right? I want all power cards to use the power card look. If it has changed to a regular card, then feel free to change to a viable format
> 2. B, and let me see C
> 3. Make it a stencil stamp in the wedge art style. The animation of it should see the victory stencil letters go down, theb layers of paint go down, then peel away the stencil letters.  All quite quick. It should cover the whole wheel and be slightly askew
> 4. A
> 5. A

- 1 (EXPOSED): in four-wedge v21 EXPOSED is a buff (status) card, not a power (kind BUFF, family MARK). Check of the kit:
  all 34 v21 power cards use the power-ring look; EXPOSED was the only non-power in it. So EXPOSED takes the status-clover
  face (the NF2 proposal EXPOSED_V21) and the old locked power face (CARD_LOCK #29) is retired. Rule: every power card
  uses the power-card look.
- 2 (power rings look alike in the hand): B, larger icons inside the ring on every power card. C (ring tinted by card
  family) is shown as a preview sheet only, not built into the kit, until the designer picks.
- 3 (victory / defeat panel): a stencil stamp in the wedge (wheel) art style, covering the whole wheel, slightly askew.
  Animation, quick: the stencil letters come down onto the wheel, then the layers of paint go down, then the stencil
  letters peel away leaving the painted word. Replaces the plain end panel.
- 4 (empty left side of the fight screen): A, leave it until the fight screen layout is built.
- 5 (hand cards ~50 px): A, keep the size; a card enlarges on hover.

## 2026-12-09 Designer: NF4 card sheet + end stamp review (tint, icon overlap, WILDFIRE / crosshair, DEFEAT red)
Designer's words:
> 1A
> 2B
> 3 Crosshairs are used for Aim, do they have the same effect?  If so, then ok, otherwise we should resolve the conflict
> 4B

- 1A: every power ring is tinted by its v21 card family (the NF4 preview C goes into the kit). Six families had no colour
  of their own and got a stand-in in the preview (CLASS lime, DRAIN mint, FOLLOW-UP cyan, POOL yellow, REFLECT cyan,
  REWIRE white): orchestrator default, designer to confirm on the next sheet.
- 2B: power-ring icons may overlap the ring so they can grow (NF4 fitted them inside the ring: scale 1.0-1.54).
- 3: check against the lock: the crosshair is the MARK pictogram (CARD_LOCK section 9); AIM uses AIM AT = needle target.
  MARK and EXPOSED are different statuses (v21 statuses.json: MARK is used up per hit taken; EXPOSED = a wedge takes +1
  from everything, fades by 1 each turn), but the NF2/NF4 EXPOSED clover uses the MARK crosshair and reads the same as the
  MARK card. So the conflict is real: EXPOSED gets its own pictogram (candidates on a sheet for the designer); WILDFIRE
  keeps +SWORD until it is picked.
- 4B: the DEFEAT end stamp is red (port param defeat_palette; port coats #c81e3c / #ff2a4a / #ff9aa8).

## 2026-12-09 Designer: EXPOSED pictogram C; stand-in ring colours kept (NF6 sheet)
Designer's words:
> C, colours OK

- EXPOSED's own status glyph is candidate C (three arrows in onto a dot), MARK colour. It replaces the MARK crosshair in the
  EXPOSED clover's N slot and the +SWORD for EXPOSED on WILDFIRE. CARD_LOCK picto key: EXPOSED = three arrows onto a dot.
- The six stand-in power-ring colours stay: CLASS lime, DRAIN mint, FOLLOW-UP cyan, POOL yellow, REFLECT cyan, REWIRE white.
- Not answered yet: faces for the v22 cards CORRODE and THORNS and the THORNS / CHARGED wheel stickers.

## 2026-12-09 Designer: make the v22 CORRODE / THORNS faces and the THORNS / CHARGED wheel stickers now
Designer's words (answer to "Make the CORRODE and THORNS faces and the THORNS / CHARGED wheel stickers now?"):
> Yes, make them

- Brief NF8. CORRODE: status clover like WEAKENED / TOXIN / EXPOSED (v22 lobes +1 / IMMUNE / CLEANSE / x2) with its own glyph
  in the VIRUS colour (designer 2026-12-06: one colour per family, each status its own glyph). THORNS: buff card with the DEFEND
  lobe only (THORNS 1), in the COUNTERMEASURE layout. Wheel stickers: CORRODE filled (harms), THORNS and CHARGED hollow (help),
  per the four-wedge v22 sticker rule (filled = harms).

## 2026-12-09 Designer: NF8 review (THORNS icon kept, THORNS ENEMY mark kept, WEAKENED / TOXIN / EXPOSED wheel stickers)
Designer's words:
> 1A 2A 3A

- 1A: THORNS keeps the NF8 bramble pictogram (stem with three thorns).
- 2A: THORNS keeps the ENEMY (<) NE mark, as COUNTERMEASURE (it hurts whoever hits it).
- 3A: make the wheel status stickers for WEAKENED, TOXIN and EXPOSED now (filled = harms; each with its card glyph and its
  family colour: WEAKENED = JAM, TOXIN = DRAIN, EXPOSED = MARK). Brief NF9.

## 2026-12-09 Designer: harm-sticker icon colour and crowded-wedge chip layout
Designer's words (answer to "How should the two open look questions go?"):
> 1A 2A

- 1A: every harm (filled) wheel status sticker draws its icon in its family colour (one colour per family, designer
  2026-12-06): VIRUS, JAM, MARK and CORRODE are recoloured from white to match WEAKENED / TOXIN / EXPOSED. Where the icon
  colour equals the rim colour (e.g. EXPOSED / MARK red), use a lighter tint of the family colour so it stays readable.
  Brief NF10. TOXIN's DRAIN colour stays a stand-in.
- 2A: when a wedge carries more than one status chip, the chips stack in one column on the wedge's centre line, from the
  rim toward the hub; with more than 3 chips each chip shrinks to 80 %. Chips never cross into a neighbouring wedge.
  Built by the port (Godot owns placement).

## 2026-12-09 Designer: FWB24 review (MARK / EXPOSED pink kept; try chips overlapping along the rim)
Designer's words:
> Pink is good for mark and exposed.
> Can we try to stack slightly overlapping along the rim?

- MARK and EXPOSED harm-sticker icons keep the light tint #ff7f9f (MARK red mixed 40 % with white), not the full red.
- Crowded wedge (trial, revisits 2A): status chips sit in one row along the wedge's rim, following the arc, each chip
  slightly overlapping the one before it like stickers slapped on in a row. Target: the attack icon, its value and the HP
  number stay fully visible; chips never cross into a neighbouring wedge. Not: the centre-line column that covered the
  attack icon (FWB24). Overlap and any shrink so 2-6 chips fit are the port's to tune; shown to the designer before locking.

## 2026-12-09 Designer: FWB25 rim trial locked (chips along the rim; 4+ chips may touch the attack icon tip)
Designer's words (answer to 1 lock rim A / column B; 2 4+ chips accept touch A / shrink B / 3 + "+N" C):
> Default on both. Can you show me on all wedge tupes to see how 6 interact with the icons there?

- 1A: the rim layout is locked (port FWB25, 0833a0126): chips in rim rows on the arc tangent, 6 % border overlap;
  2 chips at 0.8, 3 at 0.64 in one row, 4-6 in two rim rows (max 3 per row) at 0.55. Supersedes the 2A centre column.
- 2A: with 4-6 chips the inner row may touch the tip of the wedge's icon; value and HP must stay clear.
- Follow-up: a sheet of 6 chips on every wedge type, to check how they meet each type's icon.

## 2026-12-09 Designer (given in the port session, relayed): FWB26 chips accepted as they are; trial of inverted corp chips
Designer's words (to the port on the FWB26 all-wedge-types sheet; port-campaign-b 80ed09f51):
> I am ok the the chips this way. Ok wih thenoverlap and such.
> chips on the corp wedges with the colors inverted ... if red outline and red icon on black, its black outline and icon on red.

- The rim layout with 6 chips is accepted as it is, including where the chips cover the top of the wedge icon, touch the
  value digits and cover the corp type letters (FWB26 flags). My "4+ chips make room" question is withdrawn.
- Trial (port FWB27): chips on corp wedges invert their colours: fill = the sticker's colour; outline, icon and count dark.
  Our chips unchanged; the current print style kept behind a switch. Godot recolours the kit parts for the trial; if
  locked, the kit adds the inverted variants as reference.

## 2026-12-09 Designer (given in the port session, relayed): corp chips inverted, locked
Designer's words (to the port on the FWB27 sheet, inverted vs print corp chips):
> Keep inverted

- Corp-side wheel status chips are inverted: fill = the sticker's colour; outline, icon and count dark. Our chips keep
  the slap look. The kit adds the inverted corp variants as the parity reference (brief NF11).

## 2026-12-09 Designer: v24 art (FIELD REFIT gets its own sticker; placeholder perk stickers now)
Designer's words (answer to 1 FIELD REFIT mark: "+1 turn" tag A / new sticker B / nothing C; 2 perk art: wait A / placeholders now B):
> 1B 2B

- 1B: FIELD REFIT (a corp mode card stays on its wedge one more turn, counting down) gets a new wheel sticker of its own
  (hourglass / clock family), with the turns-left count. Brief NF12.
- 2B: make placeholder stickers now for the 24 v24 perks (15 talents, 9 implants) that have no art; names may still change, so
  the art is marked placeholder and is cheap to redo. This is an exception to "no art before the designer has played the
  mechanic". Brief NF13.

## 2026-12-09 Designer: placeholder stickers for the five older perks too
Designer's words (answer to "Make placeholders for the 5 older perks too?"):
> Yes, all five

- DEADMAN, FILTER, PLATED, ETCHING and SNAPNUDGE get NF13-style placeholder stickers (talent round die / implant chip die),
  added to the same perks table and refs/perks. They replace the plain letter chip Godot draws today.

## 2026-12-10 Designer: talent wheel segments filled with the zoomed-in perk icon
Designer's words (answer to "talent wheel: keep segments + bigger dice A / drop segments B / as is C"):
> What if we make the whole talent segment filled with the icon like we zoomed way into the icon then cropped the wedge
> shape out. We would need to adjust where our zoom center is to ensure each icon reads and on each wedge segment location

- Target: each talent segment of the talent wheel is filled edge to edge by its perk's sticker art (talent colour field +
  white picto), scaled up a lot and clipped to the segment's shape; the empty dark body and the small icon die go.
  Each perk carries a zoom centre and scale per segment location (outer arcs, middle ring, inner lobes) chosen so the
  picto's key shape stays inside the segment and reads.
- Not: the small die in a big dark segment (FWB31); a picto cropped so its key shape is cut off; a uniform zoom for all.
- Split: the kit gives per-perk, per-location zoom data + a preview sheet (brief NF14); Godot does the clipping (port).

## 2026-12-10 Designer: talent wheel = version B (zoom and crop), retune the weak crops
Designer's words (answer to "Which talent wheel version should the port build?" with A whole icon / B zoom and crop / C mix):
> B, retune weak ones

- The talent wheel segments use NF14 B (`fit_b` in talent_fill.json: zoomed in, cropped by the segment, per-talent focus).
- Not A (whole icon fitted) and not C (whole icon repeated on the thin rings).
- Retune the six weak thin-ring crops (STEADY, FIELD REFIT, FRESH RECRUIT, RETOOL, SHORT FUSE, BAD WIRING) so each keeps
  a part that names the perk. Brief NF15. The port builds the clip from the NF15 kit sha.

## 2026-12-10 Designer: talent wheel fill does not fit our art; new ideas in ink, paint and stencil (NF16)
Designer's words (after the NF15 sheet D:/rc_tmp/critic/nf15/sheet.png):
> no this whole things isn't jiving with the rest of our art approach.  Can you spec up some ideas that fit our art apporach?
> Consider our grafitti art, paint splotches, stencil, etc.  I think if we have a ball point ink drawing and outline for the
> blank areas, and then we paint and stencil on it, would be cool.  Also consider different ways to represent the talent,
> icons, names, pictures, scene of the action it take

- The zoom-and-crop fill (NF14 B / NF15, and the FWB35 clip in the port) does not fit the art direction. Not shipped as the
  final look; the port keeps what it has until a new look is picked. NF15 (fw1 6bf835837, art-pass 520205da) is not sent.
- Target: empty talent slots and the wheel's outlines are a blue ballpoint ink drawing on the notebook; a filled talent is
  painted and stenciled on top of that ink (graffiti, paint splotches, spray, stencil, drips), matching DV8 and the slap stickers.
- Explore how a talent is shown: icon, name, picture, or a scene of the action it takes. Ideas + mockups: brief NF16.
- Not: the clean zoomed vector fill; a small die in a dark segment.

## 2026-12-10 Designer: NF16 review, build out 1+2 and 1+6 (graffiti words fit the wedge)
Designer's words (answer to "Which talent wheel idea should we build out?", sheet D:/rc_tmp/critic/nf16/sheet.png):
> Build out in another look round 1+2 and 1+6 (ensure grafitti words are oriented to fit in yhe wedge)

- Two looks for the next round (NF17), both on the blue ballpoint wheel:
  - 1+2: SPRAY STENCIL (DV8 spray, black stencil picto) in the inner slots, STENCIL NAME sprayed along the thin rings.
  - 1+6: SPRAY STENCIL in the inner slots, GRAFFITI TAG names (paint marker, drips) on the thin rings.
- Graffiti words are oriented to fit their wedge: they follow the slot's own shape and direction and stay inside it,
  never running across other slots (NF16 6 spilled across slots).
- Not picked: 3 splat, 4 ink doodle, 5 action scene, 7 margin note.

## 2026-12-10 Designer: NF17 review, names on a painted background, coloured by combat family (NF18)
Designer's words (answer to "Which look and colour should go to the kit?", sheet D:/rc_tmp/critic/nf17/sheet.png):
> I want to see the words on a painted background like 1. Going to be colored by family, same families as the combat wedges

- Thin-ring talent slots are painted like idea 1 (DV8 spray filling the slot, speckle, drips past the ink line), with the
  name on that paint, not on bare paper. Shown for both name styles (A stencil, B graffiti) since no style was picked.
- Colour = family, the same four families as the combat wedges: ATTACK, DEFEND, HEAL, STATUS, with their wedge spray
  hues (PAINT_RECIPE WHUE: ATTACK #ff2a5f, DEFEND #1fe0ff, HEAL #34f5a0, STATUS #b052ff, plus their accent hues).
  Replaces options (a) violet and (b) per-talent multicolour.
- Open question for the designer: which family each talent belongs to. The perk data has no family; NF18 proposes one per
  talent from what its rule does (deals damage = ATTACK, block / protection = DEFEND, heal / recruit / economy = HEAL,
  statuses / spin / wheel tricks = STATUS) and lists it on the sheet to confirm.

## 2026-12-10 Designer: NF18 review, graffiti names, family table accepted (NF19 kit)
Designer's words (answer to "1. Which name style? A stencil / B graffiti; 2. Are the talent families right? A as proposed / B move some",
sheet D:/rc_tmp/critic/nf18/sheet.png):
> 1B 2A

- 1B: talent wheel = NF18 Look B. Blue ballpoint wheel on the notebook page; every filled slot sprayed in its combat family
  colour (DV8 spray, speckle, drips past the ink line); inner slots and core carry the black stencil picto; thin rings carry
  the name as a graffiti tag (Permanent Marker, pale family-tinted fill, thick dark outline, shadow). Empty slots = ink only.
- 2A: family per talent as proposed (fw1 3840afc02 nf18 table): ATTACK = AFTERSHOCK, CHAIN BLAST, FAR EDGE, RED LINE,
  SHORT FUSE; DEFEND = FRESH RECRUIT; HEAL = DEEP CUT, TRANSFUSION; STATUS = BAD WIRING, HANDOFF, NECROSIS, FIELD REFIT,
  RETOOL, STEADY, WARM BARREL. The core takes the family of the talent in it.
- Accepted as is: names on the lower-right and upper-left thin slots read upward at about 60 degrees.
- Replaces the NF14 B zoom-and-crop fill (FWB35). Next: NF19 kit for the port; the look is locked only once rebuilt in Godot.

## 2026-12-10 Designer: talent wheel spray needs hue variation (NF20)
Designer's words (after FWB39 parity sheet D:/rc_tmp/fwb39/parity_sheet.png, asked "Lock this look and bring the rest of the wheel into it?"):
> can we make the paint splatter look have some hue variation to give it more punk rock vibes?  Looks a little bland

- Not locked yet. Target state: each filled slot's spray mixes several hues instead of one flat family colour, using the
  family's own four WHUE hues (PAINT_RECIPE section 3), so it reads punk / layered while the family still reads at 1x.
- Not: random off-palette colours that break the family read; anything that hurts name or picto legibility; changes to
  ink, stencil or graffiti name style (accepted in 1B).
- Next: NF20 variants sheet (A two-tone drift, B layered blotches, C B + off-family neon flecks); designer picks, then the
  kit (NF19) is regenerated and the port re-runs FWB39.

## 2026-12-10 Designer: NF20 review, spray version C with wedge-style blending (NF21)
Designer's words (answer to "Which spray version should the talent wheel use? A two-tone fade / B blotches / C loud",
sheet D:/rc_tmp/critic/nf20/sheet.png):
> Yes I like C, but needs better blending, its reads clearly as circles of color on top of other colors.  Somethign similar to the paint splotch appraoch on the combat wedges.

- Talent wheel spray = NF20 C (family WHUE hues mixed per slot, off-family neon flecks over the ink line, one clash drip
  per wheel).
- Fix: the second / third hues must not read as round discs laid on the base coat. Blend them the way the combat wedge
  paint splotches do (PAINT_RECIPE.md): soft, irregular, overlapping spray clouds that melt into each other, no hard
  circular edges.
- Not: back to one flat colour; losing the family read; changes to ink, stencil, graffiti names.
- Next: NF21 render of C blended; then the NF19 kit is regenerated and the port re-runs FWB39.

## 2026-12-10 Designer: talent wheel spray = NF21 C-blended, locked; rebuild kit (NF22)
Designer's words (answer to "Lock blended C and rebuild the game kit with it?", sheet D:/rc_tmp/critic/nf21/sheet.png):
> Lock, rebuild kit

- Talent wheel look = NF19 Look B (ink wheel, stencil pictos, graffiti names) with NF21 C-blended spray (fw1 87a0bbbd8):
  family hue 1 dominant, hues 2-4 as soft ragged spray clouds blended like the combat wedges (PAINT_RECIPE 3.1-3.3),
  splat clusters + specks, off-family neon flecks over the ink line, one clash-colour drip per wheel.
- Speck density and picto cut-line contrast stay as rendered (not asked to change).
- Next: NF22 rebuilds the talent_wheel kit with this paint; port re-runs FWB39 against the new golden. Final lock after the
  Godot rebuild (A-202). The remaining wheel talents and tray / ghost / lit-target stickers are still open.

## 2026-12-10 Designer (relayed): NULL wedge look for netrun combat (NF23)
Source: four-wedge session local_a9626180, branch claude/four-wedge-proto-abf076 @ 6c93edc77, DECISIONS "2026-12-10 —
Four-wedge v28: racks made harder; the NULL wedge and a forced HEAL (designer)". Designer's words there:
> a special attack for this that causes one player wedge to be a null wedge for a turn. It acts like the other wedge changing, just makes it a disabled type ... lavender and gray with a circle-slash disable icon. It is not a status that can be cleansed. Only way to counter it is to change the wedge type again.

- Art: NULL = fifth wedge type beside ATTACK, DEFEND, HEAL, STATUS, same kit format (paint hues, ink category icon,
  mist). For one turn it replaces the wedge's type colour and icon. Lavender + gray, circle-slash icon, reads "off" at a
  glance. No red (reserved). Not a status sticker.
- Prototype placeholder: fill #8f86ad at 42%, icon #c9bfe8.
- Not ruled: a "changed by the corp" mark on a forced HEAL wedge (DIALYSIS LOOP); not built until asked.

## 2026-12-10 Designer: NULL wedge = NF23 look A, muted spray (NF24 kit)
Designer's words (answer to "1. Which NULL look: A muted spray / B primer coat? 2. NULL wedge keeps hp ring and status
stickers, or hides them?", sheet D:/rc_tmp/critic/nf23/sheet.png):
> A, muted spray

- 1A: NULL wedge = fw1 b47ed5244 nf23_kit/A: WHUE NULL #8f86ad #a59db9 #7f7c92 #9890b2, paint stack of PAINT_RECIPE with
  8 blobs, 20 specks, half the drips, 60% under-splat; circle-slash stencil icon, ink #2e2a42; mist_NULL.
- 2 not answered: default taken, designer to confirm: the NULL wedge keeps its hp ring and status stickers; no value /
  zz is drawn (as for a jammed wedge).
- Next: NF24 puts look A into the port kit (refs/), with the same icon variants as the four types; relay to the
  four-wedge session and the port.

## 2026-12-11 Designer: talent wheel look proven in Godot; bring the rest of the wheel into it (NF25)
Port FWB41 (port-campaign-b 0457d5aab, parity D:/rc_tmp/fwb41/parity_sheet.png) rebuilt NF22 inside the bands; the
NF21 C-blended talent wheel look is now locked (A-202). NULL wedge kit merged at 81609a60a (FWB40).
Designer's words (answer to "Bring the other wheel talents and the stickers into this look now?"):
> Yes, do the rest

- Scope: every talent that can sit on the talent wheel but is not one of the 15 in the NF19/NF22 kit (family, stencil
  picto, graffiti names, fills already per family), plus the tray / ghost (drag preview) / lit-target (drop highlight)
  stickers of the talent wheel screen, in the ink + spray + stencil + graffiti look.
- Families of the new talents: proposed by the 2A rules (damage = ATTACK, block = DEFEND, heal / recruit / economy =
  HEAL, statuses / spin / wheel tricks = STATUS), shown to the designer before the kit.

## 2026-12-11 Designer (relayed from port DECISIONS 3530bcf51): weapon cards (S4), fight header (S6) to art-pass; no combat backdrop yet
Designer's words (port session, logged in port-campaign-b DECISIONS "2026-12-11: Crew cap, gate start, combat backdrop order"):
> We can start the weapon cards dense design resolution, and the fight header using small caps.
> No combat backdrop yet, need to resolve the cinematic zoom in, netrun street look, 3d modeled rooms, and then we can talk about combat backdrop when we have something to show.

- NF26 (audit S4): the HQ workshop weapon cards (WEAPONS screen) are dense text (D:/rc_tmp/alpha_audit/s2/shots/0049.png):
  proposals that carry the weapon's rule with visuals, little text.
- NF27 (audit S6): the four-wedge fight header ("RACK . TURN 3 . CORP WEDGES 6 / SIGNATURE ...") and the 4-line SEND IT
  forecast legend are tiny small-caps text (D:/rc_tmp/fwb40/null_wedge.png): proposals that read at a glance.
- Combat backdrop (audit M7, fights on black): waits until cinematic zoom-in, netrun street look and 3D rooms are resolved.

## 2026-12-11 Designer: fight header C, weapon cards A restyled, talent families, tray / drag / highlight (NF28-NF31)
Designer's words (answer to the sheet "1 fight header A/B/C, 2 weapon cards A/B/C, 3 talent families, 4 tray, 5 drag
preview, 6 slot highlight"; sheets D:/rc_tmp/critic/nf27/sheet.png, nf26/sheet.png, nf25/sheet.png):
> 1C
> 2A agree A, but sticker still doesnt feel like it matches our art styles. Reference the combat sticker cards. I think like power cards we have a common shape, maybe by family, and then find a way to relay the info and diagram
> 3A
> 4A, majors should be the stencil on the sticker beside the name, sort of taped on and slightly overlapping the name
> 5 Not sure which one it is, but the stencil cut is what is dragged for majors and the sticker for minors.
> 6B, but for the highlighter effect, lets not make it so perfect, but like a quick, bit outside the lines scribble

- 1C: four-wedge fight header = NF27 C: big rack name on the wall (no plate), calendar-tab turn, ring-with-number for corp
  wedges, signature virus on hazard tape; wordless legend (tail picto, arrow, head picto), always on. Next NF28: kit.
- 2A: workshop weapon cards = NF26 A diagram (grid pictogram + numbers + short caption, full text on hover), BUT restyle
  the card body to match the four-wedge combat sticker cards: a common card shape per family (like the power cards),
  with the info and the diagram carried in that style. Next NF29: render, not kit.
- 3A: families of the 58 remaining wheel talents as proposed (NF25, fw1 14f065d1e: ATTACK 25, DEFEND 8, HEAL 15,
  STATUS 10, unsure ones as proposed; CROSS-TRAINED follow their signature). Next NF30: into the talent_wheel kit.
- 4A: tray = die-cut sprayed sticker; for MAJOR talents the stencil picto is a separate sticker beside the name, taped
  on and slightly overlapping the name.
- 5: drag preview: a MAJOR drags its stencil cut-out (the picto stencil); a MINOR drags its tray sticker.
- 6B: valid-slot highlight = highlighter wash, but loose: a quick scribble that goes a bit outside the slot lines, not
  a perfect fill. Next NF31: render tray / drag / highlight, then kit.

## 2026-12-11 Designer: tray / drag / highlight build (NF32); weapon cards as silhouette stickers (NF33)
Designer's words (answer to "1. Tray / drag / highlight: A fix the two flaws and build the kit (default) / B change
first; 2. Weapon cards: A reshape as silhouette stickers with the diagram on a taped tag (default) / B V2 as is / C V1",
sheets D:/rc_tmp/critic/nf31/sheet.png, nf29/sheet.png):
> 1 default
> 2 let's see your default change

- 1A: NF31 tray / drag / highlight accepted with two fixes: the MAJOR taped stencil sticker overlaps the name sticker
  (not just touching); MINOR tray names stay legible (CHAIN RUNNER too small). Then into the talent_wheel kit (NF32).
- 2: render only (NF33): weapon / device cards as icon-shaped die-cut stickers like the combat cards (the outline is the
  weapon's silhouette, thick white rim, big number, tilted name), the grid diagram on a small taped paper tag. No red
  family colour (EXPLOSIVE moves off red); TECH vs AUTO must differ in silhouette.

## 2026-12-11 Designer: weapon cards = NF33 silhouette stickers, refine then kit (NF34)
Designer's words (answer to "Weapon cards: refine the silhouettes, then build the kit?", sheet D:/rc_tmp/critic/nf33/sheet.png):
> Refine, then kit

- Workshop weapon / device cards = NF33 die-cut silhouette stickers (fw1 7471f4d34): outline = the weapon's shape by
  kind (~14 kinds + a small glyph per weapon), family colour + halftone, big DMG number, SHOTS / REACH badges, tilted name
  banner, grid diagram on a taped paper tag, full text on hover; EXPLOSIVE = #ffd21f (no red); states hover / selected
  (acid outline) / can't afford (grey + yellow hazard strip "NEED n CREDITS").
- Refine before the kit: cleaner, more recognisable silhouettes (tesla coil, shotgun with stock, lane gun drum), no dark
  rectangle slot panel behind the sticker, badge labels legible at 1x.
- Then NF34 kit for the port covering every workshop weapon and device.

## 2026-12-11 Designer: weapon stickers, gun poses and device identity (NF35)
Designer's words (after the NF34 sheet D:/rc_tmp/critic/nf34/sheet.png, asked "Send the weapon card kit to the game now?"):
> For the guns (shotgun, pistol, AR), can we find different direcitons/orientations so that they each can be identified at a glance based on that.  As it stands, the difference between shotgun and AR and Sniper are nearly the same in sihlouette and direction and orientation.
> Thermite trap, Decoy, and Barricade icon types are all quite similar as they are all boxy.  Can we find a little more identity?  Barricade I think is good, so keep that.

- Not sent to the port yet. Guns: each gun kind (shotgun, pistol, rifle / AR, sniper / long rifle, SMG / drum gun ...)
  gets its own pose (angle, facing, upright / diagonal / held) and silhouette so it is known at a glance; today they are
  all the same rightward diagonal.
- Devices: BARRICADE (WALL) stays. Thermite trap (BOMB) and the BOX devices (decoy, beacon, repair drone, gate, lure,
  sentry, tar) get their own, less boxy silhouettes.

## 2026-12-11 Designer: weapon stickers, bomb redo, gate / lure one piece (NF36)
Designer's words (after the NF35 sheet D:/rc_tmp/critic/nf35/sheet.png, asked "Send the weapon card kit to the game now?"):
> Bomb pciture is bad, iterate more.
> Gate and Lure pictures are not connected, it should be on cohesive sticker

- Not sent to the port yet. BOMB kind (shaped charge) redone: several options on a sheet, designer picks.
- GATE and LURE: one connected die-cut sticker each (no floating parts). Rule for all kinds: a sticker silhouette is one
  connected shape; the kit check enforces it.

## 2026-12-11 Designer: shaped charge = NF36 B dynamite bundle with timer
Designer's words (answer to "1. Which bomb: A breach / B dynamite / C cone / D satchel; 2. Gate: A lift the arm / B keep",
sheet D:/rc_tmp/critic/nf36/sheet.png):
> B, dynamite

- 1B: BOMB kind (SHAPED CHARGE) = NF36 option B, dynamite bundle with lit fuse and timer; baked into the workshop kit.
- 2 not answered: default taken, designer to confirm: the GATE boom arm is lifted at an angle so it reads as a barrier
  (one connected piece kept).

## 2026-12-11 Designer: gate sticker = NF35 lifted arm + a joining base
Designer's words:
> for the gate lift it, just add the base so its connected

- GATE = the NF35 boom barrier with the arm lifted (housing, raised striped arm, far post), with a ground base joining
  the housing and the post, so it is one connected sticker. Replaces the "default, designer to confirm" gate note above.

## 2026-12-11 Designer: talent names, copy badge after the name, full content names (NF37)
Port FWB43 (port-campaign-b 99d46c999, capture D:/rc_tmp/fwb43/nine_new.png) showed: the cross-trained half-disc badge
before the name reads as a letter O ("ORANGE FINDER"); some wheel tags use a short name (EDGE) while the archive shows
the content name (SHARP EDGE). Designer's words (answer to "Fix both naming problems with my defaults?"):
> Yes, fix both

- Copy badge: after the name, drawn as a small separate sticker so it never merges with the letters; on the thin-ring
  tags and the tray stickers alike.
- Names: every baked name (thin-ring tags, tray stickers) = the talent's player-facing content name, the same string the
  archive shows; two lines where needed, never shrunk below the NF32 cap rule.

## 2026-12-11 Designer: boss phase panel next (NF39)
After the WS2 capture (port-campaign-b e7508ec54), asked "Next art job: the boss phase panel?":
> Boss panel next

- Target: the boss fight's right-hand panel ("PHASE 1 OF 3 / BARRIERS AT 3 . 9 O'CLOCK / A SEAL LASTS 2 TURNS / WHERE
  THE SEALS FALL ... / ABILITIES ... ON", capture D:/rc_tmp/fwb42/cap/autoclave.png) is a block of small-caps text.
  Directions sheet (NF39) in the fight header C language; information carried by visuals, no walls of text.

## 2026-12-11 Designer: boss phase panel = stolen, partially redacted corporate document (NF40)
Designer's words (answer to "Which boss panel direction: B on the wheel / A clock picture / C calendar card?", sheet
D:/rc_tmp/critic/nf39/sheet.png):
> can we try a partially redacted stolen corporate document with the option C diagrams but not stickers since its a corporate document

- Boss panel = a stolen corporate document (memo / spec sheet of the boss rack), partially redacted (black bars),
  carrying NF39 C's diagrams (phase, barrier clock, the three seal-schedule clocks), printed in the corp's document style.
- Abilities: no stickers (it is a corporate document): printed entries in the document's own style; a switched-off
  ability shown in document language.
- Not: stickers on the document; a wall of text. Render first (NF40), designer picks before any kit.

## 2026-12-11 Designer: boss document panel look A, larger; switched-off ability redacted (NF41 kit)
Designer's words (answer to "1. A memo / B photocopy; 2. ability off: corp OFFLINE stamp / rebel strike; 3. enlarge +
redraw 4 icons", sheet D:/rc_tmp/critic/nf40/sheet.png):
> 1. A, and we can increase the size on the page to make it more readable
> 2. Why is an ability offline?  If its a mid-fight thing, then agreed Grease pen, but if its a per-fight thing, then redact it.
> 3. A

- 1A: crisp printed memo, taped; larger on the page so it reads at 1x.
- 2: checked in code (port-campaign-b scripts/core/four_wedge/fw_fight.gd, fight start): each tier-3 site the cell holds
  switches one boss ability OFF for the whole fight; it never changes mid-fight. So per-fight: the switched-off ability
  line is REDACTED (black bar), no stamp, no grease strike.
- Reading taken to keep the two bar meanings apart (orchestrator, designer to confirm): the abilities that are ON are
  printed from the start; black bars on ability lines mean "switched off by your held sites"; later phases (phase 2 / 3
  boxes, the mend line) stay barred until the boss reaches them.
- 3A: enlarge ~1.5x, redraw BUD +1, SHIELDED, RINSE, SEDATION; then the kit (NF41).

## 2026-12-11 Designer: SEND IT sticker missing in Godot; port the stickers and audit kit vs game
Designer's words:
> When did Send It button change to the crappy orange and black? Used to be a super stylized sticker. Or is this still not in godot? I am worried their are other regressions

Finding (orchestrator): not a regression. port-campaign-b scripts/ui/fw/fw_fight_view.gd has drawn SEND IT as a flat
StyleBoxFlat button (orange, white border, stencil font) since FWB7 (0d5e982b8, 2026-12-07); the kit's sticker
(refs/wheel/idle.png, refs/vector/wheel/idle/ui.svg) was never ported. Same for the OPERATIVE panel and energy pips.
Cause: combat had no row in docs/APPROVED_PLATES.md, so nothing compared the fight screen with its plate.

Designer's words (answer to "Port those stickers and audit every kit piece against the game?"):
> Yes, both

- Port: SEND IT, OPERATIVE panel, energy pips from the kit's UI layer (combat plate idle.png), capture vs plate.
- Audit (read-only): every art kit piece vs what Godot draws, per screen; list never-ported / placeholder / regressed.
- APPROVED_PLATES: combat row added (idle.png, TO CONFIRM), with the parts superseded by NF28 / NF41.

## 2026-12-11 Orchestrator decisions on the kit-vs-game audit (designer delegated)
Designer's words (after art-pass docs/handoff/art_fw1/AUDIT_KIT_VS_GAME_2026-12-11.md):
> I want you to make a decision for each item and whether it should be ported, compromised blend with current, or rejected.  We want a cohesive look but something unique and awesome. Each theme of the corporate and netrunner should be maintained.

Theme rule used for every item: the cell / netrunner side = hand-made zine (spray paint, stencil, stickers, tape, grease
pen); the corp side = clean, clinical, printed (crisp vector, flat fills, cyan lines, stamps, documents). A piece takes
the look of the side it belongs to; shared UI takes the cell's look (the player's notebook).

1. SEND IT hit art (splat clusters, glows, dim, white outlines, sparks, rings): PORT. The turn is the core moment
   (pillar 1). Our hits = the kit's spray splats + drips; corp hits = the kit's clean scan / flash arcs and white
   outlines (corp side stays crisp). Live, from PAINT_RECIPE §3 rules with the port's seeds (not the stills).
2. BLOCK / PATCH stickers, TAKEN / LOST stamps: PORT. BLOCK / PATCH = slapped die-cut stickers (cell). TAKEN / LOST =
   the corp's red ink stamp (BIO2 stamp + torn ring): a stamp is the corp's mark.
3. Spray stencil on text: BLEND. Only on the cell's side: numbers / icons on OUR wedges and on the player's cards get the
   f14 spray (patchy, rough edge, light overspray); corp wedges, corp chips and all small numbers (< 24 px) stay crisp
   for reading. Overspray at half the kit's strength so numbers read at 1x.
4. Hand cards: BLEND. Unplayable = the kit's wvMute grey (clear at a glance) instead of alpha 0.42; no torn edges. Hover /
   picked use the weapon-sticker states (lift + shadow; picked = acid #D4FF00 rim on the die-cut), so cards, weapons and
   talents share one selection language. No StyleBoxFlat box.
5. Level-up talent pick tiles: PORT the NF32 tray stickers (same sticker as the talent tray), offer card on taped paper.
6. Implants without art (50 of 64): ART FIRST, then port. Keep the letter chip until then; NF42 makes the 50 with the
   NF13 recipe.
7. Archive WEAPONS post-its: BLEND. The archive is the cell's notebook: the weapon sticker (NF34-38, scaled down) stuck
   on the page with a bit of tape, the post-it kept only for the handwritten note. One weapon look everywhere.
8. Archive TALENTS procedural spray: PORT the kit fill + drips (same as the wheel).
9. Pieces with no art (guide overlay + SKIP GUIDE, bench assist panel, boss wheel marks / BARRIER tags / sealed veil,
   fight end panel + NEW FIGHT, workshop roster slots / locker): ART FIRST, themed: guide = cell grease-pen notes and
   arrows on tape; bench assist = operative stickers; BARRIER / seal marks = corp (crisp cyan lines, hazard print, the
   boss document's style); end panel = NF5 end stamp language; roster slots = notebook pockets. Not started; proposed as
   art rounds.
Rejected: none. NF14 talent_fill stays retired.

## 2026-12-11 Designer: sticker interaction for every sticker; no acid outline; start the art-first items
Designer's words (answer to "Start the art for the implants and the no-art fight pieces now?"):
> Start all with one caveat: i hate the acid green outline for stickers. Record that. I eant stickers on hover to peel back a corner, on select and move to lift, and then execute drop has it slam down and dissolve into bits. Throughout and with every sticker.

- Standing rule (added to docs/STANDING_RULES.md, Look): every sticker, everywhere: hover = a corner peels back;
  select / move = lifts (shadow grows); execute / drop = slams down and dissolves into bits. No acid-green or other
  outline on a sticker.
- Supersedes: NF34 weapon sticker "selected = acid rim", NF31/NF32 nothing (drag already lifts), and the audit decision
  item 4 "picked = acid #D4FF00 rim". The NF32 slot highlight scribble (a slot, not a sticker) is unaffected.
- Start all art-first items: NF42 implant stickers (50), NF43 sticker interaction kit (peel / lift / slam / dissolve,
  shared by every sticker), NF44 art for the no-art fight / HQ pieces.

## 2026-12-11 OVERNIGHT default, designer to confirm: Oxanium labels use an in-repo font
Asked "May I download the free Oxanium font ... or should those labels switch to one of the fonts we already have?"; no
answer before the designer went to bed. Default: no download; the ui.svg labels set in Oxanium (FREE LOSSES, ENERGY n/m)
use ShareTechMono from assets/fonts (closest squared tech face in the repo). The port's IBM Plex stand-in changes to it.
Overnight plan (art lane): docs/handoff/OVERNIGHT_2026-12-11_art.md.

## 2026-12-11 OVERNIGHT defaults, designer to confirm: NF44 open points
NF44 (art-pass dd4c670d, sheet D:/rc_tmp/critic/nf44/sheet.png): kit for fight guide + SKIP (cell tape note, grease arrow,
sticker), bench assist (graph-paper sheet, operative stickers, tally marks), boss marks (corp cyan rule, hazard BARRIER
tag, hatch veil, SEALED tag); proposals only for the fight end panel and roster slots (morning review).
- Bench assist sheet grows 220 -> 246 px tall: accepted.
- BARRIER / SEALED tags keep the NF41 cap >= 10 px rule (bigger than today's tag): accepted, legibility first.
- Fight end font: no download; Anton stands in for Big Shoulders Stencil until the designer rules.
- A sticker's own paper die-cut rim and drop shadow are its body, not an outline; the "no outline" rule bans added
  outlines / glows / selection rims.

## 2026-12-12 OVERNIGHT default, designer to confirm: reward sticker rarity ring
Port asked (STFX1, port-campaign-b ac60e1364) whether the reward sticker's rarity ring breaks "no outline on a sticker".
Default: rarity stays a ring, printed on the sticker body inside the white die-cut rim (part of the sticker's art; it
peels / dissolves with it); never drawn outside or around the rim, never a glow.

## 2026-12-12 Designer: raid look needs (before picking a direction) (RAID_R6)
After the overnight raid rounds (art-pass docs/handoff/OVERNIGHT_2026-12-11_art.md, R1-R5, best R3b torn zine page 8/10).
Designer's words:
> So before I make a call let me emphasize what we need to see:
> 1. During execution: need to clearly see the 3d city the raid is happening on. So lets shrink yhe icon sizes or find alternatives to visualize it. The route is very loud, and we can reduce the loudness of it. See xcom or other xcom like games for concepts.  Show me some xcom style looks
> 2. Execution: camera can move to zoom and frame the action better
> 3. Planning: can we see this view? Thinking we have a mostly overhead look to better visualize the strategic placement

- Execution (watch phase): the real 3D city is the hero; icons small or replaced by in-world cues; routes quiet.
  Reference: the tactics-genre convention (XCOM-like games): ground-projected thin overlays, small floating unit plates,
  subtle path lines, action camera. Genre conventions only; our own art, nothing copied from a specific game.
- Execution camera: may move, zoom and frame the action (action cam beats).
- Planning: a mostly overhead view of the block for placement.
- Not a pick yet: the designer chooses after seeing RAID_R6 on a real city block.

## 2026-12-12 Designer: RAID_R6 rejected; a painted grid and much more obvious effects (RAID_R7)
Designer's words (after the RAID_R6 sheet D:/rc_tmp/critic/raid_r6/sheet.png, asked "Which execution and planning looks
should the next round build on?"):
> None of those look good. Need some semblence of a grid painted on so we can understand, need to make our new effects much more obvious.

- R6 X1-X3, P1-P2 all rejected as they are.
- Target: a visible grid painted on the site block's roads and roofs (the board's cells), in planning and execution,
  so the player understands the board; our effects (stacks, reach, routes, hits, pulls) much more obvious than R6,
  while the real 3D city stays visible (focus: the site block lit, the surrounding city dimmed).
- Not: R6's tiny overlays; R1-R5's UI-over-a-map density.

## 2026-12-12 Designer: blueprint beats the real-city renders; blend the two (RAID_R7 redirected)
Designer's words (while RAID_R7 was running):
> Honestly the blueprint view you had of the city works better than any of those real coty renders. Maybe something blending the two concepts?

- Reading (two blueprint looks exist; both get a variant): the city drawn as a blueprint, blended with the real 3D city
  geometry: (1) the dark-blue line blueprint of the shipped raid planner (port-campaign-b raid view, capture
  D:/rc_tmp/raidux1b/planner.png) and (2) R1 B's white printed corp plan (D:/rc_tmp/critic/raid_r1/B_plan.png). The real
  block's shapes come from the captures (depth / mask / outlines); the painted grid and obvious effects (RAID_R7) stay.
- The blueprint is the corp's document (corp theme); our marks on it are the cell's (spray, stickers, grease pen).

## 2026-12-12 Designer (relayed, port DECISIONS "Rarity ring readability"): rarity ring needs a stronger treatment (NF47)
Designer's words (relayed verbatim by the port, after D:/rc_tmp/stfx3/sheet_stfx3.png, ACID RAIN):
> Rarity ring: ok with it, but need to find better way to show it, orange on pink washes out completely. Maybe caution hashing or some other effect.

- Confirms the overnight default: the rarity ring is printed inside the sticker's die-cut rim and peels / dissolves with it.
- New: the ring must read on every sticker body colour; caution hashing or another high-contrast treatment. NF47 kit.

## 2026-12-12 Designer: rarity hash pattern per tier; raid blueprint at ~50% real city (NF48, RAID_R8)
Designer's words (answer to "1. raid BP1 / BP2 / BP3; 2. rarity R1 / R2 / R3 / R1 hash + tab", sheets
D:/rc_tmp/critic/raid_r7/sheet.png, D:/rc_tmp/critic/nf47/sheet.png):
> Can you try different patterns of caution hash for each rarity level so both color and pattern indicate?
> For the raid look, show me the BP1 with about half the real city color and detail blended in. Same but with the white plan as well

- Rarity ring: caution hashing (R1) with a different hash PATTERN per tier, plus the tier colour, so tier reads by both
  (NF48).
- Raid: two blends at ~50% real city colour + detail: BP1 dark-blue blueprint x real city, and BP2 white plan x real city
  (RAID_R8). Grid, focus and big effects as R7.

## 2026-12-12 Designer: P-A on real cards first; raid blueprint in building colours + 75 % blends (NF49, RAID_R9)
Designer's words (answer to "1. Raid BP1-50 / BP2-50; 2. Rarity send P-A / fix chevron / P-B; 3. road width"):
> Lets see P-A on some real cards before we commit it
> Lets see BP1-50 but change the blueprint color to the actual building color. Then also show me a BP1-50 at 75 city blend and BP2-50 at 75 perectn coty blend

- Rarity: P-A not committed yet; render it on real reward card stickers (real art and silhouettes) first (NF49).
- Raid (RAID_R9): (a) BP1-50 with the blueprint lines tinted by each building's actual colour from the real render
  instead of one blue; (b) BP1 at 75 % real city; (c) BP2 at 75 % real city. Road width: not answered, stays 2 cells.

## 2026-12-12 Designer: raid look = RAID_R9 (a), blueprint in building colours over the real city at 50 %
Designer's words (answer to "Which raid base should the next rounds build on: (a) building colours / (b) BP1 at 75 % /
R8 BP1-50?", sheet D:/rc_tmp/critic/raid_r9/sheet.png):
> A. This look is finally where I want it

- Raid look target = RAID_R9 (a) "BP1-50 COLOUR" (fw1 11ad6f048 raid_r9_looks.py; frames D:/rc_tmp/critic/raid_r9/
  BPC_50_{plan,exec,action}.png; art-pass RAID_IDEAS.md R9): the real night city at 50 % under blueprint lines drawn in
  each building's own colour; ground, grid, site block and labels in the BP1 blue; painted cell grid on roads and roofs;
  the site block lit, the rest dimmed; big effects (type stickers per cell, lime grease-pen reach, red chevron routes,
  unit plates at road entries, spray splats, LEAKED blast, fall meter). Planning near-overhead, execution 3/4, action cam.
- Added to docs/APPROVED_PLATES.md as the raid plate (approved as a look target; locked only once rebuilt in Godot, A-202).
- Open, not ruled: road width (2 cells today; the spec says ~1).

## 2026-12-12 Designer: rarity band stays on the border, thicker (NF49)
Designer's words (after D:/rc_tmp/critic/nf49/burst.png, V1 / V2 inner-body bands on burst stickers):
> The new spiky approach looks bad. Lets keep to the border. Lets thicken that border. Show me thicker border for spiky and the rest

- Inner-body band (V1 / V2) rejected. The P-A caution band follows the sticker's own border (inset contour inside the
  white rim) on every shape, burst included; make it thicker. Show thicker widths on spiky and all other shapes.

## 2026-12-12 Designer: rarity band width W1; try it without black
Designer's words (after D:/rc_tmp/critic/nf49/thick.png):
> W1 for sure. But can we see with no black in yhe caution tape?

- Band width = W1 (1.5x NF48's 6.48k, pattern scaled with it), on the sticker's own border, bursts included.
- Next look: the caution tape without black: the pattern's dark ground replaced (e.g. tier colour + white, tier colour +
  paper cream, or two tones of the tier colour); contrast against every body colour still has to hold.

## 2026-12-12 Designer: no-black caution tape = stripes on the body colour, thin black outline (NF49)
Designer's words (after D:/rc_tmp/critic/nf49/noblack.png, N1-N4):
> You misunderstood. Instead of black its just the sticker background color. Then outline the color with very thin black

- N1-N4 not what was meant. Target: the W1 band has no separate ground: the pattern's dark parts are the sticker's own
  body colour (the stripes sit directly on the body), and each tier-colour stripe / chevron / checker shape gets a very
  thin black outline so it reads on any body.

## 2026-12-12 Designer: rarity ring locked (NF50 kit)
Designer's words (answer to "Lock this rarity look (1 px outline, no edge line) and send it to the game?", sheet
D:/rc_tmp/critic/nf49/bodystripe.png):
> Yes lock and build into kit

- Reward sticker rarity = a W1 band (1.5x NF48's 6.48k) on the sticker's own inset border (bursts included, closes at
  spike tips), no ground (the body colour shows), the NF48 P-A pattern per tier (uncommon sparse diagonal, rare dense
  diagonal, epic chevron, unique checker) in the tier colour, scaled 1.5x, each shape outlined with 1.0 px (x k) black;
  no inner-edge line. Generator fw1 eba27944d nf49_bodystripe.py / nf49_cards.py.
- Supersedes NF47 R3 / NF48 band-with-ink-ground for the port. Next: NF50 kit, then the port.

## 2026-12-12 Orchestrator defaults, designer to confirm: rarity band on loot card faces (RAR2 follow-up)
Port RAR2 (capture D:/rc_tmp/rar2/busy_edge.png) asked two calls:
1. Ring-shaped faces (AMPLIFIER, SPREADING BRAND): the ring is thinner than inset + band, so the band fills the whole ring.
   Default: cap the band at 40 % of the face's thinnest stroke (local thickness via distance transform; band =
   min(W1 band, 0.4 x thinnest local width), inset scaled the same), so a strip of the face's own colour stays inside.
2. Zine faces (DRAIN): the emblems cover most of the band. Default: when less than 40 % of the band stays visible
   under the art layers, draw that face's band ABOVE the art (still clipped to the border band), so the tier shows; the
   art loses only its outer edge.

## 2026-12-12 Designer: rim-ring rarity rejected; new concepts (NF51)
Designer's words (after the RAR2 loot-face captures, D:/rc_tmp/rar2/busy_edge.png):
> Oof the rarity looks super rough and bad. Lets do a different approach entirely instead of the rim ring. Give me new concepts for it

- The rim band / ring approach for rarity (NF47-NF50, RAR1, RAR2) is rejected. The port holds further rarity work
  (no RAR3); what is merged stays until a replacement is chosen.
- NF51: new rarity concepts that do not use a ring along the sticker's rim. Rules that still hold: stickers never go
  holo, no outline on a sticker, the tier must read at a glance on every body colour and every sticker shape.

## 2026-12-12 Designer: rarity = C3 spray halo (NF52)
Designer's words (answer to "Which rarity concept should be refined?", NF51 C1-C7, D:/rc_tmp/critic/nf51/c*_reward.png):
> C3 for sure

- Rarity = a tier-colour spray halo painted on the page behind the sticker (NF51 C3, fw1 3bc6b6e42 nf51_concepts.py):
  bigger and wilder per tier (size 1.1 -> 1.6x the sticker, drips 0 / 0 / 1 / 3, stray dots 0 / 5 / 10 / 15).
- Then (same turn): "I dont think it needs to grow in size, just be a color" -> the halo is the SAME size and shape
  character on every tier; the tier is shown by the halo's colour only (no growth, no extra drips / dots per tier).
- Next NF52: refine (fix the overlap with neighbours at reward spacing, tiers distinct by more than size, every body
  colour, loot card faces, lift behaviour) and build the kit.

## 2026-12-12 Designer: rarity halo palette, genre colour ladder vs our dark palette
Designer's words (after D:/rc_tmp/critic/nf52/sheet.png, palette teal / indigo / maroon / ink black):
> Typical rarity growth in volors stems from diablo games. Gray(junk), white(common), blue(magic), yellow(rare), green(set), orange (legendary), tan/gold (unique).
> Or slay the spire: [...] Common (Grey) [...] Uncommon (Blue) [...] Rare (Gold/Yellow) [...] Special [...]
> To be fair though, i like your black, maroon, and dark blue. Rest of the hacker colors are such bright neon, having darker pallete is nice change

- Keep the dark palette (liked: black, maroon, dark blue). Proposal shown next (not ruled): a dark version of the genre
  ladder so players read the order they already know: uncommon = dark blue, rare = dark gold / ochre, epic = maroon,
  unique = ink black (teal dropped). Shown side by side with the NF52 palette.

## 2026-12-12 Designer: rarity halo palette = P2 (dark genre ladder), locked for the port
Designer's words (answer to "Which palette goes to the game: P2 or P1?", sheet D:/rc_tmp/critic/nf52/palette2.png):
> P2

- Rarity = NF52 spray halo, one size, colour only: uncommon dark blue (45,60,150), rare ochre (135,95,10), epic maroon
  (140,25,50), unique ink black (22,20,30). Slot cap A on the reward row; same halo behind loot card faces.
- Replaces the NF50 rim band (RAR1 / RAR2) in the game.

## 2026-12-12 Designer: drop the rarity corner word tags
Designer's words (after the RAR4 captures D:/rc_tmp/rar4/reward_tiers.png, loot_offer.png):
> Drop yhe corner word tags for rarity

- The small corner word tags (UNCOMMON / RARE / EPIC / UNIQUE) on reward / offer stickers are removed; the spray halo's
  colour alone shows the tier.

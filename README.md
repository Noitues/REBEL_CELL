# REBEL_CELL

Cyberpunk roguelite deckbuilder: a cell of runners wages a guerrilla war on a corporation. Godot 4.7 · GDScript · PC.

**The game.** You run a cell from a hidden HQ in a 3D city. A **netrun** is a run through one corp site: an 8-node street of
fights, shops and terminals, with your run health carried from node to node. Each **fight** is a Takeover on a 12-segment
wheel: your cards take corp segments, the corp follows a visible plan and retakes them, and an exact forecast shows what the
end of your turn will do. Win a netrun to claim the site. Every operative has their own deck, class and weapons, and losing a
runner is permanent.

**The war.** Claimed sites are where you hold the city. Heat rises as you run; crossing 25, 50, 75 and 100 brings a **raid**,
a grid autobattler on the real city streets where your stationed operatives, weapons and devices defend a claimed site, and
a lost site is retaken by the corp. Claim three of the five tier 3 sites, extract their hacks, and the Corp HQ opens. The raid
rules are provisional until the designer approves them.

- Design: `docs/GDD.md` (v3) · Port spec: `docs/design/campaign_b/PORT_SPEC.md`
- Architecture: `docs/TECH_SPEC.md` · Build plan: `docs/MILESTONES.md` · Decisions: `docs/DECISIONS.md`
- Visual baseline: `docs/STYLE_GUIDE.md` (banner: combat and raid sections are retired) · Test suite: `docs/TEST_SUITE.md`
- Instructions for Claude Code: `CLAUDE.md`

## Quick start
1. Install Godot 4.7 (verified on 4.7.2).
2. On a fresh clone, build the script class cache once:
   `godot --headless --path . --import`
3. Run the checks; all must exit 0:
   - Tests: `python tools/run_tests.py` (parallel shards; `--tier fast` for iteration) or
     `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
   - Schema: `godot --headless --path . -s tools/schema_smoke_test.gd` → `SCHEMA SMOKE TEST: PASS`
   - Content: `godot --headless --path . -s tools/validate_content.gd` → `CONTENT VALIDATION: PASS`
   - Campaign B import: `godot --headless --path . -s tools/import_b/import_b.gd`, then `... -s tools/import_b/check_import.gd`
   - Text export (localisation): `godot --headless --path . -s tools/export_text.gd` → `assets/text/strings.csv`
   - Windowed captures: only through `python tools/run_windowed.py --log <file> -- <godot args>`
   - Exports: `godot --headless --export-release "Windows Desktop" build/windows/rebel_cell.exe` (presets in `export_presets.cfg`)
4. Play: `godot --path .` opens the Campaign B game (`scenes/b/b_game.tscn` is the main scene).

## Layout
- `scripts/autoload/` — `SignalBus`, `ContentRegistry`, `RngService`, `SaveService`, `RunManager`, `Settings`, `AudioDirector`, `Fx`, `Dialogue`
- `scripts/core/` — pure rules: `takeover_*` (the fight), `street_*` (the netrun), `raid_*` (the raid), `b_campaign_*` (sites, Heat, saves), `proto_rng`
- `scripts/state/` — runtime state objects · `scripts/ui/` — views, `kit/` widgets · `scripts/city3d/` — the 3D city
- `scenes/b/` — menu, HQ / city, game, end · `scenes/hq/`, `scenes/menu/`, `scenes/netrun_map/` — shared screens
- `scripts/data/` — Resource schemas · `content/b/` — generated content (never hand-edited) · `content/config/b_*_config.tres` — generated levers
- `tools/proto_web/export/` — the prototype export the content and the golden tests come from · `tools/import_b/` — the importer
- `tests/unit`, `tests/integration` — GUT 9.x tests (golden parity under `tests/fixtures/`) · `tools/` — headless checks
- `assets/fonts/` — Permanent Marker, Anton, Share Tech Mono (licences alongside) · `shaders/` — scanline, distortion, glow, zine paper
- `addons/gut/` — GUT 9.7.1

# Notebook cover image categories (NB1j spec for the NB1k slices)

Designer 2026-11-26: "roughly 10 different categories of images to choose from for the big, medium, and small images, and then
like minded words. Each category should have 3-8 different types in it. All at the quality of the robot and skull."

NB1j built the framework and four categories: `skulls`, `machines` (the NB1h images, moved), `hacking`, `medical` (new).
This file proposes the other eight. Each NB1k slice adds ONE file and touches nothing else.

## The API a category file implements

One file `scripts/ui/kit/notebook_art/motifs/<id>.gd`, no `class_name`, found by the registry on its own (sorted by file name):

```gdscript
extends NbMotifCategory

func _init() -> void:
	id = &"<id>"                      # the file's base name
	display_name = "<Name>"
	words = ["...", ...]              # 8-15, UPPER CASE, 2-12 characters, whole words (no lone letters)
	add_type(&"<type>", Tier.HERO | Tier.MID | Tier.SMALL)        # 3-8 types; type ids unique across ALL categories
	add_type(&"<type2>", Tier.MID | Tier.SMALL, false)            # false = no paint drips under it (flat-bottomed things)

func paint(type_id: StringName, p: NbPainter, col: Color, col2: Color, key: int) -> void:
	match type_id: ...                # paint in motif units: half-size 1, origin at the centre, y down, stay within +-1.1
```

- Tiers: HERO = the cover's one extra-large image (and the 0-1 big anchor), MID, SMALL. Every category needs at least one type in
  each tier (only categories with a HERO type can lead a cover). A type claims only the tiers it reads at: a busy scene is HERO|MID,
  a bold glyph MID|SMALL.
- Painting: `NbPainter` primitives as the skull / robots (`plate` bevel + rim + glint, `recess`, `seam`, `bolt`, `glow`,
  `trace`, `cracks`, `hatch`, `stipple`, `tonal_steps`, `pits`, `wear`, `panel_seams`) and the helpers on `NbMotifCategory`
  (`metal_of`, `xf` rotate+move, `capsule`, `tube`, `hero_finish`). `col` is the main paint, `col2` the accent (lights, traces).
  Add hero detail under `if p.hero:` (it is only on at >= 96 px per unit). Seeded variation only through `NbHash` with `key`.
  Pure function: no RNG, no state, no loaded resources changed.
- Check: `godot --headless --path . -s tools/art_pipeline/notebook_lab/nb1j_motif_board.gd -- --out=<dir> --cat=<id>` renders every
  type at every tier it claims; `test_nb1_notebook_art.gd` (NB1j tests) checks counts, words, tiers, unique ids and deterministic
  renders for every category automatically. Covers led by a category:
  `nb1j_capture.tscn -- --out=<dir> --cats=<id>` (windowed, via run_windowed.py).
- Content rules (all categories): no people, human faces or body parts (skulls are the accepted exception); no real-world hate,
  extremist, political-party, religious-org or protected emblems (no Red Cross, no swastika-like or SS-like marks, no real flags,
  no real company or franchise logos / marks); no new red except beacons (magenta / orange mean danger).

## The eight proposed categories

1. **rebel** (id `rebel`) - the cell's own resistance imagery, invented marks only.
   Types: `megaphone` (H|M|S; a raised fist is out: a body part), `spray_stencil` (a cut stencil plate with an invented cell mark, H|M),
   `broken_chain` (M|S), `molotov_free` -> `flare` (a signal flare, M|S), `wanted_poster` (a torn poster with a robot / skull, H|M),
   `cell_star` (an invented 5-point burst mark, not a national star, M|S), `barricade` (H|M).
   Words: REBEL CELL, RESIST, NO MASTERS, UPRISING, SABOTAGE, UNDERGROUND, BREAK FREE, CELL BLOCK, RIOT, DISSENT, OFF GRID, STAND UP.
2. **gothic** (id `gothic`) - cathedral-tech, no religious-org symbols (no crosses, no real sigils).
   Types: `gargoyle_bot` (a stone-and-steel gargoyle head, H|M), `stained_window` (a pointed arch window with circuit tracery, H|M),
   `raven_drone` (H|M|S), `candelabra` (neon candles, M|S), `iron_key` (M|S), `coffin_case` (a server coffin with vents, H|M),
   `thorn_wire` (M|S). Words: NIGHTFALL, REQUIEM, GRAVEYARD, CRYPT, ETERNAL, VESPER, HOLLOW, CATACOMB, OBSIDIAN,
   NOCTURNE, SHADOW, WRAITH.
3. **street** (id `street`) - the graffiti scene itself.
   Types: `spray_can` (adopt `NbMotifSmall.can`, M|S, no drips), `boombox` (H|M), `sneaker_free` -> `skateboard` (M|S),
   `traffic_cone` (M|S), `manhole` (glowing manhole cover, H|M|S), `fire_hydrant` (M|S), `tag_crown` (an invented crown tag, M|S).
   Words: STREETS, BACK ALLEY, KINGS, THROW UP, WILDSTYLE, BOMBED, CREW, NIGHT RUN, CORNER, CONCRETE, NO PARKING, BLOCK PARTY.
4. **weapons and gear** (id `gear_kit`) - kit, no real-world gun models.
   Types: `katana_free` -> `mono_blade` (a sci-fi blade, H|M), `stun_baton` (M|S), `grenade_free` -> `emp_charge` (M|S),
   `body_armor` -> `armor_plate` (a vest plate, no torso, H|M), `goggles` (M|S), `utility_belt_free` -> `ammo_cell` (energy cell, M|S),
   `drone` (quad drone, H|M|S). Words: ARMED, LOADOUT, GEAR UP, OVERKILL, HOT SWAP, STRIKE, BREACH, RECON, HEAVY, PAYDAY, SALVO.
5. **corporate dystopia** (id `corporate`) - invented megacorps (the game's own: HALCYON, MERIDIAN, ORBITAL, SOLACE).
   Types: `tower` (an arcology, H|M), `cctv` (camera on a bracket, M|S), `barcode_badge` (M|S), `drone_eye` (a security orb, H|M|S),
   `stock_arrow` (a crashing chart arrow, M|S), `corp_logo_free` -> `corp_seal` (the game's four invented seals, H|M),
   `credit_chip` (M|S). Words: HALCYON, MERIDIAN, ORBITAL, SOLACE, CONFORM, COMPLY, CONSUME, QUOTA, PROPERTY OF, NO EXIT, OVERTIME, AUDIT.
6. **space** (id `space`) - orbital debris and the station.
   Types: `satellite` (H|M|S), `rocket` (H|M), `planet_ring` (M|S), `astro_helmet` (empty visor, no face, H|M), `comet` (M|S),
   `station` (H|M), `star_map` (M|S). Words: ORBITAL, ZERO G, LAUNCH, DEEP SPACE, LIFTOFF, VACUUM, STARDUST,
   COUNTDOWN, APOGEE, SIGNAL LOST, NOVA, DRIFT.
7. **neon nightlife** (id `nightlife`) - the city after dark.
   Types: `neon_sign` (an open / bar sign, invented text-free, H|M), `cocktail` (M|S), `vinyl` (M|S), `dice` (M|S),
   `arcade_cab` (an invented arcade cabinet, H|M), `lucky_cat_free` -> `slot_reels` (no gambling brand, M|S), `noodle_box` (M|S).
   Words: AFTER DARK, NIGHT OWL, LAST CALL, NEON, JACKPOT, DOWNTOWN, ALL NIGHT, BASS DROP, AFTERPARTY, LIGHTS OUT, MIDNIGHT, ENCORE.
8. **glitch / data** (id `glitch`) - corruption and data as objects.
   Types: `error_window` (a broken dialog box, H|M), `pixel_skull_free` -> `dead_pixel` cluster (M|S), `data_cube` (H|M|S),
   `qr_free` -> `data_glyph` (an invented 2D code, M|S), `loading_ring` (M|S), `cursor` (M|S), `cassette` (data tape, H|M).
   Words: ERROR, CORRUPT, NULL, OVERFLOW, BUFFER, PACKET LOSS, GLITCH, SEGFAULT, REBOOT, KERNEL, STATIC, BITROT.

Notes for the slices: a name written `x_free -> y` means the obvious idea `x` is out (a person, a real mark or a hazard of the
content rules) and `y` replaces it. Words: keep each list self-contained; a word may repeat across categories (the cover shows a
word once). Each slice: its file, its render board, the four NB1j tests green, a capture of one cover it leads.

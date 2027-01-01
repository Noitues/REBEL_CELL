# FONTS — every family the card and wheel look uses (PK2, 2026-12-06)
Read from the exported SVGs (refs/vector/cards/*.svg, refs/vector/wheel/*/full.svg, refs/wheel/*_pen.json), counts = `<text>` elements. Nothing downloaded;
licences are from the Google Fonts catalogue as known, NOT re-verified here (check each before release, STYLE_GUIDE 3). The generators load all of them from
Google Fonts at render time (Anton, Oxanium 400/600/800, Big Shoulders Stencil Display 700/900, Permanent Marker, Bungee, IBM Plex Mono, ...).

| Family | Weights used | Where (count in the 65 cards / 5 wheel stills) | Licence | In art-pass assets/fonts/ |
|---|---|---|---|---|
| Bungee | 400 | Card titles (every card; tag11 "block" family, sticker-bomb tag with ink rim + paper rim + shadow, tilt); wheel hand-card titles (UI, outside the wheel box). 390 / 60 | OFL 1.1 | NO |
| Big Shoulders Stencil Display (fallback Saira Stencil One) | 900 (700 loaded) | Card numbers (stencil numbers, "sten" family, through the spray14 stencil filter); wheel: our wedge values and HP, the x2 needle label. 38 / 109 | OFL 1.1 | NO |
| Permanent Marker (fallback Rock Salt, cursive) | 400 | Grease pen: wheel forecast captions (TAKE, LOSE, new numbers, +n, -n), sizes 22 / 24 / 26 / 30 / 32 / 38 / 62 px. 0 / 105 | Apache 2.0 | YES (PermanentMarker-Regular.ttf) |
| IBM Plex Mono | 500, 600, 700 | Corp wedges (clinical plates): value 52 px, HP 28 px, type label ATK / DEF / HEAL / STS 12 px, JAMMED, buff labels, THREAT label; status print tags; operative / corp plate UI. 0 / 169 | OFL 1.1 | NO (art-pass has IBM Plex Sans Condensed, a different family) |
| Anton (fallback Impact) | 400 | Buff slap stickers on our wedges (AMP, x2, LATE, RNG, SPK), UI labels (OPERATIVE, HAND). 0 / 29 | OFL 1.1 | YES (Anton-Regular.ttf) |
| Oxanium (fallback Bahnschrift) | 600, 700, 800 | Wheel UI text (legend, ENERGY, speed toggles, hub colon): outside the wheel box. 0 / 25 | OFL 1.1 | NO. Bahnschrift = Windows system font, not redistributable |

## Loaded by the generators but not drawn on any locked card or exported still
Knewave, Black Ops One (stamp), Alfa Slab One, Abril Fatface, Rubik Mono One, Special Elite, Bebas Neue, Archivo Black: in FONT9 (fw9_lib.js) for earlier
rounds; the FW22 cards and WV6 stills do not use them (0 `<text>` in the exports). Do not import them.

## Notes for the port
- Needed and missing from art-pass assets/fonts/: Bungee, Big Shoulders Stencil Display (variable font, use wght 900), IBM Plex Mono (500 / 600 / 700). Oxanium only if the wheel UI around the box is ported. Not downloaded here (brief).
- The generator's stack for the stencil family names Saira Stencil One as a fallback only; the references were rendered with Big Shoulders (it loads).
- Godot's SVG importer drops `<text>`: draw titles and numbers from the card item list (refs/vector/cards/<ID>/layers.json `items`: text, font size, 2D matrix) and the pen captions from refs/wheel/<still>_pen.json (text, font, size, rotation).
- Import every face with MSDF as the other faces in assets/fonts/ (assets/fonts/README.md).

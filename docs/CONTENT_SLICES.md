# Content Slices — running list

> **ARCHIVED (G5c, 2026-11-21).** This list tracked content slices for the v0.9 wheel game and the Shifting Waves v2 branch
> (classes, Firmware, Daemons, slices). It no longer serves: Campaign B content is generated from the export data by the
> importer (`tools/import_b/import_b.gd`, output in `content/b/`, lists in `docs/GDD.md` Appendix A). New content kinds and
> counts: `tools/proto_web/export/data/export_info.json`. Kept as the record.

Two kinds of content work (designer ruling 2026-09-24):

- **Vertical slices** make the loop complete end to end for one class, one corporation
  and the 10-Site Grid. They come first (milestones M0–M4).
- **Horizontal slices** add breadth to a system that already works (more slices in the
  shop, more cards, more classes…). They wait until the vertical slice is done, unless a
  minimal version is needed for the loop to function (marked *minimal*).

Status: `done` / `minimal` / `todo` / `M<n>` (planned for that milestone).

## Vertical slice (must exist for the loop)

| Content | Source | Status |
|---|---|---|
| Breaker class: wheel, Hub Core, starting deck, Rank 1 ring | GDD 5.2, A.1 | done (M1) |
| Shared card pool (20) | A.2 | done (M2) |
| Solace enemies: 6 normal, 2 elite | A.3 | done (M1–M2) |
| Solace satellites (Collections drone, Care drone) | A.3 | done |
| Renewal Engine boss with phases | A.3, 2.11 | done (M3) |
| Solace mini-boss for the final Rack (Account Manager) | ruling 2026-09-24 | done (M3) — placeholder numbers |
| Breaker Core Mk2 (Rank 2 Hub upgrade) | 5.3 | done (M3) — placeholder numbers |
| Firmware (6) | A.4, 6.1 | done (M2) |
| Daemons (6) | A.4, 6.2 | done (M2) |
| Daemons Linked Bus, Stolen Intent, Twin Pointer, Botnet Seed | 6.2 | done (vertical fixes 2026-09-24) |
| Ring segments Corrupt, Anchor, Accelerator, Echo + Rank 3 swap | 6.4 | done (vertical fixes 2026-09-24) |
| Player drones (DEPLOY, Botnet drone, seed drone), Bug card | 5.2, 11.9 | done (vertical fixes 2026-09-24) |
| Defense assets (3) and threats (3) | A.5 | done (M2) |
| Terminal events (5 placeholders) | 4.2, 8.6 | done (M2); 14 written events + rescue + DISPATCH chain (vertical fixes 2026-09-24) |
| Solace City Grid (10 Sites) | A.6 | done (M3); expanded to 32 Sites (vertical fixes 2026-09-24) |
| Network node types: Relay, Firewall Relay, Safehouse | 3.2 | done (M3) |
| Node types: Compiler Rack, Vault Terminal, Proxy Relay (Profile unlocks), node upgrades | 3.2, 11.4 | done (vertical fixes 2026-09-24) |
| Home-server variant: Bunker (Profile unlock); netrun boosts (3) | 3.1, 11.4 | done (vertical fixes 2026-09-24) |
| Raids: retaliation, story, node-built; threats Icebreaker, Lockdown Unit | 4.4, 7.1 | done (vertical fixes 2026-09-24) |
| Home server (standard variant) | 3.1 | done (M3) |
| Exploits: Intel, Breach, Virus | 11.7 | done (M3) |
| Story paths with placeholder beats (Solace, 5) | 8.4 | minimal (M3); six written paths with bonus beats and finales (vertical fixes 2026-09-24) |
| Voice lines: DISPATCH briefings (32 Sites), raid warnings, thresholds, Breaker barks, DJ | 8.2, 8.6 | done as text (vertical fixes 2026-09-24); recording pending |
| Raid templates (Collections) for Heat thresholds + claim | 4.3, 7 | done (M3) |
| Heat thresholds + ICE ladder data | 4.3, 11.9 | done (M0) |
| Shop slice catalogue (*minimal*: Atk 6/8, Crit 12, Def 5/8, Shield 5, Evade) | 11.2 | minimal (M2) |
| Placeholder art / zine UI kit, three-worlds baseline, generated audio | STYLE_GUIDE, GDD 10 | done (M4) — shapes and code audio; final art and recorded audio pending |

## Horizontal backlog (breadth; after the vertical slice)

The prioritised, sized plan lives in `docs/GAP_ANALYSIS.md` (2026-09-24). This table is
the short list.

| Content | Source | Notes |
|---|---|---|
| More shop slices (e.g. Evade 2, Shield 8, Crit 16, Heal for classes that can) | 11.2 | done (M7): 12 in the catalogue |
| Cards beyond A.2 | 13 | done (M7): 60 shared + class exclusives; Firmware 18, Daemons 24, assets 8, events 40 |
| Ghost, Rigger, Botnet classes (+ class alternatives) | 5.2, 13 | done (M6): 3 classes + Wrecker, Phantom, Overclocker, Hivemind; placeholder numbers tuned by simulation |
| More Terminal events, real writing, voices | 8.6 | done (M7-M11): Solace 40, other corporations 28 rollable each; voice recording needs people |
| Full ICE 1–20 wording; levels 10/15/20 | 11.9 | open question |
| Additional corporations, REBEL_CELL generator | 8.5, 13 | done (M8-M11) |
| More home-server variants | 3.4 | done (M12): 5 variants, each a Profile unlock |
| Profile unlocks, skins | 3.4 | unlocks done; skins wait for art (M13) |
| Elite Terminals (extra elites as Terminal encounters) | ruling 2026-09-24 | today extra elites flip Routers |

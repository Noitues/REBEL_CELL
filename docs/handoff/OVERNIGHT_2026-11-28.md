# MORNING REPORT 2026-11-29 (read first)

Build: port-campaign-b @ 9fb991252 (nothing pushed). Last check: 202 selected tests, 0 failing.

## 1. What to open
- Effects in the game (combat / HUD / notebook, art-pass ART-FX1 + stop stamps): play a fight. Sheets:
  D:/rc_tmp/port_b/fxw1/fxw1_sheet.png, D:/rc_tmp/critic/fx/fxstops/fxstops_sheet.png
- HUD notebooks + ARCHIVE + right-click look-up: D:/rc_tmp/port_b/phb1/phb1_sheet.png
- Doctrine / per-wedge /root damage / BENCH talents: D:/rc_tmp/port_b/pcw1/pcw1_sheet.png
- Real-street netrun (behind zr_pz2_on, OFF in the game): D:/rc_tmp/port_b/pz2e/pz2e_sheet.png (spacing),
  D:/rc_tmp/port_b/pz2f/pz2f_sheet.png (walls dissolve, pen, stickers)
- Contact holograms on the city map (concept capture): D:/rc_tmp/port_b/pcw0b/pcw0b_sheet.png (if it landed; see heartbeat)

## 2. Done / not done
- PZ2E shorter stretch + rooms in their real buildings: DONE (2/3/7 lots, 121/182/424 m; 0 crossed links).
- FXW1 effect hooks + stop events: DONE; crew_death left unwired (raid-only, paused); art-pass made the stop stamps readable.
- PHB1 HUD notebooks everywhere, ARCHIVE sections, right-click: DONE; the parked books are small (titles hard to read); shop screen not captured.
- PCW1 doctrine, /root wedges, BENCH talents: DONE; doctrine stickers on the wheel are plain labels (art polish needed).
- PZ2F walls / pen / stickers on 3D rooms: DONE behind the flag; art-pass's PZ2L look pass is re-framing on top (not merged yet).
- Not started: Contacts build (waits on your hologram approval), turning zr_pz2_on on (waits on PZ2L + your approval).

## 3. Defaults taken (answer "1A 2A ..."; A = keep the default)
1. Netrun close-up across a cross street: rooms shown smaller there (14 of 270 views). A keep / B focus the next layer alone / C deeper
   underground on small lots.
2. ARCHIVE key: Tab, but Ctrl+Tab in fights and raids (Tab is already used there). A keep / B another key.
3. HQ: the old ARCHIVE book stays at the HQ foot next to the corner dock; the map's old ROSTER tab is hidden. A keep / B remove the HQ one too.
4. Milestones that open doctrine slots: first tier-1 site claimed, first site held through a raid, first hack extracted (= "corp HQ hit"),
   5 netruns, tier 2, 10 netruns. A keep / B other list.
5. GHOST PROTOCOL = the first fight of a netrun starts with one corp wedge already ours; SCORCHED EARTH = lowers the corp HQ boss's integrity
   bonus. A keep / B other effects.
6. Doctrine stickers can be placed on any free wedge and moved freely at HQ; a milestone pick has no skip. A keep / B restrict.
7. Real-street netrun: the walls dissolve on the wide overview first, then the camera moves in; pen marks hide while the camera moves.
   A keep / B other order.

## 4. Recommended next
Look at the effects and HUD notebooks in a playtest first (they are live in the game now). Then approve the contact holograms so Contacts
can be built, and review art-pass's PZ2L look pass; once both look right, switch the real-street netrun on.
# OVERNIGHT 2026-11-28 -> AM 2026-11-29 (port-campaign-b, build coordinator)

Designer: "heading to bed, please progress what you can".
Goal: land the agreed build items so the morning build plays the new effects, the HUD notebooks and the cell-wide doctrine.
Deliverable at wake-up: port-campaign-b with each slice merged + one sheet per slice + this file's morning report.
In scope (all already ruled):
  1. PZ2E finish + merge (shorter stretch, rooms in their real buildings), ping art-pass to re-frame.
  2. FXW1: ART-FX1 follow-ups: strings, HUD credits / crew / heat hooks, crew_death, resolver events for seal / BULWARK / FIREWALL stops
     and countdowns, notebook page turns.
  3. PHB1: ROSTER + ARCHIVE notebooks on the HUD of every screen (R / Tab), right-click any item opens its ARCHIVE entry, raid playback
     pauses while open, ARCHIVE sections OUR CELL / FILES (owned / seen / ???) / INCIDENT REPORTS.
  4. PCW1: Doctrine on /root (6 milestone slots, tag combos, per-wedge /root damage, REPAIR picks the wedge, damaged wedge = doctrine off)
     + BENCH-tag talents (effect while benched).
  5. PZ2 S6-S7 behind zr_pz2_on (wall dissolve, pen and stickers on the 3D rooms), if 1-4 land.
Out of scope: Contacts build (hologram marker capture to approve first: a capture only, if time), raid effects (paused), new designs,
  other corps, art beyond the agreed kits, pushing.
Order: 1 -> 2 -> 3 -> 4 -> 5 (one agent at a time; if one blocks, skip to the next; never sit idle).
Stop rules: any step stalled 2 h -> report top gaps; any limit hit (memory, disk, refusal) -> stop that lane; no full suite.
Resources: one agent at a time; one windowed Godot (art-pass may hold one); D: only.
Decisions: take the default, log it as "OVERNIGHT default, designer to confirm" in DECISIONS.

## Heartbeat
- 21:58 PZ2E merged (73c3b8d57); art-pass pinged to re-frame PZ2L; FXW1 started.
- 22:33 FXW1 merged (313c0681b), tests green; PHB1 started; art-pass fixing stop stamps + HUD crew / heat pops (art/fx-stops).
- 23:19 fx-stops merged (8bedf8602); PHB1 merged (c0d13e863), tests green; PCW1 started.
- 00:00 PCW1 merged (e5ee1cbe3); PZ2F (S6-S7) next.
- 00:32 PZ2F merged (9fb991252); final check 202 tests green; contact hologram capture running; morning report written.
- 00:43 contact hologram capture done: D:/rc_tmp/port_b/pcw0b/pcw0b_sheet.png (branch port-b/pcw0b, lab only). Overnight run complete.

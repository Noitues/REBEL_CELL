# V52: start pick, netrun-reward recruit, roster and bench, sell, raid bots (port PRS1 / PRS2)

Read `docs/handoff/vs1/briefs/COMMON.md` first; it applies in full. Build id -> `v52-1`. Base: the head V51 left.
Port: DECISIONS headings "PRS1", "PRS2" (about lines 16956-17025), the 2026-11-24 playtest answers item 6 (raid bots,
about 16447), `content/config/b_start_config.tres`, and the core code that reads it (grep `roster_cap`, `active_max`,
`bot_count`, `start_offer_n`, `reward_pools`, `sell_pct` under scripts/core).

## Items (master lever `rosterRule` 1; 0 = v51)
1. PRS1 start: pick 1 of `start_offer_n` (3) random class + implant pairs. Recruiting only through the
   netrun-complete reward (pools op / imp / impup / wpn / upg, cut to 3, as the port rolls them); the map recruit and
   the two-class start go away under the lever.
2. PRS2: an operative is always among the netrun-complete reward offers; roster cap 6, active 4, the rest on a bench;
   moves to swap active and benched (when the port allows it); a benched operative does not defend its site; sell an
   operative for recruit price x `sell_pct` 50% + `sell_per_level` 3 per level above 1, with the port's confirm step.
3. Raid bots: empty active places are filled in a raid by `min(bot_count, active_max - active crew)` bots:
   `bot_level`, `bot_class`, `bot_weapons`, `bot_weapon_star`, no traits, placeable like an operative's cell, never
   kept after the raid. Keep the port's placeholder values (2, 1, GUNNER, [PISTOL], 1) as lever defaults: tuning
   them is a later step.
4. Whatever PRS1 / PRS2 change about the short-handed crew rules (`bossShortHp`, "crew fights short-handed"): mirror.
Standing rulings that still bind: corp never scales off the roster; support must not guarantee a hold; raid slots
never added; no forced health loss; runner loss permanent.

## Data
`export/data/start_config.json` (fields of b_start_config.tres, incl. reward pools and bot knobs). Anything else these
rules read that is still only in page code: say what, and export it too.

## Bench
`campaign` 20 seeds before / after; `site` 10 seeds with a short crew (1 and 2 active operatives) with and without
bots, all four Heat columns: this is the table the bot strength / count decision will use; add a small curve:
bot_count 0 / 1 / 2 x bot_level 1 / 2 (n = 30 per cell is enough). Do not change defaults.

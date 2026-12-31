# V58c: mirror the port's PK1 (T2 fixed stickers, K4 aimed repair) + GLITCH out of the junk pool

Browser prototype task (NOT Godot). Runs after V58b lands; page build number +1. Read
`docs/handoff/vs1/briefs/COMMON.md` and the designer's words in `docs/DECISIONS.md` (T2, K4, playtest item 3). The port
built these rules first (port-campaign-b 42c359b71, read-only: `git show 42c359b71:docs/DECISIONS.md`, section
"2026-11-30 PK1"); the page must behave the same. Budget: 45 minutes wall.

## 1. Talent stickers are fixed (T2), lever `stickerFixed` 1 (0 = old)
- The move `tal:O@A@B` is refused (reason id `sticker_fixed`, one plain line to the player); remove it from the legal
  move list and from the bot.
- Placing a sheet (`talent:O@I@P`) may name an occupied segment of its ring: the old sticker leaves the wheel and the
  operative's talent list with its effects (crew rules, bench effects stop); no refund, no cost. The core still takes
  a signature only while empty.
- Offers stay as they are (innermost wholly empty ring); do not invent an offer that targets a full ring (open
  question with the designer).

## 2. Aimed /root repair is back (K4 C): `aimRepair` default 1
- A cracked /root wedge turns its doctrine sticker off until mended (check the page already does this; if not, add it
  under `aimRepair` 1).
- `ws:repair:W` and `shop:hq:W` are legal for any cracked wedge W; a plain repair mends the lowest cracked wedge;
  amount = `repairAmt`, the aimed wedge first, then the lowest index; the preview equals the result.
- Bot aim: the lowest-index cracked wedge that holds a doctrine sticker, else the lowest cracked wedge.
- Export default `aimRepair` 1 (the port deletes its temporary `b_port_levers.tres` on the sync); old goldens keep 0.

## 3. GLITCH leaves the corp junk pool, lever `junkGlitch` 0 (1 = old)
Designer: "Couldn't play glitch and it had some illegible text underneath, don't bother with that, just remove it".
At 0 no corp plan step, boss variant or event adds `b_junk_glitch`; a step that only added GLITCH adds the next junk
kind of its pool, or nothing if the pool is empty (say which per step in the report). The card row stays in
`junk.json` with `removed_1130: true`.

## Checks and output
Goldens re-recorded under the new defaults (main set, `campaigns_layout`, `campaigns_gap0` only if it replays
differently); `replay_golden.js` 0 mismatches; `golden_port` 0 mismatches at old values (README env line gains
`stickerFixed:0,aimRepair:0,junkGlitch:1`); fuzz 10 x 300 clean with no `tal:` move offered. ENGINE_ORDER.md updated.
`docs/design/v2/VS1_BALANCE.md`: short section "V58c". Fights that used GLITCH: OK-deck win % before / after for the
affected rows (30 seeds). Commits: page; export; docs.

## Report (under 25 lines)
Rules as built, levers, which plan steps lost GLITCH and what replaced it, win % moved, goldens changed, export schema
deltas, commits, anything that differs from the port's PK1 text.

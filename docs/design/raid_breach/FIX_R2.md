# Breach prototype fix list R2 (fun critic round 1: 5/10, NOT YET)

Folder: `tools/proto_web/raid_breach/`. Rules: `BREACH_SPEC.md`. Every number in LEVERS. Critic screens:
D:/rc_tmp/brcrit/r1. Overnight defaults, designer to confirm (logged in DECISIONS).

1. **No dead raids.** A broken stack comes back at the next wave break with `brokenReturnPct` 50 % HP (lever), instead
   of staying out for the raid. Stack HP up: `stackBaseHp` 4 -> 6. The Heat 25 raid must never reach a wave with
   nothing to place.
2. **Watch phase feedback on the board** (today it is a three-line log): per tick, a hit flash on the target and a
   small floating damage number; HP bars on every unit and stack; a wall bar on DEFEND stacks; a pull shows as a
   burst on the intel spot and the HQ counter ticking down; a broken stack cracks and greys. Playback speed: 0.45 s
   per tick by default, a 2x toggle, and "instant" kept.
3. **Every stat shown, including the corp's**: each next-wave unit line shows HP, damage per tick, speed, armor and
   status; a one-line wave summary "incoming: N units, total HP X, damage per tick Y" beside "your stacks: damage per
   tick A, walls W, HP H". No outcome preview (no "will hold" / "will break" text).
4. **Threat overlay while placing**: road cells tinted by how many next-wave units walk through them (0/1-2/3-4/5+),
   with the count on hover, so choke points read at a glance.
5. **Selection clears** after the last stack of a defender is placed (perches stop glowing); Escape deselects.
6. **Placement trade-off at Heat 25**: keep the designer's one road per wave; make wave 3 at Heat 25 longer (6
   units) so a single choke point is visibly not enough without the bot or boost.
7. `checks.js`: broken-return rule, no wave with zero placeable stacks at any Heat, threat counts equal route counts.
   Re-run `mc.js` and paste held % per Heat for planner and smart.

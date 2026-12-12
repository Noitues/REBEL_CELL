# Breach prototype fix list R4 (designer 2026-12-12: visible retreat clock, FIXER back to HEAL + DEFEND)

Folder: `tools/proto_web/raid_breach/`. Rules: `BREACH_SPEC.md` section 8. Every number in LEVERS.

1. **Retreat clock rule.** Replace the hidden `maxTicks` safety limit with a per-wave retreat clock: lever
   `retreatTicks` per Heat and wave (start from what mc.js says; first guess 28 / 30 / 34 ticks for waves 1 / 2 / 3).
   When it reaches 0, every corp unit still on the board falls back (no pull, recap "held off"). Keep a separate
   hard safety cap only if the clock can never fire (it always can).
2. **Visible clock.** Show it in the next-wave panel ("corp falls back after N ticks") and during playback as a
   countdown on the board (a ring or bar by the header), turning red in the last 5 ticks; the recap says "held off
   by the clock: N".
3. **FIXER kit**: level 1 HEAL + DEFEND; level 3 adds ATTACK (was HEAL + ATTACK, DEFEND at 3).
4. **Tune** `retreatTicks` with mc.js so the clean-hold numbers stay near today's (best bot 67/59/55/48 % at Heat
   25/50/75/100, falls under 15 %) and a FIXER-led stall can hold a road: print FIXER damage share and how many
   units were "held off by the clock" per Heat.
5. `checks.js`: the clock fires and retreats units with no pull; the clock shows in the panel and the playback (page
   smoke); FIXER kit per level. `node checks.js` exit 0.

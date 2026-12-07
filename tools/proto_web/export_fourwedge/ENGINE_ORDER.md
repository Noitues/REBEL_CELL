# Four-wedge: the order of a fight, from the code (engine v16)

Written from the `FW` block of `tools/proto_web/four_wedge.html`. Function names in `code` are the engine's. Where this
text and the engine disagree, the engine is right and the goldens prove it. Slots are 0..11 clockwise; a wedge's
position is `pos = (slot + rot) mod 12`; the needles sit at positions 0, 4 and 8.

## A. Setup (`newFight(enemy, seed, family, deck, {mode, integ})`)
1. `rng = imul(seed, 2654435761) | 0`. Turn 1, rot 0, energy `CFG.energy`, enrage 0.
2. Twelve wedges from the enemy's layout. Yours have `CFG.pHp` health; the corp's the enemy's `hp` (a wall slot: double).
   Every status is 0, no block, no buffs.
3. Integrity mode `core`: your HEAL wedge becomes the core (max `CFG.integrity`, health = the integrity carried in; it
   cannot be healed and never changes sides).
4. Turn 1 boot: every corp wedge gets JAM 1, or JAM 2 under a needle (so nothing of yours loses health on turn 1).
5. Draw pile = the deck shuffled (`shuffle`, Fisher-Yates from the end, one `rnd` per swap). Cards are drawn from the
   END of the pile.
6. The corp's buffs for turn 1 go on (`corpBuffs`, step D5). Draw `CFG.hand` cards.

## B. Planning: playing a card (`canPlay`, `play`)
1. Cost: `costOf` (SURGE X = all your energy, at least 1; the first OVERCLOCK of a turn is free with BELT FEED).
2. Legal target: `data/targets.json`. The card leaves the hand, energy is paid.
3. By kind:
   - WALL MODE on a corp wedge: `sd = true` (acts as a DEFEND this turn), discard. Done.
   - buff: with SOLDER in play a mode card changes the wedge's type for good (no buff added). OVERDRAW takes
     `CFG.overdraw` health at once. Otherwise the card id is pushed on the wedge's buff list (SURGE: once per energy
     spent). Discard.
   - power: `pw[id] = 1` (HARDWIRE marks the wedge instead; LIFELINE also adds 1 integrity shield). A power is NOT
     discarded: it leaves the deck for the fight.
   - now: its effect happens at once (below), then every wedge of yours loses "just taken" (a wedge you take while
     planning acts in this SEND IT), the card is discarded unless it is an exhaust card, and the outcome is checked.
4. NOW effects: BATTERY +1 energy. BOOTSTRAP draw 2. FORTIFY +`CFG.fortify` block that also stays (`kb`). PAYLOAD: every
   corp wedge with VIRUS loses that much health (the count stays). DETONATE: each of your wedges holding DELAY acts once
   now (a jammed one spends 1 JAM instead). FIRE NOW: the wedge acts once now WITHOUT its buffs (a jammed one spends 1
   JAM). FIRESTORM: every corp wedge loses 1 block, or 1 health if it has none. SPIKE: `CFG.spike` damage, block first.
   SCRAMBLE: the target's JAM is added to its nearest corp neighbor on each side (not an immune one). PAINT: MARK +2.
   BLACKOUT: JAM +1. HAYWIRE: HAYWIRE +1 (+2 under a needle). PUPPET: the haywire wedge acts once now. TRIAGE: heal
   `CFG.triage`. EXECUTE: the wedge goes to 0 and is taken. NUDGE: rot +1 or -1 so the wedge is under a needle. ANCHOR:
   the wheel does not turn this turn. OVERDRIVE: +2 energy, exhausted.
   A wedge taken by a NOW card is queued nowhere: the BREACH queue is cleared after every NOW card.

## C. SEND IT (`resolve`)
The forecast (`preview`) runs this same function on a copy: preview = result.
1. Build the order ONCE: all twelve wedges sorted by their OWN type (not the type they act as): HEAL, DEFEND, STATUS,
   ATTACK; ties by position clockwise from the top needle. Clear the late list. Fix PREDATOR's target (the wedge of
   yours with the most buffs).
2. **Your side, then the corp's side.** At the start of a side, each of its wedges: block = kept block (`kb`), except
   yours keep all block with BULWARK; `kb = 0`; immunities and guard flags (reflect, counter, mirror, drain) clear.
3. Walk the order; each wedge of the acting side acts (`activate`) unless it was just taken or already acted:
   1. Its numbers (`info`) are read ONCE, before its first action: type it acts as, times, value, reach, statuses.
      Targets are looked up again for each action.
   2. TIME BOMB: the buff becomes ARMED, the wedge sits out (next turn its value is doubled). Stop.
   3. `times = 1 + OVERCLOCKs + needle (1; FOCUS: 2 for yours; LOCK-ON counts as a needle) + SALVO (1 per other buff)`.
      For each: if JAM > 0, JAM -1 and the action is skipped; else one action (`doAct`, step C4).
   4. Extra actions, at most `CFG.followMax` in all: FOLLOW-UP +1 (+2 with MOMENTUM) when an original action found its
      condition true (a repeat never repeats again); RAMPAGE +1 per wedge the action took.
   5. If it acted and is still on its side: a DELAY wedge of yours joins the late list (with its numbers); RECYCLE
      remembers its first buff (once a turn, not from a HARDWIRE wedge); its buffs are used up (a HARDWIRE wedge keeps
      all but ARMED). A wedge that only skipped keeps its buffs.
   6. BREACH: each wedge you took during your side is activated at once (queue, in the order taken).
   If a side owns no wedge after the first side, the second side is skipped.
4. **One action** (`doAct`). Targets: HAYWIRE > 0: the nearest `reach` wedges on each side whoever owns them;
   PREDATOR (corp ATTACK under a needle): its fixed target; AIM: every wedge under a needle on the proper side; TARGET
   ALL: every wedge of the proper side (DEFEND and HEAL then include the wedge itself); else the nearest `reach` wedges
   on each side of the proper side (ATTACK, STATUS, a drained HEAL: the other side; DEFEND, HEAL: its own side, never
   itself). Value = `info.val` (+1 in the late step with DEADLINE; HOT: +2, +3, +4 on its 2nd, 3rd, 4th action).
   Targets are handled in slot order; the action stops if the wedge itself was taken.
   - ATTACK, per target (`hit`): MARK > 0: +`CFG.markBonus`, then MARK -1 (KILL LIST: the first marked hit each turn
     keeps the mark). SHORT CIRCUIT: +1 on a jammed target. FEEDBACK: +1 corp on corp. REFLECT on the attacker: + its
     own block. Block soaks first. DRAIN guard: the target heals what was blocked. Reflect guard: the attacker loses
     what was blocked. Counter guard: the attacker gets JAM +1. Each status the attacker carries: +1 on the target
     (`applySt`: an immune target takes none; a mirrored target sends it back; AMPLIFIER +1 for yours). At 0 the
     target is taken (`brk`, step C5). CASCADE: the overkill moves on to the next enemy in the same direction.
   - DEFEND: +value block (CASCADE: a target that already has block passes it to the next ally without). Late-step
     block also stays. DRAIN / REFLECT / COUNTERMEASURE set their guard on the target. Each status it carries: the
     target is cleansed of it and immune to it until its side's next block reset.
   - HEAL: +value health up to max (never the core). CASCADE: a full target passes it on. REFLECT: overheal becomes
     block. Each status it carries: cleansed. STERILE (enemy power): a corp heal also takes 1 off every status.
   - HEAL with DRAIN: value damage to the enemies it reaches; block does not stop it.
   - STATUS: per enemy target and per status it carries: `count = max(1, count * 2) + value` (+1 with AMPLIFIER), cap
     `CFG.stMax`; immune: nothing; mirrored: `1 + value` goes back to the sender. CASCADE: a target that already has
     all of them passes it on. With DRAIN: first every status on the allies it reaches moves onto the enemy targets.
     With REFLECT: the wedge itself becomes mirrored.
   - After the targets: PROBE (draw next turn per wedge hit / reveal the next spin / draw 1); DRAIN on an ATTACK heals
     itself for the damage dealt; HAYWIRE -1 if it was haywire; a wedge that reduced itself to 0 is taken.
5. **A wedge at 0 changes sides** (`brk`). The core never does: at 0 the operative is down. Otherwise: owner flips, max
   health = the new side's, health `CFG.flipHp`, block, buffs, statuses, immunities and guards cleared, it is "just
   taken" (sits out until the next turn). Lost by you in mode `block`: an integrity shield (`ib`) is spent, else
   integrity -1 (0 = down). Taken by you: SPOILS +1 energy next turn; BREACH queues it; CARRIER puts its VIRUS count on
   its nearest corp neighbor each side. BULKHEAD (enemy power): the nearest corp wedge on each side of a wedge you took
   gains `CFG.bulkhead` block that stays.
6. **Late step**: each entry of the late list, in the order the wedges acted: skipped if the wedge is no longer yours,
   was just taken, or the corp owns nothing; JAM > 0: JAM -1; else one action with the numbers saved in step C3.5.
7. **Tick**: slots 0..11 in order, a wedge with VIRUS n loses n health (block does not stop it), then VIRUS -1 (not on
   a corp wedge with INCUBATE); at 0 it is taken.
8. **Outcome** (`settle`): down = lose; no corp wedge = win; no wedge of yours = lose.

## D. The wheel turns (`advance`, only when the fight goes on)
1. `rot += spins[(turn - 1) mod n]` unless ANCHOR was played. Turn +1.
2. Every wedge: "just taken" and the corp WALL MODE end. Yours: block = kept block (unless BULWARK), guards and
   immunities clear.
3. Enrage: `n = turn - enrageFrom + 1`; `enr = clamp(n, 0, CFG.enrMax) + max(0, n - CFG.enrMax - CFG.enrLift)`. A corp
   ATTACK / STATUS wedge has +enr value and +max(0, enr - 1) reach.
4. Statuses do not decay here: VIRUS leaves in the tick, JAM per skipped action, MARK per hit taken, HAYWIRE per action.
5. The corp's buffs for the new turn (`corpBuffs`): the script row for this turn (`opening`, then `loop` cycled), each
   `[target, card]` pushed on the corp wedge in that slot ("N" = every corp wedge now under a needle); a slot you own
   gets nothing. Under a needle a corp wedge also carries the enemy's signature status (in `info`, no buff needed).
6. Your hand is discarded; draw `CFG.hand` + PROBE's bonus (reshuffle the discard pile when the draw pile is empty).
   RECYCLE's card comes back to the hand. Energy = `CFG.energy` + SPOILS + (CAPACITOR: what was left).

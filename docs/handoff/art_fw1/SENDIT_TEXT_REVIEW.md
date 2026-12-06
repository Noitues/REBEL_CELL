# SEND IT animation: text review, round 1 (four-wedge wheel, direction A)

How the turn plays out on the wheel after you press SEND IT. Reply per section (OK, or what to change) and answer the
sheet at the end. Visuals come after we agree here. Rules source (read-only): four-wedge FOUR_WEDGE_RULES_FREEZE.md §1.
Static version of this: D:/rc_tmp/critic/wv2/wv2_playback.png (the six frames).

## The shared rule (every action)
- **The wheel stays flat paint.** No 3D lift (unlike the netrun devices). Ours act with paint gestures (spray, splat,
  drips, slapped stickers); the corp acts with clinical ones (thin clean lines, crisp printed tags, a white scan flash).
- **Ink-in.** The forecast is already on the wheel in grease pen. As each action resolves, its arch **inks in**: the pen
  goes from faint to full, the effect travels along that same arch, and the arch is crossed off when it lands. So the
  player watches the forecast come true, line by line, and the end board is exactly the forecast.
- **Rhythm of one action:** wind-up (0.1 s) → travel along its arch → contact with a short freeze (0.06 s) → the number on
  the target changes (old one struck through in pen, new one sprayed for ours / printed for the corp) → settle.
  0.5 s at 1x, half at 2x.
- **Under a needle the wedge acts twice:** two full plays, the second a beat quicker.
- **Wedges a beat leaves alone dim** (as in the playback frames); the acting wedge and its targets stay bright.

## Act order (fixed by the rules) and pacing
1. **Your wedges:** HEAL, then DEFEND, then STATUS, then ATTACK.
2. **Corp wedges:** same order.
3. **Late:** your wedges holding DELAY act once more.
4. **Virus:** every wedge with VIRUS ticks.
5. **Spin:** win / loss check, the wheel turns, the corp's next buffs appear.

- **Same-type ripple.** All wedges of one type act as one beat: a ripple clockwise from the top needle, each starting
  0.15 s after the last. The order still reads (it is the real order) but four HEALs cost ~0.6 s, not 2 s.
- **A take or loss interrupts the ripple:** the ripple pauses, the take / loss plays in full, then the ripple goes on
  (a taken wedge can change who the next wedges reach, so it must land first).
- **Beat caption:** a short grease-pen word at the top of the wheel names the beat: YOURS · CORP · LATE · VIRUS · SPIN.
- **Length:** a typical turn 6–10 s at 1x, 3–5 s at 2x.
- **Big moments only for:** a wedge taken, a wedge lost, the THREAT, integrity lost, win / loss. Everything else is quick.
- **Skip:** a 1x / 2x toggle (remembered), and a click anywhere jumps to the end board.

## The four types
| Type | Ours (paint) | Corp (clinical) |
|---|---|---|
| ATTACK (sword, crimson) | a crimson spray slash runs the arch and splats on the corp wedge; spatter and one drip; health struck, new number sprayed | a thin clean crimson line runs the arch; a flake of our paint chips off where it hits; number ticks down |
| DEFEND (shield, cyan) | a cyan shield stencil is sprayed onto each ally neighbour; a block sticker slaps on with its count | a crisp cyan hex plate prints onto each corp neighbour, with a clean block count |
| HEAL (patch-plus, mint) | a mint patch sticker slaps onto each ally neighbour, two pen stitches across it; "+1" in pen | a clean mint scan bar sweeps the plate; the number prints up by 1 |
| STATUS (virus orb, purple) | a purple paint blob lobbed in a bounce, splats; the status sticker (biohazard, mute, crosshair) slaps on with its count | a crisp purple tag clicks onto our wedge, like a label printer |

- **STATUS with no status card does nothing,** so it plays no beat at all (no fizzle).
- **Block soaks a hit:** the block sticker tears / the hex plate cracks; only what is left goes through to health.
- **JAM:** the jammed wedge's icon shudders, the mute sticker flashes, a pen X crosses one off its count; no action.
- **MARK:** the crosshair sticker snaps tight when the hit lands; the "+2" flashes in pen next to the damage.
- **Helps between your own wedges** (status card on DEFEND = immune; on HEAL = cleanse): the helped wedge gets the sticker
  / loses it with a quick peel; no arch (as on the forecast, helps draw no line).

## Big moments
- **We take a wedge:** a stencil drops onto the corp plate, an acid spray bursts through it as mist, the stencil peels
  away leaving our paint and type icon, two or three drips run toward the rim, "TAKEN" in pen. ~1 s.
- **We lose a wedge:** a cold white solvent squeegee sweeps across; our paint smears and lifts off in flakes, the clean
  plate shows through, one gleam, "LOST" in pen. ~1 s. Past the 2-wedge block it also costs integrity: the integrity
  counter cracks and drops.
- **THREAT (corp wedge under a needle):** its plate border pulses cold white, it acts twice, then stamps the corp's
  signature status like a rubber stamp. The rest of the wheel dims a touch more.
- **Late step:** each DELAY wedge's stopwatch rings (a quick shake), then it acts.
- **Virus:** all virus wedges tick at once, not one by one: the biohazard stickers pulse, health drops, each count
  steps down by 1.
- **Spin:** the wheel turns with a ratchet click per step. The new THREAT gets a pen circle; the corp's next buffs drop
  in as printed tags. Then the new forecast draws itself in pen and your hand deals.
- **Win / loss:** the last wedge's take / loss plays, then the whole wheel gets sprayed over (win) or wiped clean (loss).

## Not in this round
Sound (only noted: rattle can and sticker slaps for us, servo clicks and printer ticks for the corp), the Godot port,
other corps' signature stamps, card-play animations before SEND IT.

---

## Questions: RULED 2026-12-06, all defaults (1A 2A 3A 4A 5A 6B 7A)
1. **Look of an action.** A: flat paint on the wheel, as above. B: the type icon lifts into a small 3D model and acts, as
   in the netrun round. Default **A**: the wheel is the painted zine look you picked; 3D would fight the paint.
2. **Same-type pacing.** A: ripple, 0.15 s apart, one beat per type. B: one wedge at a time, each in full. C: all of a
   type at once. Default **A**: keeps the real order readable at a third of B's length.
3. **Forecast during playback.** A: ink-in (each arch goes full, then is crossed off). B: the forecast fades at SEND IT
   and the actions draw fresh. C: the forecast stays as is. Default **A**: you see the plan come true.
4. **Speed and skip.** A: 1x / 2x toggle (remembered) and click to jump to the end. B: hold a key to fast-forward.
   C: both. Default **A**.
5. **Beat captions** (YOURS · CORP · LATE · VIRUS · SPIN in pen at the top). A: yes. B: no. Default **A**: the order is
   a rule the player should learn.
6. **Camera on big moments.** A: fixed. B: a slight push-in (~3%) on take, loss and THREAT. Default **B**.
7. **Corp gestures** (thin lines, printed tags, scan bars, squeegee; never paint). A: OK. B: give the corp more weight
   (heavier impacts, screen shake on its hits). Default **A**.

If a question has no answer, its default is taken when the visuals round starts.

# Cell-wide upgrades and the ARCHIVE: concept plan (writing only, for the designer)

2026-11-28. Asked by the designer: "spec up some concepts of what cell-wide upgrade could be (in writing only)" and "a conceptual plan
for ensure the user has a cohesive (theme appropriate) access to all the current and full game details". Nothing here is built.
Visuals come after the designer agrees.

Fixed by earlier rulings, so every concept below respects them: the corp never scales off the player build; no hired guns; raid slots
stay scarce (never add); no forced health loss; deterministic, seeded; no walls of text; every element needs a story reason AND a play reason.

What exists today: implants and talents are per operative. The netrun reward's "upgrade" pool is HQ capacity only (raid shop slot,
inventory, depot, vault, repair). The HQ WORKSHOP sells raid placeables. Nothing powers up the whole cell.

---------------------------------------------------------------------------------------------------------------------------------------
## Part 1: cell-wide upgrade concepts

### A. CONTACTS: the cell's network in the city (territory-bound)
- Story: every site you claim brings people who now owe the cell: a fixer, a street doc, a fence, a mechanic, a pirate radio DJ.
- Play: claiming a site offers a pick of 1 of 2 contacts tied to that site's type; the contact gives a small passive to the whole cell
  as long as you hold the site. Lose the site in a raid, lose the contact. Territory finally matters beyond the map.
- Examples (numbers are placeholders):
  - Fence: sell prices +25 % (operatives, weapons, stash).
  - Street doc: an operative returning from a lost netrun keeps 1 implant.
  - Mechanic: every barricade starts with +1 HP.
  - Pirate DJ: Heat from a netrun -2.
  - Courier: one item moves between stash and depot for free after each netrun.
  - Lookout: the raid brief shows one extra enemy unit's route.
- Where it lives: a city map pin board (each claimed site shows its contact's polaroid on the map) and an HQ "CONTACTS" panel.
- Limit: one contact per claimed site.

### B. DOCTRINE: stickers on the /root wheel (earned at milestones; the wheel idea for the cell)
- Story: the cell writes its rules: how it fights, how it hides, what it values. The HQ /root wheel already is the cell's heart.
- Play: milestones (tier 1 cleared, first corp site held through a raid, corp HQ hit, 5 netruns) each give 1 doctrine sticker from a
  pick of 3. Stickers go into /root wedges. Stickers on touching wedges that share a tag combine into a stronger version (the same
  ring-on-ring idea the designer liked for talents, at cell scale).
- Examples:
  - GHOST PROTOCOL: the first fight of each netrun starts with one pointer already placed.
  - SCORCHED EARTH: a site lost in a raid drops its corp -1 Integrity.
  - CELL DISCIPLINE: bench operatives earn half XP.
  - OPEN SOURCE: one extra card choice on every reward page.
  - HARDLINE: barricades +1 HP.
- Combo example: GHOST PROTOCOL beside OPEN SOURCE (both "INFO") = "LEAK": the reward page also shows the corp's next raid route.
- Limit: /root has 20 sectors; doctrine uses a few of them (e.g. 6 slots that open with milestones). A damaged /root sector turns its
  doctrine off until it is repaired. That ties HQ integrity to power and gives REPAIR a purpose.

### C. BENCH DUTIES: what the bench does (the designer's "bench passive powers")
- Story: operatives off the active four are not idle: they train, scavenge, watch the corp.
- Play: each bench operative is put on one duty at HQ. Duties by class:
  - TRAIN: +XP to one active operative.
  - SCAVENGE: +credits after each netrun.
  - SURVEIL: the next raid's composition is known one step earlier.
  - PATCH: +1 /root repair per netrun.
  - FORGE: one weapon star toward its next merge.
- Limit: one duty each, changed only at HQ. Gives the 6-operative roster a reason to exist and benching a choice, not a loss.

### D. INTEL: the stolen documents add up (corp knowledge, never corp scaling)
- Story: each netrun-complete page is a stolen corp report (PNC1). Filed together they expose Solace.
- Play: each report carries an intel fragment for a Solace file (fight types, raid units, the HQ). Completing a file unlocks a
  cell-wide reveal or edge for that file only. Examples: "Solace Turrets" file = turret wedges show their next shot; "Solace Raids"
  file = raid briefs show unit counts per wave. Knowledge, not stats: it never makes the corp weaker or stronger.
- Where it lives: the ARCHIVE's FILES on Solace (the stolen reports are the pages).

### Recommendation
Build B (Doctrine) as the main cell-wide layer: one place, a strong look, combos, and a tie to HQ integrity. Add C (Bench duties)
because the bench needs a reason now. Hold A (Contacts) and D (Intel) as later layers: A once raids and territory are settled, D after
the stolen-documents page (PNC1) is in.
Each layer stays small (one line of rule per item, a sticker or a polaroid, no text walls).

---------------------------------------------------------------------------------------------------------------------------------------
## Part 2: where the player sees everything (cohesive, in theme)

### The principle: one place to change things, one book to read them, one book per person
- HQ = where you CHANGE the cell (the workshop wall): loadouts, weapons rack, depot / vault, doctrine wheel, bench duties, repair,
  build, city services. Only at HQ.
- ARCHIVE = where you READ everything, anywhere: the cell's current state plus every possible thing in the game. Read-only.
- ROSTER = the people: a composition notebook with each operative's spread (photo, tag stickers, talents, implants, weapons, duty).
  Edits that belong to a person (talent picks, implant sockets) happen here, where the rules allow it.
These are the three physical objects. Everything else is a page inside one of them. Same notebook kit, so the look is consistent.

### Access from anywhere
- HUD: a bottom corner shows the top of two closed notebooks with their title boxes: ROSTER and ARCHIVE (the parked strip of
  2.4: marble band + title box). On every screen: city map, HQ, netrun street, fight, reward, shop, raid setup and raid playback.
- Click or hotkey (default: R = ROSTER, Tab = ARCHIVE) slides the book up, parks it and flips it open. ESC or the same key closes it.
- "Look it up": hover any sticker, implant, weapon, tag, enemy wedge or raid unit and press the ARCHIVE key: the ARCHIVE opens on that
  entry's page. That replaces tooltips (rule 4A, no tooltips) with something in theme.
- Fights and raid setup are turn-based, so opening a book changes nothing. Raid playback pauses while a book is open.

### The ARCHIVE's pages (three sections, colored page tabs)
1. OUR CELL (now): read-only mirror of HQ.
   - Crew: active four + bench as taped photos; clicking a photo opens that operative in the ROSTER.
   - Slap Stack: every sticker in the deck.
   - Armory: weapons owned (rack, stash, depot, vault) and raid placeables.
   - Cell-wide: the doctrine wheel, bench duties, contacts.
   - Territory: claimed sites with stationed operatives, Heat, HQ integrity, credits.
2. FILES (everything that exists): stickers, implants, weapons, talents, doctrine, tags (a glossary of tag stickers), Solace (fight
   types seen, raid units, the HQ). Three states per entry: owned (full color), seen (shown, not owned), unknown (silhouette "???").
   Discovery is part of the fun, and the player can always see what is still out there.
3. INCIDENT REPORTS: every stolen corp report from netrun-complete, in order. This is the campaign log the designer asked for earlier,
   in the corp's own voice, and the home of Intel (D) if built.

### What changes from today
- ARCHIVE leaves the HQ door and becomes a HUD notebook (HQ keeps a shelf spot for it, PNC1 2.9).
- The current ARCHIVE tabs (operatives, traits, talents, weapons, stickers, implants) become FILES. OUR CELL and INCIDENT REPORTS are new.
- The ROSTER notebook (city map crew dock today) becomes a HUD notebook too.
- Tooltips stay gone; "look it up" is the way in.

### Build order once agreed
1. HUD notebooks: ROSTER + ARCHIVE on every screen, open / close, hotkeys (rides on PNC1's notebook states and art-pass's open motion).
2. ARCHIVE OUR CELL pages.
3. FILES with the three discovery states.
4. "Look it up" from any hover.
5. INCIDENT REPORTS (after PNC1's stolen documents).
6. Doctrine wheel and bench duties (rules + HQ panels + ARCHIVE pages), behind config.
Visual: a capture sheet of the HUD books on each screen, the OUR CELL spread, a FILES page with the three states, and the doctrine wheel.

---------------------------------------------------------------------------------------------------------------------------------------
## Questions (answer as "1A 2B ..."; default in brackets)
1. Cell-wide layers to build first: A Doctrine + Bench duties (recommended), B Doctrine only, C all four, D other. [A]
2. Doctrine combos (touching wedges that share a tag combine): A yes, B no, plain stickers only. [A]
3. Damaged /root sectors switch their doctrine off until repaired: A yes, B no. [A]
4. Three books (HQ to change, ARCHIVE to read, ROSTER for people): A yes, B fold ROSTER into ARCHIVE (two objects), C other. [A]
5. HUD hotkeys: A R = ROSTER, Tab = ARCHIVE, B other keys. [A]
6. FILES shows unknown entries as silhouettes "???": A yes, B show everything from the start. [A]
7. Raid playback pauses while a book is open: A yes, B it keeps running. [A]

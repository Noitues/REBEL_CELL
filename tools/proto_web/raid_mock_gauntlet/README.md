# Raid Mock F: Gauntlet (Loop Hero)

Open `index.html` in a browser (no server needed). Check without a browser: `node check.js [--log]` (about 10 s). Balance table: `node bal.js [N]`.

1. One fixed route of 24 street tiles (yellow snake, p0 corp edge to p23 site door) and 12 slots beside it. A slot acts only on units standing on the route tiles it touches (dotted lines). The corp enters at p0 and walks the whole snake.
2. Each wave you hold 4 tiles and play 3 (click a card, then a highlighted slot, or a route tile for the BARRICADE): AMBUSH (ATTACK, hits the front unit passing), BARRICADE (DEFEND, on the route: units stop and break it), SAFEHOUSE (HEAL, mends touching tiles), JAMMER FIELD (STATUS, stuns), INTEL CACHE (+3 credits per wave it stands, but the corp sends an extra squad). Playing on an occupied slot swaps the tile. Undo is U.
3. Touching tiles merge and show it: CROSSFIRE (2 ambushes, +2 each), KILL BOX (ambush + a barricade holding a unit, +2), BLACKOUT (jammer + safehouse, 2-tick stun). Click an operative, then a tile it can stand on: GUNNER (ambush, +2), SAPPER (any tile or barricade, +4 HP), FIXER (safehouse, double mending), HACKER (jammer, stuns 2).
4. Press Run wave (Space). Every number appears on the tile that dealt or took it and in the log, with its counter (x2 / x0.5). A unit that stands 2 ticks at the site door takes 1 of 8 intel; 0 = the site falls. Tiles stay and mend a little between waves. Hold through 3 waves.
5. Counter cycle: DEFEND > ATTACK > HEAL > STATUS > DEFEND (x2 / x0.5). New raid deals a new hand order (seed shown).

# Raid Mock D: street hold

Open `index.html` in a browser (no server needed). Check without a browser: `node check.js [--log]`. Balance explorer: `node bal.js [N]`.

1. The site block sits in the middle of 8 street segments. Red vans show, one beat ahead, which squad type will land at which street end (icon, "in N" ticks); the van list names the best counter.
2. The game runs 4 ticks, then PAUSES at every command beat (yellow dashed border, banner). While paused: click one of your 4 squads, then a street; it walks there (2 ticks per street, dashed arrow with ETA). Press Continue (Space), Skip to next beat, or pick Slow / Normal / Fast.
3. Squads sharing a street fight on their own. Big numbers show every hit, with the counter: DEFEND > ATTACK > HEAL > STATUS > DEFEND (x2 on a win, x0.5 on a loss). A corp squad stops to fight any of your squads in its street.
4. A corp squad that reaches the site block spends 4 ticks pulling 1 intel (PULLING n/4) then leaves; kill it first. 5 intel; 0 = site falls. A downed squad returns to the site after 6 ticks at 60% HP. Hold through 6 vans.

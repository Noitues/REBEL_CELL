# Raid Mock C: floor plan

Open `index.html` in a browser (no server needed). Check without a browser: `node check.js [--log]`. Balance explorer: `node bal.js [N]`.

1. PLAN: drag the 4 operatives and 3 gear pieces onto the L-shaped floor (or click a piece, then a cell). R or the Rotate button turns it. Gold stars on a piece's edge buff the piece they touch (drawn as a dashed gold link and a label).
2. Three red doors each have a queue of corp cards (type, HP, damage). The front card attacks the piece nearest its door; your pieces hit the nearest door's front card in range. Counters: DEFEND > ATTACK > HEAL > STATUS > DEFEND (x2 on a win, x0.5 on a loss).
3. WATCH with Slow / Normal / Fast / Step / Skip. Yellow bars are cooldowns filling, red bars are the breach, every hit is a big number and a log line. A piece standing on a door's entry cell slows its breach to a third.
4. A card whose breach bar fills reaches the core room and pulls 1 intel (6 intel; 0 = site falls). Pieces knocked out rest the next wave. Rearrange between waves; survive 3.

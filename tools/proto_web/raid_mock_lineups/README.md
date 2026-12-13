# Raid Mock A: road lineups

Open `index.html` in a browser (no server needed). Check without a browser: `node check.js [--log]`.

1. Three roads meet at the site. Each wave the corp sends a column down each road (cards: type, HP, DMG, ability).
2. PLAN: drag the 4 operatives onto roads (or use the Rd N/E/S buttons); the arrows reorder, front first.
3. Only the FRONT cards trade hits. Counters: DEFEND > ATTACK > HEAL > STATUS > DEFEND (x2 on a win, x0.5 on a loss).
   HACKER marks the enemy front, GUNNER deals +2 to marked units; Mortar shells your back unit.
4. WATCH with Play / Step / Skip: every hit is a big number and a log line (base, bonus, counter, guard).
5. A road is held if your line survives; each corp unit left on a lost road costs 1 intel (6 intel; 0 = site falls).
   Knocked-out operatives rest the next wave. Survive 3 waves.

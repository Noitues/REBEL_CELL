// How the browser's raids end for its own bot, to hold the game's against (`campaigns.gd`): whole campaigns of the browser, every netrun counted as won, every raid
// played by raid_bot.js. Nothing in the browser build is changed.
// Next to <out.jsonl>, in orders/, it writes what each raid was made from, as `raid_record.js` does, for `raid_orders.js`.
// Usage: node tools/raid_b/browser_raids.js <first seed> <last seed> <out.jsonl> [careful|plain] [buy: 1|0] [tries] [folder of the browser build]
'use strict';
const fs = require('fs'), path = require('path'), [from, to, out, who = 'careful', buy = '1', tries = '1', folder] = process.argv.slice(2);
const folderOf = path.dirname(out) + '/orders'; fs.mkdirSync(folderOf, { recursive: true });
const web = path.resolve(folder || path.join(__dirname, '../proto_web/joined2')), A = require(path.join(web, 'node_api.js')), G = A.core(), S = G.S;
const B = require(path.join(web, 'raid_bot.js')), K = require(path.join(web, 'camp_bot.js'))(G, B, { buy: buy === '1' });
for (let seed = +from; seed <= +to; seed++) {
  const g = new A.Game({ seed }), j = g.j, c = j.c, raids = []; let guard = 0; G.game = j;
  while (G.phase() !== 'end' && guard++ < 2000 && raids.length < 4) {
    const p = G.phase(); if (p === 'net') { const x = g.apply({ type: 'skip' }); if (!x.ok) throw new Error(x.why); continue; }
    if (p !== 'raid') { K.step(); continue; }
    let at = null; const make = S.newRaid; S.newRaid = (sd, o) => { at = [sd, JSON.parse(JSON.stringify(o))]; return make(sd, o); }; c.s = G.again(); S.newRaid = make;
    const s = c.s, start = s.ev, row = { kind: c.raid, hard: !!c.hard, crew: c.crew.length, levels: j.C.crew.map(o => o.level), held: c.held.length, start, upgrades: (c.power || []).slice(), hq: c.hq, credits: j.credits, bought: JSON.stringify(s.bought || null), blocks: s.stock && s.stock.blocks, traps: s.stock && s.stock.traps, units: s.units.length }; const { lasting, held, open, world, map, ...base } = s.streets; fs.writeFileSync(path.join(folderOf, seed + '_' + raids.length + '.json'), JSON.stringify({ name: seed + '_' + raids.length, seed: at[0], opts: Object.assign(at[1], { base }) }));
    B.play(who, s, seed * 10 + raids.length, { quick: true, tries: +tries }); const q = s.result; raids.push(Object.assign(row, { left: q.left === undefined ? s.ev : q.left, band: q.band, clean: !!q.clean, stayed: !!q.stayed, cost: q.cost }));
    const no = S.closeRaid(c); if (no) throw new Error(no);
  }
  fs.appendFileSync(out, JSON.stringify({ seed, end: G.phase(), raids }) + '\n');
}

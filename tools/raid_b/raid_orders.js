// What raids are made of, side by side, and how the browser's careful bot ends them when one thing is changed: to find what makes one hard. Reads raids as `campaigns.gd --keep`
// or `browser_raids.js` (orders/) wrote them. Nothing in the browser build is changed.
// Usage: node tools/raid_b/raid_orders.js <folder> [kind of raid] ['{"name": {change of the raid}, ...}'] [out.jsonl]     a change: any field of the raid, or fifth: 1 (one person more), plus: evidence more or less, talents: null, take: fields and from: a folder of other raids to take them from, set: numbers of growth.js such as {"WAVE.TROOPERS": [0, 0, 3, 2]} ...
'use strict';
const fs = require('fs'), path = require('path'), web = path.join(__dirname, '../proto_web/joined2'), S = require(path.join(web, 'raid_rules.js')), B = require(path.join(web, 'raid_bot.js'));
const [dir, kind = '1', changes = '{"as it is": {}}', out] = process.argv.slice(2), real = S.G.worldOf, base = JSON.parse(JSON.stringify({ WAVE: S.GROW.WAVE })), C = JSON.parse(changes);
let no = 0; fs.readdirSync(dir).filter(n => n.endsWith('_' + kind + '.json')).sort().forEach(name => {
  const f = JSON.parse(fs.readFileSync(path.join(dir, name), 'utf8')), world = f.world && Object.assign({}, f.world, { districts: f.world.districts.map(d => Object.assign({ size: d.lots.length }, d)) }); S.G.worldOf = seed => world && seed === f.opts.world ? world : real(seed);
  for (const what of Object.keys(C)) {
    const o = Object.assign(JSON.parse(JSON.stringify(f.opts)), C[what]); if (typeof C[what].plus === 'number') { o.more = (o.more || 0) + C[what].plus; delete o.plus; }
    if (C[what].take) { const L = fs.readdirSync(C[what].from).filter(n => n.endsWith('_' + kind + '.json')).sort(), b = JSON.parse(fs.readFileSync(path.join(C[what].from, L[no++ % L.length]), 'utf8')).opts; C[what].take.forEach(k => { o[k] = b[k]; }); if (C[what].take.includes('crew')) o.locks = {}; delete o.take; delete o.from; }
    delete o.set; S.GROW.set(base); S.GROW.set(C[what].set);
    if (C[what].fifth) { const has = o.crew.map(q => q.kind); o.crew = o.crew.concat({ sign: 'FIFTH', kind: ['SAPPER', 'FIXER', 'GUNNER', 'HACKER'].find(k => !has.includes(k)) || 'SAPPER' }); }
    const s = S.newRaid(f.seed, o); s.crew.length; const t = B.play('careful', s, f.seed, { quick: true, tries: 1 });
    const row = { name, what, start: s.start, left: s.result.left, clean: !!s.result.clean, way: s.streets.way, out: s.streets.out, units: s.units.length, crew: s.crew.length, talents: Object.values(o.talents || {}).flat().length, power: (o.power || []).length, held: o.held.length, sites: JSON.stringify(s.sites), blocks: t.pieces, bought: JSON.stringify(o.bought || 0), more: o.more, hard: !!o.hard, corners: s.streets.corners.length, steps: s.steps };
    if (out) fs.appendFileSync(out, JSON.stringify(row) + '\n'); else console.log(JSON.stringify(row));
  }
});

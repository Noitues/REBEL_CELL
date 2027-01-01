// Writes down how the browser pays and offers upgrades, to hold RaidBUpgrades against: campaigns played by the browser's own bot, the netruns counted
// as won, picks drawn by dice of this script (good ones, none at all, and ones that must be refused).
// Nothing in the browser build is changed.
// Usage: node tools/raid_b/upgrades_fixture.js <first seed> <last seed> <out.json> [raids a campaign]
// The committed set: node tools/raid_b/upgrades_fixture.js 4 11 tests/fixtures/raid_b/upgrades_won.json 8
'use strict';
const fs = require('fs'), path = require('path'), web = path.join(__dirname, '../proto_web/joined2');
const A = require(path.join(web, 'node_api.js')), G = A.core(), S = G.S, W = S.G, B = require(path.join(web, 'raid_bot.js')), K = require(path.join(web, 'camp_bot.js'))(G, B);
const [from, to, out] = [+process.argv[2], +process.argv[3], process.argv[4]], RAIDS = +(process.argv[5] || 8), met = {}, see = k => { met[k] = (met[k] || 0) + 1; };
const powers = S.POWERS.map(k => { const p = S.POWER[k]; return { id: k, cls: p.cls || '', needs: p.needs ? p.needs[0] : [] }; });
function campaign(seed) {
  const g = new A.Game({ seed }), j = g.j, c = j.c, rows = [], r = W.rng(seed * 977 + 5), of = l => l[Math.floor(r() * l.length)]; let n = 0, guard = 0; G.game = j;
  while (G.phase() !== 'end' && guard++ < 900 && n < RAIDS) {
    const p = G.phase();
    if (p === 'net') { const was = j.nets.length, x = g.apply({ type: 'skip' }); if (!x.ok) throw new Error('skip: ' + x.why); const q = j.nets[was]; if (q && q.won && q.tier < 4) { rows.push({ how: 'site', tier: q.tier }); see('tier ' + q.tier); } continue; }
    if (p === 'raid') {
      c.hq = 100; B.play('plain', c.s, seed * 10 + n, { quick: true, tries: 1 });
      if (n % 3 && !c.s.result.stayed) { const left = n % 3 > 1 ? 0 : Math.min(c.s.ev, 12); c.s.ev = left; c.s.result = Object.assign({}, c.s.result, S.fate(c.s, left), { left, clean: !left }); } // the bot rarely burns everything
      n++; const f = c.s.result, no = S.closeRaid(c); if (no) throw new Error('close: ' + no); see('raid pays ' + f.up); rows.push({ how: 'raid', up: f.up, upgrades: c.power.slice(), kind: c.raid }); continue;
    }
    if (p !== 'gain') { K.step(); continue; }
    const offer = c.offer.slice(), row = { how: 'offer', owed: c.gains, crew: c.crew.map(q => q.kind), offer, tries: [] }, ask = (k, drop) => { const why = S.pick(c, k || null, drop || undefined); row.tries.push([k, drop, why]); see(why || (k ? drop ? 'replaced' : 'taken' : 'none taken')); return !why; };
    rows.push(row); see('offer');
    if (r() < 0.2) ask(of(S.POWERS.filter(k => !offer.includes(k))), ''); if (r() < 0.06) { ask('', ''); row.upgrades = c.power.slice(); continue; }
    const k = of(offer); if (!S.mustDrop(c, k)) ask(k, ''); else { ask(k, ''); ask(k, of(S.distinct(c.power))); } row.upgrades = c.power.slice();
  } return { seed: c.seed, rows };
}
const l = []; for (let s = from; s <= to; s++) l.push(campaign(s)); fs.mkdirSync(path.dirname(out), { recursive: true });
fs.writeFileSync(out, JSON.stringify({ build: G.BUILD, powers, campaigns: l }).replace(/\{"how"/g, '\n{"how"') + '\n');
console.log(l.length + ' campaigns, ' + Math.round(fs.statSync(out).size / 1024) + ' KB', JSON.stringify(met));

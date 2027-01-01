// Plays one raid of the game with the browser's own bot, for measurements: the city has the same corners and streets there, only the districts are the campaign's,
// so they are handed over with the raid. What comes back are the moves in the game's words (RaidBInput); the game then plays them by its own rules (`browser_player.gd`).
// Nothing in the browser build is changed.
// Usage: node tools/raid_b/raid_by_browser_bot.js <raid.json> <moves.json> [tries] [careful|plain]
'use strict';
const fs = require('fs'), path = require('path'), web = path.join(__dirname, '../proto_web/joined2'), [from, to, tries = '1', who = 'careful'] = process.argv.slice(2);
const S = require(path.join(web, 'raid_rules.js')), B = require(path.join(web, 'raid_bot.js')), f = JSON.parse(fs.readFileSync(from, 'utf8'));
const world = Object.assign({}, f.world, { districts: f.world.districts.map(d => Object.assign({ size: d.lots.length }, d)) }), real = S.G.worldOf; S.G.worldOf = seed => seed === f.opts.world ? world : real(seed);
const s = S.newRaid(f.seed, f.opts), l = [], MOVES = ['post', 'guard', 'block', 'trap', 'twin', 'wire', 'gate', 'undo', 'start', 'step', 'fire', 'spring', 'sacrifice', 'drive', 'rearm', 'rewire', 'aim', 'stay'], first = s.places[0].d;
const site = d => d === world.home ? 0 : f.opts.held.indexOf(d) + 1, use = x => x.trap !== undefined ? { do: 'spring', trap: x.trap } : x.feature !== undefined ? { do: 'spring', feature: x.feature } : { do: 'container', street: x.yard, off: x.off === undefined ? -1 : x.off };
const WORDS = {
  post: (d, sign) => ({ do: 'post', site: site(d), sign: sign || '' }), guard: sign => ({ do: 'post', site: site(s.goals ? world.home : first), sign }), block: e => ({ do: 'wall', street: e }), trap: (n, kind) => ({ do: 'trap', corner: n, kind }),
  twin: n => ({ do: 'double', corner: n }), wire: n => ({ do: 'wire', corner: n }), gate: e => ({ do: 'gate', street: e }), start: () => ({ do: 'start' }), step: () => ({ do: 'step' }), fire: use, spring: use, sacrifice: card => ({ do: 'burn', card }),
  drive: (e, x) => ({ do: 'drive', from: e, to: x }), rearm: n => ({ do: 'again', corner: n }), aim: (n, x) => ({ do: 'aim', corner: n, to: x }), rewire: (n, x) => ({ do: 'reroute', from: n, to: x }), stay: yes => ({ do: 'stay', yes: !!yes }),
};
let deep = 0;
MOVES.forEach(k => { const own = S[k]; S[k] = (q, ...a) => {
  if (q !== s || deep) return own(q, ...a); const undos = s.undo.length; deep++; let out; try { out = own(q, ...a); } finally { deep--; }
  const no = typeof out === 'string' ? out : out && out.err; if (no) return out;
  // `back`: the entry that would take a move back. One that was taken back by UNDO is dropped; one that a second click took away stays, and so does the click
  const gone = l.filter(x => x.back && !s.undo.includes(x.back)); if (k === 'undo') { gone.forEach(x => l.splice(l.indexOf(x), 1)); return out; } gone.forEach(x => { x.back = null; });
  l.push({ m: WORDS[k](...a), back: s.undo.length > undos ? s.undo[s.undo.length - 1] : null }); return out;
}; });
B.play(who, s, f.seed, { quick: true, tries: +tries });
fs.writeFileSync(to, JSON.stringify({ moves: l.map(q => q.m), left: s.result.left, band: s.result.band, clean: !!s.result.clean }));

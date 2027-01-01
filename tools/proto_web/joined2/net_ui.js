// The screens of a netrun beside its fight: the street, a reward, the MAINFRAME, a find. The fight itself is fight_ui.js; both live in the same shadow root.
// NetUI(N, face) -> {CSS, html(C), key(e, k, C)}; face(card, number, attributes, note) is the card of the fight page. Every button carries data-move: a move id of street.js.
'use strict';
(function (root) {
  const CSS = `
.body{padding-block:8px}
#app{max-width:1400px;grid-template-columns:236px minmax(0,1fr) 236px}
#app .panel{box-sizing:border-box;max-height:calc(100vh - 66px);overflow:auto;gap:6px}
#mid{gap:6px}#legend .wd{font-size:12.5px;line-height:1.3;color:var(--dim)}#legend .wd b{color:var(--ink);font-weight:700}#legend #now{display:flex;flex-direction:column;gap:3px}#tip{height:40px;line-height:20px;overflow:hidden}
#mid{height:calc(100vh - 58px)} /* the fight is as high as the window: the wheel gets what the hand leaves, and nothing under it moves it */
#wheel{flex:1 1 0;min-height:0;min-width:0;max-width:none;aspect-ratio:auto}
#hand{flex:0 0 178px;flex-wrap:nowrap;align-items:stretch}
#hand .card{flex:0 1 148px;min-width:0;overflow:hidden;padding:6px 8px}#hand .card .txt{font-size:12.5px;line-height:1.25}#hand .card .key{margin-top:auto}
button.b.go.doom{background:var(--bad);border-color:var(--bad);padding-inline:8px;letter-spacing:.01em}#wheel text[x="360"]:not([style]){paint-order:stroke;stroke:#070a0f;stroke-width:4px}#ends{font-size:13px;line-height:1.35;color:var(--dim)}#rule.new{outline:2px solid var(--corp);outline-offset:4px}
#bar{gap:5px;flex-wrap:nowrap;align-items:stretch}#bar .b{padding-inline:9px;white-space:nowrap}#bar .b.go{padding-inline:14px}#bar .b.help8{padding:3px 8px;letter-spacing:0;font-size:12px;line-height:1.3;display:flex;flex-direction:column;align-items:center;justify-content:center}#bar .b.help8 span{font-weight:600;max-width:100%;overflow:hidden;text-overflow:ellipsis}#bar .b.help8{flex:0 1 auto;min-width:64px}#bar{justify-content:safe center;min-width:0}#bar .b[data-a="deal"]{flex:0 1 190px;min-width:130px;white-space:normal;font-size:12px;line-height:1.2;letter-spacing:0;padding-block:3px}
.ex{text-decoration:underline dotted;text-underline-offset:2px}
.fx{grid-template-columns:minmax(0,1fr) minmax(0,1fr);line-height:1.1}.fx div{white-space:normal;min-width:0;font:600 11px/1.1 var(--disp)}.fx svg{flex:none}
#hand .fx{gap:3px 2px}#hand .fx div{font-size:10px;gap:2px}#hand .fx svg{width:11px;height:11px}#app.many #hand .card{padding-inline:6px}
#app.many #hand{margin-inline:-250px}#app.many .panel{max-height:calc(100vh - 250px)} /* more than six cards: they go under the panels too */
#app.most #hand{gap:5px}#app.most #hand .card{padding-inline:4px}#app.most #hand .fx{grid-template-columns:minmax(0,1fr);gap:1px}#app.most #hand .nm{letter-spacing:-.03em!important}
#screen:empty{display:none}
#screen{max-width:1320px;margin:0 auto;padding-top:8px}
#screen h1{font-size:24px;margin:0 0 4px}
#screen p{margin:4px 0 10px;font-size:15px;color:var(--dim)}
#screen .bad{color:var(--bad)}#screen .good{color:var(--good)}#screen .you{color:var(--you)}
#screen .life{display:flex;gap:22px;align-items:center;margin:0 0 10px;font-size:15px}
#screen .hp{width:260px;height:12px;background:#0e151f;border:1px solid var(--line)}#screen .hp i{display:block;height:100%;background:var(--good)}
#screen .cards{display:flex;gap:14px;flex-wrap:wrap;margin:8px 0 14px}
#screen .cards .card{width:196px;min-height:150px;padding:10px 12px}#screen .cards .card .nm{font-size:16px;padding-right:14px;letter-spacing:.01em}#screen .cards .card .txt{font-size:13px}#screen .cards .card .fx{font-size:11.5px}
#screen .card:disabled{opacity:.45;cursor:not-allowed}
.card .note{font:700 13px var(--mono);color:var(--you);margin-top:auto}
#screen .imp{border:1px solid var(--jam);background:#141627;color:var(--ink);padding:12px 14px;width:300px;min-height:104px;text-align:left;cursor:pointer;font:400 14px/1.35 var(--disp)}
#screen .imp b{display:block;font-size:18px;color:var(--jam);letter-spacing:.03em;margin-bottom:4px}#screen .imp:hover{border-color:var(--ink)}#screen .imp:disabled{opacity:.45;cursor:not-allowed}
#screen h3{font-size:12px;letter-spacing:.16em;color:var(--dim);margin:12px 0 4px}
#screen .two{display:flex;gap:40px;flex-wrap:wrap}
#screen .chips{display:flex;flex-wrap:wrap;gap:6px}#screen .chips button{font:600 13px var(--disp);padding:6px 10px;background:#0e151f;color:var(--ink);border:1px solid var(--line);cursor:pointer}#screen .chips button:hover{border-color:var(--you)}#screen .chips button:disabled{opacity:.45;cursor:not-allowed}
#screen .bar{display:flex;gap:10px;margin-top:14px;align-items:center}
#say{min-height:42px;font-size:15px;line-height:1.35;margin-top:4px}#say .dim{color:var(--dim)}
#help8{margin:0 0 6px;font-size:15px}#help8 b{color:var(--good);margin-left:10px}#help8 .rests{color:var(--dim);margin-left:10px}
#street{width:100%;height:calc(100vh - 334px);min-height:380px;display:block}
#street .go{cursor:pointer}#street .go:hover rect{stroke-width:4}
#screen .foot{display:flex;gap:26px;color:var(--dim);font-size:13px;align-items:flex-start}#screen .foot>div{flex:1 1 0}#screen .foot b{color:var(--ink)}
`;
  const COLOR = { fight: '#ff5fa2', elite: '#ff8a4a', rack: '#ffb433', shop: '#9cc0ff', event: '#b594ff', boss: '#ff5fa2' };
  function NetUI(N, face) {
    const FW = N.FW, SG = N.SG, esc = t => String(t).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
    const count = l => { const m = {}; l.forEach(k => { m[k] = (m[k] || 0) + 1; }); return Object.keys(m).sort((a, b) => FW.cname(a) < FW.cname(b) ? -1 : 1).map(k => ({ k, n: m[k] })); };
    const deck = o => count(o.deck).map(q => (q.k === N.cardOf(o) && o.wheel.core ? '<span class="ex" title="' + esc(FW.CHANGED[o.wheel.core].say) + '">◈ ' + esc(FW.cname(q.k)) + '</span>' : esc(FW.cname(q.k))) + (q.n > 1 ? ' ×' + q.n : '')).join(', '), imps = o => o.imps.map(k => '<span class="ex" title="' + esc(FW.PERKS[k].line) + '">' + esc(FW.PERKS[k].nm) + '</span>').join(', ') || 'none';
    const go = (id, t, cls, off) => '<button class="b ' + (cls || '') + '" data-move="' + esc(id) + '"' + (off ? ' disabled' : '') + '>' + t + '</button>', attr = (id, off) => 'data-move="' + esc(id) + '"' + (off ? ' disabled' : '');
    const cards = (l, id, price, have) => '<div class="cards">' + l.map((k, i) => face(k, i, attr(id + k, price && price(k) > have), price ? price(k) + ' credits' : '')).join('') + '</div>';
    const implant = (k, id, note, off) => '<button class="imp" ' + attr(id, off) + '><b>' + esc(FW.PERKS[k].nm) + '</b>' + esc(FW.PERKS[k].line) + (note ? '<br><span class="you">' + note + '</span>' : '') + '</button>';
    /** Who runs, how they are, what they carry: the same line on every screen. */
    function life(C) { const R = C.run, o = N.runner(C); return '<div class="life"><b class="you">' + o.cs + '</b><span>' + o.cls + '</span><span class="hp"><i style="width:' + Math.round(100 * N.health(R) / N.RULES.SCALE) + '%"></i></span><span>health <b>' + N.health(R) + '</b> of ' + N.RULES.SCALE + '</span><span style="color:var(--dim)">' + o.cs + ' is lost at health 0, or with no wedge left in a fight.</span></div>'; }
    /** Who can help in the next fight, and who rests: known before the next step is chosen. */
    const ready = C => { const l = N.helpers(C); return '<div id="help8">Help in the next fight:' + (l.map(h => h.rest ? '<span class="rests">' + h.id + ' RESTS: ' + FW.restSay(h.rest) + '</span>' : '<b>' + h.id + '</b> ' + N.helpSay(h)).join('') || ' nobody.') + (l.some(h => h.pause) ? '<span class="rests">Whoever helps rests afterwards.</span>' : '') + '</div>'; };
    /** A patch-up in the health the player sees. */
    const patch = (C, n) => N.gain(C, n) ? 'PATCH UP: HEALTH +' + N.gain(C, n) : 'HEALTH IS FULL';
    const foot = C => { const o = N.runner(C); return '<div class="foot"><div>Deck of <b>' + o.deck.length + '</b>: ' + deck(o) + '</div><div>Implants of ' + o.cs + ': <b>' + imps(o) + '</b></div></div>'; };

    /** The line under the street: who waits at the step pointed at and what it is for; pointed at nothing, what to do. */
    function say(C, id) {
      const n = id === undefined ? null : C.run.sg.layers.flat().find(q => String(q.id) === String(id)); if (!n) return '<span class="dim">Point at a step: who waits there, and what it is for.</span>'; const eid = SG.isFightNode(n) && N.enemy(C, n), t = N.purpose(C, n); return '<b style="color:' + COLOR[n.type] + '">' + N.NODE[n.type] + (eid ? ', ' + esc(FW.ENEMIES[eid].nm) : '') + '</b> ' + (eid ? esc(FW.ENEMIES[eid].say) + (n.type === 'fight' ? '' : ' <span class="dim">' + t[0].toUpperCase() + t.slice(1) + '.</span>') : t[0].toUpperCase() + t.slice(1) + '.');
    }
    function street(C) {
      const R = C.run, sg = R.sg, next = N.next(C).map(n => n.id), W = 1320, H = 540, gap = (W - 142) / (sg.depth - 1), w = Math.min(142, Math.floor(gap) - 8), off = 71 - (142 - w) / 2 + 1, x = n => off + (n.layer - 1) * (W - 2 * off) / (sg.depth - 1), y = n => sg.layers[n.layer - 1].length === 1 ? H / 2 : 62 + n.row * (H - 124) / 3, h = [];
      sg.layers.flat().forEach(n => n.links.forEach(id => { const m = N.node(C, id), i = R.path.indexOf(n.id), on = i >= 0 && R.path[i + 1] === id, can = R.pos === n.id; h.push('<line x1="' + x(n) + '" y1="' + y(n) + '" x2="' + x(m) + '" y2="' + y(m) + '" stroke="' + (on || can ? '#ffb433' : '#2b3a50') + '" stroke-width="' + (on ? 6 : can ? 4 : 2) + '"' + (can ? ' stroke-dasharray="9 6"' : '') + '/>'); }));
      sg.layers.flat().forEach(n => { const can = next.includes(n.id), was = R.path.includes(n.id), here = R.pos === n.id, c = COLOR[n.type], fight = SG.isFightNode(n), nm = fight ? FW.ENEMIES[N.enemy(C, n)].nm : '', size = Math.min(13, (w - 8) / (nm.length * 0.66)), two = size < 11 && nm.includes(' ') ? [nm.slice(0, nm.lastIndexOf(' ')), nm.slice(nm.lastIndexOf(' ') + 1)] : [nm]; h.push('<g ' + 'class="node' + (can ? ' go" data-move="go:' + n.id : '') + '" data-node="' + n.id + '"><rect x="' + (x(n) - w / 2) + '" y="' + (y(n) - 27) + '" width="' + w + '" height="54" fill="' + (here ? '#2b2414' : '#111924') + '" stroke="' + (here ? '#ffb433' : can ? c : '#33445e') + '" stroke-width="' + (can || here ? 2.5 : 1.5) + '"/><g opacity="' + (can || here ? 1 : was ? 0.8 : 0.6) + '"><text x="' + x(n) + '" y="' + (y(n) - (fight ? two.length > 1 ? 11 : 5 : -6)) + '" text-anchor="middle" font-size="15" font-weight="800" fill="' + c + '">' + N.NODE[n.type] + '</text>' + (fight ? two.map((t, i) => '<text x="' + x(n) + '" y="' + (y(n) + (two.length > 1 ? 5 + 14 * i : 15)) + '" text-anchor="middle" font-size="' + (two.length > 1 ? 12 : Math.round(size * 10) / 10) + '" fill="#e9eff6">' + esc(t) + '</text>').join('') : '') + '</g></g>'); });
      return '<h1>' + esc(R.name) + (R.hq ? '' : ', tier ' + R.st) + '</h1>' + life(C) + ready(C) + '<svg id="street" viewBox="0 0 ' + W + ' ' + H + '" preserveAspectRatio="xMidYMid meet">' + h.join('') + '</svg><div id="say">' + say(C) + '</div><div class="bar">' + (R.ask ? '<span class="bad">Give up? ' + N.runner(C).cs + ' is lost for good.</span>' + go('abandon:confirm', 'YES, GIVE UP') + go('abandon:cancel', 'NO', 'go') : '<span>Pick the next step. ' + (R.hq ? 'Beat ' + FW.ENEMIES[C.boss].nm + ' at the end.' : 'Win the last SERVER RACK to win the netrun.') + '</span>' + go('abandon', 'GIVE UP')) + '</div>' + foot(C);
    }
    function reward(C) {
      const f = C.offer, P = N.prices(C), o = N.runner(C); return '<h1>' + (f.plain ? 'TAKE ONE CARD' : 'WHEEL TAKEN') + '</h1>' + life(C) + (f.plain ? '' : '<p><b class="good">+' + f.cred + ' credits</b>' + (f.safe ? '. A SERVER RACK is yours: your credits are safe.' : '') + '</p>') +
        (f.impTaken ? '' : '<h3>AN IMPLANT FOR ' + o.cs + '</h3><div class="cards">' + implant(f.imp, 'imp:' + f.imp) + '</div>' + go('imp:skip', 'NO IMPLANT')) + (f.taken ? '' : '<h3>ONE CARD FOR ' + o.cs + (f.more ? ', THEN ONE MORE' : '') + '</h3>' + cards(f.cards, 'card:') + '<div class="bar">' + go('card:skip', 'NO CARD') + go('reroll', 'THREE OTHERS, ' + P.reroll + ' CREDITS', '', N.purse(C) < P.reroll) + '</div>') + '<div style="height:18px"></div>' + foot(C);
    }
    function shop(C) {
      const f = C.offer, P = N.prices(C), o = N.runner(C), have = N.purse(C), R = C.run, small = o.deck.length <= N.RULES.DECK_MIN, chips = (id, off) => '<div class="chips">' + count(o.deck).map(q => '<button ' + attr(id + q.k, off || id === 'swap:' && !N.swapPool(q.k, o.cls).length) + '>' + esc(FW.cname(q.k)) + (q.n > 1 ? ' ×' + q.n : '') + '</button>').join('') + '</div>';
      return '<h1>MAINFRAME</h1>' + life(C) + '<div class="two"><div><h3>CARDS</h3>' + (f.buy.length ? cards(f.buy, 'buy:', N.cardPrice, have) : '<p>All bought.</p>') + '</div><div><h3>IMPLANT' + (f.more ? 'S' : '') + '</h3><div class="cards">' + (N.chipsOf(f).map(k => implant(k, 'buyimp:' + k, N.chipPrice(k) + ' credits', N.chipPrice(k) > have)).join('') || '<p>None left.</p>') + '</div></div></div>' +
        '<h3>REMOVE A CARD, ' + P.remove + ' CREDITS</h3>' + chips('remove:', small || P.remove > have) + '<h3>SWAP A CARD FOR ANOTHER OF ITS RARITY, ' + P.swap + ' CREDITS' + (f.swapped.length ? ' <span class="good">' + f.swapped.map(q => esc(FW.cname(q[0]) + ' → ' + FW.cname(q[1]))).join(', ') + '</span>' : '') + '</h3>' + chips('swap:', P.swap > have) +
        '<div class="bar">' + go('patch', patch(C, N.RULES.PATCH[0]) + ', ' + P.patch + ' CREDITS', '', !N.gain(C, N.RULES.PATCH[0]) || P.patch > have) + go('leave', 'MOVE ON', 'go') + '</div><div style="height:12px"></div>' + foot(C);
    }
    function find(C) {
      const f = C.offer, o = N.runner(C), R = C.run, have = N.purse(C), Q = N.RULES, box = (h, p, l) => '<h1>' + h + '</h1>' + life(C) + '<p>' + p + '</p>' + l + '<div style="height:18px"></div>' + foot(C);
      if (f.what === 'MARKET') return box('BLACK MARKET', 'One deal.', '<div class="bar">' + go('buy', 'ONE OF THREE CARDS, ' + Q.MARKET[0] + ' CREDITS', '', have < Q.MARKET[0]) + go('leave', 'MOVE ON', 'go') + '</div><h3>OR SELL A CARD FOR ' + Q.MARKET[1] + ' CREDITS</h3><div class="chips">' + count(o.deck).map(q => '<button ' + attr('sell:' + q.k, o.deck.length <= Q.DECK_MIN) + '>' + esc(FW.cname(q.k)) + (q.n > 1 ? ' ×' + q.n : '') + '</button>').join('') + '</div>');
      if (f.what === 'CRATE') return box('LOCKED CRATE', 'Credits, a card or an implant inside.', '<div class="bar">' + go('pry', 'PRY IT OPEN, ' + Q.CRATE[0] + ' CREDITS', '', have < Q.CRATE[0]) + go('leave', 'MOVE ON', 'go') + '</div>');
      if (f.what === 'OPEN') return box('CRATE OPEN', f.got ? '<b class="good">' + esc(FW.PERKS[f.got].nm) + '</b>: ' + esc(FW.PERKS[f.got].line) : '<b class="good">+' + Q.CRATE[1] + ' credits</b>', '<div class="bar">' + go('leave', 'MOVE ON', 'go') + '</div>');
      return box('DEAD DROP', 'Take one thing.', (f.chip ? '<div class="cards">' + implant(f.chip, 'implant') + '</div>' : '') + '<div class="bar">' + go('heal', patch(C, Q.FIND_HEAL), '', !N.gain(C, Q.FIND_HEAL)) + go('card', 'ONE OF THREE CARDS') + go('leave', 'MOVE ON', 'go') + '</div>');
    }
    const html = C => ({ street, reward, shop, find }[C.screen] || (() => ''))(C);
    /** The move behind a key: 1 to 9 the choices in the order they stand on the screen, Space the way on. '' = none. */
    function key(k, C) { const l = N.moves(C), n = +k - 1; if (C.screen === 'street') { const g = l.filter(m => /^go:/.test(m.id)); return k === ' ' || k === 'enter' ? g.length === 1 ? g[0].id : '' : g[n] ? g[n].id : ''; } if (k === ' ' || k === 'enter') return l.some(m => m.id === 'leave') ? 'leave' : ''; if (C.screen === 'reward' && !C.offer.taken && C.offer.cards[n]) return 'card:' + C.offer.cards[n]; return ''; }
    return { CSS, html, key, deck, imps, say };
  }
  NetUI.CSS = CSS; if (typeof module === 'object' && module.exports) module.exports = NetUI; else root.NetUI = NetUI;
})(typeof self !== 'undefined' ? self : this);

// The page of the joined campaign: a bar at the top that is always there, and below it one half at a time: the raid page of Slow Burn 13, the netrun page of Campaign B (each in a shadow root of its own, so that no name, id or style of one meets the other), or a screen of its own between them.
'use strict';
(function () {
  const $ = id => document.getElementById(id), esc = t => String(t).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]), BAR = 42, KEEP = 'rebelcell.joined1';
  const store = { get() { try { return JSON.parse(window.localStorage.getItem(KEEP)); } catch (e) { return null; } }, set(v) { try { window.localStorage.setItem(KEEP, JSON.stringify(v)); } catch (e) { /* no storage: no save */ } } };

  // ---- a half in its own root, with a document and a window that end at its edge ----
  function half(host, css, body) {
    const root = host.attachShadow({ mode: 'open' }), keys = [], sizes = [], mem = {}; root.innerHTML = '<style>' + css + '</style><div class="body">' + body + '</div>'; const box = root.querySelector('.body');
    const doc = { body: box, getElementById: id => root.getElementById(id), querySelector: q => root.querySelector(q), querySelectorAll: q => root.querySelectorAll(q), createElement: t => document.createElement(t), createElementNS: (n, t) => document.createElementNS(n, t), addEventListener: (k, f, o) => { if (k === 'keydown') keys.push(f); else root.addEventListener(k, f, o); }, removeEventListener: (k, f, o) => root.removeEventListener(k, f, o), get activeElement() { return root.activeElement; }, hidden: false };
    const own = { document: doc, location: { search: '', href: '' }, localStorage: { getItem: k => k in mem ? mem[k] : null, setItem: (k, v) => { mem[k] = String(v); }, removeItem: k => { delete mem[k]; } }, claude: undefined, scrollTo: (...a) => window.scrollTo(...a), addEventListener: (k, f) => { if (k === 'resize') sizes.push(f); else if (k === 'keydown') keys.push(f); else window.addEventListener(k, f); } };
    const win = new Proxy(own, { get: (o, k) => { if (k in o) return o[k]; if (k === 'innerHeight') return window.innerHeight - BAR; const v = window[k]; return typeof v === 'function' && !/^[A-Z]/.test(String(k)) ? v.bind(window) : v; }, set: (o, k, v) => { o[k] = v; return true; } });
    return { host, root, doc, win, keys, sizes, key: e => keys.forEach(f => f(e)) };
  }
  const netHalf = half($('net'), '', '<div id="screen"></div><details id="deckView" style="margin-top:10px"><summary>Decks (D)</summary><div class="pile" id="pileOut"></div></details><details style="margin-top:8px"><summary>What the words and segments mean</summary><div class="legend" id="kwOut" style="margin-top:6px"></div></details>');
  const N = window.JoinedNet({ document: netHalf.doc, window: netHalf.win, localStorage: netHalf.win.localStorage, height: window.innerHeight - BAR }), S = window.SlowBurn, G = window.Joined(S, N);
  netHalf.root.querySelector('style').textContent = N.CSS + '\n.body{padding-top:10px}.hpbar{max-width:760px}.panel:empty,#fightAssets:empty{display:none}.note{font-size:13px}.offer .card{width:200px;min-height:170px}.offer .card .tx{font-size:12.5px;line-height:1.4}#jnAssist .panel>div{display:inline-block;margin-right:22px!important}#jnAssist .panel>div:first-of-type{margin-left:16px!important}#jnAssist .panel{padding:4px 10px}'; netHalf.root.getElementById('kwOut').innerHTML = N.UI.help();
  const raidHalf = half($('raid'), window.JoinedRaid.css + '\n#foot{display:none!important}', window.JoinedRaid.body);
  /** Under the question who stays behind in the last raid: what it means for the last netrun. */
  function leftSay(s) { const l = G.leftFor(s); if (!l) return ''; const w = k => k < 0 ? 'no last netrun' : (k ? k : 'nobody') + (k === 1 ? ' person' : k ? ' people' : '') + ' left for the last netrun'; return '<div class="cost">Stay: ' + w(l.stay) + '. Get out: ' + w(l.out) + '.</div>'; }
  const R = window.JoinedRaid.run({ document: raidHalf.doc, window: raidHalf.win, localStorage: raidHalf.win.localStorage, location: raidHalf.win.location, S, camp: () => G.game.c, leftSay });

  // ---- one half at a time ----
  let shown = '', drawn = null, asking = false, note = () => {}, resume = null, restart = false;
  const RAIDS = ['gain', 'raid', 'work', 'map'];
  /** Shows what the game stands at. A half that was away is drawn anew. */
  function show(fresh) {
    const p = resume ? 'start' : G.phase(), now = RAIDS.includes(p) ? 'raid' : p === 'net' ? 'net' : 'own', change = fresh || now !== shown || drawn !== G.game; shown = now; drawn = G.game; ['raid', 'net', 'own'].forEach(k => { $(k).style.display = k === now ? 'block' : 'none'; }); strip();
    if (now === 'raid') { if (change) R.begin(G.game.seed); } else if (now === 'own') own(p); else if (change) { N.UI.reset(); N.UI.render(G.game.C, null, true); window.scrollTo(0, 0); }
  }
  const save = () => { store.set(G.saved()); note(); };
  /** After any move, whoever made it. The raid page paints itself; it is left only when the game has gone on to something else. */
  function told() { save(); strip(); if (asking) return; asking = true; window.setTimeout(() => { asking = false; const p = G.phase(); if (!RAIDS.includes(p) && shown === 'raid' || p !== 'net' && shown === 'net') show(); }, 0); }
  function take(j) { j.told = told; resume = null; save(); show(true); }
  const begin = (seed, jump) => take(G.begin(Math.max(1, Math.floor(+seed) || 1), jump));
  function move(...a) { const no = G.move(...a); if (no) return no; if (shown !== 'raid') show(); return ''; }
  function net(id) { const C = G.game.C, was = C.screen, no = G.move('net', id); if (no) return no; if (G.phase() === 'net') { N.UI.render(C, id); if (was !== C.screen) window.scrollTo(0, 0); } else show(); return ''; }
  N.UI.move = net;

  // ---- the bar ----
  const word = (k, t) => '<span class="k">' + k + '</span>' + t;
  function strip() {
    const j = G.game; if (!j) { $('where').textContent = 'REBEL CELL'; return; } const c = j.c, l = S.distinct(c.power); $('where').textContent = resume ? 'REBEL CELL' : G.where(); $('hq').innerHTML = word('HQ', '<b>' + c.hq + '%</b>'); $('crew').innerHTML = word('CREW', c.crew.map(q => '<b title="' + q.kind + '">' + q.sign + '</b>').concat(j.C.lostOps.map(o => '<s title="lost">' + o.cs + '</s>')).join(' '));
    const ups = l.map(k => S.POWER[k].name + (S.rankIn(c.power, k) > 1 ? ' ' + S.ROMAN[S.rankIn(c.power, k)] : '')); $('ups').innerHTML = word('UPGRADES', esc(ups.join(', ') || 'none')); $('ups').title = ups.join(', '); $('credits').innerHTML = word('CREDITS', '<b>' + j.C.credits + '</b>');
    const p = G.phase(); $('test').innerHTML = 'TEST ' + (p === 'net' || p === 'runner' ? '<button data-t="skip">Win this netrun</button>' : '') + '<button data-t="raid4">Raid 4</button><button data-t="last">Last netrun</button><input id="seed" title="campaign number" value="' + j.seed + '"><button data-t="new">' + (restart ? 'Sure?' : 'New') + '</button>';
  }
  $('strip').addEventListener('click', e => { const t = e.target.getAttribute && e.target.getAttribute('data-t'); if (!t) return; if (R.busy()) return; const seed = $('seed').value; if (t === 'new' && !restart && !G.game.end) { restart = true; strip(); $('seed').value = seed; window.setTimeout(() => { restart = false; const v = $('seed').value; strip(); $('seed').value = v; }, 2500); return; } restart = false; if (t === 'skip') { resume = null; move('skip'); } else begin(seed, t === 'new' ? false : t); });

  // ---- the screens between the halves ----
  const deck = o => { const m = {}; o.deck.forEach(c => { const k = N.TK.cname(c.k) + (c.up ? '+' : ''); m[k] = (m[k] || 0) + 1; }); return Object.keys(m).sort().map(k => esc(k) + (m[k] > 1 ? ' x' + m[k] : '')).join(', '); };
  const btn = (a, t, cls) => '<button data-a="' + esc(a) + '" class="' + (cls || '') + '">' + t + '</button>', NETSAY = q => (q.last ? 'Last netrun' : 'Tier ' + q.tier + ', ' + S.SITE[q.kind].name);
  function own(p) {
    const j = G.game, c = j.c, C = j.C; let h = '';
    if (p === 'start') h = '<h1>A campaign is waiting</h1><p>Campaign ' + j.seed + ', ' + G.where() + ', HQ ' + c.hq + '%, crew: ' + (c.crew.map(q => q.sign).join(', ') || 'nobody') + '.</p><p>' + btn('continue', 'Continue', 'main') + ' ' + btn('fresh', 'New campaign') + '</p>';
    else if (p === 'runner') {
      const last = G.isLast(), t = G.target(), q = j.pend && c.runs[j.pend.i], gone = Math.max(0, N.CL.crewPlaces - c.crew.length), pay = q ? ['the ' + S.SITE[q.kind].name + ' and ' + q.size + ' blocks'].concat(q.power && j.pend.drop !== 'none' ? S.POWER[q.power].name : [], q.recruit ? q.recruit.sign + ' (' + q.recruit.kind + ')' : []) : [];
      h = '<h1>' + (last ? 'The last netrun: the corp HQ. Who goes?' : 'Netrun: ' + esc(t.name) + ', tier ' + t.tier + '. Who goes?') + '</h1>' + (last ? '<p>Win it and the campaign is won. Whoever loses it is lost, and the next one can try from the start of the street.</p>' + (gone ? '<p class="bad">' + gone + (gone === 1 ? ' place in the crew is' : ' places in the crew are') + ' empty: every segment of the boss is ' + gone * N.CL.bossShortHp + ' stronger.</p>' : '') : '<p class="good">Won: ' + esc(pay.join(', ')) + '. Cards, implants and credits from the street stay.</p><p class="bad">Lost: whoever runs is lost for good, with their deck. No new ground.</p>') +
        '<div class="people">' + C.crew.map(o => '<button class="person" data-a="runner:' + o.cs + '"><b>' + o.cs + '</b><i>' + o.cls + '</i> <small>' + esc(String(N.UI.classTx(o.cls))) + '</small><small>Deck of ' + o.deck.length + ': ' + deck(o) + '</small></button>').join('') + '</div><p class="dim">Implants of the cell: ' + (C.imps.map(k => esc(N.TK.INAME[k])).join(', ') || 'none') + '.</p>' + (last ? '' : '<p>' + btn('back', 'Back to the map') + '</p>');
    } else if (p === 'hand') h = '<h1>' + esc(j.hand.net) + (j.hand.won ? ': WON' : ': LOST') + '</h1><div class="news ' + (j.hand.won ? 'good' : 'bad') + '">' + j.hand.say.map(esc).join('<br>') + '</div><p>' + (j.hand.last ? '' : 'Raid ' + (c.raid + 1) + ' comes, Heat ' + S.LEVERS.HEAT[c.raid] + '.') + '</p><p>' + btn('on', j.hand.last ? 'Who goes next?' : 'To raid ' + (c.raid + 1), 'main') + '</p>';
    else if (p === 'end') {
      const e = j.end, why = e.won ? e.sign + ' broke the corp HQ. Your cell won the war.' : e.why === 'hq' ? 'Your HQ is gone.' : 'Nobody is left to run.', rows = []; let i = 0; c.results.forEach(r => { rows.push('<tr><td>Raid ' + (r.raid + 1) + ', Heat ' + r.heat + '</td><td>' + (r.clean ? 'all burned' : r.left + ' evidence left, HQ -' + r.cost + '%') + '</td><td>' + [r.gone ? r.who : ''].concat(r.behind.map(x => x.sign)).filter(x => x).map(x => x + ' lost').join(', ') + '</td></tr>'); const q = j.nets[i]; if (q && !q.last && r.raid < 3) { i++; rows.push('<tr><td>' + NETSAY(q) + '</td><td>' + (q.won ? 'won by ' + q.sign : 'lost') + '</td><td>' + (q.won ? '' : q.sign + ' lost') + '</td></tr>'); } }); j.nets.slice(i).forEach(q => rows.push('<tr><td>' + NETSAY(q) + '</td><td>' + (q.won ? 'won by ' + q.sign : 'lost' + (q.layer ? ' on step ' + q.layer : '')) + '</td><td>' + (q.won ? '' : q.sign + ' lost') + '</td></tr>'));
      h = '<h1 class="' + (e.won ? 'good' : 'bad') + '">' + (e.won ? 'CAMPAIGN WON' : 'CAMPAIGN LOST') + '</h1><p>' + esc(why) + '</p><table>' + rows.join('') + '</table><p>' + btn('next', 'New campaign', 'main') + ' ' + btn('again', 'This campaign again') + '</p>';
    } $('own').innerHTML = h + '<p id="logged"></p>'; $('logged').textContent = log8; window.scrollTo(0, 0);
  }
  let log8 = ''; $('own').addEventListener('click', e => { const b = e.target.closest('[data-a]'); if (!b) return; act(b.getAttribute('data-a')); });
  function act(a) { const [k, v] = a.split(':'), seed = G.game.seed; if (k === 'continue') take(G.game); else if (k === 'fresh' || k === 'next') begin(seed + 1); else if (k === 'again') begin(seed); else if (k === 'runner') move('runner', v); else move(k); }
  netHalf.root.addEventListener('click', e => { const b = e.target.closest && e.target.closest('[data-move]'); if (b && !b.disabled) net(b.getAttribute('data-move')); });
  document.addEventListener('keydown', e => {
    const at = e.composedPath ? e.composedPath()[0] : e.target; if (at && /^(INPUT|SELECT|TEXTAREA)$/.test(at.tagName || '') || e.ctrlKey || e.metaKey || e.altKey) return; const k = e.key.toLowerCase();
    if (shown === 'raid') { raidHalf.key(e); return; } if (shown === 'net') { if (k === 'd') { const d = netHalf.root.getElementById('deckView'); d.open = !d.open; return; } const id = N.UI.key(e, k, G.game.C); if (id === true) return; if (id) { e.preventDefault(); net(id); } return; }
    if (k === ' ' || k === 'enter') { const b = $('own').querySelector('button.main'); if (b) { e.preventDefault(); act(b.getAttribute('data-a')); } }
  });
  window.addEventListener('resize', () => { if (shown === 'raid') raidHalf.sizes.forEach(f => f()); });

  // ---- the start ----
  note = window.JoinedLog.keep(G, t => { log8 = t; if ($('logged')) $('logged').textContent = t; });
  window.J1 = { G, N, S, R, act, net, move, begin, show, half: () => shown, save, raidRoot: raidHalf.root, netRoot: netHalf.root };
  const q = new URLSearchParams(window.location.search), had = window.J1_GAME || (q.get('seed') ? null : store.get()); let ok = false;
  if (had && had.moves) try { const j = G.replay(had); j.told = told; ok = true; if (window.J1_GAME || !j.moves.length) take(j); else { resume = true; show(true); } } catch (e) { ok = false; /* a save of another build: start over */ }
  if (!ok) begin(q.get('seed') || 1, q.get('jump') || false);
})();

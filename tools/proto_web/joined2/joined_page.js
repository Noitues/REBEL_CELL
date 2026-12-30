// The page of the joined campaign: a bar at the top that is always there, and below it one half at a time: the raid page of Slow Burn 13, the netrun page (the street, and the four-wedge fight; each in a shadow root of its own, so that no name, id or style of one meets the other), or a screen of its own between them.
'use strict';
(function () {
  const $ = id => document.getElementById(id), esc = t => String(t).replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]), BAR = 42, KEEP = 'rebelcell.joined2';
  const store = { get() { try { return JSON.parse(window.localStorage.getItem(KEEP)); } catch (e) { return null; } }, set(v) { try { window.localStorage.setItem(KEEP, JSON.stringify(v)); } catch (e) { /* no storage: no save */ } } };

  // ---- a half in its own root, with a document and a window that end at its edge ----
  function half(host, css, body) {
    const root = host.attachShadow({ mode: 'open' }), keys = [], sizes = [], mem = {}; root.innerHTML = '<style>' + css + '</style><div class="body">' + body + '</div>'; const box = root.querySelector('.body');
    const doc = { body: box, getElementById: id => root.getElementById(id), querySelector: q => root.querySelector(q), querySelectorAll: q => root.querySelectorAll(q), createElement: t => document.createElement(t), createElementNS: (n, t) => document.createElementNS(n, t), addEventListener: (k, f, o) => { if (k === 'keydown') keys.push(f); else root.addEventListener(k, f, o); }, removeEventListener: (k, f, o) => root.removeEventListener(k, f, o), get activeElement() { return root.activeElement; }, hidden: false };
    const own = { document: doc, location: { search: '', href: '' }, localStorage: { getItem: k => k in mem ? mem[k] : null, setItem: (k, v) => { mem[k] = String(v); }, removeItem: k => { delete mem[k]; } }, claude: undefined, scrollTo: (...a) => window.scrollTo(...a), addEventListener: (k, f) => { if (k === 'resize') sizes.push(f); else if (k === 'keydown') keys.push(f); else window.addEventListener(k, f); } };
    const win = new Proxy(own, { get: (o, k) => { if (k in o) return o[k]; if (k === 'innerHeight') return window.innerHeight - BAR; const v = window[k]; return typeof v === 'function' && !/^[A-Z]/.test(String(k)) ? v.bind(window) : v; }, set: (o, k, v) => { o[k] = v; return true; } });
    return { host, root, doc, win, keys, sizes, key: e => keys.forEach(f => f(e)) };
  }
  const N = window.Street(FW, window.StreetGen, window.Growth), S = window.SlowBurn, G = window.Joined(S, N, window.Growth);
  const netHalf = half($('net'), window.FightPage.css + window.NetUI.CSS, '<div id="app"><div class="panel" id="side"></div><div id="mid"><svg id="wheel" viewBox="0 0 720 720"></svg><div id="tip"></div><div id="bar"></div><div id="hand"></div></div><div class="panel" id="legend"></div></div><div id="screen"></div>');
  const F = window.FightPage.run({ FW: FW, document: netHalf.doc, window: netHalf.win, state: () => G.game.C.S, move: net, last: N.lastTurn, talent: () => { const o = G.game.C.run && N.runner(G.game.C); return o ? o.wheel.core : null; }, canUndo: () => G.game.C.undo.length > 0,
    about: () => { const C = G.game.C, o = N.runner(C), n = N.here(C); return { has: N.carried(o), step: N.NODE[n.type] + ', STEP ' + n.layer + ' OF ' + C.run.sg.depth, cs: o.cs, cls: o.cls, deck: o.deck, scale: N.RULES.SCALE, first: N.metOf(C, C.S.eid) === 1 }; } });
  const U = window.NetUI(N, F.face);
  const raidHalf = half($('raid'), window.JoinedRaid.css + '\n#foot{display:none!important}', window.JoinedRaid.body);
  /** Under the question who stays behind in a raid at Heat 100: how many are left after it. */
  function leftSay(s) { const l = G.leftFor(s); if (!l) return ''; const w = k => k < 0 ? 'the HQ falls' : (k ? k : 'nobody') + (k === 1 ? ' person' : k ? ' people' : '') + ' left to run'; return '<div class="cost">Stay: ' + w(l.stay) + '. Get out: ' + w(l.out) + '.</div>'; }
  const R = window.JoinedRaid.run({ document: raidHalf.doc, window: raidHalf.win, localStorage: raidHalf.win.localStorage, location: raidHalf.win.location, S, camp: () => G.game.c, here: () => RAIDS.includes(G.phase()), raidName: G.raidName, netPaid: () => !!G.game.netPick && G.game.nets.length > 0, first: () => !G.game.nets.length && !G.game.c.results.length, leftSay });
  const H = window.HqUI(G, U); { const css = document.createElement('style'); css.textContent = window.HqCSS; document.head.appendChild(css); }

  // ---- one half at a time ----
  let shown = '', drawn = null, asking = false, note = () => {}, resume = null, restart = false, old = '';
  const RAIDS = ['gain', 'raid', 'work'], FRESH = () => ({ run: -1, who: '', wedge: -1, sticker: '' }); let at = FRESH(); // at: what is pointed at or opened at the HQ
  /** Shows what the game stands at. A half that was away is drawn anew. */
  function show(fresh) {
    const p = old ? 'old' : resume ? 'start' : G.phase(), now = RAIDS.includes(p) ? 'raid' : p === 'net' ? 'net' : 'own', change = fresh || now !== shown || drawn !== G.game; shown = now; drawn = G.game; ['raid', 'net', 'own'].forEach(k => { $(k).style.display = k === now ? 'block' : 'none'; }); strip();
    if (now === 'raid') { if (change) R.begin(G.game.seed); } else if (now === 'own') own(p); else if (change) { inFight = false; netPage(); window.scrollTo(0, 0); }
  }
  const save = () => { store.set(G.saved()); note(); };
  /** After any move, whoever made it. The raid page paints itself; it is left only when the game has gone on to something else. */
  function told() { save(); strip(); if (asking) return; asking = true; window.setTimeout(() => { asking = false; const p = G.phase(); if (!RAIDS.includes(p) && shown === 'raid' || p !== 'net' && shown === 'net') show(); }, 0); }
  function take(j) { at = FRESH(); if (drawn) old = ''; j.told = told; resume = null; save(); show(true); }
  const begin = (seed, jump) => take(G.begin(Math.max(1, Math.floor(+seed) || 1), jump));
  function move(...a) { const no = G.move(...a); if (no) return no; if (['run', 'hq', 'runner', 'repair', 'recruit'].includes(a[0])) at = Object.assign(FRESH(), a[0] === 'repair' || a[0] === 'recruit' ? { run: at.run } : {}); if (shown !== 'raid') show(); return ''; }
  let inFight = false;
  /** Draws the netrun: the fight page while there is a fight, else the screen the street stands at. The fight page paints its own moves. */
  function netPage() { const C = G.game.C, f = C.screen === 'fight'; netHalf.root.getElementById('app').style.display = f ? '' : 'none'; netHalf.root.getElementById('screen').innerHTML = f ? '' : U.html(C); if (f && !inFight) F.show(); if (!f && inFight) F.leave(); inFight = f; }
  function net(id) { const C = G.game.C, was = C.screen, no = G.move('net', id); if (no) return no; if (G.phase() === 'net') { netPage(); if (was !== C.screen) window.scrollTo(0, 0); } else { F.leave(); inFight = false; show(); } return ''; }

  // ---- what a word does, at once when it is pointed at ----
  /** Every title on the page and in both halves as a line beside the pointer: the browser shows its own only after a while. */
  const hint = document.createElement('div'); hint.id = 'hint'; document.body.appendChild(hint);
  function hinting(e) {
    let t = (e.composedPath ? e.composedPath()[0] : e.target), say = ''; for (; t && t.getAttribute; t = t.parentNode) { const own = t.getAttribute('title'), kid = t.namespaceURI !== document.body.namespaceURI && [...t.children].find(k => k.tagName === 'title'); if (own) { t.setAttribute('data-hint', own); t.removeAttribute('title'); } else if (kid) { t.setAttribute('data-hint', kid.textContent); kid.remove(); } say = t.getAttribute('data-hint'); if (say) break; }
    hint.textContent = say || ''; hint.style.display = say ? 'block' : 'none'; if (!say) return; const w = hint.offsetWidth, h = hint.offsetHeight, x = Math.max(6, Math.min(window.innerWidth - w - 6, e.clientX + 14)), y = e.clientY + 20 + h > window.innerHeight ? e.clientY - h - 12 : e.clientY + 20; hint.style.left = x + 'px'; hint.style.top = Math.max(6, y) + 'px';
  }
  [document, raidHalf.root, netHalf.root].forEach(q => { q.addEventListener('mouseover', hinting); q.addEventListener('click', () => { hint.style.display = 'none'; }); });

  // ---- the bar ----
  const word = (k, t) => '<span class="k">' + k + '</span>' + t;
  function strip() {
    const j = G.game; if (!j) { $('where').textContent = 'REBEL CELL'; return; } const c = j.c, l = S.distinct(c.power); $('where').textContent = resume || old ? 'REBEL CELL' : G.where(); $('hot').innerHTML = word('HEAT', '<b>' + j.heat + '</b>'); $('hq').innerHTML = word('HQ', '<b>' + c.hq + '%</b>'); $('crew').innerHTML = word('CREW', c.crew.map(q => '<b title="' + q.kind + '">' + q.sign + '</b>').concat(j.C.lost.map(o => '<s title="lost">' + o.cs + '</s>')).join(' '));
    const ups = l.map(k => S.POWER[k].name + (S.rankIn(c.power, k) > 1 ? ' ' + S.ROMAN[S.rankIn(c.power, k)] : '')); $('ups').innerHTML = word('UPGRADES', '<b>' + (ups.length || 'none') + '</b>'); $('ups').title = l.map((k, i) => ups[i] + ': ' + S.POWER[k].say(S.rankIn(c.power, k))).join('\n') || 'Tier 2 and tier 3 netruns and raids pay them.'; { const R = G.phase() === 'net' && j.C.run; $('credits').innerHTML = word('CREDITS', '<b>' + j.C.credits + '</b>' + (R ? ' safe' + (R.loose ? ', <b class="loose8">' + R.loose + '</b> not yet' : '') : '')); $('credits').title = R ? 'What is safe stays with the cell. The rest is lost with ' + N.runner(j.C).cs + ', until a SERVER RACK is won.' : ''; }
    const p = G.phase(); $('test').innerHTML = 'TEST ' + (p === 'net' || p === 'runner' ? '<button data-t="skip">Win this netrun</button>' : '') + '<button data-t="raid2">After raid 2</button><button data-t="last">Corp HQ</button><input id="seed" title="campaign number" value="' + j.seed + '"><button data-t="new">' + (restart ? 'Sure?' : 'New') + '</button>';
  }
  $('strip').addEventListener('click', e => { const t = e.target.getAttribute && e.target.getAttribute('data-t'); if (!t) return; if (R.busy()) return; const seed = $('seed').value; if (t === 'new' && !restart && !G.game.end) { restart = true; strip(); $('seed').value = seed; window.setTimeout(() => { restart = false; const v = $('seed').value; strip(); $('seed').value = v; }, 2500); return; } restart = false; if (t === 'skip') { resume = null; move('skip'); } else begin(seed, t === 'new' ? false : t); });

  // ---- the screens between the halves ----
  const btn = (a, t, cls) => '<button data-a="' + esc(a) + '" class="' + (cls || '') + '">' + t + '</button>', NETSAY = q => (q.last ? 'Corp HQ' : (q.retake ? 'Taken back, ' : 'Tier ' + q.tier + ', ') + G.siteName(q.d));
  /** What a talent does, on the street and in a raid. */
  const talentSay = k => 'On the street: ' + (FW.SIGNATURES[k] ? 'the card ' + FW.cname(G.GR.CHANGED[k].card) + ' is changed. ' + G.GR.CHANGED[k].say : FW.PERKS[k].line) + ' In a raid: ' + G.GR.LINES_OF[k].say.replace(/\bhere\b/g, 'where they are posted');
  /** The kind of raid 0 to 3 in words, with who they come for. */
  const comes = a => !a ? '' : 'It draws ' + G.raidName() + (a.hard ? ', HARD' : '') + ': they come for ' + (a.pair ? 'the ' + a.pair.map(G.siteName).join(' and the ') + ', then your HQ' : a.target === S.G.worldOf(G.game.c.seed).home ? 'your HQ' : 'the ' + G.siteName(a.target)) + '.';
  function own(p) {
    const j = G.game, c = j.c, C = j.C; let h = '', cls = '', top = own.was !== p + at.who; own.was = p + at.who;
    if (p === 'start') h = '<h1>A campaign is waiting</h1><p>Campaign ' + j.seed + ', ' + G.where() + ', HQ ' + c.hq + '%, crew: ' + (c.crew.map(q => q.sign).join(', ') || 'nobody') + '.</p><p>' + btn('continue', 'Continue', 'main') + ' ' + btn('fresh', 'New campaign') + '</p>';
    else if (p === 'old') h = '<h1>Your saved campaign cannot go on</h1><p>' + esc(old) + '</p><p>' + btn('start8', 'New campaign', 'main') + '</p>';
    else if (p === 'map' || p === 'stop') { const q = H.html(at); h = q.h; cls = q.cls; } else if (p === 'stick') h = H.stick(at);
    else if (p === 'runner') {
      const last = G.isLast(), t = G.target(), q = !last && c.runs[j.pend.i], pay = q ? ['the ' + G.siteName(q.d) + ' and ' + q.size + ' blocks', '1 level'].concat(q.retake || !G.GR.UPGRADES[q.tier] ? [] : 'a raid upgrade', q.recruit ? q.recruit.sign + ' (' + q.recruit.kind + ')' : [], q.ability ? G.boss().nm + ' loses ' + G.boss().names[q.ability] : []) : [];
      h = '<h1>' + (last ? 'The corp HQ. Who goes?' : 'Netrun: ' + esc(t.name) + (q.retake ? ', yours once' : ', tier ' + t.tier) + '. Who goes?') + '</h1>' + (last ? '<p>Win it and the campaign is won. </p><p class="bad">Lost: whoever runs is lost for good, and a raid follows. Hold it, and somebody else may try.</p>' : '<p class="good">Won: ' + esc(pay.join(', ')) + '. Cards and implants stay with who runs, credits with the cell.</p><p class="bad">Lost: whoever runs is lost for good, with their level, deck and implants. No new ground.</p><p>Won or lost: ' + (G.heatOf(q) ? G.heatSay(G.heatOf(q), true) : 'no Heat.') + ' ' + comes(G.ahead(j.pend.i)) + '</p>') +
        '<p class="lock8">' + (last ? '' : 'Whoever wins stays at the site until ' + (G.ahead(j.pend.i) ? 'the raid it draws' : 'raid ' + (j.raids + 1)) + ' is over. ') + (G.free().length ? '' : 'Everybody is locked at a site: pull somebody out, or go back.') + '</p>' +
        '<div class="people">' + G.free().concat(C.crew.filter(o => G.lockOf(o.cs))).map(o => { const lock = G.lockOf(o.cs), behind = C.crew.filter(x => x !== o), t = '<span style="display:flex;gap:12px;align-items:center">' + H.wheel(o, 92, true) + '<span><b>' + o.cs + '</b><i>' + o.cls + ', level ' + o.level + '</i></span></span>' + (lock ? '<small class="lock8" style="color:#ffcf7a">' + esc(H.lockSay(o.cs)) + '</small>' + H.pull(o.cs) : '') + '<small><b class="help8" style="font-size:14px">Behind them, once in a fight, then they rest:</b>' + (behind.map(x => x.cs + ' ' + H.helps(x, false, o)).join(', ') || 'nobody') + '</small><small>' + N.talents(o).filter(k => k !== 'CROSS').map(k => '<u class="ex" title="' + esc(talentSay(k)) + '">' + G.GR.LINES_OF[k].name + '</u>').join(', ') + '</small><small><b style="font-size:14px">' + (o.wheel.core ? '◈ ' : '') + FW.cname(N.cardOf(o)) + '</b>' + esc(o.wheel.core ? G.GR.CHANGED[o.wheel.core].say : G.GR.CARD_WAS[N.cardOf(o)]) + '</small><small>Deck of ' + o.deck.length + ': ' + U.deck(o) + '</small><small>Implants: ' + U.imps(o) + '</small>'; return lock ? '<div class="person locked">' + t + '</div>' : '<button class="person" data-a="runner:' + o.cs + '">' + t + '</button>'; }).join('') + '</div><p class="dim">Credits of the cell: ' + C.credits + '.</p><p>' + btn('back', 'Back to the map') + '</p>';
    } else if (p === 'hand') h = '<h1>' + esc(j.hand.net) + (j.hand.won ? ': WON' : ': LOST') + '</h1><div class="news ' + (j.hand.won ? 'good' : 'bad') + '">' + j.hand.say.map(t => /^Heat \d/.test(t) || /draws a raid/.test(t) ? '<span class="heatup">' + esc(t) + '</span>' : esc(t)).join('<br>') + '</div><p>' + btn('on', j.earn.length ? 'A sticker for /root' : j.pays > 0 ? 'To your upgrade' : 'To your HQ', 'main') + '</p>';
    else if (p === 'end') {
      const e = j.end, why = e.won ? e.sign + ' broke the corp HQ. Your cell won the war.' : '', rows = [], raids = c.results.slice(), raidRow = r => { rows.push('<tr><td>Raid ' + (r.no || j.raids + 1) + ', Heat ' + (r.no ? r.heat : j.heat) + '</td><td>' + (r.clean ? 'all burned' : r.left + ' evidence left, HQ -' + r.cost + '%') + '</td><td>' + [r.gone ? r.who : ''].concat(r.behind.map(x => x.sign)).filter(x => x).map(x => x + ' lost').join(', ') + '</td></tr>'); }; j.nets.forEach((q, i) => { rows.push('<tr><td>' + NETSAY(q) + '</td><td>' + (q.won ? 'won by ' + q.sign : 'lost' + (q.layer ? ' on step ' + q.layer : '')) + '</td><td>' + (q.won ? '' : q.sign + ' lost') + '</td></tr>'); while (raids.length && raids[0].after !== undefined && raids[0].after <= i + 1) raidRow(raids.shift()); }); raids.forEach(raidRow);
      h = '<h1 class="' + (e.won ? 'good' : 'bad') + '">' + (e.won ? 'CAMPAIGN WON' : 'CAMPAIGN LOST') + '</h1>' + (e.won ? '<p>' + esc(why) + '</p>' : '') + G.verdict().concat(!e.won && e.why === 'nobody' ? N.tale(C) : []).map(t => '<p>' + esc(t) + '</p>').join('') + '<table>' + rows.join('') + '</table><p>' + btn('next', 'New campaign', 'main') + ' ' + btn('again', 'This campaign again') + '</p>';
    } $('own').className = cls; $('own').innerHTML = h + (cls ? '' : '<p id="logged"></p>'); if ($('logged')) $('logged').textContent = log8; if (top) window.scrollTo(0, 0);
  }
  let log8 = ''; $('own').addEventListener('click', e => { const b = e.target.closest('[data-a]'); if (!b) return; act(b.getAttribute('data-a')); });
  function act(a) { const [k, v, w] = a.split(':'), seed = G.game.seed; if (k === 'start8') { old = ''; show(true); } else if (k === 'pull' || k === 'buy' || k === 'unbuy') move(k, v); else if (k === 'continue') take(G.game); else if (k === 'fresh' || k === 'next') begin(seed + 1); else if (k === 'again') begin(seed); else if (k === 'runner') move('runner', v);
    else if (k === 'see') { const i = v === 'hq' ? v : +v; at.run = i; at.wedge = -1; show(); } else if (k === 'go') { if (at.run === 'hq') move('hq'); else if (at.run >= 0) move('run', at.run); } else if (k === 'who') { at.who = v; at.wedge = -1; at.said = ''; show(); } else if (k === 'level') { const t = N.swapSay(G.game.C, v, +w, true); if (!move('level', v, +w) && t) { at.said = t; show(); } }
    else if (k === 'sticker') { at.sticker = v; show(); } else if (k === 'wedge') { const i = +v; if (G.phase() === 'stick') { const s = at.sticker; at.sticker = ''; if (move('stick', s, i)) at.sticker = s; } else if (at.wedge < 0) { at.wedge = i; show(); } else if (at.wedge === i) { at.wedge = -1; show(); } else { const from = at.wedge; at.wedge = -1; move('shift', from, i); } } else move(k); }
  netHalf.root.addEventListener('click', e => { const b = e.target.closest && e.target.closest('[data-move]'); if (b && !b.disabled) net(b.getAttribute('data-move')); });
  { const say = e => { const b = e.target.closest && e.target.closest('[data-node]'), t = netHalf.root.getElementById('say'), C = G.game.C; if (t && C.run && C.screen === 'street') t.innerHTML = b ? U.say(C, b.getAttribute('data-node')) : U.say(C); }; netHalf.root.addEventListener('mouseover', say); }
  document.addEventListener('keydown', e => {
    const at = e.composedPath ? e.composedPath()[0] : e.target; if (at && /^(INPUT|SELECT|TEXTAREA)$/.test(at.tagName || '') || e.ctrlKey || e.metaKey || e.altKey) return; const k = e.key.toLowerCase();
    if (shown === 'raid') { raidHalf.key(e); return; } if (shown === 'net') { if (inFight) { F.key(e); return; } const id = U.key(k, G.game.C); if (id) { e.preventDefault(); net(id); } return; }
    if (k === ' ' || k === 'enter') { const b = $('own').querySelector('button.main'); if (b) { e.preventDefault(); act(b.getAttribute('data-a')); } }
  });
  window.addEventListener('resize', () => { if (shown === 'raid') raidHalf.sizes.forEach(f => f()); });

  // ---- the start ----
  note = window.JoinedLog.keep(G, t => { log8 = t; if ($('logged')) $('logged').textContent = t; });
  window.J2 = { G, N, S, R, F, U, H, look: q => { Object.assign(at, q); show(); }, act, net, move, begin, show, half: () => shown, save, raidRoot: raidHalf.root, netRoot: netHalf.root };
  const q = new URLSearchParams(window.location.search), had = window.J2_GAME || (q.get('seed') ? null : store.get()); let ok = false;
  if (had && had.moves && !G.tooOld(had)) try { const j = G.replay(had); j.told = told; ok = true; if (window.J2_GAME || !j.moves.length) take(j); else { resume = true; show(true); } } catch (e) { ok = false; /* a save of another build: start over */ }
  if (!ok && had && had.moves && had.moves.length) old = G.tooOld(had);
  if (!ok) begin(q.get('seed') || 1, q.get('jump') || false);
})();

// Mock P round 6: the hidden price table. Never shown to the player (the offers show stats only).
// A family's price = the sum over its pieces of PRICE[piece] x amount, where amount = a + b x effective strength
// (class_sim.js LEVERS.FAM) and the effective strength of a stack = the picks' average strength x STACK_CURVE.
// PRICE is "ticks bought per unit of the piece"; `node bal.js --price` re-measures it on the bench and flags
// any piece more than 15% off its lever.
// Usage: node price.js [FAMILY ...] [--json]
'use strict';
const S = require('./class_sim.js'), L = S.LEVERS;

/** The pieces and price of one family at one rarity and stack size (n same-rarity picks). */
function priceRow(fam, rar, n) {
  const x = S.effStr(L.STR[rar] * n, n), pieces = S.famPieces(fam, x);
  if (pieces.SIGN !== undefined) pieces.SIGN = Math.min(L.SIGN_CAP, n * S.famAmt(null, fam, 'SIGN', L.STR[rar])); // round 12b: signs are earned per pick (each pick adds its own SIGN piece at its own strength, at most SIGN_CAP), not at the stack's strength
  const parts = Object.keys(pieces).map(p => ({ piece: p, amount: pieces[p], unit: S.PIECE_UNIT[p], price: L.PRICE[p] || 0, ticks: Math.round((L.PRICE[p] || 0) * pieces[p] * 100) / 100 }));
  const total = Math.round(parts.reduce((a, q) => a + q.ticks, 0) * 100) / 100;
  return { fam, cls: S.FAMILIES[fam].cls, axis: S.FAMILIES[fam].axis, rar, n, x, parts, total };
}

/** Every family x rarity (C/U/R) x stack (1 to FAM_CAP picks): the whole hidden table. */
function priceTable(fams) {
  const out = [];
  (fams && fams.length ? fams : S.FAMILY_ORDER).forEach(f => ['C', 'U', 'R'].forEach(r => Array.from({ length: L.FAM_CAP }, (_, i) => i + 1).forEach(n => out.push(priceRow(f, r, n)))));
  return out;
}

if (require.main === module) {
  const args = process.argv.slice(2), fams = args.filter(a => !a.startsWith('--'));
  const rows = priceTable(fams);
  if (args.includes('--json')) { console.log(JSON.stringify(rows, null, 1)); process.exit(0); }
  console.log('HIDDEN PRICE TABLE (ticks bought; sum of PRICE[piece] x amount). Stack n = n picks of that rarity on one class (CAP_AT = capstone).');
  let last = '';
  rows.forEach(r => {
    if (r.fam !== last) { console.log('\n' + r.fam + ' (' + r.cls + ', ' + r.axis + ')'); last = r.fam; }
    console.log('  ' + r.rar + ' x' + r.n + '  str ' + String(r.x).padEnd(5) + ' price ' + String(r.total).padStart(6) + '   ' + r.parts.map(q => q.piece + ' ' + q.amount + ' x ' + q.price + ' = ' + q.ticks).join(' + '));
  });
}

module.exports = { priceRow, priceTable };

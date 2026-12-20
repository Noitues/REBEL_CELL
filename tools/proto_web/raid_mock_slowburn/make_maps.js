// Writes maps.js from the exported windows of the real city. Usage: node make_maps.js <folder with stage1.json, stage2.json, stage3.json>
// Corners and streets are kept as exported. Tiny footprints, those outside the streets' frame and those standing in the river are left out.
'use strict';
const fs = require('fs'), path = require('path'), MARGIN = 46, MIN_AREA = 150;
const inside = (p, poly) => { let c = false; for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) { const a = poly[i], b = poly[j]; if ((a[1] > p[1]) !== (b[1] > p[1]) && p[0] < (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) + a[0]) c = !c; } return c; };
const size = poly => Math.abs(poly.reduce((s, p, i) => { const q = poly[(i + 1) % poly.length]; return s + p[0] * q[1] - q[0] * p[1]; }, 0) / 2);
const round = l => l.map(p => [Math.round(p[0]), Math.round(p[1])]);
const dir = process.argv[2] || 'D:/rc_tmp/maps_s';
const maps = [1, 2, 3].map(i => {
  const m = JSON.parse(fs.readFileSync(path.join(dir, 'stage' + i + '.json'), 'utf8')), xs = m.nodes.map(n => n.x), ys = m.nodes.map(n => n.y);
  const frame = [Math.min(...xs) - MARGIN, Math.min(...ys) - MARGIN, Math.max(...xs) + MARGIN, Math.max(...ys) + MARGIN].map(Math.round);
  const seen = p => p[0] > frame[0] && p[0] < frame[2] && p[1] > frame[1] && p[1] < frame[3];
  // each building: [height, x, y, x, y, ...]
  const buildings = m.buildings.filter(b => size(b.poly) >= MIN_AREA && b.poly.some(seen) && !m.water.some(w => b.poly.some(p => inside(p, w)))).map(b => [Math.round(b.h)].concat(...round(b.poly)));
  return { name: m.name, frame, nodes: m.nodes.map(n => ({ id: n.id, x: Math.round(n.x), y: Math.round(n.y) })), edges: m.edges.map(e => ({ a: e.a, b: e.b, kind: e.kind })), water: m.water.map(round), overhead: m.overhead.map(round), buildings, entry: m.entry, exit: m.exit };
});
fs.writeFileSync(path.join(__dirname, 'maps.js'), '// Written by make_maps.js from the generated city: do not edit by hand.\n(function (r, f) { if (typeof module === \'object\' && module.exports) module.exports = f(); else r.SLOW_MAPS = f(); })(typeof self !== \'undefined\' ? self : this, function () {\n  return [\n' + maps.map(m => '    ' + JSON.stringify(m)).join(',\n') + '\n  ];\n});\n');
console.log(maps.map(m => m.name + ': ' + m.nodes.length + ' corners, ' + m.edges.length + ' streets, ' + m.buildings.length + ' buildings').join('\n'));

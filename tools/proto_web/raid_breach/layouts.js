// Breach raid prototype: board layouts (UMD). x = column, y = row. R6 (BR7, raid sheet 12): a 28 x 28 board, the site block in
// the middle and the ring of 8 blocks around it (3 x 3 blocks), TWO-lane roads between the blocks and round the edge, 1-wide
// alleys cut through some blocks, entries on the board edge. Layouts are generated from a small definition (build()).
// Legend: . road  : alley  # site-block roof  o ring-block roof  ' ' open lot (no roof, impassable)
//         I intel spot (inner lane of the road beside the site block)  E entry (road cell on the board edge)  = overpass (elevated)
// There are NO authored routes: each wave draws entries from `entries`, every unit walks the shortest legal path to its intel
// spot (sim.js computes it; funnel tools reroute it). Per layout:
//   entries    = [[x,y]...] edge cells units may enter from (a wave uses 1 to 3 of them)
//   intelShift = {from, to}: the Heat 100 boss moves the spot `from` to the road cell `to` (after wave 2)
//   closeCells = the road cells (one cross-section, both lanes) the Heat 100 boss closes after wave 1
//   ramps      = [{from, to}] overpass cells and the ground cell each steps down onto
// The old 14 x 14 boards live in lab_layouts.js as test fixtures (ids lab_*), merged in here so checks.js can use them.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory(require('./lab_layouts.js'));
  else root.BreachLayouts = factory(root.BreachLabLayouts || { LAYOUTS: {} });
})(this, function (LAB) {
  'use strict';
  const N = 28;
  // block x / y ranges (inclusive): ring blocks 6 wide, the site block 8 wide, roads 2 wide between and at the edge
  const BLK = [[2, 7], [10, 17], [20, 25]];
  /** def: { id, name, alleys: [{v:x,b:[bx,by]} | {h:y,b:[bx,by]}], lots: [[x0,y0,x1,y1]...], notch: [x0,y0,x1,y1], spots: [[x,y]...],
   *  entries, intelShift, closeCells, over: bool } */
  function build(def) {
    const g = [];
    for (let y = 0; y < N; y++) { g.push([]); for (let x = 0; x < N; x++) g[y].push('.'); }
    for (let by = 0; by < 3; by++) for (let bx = 0; bx < 3; bx++)
      for (let y = BLK[by][0]; y <= BLK[by][1]; y++) for (let x = BLK[bx][0]; x <= BLK[bx][1]; x++) g[y][x] = (bx === 1 && by === 1) ? '#' : 'o';
    for (const r of def.lots || []) for (let y = r[1]; y <= r[3]; y++) for (let x = r[0]; x <= r[2]; x++) g[y][x] = ' ';
    for (const a of def.alleys || []) {
      const bx = a.b[0], by = a.b[1];
      if (a.v != null) for (let y = BLK[by][0]; y <= BLK[by][1]; y++) g[y][a.v] = ':';
      else for (let x = BLK[bx][0]; x <= BLK[bx][1]; x++) g[a.h][x] = ':';
    }
    if (def.over) for (let y = 0; y <= 19; y++) { g[y][0] = '='; g[y][1] = '='; }
    for (const s of def.spots) g[s[1]][s[0]] = 'I';
    for (const e of def.entries) if (g[e[1]][e[0]] === '.') g[e[1]][e[0]] = 'E';
    return { id: def.id, name: def.name, rows: g.map(function (r) { return r.join(''); }), entries: def.entries, intelShift: def.intelShift,
      closeCells: def.closeCells, ramps: def.over ? [{ from: [0, 19], to: [0, 20] }, { from: [1, 19], to: [1, 20] }] : undefined };
  }
  const LAYOUTS = {
    square: build({ id: 'square', name: 'Square block', over: false,
      alleys: [{ v: 4, b: [0, 0] }, { h: 23, b: [2, 2] }],
      spots: [[14, 9], [9, 14], [18, 13], [13, 18]],
      entries: [[0, 4], [0, 22], [27, 5], [27, 23], [5, 0], [14, 0], [22, 0], [6, 27], [13, 27], [23, 27]],
      intelShift: { from: [14, 9], to: [16, 9] }, closeCells: [[8, 5], [9, 5]] }),
    L: build({ id: 'L', name: 'L wraparound (open corner)',
      lots: [[14, 10, 17, 13], [20, 2, 25, 7]],
      alleys: [{ h: 13, b: [0, 1] }, { v: 5, b: [0, 2] }],
      spots: [[11, 9], [9, 15], [18, 16]],
      entries: [[0, 3], [0, 14], [0, 24], [27, 8], [27, 20], [4, 0], [16, 0], [10, 27], [21, 27], [27, 27]],
      intelShift: { from: [11, 9], to: [13, 9] }, closeCells: [[8, 24], [9, 24]] }),
    alley: build({ id: 'alley', name: 'Alley split',
      alleys: [{ v: 4, b: [0, 0] }, { h: 4, b: [0, 0] }, { v: 13, b: [1, 0] }, { h: 13, b: [0, 1] }, { h: 14, b: [2, 1] }, { v: 14, b: [1, 2] }, { v: 23, b: [2, 0] }, { h: 24, b: [0, 2] }],
      spots: [[15, 9], [9, 13], [18, 14], [12, 18]],
      entries: [[0, 5], [0, 21], [27, 4], [27, 22], [3, 0], [18, 0], [24, 0], [3, 27], [16, 27], [24, 27]],
      intelShift: { from: [12, 18], to: [10, 18] }, closeCells: [[18, 22], [19, 22]] }),
    overpass: build({ id: 'overpass', name: 'Overpass (elevated road, west)', over: true,
      alleys: [{ v: 13, b: [1, 0] }, { h: 23, b: [2, 2] }],
      spots: [[14, 9], [9, 15], [13, 18]],
      entries: [[0, 0], [1, 0], [0, 23], [27, 6], [27, 22], [8, 0], [20, 0], [8, 27], [22, 27]],
      intelShift: { from: [14, 9], to: [16, 9] }, closeCells: [[18, 6], [19, 6]] })
  };
  const ALL = {};
  for (const k of Object.keys(LAB.LAYOUTS)) ALL[k] = LAB.LAYOUTS[k];
  for (const k of Object.keys(LAYOUTS)) ALL[k] = LAYOUTS[k];
  return { LAYOUTS: ALL, ORDER: ['square', 'L', 'alley', 'overpass'], N: N, BLK: BLK };
});

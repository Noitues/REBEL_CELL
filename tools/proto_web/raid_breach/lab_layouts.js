// Breach raid prototype: the old 14 x 14 boards, kept ONLY as small test fixtures for checks.js (ids lab_*; never in the page list). x = column, y = row.
// R5 (BR6): every road is TWO lanes wide (alleys stay one); a route is authored on one lane, a unit steps into the other
//   lane of its road when its next cell is walled (sim.js, lane change). Overpass: ramps = [{from, to}] pairs of cells.
// Legend: . road  : alley  # central-block roof  o facing-block roof  ' ' open lot (no roof, impassable)
//         I intel spot (road)  E entry (road on the board edge)  = overpass road (elevated)
// Roads (the corp's approach lanes) are authored as a POOL per layout: each wave of a raid draws 1 or 2 of them
// (sim.js, seeded), so re-placing matters. A road is authored as waypoints (via); sim.js fills the cells between them
// with a shortest path over the terrain the unit class may use, so a route is always a legal list of cells.
//   intel   = the spot the route ends at. RULE: a unit pulls at the FIRST intel spot it reaches, so no route may
//             cross an intel spot before its end (checked by checks.js, in every mode below).
//   small   = variant for single-type units (alley allowed); may end at another spot (a wave can split, spec 10.2).
//   detour  = the authored reroute (Burning Car / closed road); may end at the first spot the other way round.
//   intelShift = {from, to}: the boss moves the spot `from` to the road cell `to` (after wave 2). Routes that
//             ended at `from` now end at `to`; `from` is no spot while shifted and `to` is no spot before.
(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.BreachLabLayouts = factory();
})(this, function () {
  'use strict';
  const LAYOUTS = {
    lab_square: {
      lab: true, id: 'lab_square', name: 'Square block',
      rows: [
        'ooEEooooooEEoo',
        'oo..oooooo..oo',
        'E............E',
        'E.....I......E',
        'oo..######..oo',
        'oo..######..oo',
        'oo.I######..oo',
        'oo..######I.oo',
        'oo..######..oo',
        'oo..######..oo',
        'E....I.......E',
        'E............E',
        'oo..oooooo..oo',
        'ooEEooooooEEoo'],
      // spots (inner lane): N 6,3   W 3,6   E 10,7   S 5,10
      routes: [
        { id: 'A', entry: [0, 2], via: [[6, 2]], intel: [6, 3], detour: { via: [[2, 2], [2, 6]], intel: [3, 6] } },
        { id: 'B', entry: [13, 11], via: [[11, 11], [11, 7]], intel: [10, 7], detour: { via: [[5, 11]], intel: [5, 10] } },
        { id: 'C', entry: [2, 0], via: [[2, 6]], intel: [3, 6], detour: { via: [[2, 2], [6, 2]], intel: [6, 3] } },
        { id: 'D', entry: [11, 13], via: [[11, 7]], intel: [10, 7], detour: { via: [[11, 11], [5, 11]], intel: [5, 10] } },
        { id: 'E', entry: [13, 3], via: [], intel: [6, 3], detour: { via: [[11, 3], [11, 7]], intel: [10, 7] } },
        { id: 'F', entry: [0, 10], via: [], intel: [5, 10], detour: { via: [[2, 10], [2, 6]], intel: [3, 6] } }],
      closeRoute: 'A',
      intelShift: { from: [6, 3], to: [8, 3] }
    },
    lab_L: {
      lab: true, id: 'lab_L', name: 'L wraparound (open corner)',
      rows: [
        'ooEEooooooEEoo',
        'oo..oooooo..oo',
        'E............E',
        'E....I.......E',
        'oo..###   ..oo',
        'oo..###   ..oo',
        'oo..###   ..oo',
        'oo.I######..oo',
        'oo..######I.oo',
        'oo..######..oo',
        'E.....I......E',
        'E............E',
        'oo..oooooo..oo',
        'ooEEooooooEEoo'],
      // spots: N 5,3   W 3,7   E 10,8   S 6,10
      routes: [
        { id: 'A', entry: [0, 2], via: [[5, 2]], intel: [5, 3], detour: { via: [[2, 2], [2, 7]], intel: [3, 7] } },
        { id: 'B', entry: [13, 11], via: [[11, 11], [11, 8]], intel: [10, 8], detour: { via: [[6, 11]], intel: [6, 10] } },
        { id: 'C', entry: [2, 0], via: [[2, 7]], intel: [3, 7], detour: { via: [[2, 2], [5, 2]], intel: [5, 3] } },
        { id: 'D', entry: [11, 13], via: [[11, 8]], intel: [10, 8], detour: { via: [[11, 11], [6, 11]], intel: [6, 10] } },
        { id: 'E', entry: [13, 3], via: [], intel: [5, 3], detour: { via: [[11, 3], [11, 8]], intel: [10, 8] } },
        { id: 'F', entry: [0, 10], via: [], intel: [6, 10], detour: { via: [[2, 10], [2, 7]], intel: [3, 7] } }],
      closeRoute: 'A',
      intelShift: { from: [5, 3], to: [6, 3] }
    },
    lab_alley: {
      lab: true, id: 'lab_alley', name: 'Alley split',
      rows: [
        'ooEEooooooEEoo',
        'oo..oooooo..oo',
        'E............E',
        'E.......I....E',
        'oo..##:###..oo',
        'oo..##:###..oo',
        'oo.I##:###..oo',
        'oo..##:###I.oo',
        'oo..##:###..oo',
        'oo..##:###..oo',
        'E......I.....E',
        'E............E',
        'oo..oooooo..oo',
        'ooEEooooooEEoo'],
      // spots: N 8,3   W 3,6   E 10,7   S 7,10      alley: column 6, rows 4 to 9 (one lane)
      routes: [
        { id: 'A', entry: [0, 2], via: [[8, 2]], intel: [8, 3], detour: { via: [[2, 2], [2, 6]], intel: [3, 6] } },
        { id: 'B', entry: [13, 11], via: [[8, 11]], intel: [7, 10], detour: { via: [[11, 11], [11, 7]], intel: [10, 7] } },
        { id: 'C', entry: [2, 0], via: [[2, 6]], intel: [3, 6], detour: { via: [[2, 2], [8, 2]], intel: [8, 3] } },
        { id: 'D', entry: [11, 13], via: [[11, 7]], intel: [10, 7], detour: { via: [[11, 11], [8, 11]], intel: [7, 10] } },
        { id: 'E', entry: [13, 3], via: [], intel: [8, 3], detour: { via: [[11, 3], [11, 7]], intel: [10, 7] } },
        { id: 'F', entry: [0, 10], via: [], intel: [7, 10], detour: { via: [[2, 10], [2, 6]], intel: [3, 6] } },
        // alley roads: single-type units cut through the alley to the far spot, the Tank goes round to the near one
        { id: 'G', entry: [3, 0], via: [], intel: [3, 6], small: { via: [[3, 3], [6, 3], [6, 10]], intel: [7, 10] },
          detour: { via: [[3, 2], [8, 2]], intel: [8, 3] } },
        { id: 'H', entry: [3, 13], via: [], intel: [3, 6], small: { via: [[3, 10], [6, 10], [6, 3]], intel: [8, 3] },
          detour: { via: [[3, 10]], intel: [7, 10] } }],
      closeRoute: 'A',
      intelShift: { from: [7, 10], to: [8, 10] }
    },
    lab_overpass: {
      lab: true, id: 'lab_overpass', name: 'Overpass (elevated road, west)',
      rows: [
        '==EEooooooEEoo',
        '==..oooooo..oo',
        '==...........E',
        '==....I......E',
        '==..######..oo',
        '==..######..oo',
        '==.I######..oo',
        '==..######I.oo',
        '==..######..oo',
        '==..######..oo',
        '......I......E',
        '.............E',
        'oo..oooooo..oo',
        'ooEEooooooEEoo'],
      // spots: N 6,3   W 3,6   E 10,7   S 6,10      overpass: columns 0 and 1, rows 0 to 9, ramps down onto 0,10 and 1,10
      ramps: [{ from: [0, 9], to: [0, 10] }, { from: [1, 9], to: [1, 10] }],
      routes: [
        { id: 'A', entry: [1, 0], via: [[1, 10]], intel: [6, 10], detour: { via: [[1, 10], [3, 10]], intel: [3, 6] } },
        { id: 'B', entry: [13, 11], via: [[6, 11]], intel: [6, 10], detour: { via: [[11, 11], [11, 7]], intel: [10, 7] } },
        { id: 'C', entry: [2, 0], via: [[2, 6]], intel: [3, 6], detour: { via: [[2, 2], [6, 2]], intel: [6, 3] } },
        { id: 'D', entry: [10, 0], via: [], intel: [10, 7], detour: { via: [[10, 3]], intel: [6, 3] } },
        { id: 'E', entry: [13, 2], via: [[8, 2]], intel: [6, 3], detour: { via: [[11, 2], [11, 7]], intel: [10, 7] } },
        { id: 'F', entry: [11, 13], via: [[11, 7]], intel: [10, 7], detour: { via: [[11, 11], [6, 11]], intel: [6, 10] } },
        { id: 'G', entry: [2, 13], via: [[2, 6]], intel: [3, 6], detour: { via: [[2, 11], [6, 11]], intel: [6, 10] } }],
      closeRoute: 'B',
      intelShift: { from: [6, 3], to: [8, 3] }
    }
  };
  return { LAYOUTS: LAYOUTS, ORDER: [] };
});

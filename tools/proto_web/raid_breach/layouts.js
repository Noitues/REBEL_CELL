// Breach raid prototype: block layouts (UMD). x = column, y = row, 12 x 12.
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
  else root.BreachLayouts = factory();
})(this, function () {
  'use strict';
  const LAYOUTS = {
    square: {
      id: 'square', name: 'Square block',
      rows: [
        'ooEooooooEoo',
        'oo.oooooo.oo',
        'E.....I....E',
        'oo.######.oo',
        'oo.######.oo',
        'ooI######.oo',
        'oo.######Ioo',
        'oo.######.oo',
        'oo.######.oo',
        'E....I.....E',
        'oo.oooooo.oo',
        'ooEooooooEoo'],
      // spots: N 6,2   W 2,5   E 9,6   S 5,9
      routes: [
        { id: 'A', entry: [0, 2], via: [], intel: [6, 2], detour: { via: [[2, 2]], intel: [2, 5] } },
        { id: 'B', entry: [11, 9], via: [[9, 9]], intel: [9, 6], detour: { via: [], intel: [5, 9] } },
        { id: 'C', entry: [2, 0], via: [], intel: [2, 5], detour: { via: [[2, 2]], intel: [6, 2] } },
        { id: 'D', entry: [9, 11], via: [], intel: [9, 6], detour: { via: [[9, 9]], intel: [5, 9] } },
        { id: 'E', entry: [11, 2], via: [], intel: [6, 2], detour: { via: [[9, 2]], intel: [9, 6] } },
        { id: 'F', entry: [0, 9], via: [], intel: [5, 9], detour: { via: [[2, 9]], intel: [2, 5] } }],
      closeRoute: 'A',
      intelShift: { from: [6, 2], to: [3, 2] }
    },
    L: {
      id: 'L', name: 'L wraparound (open corner)',
      rows: [
        'ooEooooooEoo',
        'oo.oooooo.oo',
        'E...I......E',
        'oo.###   .oo',
        'oo.###   .oo',
        'oo.###   .oo',
        'ooI######.oo',
        'oo.######Ioo',
        'oo.######.oo',
        'E.....I....E',
        'oo.oooooo.oo',
        'ooEooooooEoo'],
      // spots: N 4,2   W 2,6   E 9,7   S 6,9
      routes: [
        { id: 'A', entry: [0, 2], via: [], intel: [4, 2], detour: { via: [[2, 2]], intel: [2, 6] } },
        { id: 'B', entry: [11, 9], via: [], intel: [6, 9], detour: { via: [[9, 9]], intel: [9, 7] } },
        { id: 'C', entry: [2, 0], via: [], intel: [2, 6], detour: { via: [[2, 2]], intel: [4, 2] } },
        { id: 'D', entry: [9, 11], via: [], intel: [9, 7], detour: { via: [[9, 9]], intel: [6, 9] } },
        { id: 'E', entry: [11, 2], via: [], intel: [4, 2], detour: { via: [[9, 2]], intel: [9, 7] } },
        { id: 'F', entry: [0, 9], via: [], intel: [6, 9], detour: { via: [[2, 9]], intel: [2, 6] } }],
      closeRoute: 'A',
      intelShift: { from: [4, 2], to: [3, 2] }
    },
    alley: {
      id: 'alley', name: 'Alley split',
      rows: [
        'ooEooooooEoo',
        'oo.oooooo.oo',
        'E......I...E',
        'oo.##:###.oo',
        'oo.##:###.oo',
        'ooI##:###.oo',
        'oo.##:###Ioo',
        'oo.##:###.oo',
        'oo.##:###.oo',
        'E.....I....E',
        'oo.oooooo.oo',
        'ooEooooooEoo'],
      // spots: N 7,2   W 2,5   E 9,6   S 6,9      alley: column 5, rows 3 to 8
      routes: [
        { id: 'A', entry: [0, 2], via: [], intel: [7, 2], detour: { via: [[2, 2]], intel: [2, 5] } },
        { id: 'B', entry: [11, 9], via: [], intel: [6, 9], detour: { via: [[9, 9]], intel: [9, 6] } },
        { id: 'C', entry: [2, 0], via: [], intel: [2, 5], detour: { via: [[2, 2]], intel: [7, 2] } },
        { id: 'D', entry: [9, 11], via: [], intel: [9, 6], detour: { via: [[9, 9]], intel: [6, 9] } },
        { id: 'E', entry: [11, 2], via: [], intel: [7, 2], detour: { via: [[9, 2]], intel: [9, 6] } },
        { id: 'F', entry: [0, 9], via: [], intel: [6, 9], detour: { via: [[2, 9]], intel: [2, 5] } },
        // alley roads: single-type units cut through the alley to the far spot, the Tank goes round to the near one
        { id: 'G', entry: [2, 0], via: [], intel: [2, 5], small: { via: [[5, 2], [5, 9]], intel: [6, 9] },
          detour: { via: [[2, 2]], intel: [7, 2] } },
        { id: 'H', entry: [2, 11], via: [], intel: [2, 5], small: { via: [[2, 9], [5, 9], [5, 2]], intel: [7, 2] },
          detour: { via: [[2, 9]], intel: [6, 9] } }],
      closeRoute: 'A',
      intelShift: { from: [6, 9], to: [7, 9] }
    },
    overpass: {
      id: 'overpass', name: 'Overpass (elevated road, west)',
      rows: [
        'o=EooooooEoo',
        'o=.oooooo.oo',
        'o=....I....E',
        'o=.######.oo',
        'o=.######.oo',
        'o=I######.oo',
        'o=.######Ioo',
        'o=.######.oo',
        'o=.######.oo',
        'o.....I....E',
        'oo.oooooo.oo',
        'ooEooooooEoo'],
      // spots: N 6,2   W 2,5   E 9,6   S 6,9      overpass: column 1, rows 0 to 8, ramps down onto 1,9
      routes: [
        { id: 'A', entry: [1, 0], via: [], intel: [6, 9], detour: { via: [[2, 9]], intel: [2, 5] } },
        { id: 'B', entry: [11, 9], via: [], intel: [6, 9], detour: { via: [[9, 9]], intel: [9, 6] } },
        { id: 'C', entry: [2, 0], via: [], intel: [2, 5], detour: { via: [[2, 2]], intel: [6, 2] } },
        { id: 'D', entry: [9, 0], via: [], intel: [9, 6], detour: { via: [[9, 2]], intel: [6, 2] } },
        { id: 'E', entry: [11, 2], via: [], intel: [6, 2], detour: { via: [[9, 2]], intel: [9, 6] } },
        { id: 'F', entry: [9, 11], via: [], intel: [9, 6], detour: { via: [[9, 9]], intel: [6, 9] } },
        { id: 'G', entry: [2, 11], via: [], intel: [2, 5], detour: { via: [[2, 9]], intel: [6, 9] } }],
      closeRoute: 'B',
      intelShift: { from: [6, 2], to: [3, 2] }
    }
  };
  return { LAYOUTS: LAYOUTS, ORDER: ['square', 'L', 'alley', 'overpass'] };
});

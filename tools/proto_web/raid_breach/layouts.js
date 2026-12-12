// Breach raid prototype: block layouts (UMD). x = column, y = row, 12 x 12.
// Legend: . road  : alley  # central-block roof  o facing-block roof  ' ' open lot (no roof, impassable)
//         I intel spot (road)  E entry (road on the board edge)  = overpass road (elevated)
// Routes are authored as waypoints (via); sim.js fills the cells between them with a shortest path over the terrain
// the unit class may use, so a route is always a legal list of cells. detour = the authored reroute (Burning Car /
// closed road). small = variant for single-type units (alley allowed). intelShift = where the boss moves an intel spot.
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
      routes: [
        { id: 'A', entry: [0, 2], via: [[2, 2], [2, 9]], intel: [5, 9], detour: { via: [[9, 2], [9, 9]] } },
        { id: 'B', entry: [11, 9], via: [[9, 9], [9, 2]], intel: [6, 2], detour: { via: [[2, 9], [2, 2]] } },
        { id: 'C', entry: [2, 0], via: [[2, 2], [9, 2]], intel: [9, 6], detour: { via: [[2, 9], [9, 9]] } }],
      closeRoute: 'A',
      intelShift: [[[5, 9], [2, 5]], [[6, 2], [9, 6]], [[9, 6], [5, 9]]]
    },
    L: {
      id: 'L', name: 'L wraparound (open corner)',
      rows: [
        'ooEooooooEoo',
        'oo.oooooo.oo',
        'E...I.....E',
        'oo.###   .oo',
        'oo.###   .oo',
        'oo.###   .oo',
        'ooI######.oo',
        'oo.######Ioo',
        'oo.######.oo',
        'E.....I....E',
        'oo.oooooo.oo',
        'ooEooooooEoo'],
      routes: [
        { id: 'A', entry: [0, 2], via: [[2, 2], [2, 9]], intel: [6, 9], detour: { via: [[9, 2], [9, 9]] } },
        { id: 'B', entry: [11, 9], via: [[9, 9], [9, 2]], intel: [4, 2], detour: { via: [[2, 9], [2, 2]] } },
        { id: 'C', entry: [9, 0], via: [[9, 2], [2, 2]], intel: [2, 6], detour: { via: [[9, 9], [2, 9]] } }],
      closeRoute: 'A',
      intelShift: [[[6, 9], [9, 7]], [[4, 2], [2, 6]], [[2, 6], [4, 2]]]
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
      routes: [
        { id: 'A', entry: [0, 2], via: [[2, 2], [2, 9]], intel: [6, 9],
          small: { via: [[5, 2], [5, 9]] }, detour: { via: [[9, 2], [9, 9]], small: [[2, 2], [2, 9]] } },
        { id: 'B', entry: [11, 9], via: [[9, 9], [9, 2]], intel: [7, 2],
          small: { via: [[5, 9], [5, 2]] }, detour: { via: [[2, 9], [2, 2]], small: [[9, 9], [9, 2]] } },
        { id: 'C', entry: [2, 0], via: [[2, 2], [9, 2]], intel: [9, 6], detour: { via: [[2, 9], [9, 9]] } }],
      closeRoute: 'A',
      intelShift: [[[6, 9], [2, 5]], [[7, 2], [9, 6]], [[9, 6], [7, 2]]]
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
      routes: [
        { id: 'A', entry: [1, 0], via: [], intel: [6, 9], detour: { via: [[1, 9], [2, 9], [2, 2], [9, 2], [9, 9]] } },
        { id: 'B', entry: [11, 9], via: [[9, 9], [9, 2]], intel: [6, 2], detour: { via: [[2, 9], [2, 2]] } },
        { id: 'C', entry: [2, 0], via: [[2, 2], [9, 2]], intel: [9, 6], detour: { via: [[2, 9], [9, 9]] } }],
      closeRoute: 'B',
      intelShift: [[[6, 9], [2, 5]], [[6, 2], [2, 5]], [[9, 6], [6, 2]]]
    }
  };
  return { LAYOUTS: LAYOUTS, ORDER: ['square', 'L', 'alley', 'overpass'] };
});

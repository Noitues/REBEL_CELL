/* V55 / SY10: the layout object a Godot raid replay builds its grid from (gspec.generated) when the page played the raid on a city grid (gspec.cg).
   The page's cityGrid(spec) reads the port's RGD1 dump (AM.CITYG); this derives the same grid's layout (W, H, hq, paths, turret sites, water = noBuild, spur)
   so RaidGrid.build gives the port's grid again. Sites: the dumped cell of the same site id when it is a free road cell, else the page's fallback (the k-th site on
   path k % paths, nearest free cell to f along it). Cells are [x, y]. */
"use strict";
module.exports = function cgLayout(AM, gspec) {
  const [sk, row, col, si] = gspec.cg, e = AM.CITYG[sk][row * 3 + col - 1][si], W = e.w, H = e.h;
  const xy = id => [id % W, Math.floor(id / W)];
  const used = new Set([e.hq, ...e.p.map(cs => cs[0])]);
  const road = new Set(e.p.flat());
  const sites = [];
  (gspec.sites || []).forEach((st, k) => {
    const d = e.s.find(x => x[0] === st.id); let c = null;
    if (d && road.has(d[1]) && !used.has(d[1])) c = d[1];
    else {
      const pp = e.p[k % e.p.length], n = pp.length - 1; let i = Math.max(2, Math.min(n - 2, Math.round(st.f * n))); if (n < 4) i = Math.max(1, Math.min(n - 1, i));
      for (let d2 = 0; d2 < n && c === null; d2++) for (const j of [i + d2, i - d2]) { if (j >= 1 && j <= n - 1 && !used.has(pp[j])) { c = pp[j]; break } }
    }
    if (c === null) return; used.add(c); sites.push(xy(c));
  });
  return { id: e.i, name: "City grid", W, H, hq: xy(e.hq), paths: e.p.map(cs => ({ cells: cs.map(xy) })), sites, noBuild: e.W.map(xy), spur: e.U.map(xy) };
};

#!/usr/bin/env node
/* V55: writes the compact copy of export/city_grids/ (the port's RGD1 grids) into campaign_auto.html between the CITYG:BEGIN and CITYG:END comment markers (const CITYG). Per grid: i layout_id, w, h, hq, m manhattan, p paths (cell id lists), pn path names,
   I inter, K choke, S spot_cells, T turret_cells, s sites [id, cell, path, idx], W water, U spur. Cells, idx, entries, road_all are derived by the page.
     node tools/proto_web/export/city_grids_embed.js [--check]   (--check: exit 1 when the page's copy differs) */
"use strict";
const fs=require("fs"),path=require("path");
const D=path.join(__dirname,"city_grids"),PAGE=path.join(__dirname,"..","campaign_auto.html");
const out={};
for(const f of fs.readdirSync(D).filter(f=>/^seed_\d+\.json$/.test(f)).sort()){const j=JSON.parse(fs.readFileSync(path.join(D,f),"utf8"));
  out[j.seed]=j.raids.map(r=>r.stops.map(st=>{const g=st.grid;
    return{i:g.layout_id,w:g.w,h:g.h,hq:g.hq,m:g.manhattan?1:0,p:g.paths.map(p=>p.cells),pn:g.paths.map(p=>p.name),I:g.inter,K:g.choke,S:g.spot_cells,T:g.turret_cells,
      s:g.sites.map(x=>[x.id,x.cell,x.path,x.idx]),W:g.cells.filter(c=>c.water).map(c=>c.id),U:g.cells.filter(c=>c.spur).map(c=>c.id),id:st.stop_id}}))}
/* raids are in the port's order: row 0..4 x column 1..3, so the raid for (row, col) is index row*3+col-1 */
const text="/*CITYG:BEGIN*/const CITYG="+JSON.stringify(out)+";/*CITYG:END*/";
let s=fs.readFileSync(PAGE,"utf8");const a=s.indexOf("/*CITYG:BEGIN*/"),b=s.indexOf("/*CITYG:END*/");
if(a<0||b<0){console.error("markers missing in the page");process.exit(2)}
const next=s.slice(0,a)+text+s.slice(b+"/*CITYG:END*/".length);
if(process.argv.includes("--check")){console.log(next===s?"city grids in the page: current ("+text.length+" bytes)":"city grids in the page: DIFFER");process.exit(next===s?0:1)}
fs.writeFileSync(PAGE,next);console.log("embedded",text.length,"bytes for",Object.keys(out).length,"seeds");

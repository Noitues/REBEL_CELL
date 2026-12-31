#!/usr/bin/env node
/* V55 PNB1 check (port StreetGenerator._link_branching, test_street_generator.test_branching_street_shape): over many streets every room has 1..max_links links forward and
   one back, no two links cross, layer 1 has `starts` rooms, the last layer one room, every room is reachable from a start and reaches the end; deterministic; streetBranch 0 = the v54 street
   (layer 1 has 2..3 rooms again and links may cross).   node tools/proto_web/export/street_branch_check.js */
"use strict";
const path=require("path"),vm=require("vm"),fs=require("fs");
const X=require(path.join(__dirname,"..","balance","load.js"));
const G=vm.runInContext("streetGen",X);let bad=0,n=0;const ck=(c,m)=>{if(!c){bad++;if(bad<10)console.log("FAIL",m)}};
const ML=X.CL.streetMaxLinks,ST=X.CL.streetStarts;
for(let seed=1;seed<=60;seed++)for(const st of [1,2,3,4])for(const d of [8,10,3]){const g=G(seed,st,{depth:d,boss:st===4});n++;const tag=`${seed}/${st}/${d}`;
  ck(g.layers[0].length===Math.min(ST,Math.min(4,X.CL.streetMax)),"start rooms "+tag);ck(g.layers[g.depth-1].length===1,"one end room "+tag);
  const reachF=new Set(g.layers[0].map(x=>x.id));
  for(let l=0;l<g.depth-1;l++){const A=g.layers[l],B=g.layers[l+1];const ps=[];
    for(const a of A){ck(a.links.length>=1&&a.links.length<=ML,"links 1.."+ML+" "+tag);for(const id of a.links){const j=B.findIndex(m=>m.id===id);ck(j>=0,"link to the next layer "+tag);if(j>=0)ps.push([A.indexOf(a),j])}}
    for(const m of B)ck(ps.some(p=>B[p[1]]===m),"every room has a link back "+tag);
    for(const p of ps)for(const q of ps)ck(!(p[0]<q[0]&&p[1]>q[1]),"no crossing "+tag);
    for(const a of A)if(reachF.has(a.id))for(const id of a.links)reachF.add(id)}
  ck(g.layers.flat().every(x=>reachF.has(x.id)),"every room reached from a start "+tag);
  ck(JSON.stringify(G(seed,st,{depth:d,boss:st===4}))===JSON.stringify(g),"deterministic "+tag)}
X.CL.streetBranch=0;let l1=new Set(),cross=0;for(let seed=1;seed<=60;seed++){const g=G(seed,1,{});l1.add(g.layers[0].length);for(let l=0;l<g.depth-1;l++){const A=g.layers[l],B=g.layers[l+1];const ps=[];for(const a of A)for(const id of a.links)ps.push([A.indexOf(a),B.findIndex(m=>m.id===id)]);for(const p of ps)for(const q of ps)if(p[0]<q[0]&&p[1]>q[1])cross++}}
ck([...l1].every(k=>k>=2&&k<=3)&&cross>0,"streetBranch 0 is the v54 street (layer 1 of 2..3 rooms, crossings exist: "+cross+")");X.CL.streetBranch=1;
console.log(bad?`street branch check: ${bad} FAILED`:`street branch check: all hold over ${n} streets`);process.exit(bad?1:0);

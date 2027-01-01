/* Lever-old fingerprint: sha1 of the 5-seed campaign bot move lists + results under given lever overrides.
   node tools/proto_web/export/lever_fingerprint.js [page.html] '{"cellRule":0,"wheelRule":0}'
   (V53: 934a3a19 = cellRule 0, f4075135 = cellRule 0 + rosterRule 0, on the v53-1 page; V54 item 0 may move them, see BASELINE.md) */
const path=require("path");if(process.argv[2]&&/\.html$/.test(process.argv[2]))process.env.HTML=path.resolve(process.argv[2]);
const X=require("../balance/load.js");X.FCS.bot=1;
const lev=JSON.parse(process.argv[process.argv.length-1].startsWith("{")?process.argv[process.argv.length-1]:"{}");Object.assign(X.CL,lev);
const crypto=require("crypto");const h=crypto.createHash("sha1");const out=[];
for(let seed=1;seed<=5;seed++){const moves=[];const old=X.DEV.LOG.post;X.DEV.LOG.post=function(C,id,ok,pre){if(ok)moves.push(id);return old.apply(this,arguments)};
 const C=X.newCampaign(seed);X.setCUR(C);const pair=X.CMA_BOT.PAIRS[(seed-1)%6];for(const m of X.CMA_BOT.startMoves(C,pair))X.doMove(C,m);
 X.CMA_BOT.runOne(seed,{C});X.DEV.LOG.post=old;h.update(moves.join(",")+"|"+C.result+C.hqHp+C.credits+C.heat);out.push(seed+":"+C.result+":"+moves.length)}
console.log(h.digest("hex").slice(0,8),out.join(" "));

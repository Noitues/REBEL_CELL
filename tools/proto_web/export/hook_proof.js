#!/usr/bin/env node
/* Proves that the export-only hooks of campaign_auto.html (AM.__export, __XP) change no behavior: every golden run (fights, raids, campaigns) is played through
   a page WITHOUT the hooks and through the hooked page; the digest of every step must be identical between the two pages.
     node tools/proto_web/export/hook_proof.js <plain page.html> [glob-substring]
   The plain page = the designer's page (git show game-v2:tools/proto_web/campaign_auto.html) with the same scenario edit as the hooked page (SY1).
   Exit 0 only when every step digest is equal. (The goldens themselves are NOT consulted: they may have been recorded on another build.) */
"use strict";
const fs=require("fs"),path=require("path");
const HERE=__dirname;const PLAIN=process.argv[2];if(!PLAIN){console.error("usage: hook_proof.js <plain page.html> [filter]");process.exit(2)}
const filt=process.argv[3]||"";
let src=fs.readFileSync(path.join(HERE,"replay_golden.js"),"utf8").replace(/^#!.*\n/,"").replace(/const GOLD=[\s\S]*$/,"module.exports={loadPage,startRun,digestOf,canon};");
function mk(html){const M={exports:{}};const s=src.replace(/const html=fs\.readFileSync\(HTML,"utf8"\);/,"const html=HTMLSRC;");new Function("require","module","__dirname","process","HTMLSRC",s)(require,M,HERE,process,html);return M.exports}
const A=mk(fs.readFileSync(PLAIN,"utf8")),B=mk(fs.readFileSync(path.join(HERE,"..","campaign_auto.html"),"utf8"));
const vm=require("vm");
const GOLD=path.join(HERE,"data","golden");const index=JSON.parse(fs.readFileSync(path.join(GOLD,"index.json"),"utf8"));
let bad=0,files=0,steps=0;
for(const e of index.files){if(filt&&!e.file.includes(filt))continue;const g=JSON.parse(fs.readFileSync(path.join(GOLD,e.file),"utf8"));files++;let fb=0;
  if(g.kind==="campaign"){const ca=A.loadPage(),cb=B.loadPage();for(const c of[ca,cb]){c.CMA.dev.exact(true);c.CMA.newCampaign(g.seed)}
    for(let i=0;i<g.moves.length;i++){const m=g.moves[i];const ra=[],rb=[];
      for(const [c,r] of [[ca,ra],[cb,rb]]){if(m==="bot:brief_slots")vm.runInContext("botSlots(CMA.C)",c);else if(m==="bot:raid_setup"){const Bt=c.AM.BOT,s=c.CMA.C.rs;Bt.talents(s);Bt.auction(s);Bt.draft(s);Bt.devDraft(s);Bt.talents(s);Bt.setup(s);if(Bt.late(s)){Bt.talents(s);Bt.setup(s)}}else{const x=c.CMA.move(m);r.push(!(x&&x.ok===false))}}
      steps++;if(ra[0]!==rb[0]||A.canon(A.digestOf(ca))!==B.canon(B.digestOf(cb))){fb++;console.log("DIFF",e.file,"move",i,m);break}
      if(ra[0]===false)break}}
  else{const ca=A.loadPage(),cb=B.loadPage();A.startRun(ca,g.scenario||g.spec,g.levers);B.startRun(cb,g.scenario||g.spec,g.levers);
    for(let i=0;i<g.steps.length;i++){const st=g.steps[i];ca.CMA.move(st.move);cb.CMA.move(st.move);steps++;if(A.canon(A.digestOf(ca))!==B.canon(B.digestOf(cb))){fb++;console.log("DIFF",e.file,"step",i,st.move);break}}}
  if(fb)bad++}
console.log("hook proof:",files,"files,",steps,"steps,",bad,"files with a difference between the plain and the hooked page");process.exit(bad?1:0);

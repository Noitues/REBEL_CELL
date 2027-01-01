// The second raids of 60 campaigns, played by the browser's careful bot with all signatures off, all on, and each one alone. node sigrun.js <part> <parts> <out>
'use strict';
const fs=require('fs'),path=require('path'),web='/tmp/t30/tools/proto_web/joined2',S=require(path.join(web,'raid_rules.js')),B=require(path.join(web,'raid_bot.js'));
const dir='/tmp/claude-0/s/844904380042/scratchpad/keepn',[part,parts,out]=process.argv.slice(2),real=S.G.worldOf;
for(let i=1;i<=60;i++){ if(i%+parts!==+part)continue;
  const f=JSON.parse(fs.readFileSync(path.join(dir,i+'u_1.json'),'utf8')),world=f.world&&Object.assign({},f.world,{districts:f.world.districts.map(d=>Object.assign({size:d.lots.length},d))});
  S.G.worldOf=seed=>world&&seed===f.opts.world?world:real(seed);
  const sig={};f.opts.crew.forEach(q=>{sig[q.sign]=f.opts.talents[q.sign][0];});
  const play=(what,keep)=>{const o=JSON.parse(JSON.stringify(f.opts));for(const k of Object.keys(sig))if(!keep.includes(k))o.talents[k]=o.talents[k].slice(1);
    const s=S.newRaid(f.seed,o);s.crew.length;B.play('careful',s,f.seed,{quick:true,tries:1});
    fs.appendFileSync(out,JSON.stringify({campaign:i,what,more:o.more,signatures:Object.values(sig),start:s.start,left:s.result.left,clean:!!s.result.clean})+'\n');};
  play('off',[]);play('on',Object.keys(sig));for(const k of Object.keys(sig))play(sig[k],[k]);
}

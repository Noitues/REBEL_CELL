import re, sys
src = open(sys.argv[1], encoding="utf-8").read().split("\n")
css = []
for ln in src[24:72] + src[78:81]:          # lines 25-72, 79-81 (1-based)
    ln = ln.strip()
    if not ln: continue
    css.append("#spin " + ln)
js = src[131:377]                            # lines 132-377
js = "\n".join(js)
js = js.replace('const $=id=>document.getElementById(id);', 'const $=id=>document.getElementById("sp_"+id);')
js = js.replace('function start(){S=newFight(+$("seed").value||1);', 'function start(seed){S=newFight(seed);')
js = js.replace('let cfg=null, presetKey="hybrid";', 'let cfg=null, presetKey="salvage";')
out = "/* ===== Spinner (generated from combat_lab.html by build_spin.py) ===== */\nconst Spin=(()=>{\n" + js + r"""
let active=false, onEnd=null, title="";
function show(c,seed,ttl,cb){cfg=c;title=ttl;onEnd=cb;active=true;start(seed);post()}
const _render=render;
render=function(){_render();post()};
function post(){
  if(!active||!S)return;
  $("title").textContent=title;
  if(S.outcome){const b=$("banner");b.innerHTML="";const d=el("div","banner "+S.outcome,(S.outcome==="won"?"District taken":"Squad driven off")+` on turn ${S.turn}. HP lost ${S.hpLost} of ${cfg.hp}.`);const c=el("button","end","Continue (Space)");c.onclick=finish;b.append(d,c)}
}
function finish(){if(!active||!S||!S.outcome)return;active=false;const r={won:S.outcome==="won",hpLost:S.hpLost,hp:cfg.hp};onEnd&&onEnd(r)}
function retreat(){if(!active||!S)return;S.outcome="lost";render()}
$("endBtn").onclick=()=>{if(S&&S.outcome)finish();else doEnd()};
$("undo").onclick=()=>{if(undoStack.length){S=undoStack.pop();sel=-1;mode="";render()}};
$("handMove").onclick=()=>{mode=mode?"":cfg.handMove;sel=-1;render()};
$("retreat").onclick=retreat;
document.querySelector("#spin .boardbox").addEventListener("mouseleave",()=>{if(hoverLane!=null){hoverLane=null;render()}});
document.addEventListener("keydown",e=>{
  if(!active||e.target.closest("input,select,textarea"))return;
  const k=e.key.toLowerCase();
  if(k===" "){e.preventDefault();if(S.outcome)finish();else doEnd()}
  else if(k==="z"){$("undo").click()}
  else if(k==="escape"){sel=-1;mode="";hoverLane=null;render()}
  else if(k==="q"||k==="arrowup"){e.preventDefault();act(()=>rotate(S,0,-1))}
  else if(k==="e"||k==="arrowdown"){e.preventDefault();act(()=>rotate(S,0,1))}
  else if(k==="a"&&cfg.twin){act(()=>rotate(S,1,-1))}
  else if(k==="d"&&cfg.twin){act(()=>rotate(S,1,1))}
  else if(k==="s"&&cfg.handMove==="swap"&&!S.swapUsed){mode="swap";render()}
  else if(k==="k"&&cfg.handMove==="keep"){mode="keep";render()}
  else if(/^[1-8]$/.test(k)){const i=+k-1;if(i<S.hand.length)cardClick(i)}
});
return{show,mkCfg,PRESETS,CARDS,get S(){return S},get active(){return active},
  test:{newFight,resolve,endTurn,play,canPlay,rotate,clone,setCfg:c=>{cfg=c}}};
})();
"""
open(sys.argv[2], "w", encoding="utf-8").write(out)
open(sys.argv[3], "w", encoding="utf-8").write("\n".join(css) + "\n")
print("js", len(out), "css", len(css))

/* body of the cards page: render every card at 1x into its own svg, measure each tagged group in card space. */
const PKC={S:S1_9,CELL:288};
function pkRows(){return ctx16().map(q=>q.r)}
function pkCard(r){TITLE20.cur=()=>titleCol21(r);try{return any14(r,PKC.CELL/2,PKC.CELL/2,PKC.S)}finally{TITLE20.cur=null}}
function pkNum(x){return Math.round(x*100)/100}
function pkCol(el){const cnt={};el.querySelectorAll("*").forEach(n=>{["fill","stroke"].forEach(a=>{const v=(n.getAttribute(a)||"").toLowerCase();
  if(!v||v==="none"||v.startsWith("url")||v==="#fff"||v==="#ffffff"||v==="#14161c"||v==="#f3f1ea"||v==="#000"||v==="#000000")return;cnt[v]=(cnt[v]||0)+1})});
 const k=Object.keys(cnt).sort((a,b)=>cnt[b]-cnt[a]||(a<b?-1:1));return k[0]||null}
function pkMeasure(svg,r){const root=svg.getBoundingClientRect(),M0=svg.getScreenCTM().inverse(),out=[];
 svg.querySelectorAll("[data-pk]").forEach((g,i)=>{g.setAttribute("data-i",i)});
 svg.querySelectorAll("[data-pk]").forEach((g,i)=>{const a=JSON.parse(g.getAttribute("data-a")),m=M0.multiply(g.getScreenCTM());
  const sc=Math.hypot(m.a,m.b),rot=Math.atan2(m.b,m.a)*180/Math.PI,x=a.x||0,y=a.y||0,cx=m.a*x+m.c*y+m.e,cy=m.b*x+m.d*y+m.f;
  const bb=g.getBoundingClientRect(),par=g.parentElement.closest("[data-pk]");
  const e={i,kind:g.getAttribute("data-pk"),parent:par?+par.getAttribute("data-i"):null,args:a,cx:pkNum(cx),cy:pkNum(cy),scale:pkNum(sc),rot_deg:pkNum(rot+(a.rot||0)),
   bbox:[pkNum(bb.left-root.left),pkNum(bb.top-root.top),pkNum(bb.width),pkNum(bb.height)],colour:a.col||pkCol(g)};
  if(a.s!=null)e.size=pkNum(a.s*sc);else if(a.fs!=null)e.size=pkNum(a.fs*sc);else if(a.h!=null)e.size=pkNum(a.h*sc);
  out.push(e)});return out}
function pkRun(){const rows=pkRows(),cards=[],host=document.createElement("div");document.body.appendChild(host);
 rows.forEach(r=>{const svg=svg9(PKC.CELL,PKC.CELL,pkCard(r));host.innerHTML=svg;const el=host.firstElementChild;
  cards.push({id:r.id,name:r.name,family:lkFamily(r),title_colour:titleCol21(r),cost:r.cost==null?"":String(r.cost),timing:r.timing||"",kind:r.kind,
   mult:r.mult||"",dur:r.dur||"",ne:r.ne||null,cw:r.cw||null,v:r.v||null,ctok:r.ctok||[],rows:r.rows||null,line:r.line||"",
   elements:pkMeasure(el,r)})});
 host.remove();const pre=document.createElement("pre");pre.id="pk_out";pre.textContent=JSON.stringify({cell:PKC.CELL,scale:PKC.S,frame_units:{FR13,SLOT13,LEAF13,K13},cards});
 document.body.innerHTML="";document.body.appendChild(pre)}
/* constants of the card generator, read live */
function pkCardParams(){const pick=(n)=>{try{return eval(n)}catch(e){return undefined}};
 const names=["C7","TC20","PAPER9","INK9","NAVY13","NAVYL13","GREY13","NOWC12","PCOL12","CORPC14","PLAYC14","FOEC14","NOW11"];const consts={};names.forEach(n=>{const v=pick(n);if(v!==undefined)consts[n]=v});
 const ex={};pkRows().forEach(r=>{const f=lkFamily(r);if(!ex[f])ex[f]={example:r.id,colour:titleCol21(r)}});
 return {consts,FONT9,FR13,K13,S1_9,S2_13,SLOT13,LEAF13,family_title_example:ex,CAT10:{ATTACK:CAT10("ATTACK"),DEFEND:CAT10("DEFEND"),HEAL:CAT10("HEAL"),STATUS:CAT10("STATUS")},
  card_count:pkRows().length,picto_count:Object.keys(PIC10).length,NUMST9:pick("NUMST9"),OW10:pick("OW10")}}

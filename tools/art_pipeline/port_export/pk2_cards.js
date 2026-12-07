/* PK2 card vectors + layers. Loaded after pk_hooks.js (PK1 data-pk wrappers) and pk2_layers.js; adds the sticker12 sub-layer tags.
   Roles: shadow, die_cut, sticker_body, halftone, art_items, numbers, icons, marks, title, base. Output: window.pk2Run(ids). */
(()=>{const f=sticker12;sticker12=function(items,col){const s=f.apply(this,arguments);
 try{const n=items.filter(q=>!q.line&&!q.nocut).length;const t=document.createElement("template");t.innerHTML='<svg xmlns="http://www.w3.org/2000/svg">'+s+'</svg>';
  const kids=Array.from(t.content.firstElementChild.children);if(kids.length<1+2*n)return s;
  kids.forEach((k,i)=>{let L;if(i===0)L="shadow";else if(i<=n)L="die_cut";else if(i<=2*n)L="sticker_body";else{const fl=k.getAttribute("fill")||"",st=k.getAttribute("stroke")||"";
    L=(fl.startsWith("url(")||st.startsWith("url("))?"halftone":"art_items"}k.setAttribute("data-layer",L)});
  return kids.map(k=>pk2Ser(k).replace(/ xmlns="[^"]*"/,"")).join("")}catch(e){return s}}})();
Object.assign(PK2.KROLE,{number:"numbers",cost:"numbers",mark:"marks",picto:"icons",leaf:"icons",tokrow:"icons",word:"icons",title:"title",art:"art_items"});
PK2.roleFn=(el,root)=>{let lay=null;for(let n=el;n&&n!==root;n=n.parentElement){const l=n.getAttribute("data-layer");if(l&&!lay)lay=l;const k=n.getAttribute("data-pk");if(k&&k!=="art")return PK2.KROLE[k]||"art_items"}return lay||"art_items"};
const pk2n=x=>Math.round(x*100)/100;
function pk2Items(svg,host){const M0=svg.getScreenCTM().inverse(),out=[];
 svg.querySelectorAll("[data-pk]").forEach((g,i)=>{const k=g.getAttribute("data-pk");if(k==="art")return;const a=JSON.parse(g.getAttribute("data-a")),m=M0.multiply(g.getScreenCTM());
  out.push({kind:k,args:a,matrix:[m.a,m.b,m.c,m.d,m.e,m.f].map(v=>Math.round(v*10000)/10000),role:PK2.KROLE[k]})});return out}
function pk2One(r){PK2_DEFS_RESET();const body=pkCard(r);const html=svg9(PKC.CELL,PKC.CELL,body);
 const host=document.createElement("div");host.style.cssText="position:absolute;left:0;top:0";host.innerHTML=html;document.body.appendChild(host);const svg=host.firstElementChild;
 const full=pk2Strip(pk2Ser((()=>{const c=svg.cloneNode(true);pk2TrimDefs(c);return c})()));
 const roles=[],runs=[];pk2Leaves(svg).forEach(l=>{const ro=pk2Role(l,svg);if(!roles.includes(ro))roles.push(ro);if(runs.length&&runs[runs.length-1].role===ro)runs[runs.length-1].leaves++;else runs.push({role:ro,leaves:1})});
 const layers=roles.map(ro=>({role:ro,svg:pk2Layer(svg,ro,(q)=>q===ro),leaves:pk2Leaves(svg).filter(l=>pk2Role(l,svg)===ro).length}));
 /* die-cut path data */
 const dc=Array.from(svg.querySelectorAll('[data-layer="die_cut"]')).map(p=>({d:p.getAttribute("d"),stroke_width:+p.getAttribute("stroke-width")||0,fill:p.getAttribute("fill"),stroke:p.getAttribute("stroke"),
   matrix:(m=>[m.a,m.b,m.c,m.d,m.e,m.f].map(v=>Math.round(v*10000)/10000))(svg.getScreenCTM().inverse().multiply(p.getScreenCTM()))}));
 const items=pk2Items(svg);host.remove();
 return {id:r.id,family:lkFamily(r),svg:full,layers,z_runs:runs,items,die_cut_paths:dc,decomposed:roles.includes("die_cut")||roles.includes("zine")}}
function PK2_DEFS_RESET(){for(const k of Object.keys(DEF7))delete DEF7[k]}
function pk2Run(ids){const rows=pkRows().filter(r=>!ids||ids.includes(r.id));const out=[];
 rows.forEach(r=>{try{out.push(pk2One(r))}catch(e){out.push({id:r.id,error:String(e.stack||e)})}});
 const pre=document.createElement("pre");pre.id="pk_out";pre.textContent=JSON.stringify(out);document.body.innerHTML="";document.body.appendChild(pre)}
/* clover: the zine paper disc (torn die-cut + halftone) and the four leaf emblems are their own layers */
(()=>{const z=zine11;zine11=function(){const s=z.apply(this,arguments);return typeof s==="string"&&s?`<g data-layer="zine">${s}</g>`:s};
 const e=emblem9;emblem9=function(){const r=e.apply(this,arguments);if(r&&typeof r.svg==="string")r.svg=`<g data-layer="emblems">${r.svg}</g>`;return r}})();

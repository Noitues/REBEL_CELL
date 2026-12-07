/* PK2 wheel harness, loaded after pk_wheel.js (and pk2_layers.js) into the WV6 page. Tags the generator's own pieces (no geometry changes):
   data-wl = wedge layer key / hub / needles / drips, data-wedge = wedge index, data-pk2 = pen-layer context (arch, forecast_*, number_marks),
   data-pen = d | t on every grease-pen stroke / caption, data-fx = the SEND IT effect function that produced the group.
   pk2Seed(k) re-seeds every rng8 stream and every feTurbulence seed (calibration of the parity bands). pk2Extract(t) splits the drawn frame. */
(()=>{const f=wedgeWV2;wedgeWV2=function(V,i,G,O,L){const b={};for(const k in L)b[k]=L[k].length;const r=f.apply(this,arguments);
  for(const k in L){const p=L[k].slice(b[k]);if(p)L[k]=L[k].slice(0,b[k])+`<g data-wl="wedge_${k}" data-wedge="${i}">${p}</g>`}return r}})();
(()=>{const f=forecastMarksWV2;forecastMarksWV2=function(V,i,G,F,L,Q){const b={};for(const k in L)b[k]=L[k].length;const r=f.apply(this,arguments);
  for(const k in L){const p=L[k].slice(b[k]);if(p)L[k]=L[k].slice(0,b[k])+`<g data-pk2="forecast_${k}" data-wedge="${i}">${p}</g>`}return r}})();
(()=>{const h=hubWV;hubWV=function(){const r=h.apply(this,arguments);return {s:`<g data-wl="hub">${r.s}</g>`,p:r.p?`<g data-pk2="hub_pen">${r.p}</g>`:r.p}};
 const n=needlesWV;needlesWV=function(){const r=n.apply(this,arguments);return {s:`<g data-wl="needles">${r.s}</g>`,p:r.p?`<g data-pk2="needle_pen">${r.p}</g>`:r.p}}})();
(()=>{const d=penD,t=penT;penD=function(){return d.apply(this,arguments).replace("<path ",'<path data-pen="d" ')};penT=function(){return t.apply(this,arguments).replace("<text ",'<text data-pen="t" ')}})();
(()=>{const f=drip5;drip5=function(){const s=f.apply(this,arguments);return s?`<g data-wl="drips">${s}</g>`:s}})();
(()=>{const a=archSvg3;archSvg3=function(A,p){return `<g data-pk2="arch" data-key="${A.key}" data-wedge="${A.i}">${a.apply(this,arguments)}</g>`};
 const c=crossSvg3;crossSvg3=function(A){return `<g data-pk2="arch_cross" data-wedge="${A.i}">${c.apply(this,arguments)}</g>`};
 const n=numberMarks3;numberMarks3=function(G,V,j){return `<g data-pk2="number_marks" data-wedge="${j}">${n.apply(this,arguments)}</g>`}})();
["wind4","attackTravel4","attackHit4","hexFx4","scanFx4","tagFx4","glitch4","threat4","stampFlash4","squeegee4","gleam4","wipe4"].forEach(nm=>{const f=window[nm];
  window[nm]=function(){const s=f.apply(this,arguments);return typeof s==="string"&&s?`<g data-fx="${nm}">${s}</g>`:s}});
/* ---------- roles ---------- */
const PK2W={cache:new WeakMap()};
function pk2Cam(root){return Array.from(root.children).find(c=>c.tagName.toLowerCase()==="g")}
function pk2Classify(root){let m=PK2W.cache.get(root);if(m)return m;m=new Map();const cam=pk2Cam(root);let seenPen=false,seenNeedles=false,seenTag=false;
 const kids=Array.from(root.children);const ci=kids.indexOf(cam);
 kids.forEach((c,i)=>{const tn=c.tagName.toLowerCase();if(tn==="defs")return;if(c!==cam){m.set(c,i<ci?"backdrop":"ui");return}
  Array.from(c.children).forEach(k=>{let r;const wl=k.getAttribute("data-wl");
   if(wl){r=wl;seenTag=true;if(wl==="needles")seenNeedles=true}
   else if((k.getAttribute("filter")||"")==="url(#wvKnock)"){r="forecast_pen";seenPen=true}
   else if(!seenTag)r="wheel_base";
   else if(!seenPen&&k.tagName.toLowerCase()==="path"&&k.getAttribute("fill")==="#05060a")r="sendit_dim";
   else r=seenPen?"sendit_fx_top":(seenNeedles?"sendit_fx_under":"wheel_misc");
   m.set(k,r)})});
 PK2W.cache.set(root,m);return m}
PK2.roleFn=(el,root)=>{const m=pk2Classify(root),cam=pk2Cam(root);let k=null,wl=null,blend=false;
 for(let n=el;n&&n!==root;n=n.parentElement){if(!wl&&n.getAttribute("data-wl"))wl=n.getAttribute("data-wl");if(/mix-blend-mode:\s*screen/.test(n.getAttribute("style")||""))blend=true;
  if(n.parentElement===root||n.parentElement===cam){k=n;break}}
 let r=(k&&m.get(k))||"ui";if(wl==="drips"&&k&&(k.getAttribute("clip-path")||"")==="url(#wv5hub)")wl="drips_hub_clip";if(wl&&!r.startsWith("sendit"))r=wl;if(blend&&r.startsWith("sendit_fx"))r+="_add";return r};
/* ---------- extraction ---------- */
const pk2R=(x,n)=>{const k=Math.pow(10,n==null?2:n);return Math.round(x*k)/k};
function pk2Eff(el,root){let o=1;for(let n=el;n&&n!==root.parentElement;n=n.parentElement){const v=n.getAttribute&&n.getAttribute("opacity");if(v!=null&&v!=="")o*=parseFloat(v)}return o}
function pk2Wedge(el){for(let n=el;n;n=n.parentElement){const w=n.getAttribute&&n.getAttribute("data-wedge");if(w!=null)return +w}return null}
function pk2Ctx(el,root){for(let n=el;n&&n!==root;n=n.parentElement){const c=n.getAttribute("data-pk2");if(c)return c}return null}
function pk2Pts(el,M){const out=[];const d=el.getAttribute("d")||"";const subs=d.split(/(?=M)/).filter(s=>s.trim());
 subs.forEach(sd=>{const p=document.createElementNS("http://www.w3.org/2000/svg","path");p.setAttribute("d",sd);el.ownerSVGElement.appendChild(p);
  try{const L=p.getTotalLength(),n=Math.min(400,Math.max(2,Math.ceil(L/3)));const pts=[];for(let i=0;i<=n;i++){const q=p.getPointAtLength(L*i/n);pts.push([pk2R(M.a*q.x+M.c*q.y+M.e,1),pk2R(M.b*q.x+M.d*q.y+M.f,1)])}out.push(pts)}catch(e){}p.remove()});return out}
function pk2Pen(svg){const rootI=svg.getScreenCTM().inverse();const strokes=[];
 svg.querySelectorAll("[data-pen]").forEach(el=>{const m=rootI.multiply(el.getScreenCTM()),M={a:m.a,b:m.b,c:m.c,d:m.d,e:m.e,f:m.f};const ctx=pk2Ctx(el,svg);
  const role=PK2.roleFn(el,svg);const base={context:ctx||role,layer:role,wedge:pk2Wedge(el),opacity:pk2R(pk2Eff(el,svg),3)};
  if(el.getAttribute("data-pen")==="d")strokes.push(Object.assign({kind:"polyline"},base,{d_local:el.getAttribute("d"),subpaths:pk2Pts(el,M),width:+el.getAttribute("stroke-width"),colour:el.getAttribute("stroke"),
    dash:el.getAttribute("stroke-dasharray")||null,cap:el.getAttribute("stroke-linecap"),join:el.getAttribute("stroke-linejoin"),matrix:[M.a,M.b,M.c,M.d,M.e,M.f].map(v=>pk2R(v,4))}));
  else{const rot=Math.atan2(M.b,M.a)*180/Math.PI;strokes.push(Object.assign({kind:"caption"},base,{text:el.textContent,x_local:+el.getAttribute("x"),y_local:+el.getAttribute("y"),
    x:pk2R(M.a*(+el.getAttribute("x"))+M.c*(+el.getAttribute("y"))+M.e,1),y:pk2R(M.b*(+el.getAttribute("x"))+M.d*(+el.getAttribute("y"))+M.f,1),anchor:el.getAttribute("text-anchor"),font_family:el.getAttribute("font-family"),
    font_size:+el.getAttribute("font-size"),rotation_deg:pk2R(rot,2),scale:pk2R(Math.hypot(M.a,M.b),4),fill:el.getAttribute("fill"),outline_colour:el.getAttribute("stroke"),outline_width:+el.getAttribute("stroke-width"),
    paint_order:el.getAttribute("paint-order"),matrix:[M.a,M.b,M.c,M.d,M.e,M.f].map(v=>pk2R(v,4))}))}});
 const fdef=id=>{const f=svg.querySelector("#"+id);return f?pk2Ser(f):null};
 return {strokes,filters:{wvWax:fdef("wvWax"),wvKnock:fdef("wvKnock")},
   note:"grease pen = polyline / caption in 1920x1080 frame px (camera transform already applied); every stroke is drawn through the wvKnock (dark outline) + wvWax (wobble 3.2 px, waxy breakup) filters, which the lab replaces with its pen shader. opacity = product of the ancestor opacity attributes."}}
function pk2Lighting(svg,angles){const rootI=svg.getScreenCTM().inverse();const G=G3;const wedgeAt=(x,y)=>{const a=Math.atan2(y-G.cy,x-G.cx)*180/Math.PI;let best=null,bd=1e9;angles.forEach((aa,i)=>{let d=Math.abs(((a-aa)%360+540)%360-180);if(d<bd){bd=d;best=i}});return bd<20?best:null};
 const bb=el=>{const m=rootI.multiply(el.getScreenCTM()),b=el.getBBox();const P=[[b.x,b.y],[b.x+b.width,b.y],[b.x,b.y+b.height],[b.x+b.width,b.y+b.height]].map(([x,y])=>[m.a*x+m.c*y+m.e,m.b*x+m.d*y+m.f]);
  const xs=P.map(p=>p[0]),ys=P.map(p=>p[1]);return [Math.min(...xs),Math.min(...ys),Math.max(...xs),Math.max(...ys)]};
 const blurOf=el=>{for(let n=el;n&&n!==svg;n=n.parentElement){const f=n.getAttribute&&n.getAttribute("filter");if(f){const id=f.replace(/url\(#|\)/g,"");const fe=svg.querySelector("#"+id+" feGaussianBlur");if(fe)return {filter:id,std:+fe.getAttribute("stdDeviation")}}}return null};
 const fxOf=el=>{let r=null;for(let n=el;n&&n!==svg;n=n.parentElement){const f=n.getAttribute&&n.getAttribute("data-fx");if(f)r=f}return r};
 const dim=new Array(12).fill(0),els=[];
 pk2Leaves(svg).forEach(el=>{const role=PK2.roleFn(el,svg);
  if(role==="sendit_dim"){const b=bb(el),w=wedgeAt((b[0]+b[2])/2,(b[1]+b[3])/2);if(w!=null)dim[w]=pk2R(pk2Eff(el,svg),3);return}
  if(!role.startsWith("sendit_fx"))return;const tn=el.tagName.toLowerCase(),b=bb(el),bl=blurOf(el);
  const e={role,fx:fxOf(el),shape:tn,fill:el.getAttribute("fill"),stroke:el.getAttribute("stroke"),stroke_width:el.getAttribute("stroke-width")?+el.getAttribute("stroke-width"):null,
   alpha:pk2R(pk2Eff(el,svg)*(el.getAttribute("fill-opacity")?+el.getAttribute("fill-opacity"):1),3),stroke_alpha:el.getAttribute("stroke-opacity")?+el.getAttribute("stroke-opacity"):null,blend:role.endsWith("_add")?"screen":"normal",
   blur_std:bl?bl.std:null,blur_filter:bl?bl.filter:null,bbox:b.map(v=>pk2R(v,1)),centre:[pk2R((b[0]+b[2])/2,1),pk2R((b[1]+b[3])/2,1)],wedge:wedgeAt((b[0]+b[2])/2,(b[1]+b[3])/2)};
  if(tn==="circle"){const m=rootI.multiply(el.getScreenCTM());e.circle={cx:pk2R(+el.getAttribute("cx"),1),cy:pk2R(+el.getAttribute("cy"),1),r:pk2R(+el.getAttribute("r")*Math.hypot(m.a,m.b),1)}}
  if(tn==="path")e.d_len=(el.getAttribute("d")||"").length;els.push(e)});
 const tag=(e)=>{if(e.circle&&e.fill==="none")return e.fx==="threat4"?"scan_ring":"flash_ring";if(e.circle&&e.blur_std)return "glow";if(e.blur_std)return "glow";if(e.shape==="path"&&e.stroke&&e.fill==="none"&&(e.stroke==="#fff"||e.stroke==="#ffffff"||e.stroke==="#eaf6ff"))return "white_outline";
  if(e.shape==="path"&&e.fill&&e.fill!=="none"&&e.stroke==null)return "overlay";return "other"};
 els.forEach(e=>e.kind=tag(e));
 const pick=k=>els.filter(e=>e.kind===k);
 return {params:{F4:JSON.parse(JSON.stringify(F4)),dim_rule:"frame3: (threat?.68:.52)*dimK on the wedges the active beat does not involve",CORP_FX},
  dim_alpha_per_wedge:dim,
  glows:pick("glow").map(e=>({fx:e.fx,colour:(e.fill&&e.fill!=="none")?e.fill:e.stroke,radius_basis:e.circle?"circle r":"bbox half-extent",radius_px:e.circle?e.circle.r:pk2R(Math.max(e.bbox[2]-e.bbox[0],e.bbox[3]-e.bbox[1])/2,1),blur_std:e.blur_std,intensity:e.alpha,blend:e.blend,centre:e.centre,wedge:e.wedge})),
  flash_rings:pick("flash_ring").map(e=>({fx:e.fx,radius_px:e.circle.r,colour:e.stroke,stroke_width:e.stroke_width,alpha:e.alpha,centre:[e.circle.cx,e.circle.cy],wedge:e.wedge})),
  scan_rings:pick("scan_ring").map(e=>({fx:e.fx,cx:e.circle.cx,cy:e.circle.cy,radius_px:e.circle.r,colour:e.stroke,stroke_width:e.stroke_width,alpha:e.alpha,wedge_clip:e.wedge})),
  white_outlines:pick("white_outline").map(e=>({fx:e.fx,colour:e.stroke,width_px:e.stroke_width,alpha:e.alpha,wedge:e.wedge})),
  overlays:pick("overlay").map(e=>({fx:e.fx,colour:e.fill,alpha:e.alpha,wedge:e.wedge,blend:e.blend})),
  elements:els}}
function pk2Extract(t){const svg=document.body.querySelector("svg");PK2W.cache=new WeakMap();const st=pkState(t),angles=st.wedges.map(w=>w.angle_deg);
 const roles=[],runs=[];pk2Leaves(svg).forEach(l=>{const r=PK2.roleFn(l,svg);if(!roles.includes(r))roles.push(r);if(runs.length&&runs[runs.length-1].role===r)runs[runs.length-1].leaves++;else runs.push({role:r,leaves:1})});
 const lv=pk2Leaves(svg);const layers=roles.map(r=>({role:r,leaves:lv.filter(l=>PK2.roleFn(l,svg)===r).length,svg:pk2Layer(svg,r,q=>q===r)}));
 const wedgeLayers=[];["wedge_paper","wedge_paint","wedge_ink","wedge_st"].forEach(r=>{for(let i=0;i<12;i++){const n=lv.filter(l=>PK2.roleFn(l,svg)===r&&pk2Wedge(l)===i).length;
   if(n)wedgeLayers.push({role:r,wedge:i,leaves:n,svg:pk2Layer(svg,r,(q,l)=>q===r&&pk2Wedge(l)===i)})}});
 const full=pk2Strip(pk2Ser((()=>{const c=svg.cloneNode(true);pk2TrimDefs(c);return c})()));
 return {t,roles,z_runs:runs,layers,wedge_layers:wedgeLayers,full,pen:pk2Pen(svg),lighting:pk2Lighting(svg,angles)}}

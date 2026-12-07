/* PK2 shared DOM helpers: split a rendered SVG into role layers (leaf removal), trim defs, serialise as standalone XML.
   A role is read from data-layer / data-wl (nearest ancestor) first, then data-pk (KROLE), else "base". */
const PK2={SKIP:new Set(["defs","clipPath","mask","pattern","filter","linearGradient","radialGradient","symbol","marker","style","title","desc","metadata"]),
 LEAF:new Set(["path","rect","circle","ellipse","line","polyline","polygon","text","image","use"]),KROLE:{},roleFn:null};
function pk2Leaves(root){const out=[];(function w(n){for(const c of n.children){const tn=c.tagName.toLowerCase();if(PK2.SKIP.has(tn))continue;if(PK2.LEAF.has(tn)){out.push(c);continue}w(c)}})(root);return out}
function pk2Role(el,root){return PK2.roleFn(el,root)}
const pk2Ser=n=>new XMLSerializer().serializeToString(n);
function pk2Strip(s){return s.replace(/ data-(?:pk|a|layer|wl|wedge|pk2|key|side|fx|pen|i)="[^"]*"/g,"")}
/* drop defs nothing references (transitively) */
function pk2TrimDefs(svg){const defs=svg.querySelector("defs");if(!defs)return;const kids=Array.from(defs.children);
 const body=()=>{const c=svg.cloneNode(true);const d=c.querySelector("defs");if(d)d.remove();return pk2Ser(c)};
 const refs=s=>{const r=new Set();let m;const re=/url\(\s*['"]?#([^)'"\s]+)/g;while((m=re.exec(s)))r.add(m[1]);const re2=/href="#([^"]+)"/g;while((m=re2.exec(s)))r.add(m[1]);return r};
 const byId=new Map();kids.forEach(k=>{const id=k.getAttribute("id");if(id)byId.set(id,k)});
 let need=refs(body());const keep=new Set();let ch=true;
 while(ch){ch=false;for(const id of Array.from(need)){if(keep.has(id)||!byId.has(id))continue;keep.add(id);ch=true;refs(pk2Ser(byId.get(id))).forEach(x=>need.add(x))}}
 kids.forEach(k=>{const id=k.getAttribute("id");if(id&&!keep.has(id))k.remove()})}
/* one layer: clone, delete the leaves whose role differs, trim */
function pk2Layer(svg,role,pred){const c=svg.cloneNode(true);const rt=c;
 pk2Leaves(rt).forEach(l=>{if(!pred(pk2Role(l,rt),l))l.remove()});pk2TrimDefs(c);return pk2Strip(pk2Ser(c))}

/* reseed (parity band calibration): every rng8 stream and every feTurbulence seed shifts with PK2S; 0 = the reference look */
let PK2S=0;const PK2DONE=new Set();
(()=>{const r=rng8;rng8=function(key){return r(PK2S?"s"+PK2S+"|"+key:key)};
 const d0=defsOut7;defsOut7=function(){if(PK2S)for(const k of Object.keys(DEF7)){const o=DEF7[k];if(PK2DONE.has(o)||o.indexOf("<feTurbulence")<0)continue;
   const n=o.replace(/(<feTurbulence[^>]*seed=")(\d+)/g,(m,a,s)=>a+(+s+37*PK2S));PK2DONE.add(n);DEF7[k]=n}return d0()}})();
function pk2Seed(k){PK2S=k;return k}

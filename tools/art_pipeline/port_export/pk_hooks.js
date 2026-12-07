/* PK1 instrumentation: wraps the generator's drawing functions so every pictogram / number / mark / title / token row / art
   is emitted inside <g data-pk=KIND data-a=JSON>. The wrapper adds no transform, so the group's CTM is the parent frame the
   call arguments refer to. Loaded after fw22_lib.js, never in the page that renders the reference PNGs. */
const PKH={cur:null};
const pkEsc=s=>s.replace(/&/g,"&amp;").replace(/"/g,"&quot;").replace(/</g,"&lt;");
function pkWrap(fname,kind,fmt){const f=window[fname];if(typeof f!=="function")throw new Error("pk: no function "+fname);
 window[fname]=function(){const s=f.apply(this,arguments);if(typeof s!=="string"||!s)return s;
  let a;try{a=fmt.apply(null,arguments)}catch(e){a={err:String(e)}}
  return `<g data-pk="${kind}" data-a="${pkEsc(JSON.stringify(a))}">${s}</g>`}}
pkWrap("picto9","picto",(n,x,y,s)=>({key:n,x,y,s}));
pkWrap("mini13","leaf",(t,x,y,s)=>({key:t,x,y,s}));
pkWrap("mark14","mark",(k,x,y,s)=>({key:k,x,y,s:s==null?1:s}));
pkWrap("num9","number",(v,x,y,w,h,st,col)=>({value:String(v),x,y,w,h,style:st,col:col||null}));
pkWrap("grease13","cost",(n,x,y,s)=>({value:String(n),x,y,s}));
pkWrap("word14","word",(t,x,y,fs)=>({text:t,x,y,fs}));
pkWrap("toks13","tokrow",(T,x,y,s)=>({tokens:T,x,y,s}));
pkWrap("ico14","art",r=>({id:r.id,x:0,y:0}));
pkWrap("cw14","art",r=>({id:r.id,x:0,y:0}));
pkWrap("uniq14","art",r=>({id:r.id,x:0,y:0}));
pkWrap("power14","art",r=>({id:r.id,x:0,y:0}));
pkWrap("card13","art",(r)=>({id:r.id,x:0,y:0}));
(()=>{const t=tag11;tag11=function(name,fs,col,rot,o){const eff=TITLE20.cur?TITLE20.cur():col;const s=t.apply(this,arguments);
 return `<g data-pk="title" data-a="${pkEsc(JSON.stringify({text:name,fs,col:eff||null,rot,x:0,y:0}))}">${s}</g>`}})();
(()=>{const f=any14;any14=function(r,x,y,sc,o){PKH.cur=r.id;return f.apply(this,arguments)}})();

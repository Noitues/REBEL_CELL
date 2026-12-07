/* PK2 icon page body (wheel page: fw libs + wv libs). Standalone svgs, viewBox -64..64, draw size 100 (k = 1). */
function pk2Icons(){const out=[];
 const wrap=inner=>{const t=document.createElement("template");t.innerHTML=`<svg xmlns="http://www.w3.org/2000/svg" viewBox="-64 -64 128 128" width="128" height="128">${defsOut7()}${inner}</svg>`;
  const svg=t.content.firstElementChild;pk2TrimDefs(svg);return pk2Ser(svg)};
 const add=(name,group,inner,meta)=>out.push(Object.assign({name,group,svg:wrap(inner)},meta||{}));
 Object.keys(PIC10).sort().forEach(k=>add("picto_"+k,"picto",picto9(k,0,0,100),{key:k,nm:PIC10[k].nm,cat:PIC10[k].c,option:PIC10[k].t||null,note:"card pictogram, white fill + ink outline as on the cards"}));
 ["ATTACK","DEFEND","HEAL","STATUS"].forEach(t=>{
  add(`wedge_${t}_ink`,"wedge_icon",catWV(t,0,0,100,WV.ink,WV.ink,true),{use:"our wedge: the big stencil icon (ink fill, no outline); jammed = #3a3a44"});
  add(`wedge_${t}_type`,"wedge_icon",catWV(t,0,0,100,WCAT[t],"#000",true),{use:"corp wedge: flat type colour "+WCAT[t]+" (jammed #34414c), offset black shadow (+3,+3, 70 %)"});
  add(`wedge_${t}_outlined`,"wedge_icon",catWV(t,0,0,100,WCAT[t],WV.ink,false),{use:"forecast help marks / sticker icons: type colour with the ink outline"});
  add(`wedge_${t}_white`,"wedge_icon",catWV(t,0,0,100,"#ffffff",WV.ink,false),{use:"raw card icon, white + ink outline"})});
 ["VIRUS","JAM","MARK","HASBLOCK","IMMUNE"].forEach(g=>{
  add(`tag_${g}_white`,"tag_glyph",glyphWV(g,0,0,100,"#ffffff",WV.ink,{}),{use:"harmful status on our slap sticker (white, ink outline)"});
  add(`tag_${g}_corp_cyan`,"tag_glyph",glyphWV(g,0,0,100,WV.corp,"#000",{noOut:true}),{use:"corp print label, helpful (cyan "+WV.corp+")"});
  add(`tag_${g}_corp_red`,"tag_glyph",glyphWV(g,0,0,100,"#ff8091","#000",{noOut:true}),{use:"corp print label, harmful (#ff8091)"});
  add(`tag_${g}_cyan_outlined`,"tag_glyph",glyphWV(g,0,0,100,WV.corp,WV.ink,{}),{use:"our sticker, helpful (cyan, ink outline)"});
  add(`tag_${g}_hot`,"tag_glyph",glyphWV(g,0,0,100,"#ff2a4a",WV.ink,{}),{use:"MARK crosshair snap on a hit, hot red"});
  add(`tag_${g}_ink`,"tag_glyph",glyphWV(g,0,0,100,WV.ink,"#fff",{noOut:true}),{use:"sprayed status dab: ink glyph"})});
 const pre=document.createElement("pre");pre.id="pk_out";pre.textContent=JSON.stringify(out);return pre.outerHTML}

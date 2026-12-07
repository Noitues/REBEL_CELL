/* PK1 wheel harness, loaded after wv6.js into the WV6 page. Everything is read from the live objects of the wheel generator
   (T3 F4 F5 F6 G3 RA SA ...) or computed with its own functions (boardAt3, wheelWV3, ramp / eo / eio / env / backO). Nothing is typed in. */
const pkR=(x,n)=>{const k=Math.pow(10,n==null?4:n);return Math.round(x*k)/k};
function pkBoot(){wv6Mode("wv6");if(!TL3)TL3=buildTurn3();return TL3}
function pkInfo(){const TL=pkBoot(),sp=TL.spin;
  const act=(f)=>TL.steps.find(f);
  const cA=act(s=>s.kind==="act"&&s.o==="C"&&s.t==="ATTACK"&&s.e.fx.some(f=>f.d!=null&&f.j!==s.i&&TL.R.W0[f.j]&&TL.R.W0[f.j].o==="P"));
  const pA=act(s=>s.kind==="act"&&s.o==="P"&&s.t==="ATTACK"&&s.e.fx.some(f=>f.d!=null&&f.j!==s.i));
  return {total:TL.total,spin:{t0:sp.t0,tr:sp.tr,tb:sp.tb,tc:sp.tc,tf:sp.tf,t1:sp.t1,end:sp.end,k:sp.k,rot0:sp.rot0},
   stills:{idle:0,idle_clean:0,mid_sendit_corp_attack:cA?pkR(cA.c+.06):null,mid_sendit_ours_attack:pA?pkR(pA.c+.12):null,spin_end:pkR(sp.t1+.15)},
   CORP_FX,DRIP_MODE,WET5_ON,POINT5_ON,BUFF_ARROW5,THREAT_CIRCLE3}}
/* geometry helpers shared with the mask maker */
function pkNeedleLabel(q,corp,acts){const a=-90+q*30,g=geoWV(G3),[x,y]=g.P(G3.R1+36,a),side=Math.cos(a*Math.PI/180)>=0?1:-1,top=q===0;
  return top?[x+80,y-40]:[x+side*58,y+36]}
function pkState(t){const TL=pkBoot(),V0=boardAt3(TL,t);const V=Number.isInteger(V0.rot)?V0:Object.assign(FW.clone(V0),{rot:FW.mod(Math.round(V0.rot))});
  const g=geoWV(G3),Wr=wheelWV3(V,G3),W0=TL.R.W0;const wedges=[],tags=[],buffs=[];
  V.w.forEach((w,i)=>{const I=FW.info(V,i),a=angWV(i,V.rot),q=FW.mod(i+V.rot),nd=FW.NEEDLES.includes(q);
    const cs=chipsWV2(w);const spot=Wr.Q[i].spot;
    cs.forEach((c,m)=>tags.push({wedge:i,kind:"status",key:c[0],count:c[1],immune:!!c[2],x:pkR(spot[m][0],1),y:pkR(spot[m][1],1)}));
    const bs=w.b||[];bs.forEach((b,m)=>{const [x,y]=g.P(G3.R1+19,a+(m-(bs.length-1)/2)*9.6);const sig=b.endsWith("*");
      buffs.push({wedge:i,buff:sig?b.slice(0,-1):b,signature:sig,x:pkR(x,1),y:pkR(y,1)})});
    wedges.push({index:i,angle_deg:pkR(a,2),slot:q,side:w.o==="P"?"ours":"corp",owner_code:w.o,type:w.t,hp:w.hp,block:w.blk||0,statuses:Object.assign({},w.st),
      immune:Object.assign({},w.res||{}),buffs:(w.b||[]).slice(),jammed:!I.acts||!!w.fl,acts:I.acts,value:I.val,under_needle:nd,
      threat:w.o==="C"&&nd&&I.acts>0,owner_changed_since_turn_start:W0[i].o!==w.o,hp_zero:w.hp===0,
      radii:{inner:G3.R0,outer:G3.R1},half_angle_paint_deg:F6.paintHalf,half_angle_diecut_deg:F6.paperHalf})});
  const needles=FW.NEEDLES.map(q=>{const i=V.w.findIndex((w,k)=>FW.mod(k+V.rot)===q);const w=V.w[i],I=FW.info(V,i);const lab=pkNeedleLabel(q);
    return {slot:q,angle_deg:-90+q*30,wedge:i,threat:w.o==="C"&&I.acts>0,label:w.o==="P"?"x2":(I.acts?"THREAT":"JAMMED"),label_xy:[pkR(lab[0],1),pkR(lab[1],1)]}});
  const drips=(Wr.D||[]).map(d=>({wedge:d.i,root_xy:d.s.map(v=>pkR(v,2)),stop_xy:d.e.map(v=>pkR(v,2)),width:pkR(d.w,2),colour:d.h,length:pkR(d.L,2),
    pool:d.pl?{x:pkR(d.pl.x,2),y:pkR(d.pl.y,2),tangent_deg:pkR(d.pl.tang,1),size_k:pkR(d.pl.sz,3)}:null}));
  const active=TL.steps.filter(s=>t>=s.t0&&t<=(s.t1||s.end)+T3.persist).map(s=>({kind:s.kind,wedge:s.i==null?null:s.i,t0:pkR(s.t0,3),contact:s.c==null?null:pkR(s.c,3),t1:pkR(s.t1||s.end,3)}));
  let ck=0;for(const cm of TL.cam){const e=eio(env(t,cm.t0,cm.t1||cm.t0+1,.2,.25));if(e>ck)ck=e}
  const sp=TL.spin;
  return {anim_time_s:t,turn:V.turn,rot:V.rot,board_source:V0===undefined?null:(sp&&t>=sp.tb?"after the spin (new board)":"turn board"),
   ours_owned:FW.owned(V,"P"),corp_owned:FW.owned(V,"C"),wedges,needles,status_tags:tags,buff_tags:buffs,drips,active_steps:active,
   camera_push_k:pkR(ck,4),camera_scale:pkR(1+T3.push*ck,4),
   spin:{t0:sp.t0,end:sp.end,wedges_turned:sp.k,phase:t<sp.t0?"before":t<sp.tr?"turning":t<sp.end?"after":"done"},
   geometry:{cx:G3.cx,cy:G3.cy,R0:G3.R0,R1:G3.R1,hubR:G3.hubR,RA}}}
/* ---------- tween tracks at 1/60 s ---------- */
function pkMotion(){const TL=pkBoot(),FPS=60,steps=[];const ticks=(a,b)=>{const n0=Math.ceil(a*FPS-1e-9),n1=Math.floor(b*FPS+1e-9);return [n0,n1]};
  const track=(name,a,b,fn,meta)=>{const [n0,n1]=ticks(a,b);if(n1<n0)return null;const o={name,window_s:[pkR(a,3),pkR(b,3)],tick_start:n0,tick_end:n1,fields:null,values:[]};
    for(let n=n0;n<=n1;n++){const v=fn(n/FPS);o.values.push(v)}o.fields=Object.keys(o.values[0]);o.values=o.values.map(v=>o.fields.map(k=>pkR(v[k])));
    return Object.assign(o,meta||{})};
  for(const st of TL.steps){const rec={kind:st.kind,wedge:st.i==null?null:st.i,type:st.t||null,side:st.o||null,second_play:st.sc!=null&&st.sc<1,
      t0:pkR(st.t0,4),contact:st.c==null?null:pkR(st.c,4),number_change:st.ch==null?null:pkR(st.ch,4),t1:pkR(st.t1||st.end,4),tracks:[]};
    if(st.kind==="act"||st.kind==="skip"){const ours=st.o==="P",sc=st.sc,tw=st.t0+T3.wind*sc,c=st.c,ch=st.ch,e1=st.t1,ty=st.t;
      rec.tw=pkR(tw,4);const T=rec.tracks;
      T.push(track("windup",st.t0,c+.05,t=>{const u=ramp(t,st.t0,tw+.06);return ours?{u,alpha:.7*Math.sin(Math.PI*u),radius:14+18*u}:{u,alpha:1-u,radius:6+20*u}},{note:ours?"ours: spray puff at the inner edge, alpha .7 sin(pi u), r 14+18u":"corp: thin ring, r 6+20u, alpha 1-u"}));
      if(st.kind==="act"&&(ty==="ATTACK"||ty==="STATUS"))T.push(track("travel",tw,c+.04,t=>({p:eio(ramp(t,tw,c))}),{note:"head fraction along the forecast arch (ease in-out cubic)"}));
      if(st.kind==="act"&&ty==="ATTACK"){
        T.push(track("hit_flash",c,c+F4.flash,t=>{const u=t-c,fl=1-u/F4.flash;return {alpha:fl,radius:26+70*u/F4.flash}},{note:"corp contact flash (additive); ours uses the splat track",applies:ours?"none":"corp attack"}));
        if(!ours)T.push(track("chromatic_shake",c,c+F4.shake,t=>{const u=t-c,sh=1-u/F4.shake,j=Math.sin(u*150)*7*sh;return {red_dx:j,red_dy:-j*.3,cyan_dx:-j,cyan_dy:j*.3,fill_alpha:.16*sh,stroke_alpha:.9*sh}},{note:"only when the target is our wedge; sector +-15 deg, R0..R1, red / cyan offset outlines",px_amplitude:7,angular_hz_rad:150}));
        T.push(track("sparks",c,c+F4.spark,t=>({progress:eo(ramp(t,c,c+F4.spark)),fade:1-ramp(t,c,c+F4.spark)}),{note:"12 sparks, position = eo(progress)*v*.55 + gravity 70 px*progress^2"}));
        if(ours)T.push(track("splat",c,e1+T3.persist,t=>({scale:.4+.6*eo((t-c)/.06),alpha:1-ramp(t,e1+.2,e1+T3.persist),drip_len_px:46*eo(ramp(t,c+.04,c+.5))}),{note:"ours ATTACK splat on the target: scale .4..1 over .06 s, fade from e1+.2 to e1+persist"}))}
      if(st.kind==="act"&&ty==="DEFEND")T.push(track("block_sticker",c,c+.55,t=>({scale:1.4-.4*backO(ramp(t,c,c+.1)),alpha:1-ramp(t,c+.3,c+.55)}),{note:"ours: block sticker slaps on (back-out ease), fades c+.3..c+.55"}));
      if(st.kind==="act"&&ty==="HEAL")T.push(track("heal_sticker",c,e1+.5,t=>({scale:1.45-.45*backO(ramp(t,c,c+.1)),alpha:1-ramp(t,e1+.1,e1+.5)}),{note:"ours: patch sticker slaps on, fades e1+.1..e1+.5"}));
      if(st.kind==="act")T.push(track("number_change",ch,ch+.22,t=>{const u=ramp(t,ch,ch+.22);return {u,alpha:.85*(1-u),radius:18+22*u}},{note:"ours: mist puff on the new number; corp: white wipe line over u<.5"}));
      rec.tracks=T.filter(Boolean)}
    else if(st.kind==="spin"){const sp=st;
      rec.tracks.push(track("wheel_rotation_slots",sp.t0,sp.tb,t=>({rot:boardAt3(TL,t).rot}),{note:"ratchet: one 30 degree slot per T3.step (.2 s), back-out ease overshoot (backO .8)"}));
      rec.tracks.push(track("fresh_drips_grow",sp.tr+F5.growLag,sp.tr+F5.growLag+F5.grow+.05,t=>({grow_k:eo(ramp(t,sp.tr+F5.growLag,sp.tr+F5.growLag+F5.grow))}),{note:"new drips grow from the root down to the stop line"}));
      rec.tracks.push(track("streak_fade",sp.tr,sp.tr+F5.fade+.05,t=>({alpha:1-ramp(t,sp.tr,sp.tr+F5.fade)}),{note:"wet-paint streaks fade after the stop (F5.fade)"}));
      rec.tracks=rec.tracks.filter(Boolean)}
    steps.push(rec)}
  const cams=TL.cam.map(cm=>{const t0=cm.t0,t1=cm.t1||cm.t0+1,a=t0-.01,b=t1+.3;const g=geoWV(G3);
    return track("camera_push_in",a,b,t=>{const e=eio(env(t,t0,t1,.2,.25));return {k:e,scale:1+T3.push*e}},{wedge:cm.i,focus_radius:250,focus_xy:g.P(250,angWV(cm.i,TL.R.V.rot)).map(v=>pkR(v,1)),note:"scale about the focus point toward the wedge; the camera of two overlapping events is the larger k",env:{in_s:.2,out_s:.25}})});
  return {fps:FPS,total_s:TL.total,mode:{CORP_FX,DRIP_MODE},steps,camera:cams.filter(Boolean),caps:TL.caps}}
/* ---------- parameters read from the live objects ---------- */
function pkParams(){wv6Mode("wv6");const o=x=>JSON.parse(JSON.stringify(x));
  return {T3:o(T3),F4:o(F4),F5:o(F5),F6:o(F6),FLING5:o(FLING5),G3:o(G3),RA:o(RA),SA:o(SA),WV:o(WV),WCAT:o(WCAT),WHUE:o(WHUE),CAPC:o(CAPC),BUFFC:o(BUFFC),BUFFT:o(BUFFT),
   fonts:{pen:FPEN,stencil:FSTEN,mono:FMONO,ui:FUI},CORP_FX,DRIP_MODE,TSHORT:o(TSHORT),NEEDLES:FW.NEEDLES.slice()}}

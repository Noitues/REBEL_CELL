/* Made by make_net.js from four_wedge.html of 1b797efda, the block between ENGINE-BEGIN and ENGINE-END word for word but for the hooks of fw_rules.js and fw_bosses.js, which are in it too. Do not edit. */
/*ENGINE-BEGIN*/
/* Four-wedge fight engine (v28, the corp changes a wedge of yours: the NULL wedge and a forced HEAL 2026-12-10, v27 the five street-end racks, v26 HQ boss AUTOCLAVE and bench assists 2026-12-10, v25 the guided first fight, six elites, the coverage lines of 2026-12-09, twelve families, status phases 1 and 2, talents and implants, the 14 uniques 2026-12-08): pure state in, state out; no DOM. tools/proto_web/four_wedge_check.js loads this block. */
const FW=(function(){
const N=12,NEEDLES=[0,4,8];
const mod=(a,n)=>(((a%(n||N))+(n||N))%(n||N));
const CFG={energy:3,hand:5,pHp:8,flipHp:4,amp:1,markBonus:2,stMax:9,enrMax:3,enrLift:8,fortify:3,followMax:6,blastMax:3,spike:2,bulkhead:1,
  /* operative integrity, two modes to compare: "core" = one of your wedges IS the operative (its health carries over, it cannot be healed);
     "block" = each wedge the corp takes costs 1, the first intBlock per fight are free */
  integrity:16,intHp:5,intBlock:2,
  /* bench assists (v26): GUNNER damage, SAPPER charge damage, HACKER JAM, FIXER block */
  asGun:4,asCharge:6,asJam:2,asBlock:4,
  /* rewards: chance of each rarity per card, in percent */
  rar:{C:60,U:37,R:3},
  /* OVERDRAW: the wedge pays this much of its own health (never below 1), its action gains the same */
  overdraw:2,execHp:3,triage:3,
  /* single-card numbers: PAINT's mark, BOOTSTRAP's draw, OVERDRIVE's and BATTERY's energy, HAYWIRE's count (and under a needle) */
  paint:2,bootstrap:2,overdrive:2,battery:1,haywire:1,haywireNeedle:2,
  /* FIRESTORM damage; jam from BLACKOUT and from a COUNTERMEASURE guard; bonus damage of SHORT CIRCUIT and FEEDBACK; DEADLINE's late bonus; AMPLIFIER's extra status;
     SPOILS energy per take; LIFELINE shields; extra actions under a needle with FOCUS; FOLLOW-UP repeats (with MOMENTUM); HOT: action k after the first is +(k + hot);
     PROBE cards drawn; CASCADE's +value; STERILE's strip; the corp's turn-1 jam (and under a needle) */
  firestorm:1,blackout:1,counter:1,shortCircuit:1,feedback:1,deadline:1,amplifier:1,spoils:1,lifeline:1,focus:2,follow:1,momentum:2,hot:1,probe:1,cascade:1,sterile:1,bootJam:1,bootJamNeedle:2,
  /* phase 1: what EXPOSED adds to every damage; what WEAKENED takes off an action; EXPLOIT's bonus per different status on the target; SIDE EFFECT's damage per status you apply */
  exposed:1,weakened:1,exploit:1,sideEffect:1,
  /* v21, the uniques. DEAD HAND's damage; DEAD AIR's; TARGETING SUITE's; what DEAD HAND / TARGETING SUITE cost when played; FIRST STRIKE: energy now, energy less per turn; MASTER KEY's cost: health of a taken wedge, for how many turns;
     WILDFIRE: wedges an action must hit, +corp health (cost); health your wedges start lower with (ECHO CHAMBER, FIRST STRIKE); UNBROKEN LINE's cost heal; enrage earlier (DOUBLE TAP); CROSSFIRE NEXUS's cost; SPREADING BRAND: mark spread, WEAKENED on turn 1; TWIN SOUL: hand smaller */
  deadHand:3,deadAir:2,suite:2,uqPay:2,firstStrike:6,firstStrikeCut:1,fragileHp:2,fragileTurns:2,wildfire:3,corpHp:1,echoHp:2,strikeHp:1,harden:1,doubleTapEnr:1,nexusCost:1,brand:1,brandWeak:1,twinHand:1,
  /* phase 2: the THORNS a DEFEND holding the THORNS card gives each ally it guards, per action */
  thorns:1};
/* phase 0 vocabulary (tag + status sheet, CORE rows). STATUSES: every status a wedge can hold, one store, cap CFG.stMax each.
   reading 1 = a status card with the four readings (ATTACK adds it, DEFEND makes immune, HEAL cleanses, STATUS doubles). leaves / hook / sides describe the rule; the rule itself is in the resolver. */
const STATUSES={VIRUS:{reading:1,family:"VIRUS",leaves:"-1 per tick",hook:"ON_TICK",sides:"BOTH"},JAM:{reading:1,family:"JAM",leaves:"-1 per skipped action",hook:"ON_ACT",sides:"BOTH"},
  MARK:{reading:1,family:"MARK",leaves:"-1 per hit taken",hook:"ON_HIT",sides:"BOTH"},HAYWIRE:{reading:0,family:"HAYWIRE",leaves:"-1 per action",hook:"ON_ACT",sides:"CORP"},
  /* phase 1 */
  WEAKENED:{reading:1,family:"JAM",leaves:"-1 per action it takes",hook:"ON_ACT",sides:"BOTH"},TOXIN:{reading:1,family:"DRAIN",leaves:"-1 per heal turned",hook:"ON_HEAL",sides:"BOTH"},
  EXPOSED:{reading:1,family:"MARK",leaves:"-1 per tick",hook:"ON_HIT, ON_TICK",sides:"BOTH"},
  /* phase 2. CORRODE: the wedge gains no block. THORNS (helps: a state that helps its wedge, not a harmful status): a wedge that hits it takes that much.
     CHARGED is not in this store: it is TIME BOMB's state (the wedge holds ARMED), see STATE_NAMES */
  CORRODE:{reading:1,family:"VIRUS",leaves:"-1 per tick",hook:"ON_BLOCK_GAIN, ON_TICK",sides:"BOTH"},THORNS:{reading:0,helps:1,family:"REFLECT",leaves:"-1 per tick",hook:"ON_HIT, ON_TICK",sides:"BOTH"}};
const STAT=Object.keys(STATUSES).filter(k=>STATUSES[k].reading);
const ST0=()=>{const o={};for(const k in STATUSES)o[k]=0;return o};
/* EXPOSED: +CFG.exposed on every damage the wedge takes (hits, ticks, card damage, a turned heal) */
const ex=t=>t.st.EXPOSED>0?CFG.exposed:0;
/* PER_STATUS_KIND: how many different statuses a wedge holds */
const kinds=t=>Object.keys(STATUSES).filter(k=>!STATUSES[k].helps&&t.st[k]>0).length;
/* CORRODE: block that would be gained by t (0 while it is corroded; block it already holds stays) */
const gb=(t,n)=>t.st.CORRODE>0?0:n;
/* a heal of n lands on t. TOXIN: it is damage instead (block does not stop it) and one TOXIN is used up. Returns the health restored, or minus the damage. */
function healOn(s,t,n){
  if(t.st.TOXIN>0){t.st.TOXIN--;const d=n+ex(t);t.hp-=d;
    /* LEECH LINE: TOXIN turned a heal on a corp wedge, so your weakest wedge heals */
    if(t.o==="C"&&s.pk.I_LEECH){const b=weakest(s);if(b>=0&&healOn(s,s.w[b],pn(s,"I_LEECH"))<0)brk(s,s.w[b],b,null)}return -d}
  /* NECROSIS: a corp wedge that holds VIRUS cannot be healed */
  if(t.o==="C"&&t.st.VIRUS>0&&s.pk.NECRO)return 0;
  /* DEEP CUT: +1 on a wedge of yours at half health or less */
  if(t.o==="P"&&t.hp*2<=t.max)n+=pn(s,"DEEP");
  if(s.x)xFelt(s,t,s.w.indexOf(t));const hl=Math.min(t.max-t.hp,n);t.hp+=hl;if(s.x)know(s,t,s.w.indexOf(t));
  /* TRANSFUSION: what a wedge of yours did not need is dealt to the nearest corp wedge (same distance: the one clockwise; block does not stop it) */
  if(t.o==="P"&&n>hl&&s.pk.TRANSF){const j=s.w.indexOf(t);let x=-1;for(let k=1;k<N&&x<0;k++)for(const d of [1,-1]){const y=mod(j+d*k);if(x<0&&s.w[y].o==="C")x=y}
    if(x>=0){const u=s.w[x];u.hp-=n-hl+ex(u);brk(s,u,x,null)}}
  return hl}
const TYPE={A:"ATTACK",D:"DEFEND",H:"HEAL",S:"STATUS"};
/* k: buff = sits on one of YOUR wedges, used up when it acts; now = immediate; power = lasts the fight. tg = a now / power card that needs one of your wedges. */
const CARDS={AMP:{cost:1,k:"buff"},RANGE:{cost:1,k:"buff"},OVERCLOCK:{cost:2,k:"buff"},ALL:{cost:2,k:"buff",nm:"TARGET ALL"},
  VIRUS:{cost:1,k:"buff",st:1},JAM:{cost:1,k:"buff",st:1},MARK:{cost:1,k:"buff",st:1},
  /* phase 1: three status cards (same four readings), EXPLOIT = the count, SIDE EFFECT = the trigger */
  WEAKENED:{cost:1,k:"buff",st:1},TOXIN:{cost:1,k:"buff",st:1},EXPOSED:{cost:1,k:"buff",st:1},EXPLOIT:{cost:1,k:"buff"},SIDEEFFECT:{cost:1,k:"power",nm:"SIDE EFFECT"},
  /* phase 2: CORRODE = a status card (four readings); THORNS = on a DEFEND only, like COUNTERMEASURE */
  CORRODE:{cost:1,k:"buff",st:1},THORNS:{cost:1,k:"buff",only:"DEFEND"},
  DELAY:{cost:1,k:"buff"},REFLECT:{cost:1,k:"buff"},CASCADE:{cost:1,k:"buff"},
  BOMB:{cost:1,k:"buff",nm:"TIME BOMB"},FOLLOWUP:{cost:1,k:"buff",nm:"FOLLOW-UP"},COUNTER:{cost:1,k:"buff",nm:"COUNTERMEASURE",only:"DEFEND"},
  PAYLOAD:{cost:1,k:"now"},DETONATE:{cost:1,k:"now"},BATTERY:{cost:0,k:"now"},BOOTSTRAP:{cost:0,k:"now"},FORTIFY:{cost:1,k:"now",tg:1},
  INCUBATE:{cost:1,k:"power"},CARRIER:{cost:1,k:"power"},DEADLINE:{cost:1,k:"power"},BULWARK:{cost:1,k:"power"},BREACH:{cost:1,k:"power"},SPOILS:{cost:1,k:"power"},
  AMPLIFIER:{cost:1,k:"power"},HARDWIRE:{cost:2,k:"power",tg:1},
  /* v5: tg "C" = any corp wedge, "T" = a THREAT wedge (corp, under a needle), "N" = a wedge one step from a needle */
  HOT:{cost:1,k:"buff"},SALVO:{cost:2,k:"buff"},FIRENOW:{cost:1,k:"now",tg:1,nm:"FIRE NOW"},BELT:{cost:1,k:"power",nm:"BELT FEED"},
  SPIKE:{cost:1,k:"now",tg:"C"},MOMENTUM:{cost:1,k:"power"},
  BLAST:{cost:1,k:"buff"},FIRESTORM:{cost:1,k:"now"},WIDEBAND:{cost:1,k:"power",nm:"WIDE BAND"},
  KILLLIST:{cost:1,k:"power",nm:"KILL LIST"},PAINT:{cost:1,k:"now",tg:"C"},EXECUTE:{cost:1,k:"now",tg:"X"},
  BLACKOUT:{cost:1,k:"now",tg:"T"},SCRAMBLE:{cost:1,k:"now",tg:"C"},SHORTCIRCUIT:{cost:1,k:"power",nm:"SHORT CIRCUIT"},
  AIM:{cost:1,k:"buff"},NUDGE:{cost:1,k:"now",tg:"N"},LOCKON:{cost:1,k:"buff",nm:"LOCK-ON"},FOCUS:{cost:1,k:"power"},ANCHOR:{cost:2,k:"now"},
  PROBE:{cost:1,k:"buff"},RECYCLE:{cost:1,k:"power"},DEEPSCAN:{cost:1,k:"power",nm:"DEEP SCAN"},SURGE:{cost:1,k:"buff",nm:"SURGE X"},CAPACITOR:{cost:1,k:"power"},OVERDRIVE:{cost:0,k:"now",x:1},
  /* v10: tg "H" = a haywire corp wedge */
  HAYWIRE:{cost:1,k:"now",tg:"C"},PUPPET:{cost:1,k:"now",tg:"H"},FEEDBACK:{cost:1,k:"power"},
  DRAIN:{cost:1,k:"buff"},TRIAGE:{cost:1,k:"now",tg:1},LIFELINE:{cost:1,k:"power"},
  TURRET:{cost:1,k:"buff",nm:"TURRET MODE"},MEDIC:{cost:1,k:"buff",nm:"FIELD MEDIC"},
  WALLMODE:{cost:1,k:"buff",nm:"WALL MODE"},SIGMODE:{cost:1,k:"buff",nm:"SIGNAL MODE"},SOLDER:{cost:2,k:"power"},OVERDRAW:{cost:0,k:"buff"},RAMPAGE:{cost:1,k:"buff"},
  /* v21: the 14 uniques (uq = the Campaign B id) and the dead card GLITCH */
  KWALL:{cost:1,k:"power",nm:"KINETIC WALL",uq:"U_BLOCK"},ULINE:{cost:1,k:"power",nm:"UNBROKEN LINE",uq:"U_CHAIN"},DEADHAND:{cost:1,k:"power",nm:"DEAD HAND",uq:"U_DEAD"},DEADAIR:{cost:1,k:"power",nm:"DEAD AIR",uq:"U_DISABLE"},
  DOUBLETAP:{cost:1,k:"power",nm:"DOUBLE TAP",uq:"U_DOUBLE"},ECHO:{cost:1,k:"power",nm:"ECHO CHAMBER",uq:"U_ECHO"},FIRSTSTRIKE:{cost:1,k:"power",nm:"FIRST STRIKE",uq:"U_ENERGY"},NEXUS:{cost:1,k:"power",nm:"CROSSFIRE NEXUS",uq:"U_FIRE"},
  MASTERKEY:{cost:1,k:"now",tg:"T",x:1,nm:"MASTER KEY",uq:"U_KEY"},BRAND:{cost:1,k:"power",nm:"SPREADING BRAND",uq:"U_MARK"},PLAGUEHEART:{cost:1,k:"power",nm:"PLAGUE HEART",uq:"U_PLAGUE"},TSUITE:{cost:1,k:"power",nm:"TARGETING SUITE",uq:"U_PTR"},
  WILDFIRE:{cost:1,k:"power",nm:"WILDFIRE",uq:"U_SPLASH"},TWINSOUL:{cost:1,k:"power",nm:"TWIN SOUL",uq:"U_TWICE"},GLITCH:{cost:1,k:"now",junk:1},PILL:{cost:1,k:"now",junk:1,x:1},TURNAWAY:{nm:"TURN AWAY",cost:1,k:"now",bs:1,tg:"B"},FORM:{cost:0,k:"now",bs:1,tg:"B"},MUTA:{nm:"MUTATE: ATTACK",cost:1,k:"now",bs:1,tg:"W",x:1,to:"ATTACK"},MUTT:{nm:"MUTATE: STATUS",cost:1,k:"now",bs:1,tg:"W",x:1,to:"STATUS"},MUTC:{nm:"MUTATE: HEAL",cost:1,k:"now",bs:1,tg:"W",x:1,to:"HEAL"},MUTG:{nm:"MUTATE: DEFEND",cost:1,k:"now",bs:1,tg:"W",x:1,to:"DEFEND"}};
/* REWIRE: the type a conversion card makes its wedge act as */
const CONV={TURRET:"ATTACK",MEDIC:"HEAL",WALLMODE:"DEFEND",SIGMODE:"STATUS"};
/* a mode card on a CORP wedge sets w.sd for one turn: true = DEFEND (WALL MODE), 2 = HEAL, 3 = ATTACK, 4 = STATUS */
/* v28: the corp's script can change a wedge of YOURS for one turn the same way (an entry [your slot, mode]); NULL (5) = a disabled type: the wedge does nothing.
   It is not a status: nothing cleanses it. A mode card of yours on that wedge ends it (the wedge then acts as that card's type). */
const SDV={WALLMODE:true,MEDIC:2,TURRET:3,SIGMODE:4,NULL:5};const SDT={2:"HEAL",3:"ATTACK",4:"STATUS",5:"NULL"};
/* rarity: powers rare; a hand-picked few uncommon; the rest common. Signatures are common and never offered as a reward. */
const UNC=["RAMPAGE","ALL","SALVO","ANCHOR","OVERDRIVE","SURGE","DETONATE","PAYLOAD","EXECUTE","FIRESTORM","PUPPET"];
for(const k in CARDS)CARDS[k].r=CARDS[k].uq?"Q":CARDS[k].junk?"J":CARDS[k].bs?"B":CARDS[k].k==="power"?"R":UNC.includes(k)?"U":"C";/* Q = unique, J = junk: neither is ever offered */
const USABLE=["AMP","RANGE","ALL","VIRUS","JAM","MARK"];
const cname=k=>CARDS[k].nm||k;
/* a starter = 3 AMP, 3 RANGE, 1 OVERCLOCK, 2 SPIKE (damage that needs no ATTACK wedge), 1 signature; a family = its signature + the cards it grows into */
const STARTER=k=>["AMP","AMP","AMP","RANGE","RANGE","RANGE","OVERCLOCK","SPIKE","SPIKE",k];
const FAMILIES={
  virus:{nm:"VIRUS",cls:"SAPPER",sig:"VIRUS",idea:"slow damage that ignores block",grow:["INCUBATE","PAYLOAD","CARRIER","CORRODE"]},
  delay:{nm:"DELAY",cls:"SAPPER",sig:"DELAY",idea:"the wedge acts again after the corp",grow:["BOMB","DEADLINE","DETONATE"]},
  block:{nm:"REFLECT",cls:"FIXER",sig:"REFLECT",idea:"defense that hits back",grow:["BULWARK","FORTIFY","COUNTER","THORNS"]},
  chain:{nm:"FOLLOW-UP",cls:"GUNNER",sig:"FOLLOWUP",idea:"break a wedge, act again",grow:["RAMPAGE","CASCADE","BREACH","SPOILS","MOMENTUM"]},
  splash:{nm:"BLAST",cls:"SAPPER",sig:"BLAST",idea:"one action, many wedges",grow:["ALL","FIRESTORM","WIDEBAND"]},
  mark:{nm:"MARK",cls:"HACKER",sig:"MARK",idea:"pick a wedge, everyone piles on",grow:["KILLLIST","PAINT","EXECUTE","EXPOSED","EXPLOIT","SIDEEFFECT"]},
  disable:{nm:"JAM",cls:"HACKER",sig:"JAM",idea:"switch their wedges off",grow:["BLACKOUT","SCRAMBLE","SHORTCIRCUIT","WEAKENED"]},
  fire:{nm:"HOT",cls:"GUNNER",sig:"HOT",idea:"act more, each shot hotter",grow:["SALVO","BELT","FIRENOW"]},
  pointer:{nm:"AIM",cls:"GUNNER",sig:"AIM",idea:"the needles are the targets",grow:["NUDGE","LOCKON","FOCUS","ANCHOR"]},
  haywire:{nm:"HAYWIRE",cls:"HACKER",sig:"HAYWIRE",idea:"their wedges hit their own side",grow:["PUPPET","FEEDBACK"]},
  drain:{nm:"DRAIN",cls:"FIXER",sig:"DRAIN",idea:"the action goes to the other side",grow:["OVERDRAW","TRIAGE","LIFELINE","TOXIN"]},
  rewire:{nm:"REWIRE",cls:"FIXER",sig:"TURRET",idea:"change what a wedge is",grow:["MEDIC","WALLMODE","SIGMODE","SOLDER"]}};
/* TALENTS AND IMPLANTS (v20). pk = the ids a fight was started with (opt.perks). [name, kind, state, n, line, trigger, filters, verb, scaler, n2] */
const PERK_ROWS={
  /* majors */
  EXEC:["EXECUTIONER","MAJOR","FIGHT",2,"A hit of yours that leaves a corp wedge at 2 health or less takes it (3 or less in a FOLLOW-UP family fight).","ON_HIT","IF_LOW","TAKE","",1],
  HEAD:["HEADHUNTER","MAJOR","FIGHT",3,"The first wedge you take each fight pays 3 credits (fight output: cred).","ON_TAKE","IF_COUNT","GAIN",""],
  HOLSTER:["SECOND HOLSTER","MAJOR","FIGHT",0,"One card you choose (fight input: holster) always starts in your opening hand.","ON_FIGHT_START","","MOVE",""],
  OVERRIDE:["OVERRIDE","MAJOR","FIGHT",3,"When a corp wedge spends its last JAM on a skipped action, it takes 3 (block does not stop it).","ON_STATE_EXPIRES","IF_TARGET_STATE","DAMAGE",""],
  PIERCE:["OVERPENETRATION","MAJOR","FIGHT",1,"Each ATTACK hit of yours also deals 1 to the next corp wedge past the target.","ON_HIT","IF_SEGMENT_TYPE","DAMAGE",""],
  AP:["AP ROUNDS","MAJOR","FIGHT",0,"Your ATTACK hits ignore block.","ON_HIT","IF_SEGMENT_TYPE","MODIFY_RULE",""],
  COMBO:["CHAIN RUNNER","MAJOR","FIGHT",1,"Each wedge you take makes one card next turn cost 1 less.","ON_TAKE","","MODIFY_RULE","PER_COUNT"],
  FORT:["FORTIFIER","MAJOR","FIGHT",0,"When the wheel turns, your wedges under a needle keep their block.","ON_TURN_START","IF_SCOPE","PREVENT",""],
  CROSS:["CROSS-TRAINED","MAJOR","INPUT",1,"Adds one copy of another signature's card to your deck (the campaign builds the deck).","ON_FIGHT_START","","CREATE",""],
  PACK:["PACK RAT","MAJOR","SEAM",1,"A normal fight gives a second card reward.","ON_REWARD","","REPEAT",""],
  BANK:["BANKER","MAJOR","SEAM",4,"Bench line: nothing in it touches the fight rules.","ON_FIGHT_END","","GAIN",""],
  LEARN:["FAST LEARNER","MAJOR","SEAM",1,"Bench line: nothing in it touches the fight rules.","ON_FIGHT_END","","GAIN",""],
  MENDER:["MENDER","MAJOR","SEAM",1,"Bench line: nothing in it touches the fight rules.","ON_FIGHT_END","","GAIN",""],
  TRAINER:["TRAINER","MAJOR","SEAM",2,"Bench line: nothing in it touches the fight rules.","ON_ASSIST_USED","","REPEAT",""],
  QUICK:["QUICK DRAW","MAJOR","FIGHT",1,"At the start of each turn, your first wedge under a needle (clockwise from the top) does one plain action right away, before you play cards.","ON_TURN_START","IF_SCOPE","REPEAT",""],
  RESON:["RESONANCE","MAJOR","FIGHT",2,"When a second wedge of yours hits the same corp wedge in one turn, that hit and every later hit on it deal +2.","ON_HIT","IF_COUNT","DAMAGE",""],
  SCOPE:["LONG SHOT","MAJOR","FIGHT",1,"Your hits deal +1 to a corp wedge 2 or more steps away.","ON_HIT","IF_SCOPE","DAMAGE","",2],
  /* v24: one major for each family that had none */
  NECRO:["NECROSIS","MAJOR","FIGHT",0,"A corp wedge that holds VIRUS cannot be healed.","ON_HEAL","IF_TARGET_STATE","PREVENT",""],
  HANDOFF:["HANDOFF","MAJOR","FIGHT",0,"When you take a marked corp wedge, the MARK it still holds moves to the next corp wedge clockwise.","ON_TAKE","IF_TARGET_STATE","MOVE",""],
  AFTER:["AFTERSHOCK","MAJOR","FIGHT",0,"Your late actions ignore block.","ON_DETONATE","","MODIFY_RULE",""],
  CHAINB:["CHAIN BLAST","MAJOR","FIGHT",1,"When an action of yours that reaches 3 or more wedges takes one of them, the other corp wedges it reached take 1 (block does not stop it).","ON_TAKE","IF_COUNT","DAMAGE","",3],
  WARM:["WARM BARREL","MAJOR","FIGHT",1,"HOT's bonus starts at the first action (+1, then +2, +3).","ON_FIRE","IF_FAMILY","MODIFY_RULE",""],
  TRANSF:["TRANSFUSION","MAJOR","FIGHT",0,"Healing that a wedge of yours does not need is dealt to the nearest corp wedge (block does not stop it).","ON_HEAL","IF_TARGET_STATE","DAMAGE","EQUAL_TO"],
  REFIT:["FIELD REFIT","MAJOR","FIGHT",1,"A corp wedge whose type you change stays changed for its next turn too.","ON_PLAY","IF_FAMILY","MODIFY_RULE",""],
  BADW:["BAD WIRING","MAJOR","FIGHT",0,"The first HAYWIRE you apply each turn also lands on the next corp wedge clockwise of the target.","ON_APPLY","IF_COUNT","SPREAD",""],
  /* minors */
  SHOT:["EXTRA MAG","MINOR","FIGHT",1,"The signature's number is +1 (see sig_number).","ON_FIGHT_START","IF_FAMILY","MODIFY_RULE",""],
  REACH:["LONG ARM","MINOR","FIGHT",1,"The signature's reach is +1 (see sig_reach).","ON_FIGHT_START","IF_FAMILY","MODIFY_RULE",""],
  W_ACID:["ACID","MINOR","FIGHT",1,"A corp wedge the signature's wedge lands on gets 1 VIRUS.","ON_HIT","IF_FAMILY","APPLY",""],
  W_TRACER:["TRACER","MINOR","FIGHT",1,"A corp wedge the signature's wedge lands on gets 1 MARK.","ON_HIT","IF_FAMILY","APPLY",""],
  W_SPIKE:["SPIKE","MINOR","FIGHT",1,"A corp wedge the signature's wedge lands on gets 1 WEAKENED.","ON_HIT","IF_FAMILY","APPLY",""],
  STAR:["STAR POWER","MINOR","FIGHT",1,"A corp wedge the signature's wedge lands on gets 1 EXPOSED.","ON_HIT","IF_FAMILY","APPLY",""],
  DMG:["HOLLOW POINTS","MINOR","FIGHT",1,"Your hits deal +1 to a corp wedge you already hit this turn.","ON_HIT","IF_TARGET_STATE","DAMAGE",""],
  W_EDGE:["EDGE","MINOR","FIGHT",1,"Your first hit each turn deals +1.","ON_HIT","IF_COUNT","DAMAGE",""],
  W_FUSE:["FUSE","MINOR","FIGHT",1,"Your late actions are +1.","ON_DETONATE","","MODIFY_RULE",""],
  W_PATCH:["PATCH","MINOR","FIGHT",1,"Your DEFEND wedges give +1 block.","ON_FIRE","IF_SEGMENT_TYPE","BLOCK",""],
  SIGNAL:["SIGNAL BOOST","MINOR","FIGHT",1,"JAM you apply is +1.","ON_APPLY","IF_TARGET_STATE","APPLY",""],
  W_SANDBAG:["SANDBAG","MINOR","FIGHT",1,"When the wheel turns, each of your wedges keeps 1 block.","ON_TURN_START","","PREVENT",""],
  W_RIG:["RIG","MINOR","FIGHT",1,"Every wedge of yours starts the fight with 1 block that stays through the first corp turn.","ON_FIGHT_START","","BLOCK",""],
  TANK:["TANK BUSTER","MINOR","FIGHT",2,"Your hits deal +2 to a corp wedge that holds block.","ON_HIT","IF_TARGET_STATE","DAMAGE",""],
  SKEET:["SKEET","MINOR","FIGHT",1,"Your hits deal +1 to corp ATTACK wedges.","ON_HIT","IF_SEGMENT_TYPE","DAMAGE",""],
  W_RELAY:["RELAY","MINOR","FIGHT",1,"Draw +1 on turn 1.","ON_FIGHT_START","","DRAW",""],
  W_TRIGGER:["TRIGGER","MINOR","FIGHT",1,"+1 energy on turn 1.","ON_FIGHT_START","","GAIN",""],
  W_TILL:["TILL","MINOR","FIGHT",1,"+1 credit for each fight won (fight output: cred).","ON_FIGHT_END","","GAIN",""],
  /* v24: one minor for each family that had none of its own */
  FRESH:["FRESH RECRUIT","MINOR","FIGHT",1,"A wedge you take comes in with 1 more health.","ON_TAKE","","GAIN",""],
  FAR:["FAR EDGE","MINOR","FIGHT",1,"The farthest corp wedge an action of yours hits takes +1 (two as far: the one clockwise).","ON_HIT","IF_SCOPE","DAMAGE",""],
  REDLINE:["RED LINE","MINOR","FIGHT",1,"A wedge's third action in a turn, and each one after, is +1.","ON_FIRE","IF_COUNT","MODIFY_RULE","",3],
  STEADY:["STEADY","MINOR","FIGHT",1,"The first action of a wedge of yours under a needle is +1.","ON_FIRE","IF_SCOPE","MODIFY_RULE",""],
  DEEP:["DEEP CUT","MINOR","FIGHT",1,"A heal is +1 on a wedge of yours at half health or less.","ON_HEAL","IF_LOW","GAIN",""],
  RETOOL:["RETOOL","MINOR","FIGHT",1,"A wedge of yours whose type you changed this turn acts for +1.","ON_FIRE","IF_FAMILY","MODIFY_RULE",""],
  SHORTF:["SHORT FUSE","MINOR","FIGHT",1,"Corp damage to a corp wedge ignores 1 block.","ON_HIT","IF_TARGET_STATE","MODIFY_RULE",""],
  /* implants (I_ + the Campaign B id) */
  I_BLASTDOORS:["BLAST DOORS","IMPLANT","FIGHT",1,"Your DEFEND wedges give 1 more block.","ON_FIRE","IF_SEGMENT_TYPE","BLOCK",""],
  I_BUFFERED:["BUFFERED CACHE","IMPLANT","FIGHT",1,"The 4th card you play each turn draws 1.","ON_PLAY","IF_COUNT","DRAW","",4],
  I_DOSSIERCHIP:["DOSSIER CHIP","IMPLANT","FIGHT",1,"The first corp wedge under a needle each fight gets 1 MARK (checked at the fight's start and each time the wheel turns; several: the first clockwise from the top needle).","ON_POINTER_LANDS","IF_COUNT","APPLY",""],
  I_FAILSAFE:["FAILSAFE","IMPLANT","FIGHT",1,"Enrage starts 1 turn later.","ON_FIGHT_START","","MODIFY_RULE",""],
  I_GHOSTPTR:["GHOST POINTER","IMPLANT","FIGHT",2,"A fourth needle at position 2 that counts only for your wedges.","ON_FIGHT_START","IF_SCOPE","MODIFY_RULE",""],
  I_GYROSTAB:["GYRO STABILIZER","IMPLANT","FIGHT",1,"NUDGE draws 1.","ON_PLAY","IF_FAMILY","DRAW",""],
  I_HOLLOWPOINT:["HOLLOW POINT","IMPLANT","FIGHT",1,"Your hits deal +1 to a corp wedge with 3 or less health.","ON_HIT","IF_LOW","DAMAGE","",3],
  I_HOTSTREAK:["HOT STREAK","IMPLANT","FIGHT",2,"The 3rd wedge you take in one turn: +2 energy and +2 cards next turn.","ON_TAKE","IF_COUNT","GAIN","",3],
  I_IRONHIDE:["IRON HIDE","IMPLANT","FIGHT",3,"Every wedge of yours starts the fight with 3 block that stays through the first corp turn; your hand is 1 smaller.","ON_FIGHT_START","","BLOCK","",1],
  I_LEDGERCHIP:["LEDGER CHIP","IMPLANT","FIGHT",1,"End a turn with 0 energy: +1 energy next turn.","ON_TURN_END","IF_COUNT","GAIN",""],
  I_LIVEWIRE:["LIVE WIRE","IMPLANT","FIGHT",1,"The first wedge you take each turn acts at once (as the power card BREACH does for every wedge).","ON_TAKE","IF_COUNT","REPEAT",""],
  I_LONGNUDGE:["LONG NUDGE","IMPLANT","FIGHT",2,"NUDGE can turn the wheel up to 2 steps.","ON_FIGHT_START","","MODIFY_RULE",""],
  I_MARKSMAN:["MARKSMAN CHIP","IMPLANT","FIGHT",1,"Your hits deal +1 to MARKED wedges.","ON_HIT","IF_TARGET_STATE","DAMAGE",""],
  I_NEURAL:["NEURAL CACHE","IMPLANT","FIGHT",1,"Hand +1.","ON_FIGHT_START","","MODIFY_RULE",""],
  I_OVERCHARGE:["OVERCHARGE","IMPLANT","FIGHT",2,"At the end of SEND IT, unspent energy (up to 2) heals your weakest wedge.","ON_TURN_END","","GAIN","PER_COUNT"],
  I_OVERSEER:["OVERSEER","IMPLANT","FIGHT",1,"At the end of SEND IT, your weakest wedge heals 1 per power in play.","ON_TURN_END","","GAIN","PER_COUNT"],
  I_OVERVOLT:["OVERVOLT","IMPLANT","FIGHT",1,"+1 energy every turn; a corp ATTACK under a needle hits for 1 more.","ON_TURN_START","","GAIN",""],
  I_PARALLAX:["PARALLAX","IMPLANT","FIGHT",1,"Your wedge under a needle heals 1 before it acts.","ON_POINTER_LANDS","IF_SCOPE","GAIN",""],
  I_PLAGUE:["PLAGUE VECTOR","IMPLANT","FIGHT",1,"Virus ticks on corp wedges are +1.","ON_TURN_END","IF_TARGET_STATE","DAMAGE",""],
  I_POWERCELL:["POWER CELL","IMPLANT","FIGHT",1,"Power cards cost 1 less.","ON_FIGHT_START","IF_FAMILY","MODIFY_RULE",""],
  I_PRIMED:["PRIMED","IMPLANT","FIGHT",2,"The first NOW card that takes a wedge each fight draws 2.","ON_PLAY","IF_COUNT","DRAW",""],
  I_PYRE:["PYRE","IMPLANT","FIGHT",1,"A virus tick is +1 on a corp wedge with 3 or more VIRUS.","ON_TURN_END","IF_TARGET_STATE","DAMAGE","",3],
  I_ROOTACCESS:["ROOT ACCESS","IMPLANT","FIGHT",1,"JAM, BLACKOUT and SCRAMBLE draw 1.","ON_PLAY","IF_FAMILY","DRAW",""],
  I_SLEEPER:["SLEEPER CELL","IMPLANT","FIGHT",1,"Start every fight owning one more wedge: the first corp wedge clockwise from the top.","ON_FIGHT_START","","TAKE",""],
  I_TRACKER:["TRACKER","IMPLANT","FIGHT",1,"At the start of SEND IT, every MARKED corp wedge takes 1 (block does not stop it; the mark stays).","ON_TURN_END","IF_TARGET_STATE","DAMAGE",""],
  I_ZERODAY:["ZERO DAY","IMPLANT","FIGHT",1,"The first card you play each turn costs 1 less.","ON_PLAY","IF_COUNT","MODIFY_RULE",""],
  I_ACIDTIP:["ACID TIP","IMPLANT","FIGHT",1,"The first VIRUS you apply each turn also gives the wedge 1 MARK.","ON_APPLY","IF_COUNT","APPLY",""],
  I_ANTIBODY:["ANTIBODY","IMPLANT","FIGHT",1,"The first JAM the corp puts on your wedges each turn does not land.","ON_APPLY","IF_COUNT","PREVENT",""],
  I_AUTODOC:["AUTO-DOC","IMPLANT","FIGHT",1,"At the start of SEND IT, one status is cleared from your weakest wedge that holds one.","ON_TURN_END","","CLEANSE",""],
  I_AUTOLOADER:["AUTOLOADER","IMPLANT","FIGHT",1,"A wedge of yours that holds a buff and is not under a needle acts for +1.","ON_FIRE","IF_SCOPE","MODIFY_RULE",""],
  I_BACKDOOR:["BACKDOOR","IMPLANT","FIGHT",0,"Your ATTACK wedges also reach every corp wedge that has VIRUS.","ON_FIGHT_START","IF_TARGET_STATE","MODIFY_RULE",""],
  I_CLUSTERPACK:["CLUSTER PACK","IMPLANT","FIGHT",1,"Your first action each turn that reaches 3 or more wedges also gives the corp wedges among them 1 MARK.","ON_FIRE","IF_COUNT","APPLY","",3],
  I_CORTEX:["OVERCLOCKED CORTEX","IMPLANT","FIGHT",1,"The first time each fight a wedge of yours acts twice in one activation: +1 energy next turn.","ON_FIRE","IF_COUNT","GAIN",""],
  I_EMITTER:["SHROUD EMITTER","IMPLANT","FIGHT",2,"When the corp takes one of your wedges, your wedges right beside it get 2 block.","ON_LOSE","","BLOCK",""],
  I_FUSEWIRE:["FUSE WIRE","IMPLANT","FIGHT",0,"The late step happens before the corp's ATTACK wedges act.","ON_FIGHT_START","","MODIFY_RULE",""],
  I_HAIRTRIGGER:["HAIR TRIGGER","IMPLANT","FIGHT",1,"+1 energy on turn 1 of every fight; the first wedge you lose costs 2 integrity pips.","ON_FIGHT_START","","GAIN",""],
  I_HEATSINK:["HEATSINK","IMPLANT","FIGHT",1,"A corp ATTACK under a needle hits for 1 less.","ON_ACT","IF_SCOPE","MODIFY_RULE",""],
  I_MOMCELL:["MOMENTUM CELL","IMPLANT","FIGHT",1,"Every 3rd wedge you take in a fight: +1 energy next turn.","ON_TAKE","IF_COUNT","GAIN","",3],
  I_SHAPED:["SHAPED CHARGES","IMPLANT","FIGHT",1,"A damaging action of yours that reaches 3 or more wedges deals +1.","ON_FIRE","IF_COUNT","DAMAGE","",3],
  I_SNARE:["SNARE","IMPLANT","FIGHT",1,"A corp wedge you JAM also gets 1 MARK.","ON_APPLY","IF_TARGET_STATE","APPLY",""],
  I_THORNCOAT:["THORN COAT","IMPLANT","FIGHT",1,"A corp hit your block fully stops returns 1 to the attacker (3 times a fight).","ON_BLOCKED","IF_COUNT","DAMAGE","",3],
  I_PILOTLIGHT:["PILOT LIGHT","IMPLANT","FIGHT",0,"Your STATUS wedges count as under a needle.","ON_FIGHT_START","IF_SEGMENT_TYPE","MODIFY_RULE",""],
  I_CAPACITOR:["CAPACITOR","IMPLANT","FIGHT",2,"The first turn each fight you spend 4 or more energy, draw 2.","ON_PLAY","IF_COUNT","DRAW","",4],
  I_CHAINRX:["CHAIN REACTOR","IMPLANT","FIGHT",0,"A wedge you take keeps the buffs the corp had on it; they are yours.","ON_TAKE","","MODIFY_RULE",""],
  I_DEMOLITIONS:["DEMOLITIONS","IMPLANT","FIGHT",0,"Your late actions cannot be jammed (the JAM stays on the wedge).","ON_DETONATE","","PREVENT",""],
  I_LENS:["EXPOSURE LENS","IMPLANT","FIGHT",1,"The first status you apply each turn also lands (1) on every other corp wedge under a needle.","ON_APPLY","IF_COUNT","SPREAD",""],
  I_VIRALLOAD:["VIRAL LOAD","IMPLANT","FIGHT",0,"A wedge you take that had VIRUS arrives with that much block.","ON_TAKE","IF_TARGET_STATE","BLOCK","EQUAL_TO"],
  I_DEEPWELL:["DEEP WELL","IMPLANT","INPUT",2,"Skip a card reward: the next fight starts with +2 energy (fight input: enBonus).","ON_REWARD","","GAIN",""],
  /* v24: the five that waited, with their new lines (REGULATOR stays dropped) */
  I_DEADMAN:["DEAD MAN'S SWITCH","IMPLANT","FIGHT",2,"The first wedge a corp wedge's hit takes from you each turn leaves 2 MARK on that corp wedge.","ON_LOSE","IF_COUNT","APPLY",""],
  I_FILTER:["TRASH FILTER","IMPLANT","FIGHT",1,"The first GLITCH you draw each fight is exhausted and you draw another card.","ON_DRAW","IF_COUNT","PREVENT",""],
  I_PLATED:["PLATED CHASSIS","IMPLANT","FIGHT",1,"The first card you play on a wedge of yours each turn also gives it 1 block.","ON_PLAY","IF_COUNT","BLOCK",""],
  I_ETCHING:["ETCHING ACID","IMPLANT","FIGHT",1,"VIRUS you apply to a corp wedge that holds block also gives it 1 CORRODE.","ON_APPLY","IF_TARGET_STATE","APPLY",""],
  I_REGULATOR:["REGULATOR","IMPLANT","DROP",0,"The free-card limit does not exist in four-wedge.","","","",""],
  I_SNAPNUDGE:["SNAP NUDGE","IMPLANT","FIGHT",0,"The first NUDGE each turn costs 0.","ON_PLAY","IF_COUNT","MODIFY_RULE",""],
  /* v24: implants for the three families that had none */
  I_LEECH:["LEECH LINE","IMPLANT","FIGHT",1,"When TOXIN turns a heal on a corp wedge into damage, your weakest wedge heals 1.","ON_HEAL","IF_TARGET_STATE","GAIN",""],
  I_BLOODBANK:["BLOOD BANK","IMPLANT","FIGHT",1,"Health your wedges pay for a card (OVERDRAW) is 1 less.","ON_PLAY","IF_FAMILY","MODIFY_RULE",""],
  I_QUICKCHANGE:["QUICK-CHANGE RIG","IMPLANT","FIGHT",1,"The first mode card you play each turn draws 1.","ON_PLAY","IF_COUNT","DRAW",""],
  I_SPAREPARTS:["SPARE PARTS","IMPLANT","FIGHT",1,"A wedge of yours whose type you changed this turn heals 1 before it acts.","ON_FIRE","IF_FAMILY","GAIN",""],
  I_STRAY:["STRAY VOLTAGE","IMPLANT","FIGHT",1,"The first time each turn a corp wedge damages a corp wedge, the wedge that was hit gets 1 EXPOSED.","ON_HIT","IF_COUNT","APPLY",""],
  I_REMOTE:["REMOTE","IMPLANT","FIGHT",1,"HAYWIRE and PUPPET draw 1.","ON_PLAY","IF_FAMILY","DRAW",""],
  /* v24: the three integrity implants (block integrity only) */
  I_RECLAIM:["RECLAIM","IMPLANT","FIGHT",1,"Retaking a wedge the corp took from you restores one shield pip (once a fight).","ON_TAKE","IF_COUNT","GAIN",""],
  I_BALLAST:["BALLAST","IMPLANT","FIGHT",1,"One more free shield pip every fight.","ON_FIGHT_START","","GAIN",""],
  I_LASTLINE:["LAST LINE","IMPLANT","FIGHT",2,"When your last shield pip is lost, every wedge of yours gains 2 block, kept through the corp's next turn.","ON_LOSE","IF_COUNT","BLOCK",""]};
const PERKS={};for(const k in PERK_ROWS){const r=PERK_ROWS[k];PERKS[k]={nm:r[0],kind:r[1],st:r[2],n:r[3],line:r[4],hook:{trigger:r[5],filters:r[6]?r[6].split("+"):[],verb:r[7],scaler:r[8]},n2:r[9]||0}}
/* the talent core: each Campaign B signature picks a four-wedge family; its card is in the starter deck (STARTER(sig)) */
const SIGNATURES={SHRAPNEL:"delay",CQB:"splash",W_WRECK:"virus",RANGEFINDER:"pointer",W_DEADSHOT:"chain",VETHANDS:"fire",SWARMTAC:"mark",STATIC:"disable",W_GHOST:"haywire",W_FOREMAN:"block",OVERSEER:"rewire",HAGGLE:"drain"};
/* what EXTRA MAG (+1 number) and LONG ARM (+1 reach) change, by signature card */
const SIG_NUMBER={VIRUS:"the VIRUS its wedge applies",MARK:"the MARK its wedge applies",JAM:"the JAM its wedge applies",DELAY:"the late action's value",REFLECT:"the damage a reflecting guard returns",FOLLOWUP:"the value of a repeated action",BLAST:"its cap",HOT:"the bonus of each action after the first",AIM:"the action's value",DRAIN:"the action's value",TURRET:"the action's value",HAYWIRE:"the HAYWIRE count"};
const SIG_REACH={VIRUS:"wedge",MARK:"wedge",JAM:"wedge",DELAY:"wedge",REFLECT:"wedge",FOLLOWUP:"wedge",BLAST:"wedge",DRAIN:"wedge",TURRET:"wedge",AIM:"also counts wedges 1 step from a needle",HOT:"none",HAYWIRE:"none"};
/* n of a perk if the fight holds it, else 0 */
const pn=(s,id)=>s.pk&&s.pk[id]?PERKS[id].n:0;
const sigOf=s=>FAMILIES[s.fam].sig;
const handN=s=>CFG.hand+pn(s,"I_NEURAL")-(s.pk.I_IRONHIDE?PERKS.I_IRONHIDE.n2:0)-(s.pw.TWINSOUL?CFG.twinHand:0)-(s.x?xLess(s):0);
const TAG_MINOR={W_ACID:"VIRUS",W_TRACER:"MARK",W_SPIKE:"WEAKENED",STAR:"EXPOSED"};
const tagSts=s=>Object.keys(TAG_MINOR).filter(k=>s.pk[k]).map(k=>TAG_MINOR[k]);

/* THE 14 UNIQUES (v21): power cards (MASTER KEY: a NOW card), one per deck, never offered by the prototype's rewards. cost = the drawback; it applies in every fight whose deck holds the card
   ("deck") or when the card is played ("play"). adds = a card the campaign puts in the deck when the unique is taken. */
const UNIQUES={
  U_BLOCK:{card:"KWALL",cls:"FIXER",fam:"block",line:"A corp hit that your block stops completely is dealt back in full to the wedge that made it.",cost:"A dead card GLITCH (costs 1, does nothing) joins your deck.",when:"deck",adds:"GLITCH"},
  U_CHAIN:{card:"ULINE",cls:"GUNNER",fam:"chain",line:"During SEND IT, every wedge you take gives your later actions that turn +1.",cost:"At the end of SEND IT, every corp wedge your wedges did not hit this turn heals 1.",when:"deck"},
  U_DEAD:{card:"DEADHAND",cls:"SAPPER",fam:"",line:"When the corp takes a wedge of yours, the corp wedges on both sides of it take 3 first (block does not stop it).",cost:"When played, your weakest wedge loses 2 health (never below 1).",when:"play"},
  U_DISABLE:{card:"DEADAIR",cls:"HACKER",fam:"disable",line:"At the end of SEND IT, every corp wedge that still holds JAM takes 2 (block does not stop it).",cost:"Your first implant is off in every fight.",when:"deck"},
  U_DOUBLE:{card:"DOUBLETAP",cls:"SAPPER",fam:"delay",line:"Every late action of yours happens twice.",cost:"The corp's enrage starts 1 turn earlier in every fight.",when:"deck"},
  U_ECHO:{card:"ECHO",cls:"FIXER",fam:"rewire",line:"The numbers on your other powers count double: DEADLINE, AMPLIFIER, WIDE BAND, SPOILS, LIFELINE, SHORT CIRCUIT, FEEDBACK.",cost:"Your wedges start every fight with 2 less health.",when:"deck"},
  U_ENERGY:{card:"FIRSTSTRIKE",cls:"FIXER",fam:"",line:"Starts in your opening hand. +6 energy now; from the next turn on you get 2 energy a turn instead of 3.",cost:"Your wedges start every fight with 1 less health.",when:"deck"},
  U_FIRE:{card:"NEXUS",cls:"GUNNER",fam:"fire",line:"An ATTACK wedge of yours that sits beside another ATTACK wedge of yours also hits that neighbor's targets.",cost:"The corp's first ATTACK wedge to act each turn hits for 1 more.",when:"deck"},
  U_KEY:{card:"MASTERKEY",cls:"HACKER",fam:"",line:"A NOW card: take the corp wedge under a needle, whatever its health. Exhausted.",cost:"Wedges you take in the first 2 turns come in at 2 health instead of 4.",when:"deck"},
  U_MARK:{card:"BRAND",cls:"HACKER",fam:"mark",line:"MARK is never used up by your hits. At the end of SEND IT every marked corp wedge gives 1 MARK to the corp wedges beside it.",cost:"Your wedges are WEAKENED 1 on turn 1.",when:"deck"},
  U_PLAGUE:{card:"PLAGUEHEART",cls:"SAPPER",fam:"virus",line:"A virus tick on a corp wedge counts as a hit of yours: MARK adds its bonus (and is used up), SIDE EFFECT adds its damage; EXPOSED already counts.",cost:"A dead card GLITCH (costs 1, does nothing) joins your deck.",when:"deck",adds:"GLITCH"},
  U_PTR:{card:"TSUITE",cls:"GUNNER",fam:"pointer",line:"Each time the wheel turns (also by NUDGE), every corp wedge that lands under a needle takes 2 (block does not stop it).",cost:"When played, your weakest wedge loses 2 health (never below 1).",when:"play"},
  U_SPLASH:{card:"WILDFIRE",cls:"SAPPER",fam:"splash",line:"An action of yours that hits 3 or more wedges leaves EXPOSED 1 and WEAKENED 1 on each corp wedge it hit.",cost:"Every corp wedge has 1 more health in every fight.",when:"deck"},
  U_TWICE:{card:"TWINSOUL",cls:"HACKER",fam:"",line:"Your hand is 4. The first buff card you play each turn counts as two copies on its wedge.",cost:"The first wedge you lose in a fight costs 2 integrity.",when:"deck"}};
/* the deck holds unique k (its "deck" cost is on) */
const uq=(s,k)=>!!s.pk["UQ_"+k];
/* ECHO CHAMBER: the numbers on your other powers count double */
const pm=s=>s.pw.ECHO?2:1;
const cHp=s=>ENEMIES[s.eid].hp+(uq(s,"WILDFIRE")?CFG.corpHp:0)+(s.chb||0);
/* the corp's first ATTACK wedge in activation order (-1 = none) */
const firstAtk=s=>{const c=order(s).find(x=>s.w[x].o==="C"&&s.w[x].t==="ATTACK");return c===undefined?-1:c};

/* keyword and damage tags a card carries (sheet ids); UNIQUE = signatures, EXHAUST = cards marked x */
const KEYW={AREA:["ALL","FIRESTORM"],BLOODCOST:["OVERDRAW"],DOT:["VIRUS"],PIERCE:["VIRUS"],EXPLOSIVE:["BLAST","FIRESTORM"],CHAIN:["CASCADE"],INDIRECT:["AIM"],DELAYED:["DELAY","BOMB"],
  DISRUPT:["JAM","BLACKOUT","SCRAMBLE","COUNTER"],KNOCKBACK:["NUDGE"],
  /* phase 2 names: SPREAD = moves a status to other wedges; INNATE = starts in the opening hand */
  SPREAD:["CARRIER","SCRAMBLE","BRAND"],INNATE:["FIRSTSTRIKE"]};
/* TG_ANY_WEDGE (WALL MODE) and TG_WEAK_CORP_WEDGE (EXECUTE) came with v14 and are not in the sheet yet */
const TG_ID={1:"TG_OWN_WEDGE",C:"TG_CORP_WEDGE",T:"TG_THREAT_WEDGE",N:"TG_NEAR_NEEDLE",H:"TG_HAYWIRE_WEDGE",X:"TG_WEAK_CORP_WEDGE"};
const BASIC=["AMP","RANGE","OVERCLOCK","SPIKE"];
const POOL=["BATTERY","BOOTSTRAP","HARDWIRE","AMPLIFIER","PROBE","RECYCLE","DEEPSCAN","SURGE","CAPACITOR","OVERDRIVE"];
const RUN=["intake","sepsis","warden"];
/* what a card is, in the sheet's words: kind, target, family and its tags. v22, tag template v1.3: the shared pool is the two pool families ENERGY and DRAW;
   a card in neither, a unique without a family and the dead card are BASIC (the template's colorless); JUNK is a keyword */
const POOL_FAM={BATTERY:"ENERGY",SURGE:"ENERGY",CAPACITOR:"ENERGY",OVERDRIVE:"ENERGY",BOOTSTRAP:"DRAW",PROBE:"DRAW",RECYCLE:"DRAW",DEEPSCAN:"DRAW",FIRSTSTRIKE:"ENERGY",TWINSOUL:"DRAW"};
function tagsOf(k){const c=CARDS[k];let fam="",sig=false;for(const f in FAMILIES){const F=FAMILIES[f];if(F.sig===k){fam=F.nm;sig=true}else if(!fam&&F.grow.includes(k))fam=F.nm}
  if(c.uq&&UNIQUES[c.uq].fam)fam=FAMILIES[UNIQUES[c.uq].fam].nm;if(!fam)fam=POOL_FAM[k]||"BASIC";
  const tags=Object.keys(KEYW).filter(t=>KEYW[t].includes(k));if(sig)tags.push("UNIQUE");if(c.x)tags.push("EXHAUST");if(c.junk)tags.push("JUNK");
  return{kind:sig?"KIND_SIGNATURE":"KIND_"+c.k.toUpperCase(),target:CONV[k]?"TG_ANY_WEDGE":c.k==="buff"?"TG_OWN_WEDGE":c.tg?TG_ID[c.tg]:"TG_NO_TARGET",family:fam,tags}}
/* corp side: layout (12 slots clockwise, P/C + type), wedge health, signature status (what a needle adds), spin list,
   buff script (opening then loop; a target is a slot number or "N" = every corp wedge under a needle this turn), enrage turn */
const ENEMIES={
  /* v26, the Solace HQ boss (designer 2026-12-10: 4 yours / 8 corp). Its rules are BOSS.autoclave below; its wedges act from an opening and a loop like every enemy. */
  autoclave:{nm:"AUTOCLAVE",tier:"BOSS",boss:"autoclave",hp:9,sig:"VIRUS",layout:"PA CA CD PS CH CA PD CS CA PH CD CA",spins:[1,2,-1,3,-2],
    opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[5,"RANGE"]],[["N","AMP"],[7,"VIRUS"]],[["N","AMP"],[11,"AMP"]]],enrageFrom:10},
  /* v25, the guided first fight (designer 2026-12-10: 4A 5A 6A): a training wheel. Corp wedges at 4 health, ATTACK and DEFEND only, no cards, no enrage, the wheel turns 1 a turn.
     Started with newFight("training",...) it is guided: GUIDE below (fixed deck, fixed draw order, the first steps allow one move only). */
  training:{nm:"TRAINING WHEEL",tier:"GUIDED",hp:4,sig:"VIRUS",guide:true,layout:"PH PD CA PA CD CA CA PS CA PA CD PD",spins:[1],opening:[[],[]],loop:[[]],enrageFrom:99},
  intake:{nm:"INTAKE DAEMON",tier:"NORMAL",hp:8,sig:"VIRUS",layout:"PA CA CD PD PH CS PA CA CH PS PD CS",spins:[1,2,-1,3,-2],
    opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"RANGE"]],[["N","AMP"],[5,"VIRUS"]],[["N","AMP"],[7,"AMP"]]],enrageFrom:8},
  sepsis:{nm:"SEPSIS CLUSTER",tier:"NORMAL",hp:8,sig:"VIRUS",layout:"PA CS CA PD PH CA CS PA PS CD CH PD",spins:[2,1,-1,-2,3],
    opening:[[],[[1,"VIRUS"],["N","AMP"]]],loop:[[[6,"VIRUS"],["N","AMP"]],[[1,"VIRUS"],[1,"ALL"]],[["N","AMP"],[6,"VIRUS"],[5,"RANGE"]]],enrageFrom:8},
  warden:{nm:"QUARANTINE WARDEN",tier:"ELITE",hp:9,sig:"JAM",layout:"PA CA PD CS PH CA PA CD PS CA PD CH",spins:[1,-2,3,2,-1],
    opening:[[],[["N","AMP"],[3,"VIRUS"]]],loop:[[["N","AMP"],[1,"VIRUS"]],[["N","AMP"],["N","AMP"],[3,"VIRUS"]],[[9,"ALL"],[9,"VIRUS"],["N","AMP"]]],enrageFrom:7},
  /* counter enemies: no cards, the statuses you use, and one enemy-only power (pw). walls = slots with double health. */
  purge:{nm:"PURGE WARD",tier:"COUNTER",hp:9,sig:"VIRUS",pw:"STERILE",layout:"PA CH CA PD PH CS PA CA CH PS PD CD",spins:[1,-2,2,3,-1],
    opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[8,"AMP"]],[["N","AMP"],[5,"VIRUS"]]],enrageFrom:8},
  strike:{nm:"PREVENTATIVE CARE",tier:"COUNTER",hp:8,sig:"MARK",pw:"PREDATOR",layout:"PA CA CD PD PH CA PA CS CH PS PD CA",spins:[2,-1,1,3,-2],
    opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],["N","AMP"]],[["N","AMP"],[7,"MARK"]],[["N","AMP"],[1,"RANGE"]]],enrageFrom:8},
  firebreak:{nm:"FIREBREAK",tier:"COUNTER",hp:6,walls:[2,7,11],sig:"VIRUS",pw:"BULKHEAD",layout:"PA CA CD PD PH CS PA CA CH PS PD CS",spins:[1,2,-1,3,-2],
    opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"RANGE"]],[["N","AMP"],[5,"VIRUS"]],[["N","AMP"],[7,"AMP"]]],enrageFrom:8},
  /* v23, the elite set (designer 2026-12-09: elites are their own enemies; all at 9 health per wedge and enrage from turn 7, LIFE SUPPORT one turn sooner).
     Each leans on one status or state the normal fights never use; nothing but existing cards. A script entry for a slot the corp no longer owns is skipped. */
  contra:{nm:"CONTRAINDICATION",tier:"ELITE",hp:9,sig:"TOXIN",layout:"PA CA PD CH PH CA PA CS PS CA PD CH",spins:[1,-2,3,2,-1],
    opening:[[],[["N","AMP"],[7,"TOXIN"]]],loop:[[["N","AMP"],["N","AMP"],[7,"TOXIN"]],[["N","AMP"],[1,"TOXIN"],[5,"AMP"]],[[7,"TOXIN"],[7,"RANGE"],["N","AMP"],[9,"AMP"]]],enrageFrom:7},
  scar:{nm:"SCAR TISSUE",tier:"ELITE",hp:9,sig:"CORRODE",layout:"PA CD PD CA PH CA PA CD PS CA PD CH",spins:[2,-1,1,3,-2],
    /* two THORNS cards on each DEFEND every turn: the wedges they guard hold THORNS through your next turn (2 given, 1 fades) and it grows by 1 a turn. The DEFEND wedges themselves have none */
    opening:[[],[[1,"THORNS"],[1,"THORNS"],[7,"THORNS"],[7,"THORNS"],["N","AMP"]]],loop:[[[1,"THORNS"],[1,"THORNS"],[7,"THORNS"],[7,"THORNS"],["N","AMP"],["N","AMP"]],[[1,"THORNS"],[1,"THORNS"],[7,"THORNS"],[7,"THORNS"],["N","AMP"],[5,"CORRODE"]],[[1,"THORNS"],[1,"THORNS"],[7,"THORNS"],[7,"THORNS"],["N","AMP"],[3,"RANGE"]]],enrageFrom:7},
  crash:{nm:"CRASH CART",tier:"ELITE",hp:9,sig:"VIRUS",layout:"PA CA PD CD PH CA PA CS PS CA PD CH",spins:[1,2,-1,3,-2],
    opening:[[],[[5,"BOMB"],["N","AMP"]]],loop:[[["N","AMP"]],[[1,"BOMB"],["N","AMP"]],[["N","AMP"]],[[9,"BOMB"],["N","AMP"]]],enrageFrom:7},
  sedate:{nm:"SEDATION WARD",tier:"ELITE",hp:9,sig:"WEAKENED",layout:"PA CS PD CA PH CA PA CD PS CA PD CH",spins:[2,1,-1,-2,3],
    opening:[[],[[1,"WEAKENED"],[1,"ALL"],["N","AMP"]]],loop:[[[1,"WEAKENED"],[1,"ALL"],["N","AMP"],["N","AMP"]],[[1,"WEAKENED"],[1,"ALL"],["N","AMP"],[3,"AMP"]],[[1,"WEAKENED"],[1,"ALL"],["N","AMP"],[9,"RANGE"]]],enrageFrom:7},
  lifesup:{nm:"LIFE SUPPORT",tier:"ELITE",hp:9,walls:[5],sig:"VIRUS",layout:"PA CA PD CH PH CD PA CA PS CH PD CS",spins:[1,-2,2,3,-1],
    opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[3,"AMP"]],[["N","AMP"],[9,"AMP"]],[["N","AMP"],[11,"VIRUS"]]],enrageFrom:6},
  /* v27, the rack set (designer 2026-12-10: "1: All, 2A"): the last fight of a street. 10 to 13 health per wedge (v28), enrage from turn 6, 6 yours / 6 corp. No new card:
     each pairs two things the elites and counter enemies use one at a time. Which rack a street gets: rackOf(campaign seed, street) below. */
  isolation:{nm:"ISOLATION UNIT",tier:"RACK",hp:10,walls:[3,9],sig:"JAM",layout:"PA CA PD CD PH CA PA CH PS CD PD CA",spins:[1,-2,3,2,-1],
    opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[5,"RANGE"]],[["N","AMP"],[11,"AMP"]],[["N","AMP"],["N","AMP"],[1,"RANGE"]]],enrageFrom:6},
  /* v28 (designer 2026-12-10 "numbers up"): 13 health, one more AMP a turn */
  surgical:{nm:"SURGICAL SUITE",tier:"RACK",hp:13,sig:"MARK",pw:"PREDATOR",layout:"PA CA PD CA PH CD PA CA PS CS PD CA",spins:[2,-1,1,3,-2],
    opening:[[],[["N","AMP"],[9,"MARK"]]],loop:[[["N","AMP"],["N","AMP"],[1,"AMP"]],[["N","AMP"],[9,"MARK"],[7,"AMP"]],[["N","AMP"],["N","AMP"],[3,"RANGE"],[9,"MARK"]]],enrageFrom:6},
  /* v28 (designer 2026-12-10): TOXIN > one of your ATTACK wedges is a HEAL for the turn (slot 6, then 0) > one of its HEAL wedges drains (slot 3, then 9). 11 health */
  dialysis:{nm:"DIALYSIS LOOP",tier:"RACK",hp:11,sig:"TOXIN",layout:"PA CA PD CH PH CA PA CS PS CH PD CA",spins:[1,2,-1,3,-2],
    opening:[[],[["N","AMP"],[7,"TOXIN"]]],loop:[[["N","AMP"],[7,"TOXIN"]],[["N","AMP"],[6,"MEDIC"],[7,"VIRUS"]],[["N","AMP"],[3,"DRAIN"],[3,"AMP"]],[["N","AMP"],[7,"TOXIN"]],[["N","AMP"],[0,"MEDIC"],[7,"VIRUS"]],[["N","AMP"],[9,"DRAIN"],[9,"AMP"]]],enrageFrom:6},
  /* a TIME BOMB on its three ATTACK wedges in turn (1, 5, 9: it sits out, then counts double); every third turn the wedge charged the turn before also holds TARGET ALL */
  defib:{nm:"DEFIB BANK",tier:"RACK",hp:10,sig:"VIRUS",layout:"PA CA PD CD PH CA PA CS PS CA PD CH",spins:[1,-2,2,3,-1],
    opening:[[],[[1,"BOMB"],["N","AMP"]]],loop:[[[5,"BOMB"],["N","AMP"]],[[9,"BOMB"],["N","AMP"]],[[1,"BOMB"],[9,"ALL"],["N","AMP"]]],enrageFrom:6},
  /* one THORNS card on each DEFEND every turn: the wedges they guard hold THORNS 1 on your turn. Its needles add CORRODE; its HEAL strips statuses (STERILE).
     v28 (designer 2026-12-10): from turn 3 one of your ATTACK wedges is NULL each turn (slot 0, 6, 0, ...); 13 health, one more AMP a turn */
  sterile:{nm:"STERILE FIELD",tier:"RACK",hp:13,sig:"CORRODE",pw:"STERILE",layout:"PA CD PD CA PH CA PA CD PS CH PD CA",spins:[2,1,-1,-2,3],
    opening:[[],[[1,"THORNS"],[7,"THORNS"],["N","AMP"]]],loop:[[[1,"THORNS"],[7,"THORNS"],["N","AMP"],[3,"AMP"],[0,"NULL"]],[[1,"THORNS"],[7,"THORNS"],["N","AMP"],[5,"CORRODE"],[5,"AMP"],[6,"NULL"]],[[1,"THORNS"],[7,"THORNS"],["N","AMP"],["N","AMP"],[3,"RANGE"],[11,"AMP"],[0,"NULL"]]],enrageFrom:6}
};
/* ===== joined2: twenty more enemies (J2.2). make_net.js puts this file into the copied fight engine, right after its own ENEMIES, and calls the x... functions below from the places listed in FW_EDITS.
   An enemy with a rule names it (rule) and has its state in s.x: flat, numbers and lists of numbers only, all of it on screen. For every other enemy s.x is null and nothing here does anything.
   Extra words of an enemy: say = its rule in one line; open = the wheel's next turns are known; the rest are the numbers of its rule. */
Object.assign(ENEMIES,{
  /* tier 1 */
  waiting:{nm:"WAITING ROOM",tier:"NORMAL",hp:11,sig:"VIRUS",rule:"waiting",sleep:[3,7,11],from:3,say:"Three of its wedges sleep. One wakes each turn, in the order shown: take them before they do.",
    layout:"PA CA PD CA PH CS PA CA PS CD PD CA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"],[1,"AMP"]]],loop:[[["N","AMP"],[3,"AMP"]],[["N","AMP"],[7,"AMP"]],[["N","AMP"],[11,"RANGE"]]],enrageFrom:8},
  belt:{nm:"SPECIMEN BELT",tier:"NORMAL",hp:13,sig:"MARK",rule:"belt",open:true,ahead:3,say:"The wheel always turns two steps the same way. The marks show where the needles land next.",
    layout:"PA CA CA PD PH CD PA CS CA PS PD CH",spins:[2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],["N","AMP"]],[["N","AMP"],[1,"RANGE"]],[["N","AMP"],[8,"MARK"]]],enrageFrom:8},
  night:{nm:"NIGHT SHIFT",tier:"NORMAL",hp:11,sig:"VIRUS",rule:"night",mul:2,say:"It attacks only every second turn, but twice as hard. Block then, hit it in between.",
    layout:"PA CA PD CD PH CA PA CH PS CA PD CS",spins:[2,-1,1,-2,3],opening:[[],[["N","AMP"]]],loop:[[[3,"RANGE"],[7,"AMP"]],[["N","AMP"],[5,"AMP"]],[[3,"AMP"],[7,"RANGE"]],[["N","AMP"],[1,"RANGE"]]],enrageFrom:8},
  /* tier 2 */
  transfusion:{nm:"TRANSFUSION LINE",tier:"NORMAL",hp:10,sig:"EXPOSED",rule:"transfusion",pairs:[[1,7],[5,11]],say:"Two pairs of wedges share their health when the turn ends: hurt both, or take one at once.",
    layout:"PA CA PD CD PH CA PA CA PS CH PD CA",spins:[1,-2,2,3,-1],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[5,"RANGE"]],[["N","AMP"],[11,"AMP"]]],enrageFrom:8},
  pill:{nm:"PILL DISPENSER",tier:"NORMAL",hp:11,sig:"WEAKENED",rule:"pill",weak:2,say:"You get a PILL each turn. Pay 1 energy to throw it out, or the marked wedge of yours is weakened by 2.",
    layout:"PA CA CS PD PH CA PA CD CA PS PD CH",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[8,"RANGE"]],[["N","AMP"],[5,"AMP"]]],enrageFrom:8},
  door:{nm:"ISOLATION DOOR",tier:"NORMAL",hp:10,sig:"JAM",rule:"door",door:1,say:"A door covers one of its wedges: nothing can target or hurt it. Each turn the door moves on to its next wedge.",
    layout:"PA CA PD CH PH CA PA CD PS CA PD CS",spins:[2,-1,1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[5,"AMP"]],[["N","AMP"],[9,"RANGE"]],[["N","AMP"],[1,"AMP"]]],enrageFrom:8},
  graft:{nm:"GRAFT LAB",tier:"NORMAL",hp:11,sig:"VIRUS",rule:"graft",grow:3,say:"When you take a wedge, the corp wedges right beside it grow 3 health. Mind the order.",
    layout:"PA CA CD CA PH PD PA CA CS CA PS PD",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[7,"RANGE"]],[["N","AMP"],[3,"AMP"],[9,"AMP"]]],enrageFrom:8},
  /* tier 3 */
  dish:{nm:"CULTURE DISH",tier:"NORMAL",hp:11,sig:"VIRUS",rule:"dish",grow:2,cap:8,say:"Every corp wedge you did not hurt this turn grows 2 health. Spread your damage.",
    layout:"PA CA PD CD PH CA PA CA PS CH PD CA",spins:[1,-2,2,3,-1],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[7,"AMP"]],[["N","AMP"],[5,"RANGE"],[11,"AMP"]]],enrageFrom:8},
  trial:{nm:"CLINICAL TRIAL",tier:"NORMAL",hp:13,sig:"EXPOSED",rule:"trial",say:"The first card you play each turn is copied onto the marked attacker, if it is one that sits on a wedge. Choose what you open with.",
    layout:"PA CA PD CA PH CD PA CS PS CA PD CH",spins:[2,1,-1,-2,3],opening:[[],[["N","AMP"],[1,"AMP"]]],loop:[[["N","AMP"],[3,"AMP"]],[["N","AMP"],[9,"AMP"]],[["N","AMP"],[1,"AMP"]]],enrageFrom:8},
  blood:{nm:"BLOOD BANK",tier:"NORMAL",hp:9,sig:"VIRUS",rule:"blood",bag:6,heal:3,say:"Each hit that hurts you fills the bag. When it is full, all corp wedges heal 3. Taking a HEAL wedge empties it.",
    layout:"PA CA PD CH PH CA PA CA PS CH PD CA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"],[1,"RANGE"]]],loop:[[["N","AMP"],[5,"RANGE"]],[["N","AMP"],[7,"RANGE"],[11,"AMP"]],[["N","AMP"],[1,"RANGE"]]],enrageFrom:8},
  centrifuge:{nm:"CENTRIFUGE",tier:"NORMAL",hp:10,sig:"MARK",rule:"centrifuge",open:true,ahead:3,say:"The wheel turns one step further every turn. The marks show where the needles land in the next three.",
    layout:"PA CA PD CA PH CD PA CA PS CS PD CA",spins:[1,2,3,4,5,6,7,8,9,10,11,12],opening:[[],[["N","AMP"],["N","AMP"]]],loop:[[["N","AMP"],["N","AMP"]],[["N","AMP"],["N","AMP"],[7,"RANGE"]],[["N","AMP"],["N","RANGE"]]],enrageFrom:8},
  codeblue:{nm:"CODE BLUE",tier:"NORMAL",hp:7,walls:[1,7],sig:"VIRUS",rule:"codeblue",back:5,say:"A wedge you take is revived at the end of the next turn, unless a wedge beside it is yours then.",
    layout:"PA CD CA CA CH PH PD CD CA CA PS PD",spins:[1,-2,2,3,-1],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[2,"AMP"]],[["N","AMP"],[8,"RANGE"]],[["N","AMP"],[3,"AMP"],[9,"AMP"]]],enrageFrom:8},
  billing:{nm:"BILLING ENGINE",tier:"NORMAL",hp:13,sig:"WEAKENED",rule:"billing",free:3,say:"Every card after your third in a turn adds 1 to each hit of its next attack.",
    layout:"PA CA PD CA PH CA PA CD PS CA PD CS",spins:[2,-1,1,3,-2],opening:[[],[["N","AMP"],[5,"AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[9,"AMP"]],[["N","AMP"],[3,"RANGE"]]],enrageFrom:8},
  /* elites */
  ironlung:{nm:"IRON LUNG",tier:"ELITE",hp:14,sig:"CORRODE",rule:"ironlung",say:"It breathes: one turn all damage to it is halved (rounded up), the next turn doubled.",
    layout:"PA CA PD CH PH CA PA CD PS CA PD CA",spins:[1,-2,3,2,-1],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],["N","AMP"]],[["N","AMP"],[5,"AMP"],[9,"AMP"]],[["N","AMP"],["N","AMP"],[1,"RANGE"]]],enrageFrom:7},
  rapid:{nm:"RAPID RESPONSE",tier:"ELITE",hp:24,sig:"VIRUS",rule:"rapid",step:5,say:"Each turn it claims the marked wedge of yours, unless that wedge has block when your side has acted.",
    layout:"PA CA PD PA PH PS CA PD PA CA PD PH",spins:[2,1,-1,-2,3],opening:[[],[["N","AMP"],[1,"AMP"]]],loop:[[["N","AMP"],[6,"AMP"]],[["N","AMP"],[9,"RANGE"],[9,"AMP"]],[["N","AMP"],[1,"AMP"],[6,"RANGE"]]],enrageFrom:7},
  nerve:{nm:"NERVE CENTER",tier:"ELITE",hp:9,walls:[2],sig:"JAM",rule:"nerve",head:2,boost:1,say:"While the corp holds its head wedge, all its other wedges act for 1 more. Go for it, or clear the way first.",
    layout:"PA CA CS CA PH PD PA CA PS CD PD CA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"]],[["N","AMP"],[7,"RANGE"]],[["N","AMP"],[11,"AMP"]]],enrageFrom:7},
  /* racks */
  culture:{nm:"CULTURE TANK",tier:"RACK",hp:14,sig:"VIRUS",rule:"culture",bud:3,ripe:2,say:"Each turn it splits off a bud onto the marked wedge of yours. Take the bud within two turns, or it becomes a full wedge.",
    layout:"PA PD CA CA PH PS PA PD CA CD PS PH",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"],[3,"AMP"]]],loop:[[["N","AMP"],[8,"AMP"]],[["N","AMP"],[2,"RANGE"]],[["N","AMP"],[3,"AMP"],[8,"VIRUS"]]],enrageFrom:6},
  overflow:{nm:"OVERFLOW WARD",tier:"RACK",hp:20,sig:"TOXIN",rule:"overflow",patient:6,step:7,ahead:3,say:"A patient arrives each turn at the marked place and takes that wedge, unless it has block when your side has acted.",
    layout:"PA CA PD PA PH CH PA CA PD PS CA PD",spins:[2,-1,1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[7,"AMP"]],[["N","AMP"],[1,"AMP"]],[["N","AMP"],[10,"RANGE"]]],enrageFrom:6},
  gene:{nm:"GENE VAULT",tier:"RACK",hp:9,sig:"MARK",rule:"gene",boost:1,say:"Wedges opposite each other act for 1 more while both are the corp's. Take one and the bond is broken.",
    layout:"PA CA PD CD PH CA PA CA PS CH PD CA",spins:[1,-2,2,3,-1],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[1,"AMP"]],[["N","AMP"],[5,"RANGE"]],[["N","AMP"],[7,"AMP"],[11,"AMP"]]],enrageFrom:6},
  consent:{nm:"CONSENT DESK",tier:"RACK",hp:9,sig:"WEAKENED",rule:"consent",half:3,pay:3,say:"COPAY: your first card each turn costs 1 more. At half its wedges it offers to lift that, for 3 health on all of them.",
    layout:"PA CA PD CD PH CA PA CS PS CA PD CA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"],[5,"AMP"]]],loop:[[["N","AMP"],["N","AMP"]],[["N","AMP"],[9,"AMP"]],[["N","AMP"],[1,"RANGE"],[11,"AMP"]]],enrageFrom:6}
});
/* the old enemies in one line each, for the same places on the screen */
{const L={intake:"No tricks: attackers, and VIRUS under its needles.",sepsis:"Its STATUS wedges double the VIRUS on you. Cleanse it, or take them first.",firebreak:"Three walls with double health. A wedge you take gives block to the next corp wedge on each side.",purge:"Its HEAL wedges also strip your statuses off its wedges.",strike:"Under a needle its attackers aim at your wedge with the most cards.",
  warden:"JAM under its needles, VIRUS from its STATUS wedge.",contra:"TOXIN: the next heal on a marked wedge of yours is damage.",scar:"Its DEFEND wedges give THORNS: whoever hits those wedges is hurt.",crash:"An attacker sits out a turn, then counts double.",sedate:"WEAKENED on all your wedges, every turn.",lifesup:"A wall with double health, two HEAL wedges, and it speeds up early.",
  isolation:"Two walls with double health, and JAM under its needles.",surgical:"MARK on your wedges, and its needles aim at the one with the most cards.",dialysis:"TOXIN on you, and it turns one of your ATTACK wedges into a HEAL.",defib:"Its attackers charge up in turn: each sits out, then counts double.",sterile:"THORNS on its wedges, CORRODE on yours, and one of your ATTACK wedges is switched off each turn.",autoclave:"A wedge that crosses a barrier loses its statuses and block; most cards stay. Outlined wedges seal as the turn ends, for the turns they show.",training:"A training wheel."};for(const k in L)ENEMIES[k].say=L[k]}
const beside=j=>[mod(j+1),mod(j-1)];
/* corp wedge order for ties: clockwise from the top needle */
const topFirst=s=>s.w.map((w,i)=>i).sort((a,b)=>pos(s,a)-pos(s,b));
/* what a wedge the corp took from you costs: a shield, or health (s.toll; at 0 the old 1). LAST LINE: the last shield gives block. HAIR TRIGGER, TWINSOUL: the first one lost costs twice */
const tollOf=s=>s.toll||1;
function loses(s,j){if(s.mode!=="block")return;const pip=()=>{if(s.ib>0){s.ib--;if(!s.ib&&s.pk.I_LASTLINE)for(const u of s.w)if(u.o==="P"){const g=gb(u,pn(s,"I_LASTLINE"));u.blk+=g;u.kb+=g}}else{s.integ=s.toll?Math.max(0,s.integ-s.toll):s.integ-1;if(s.integ<=0)s.down=true}};pip();if(s.pk.I_RECLAIM)s.fk["L"+j]=1;if((s.pk.I_HAIRTRIGGER||uq(s,"TWINSOUL"))&&!s.fk.hair){s.fk.hair=1;pip()}}
/* a wedge changes sides by a rule: one of yours costs what every lost wedge costs (with the old rule, toll 0, nothing); no card, status or block stays on it, and it acts from the next turn */
function turnOver(s,j,o,hp){const t=s.w[j],was=t.o;t.o=o;t.max=Math.max(hp,o==="P"?CFG.pHp:cHp(s));t.hp=hp;t.blk=t.kb=0;t.b=[];t.res={};for(const k in STATUSES)t.st[k]=0;t.fl=true;t.rf=t.cm=t.mir=t.hw=false;t.sto=[];t.sd=false;t.sr=t.ch=t.fu=0;t.dr=false;if(s.toll&&was==="P"&&o==="C")loses(s,j)}
const grow=(t,n)=>{t.hp+=n;t.max=Math.max(t.max,t.hp)};
/* the next wedge of yours from place c on, in steps around the wheel; never the operative's own */
const yoursFrom=(s,c,step)=>{for(let q=0;q<N;q++){const j=mod(c+q*step);const w=s.w[j];if(w.o==="P"&&!w.core)return j}return -1};
/* RAPID RESPONSE, OVERFLOW WARD: the place marked now and the ones after it, as the wheel stands */
const route=(s,k)=>{const E=ENEMIES[s.eid],out=s.x.at>=0?[s.x.at]:[];let c=s.x.cur;while(out.length<k){const j=yoursFrom(s,c,E.step);if(j<0)break;out.push(j);c=mod(j+E.step)}return out};
const nextPlace=s=>{const E=ENEMIES[s.eid],j=yoursFrom(s,s.x.cur,E.step);s.x.at=j;s.x.ok=0;if(j>=0)s.x.cur=mod(j+E.step)};
/* where CULTURE TANK's next bud goes: a wedge of yours right beside a full wedge of its own, clockwise from the last one */
const budAt=(s,c)=>{if(owned(s,"P")<=2)return -1;for(let q=0;q<N;q++){const j=mod(c+q);const w=s.w[j];if(w.o==="P"&&!w.core&&beside(j).some(x=>s.w[x].o==="C"&&!s.x.b.some(b=>b[0]===x)))return j}return -1};
/* CLINICAL TRIAL: the attacker that hits hardest this turn (all jammed: the one with the biggest hit; ties: clockwise from the top) */
const strongest=s=>{let best=-1,v=-1;for(const i of topFirst(s)){const w=s.w[i];if(w.o!=="C"||w.t!=="ATTACK"||w.fl)continue;const I=info(s,i);const q=I.acts*I.val*100+I.val;if(q>v){v=q;best=i}}return best};
/* the turns of an open wheel: [this turn's, the next one's, ...] */
const spinsOf=(s,k)=>{const sp=ENEMIES[s.eid].spins;return Array.from({length:k},(_,q)=>q===0&&s.anchor?0:sp[(s.turn-1+q)%sp.length])};
/* the health of a corp wedge as last looked at: what is missing since then is damage */
const know=(s,t,j)=>{if(!s.x.k)return;if(xr(s).know)xr(s).know(s,t,j);else s.x.k[j]=t.hp};
/* what the end of a turn did to the wheel, for the replay on the screen */
const tellEnd=(s,ev,was)=>{const fx=[];s.w.forEach((w,j)=>{if(w.hp!==was[j][0]||w.o!==was[j][1]){const f={j,d:0,b:0,h:w.hp-was[j][0]};if(w.o!==was[j][1])f.flip=w.o;fx.push(f)}});if(fx.length)ev.push({k:"rule",i:-1,fx,snap:s.lite?null:clone(s.w)})};
/* one entry per rule. start: the fight begins; turn: a turn begins; hand: your hand was drawn; phase: a side starts to act; end: SEND IT is over (both sides still own a wedge); taken: a wedge changed sides (was = whose it was);
   hurt: a corp wedge lost n health, returns what it really loses; hit: a wedge hit for n; first: before a card is played; card: after it; off: the wedge does nothing; amp, mul: more for its action; shut: nothing of yours reaches it; idle: why a wedge does nothing, in words; look: what the screen shows */
const LOOK=(hub,marks,more)=>Object.assign({hub,marks:marks||[],links:[],shade:[]},more);
const RULE={
  waiting:{start(s,E){s.x.z=E.sleep.filter(j=>s.w[j].o==="C").map((j,q)=>[j,E.from+q])},turn(s){s.x.z=s.x.z.filter(q=>q[1]>s.turn)},taken(s,t,j){s.x.z=s.x.z.filter(q=>q[0]!==j)},off:(s,i)=>s.x.z.some(q=>q[0]===i),idle:(s,i)=>"asleep: does nothing until turn "+s.x.z.find(q=>q[0]===i)[1],
    look:s=>LOOK(s.x.z.length?[s.x.z.length+" ASLEEP"]:["ALL AWAKE"],s.x.z.map(q=>[q[0],"WAKES IN "+(q[1]-s.turn),"jam",1]),{shade:s.x.z.map(q=>[q[0],"jam"])})},
  belt:{look:s=>LOOK(["NEXT TURN OF THE WHEEL "+turnTo(spinsOf(s,1)[0])],lands(s,ENEMIES[s.eid].ahead))},
  centrifuge:{look:s=>LOOK(["NEXT TURNS "+spinsOf(s,ENEMIES[s.eid].ahead).map(turnTo).join("  ")],lands(s,ENEMIES[s.eid].ahead))},
  night:{off:(s,i,ty)=>ty==="ATTACK"&&s.turn%2===1,idle:()=>"rests: attacks next turn, twice as hard",mul:(s,i,ty)=>ty==="ATTACK"&&s.turn%2===0?ENEMIES[s.eid].mul:1,look:s=>LOOK([s.turn%2?"RESTS · ATTACKS NEXT TURN":"ATTACKS NOW, TWICE AS HARD"],[],{shade:s.turn%2?s.w.map((w,i)=>i).filter(i=>s.w[i].o==="C"&&s.w[i].t==="ATTACK").map(i=>[i,"jam"]):[]})},
  transfusion:{end(s,E){for(const [a,b] of E.pairs){const u=s.w[a],v=s.w[b];if(u.o!=="C"||v.o!=="C")continue;const all=u.hp+v.hp;v.hp=Math.floor(all/2);u.hp=all-v.hp}},look:(s,E)=>{const l=E.pairs.filter(([a,b])=>s.w[a].o==="C"&&s.w[b].o==="C");return LOOK([l.length?"LINKED WEDGES SHARE HEALTH":"BOTH LINES CUT"],l.flatMap(p=>p.map(i=>[i,"LINE "+"AB"[E.pairs.indexOf(p)],"mark",1])),{links:l})}},
  pill:{start(s){s.x.at=pillAt(s)},turn(s){s.x.at=pillAt(s)},hand(s){s.hand.push("PILL")},end(s,E){const n=s.hand.filter(k=>k==="PILL").length;s.hand=s.hand.filter(k=>k!=="PILL");if(!n)return;const j=s.w[s.x.at]&&s.w[s.x.at].o==="P"?s.x.at:pillAt(s);const w=s.w[j];if(w&&!w.res.WEAKENED)w.st.WEAKENED=Math.min(CFG.stMax,w.st.WEAKENED+E.weak*n)},
    look:(s,E)=>LOOK([s.hand.includes("PILL")?"PILL IN HAND":"PILL THROWN OUT"],s.hand.includes("PILL")&&s.x.at>=0?[[s.x.at,"PILL W"+E.weak,"jam",1]]:[])},
  door:{start(s,E){s.x.at=nextCorp(s,E.door)},turn(s){s.x.at=nextCorp(s,s.x.at<0?0:mod(s.x.at+1))},shut:(s,j)=>s.x.at===j&&s.w[j].o==="C",
    look:s=>{const j=s.x.at,n=j<0?-1:nextCorp(s,mod(j+1));return LOOK([j<0?"NOTHING LEFT TO COVER":"DOOR SHUT"],j<0?[]:[[j,"DOOR","ink",0]].concat(n>=0&&n!==j?[[n,"DOOR NEXT","ink",1]]:[]),{shade:j<0?[]:[[j,"ink"]]})}},
  graft:{taken(s,t,j,was,E){if(was==="C")for(const x of beside(j))if(s.w[x].o==="C")grow(s.w[x],E.grow)},look:(s,E)=>LOOK(["TAKE ONE: +"+E.grow+" BESIDE IT"],s.w.map((w,i)=>i).filter(i=>s.w[i].o==="C"&&s.w[i].max>cHp(s)).map(i=>[i,"GREW "+(s.w[i].max-cHp(s)),"virus",1]))},
  dish:{start(s){s.x.k=s.w.map(w=>w.hp);s.x.h=[]},hurt(s,j,n){if(!s.x.h.includes(j))s.x.h.push(j);return n},end(s,E){s.w.forEach((w,j)=>{if(w.o==="C"&&!w.fl&&!s.x.h.includes(j)){const n=Math.min(E.grow,cHp(s)+E.cap-w.hp);if(n>0)grow(w,n)}});s.x.h=[];s.x.k=s.w.map(w=>w.hp)},
    look:(s,E)=>LOOK(["UNHURT WEDGES GROW "+E.grow+" (AT MOST "+(cHp(s)+E.cap)+")"],s.x.h.filter(j=>s.w[j].o==="C").map(j=>[j,"HURT","virus",1]))},
  trial:{first:s=>strongest(s),card(s,k,np,at){if(np!==1||CARDS[k].k!=="buff"||at<0)return;const w=s.w[at];if(w.o==="C"){w.b.push(k);s.x.got=at}},start(s){s.x.got=-1},turn(s){s.x.got=-1},
    look:s=>{if(s.x.got>=0)return LOOK(["COPIED THIS TURN"],s.w[s.x.got].o==="C"?[[s.x.got,"COPIED","bad",0]]:[]);if(s.tk.plays)return LOOK(["NOTHING COPIED THIS TURN"]);const j=strongest(s);return LOOK(["COPIES YOUR FIRST CARD"],j>=0?[[j,"COPY HERE","bad",1]]:[])}},
  blood:{start(s){s.x.bag=0;s.x.full=0},hit(s,t,own,n,E){if(own==="C"&&t.o==="P"&&n>0)s.x.bag=Math.min(E.bag,s.x.bag+1)},taken(s,t,j,was){if(was==="C"&&t.t==="HEAL")s.x.bag=0},end(s,E){if(s.x.bag<E.bag)return;s.x.bag=0;s.x.full=s.turn;s.w.forEach((w,j)=>{if(w.o==="C"&&healOn(s,w,E.heal)<0)brk(s,w,j,null)});s.q=[]},
    look:(s,E,fc)=>LOOK(["BAG "+s.x.bag+" OF "+E.bag+(fc&&fc.x&&fc.x.full===s.turn?" ›FULL: ALL HEAL "+E.heal:fc&&fc.x&&fc.x.bag!==s.x.bag?" ›"+fc.x.bag:"")],s.w.map((w,i)=>i).filter(i=>s.w[i].o==="C"&&s.w[i].t==="HEAL").map(i=>[i,"EMPTIES IT","drain",1]))},
  codeblue:{start(s){s.x.r=[]},taken(s,t,j,was){s.x.r=s.x.r.filter(q=>q[0]!==j);if(was==="C")s.x.r.push([j,s.turn+1])},end(s,E){for(const q of s.x.r.slice()){if(q[1]>s.turn)continue;s.x.r=s.x.r.filter(z=>z!==q);if(s.w[q[0]].o==="P"&&!s.w[q[0]].core&&!beside(q[0]).some(x=>s.w[x].o==="P"))turnOver(s,q[0],"C",E.back)}},
    look:s=>{const l=s.x.r.filter(q=>s.w[q[0]].o==="P"&&!beside(q[0]).some(x=>s.w[x].o==="P"));return LOOK([l.length?"REVIVED UNLESS ONE BESIDE IT IS YOURS":"NOTHING TO REVIVE"],l.map(q=>[q[0],q[1]>s.turn?"REVIVED +"+(q[1]-s.turn):"REVIVED NOW","bad",1]))}},
  billing:{start(s){s.x.bill=0;s.x.paid=0},card(s,k,np,at,E){if(np>E.free)s.x.bill++},amp:(s,i,ty)=>ty==="ATTACK"?s.x.bill:0,hit(s,t,own){if(own==="C")s.x.paid=1},end(s){if(s.x.paid)s.x.bill=0;s.x.paid=0},look:(s,E)=>LOOK([(s.tk.plays||0)<=E.free&&!s.x.bill?(E.free-(s.tk.plays||0))+" CARDS FREE":"BILL: +"+s.x.bill+" EACH HIT"])},
  ironlung:{start(s){s.x.k=s.w.map(w=>w.hp)},hurt:(s,j,n)=>s.turn%2?Math.ceil(n/2):n*2,look:s=>LOOK([s.turn%2?"BREATHES IN: HALF DAMAGE":"BREATHES OUT: DOUBLE DAMAGE","NEXT TURN: "+(s.turn%2?"DOUBLE":"HALF")],[],{shade:s.w.map((w,i)=>i).filter(i=>s.w[i].o==="C").map(i=>[i,s.turn%2?"block":"bad"])})},
  rapid:{start(s,E,opt){s.x.cur=0;s.x.at=-1;s.x.ok=0;if(opt&&opt.wait===0)nextPlace(s)},turn(s){nextPlace(s)},phase(s,o){if(o==="C"&&s.x.at>=0)s.x.ok=s.w[s.x.at].blk>0?1:0},end(s){const j=s.x.at;if(j<0||s.x.ok)return;const w=s.w[j];if(w.o!=="P"||w.core||owned(s,"P")<2)return;w.hp=0;brk(s,w,j,null)},
    look:s=>{const now=s.x.at>=0,l=route(s,2);return LOOK([now?"CLAIMS THE MARKED WEDGE NOW":"CLAIMS FROM TURN 2 ON"],l.map((j,q)=>[j,now&&!q?"CLAIMED":"CLAIM "+(now?"+1":"+"+(q+1)),"bad",now&&!q?0:1]))}},
  nerve:{start(s,E){s.x.on=s.w[E.head].o==="C"?1:0},taken(s,t,j,was,E){if(was==="C"&&j===E.head)s.x.on=0},amp:(s,i,ty,E)=>s.x.on&&i!==E.head&&ty!=="STATUS"?E.boost:0,look:(s,E)=>s.x.on?LOOK(["THE HEAD: +"+E.boost+" FOR ALL OTHERS"],[[E.head,"HEAD","bad",0]],{links:s.w.map((w,i)=>i).filter(i=>i!==E.head&&s.w[i].o==="C"&&s.w[i].t!=="STATUS").map(i=>[E.head,i])}):LOOK(["THE HEAD IS OUT"])},
  culture:{start(s){s.x.b=[];s.x.at=-1;s.x.at=budAt(s,0)},off:(s,i)=>s.x.b.some(q=>q[0]===i),idle:(s,i)=>"a bud: does nothing yet. Take it, or it is a full wedge when turn "+s.x.b.find(q=>q[0]===i)[1]+" ends",turn(s){s.x.at=budAt(s,s.x.at<0?0:mod(s.x.at+1))},taken(s,t,j,was){const q=s.x.b.find(z=>z[0]===j);if(!q)return;s.x.b=s.x.b.filter(z=>z!==q);if(was==="C"){t.hp=Math.max(t.hp,q[2]);t.max=Math.max(t.max,t.hp)}},
    end(s,E){for(const q of s.x.b.slice())if(q[1]<=s.turn){s.x.b=s.x.b.filter(z=>z!==q);const w=s.w[q[0]];w.max=cHp(s);w.hp=w.max}const j=s.x.at;if(j<0||s.w[j].o!=="P"||s.w[j].core||owned(s,"P")<=2)return;const had=s.w[j].hp;turnOver(s,j,"C",E.bud);s.w[j].max=E.bud;s.x.b.push([j,s.turn+E.ripe,had])},
    look:s=>LOOK([s.x.b.length?s.x.b.length+(s.x.b.length===1?" BUD":" BUDS"):"NO BUD YET"],s.x.b.map(q=>[q[0],"BUD "+(q[1]-s.turn+1),"virus",0]).concat(s.x.at>=0?[[s.x.at,"BUD HERE","virus",1]]:[]),{shade:s.x.b.map(q=>[q[0],"virus"])})},
  overflow:{start(s){s.x.cur=0;s.x.at=-1;s.x.ok=0;nextPlace(s)},turn(s){nextPlace(s)},phase(s,o){if(o==="C"&&s.x.at>=0)s.x.ok=s.w[s.x.at].blk>0?1:0},end(s,E){const j=s.x.at;if(j<0||s.x.ok)return;const w=s.w[j];if(w.o!=="P"||w.core||owned(s,"P")<2)return;turnOver(s,j,"C",E.patient)},
    look:(s,E)=>LOOK(["A PATIENT EACH TURN"],route(s,E.ahead).map((j,q)=>[j,q?"PATIENT +"+q:"PATIENT","drain",q?1:0]))},
  gene:{amp:(s,i,ty,E)=>s.w[mod(i+N/2)].o==="C"&&ty!=="STATUS"?E.boost:0,look:(s,E)=>{const l=[];for(let i=0;i<N/2;i++)if(s.w[i].o==="C"&&s.w[i+N/2].o==="C")l.push([i,i+N/2]);return LOOK([l.length?l.length+(l.length===1?" BOND":" BONDS")+": +"+E.boost+" EACH":"ALL BONDS BROKEN"],l.flatMap((p,q)=>p.map(i=>[i,"BOND "+"ABCDEF"[q],"mark",1])),{links:l})}},
  consent:{offers:(s,E)=>!!s.x.on&&(!!s.x.open||owned(s,"C")<=E.half),deal(s,E){s.x.on=0;for(const w of s.w)if(w.o==="C")grow(w,E.pay)},offerSay:(s,E)=>"LIFT COPAY: ITS WEDGES +"+E.pay,start(s){s.x.on=1;s.x.open=0},turn(s,E){if(owned(s,"C")<=E.half)s.x.open=1},cost:(s,k)=>s.x.on&&!s.tk.plays&&k!=="SURGE"?1:0,look:s=>LOOK([s.x.on?"COPAY: FIRST CARD +1":"COPAY LIFTED",s.x.on&&canDeal(s)?"IT OFFERS TO LIFT IT":""].filter(t=>t))}
};
const turnTo=n=>n?(n>0?"↻":"↺")+Math.abs(n):"HOLDS";
/* where the needles land in the next k turns of an open wheel */
function lands(s,k){const out=[];let r=s.rot;spinsOf(s,k).forEach((n,q)=>{r=mod(r+n);for(const p of NEEDLES)out.push([mod(p-r),"+"+(q+1),"block",q?1:0])});return out}
/* PILL DISPENSER: your ATTACK wedge with the most health (none: any wedge; ties: clockwise from the top) */
function pillAt(s){let b=-1;for(const atk of [true,false]){for(const i of topFirst(s)){const w=s.w[i];if(w.o==="P"&&!w.core&&(!atk||w.t==="ATTACK")&&(b<0||w.hp>s.w[b].hp))b=i}if(b>=0)break}return b}
/* ISOLATION DOOR: the corp wedge at c or the next one clockwise; none if only one is left, so that a fight can always be won */
function nextCorp(s,c){if(owned(s,"C")<2)return -1;for(let q=0;q<N;q++){const j=mod(c+q);if(s.w[j].o==="C")return j}return -1}

/* the hooks: each one is called from one or a few places of the engine */
const xr=s=>RULE[ENEMIES[s.eid].rule];
/* the fight begins. J2.13: with opt.wait 0 the corp acts from turn 1; else its wedges are jammed already, and one that would not act on turn 1 anyway keeps no JAM */
function xStart(s,opt){const E=ENEMIES[s.eid];if(!E.rule)return;s.x={};if(MORE[s.eid])s.x.off=offBits(s.eid,opt&&opt.held);const R=xr(s);if(R.start)R.start(s,E,opt);s.w.forEach((w,i)=>{if(w.o==="C"&&xOff(s,i,w.t))w.st.JAM=0})}
function xHand(s){if(s.x&&xr(s).hand&&!s.outcome)xr(s).hand(s)}
/* turned = the wheel did turn (not held by ANCHOR) */
function xTurn(s,turned){if(s.x&&xr(s).turn)xr(s).turn(s,ENEMIES[s.eid],turned)}
const xOff=(s,i,ty)=>!!xr(s).off&&xr(s).off(s,i,ty);
/* more for each action of corp wedge i: its rule, and the lever for enemy damage (ATTACKs and HEALs turned into damage) */
function xAmp(s,i,ty,ofs){let n=ofs&&ty!=="STATUS"?s.dmg:0;if(s.x&&xr(s).amp)n+=xr(s).amp(s,i,ty,ENEMIES[s.eid]);return n}
const xMul=(s,i,ty)=>xr(s).mul?xr(s).mul(s,i,ty):1;
const xShut=(s,j)=>!!s.x&&!!xr(s).shut&&xr(s).shut(s,j);
/* a corp wedge may have lost health since it was last looked at: the rule sees it, and may change how much */
function xFelt(s,t,j,fx){if(!s.x.k)return;if(xr(s).soak){xr(s).soak(s,t,j,fx);return}if(t.o==="C"&&t.hp<s.x.k[j]&&xr(s).hurt){const n=s.x.k[j]-t.hp,m=xr(s).hurt(s,j,n);t.hp=s.x.k[j]-m;if(fx&&fx.d===n)fx.d=m}s.x.k[j]=t.hp}
const xAll=s=>{if(s.x.k)s.w.forEach((w,j)=>xFelt(s,w,j))};
function xHit(s,t,j,own,n){xFelt(s,t,j);if(xr(s).hit)xr(s).hit(s,t,own,n,ENEMIES[s.eid])}
function xTaken(s,t,j,was){if(!xr(s).know)know(s,t,j);if(xr(s).taken)xr(s).taken(s,t,j,was,ENEMIES[s.eid])}
const xFirst=s=>xr(s).first&&!s.tk.plays?xr(s).first(s):-1;
function xCard(s,k,np,at,i){if(xr(s).card)xr(s).card(s,k,np,at,ENEMIES[s.eid],i)}
const xCost=(s,k)=>xr(s).cost?xr(s).cost(s,k):0;
function xPhase(s,o){xAll(s);if(xr(s).phase)xr(s).phase(s,o)}
function xEnd(s,ev){xAll(s);if(s.down||xBeaten(s)||!owned(s,"P")||!xr(s).end)return;const was=s.w.map(w=>[w.hp,w.o]);xr(s).end(s,ENEMIES[s.eid]);s.q=[];tellEnd(s,ev,was)}
/* a wedge nothing of yours reaches: whatever happened, its health is what it was */
const xFreeze=s=>{const l=[];s.w.forEach((w,i)=>{if(xShut(s,i))l.push([i,w.hp])});return l.length?l:null};
const xThaw=(s,F)=>{for(const [j,hp] of F)s.w[j].hp=Math.max(s.w[j].hp,hp)};
/* an offer you can take now, for no energy and no card. CONSENT DESK: once its wedges are down to half it stands until you take it */
const canDeal=s=>!!s.x&&!s.outcome&&!!xr(s).offers&&xr(s).offers(s,ENEMIES[s.eid]);
function deal(s){if(!canDeal(s))return false;xr(s).deal(s,ENEMIES[s.eid]);return true}
/* the offer in words: what you get and what it costs */
const offerSay=s=>canDeal(s)?xr(s).offerSay(s,ENEMIES[s.eid]):"";
/* what the screen shows of the rule: {hub: lines, marks: [[wedge, words, color, 0 filled | 1 dashed]], links: [[wedge, wedge]], shade: [[wedge, color]]}; fc = the forecast */
const look=(s,fc)=>s.x&&!s.outcome&&xr(s).look?xr(s).look(s,ENEMIES[s.eid],fc):null;
/* why wedge i does nothing, in words */
const idle=(s,i)=>s.x&&xr(s).idle?xr(s).idle(s,i):"";
/* the turn of the wheel is known beforehand */
const openWheel=s=>!!ENEMIES[s.eid].open;
/* ===== joined2: the bosses of the corp HQ beside AUTOCLAVE (J2.3). make_net.js puts this file into the copied fight engine, right after fw_rules.js. Each is an enemy with a rule of that kind (its state in s.x) and, in MORE, what BOSS.autoclave has: five abilities, each on unless its tier 3 site was won.
   s.x.ph = its phase, which never goes back; s.x.off = the abilities switched off, one bit each in the order of the list. */
const MORE={};
const offBits=(id,held)=>(held||[]).reduce((b,x)=>{const k=MORE[id].abilities.indexOf(MORE[id].sites[x]||x);return k<0?b:b|1<<k},0);
/* whether the boss still has ability k */
const can=(s,k)=>!(s.x.off>>MORE[s.eid].abilities.indexOf(k)&1);
/* LATE: every boss fight ends. From turn "from" on the operative loses 1 health whenever a turn ends, shields do not help. Enrage alone does not end a fight in which the corp has no attacker left or all of them are sealed. */
const LATE={from:40,cost:1};
function xLate(s,ev){if(ENEMIES[s.eid].tier!=="BOSS"||s.turn<LATE.from||s.down||s.mode!=="block"||(s.x?xBeaten(s):!owned(s,"C"))||!owned(s,"P"))return;s.integ-=LATE.cost;if(s.integ<=0){s.integ=0;s.down=true}ev.push({k:"late",i:-1,fx:[],snap:s.lite?null:clone(s.w)})}
/* why nothing of yours reaches wedge j */
const whyShut=(s,j)=>xr(s).shutSay||"behind the door";
/* the hooks only bosses use */
const xBeaten=s=>xr(s).beaten?xr(s).beaten(s):!owned(s,"C");
const xDeck=(s,d)=>s.x&&xr(s).deck?xr(s).deck(s,d,ENEMIES[s.eid]):d;
const xLess=s=>xr(s).less?xr(s).less(s):0;
const xSleeps=(s,i)=>!!xr(s).sleeps&&xr(s).sleeps(s,i);
const xOwn=(s,i,ty)=>xr(s).own?xr(s).own(s,i,ty,ENEMIES[s.eid]):0;
const xHeld=s=>xr(s).held?xr(s).held(s):0;
const xSts=(s,i,k)=>!!xr(s).sts&&xr(s).sts(s,i,k);
const xCan=(s,k,i)=>!!s.x&&!!xr(s).can&&xr(s).can(s,k,i);
const needles=s=>s.x&&s.x.nd&&s.x.nd.length?NEEDLES.concat(s.x.nd):NEEDLES;
/* health of the corp that is not on any wedge */
const apart=s=>s.x&&xr(s).beaten?s.x.hp:0;
/* the health of a pool for the middle of the wheel, now and after SEND IT */
const poolSay=(s,fc)=>!s.x||!xr(s).pool?"":" · "+xr(s).pool+" "+s.x.hp+(fc&&fc.x.hp!==s.x.hp?" ›"+fc.x.hp:"");
/* what a corp wedge counts for when health is added up: its own, or its part of a pool it shares */
const share=(s,j)=>s.x&&xr(s).share?xr(s).share(s,j):s.w[j].hp;
/* health the corp still has against what it began with, in thirds: the phase of a boss with a pool (a phase never goes back). Returns true when a new one begins */
function phaseOf(s,left,top){const p=left*3<=top?3:left*3<=top*2?2:1;if(p<=s.x.ph)return false;s.x.ph=p;return true}
/* a wedge of yours the rule takes: it costs what every lost wedge costs. Never the last one, never the operative's. Returns whether it was taken */
function seize(s,j){const w=s.w[j];if(w.o!=="P"||w.core||owned(s,"P")<2)return false;w.hp=0;brk(s,w,j,null);return w.o==="C"}

/* ---- THE BLOOM: one mass with one pool of health (x.hp of x.top) over all its wedges; every wedge of it shows the pool. x.b = its buds [wedge, turns to the bang (0: none), the turn it came]; they have health of their own.
   x.re = the wedges of yours it reaches for next, x.need = what each of them needs. x.k = the health as last looked at (see xFelt). */
Object.assign(ENEMIES,{bloom:{nm:"THE BLOOM",tier:"BOSS",hp:9,sig:"VIRUS",rule:"bloom",dense:2,bud:5,grow:1,cap:9,buds:[1,2,2],reach:[1,2,2],need:[8,10,12],feed:6,fuse:3,bang:10,rest:2,
  say:"One mass, one health. It divides, consumes, rests. A bud takes its health from the mass; taking the bud costs it no more. Mass 0: all is yours.",
  layout:"PD PA CS CA CD CH CA CS CD PH PA PA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"]],[[7,"VIRUS"]],[[3,"AMP"]]],enrageFrom:10}});
MORE.bloom={abilities:["MORE","FEED","SHORT","SHIELD","DEEP"],sites:{A3:"MORE",B3:"FEED",C3:"SHORT",D3:"SHIELD",E3:"DEEP"},
  names:{MORE:"ONE MORE BUD",FEED:"FULL MEAL",SHORT:"SHORT REST",SHIELD:"SHIELDED BUDS",DEEP:"DEEP REACH"},
  lines:{MORE:"each time it divides it makes one more bud",FEED:"a wedge it consumes heals it to full",SHORT:"it rests only every second time",SHIELD:"nothing can hurt a bud on the turn it appears",DEEP:"it also reaches for the wedge behind one it consumed"}};
const STEP={D:"DIVIDES",C:"CONSUMES",R:"RESTS"};
/* what it does when turn t ends (it rests all through its turn): D divide, C consume, R rest */
const stepAt=(s,t)=>can(s,"SHORT")?"DCDCR"[(t-1)%5]:"DCR"[(t-1)%3];
const bud=(s,j)=>s.x.b.find(q=>q[0]===j);
const massy=(s,j)=>s.w[j].o==="C"&&!bud(s,j);
const mass=s=>s.w.map((w,j)=>j).filter(j=>massy(s,j));
const level=s=>{for(const j of mass(s)){const w=s.w[j];w.hp=s.x.k[j]=s.x.hp;w.max=s.x.top}};
/* a wedge becomes part of the mass, or goes on being it */
const feed=(s,n)=>{s.x.hp=Math.min(s.x.top,s.x.hp+n);level(s)};
/* the wedges of the mass nearest to your ground, clockwise from the last bud; far = the farthest first */
function budPlaces(s,n,far){const mine=s.w.map((w,j)=>j).filter(j=>s.w[j].o==="P"),d=j=>Math.min(...mine.map(m=>Math.min(mod(m-j),mod(j-m))));const l=mass(s),by=l.slice().sort((a,b)=>d(a)-d(b)||mod(a-s.x.cur)-mod(b-s.x.cur));n=Math.max(0,Math.min(n,l.length-1));const out=by.slice(0,n);if(far&&n>1)out[n-1]=by[by.length-1];return out}
const budCount=s=>ENEMIES[s.eid].buds[s.x.ph-1]+(can(s,"MORE")?1:0);
/* the wedges of yours beside it (its buds count: they would wall it in) that it reaches for when it consumes next, clockwise from the last one */
function reaches(s){const E=ENEMIES[s.eid];const l=[];for(let q=0;q<N&&l.length<E.reach[s.x.ph-1];q++){const j=mod(s.x.at+q);if(s.w[j].o==="P"&&!s.w[j].core&&beside(j).some(x=>s.w[x].o==="C"))l.push(j)}s.x.re=l;s.x.need=E.need[s.x.ph-1]+s.dmg;if(l.length)s.x.at=mod(l[l.length-1]+1)}
function consume(s,j){const w=s.w[j];const h=w.hp;if(w.o!=="P"||h+w.blk>=s.x.need||!seize(s,j))return false;const E=ENEMIES[s.eid];s.x.hp+=h-CFG.flipHp;feed(s,can(s,"FEED")?s.x.top:s.x.ph>1?E.feed:0);return true}
/* the mass is dead: all of it is yours, and what budded off dies with it */
function wither(s){if(s.x.hp>0||!mass(s).length&&!s.x.b.length&&!owned(s,"C"))return;s.w.forEach((w,j)=>{if(w.o==="C")turnOver(s,j,"P",CFG.flipHp)});s.x.b=[]}
RULE.bloom={pool:"MASS",
  start(s,E){s.x.ph=1;s.x.cur=0;s.x.at=0;s.x.b=[];s.x.k=s.w.map(w=>w.hp);s.x.hp=s.x.top=Math.round(E.dense*s.w.reduce((a,w)=>a+(w.o==="C"?w.hp:0),0));level(s);reaches(s)},
  share:(s,j)=>massy(s,j)?s.x.hp/mass(s).length:s.w[j].hp,
  /* damage to any wedge of the mass comes off the pool, twice as much while it rests; what several wedges lost before anybody looked is added up */
  soak(s,t,j,fx){const E=ENEMIES[s.eid],R=stepAt(s,s.turn)==="R"?E.rest:1;let lost=0;for(const i of mass(s)){const n=s.x.k[i]-s.w[i].hp;if(n===0||s.x.k[i]===0&&s.x.hp>0)continue;lost+=n>0?n*R:n;if(i===j&&fx&&fx.d===n)fx.d=n*R}for(const q of s.x.b)s.x.k[q[0]]=s.w[q[0]].hp;if(lost){s.x.hp=Math.max(0,Math.min(s.x.top,s.x.hp-lost));level(s)}},
  /* a heal counts for the pool; what takes a wedge outright (health set to 0) takes that wedge and leaves the pool, unless the pool is down to 3 */
  know(s,t,j){if(!massy(s,j)){s.x.k[j]=t.hp;return}if(t.hp===0){if(s.x.hp<=CFG.execHp){s.x.hp=0;level(s)}s.x.k[j]=0}else if(t.hp>s.x.k[j])feed(s,t.hp-s.x.k[j]);else s.x.k[j]=t.hp},
  taken(s,t,j,was){if(was==="C"){s.x.b=s.x.b.filter(q=>q[0]!==j);if(s.x.hp<=0)wither(s)}else feed(s,CFG.flipHp)},
  phase(s){wither(s)},
  off:(s,i)=>stepAt(s,s.turn)==="R"&&massy(s,i),idle:()=>"rests: does nothing this turn, and takes double damage",
  shut:(s,j)=>can(s,"SHIELD")&&s.w[j].o==="C"&&s.x.b.some(q=>q[0]===j&&q[2]===s.turn),shutSay:"a bud on its first turn",
  turn(s){if(stepAt(s,s.turn)==="D")reaches(s)},
  end(s,E){const x=s.x;wither(s);if(!owned(s,"C"))return;
    for(const q of x.b.slice()){const w=s.w[q[0]];if(!q[1]){if(q[2]<=s.turn&&w.hp<E.cap+(cHp(s)-E.hp)){grow(w,E.grow);x.k[q[0]]=w.hp}continue}
      if(q[1]>1){q[1]--;continue}const j=[mod(q[0]+1),mod(q[0]-1)].find(i=>s.w[i].o==="P"&&!s.w[i].core);if(j===undefined)continue;
      const u=s.w[j],v=E.bang+s.dmg;if(v<=u.hp+u.blk||!seize(s,j)){u.hp=Math.max(1,u.hp-Math.max(0,v-u.blk))}const h=w.hp;x.b=x.b.filter(z=>z!==q);feed(s,h)}
    const k=stepAt(s,s.turn);
    if(k==="D"){const l=budPlaces(s,budCount(s),x.ph>2);for(const j of l){const w=s.w[j];const h=Math.min(E.bud+cHp(s)-E.hp,x.hp-1);if(h<1)break;x.b.push([j,x.ph>2?E.fuse:0,s.turn+1]);w.hp=w.max=x.k[j]=h;x.hp-=h;x.cur=mod(j+1)}level(s)}
    if(k==="C"){for(const j of x.re){const from=beside(j).find(i=>s.w[i].o==="C");if(from===undefined||!consume(s,j)||!can(s,"DEEP"))continue;const d=mod(j-from)===1?1:-1;const b=mod(j+d);if(s.w[b].o==="P"&&!s.w[b].core)consume(s,b)}x.re=[]}
    phaseOf(s,x.hp+x.b.reduce((a,q)=>a+s.w[q[0]].hp,0),x.top)},
  look(s,E,fc){const x=s.x,k=stepAt(s,s.turn),marks=[],n=fc&&fc.x&&fc.x.hp!==x.hp?" ›"+(fc.outcome==="win"?0:fc.x.hp):"";
    for(const q of x.b){const u=q[1]?"BANG "+(E.bang+s.dmg)+(q[1]>1?" IN "+(q[1]-1):" NOW"):can(s,"SHIELD")&&q[2]===s.turn?"NEW BUD, SHIELDED":"BUD";marks.push([q[0],u,"virus",0])}
    if(k==="D")for(const j of budPlaces(s,budCount(s),x.ph>2))marks.push([j,"BUDS","virus",1]);if(k!=="R")for(const j of x.re)if(s.w[j].o==="P")marks.push([j,"NEEDS "+x.need+(k==="C"?" NOW":" NEXT TURN"),"bad",k==="C"?0:1]);
    return LOOK(["MASS "+x.hp+" OF "+x.top+n+(mass(s).length>1?" ON "+mass(s).length+" WEDGES":""),"NOW IT "+STEP[k]+(k==="R"?": DAMAGE ×"+E.rest:""),"THEN "+STEP[stepAt(s,s.turn+1)]+", "+STEP[stepAt(s,s.turn+2)]],marks,{shade:x.b.map(q=>[q[0],"virus"]).concat(k==="R"?mass(s).map(j=>[j,"jam"]):[])})}
};

/* ---- TRIAGE: the wheel is yours but for a few patients; the corp HQ has its health beside it (x.hp of x.top) and 0 of that wins. x.q = the patients on their way [wedge, the turn whose end they land, 1 if readmitted], x.to = the last turn planned, x.cur = the wedge the last one was sent to.
   x.away = the wedges a TURN AWAY was played on this turn; x.old = wedges with a patient who was here before. A new phase begins behind what is already on its way, so nothing shown ever changes. */
Object.assign(ENEMIES,{triage:{nm:"TRIAGE",tier:"BOSS",hp:8,sig:"TOXIN",rule:"triage",hq:97,cards:6,least:1,hit:5,step:5,ahead:2,trickle:1,rush:3,every:3,quiet:1,mass:2,seal:8,virus:1,
  say:"Its patients land on your wedges. TURN AWAY those on their way: that hurts the corp HQ, twice as much if nobody lands. Block keeps them out, no more.",
  layout:"PA PD PH CA PS PA PA PD PH CS PA PA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"]],[["N","AMP"]],[["N","RANGE"]]],enrageFrom:10}});
MORE.triage={abilities:["WAVE","CONTACT","SHORTAGE","SEALED","RETURN"],sites:{A3:"WAVE",B3:"CONTACT",C3:"SHORTAGE",D3:"SEALED",E3:"RETURN"},
  names:{WAVE:"FULL WARDS",CONTACT:"CONTAGION",SHORTAGE:"SHORTAGE",SEALED:"SEALED IN",RETURN:"READMITTED"},
  lines:{WAVE:"one patient more in every wave",CONTACT:"patients spread virus two wedges far",SHORTAGE:"one TURN AWAY less in your deck",SEALED:"patients land with block",RETURN:"a patient you got rid of comes back once"}};
/* how many patients turn t ends with, as the phase is now */
function patients(s,t){const E=ENEMIES[s.eid],x=s.x,m=can(s,"WAVE")?1:0;return x.ph===1?E.trickle:x.ph===2?(t-x.from)%E.every?0:E.rush+m:E.mass+m}
/* sends patients out for the turns not planned yet: each to the next wedge of yours in steps of 5 nobody is on the way to */
function admit(s){const E=ENEMIES[s.eid],x=s.x;while(x.to<s.turn+(x.ph>2?1:E.ahead)){x.to++;for(let n=patients(s,x.to);n>0;n--)sendTo(s,x.to,0)}}
function sendTo(s,t,old){const E=ENEMIES[s.eid],x=s.x,busy=x.q.filter(q=>q[1]>=s.turn);if(owned(s,"P")-busy.length<2)return;for(let k=1;k<=N;k++){const j=mod(x.cur+k*E.step);if(s.w[j].o!=="P"||s.w[j].core||busy.some(q=>q[0]===j))continue;x.cur=j;x.q.push([j,t,old]);return}}
const due=s=>s.x.q.filter(q=>q[1]===s.turn);
/* what becomes of the patient due at wedge j: 0 turned away, else the health it lands with. Block on the wedge holds off as much of it */
const landing=(s,q)=>{const E=ENEMIES[s.eid],w=s.w[q[0]];return s.x.away.includes(q[0])?0:Math.max(0,cHp(s)-(w.o==="P"?w.blk:0))};
RULE.triage={pool:"HQ",
  start(s,E){const x=s.x;x.ph=1;x.from=0;x.q=[];x.to=0;x.cur=0;x.away=[];x.old=[];x.hp=x.top=Math.round(E.hq*cHp(s)/E.hp);admit(s)},
  beaten:s=>s.x.hp<=0,
  deck:(s,d,E)=>d.concat(Array(E.cards-(can(s,"SHORTAGE")?1:0)).fill("TURNAWAY")),
  /* a big deck must not bury them: fewer than E.least in a new hand, and the next ones come out of the draw pile, else the discard pile, on top of the hand */
  hand(s,E=ENEMIES[s.eid]){let n=s.hand.filter(k=>k==="TURNAWAY").length;for(const [l,at] of [[s.draw,l=>l.lastIndexOf("TURNAWAY")],[s.discard,l=>l.indexOf("TURNAWAY")]])for(let i=at(l);n<E.least&&i>=0;i=at(l)){s.hand.push(...l.splice(i,1));n++}},
  can:(s,k,i)=>k==="TURNAWAY"&&!!s.w[i]&&!s.x.away.includes(i)&&due(s).some(q=>q[0]===i),
  card(s,k,np,at,E,i){if(k==="TURNAWAY")s.x.away.push(i)},
  turn(s){s.x.away=[];s.x.q=s.x.q.filter(q=>q[1]>=s.turn);admit(s)},
  taken(s,t,j,was){const x=s.x,had=x.old.includes(j);x.old=x.old.filter(i=>i!==j);if(was==="C"&&!had&&can(s,"RETURN"))sendTo(s,s.turn+ENEMIES[s.eid].ahead,1)},
  end(s,E){const x=s.x,l=due(s);let in0=0;
    if(x.ph>1){const far=can(s,"CONTACT")?2:1,sick=s.w.map((w,j)=>j).filter(j=>s.w[j].o==="C");s.w.forEach((w,j)=>{if(w.o!=="P"||w.res.VIRUS)return;const n=sick.filter(i=>Math.min(mod(i-j),mod(j-i))<=far).length;if(n)w.st.VIRUS=Math.min(CFG.stMax,Math.max(w.st.VIRUS,E.virus+(n>1?1:0)))})}
    for(const q of l){const j=q[0],w=s.w[j],h=landing(s,q);if(!h)continue;in0++;if(w.o==="C"){grow(w,h);continue}if(s.down||!seize(s,j))continue;w.hp=w.max=h;if(can(s,"SEALED"))w.blk=w.kb=E.seal;if(q[2])x.old.push(j)}
    x.hp=Math.max(0,x.hp-x.away.length*(E.hit)*(in0?1:2));if(phaseOf(s,x.hp,x.top)&&x.ph===2)x.from=x.to+E.quiet+1},
  look(s,E,fc){const x=s.x,l=due(s),stay=l.filter(q=>landing(s,q)).length,n=x.away.length*E.hit*(stay?1:2),marks=[];
    for(const q of x.q){if(q[1]<s.turn)continue;const d=q[1]-s.turn,h=landing(s,q);marks.push(d?[q[0],(q[2]?"BACK ":"")+(d>1?"IN "+d+" TURNS":"NEXT TURN"),"drain",1]:h?[q[0],"PATIENT NOW, "+h,"bad",0]:[q[0],"TURNED AWAY","good",0])}
    return LOOK(["CORP HQ "+x.hp+" OF "+x.top+(n?" ›"+Math.max(0,x.hp-n):""),l.length?stay?stay+" LAND"+(stay>1?"":"S")+" NOW":"NOBODY LANDS: DAMAGE ×2":"QUIET THIS TURN"].concat(x.ph>1?["PATIENTS SPREAD VIRUS "+(can(s,"CONTACT")?"2 FAR":"TO THEIR NEIGHBORS")]:[]),marks,{shade:x.old.map(j=>[j,"jam"])})}
};

/* ---- INFORMED CONSENT: the fight opens with conditions on you, x.on, one bit each in the order of COND (the first five are its abilities; PAPERWORK no site takes away). x.of = the ones it will offer to lift, drawn at the start from those still on; x.nx = how many offers were made, x.next = the turn of the next, x.open = the condition on offer + 1.
   x.took = offers taken, x.owe = wedges still to be billed for them, x.bill = the billed wedges. */
const COND=["HANDS","COPAY","SEDATE","RINSE","RESTRAIN","PAPER"];
Object.assign(ENEMIES,{informed:{nm:"INFORMED CONSENT",tier:"BOSS",hp:14,sig:"WEAKENED",rule:"informed",ph2:6,ph3:3,offers:3,gap:2,bill:6,step:5,
  say:"It opens with conditions on you. Three times it offers to lift one. Each you accept gives the corp your weakest wedge when phase 3 starts.",
  layout:"PA CA PD PS CH CA PD CS CA PH CD PA",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"],[5,"RANGE"]],[["N","AMP"],[7,"WEAKENED"]],[["N","AMP"],[1,"AMP"]]],enrageFrom:14}});
MORE.informed={abilities:COND.slice(0,5),sites:{A3:"HANDS",B3:"COPAY",C3:"SEDATE",D3:"RINSE",E3:"RESTRAIN"},
  names:{HANDS:"SHORT HAND",COPAY:"COPAY",SEDATE:"SEDATION",RINSE:"RINSE",RESTRAIN:"RESTRAINT",PAPER:"PAPERWORK"},
  lines:{HANDS:"you draw one card less each turn",COPAY:"your first card each turn costs 1 more",SEDATE:"one of your wedges sleeps each turn",RINSE:"every turn ends with your statuses washed off the corp",RESTRAIN:"your wedges under a needle act once less",PAPER:"a FORM that does nothing takes a place in your hand"}};
const has=(s,k)=>!!(s.x.on>>COND.indexOf(k)&1);
/* the wedge that sleeps this turn; the last one never does */
function sedate(s){const x=s.x;x.sl=-1;if(!has(s,"SEDATE")||owned(s,"P")<2)return;for(let q=0;q<N;q++){const j=mod(x.cur+q*ENEMIES[s.eid].step);if(s.w[j].o==="P"&&!s.w[j].core){x.sl=j;x.cur=mod(j+ENEMIES[s.eid].step);return}}}
/* the wedge the next bill takes: yours with the least health, the first of equal ones; -1: none, it is your last */
function billed(s,but){let b=-1;if(owned(s,"P")<2)return-1;s.w.forEach((w,j)=>{if(w.o==="P"&&!w.core&&!(but||[]).includes(j)&&(b<0||w.hp<s.w[b].hp))b=j});return b}
const others=s=>s.w.some((w,j)=>w.o==="C"&&!s.x.bill.includes(j));
RULE.informed={
  start(s,E){const x=s.x,r={rng:Math.imul(s.seed,1597334677)|0},l=COND.map((k,i)=>i).filter(i=>!(x.off>>i&1));x.ph=1;x.on=l.reduce((b,i)=>b|1<<i,0);x.of=[];while(l.length&&x.of.length<E.offers)x.of.push(l.splice(Math.floor(rnd(r)*l.length),1)[0]);x.nx=0;x.next=0;x.open=0;x.took=0;x.owe=0;x.bill=[];x.cur=0;sedate(s)},
  less:s=>(has(s,"HANDS")?1:0)+(has(s,"PAPER")?1:0),
  hand(s){if(has(s,"PAPER"))s.hand.push("FORM")},can:()=>false,
  cost:(s,k)=>has(s,"COPAY")&&!s.tk.plays&&k!=="SURGE"&&k!=="FORM"?1:0,
  sleeps:(s,i)=>s.x.sl===i,
  held:s=>has(s,"RESTRAIN")?1:0,
  idle:()=>"asleep: does nothing this turn, no card and no help goes there",
  offers:s=>s.x.open>0,deal(s){const x=s.x;x.on&=~(1<<x.open-1);if(x.open-1===COND.indexOf("SEDATE"))x.sl=-1;if(x.open-1===COND.indexOf("PAPER"))s.hand=s.hand.filter(k=>k!=="FORM");x.open=0;x.took++;x.owe++;s.ens++},
  offerSay:s=>"LIFT "+MORE.informed.names[COND[s.x.open-1]]+": COSTS A WEDGE"+(s.toll?" AND "+s.toll+" HEALTH":"")+" IN PHASE 3",
  shut:(s,j)=>s.x.bill.includes(j)&&others(s),shutSay:"billed, it dies last",
  taken(s,t,j){s.x.bill=s.x.bill.filter(i=>i!==j)},
  turn(s,E){const x=s.x;sedate(s);if(x.nx<x.of.length&&x.ph>1&&(x.ph>2||s.turn>=x.next)){x.open=x.of[x.nx++]+1;x.next=s.turn+E.gap}},
  end(s,E){const x=s.x;x.open=0;s.hand=s.hand.filter(k=>k!=="FORM");
    if(has(s,"RINSE"))for(const w of s.w)if(w.o==="C")for(const k in STATUSES)if(!STATUSES[k].helps)w.st[k]=0;
    const n=owned(s,"C"),p=n<=E.ph3?3:n<=E.ph2?2:1;if(p>x.ph)x.ph=p;
    if(x.ph>2)while(x.owe>0){const j=billed(s);if(j<0)break;turnOver(s,j,"C",E.bill+cHp(s)-E.hp);x.bill.push(j);x.owe--}},
  look(s,E){const x=s.x,M=MORE.informed,marks=[],l=COND.filter(k=>has(s,k)).map(k=>M.names[k]);if(x.sl>=0)marks.push([x.sl,"ASLEEP","jam",1]);for(const j of x.bill)marks.push([j,others(s)?"BILLED: DIES LAST":"BILLED","bad",0]);
    if(x.owe&&owned(s,"C")<=E.ph3){const g=[];for(let k=0;k<x.owe;k++){const j=billed(s,g);if(j<0||owned(s,"P")-g.length<2)break;g.push(j);marks.push([j,"THE BILL","bad",1])}}
    const left=x.of.length-x.nx;
    return LOOK(["ON YOU: "+(l.join(", ")||"NOTHING"),x.open?"IT OFFERS TO LIFT "+M.names[COND[x.open-1]]+". PRICE: YOUR WEDGE WITH THE LEAST HEALTH GOES TO THE CORP WHEN PHASE 3 STARTS ("+E.ph3+" CORP WEDGES LEFT)"+(s.toll?" AND COSTS "+s.toll+" HEALTH":"")+", AND ENRAGE COMES A TURN SOONER. SEND IT DECLINES.":left?left+(left>1?" OFFERS":" OFFER")+" TO COME":"NO MORE OFFERS"].concat(x.owe?["YOU OWE "+x.owe+(x.owe>1?" WEDGES":" WEDGE")+(x.ph<3?" WHEN "+E.ph3+" OF ITS WEDGES ARE LEFT":"")]:[]),marks,{shade:x.sl>=0?[[x.sl,"jam"]]:[]})}
};

/* ---- HELIX: twelve wedges are six pairs, each wedge with the one straight across. A letter is what the wedge does: ATTACK fits STATUS, HEAL fits DEFEND. A fitting pair one side owns acts stronger, yours too; its STATUS wedges carry the boss's status by themselves. The letter is the wedge's own (w.t): a mode card for one turn changes the action, not the letter.
   plus = what an ability adds, by phase. x.nd = the needles more than three, x.nx = the turn the next one comes, x.rw = the letters it rewrites when this turn ends [wedge, letter, whose it was], x.cur = where it looks first, x.gv = the MUTATE cards that come with the next hand (one of each phase; the others are in the discard pile). x.k: see xFelt. */
const LETTER=["ATTACK","STATUS","HEAL","DEFEND"],FIT={ATTACK:"STATUS",STATUS:"ATTACK",HEAL:"DEFEND",DEFEND:"HEAL"};
Object.assign(ENEMIES,{helix:{nm:"HELIX",tier:"BOSS",hp:17,sig:"VIRUS",rule:"helix",ph2:7,ph3:5,two:1,three:2,plus:[5,10,20],slots:[2,6,10],gap:2,soon:1,muts:[["MUTA","MUTG","MUTC"],["MUTT","MUTA","MUTG"]],bare:2,
  say:"ATTACK and STATUS, HEAL and DEFEND straight across pair up, act stronger. Take or MUTATE one to break it, MODE does not. No corp pair: double damage.",
  layout:"PA PA CD CA CA CH PS PS CH CS CS CD",spins:[1,2,-1,3,-2],opening:[[],[["N","AMP"]]],loop:[[["N","AMP"]],[["N","AMP"],[7,"AMP"]],[["N","RANGE"]]],enrageFrom:6}});
MORE.helix={abilities:["TRIPLE","EARLY","TWICE","WIDE","SCARCE"],sites:{A3:"TRIPLE",B3:"EARLY",C3:"TWICE",D3:"WIDE",E3:"SCARCE"},
  names:{TRIPLE:"THIRD BOND",EARLY:"FAST SPLICING",TWICE:"DOUBLE EDIT",WIDE:"STRONG BONDS",SCARCE:"SCARCE SAMPLES"},
  lines:{TRIPLE:"its HEAL and DEFEND pairs act for 5 more, 10 and 20 in later phases",EARLY:"new needles come sooner",TWICE:"it changes the type of two wedges a turn",WIDE:"all its pairs act for 5 more, 10 and 20 in later phases",SCARCE:"you get one MUTATE card less each time"}};
const across=i=>mod(i+N/2);
/* wedge i is half of a fitting pair of side o */
const bonded=(s,i,o)=>s.w[i].o===o&&s.w[across(i)].o===o&&FIT[s.w[i].t]===s.w[across(i)].t;
const pairsOf=(s,o)=>{let n=0;for(let i=0;i<N/2;i++)if(bonded(s,i,o))n++;return n};
const bondOf=(s,i)=>{const E=ENEMIES[s.eid],cg=s.w[i].t==="HEAL"||s.w[i].t==="DEFEND";return cg?E.three:E.two};
/* what it rewrites next: first the misfits it owns whole, so that they fit again, then a letter of one of your fitting pairs, so that it does not */
function rewrites(s){const E=ENEMIES[s.eid],x=s.x;x.rw=[];if(x.ph<3)return;const n=can(s,"TWICE")?2:1,free=i=>!x.rw.some(q=>q[0]===i||q[0]===across(i));
  for(const o of ["C","P"])for(let q=0;q<N&&x.rw.length<n;q++){const i=mod(x.cur+q),t=s.w[i].t,f=s.w[across(i)].t;if(!free(i)||s.w[i].o!==o||s.w[across(i)].o!==o||s.w[i].core)continue;if(o==="C"?FIT[f]!==t:FIT[f]===t)x.rw.push([i,LETTER.indexOf(o==="C"?FIT[f]:LETTER[(LETTER.indexOf(t)+2)%4]),o==="C"?0:1])}
  if(x.rw.length)x.cur=mod(x.rw[x.rw.length-1][0]+1)}
RULE.helix={
  start(s,E){const x=s.x;x.ph=1;x.nd=[];x.nx=0;x.rw=[];x.gv=[];x.cur=0;x.k=s.w.map(w=>w.hp)},
  hand(s){s.hand.push(...s.x.gv);s.x.gv=[]},
  amp:(s,i,ty,E)=>!bonded(s,i,"C")||ty==="STATUS"?0:bondOf(s,i)+(can(s,"WIDE")?E.plus[s.x.ph-1]:0)+(can(s,"TRIPLE")&&bondOf(s,i)===E.three?E.plus[s.x.ph-1]:0),
  own:(s,i,ty)=>bonded(s,i,"P")&&ty!=="STATUS"?bondOf(s,i):0,
  sts:(s,i,k)=>k===ENEMIES[s.eid].sig&&s.w[i].t==="STATUS"&&bonded(s,i,s.w[i].o),
  hurt:(s,j,n)=>pairsOf(s,"C")?n:n*ENEMIES[s.eid].bare,
  can:(s,k,i)=>!!CARDS[k].to&&!!s.w[i]&&s.w[i].t!==CARDS[k].to,
  card(s,k,np,at,E,i){if(CARDS[k].to)s.w[i].t=CARDS[k].to},
  turn(s,E){const x=s.x;if(x.nx&&s.turn>=x.nx&&x.nd.length<E.slots.length){x.nd.push(E.slots[x.nd.length]);x.nx=s.turn+(can(s,"EARLY")?E.soon:E.gap)}},
  end(s,E){const x=s.x;for(const [i,l,o] of x.rw)if(s.w[i].o===(o?"P":"C")&&s.w[across(i)].o===s.w[i].o)s.w[i].t=LETTER[l];
    const n=owned(s,"C"),p=n<=E.ph3?3:n<=E.ph2?2:1;while(x.ph<p){x.ph++;const l=E.muts[x.ph-2];const g=l.slice(0,l.length-(can(s,"SCARCE")?1:0));x.gv.push(g[0]);s.discard.push(...g.slice(1));if(!x.nx)x.nx=s.turn+1}
    rewrites(s)},
  look(s,E){const x=s.x,links=[],marks=[],shade=[];for(let i=0;i<N/2;i++)for(const o of ["P","C"])if(bonded(s,i,o)){links.push([i,i+N/2]);for(const j of [i,i+N/2]){if(x.rw.some(q=>q[0]===j))continue;const n=o==="C"?RULE.helix.amp(s,j,s.w[j].t,E):RULE.helix.own(s,j,s.w[j].t);marks.push([j,n?"PAIR +"+n:"PAIR "+E.sig,o==="C"?"corp":"you",1])}}
    for(const [i,l,o] of x.rw)if(s.w[i].o===(o?"P":"C"))marks.push([i,"BECOMES "+LETTER[l],"bad",0]);
    const n=pairsOf(s,"C"),d=x.nx-s.turn;return LOOK([n?"ITS FITTING PAIRS: "+n:"NO FITTING PAIR: DAMAGE TO IT ×"+E.bare].concat(x.nx&&x.nd.length<E.slots.length?["ONE MORE NEEDLE "+(d>1?"IN "+d+" TURNS":"NEXT TURN")]:x.ph<2?["MORE NEEDLES FROM PHASE 2 ON"]:[],x.ph<3?["CHANGES WEDGE TYPES FROM PHASE 3 ON"]:[]),marks,{links,shade})}
};

/* ---- what the screen says before a move (J2.8): why something is refused, what a play would add, what a hit comes to. Nothing here changes a fight. ---- */
/* what n damage to corp wedge j comes to under the enemy's rule as it stands now */
function felt(s,j,n){const w=s.w[j];if(!s.x||!w||w.o!=="C")return n;const R=xr(s);if(R.hurt)return R.hurt(clone(s),j,n);return s.eid==="bloom"&&massy(s,j)&&stepAt(s,s.turn)==="R"?n*ENEMIES.bloom.rest:n}
/* why no card of yours and no help goes on wedge i, or "" */
const closed=(s,i)=>{const w=s.w[i];return w.sl>0?"This wedge is SEALED: nothing goes there.":xShut(s,i)?"Nothing goes there this turn: "+whyShut(s,i)+".":s.x&&xSleeps(s,i)?"This wedge is asleep: no card and no help goes there.":""};
/* how long a helper still rests, the fight at hand counted */
const restSay=n=>n+" more "+(n===1?"fight":"fights");
/* why helper id cannot help on wedge i, or "" */
function whyHelp(s,id,i){if(canAssist(s,id,i))return"";if(guideStep(s))return"This fight shows you another move first.";const H=helperOf(s,id),w=s.w[i];if(!(id in s.as)||!w)return"Nobody of that name helps here.";if(s.outcome)return"The fight is over.";if((s.as[id]||0)<1)return H.rest?id+" RESTS: "+restSay(H.rest)+".":H.pause?id+" has helped in this fight and rests for the next "+restSay(H.pause).replace(" more","").replace(/^1 /,"")+".":id+" has no help left in this fight.";
  const c=closed(s,i);if(c)return c;if(w.o!==ASSIST[H.c].tg)return id+({GUNNER:" shoots corp wedges only.",SAPPER:" puts a charge on corp wedges only.",HACKER:" jams corp wedges only.",FIXER:" gives block to your wedges only."})[H.c];
  if(H.c==="SAPPER"&&w.ch>0)return"There is a charge on this wedge already: "+w.ch+". One a wedge at a time.";if(H.c==="HACKER"&&w.res.JAM)return"This wedge cannot be jammed this turn.";return id+" cannot help there."}
/* why card h of the hand cannot be played on wedge i (-1: on none), or "" */
function whyPlay(s,h,i){if(canPlay(s,h,i))return"";const k=s.hand[h],c=CARDS[k],w=s.w[i];if(s.outcome)return"The fight is over.";if(guideStep(s))return"This fight shows you another move first.";if(!k)return"No such card in your hand.";const nm=cname(k);if(costOf(s,k)>s.en)return nm+" costs "+costOf(s,k)+" energy, you have "+s.en+".";
  if(!needsWedge(k))return i>=0?nm+" goes on no wedge: play it by itself.":nm+" is in play already.";if(!w)return nm+" needs a wedge.";const z=closed(s,i);if(z)return z;
  if(k==="TURNAWAY")return"No patient is on the way to this wedge.";if(k==="PILL")return"Click the card itself to throw it out.";if(c.bs)return c.to&&w.t===c.to?"This wedge is "+(/^[AEIOU]/.test(c.to)?"an ":"a ")+c.to+" already.":nm+" does not go on this wedge.";
  if(CONV[k]){if(w.sd)return"The corp changed this wedge already this turn.";if(w.t===CONV[k])return"This wedge is "+(/^[AEIOU]/.test(CONV[k])?"an ":"a ")+CONV[k]+" already."}
  if(c.k==="buff"||c.tg===1){if(w.o!=="P")return nm+" goes on one of your wedges"+(c.st?": its action then puts "+nm+" on the wedges it reaches.":".");if(c.only&&w.t!==c.only)return nm+" goes on your "+c.only+" wedges only.";if(k==="TRIAGE")return"This wedge has full health.";if(k==="HARDWIRE")return"This wedge has HARDWIRE already.";if(k==="FIRENOW")return"This wedge just changed sides: it acts from the next turn on.";if(k==="OVERDRAW")return"This wedge has too little health to pay for it."}
  if(c.tg==="N")return"The wheel cannot bring this wedge under a needle: it is not "+(s.pk.I_LONGNUDGE?"one or two steps":"one step")+" away from one.";if(w.o!=="C")return nm+" goes on a corp wedge.";
  if(c.tg==="X")return nm+" takes only a corp wedge with less than "+CFG.execHp+" health.";if(c.tg==="H")return"This wedge has no HAYWIRE.";if(c.tg==="T")return nm+" goes only on a THREAT wedge, a corp wedge under a needle.";return nm+" cannot be played on this wedge."}
/* what a card that may be played on wedge i would not do there, as the wheel stands, or "". Found by playing it on a copy: a second one of a kind that changes nothing, an action that reaches nobody */
function idlePlay(s,h,i){const k=s.hand[h],w=s.w[i];if(!w||CARDS[k].k!=="buff"||!canPlay(s,h,i))return"";const z=clone(s);z.lite=true;const wheel=(q,own)=>JSON.stringify(q.w.map((u,j)=>{const b=u.b.slice();if(own&&j===i){const at=b.lastIndexOf(k);if(at>=0)b.splice(at,1)}return[u.o,u.hp,u.max,u.blk,u.kb,u.st,u.res,b,u.t,u.sd,u.hw,u.ch,info(q,j)]}));
  play(z,h,i);if(w.b.includes(k)&&wheel(s)===wheel(z,1))return cname(k)+" does nothing more here: this wedge has it already.";const a=info(s,i),b=info(z,i);if(w.o!=="P"||!b.acts||b.idle)return w.o==="P"&&b.acts&&b.idle?"It does nothing yet: a STATUS wedge needs a status card first.":"";
  if(!b.tg.length)return b.aim?"It would do nothing: "+(b.ofs?"no corp wedge":"no other wedge of yours")+" is under a needle now.":a.tg.length?"It would reach nobody.":"";return""}
/* what is added to every hit or block of wedge i beyond the number of info: {n: always, may: talents and implants that add to some of its hits} */
function added(s,i,I){const w=s.w[i];if(w.o!=="P")return{n:0,may:[]};return{n:(I.t==="DEFEND"?pn(s,"W_PATCH")+pn(s,"I_BLASTDOORS"):0)+(I.fs||0)+(I.fo&&I.broke||0),may:(I.t==="ATTACK"?["W_EDGE","DMG","SKEET","TANK","FAR","SCOPE","RESON","I_HOLLOWPOINT","I_MARKSMAN","STEADY","REDLINE"]:["STEADY","REDLINE"].concat(I.t==="HEAL"?"DEEP":[])).filter(k=>s.pk[k])}}
/* the turn a jammed corp wedge acts again at the latest, as long as nobody jams it again; 0 where the enemy's rule or a seal may keep it still as well */
const wakes=(s,i)=>{const w=s.w[i],I=info(s,i);return w.o!=="C"||!(w.st.JAM>0)||s.bz||s.x&&xr(s).off?0:s.turn+(w.st.JAM<I.times?0:1+w.st.JAM-I.times)};
/* what the help of id comes to: on wedge i, with its block, EXPOSED and the enemy's rule; and on the wedges it may go on, before any of these but the rule: [least, most] */
const helpHit=(s,id,i)=>{const H=helperOf(s,id),w=s.w[i];return H.c==="GUNNER"?felt(s,i,Math.max(0,H.n+ex(w)-w.blk)):H.c==="SAPPER"?felt(s,i,H.n+ex(w)):H.n};
const helpSpan=(s,id)=>{const H=helperOf(s,id);if(H.c!=="GUNNER"&&H.c!=="SAPPER")return[H.n,H.n];const l=s.w.map((w,j)=>j).filter(j=>canAssist(s,id,j)).map(j=>felt(s,j,H.n));return l.length?[Math.min(...l),Math.max(...l)]:[H.n,H.n]};
/* ---- J2.12: talents. Those of level 2 change what the one signature card of a class does (FOLLOW-UP, BLAST, JAM, REFLECT), on every type of wedge; two new majors stand here too. With none of them a fight is what it was: nothing here is kept in a state unless it is needed.
   State of theirs: s.tl = the talent of level 2 of whoever runs; on a wedge jm = how much of its JAM came from a changed card, fs = what is stored for its next action, ft = what is stopped by its block is stored (1), the statuses too (2), what its block stops is paid (4), the statuses too (3), pd = credits it paid this turn, cw = healed to full in the last turn. */
const TAL=["W_DEADSHOT","RANGEFINDER","VETHANDS","W_WRECK","SHRAPNEL","CQB","STATIC","SWARMTAC","W_GHOST","W_FOREMAN","OVERSEER","HAGGLE"];
for(const k of TAL)PERKS[k]={nm:k,kind:"SIGNATURE",st:"FIGHT",n:0,line:"",hook:{trigger:"",filters:[]},n2:0};
/* their numbers: SHRAPNEL, CLOSE QUARTERS, RANGE FINDER: added to what it does; VETERAN HANDS: how many repeats are at full strength; FOREMAN: times what block stopped; HAGGLER: so much stopped by block pays one credit, most: credits a fight; WRECKER: 1 = an ATTACK uses up the block of your own wedges in reach too; SWARM TACTICS: more on every hit than MARK; OVERSEER: more goes back. n2 of FOREMAN and HAGGLER: 1 = an ATTACK does not add its own block to its hit. All measured with bal_talents.js */
Object.assign(PERKS.SHRAPNEL,{n:8});Object.assign(PERKS.RANGEFINDER,{n:1});Object.assign(PERKS.SWARMTAC,{n:5});Object.assign(PERKS.VETHANDS,{n:1});Object.assign(PERKS.W_FOREMAN,{n:3});Object.assign(PERKS.HAGGLE,{n:3,most:6});Object.assign(PERKS.OVERSEER,{n:2}),Object.assign(PERKS.CQB,{n:1});Object.assign(PERKS.W_WRECK,{n:1});
PERKS.W_LINES={nm:"EXPOSED LINES",kind:"MAJOR",st:"FIGHT",n:2,line:"A debuff you put on a corp wedge that already has another one counts double.",hook:{trigger:"",filters:[]},n2:0};
PERKS.W_COUNTER={nm:"COUNTERWEIGHT",kind:"MAJOR",st:"FIGHT",n:1,line:"A wedge of yours that was healed to full health this turn acts once at the start of your next turn, before you play.",hook:{trigger:"",filters:[]},n2:0};
const keep=(w,k,n)=>{if(n>0)w[k]=n;else delete w[k]};
/* the JAM on a wedge that came from a changed card */
const jmOf=w=>Math.min(w.jm||0,w.st.JAM);
/* SWARM TACTICS: such a wedge counts as marked for every hit of yours */
const swarmed=(s,t)=>s.tl==="SWARMTAC"&&t.o==="C"&&jmOf(t)>0;
/* GHOST: whom the action of a jammed corp wedge reaches: its own side, whatever it does */
const turned=(s,i,I)=>reachOf(s,i,I.reach,I.ofs,I.all);
const nears=(s,i,o)=>reachOf(s,i,1,s.w[i].o===o,false);
/* what is left of a wedge's own when it changes sides */
function xClean(t){delete t.jm;delete t.fs;delete t.ft;delete t.cw;delete t.pd}
/* what the marker on a wedge and the resolver read: the changed card on a wedge of yours, a changed JAM on a corp wedge */
function xTal(s,i,R){const w=s.w[i];
  if(w.o==="C"){const j=jmOf(w);if(j>0&&s.tl!=="STATIC"&&R.acts!==undefined){if(!w.fl&&!R.bomb&&!w.sl&&!R.off&&R.t!=="NULL")R.acts=Math.max(0,R.times-(w.st.JAM-j));if(s.tl==="W_GHOST"&&R.ofs&&w.st.JAM===j){R.gh=true;R.tg=turned(s,i,R)}}return R}
  if(w.fs>0&&(R.t!=="STATUS"||R.sts.length))R.fs=w.fs;
  if(!R.sg)return R;R.tl=s.tl;
  if(s.tl==="SHRAPNEL"){const own=Math.max(0,Math.min(CFG.blastMax+R.shot,Math.max(0,R.tg.length-1)));R.blast-=own;R.val=Math.max(0,R.val+(R.shot-own+PERKS.SHRAPNEL.n)*(R.armed?2:1));const foe=R.t==="ATTACK"||R.t==="STATUS"||R.drain,on=[];s.w.forEach((x,j)=>{if(x.o!=="C")return;const q=info(s,j);if(!q.acts||q.idle)return;if(foe)on.push(j);else for(const y of q.tg)if(s.w[y].o==="P"&&!on.includes(y))on.push(y)});R.tg=on.sort((a,b)=>a-b)}
  if(s.tl==="W_WRECK"&&!R.hay){const l=R.ofs?R.tg:reachOf(s,i,R.reach,false,R.all);R.broke=l.reduce((a,j)=>a+(s.w[j].o==="C"?s.w[j].blk:0),0);if(!R.ofs)R.fo=l;if(R.ofs&&R.t!=="STATUS"&&PERKS.W_WRECK.n){R.own=reachOf(s,i,R.reach,true,R.all).concat(i)}/* what your DEFEND wedges put up first is not up yet: the forecast shows it */if(R.t==="STATUS")R.idle=R.idle&&!R.broke}
  if(s.tl==="CQB"&&!R.hay){R.val+=PERKS.CQB.n*(R.armed?2:1);R.fo=reachOf(s,i,R.reach,R.t!=="DEFEND",R.all);if(R.t==="STATUS")R.idle=R.idle&&!R.fo.length}
  return R}
/* before an action: who it reaches with the changed card (tg is changed in place) and what becomes of its number: (number * mul) + add. rpt = 0, or which repeat this is */
function xAim(s,i,I,tg,rpt,late){const w=s.w[i],T=I.t,L={tl:"",mul:1,add:0,foe:T==="ATTACK"||T==="STATUS"||I.drain};if(w.o!=="P"||s.w[i].st.HAYWIRE>0&&!w.fs)return null;
  if(w.fs>0&&(T!=="STATUS"||I.sts.length)){L.add+=w.fs;delete w.fs}
  if(!I.tl||w.st.HAYWIRE>0)return L.add?L:null;L.tl=I.tl;const put=l=>{tg.length=0;tg.push(...l)},ok=j=>(s.w[j].o==="C")===L.foe&&!s.w[j].sl&&j!==i&&!(L.foe&&xShut(s,j));
  if(L.tl==="W_DEADSHOT"&&rpt&&tg.length>1){const n=tg.length,b=tg.slice().sort((x,y)=>s.w[x].hp-s.w[y].hp||x-y)[0];put([b]);if(T==="STATUS")L.add+=n-1;else L.mul=n}
  if(L.tl==="RANGEFINDER"&&rpt){const l=s.w.map((_,j)=>j).filter(j=>pointed(s,j)&&ok(j));if(l.length)put(l);L.add+=PERKS.RANGEFINDER.n}
  if(L.tl==="VETHANDS"&&rpt>PERKS.VETHANDS.n)L.add-=rpt-PERKS.VETHANDS.n;
  if(L.tl==="SHRAPNEL")put(s.w.map((_,j)=>j).filter(j=>(L.foe?s.ac:s.hu)&&(L.foe?s.ac:s.hu)[j]&&(ok(j)||j===i&&!L.foe)));
  if(L.tl==="W_WRECK"&&!L.foe)for(const j of I.fo||[])L.add+=xBreak(s.w[j]);
  if(L.tl==="W_WRECK"&&L.foe)for(const j of I.own||[]){const t=s.w[j];if(t.o==="P"){L.add+=t.blk;t.blk=0;t.kb=0}}
  L.rk=I.reflect&&!!PERKS[L.tl].n2;return L}
const xNum=(L,v)=>Math.max(0,v*L.mul+L.add);
/* WRECKER: the block of a corp wedge breaks; how much it was */
function xBreak(t){if(t.o!=="C")return 0;const b=t.blk;t.blk=0;t.kb=0;return b}
/* before one wedge is touched */
function xPre(s,i,I,L,j,fx){const w=s.w[i],t=s.w[j];
  if(L.tl==="W_WRECK"&&I.t==="STATUS"){const b=xBreak(t);if(b){const d=b+ex(t);t.hp-=d;fx.push({j,d,b:0,wr:1})}}
  if(L.tl==="STATIC"&&!L.foe&&s.jq&&I.sts.includes("JAM")&&t.st.JAM>0)s.jq.push(j);
  if(L.tl==="OVERSEER"&&I.reflect){const from=I.t==="ATTACK"?w:I.t==="HEAL"?t:null,to=I.t==="ATTACK"?j:I.t==="HEAL"?nears(s,j,"C")[0]:-1;if(from&&to>=0&&s.w[to].o==="C")for(const k of STAT)if(from.st[k]>0&&STATUSES[k]&&!STATUSES[k].helps){const n=from.st[k];from.st[k]=0;applySt(s,s.w[to],k,n,w)}}}
/* a JAM of the card landed on corp wedge t, which had was of it before */
function xJammed(s,t,was){if(t.o==="C"&&(s.tl==="STATIC"||s.tl==="SWARMTAC"||s.tl==="W_GHOST"))keep(t,"jm",(t.jm||0)+Math.max(0,t.st.JAM-was))}
/* a wedge that holds a changed JAM is about to act: what it acts with, or I itself when it skips */
function xJam(s,w,i,I){if(w.jm>w.st.JAM)keep(w,"jm",w.st.JAM);if(!w.jm||w.st.JAM>w.jm)return I;keep(w,"jm",w.jm-1);if(s.tl==="STATIC"){if(s.jq)s.jq.push(i);return I}
  w.st.JAM--;ovr(s,w,i);return Object.assign({},I,s.tl==="W_GHOST"&&I.ofs?{gh:1}:{})}
/* REFLECT on a DEFEND: what the guarded wedge does with what its block stops */
function xGuard(s,L,t){if(L.tl==="W_FOREMAN")t.ft=1;else if(L.tl==="HAGGLE")t.ft=4;else{t.rf=true;if(L.tl==="OVERSEER")t.mir=true}}
/* HEAL with REFLECT: more health than was needed */
function xOver(L,t,n){if(L&&L.tl==="W_FOREMAN")t.fs=(t.fs||0)+n;else t.blk+=gb(t,n);if(L&&L.tl==="HAGGLE")t.ft=4}
/* after the wedges are done: what the wedge itself keeps up, and the other side of CLOSE QUARTERS */
function xDone(s,i,I,L,v,hit,fx){const w=s.w[i];if(w.o!=="P")return;
  if(I.reflect){if(I.t==="ATTACK"){if(L.tl==="W_FOREMAN")w.ft=1;if(L.tl==="HAGGLE")w.ft=4}if(I.t==="STATUS"){w.mir=L.tl!=="W_FOREMAN"&&L.tl!=="HAGGLE";if(L.tl==="W_FOREMAN")w.ft=2;if(L.tl==="HAGGLE")w.ft=3;if(L.tl==="OVERSEER")w.rf=true}}
  if(L.tl==="CQB"){const n=I.t==="STATUS"?1+v:v;for(const j of I.fo||[]){const t=s.w[j];if(w.o!=="P"||w.hp<=0)break;if(I.t==="DEFEND"){if(t.o==="C")hit(j,n,0)}else if(t.o==="P"){const g=gb(t,n);t.blk+=g;fx.push({j,blk:g})}}}}
/* block of a wedge stopped b */
const xStop=(s,t,b)=>{if(b<=0)return;if(t.ft>2)xPay(s,t,b);else t.fs=(t.fs||0)+b*PERKS.W_FOREMAN.n};
/* HAGGLER: n stopped are paid for, one credit for every so many of the fight, up to its limit. fk.hag = how many so far */
function xPay(s,t,n){const P=PERKS.HAGGLE,was=paid(s);s.fk.hag=Math.min(P.n*P.most,(s.fk.hag||0)+n);const d=paid(s)-was;if(d>0){s.cred+=d;t.pd=(t.pd||0)+d}}
const paid=s=>Math.floor((s.fk.hag||0)/PERKS.HAGGLE.n);
/* a status thrown at a wedge that stops them: stored, or paid for */
const xCatch=(s,t,n)=>{if(t.ft===2)t.fs=(t.fs||0)+n;else xPay(s,t,n)};
/* who acted, and whom they touched: what SHRAPNEL goes off at */
function xNote(s,i,own,fx){if(own!=="C")return;s.ac[i]=1;for(const f of fx)if(f.j!==i)s.hu[f.j]=1}
/* SEND IT begins and ends */
function xBegin(s){s.jq=[];s.ac={};s.hu={};if(s.pk.W_COUNTER)s.h0=s.w.map(w=>w.o==="P"&&w.hp<w.max?1:0)}
function xAfter(s,ev){
  /* STATIC BURST: the JAM that made a wedge skip goes on to the next corp wedge clockwise, once: there it is a plain JAM */
  if(s.tl==="STATIC")for(const i of s.jq)for(let k=1;k<N;k++){const u=s.w[mod(i+k)];if(u.o!=="C"||u.sl||xShut(s,mod(i+k))||u.res.JAM)continue;const z=u.st.JAM;u.st.JAM=Math.min(CFG.stMax,z+1);break}
  if(s.pk.W_COUNTER)s.w.forEach((w,i)=>{if(w.o==="P"&&s.h0[i]&&!w.fl&&w.hp>=w.max)w.cw=1;else delete w.cw});
  delete s.jq;delete s.ac;delete s.hu;delete s.h0}
/* COUNTERWEIGHT: who was healed to full acts once before you play, a plain action as with QUICK DRAW */
function xFirstActs(s){if(!s.pk.W_COUNTER||s.outcome)return;for(let i=0;i<N;i++){const w=s.w[i];if(!w.cw)continue;delete w.cw;if(w.o!=="P"||s.outcome||w.sl>0)continue;const sv=w.b;w.b=[];const I=info(s,i);w.b=sv;if(!I.acts&&!w.st.JAM)continue;if(w.st.JAM>0)w.st.JAM--;else doAct(s,i,I,[],false,0);s.q=[];for(const t of s.w)if(t.o==="P")t.fl=false;settle(s)}}
/* EXPOSED LINES: what was just put on counts double where another debuff is already */
const xMore=(s,t,k,n,src)=>s.pk.W_LINES&&src.o==="P"&&t.o==="C"&&Object.keys(STATUSES).some(q=>q!==k&&!STATUSES[q].helps&&t.st[q]>0)?n*PERKS.W_LINES.n:n;
/* ---- end of the talents ---- */
/* v26 HQ boss AUTOCLAVE. bars = the barrier boundaries as needle positions (3 = between the 2 and 3 o'clock wedges, then 9, then 12 o'clock): a wedge that crosses one when the wheel turns is cleansed.
   Quarantine: the outlined wedges are sealed when the turn ends (sl = turns left). A SEALED wedge does not act; nothing targets, damages, heals, takes or changes it.
   ph2 / ph3 = corp wedges left at which the phase starts (a phase never goes back). quar = wedges outlined a turn by phase (quar3b from "late" turns into phase 3, when the third barrier also arrives);
   life = turns a seal lasts by phase; mend = health a sealed corp wedge regains a turn from phase 2. abilities = each is ON unless its tier 3 site is held (sites). */
const BOSS={autoclave:{bars:[3,9,0],ph2:6,ph3:3,quar:[2,2,4],quar3b:6,late:3,life:[1,2,1],mend:1,
  abilities:["SECOND","LONG","REGROW","MEND","DEFUSE"],sites:{A3:"SECOND",B3:"LONG",C3:"REGROW",D3:"MEND",E3:"DEFUSE"},
  names:{SECOND:"SECOND BARRIER",LONG:"LONG SEALS",REGROW:"REGROWTH",MEND:"FAST MENDING",DEFUSE:"DEFUSING BARRIER"},
  lines:{SECOND:"the 9 o'clock barrier is up from the start",LONG:"seals last one turn longer",REGROW:"a cleansed corp wedge regains half its health",MEND:"sealed corp wedges mend twice as fast",DEFUSE:"a wedge that crosses a barrier loses its TIME BOMB, DELAY and charge"}}};
/* the quarantine order: 5 steps around the wheel, by slot */
const QORD=[0,5,10,3,8,1,6,11,4,9,2,7];
const bossOf=s=>BOSS[ENEMIES[s.eid].boss];
/* the barriers standing now */
function bars(s){if(!s.bz)return[];const B=bossOf(s);const z=s.bz;const out=[B.bars[0]];if(!z.off.SECOND||z.ph>=3)out.push(B.bars[1]);if(z.ph>=3&&s.turn-z.p3>=B.late)out.push(B.bars[2]);return out}
/* the wheel is about to turn k steps: every wedge that crosses a barrier is cleansed (statuses, block, guards; a sealed wedge is skipped) */
function cleanse(s,k){if(!s.bz||!k)return;const B=bars(s);const z=s.bz;s.w.forEach((w,i)=>{if(w.sl>0)return;const p0=pos(s,i);let x=false;for(let j=1;j<=Math.abs(k);j++)if(B.includes(k>0?mod(p0+j):mod(p0-j+1)))x=true;if(!x)return;
  for(const q in STATUSES)w.st[q]=0;w.blk=w.kb=0;w.res={};w.rf=w.cm=w.mir=w.dr=false;
  if(!z.off.DEFUSE){w.b=w.b.filter(c=>c!=="BOMB"&&c!=="ARMED"&&c!=="DELAY");w.ch=0}
  if(w.o==="C"&&!z.off.REGROW)w.hp=Math.min(w.max,w.hp+Math.floor(w.max/2))})}
/* the wedges outlined for the next seal: the next ones in the order that are not sealed; never your last unsealed wedge */
function outline(s){const B=bossOf(s);const z=s.bz;const n=z.ph<3?B.quar[z.ph-1]:s.turn-z.p3>=B.late?B.quar3b:B.quar[2];const out=[];let free=s.w.filter(w=>w.o==="P"&&!w.sl).length;
  for(let q=0;q<N&&out.length<n;q++){const i=QORD[z.cur];z.cur=(z.cur+1)%N;const w=s.w[i];if(w.sl>0)continue;if(w.o==="P"){if(free<=1)continue;free--}out.push(i)}return out}
/* the boss's own step when a turn starts (after the wheel turned): seals count down, the outlined wedges are sealed, the phase is read, sealed corp wedges mend, the next outline is set */
function bossTurn(s){if(!s.bz)return;const B=bossOf(s);const z=s.bz;for(const w of s.w)if(w.sl>0)w.sl--;
  const life=B.life[z.ph-1]+(z.off.LONG?0:1);for(const i of z.out){const w=s.w[i];if(w.sl>0)continue;if(w.o==="P"&&s.w.filter(u=>u.o==="P"&&!u.sl).length<=1)continue;w.sl=life}
  const c=s.w.filter(w=>w.o==="C").length;const ph=c<=B.ph3?3:c<=B.ph2?2:1;if(ph>z.ph){z.ph=ph;if(ph===3)z.p3=s.turn}
  if(z.ph>=2)for(const w of s.w)if(w.o==="C"&&w.sl>0)w.hp=Math.min(w.max,w.hp+B.mend*(z.off.MEND?1:2));
  z.out=outline(s)}
/* the outlines of this turn and the next k-1, as the wheel stands (who owns what and the phase may still change them) */
function bossPlan(s,k){if(!s.bz)return[];const c=clone(s);const out=[c.bz.out.slice()];for(let q=1;q<k;q++){c.turn++;bossTurn(c);out.push(c.bz.out.slice())}return out}
/* a sealed wedge is frozen: whatever a card, a perk or SEND IT did to it is undone (targeting already skips it; this is the net under every other rule) */
const freeze=s=>s.x?xFreeze(s):s.bz?s.w.map(w=>w.sl>0?JSON.stringify(w):null):null;
const thaw=(s,F)=>{if(F&&s.x)xThaw(s,F);else if(F)F.forEach((x,i)=>{if(x)s.w[i]=JSON.parse(x)})};
/* v26 bench assists: one per benched operative (by class), once per fight, free, in any fight. tg = whose wedge. Not cards: no perk reads them. */
const ASSIST={GUNNER:{tg:"C",line:"4 damage to a corp wedge (block first)"},SAPPER:{tg:"C",line:"a charge on a corp wedge: 6 damage when this SEND IT ends (block does not stop it)"},HACKER:{tg:"C",line:"JAM 2 on a corp wedge"},FIXER:{tg:"P",line:"4 block on a wedge of yours, kept through the corp's turn"}};
/* the guided fight: deck = these cards then the family's signature, drawn in this order (no shuffle before the first reshuffle); no perks.
   steps = the moves that are forced, in order: while one is left nothing else is legal (canPlay, endTurn). pre = lines shown before the step, at = what the arrow points at.
   after = lines with no forced move (t = the turn they show on; none = until the fight ends). Each line is all the text the player sees. */
const GUIDE={enemy:"training",deck:["AMP","RANGE","SPIKE","RANGE","OVERCLOCK","AMP","SPIKE","RANGE","AMP"],
  steps:[{t:1,do:"play",k:"AMP",i:3,at:"card",line:"Play AMP on your ATTACK wedge."},
    {t:1,do:"send",at:"send",line:"SEND IT.",pre:[{at:"forecast",line:"This is what will happen."}]},
    {t:2,do:"play",k:"AMP",i:3,at:"card",line:"Play AMP on it.",pre:[{at:"needle",line:"The wheel turned. Under a needle, a wedge acts twice."}]},
    {t:2,do:"send",at:"send",line:"SEND IT."}],
  after:[{t:3,at:"taken",line:"At 0 it is yours."},{t:3,at:"corp",line:"This is what the corp will do."},{t:3,at:"defend",line:"Your DEFEND wedges block."},{at:"wheel",line:"Take every wedge."}]};
const guideStep=s=>s.gd&&s.gi<GUIDE.steps.length?GUIDE.steps[s.gi]:null;
/* PREDATOR: the wedge of yours holding the most buffs (-1 = none holds any) */
function predTarget(s){let best=-1,n=0;s.w.forEach((w,j)=>{if(w.o==="P"&&!w.sl&&w.b.length>n){n=w.b.length;best=j}});return best}
function rnd(s){let t=(s.rng=(s.rng+0x6D2B79F5)|0);t=Math.imul(t^(t>>>15),t|1);t^=t+Math.imul(t^(t>>>7),t|61);return((t^(t>>>14))>>>0)/4294967296}
function shuffle(s,a){for(let i=a.length-1;i>0;i--){const j=Math.floor(rnd(s)*(i+1));const x=a[i];a[i]=a[j];a[j]=x}return a}
const clone=s=>JSON.parse(JSON.stringify(s));
const pos=(s,i)=>mod(i+s.rot);
const pointed=(s,i)=>needles(s).includes(pos(s,i))||(!!s.pk.I_GHOSTPTR&&s.w[i].o==="P"&&pos(s,i)===PERKS.I_GHOSTPTR.n);
/* wedge j is within r steps of a needle */
const near=(s,j,r)=>needles(s).some(nd=>{const d=mod(pos(s,j)-nd);return Math.min(d,N-d)<=r});
/* activation order inside a side: HEAL, DEFEND, STATUS, ATTACK; same type = clockwise from the top needle */
const TRANK={HEAL:0,DEFEND:1,STATUS:2,ATTACK:3};
const order=s=>s.w.map((w,i)=>i).sort((a,b)=>TRANK[s.w[a].t]-TRANK[s.w[b].t]||pos(s,a)-pos(s,b));
const spinOf=s=>{const sp=ENEMIES[s.eid].spins;return sp[(s.turn-1)%sp.length]};
function script(s){const E=ENEMIES[s.eid];const t=s.turn;return t<=E.opening.length?E.opening[t-1]:E.loop[(t-1-E.opening.length)%E.loop.length]}
function corpBuffs(s){for(const [tg,k] of script(s)){const is=tg==="N"?s.w.map((w,i)=>i).filter(i=>pointed(s,i)):[tg];for(const i of is){const w=s.w[i];if(w.o==="C"){if(!SDV[k]&&!(s.x&&xOff(s,i,w.t)))w.b.push(k)}else if(SDV[k]&&tg!=="N"&&!w.sl){w.sd=SDV[k];w.sr=0}}}}
const helperOf=(s,id)=>s.hlp&&s.hlp[id]||{c:id,n:{GUNNER:CFG.asGun,SAPPER:CFG.asCharge,HACKER:CFG.asJam,FIXER:CFG.asBlock}[id]};
function canAssist(s,id,i){const c=helperOf(s,id).c,w=s.w[i];return !!ASSIST[c]&&!s.outcome&&!guideStep(s)&&(s.as[id]||0)>0&&!!w&&!w.sl&&!xShut(s,i)&&!(s.x&&xSleeps(s,i))&&w.o===ASSIST[c].tg&&!(c==="SAPPER"&&w.ch>0)&&!(c==="HACKER"&&!!w.res.JAM)}
function assist(s,id,i){if(!canAssist(s,id,i))return false;const w=s.w[i],H=helperOf(s,id),c=H.c;s.as[id]--;
  if(c==="GUNNER"){const d=H.n+ex(w);const b=Math.min(w.blk,d);w.blk-=b;w.hp-=d-b;brk(s,w,i,null)}
  else if(c==="SAPPER")w.ch=H.n;
  else if(c==="HACKER")w.st.JAM=Math.min(CFG.stMax,w.st.JAM+H.n);
  else{const g=gb(w,H.n);w.blk+=g;w.kb+=g}
  if(H.wide)for(const k of besides(s,i,w.o)){const v=s.w[k];if(c==="HACKER"){if(!v.res.JAM)v.st.JAM=Math.min(CFG.stMax,v.st.JAM+H.n)}else if(c==="FIXER"){const g=gb(v,H.n);v.blk+=g;v.kb+=g}}
  s.q=[];for(const u of s.w)if(u.o==="P")u.fl=false;settle(s);return true}
const besides=(s,i,o)=>[...new Set([-1,1].map(d=>{for(let n=1;n<N;n++)if(s.w[mod(i+d*n)].o===o)return mod(i+d*n);return i}))].filter(k=>{const w=s.w[k];return k!==i&&!w.sl&&!xShut(s,k)&&!(s.x&&xSleeps(s,k))});
const assists=s=>{const m=[];for(const c of Object.keys(s.as).sort())s.w.forEach((w,i)=>{if(canAssist(s,c,i))m.push({a:c,i})});return m};
function drawN(s,n){for(;n>0;n--){if(!s.draw.length){if(!s.discard.length)return;s.draw=shuffle(s,s.discard);s.discard=[]}const k=s.draw.pop();
  /* TRASH FILTER: the first junk card drawn each fight is exhausted and another card is drawn */
  if(CARDS[k].junk&&s.pk.I_FILTER&&!s.fk.filt){s.fk.filt=1;n++;continue}s.hand.push(k)}}
function newFight(eid,seed,fam,deck,opt){opt=opt||{};const E=ENEMIES[eid];seed=Math.max(1,Math.floor(+seed)||1);fam=FAMILIES[fam]?fam:"virus";
  const s={eid,fam,seed,rng:Math.imul(seed,2654435761)|0,turn:1,rot:0,en:CFG.energy,enr:0,outcome:"",w:[],hand:[],draw:[],discard:[],pw:{},late:[],q:[],done:{},spoil:0,kl:0,belt:0,bonus:0,reveal:false,show:false,rec:"",anchor:false,lite:false,
    mode:opt.mode||"",integ:opt.integ!=null?opt.integ:opt.mode==="core"?CFG.integrity:CFG.intHp,ib:opt.shields!=null?Math.max(0,Math.floor(+opt.shields)||0):CFG.intBlock,down:false,life:0,fuI:{},
    /* perks: pk = held ids; tk = this turn's counters (cleared when the wheel turns); fk = this fight's counters; cred = credits earned; disc = cards that cost 1 less this turn */
    pk:{},tk:{},fk:{},cred:0,disc:0,sn:null,
    /* fight inputs for a harder fight (an elite street fight): chb = every corp wedge has that much more health and max; ens = enrage starts that many turns earlier. 0 = off */
    chb:Math.max(0,Math.floor(+opt.corpHpBonus)||0),ens:Math.max(0,Math.floor(+opt.enrageShift)||0),
    /* the guided fight: gd = on, gi = forced steps done */
    gd:E.guide&&opt.guide!==false?1:0,gi:0,
    /* v26: as = bench assists left by class; bz = the boss's state (ph phase, p3 the turn phase 3 began, cur the quarantine cursor, out the outlined slots, off the abilities switched off) */
    as:{},bz:null,x:null,dmg:Math.trunc(+opt.corpDamage)||0,hlp:null,toll:Math.max(0,Math.trunc(+opt.toll)||0)};
  if(s.gd){deck=GUIDE.deck.concat(FAMILIES[fam].sig);opt=Object.assign({},opt,{perks:[],holster:"",enBonus:0})}
  /* the uniques in the deck: their "deck" costs are on for this fight (a pk entry UQ_<card>) */
  for(const k of deck||[])if(CARDS[k]&&CARDS[k].uq)s.pk["UQ_"+k]=1;
  {let off=uq(s,"DEADAIR");/* DEAD AIR's cost: the first implant in the list is off */
    for(const id of opt.perks||[])if(PERKS[id]&&PERKS[id].st==="FIGHT"){if(off&&PERKS[id].kind==="IMPLANT"){off=false;continue}s.pk[id]=1;if(TAL.includes(id))s.tl=id}}
  const pH=CFG.pHp-(uq(s,"ECHO")?CFG.echoHp:0)-(uq(s,"FIRSTSTRIKE")?CFG.strikeHp:0);
  s.predT=-2;E.layout.split(" ").forEach((c,idx)=>{const o=c[0];const hp=o==="P"?pH:(E.walls&&E.walls.includes(idx)?E.hp*2:E.hp)+(uq(s,"WILDFIRE")?CFG.corpHp:0)+s.chb;
    s.w.push({o,t:TYPE[c[1]],hp,max:o==="P"?CFG.pHp:hp,blk:0,kb:0,st:ST0(),res:{},b:[],fl:false,rf:false,cm:false,mir:false,hw:false,sto:[],core:false,sd:false,fu:0,dr:false,sr:0,sl:0,ch:0})});
  if(s.mode==="core"){const c=s.w.find(w=>w.o==="P"&&w.t==="HEAL");c.core=true;c.max=CFG.integrity;c.hp=s.integ}
  if(s.pk.I_SLEEPER){const c=s.w.find(w=>w.o==="C");c.o="P";c.max=CFG.pHp;c.hp=pH}
  if(uq(s,"BRAND"))for(const w of s.w)if(w.o==="P")w.st.WEAKENED=CFG.brandWeak;
  {const b0=pn(s,"W_RIG")+pn(s,"I_IRONHIDE");if(b0)for(const w of s.w)if(w.o==="P")w.blk=w.kb=b0}
  s.ib+=pn(s,"I_BALLAST");
  if(E.boss){const B=BOSS[E.boss];const off={};for(const x of opt.held||[]){const id=B.sites[x]||x;if(B.abilities.includes(id))off[id]=1}s.bz={ph:1,p3:0,cur:0,out:[],off};s.bz.out=outline(s)}
  if(!s.gd)for(const c of opt.bench||[])if(c.c){if(!s.hlp)s.hlp={};s.hlp[c.id]={c:c.c,n:c.n};if(c.wide)s.hlp[c.id].wide=1;if(c.rest)s.hlp[c.id].rest=c.rest;if(c.pause)s.hlp[c.id].pause=c.pause;s.as[c.id]=c.times}else if(ASSIST[c])s.as[c]=(s.as[c]||0)+1;
  /* the corp boots on turn 1: every corp wedge is jammed for each activation it would make (no health loss on turn 1) */
  if(opt.wait!==0)s.w.forEach((w,i)=>{if(w.o==="C")w.st.JAM=pointed(s,i)?CFG.bootJamNeedle:CFG.bootJam});
  xStart(s,opt);s.draw=s.gd?deck.slice().reverse():shuffle(s,xDeck(s,(deck||STARTER(FAMILIES[fam].sig)).slice()));corpBuffs(s);
  if(s.pk.HOLSTER&&opt.holster){const x=s.draw.indexOf(opt.holster);if(x>=0){s.draw.splice(x,1);s.hand.push(opt.holster)}}
  {const x=s.draw.indexOf("FIRSTSTRIKE");if(x>=0){s.draw.splice(x,1);s.hand.push("FIRSTSTRIKE")}}/* FIRST STRIKE starts in your hand */
  drawN(s,handN(s)+pn(s,"W_RELAY")-s.hand.length);s.en+=pn(s,"W_TRIGGER")+pn(s,"I_HAIRTRIGGER")+pn(s,"I_OVERVOLT")+(opt.enBonus||0);xHand(s);dossier(s);quick(s);return s}
/* DOSSIER CHIP: once a fight, the first corp wedge under a needle (clockwise from the top) gets MARK */
function dossier(s){if(!s.pk.I_DOSSIERCHIP||s.fk.dos)return;const c=s.w.map((w,i)=>i).filter(i=>s.w[i].o==="C"&&pointed(s,i)).sort((a,b)=>pos(s,a)-pos(s,b))[0];
  if(c!==undefined){s.fk.dos=1;if(!s.w[c].res.MARK)s.w[c].st.MARK=Math.min(CFG.stMax,s.w[c].st.MARK+pn(s,"I_DOSSIERCHIP"))}}
/* your weakest wedge (lowest health, then lowest slot; never the core); ok = an extra condition */
function weakest(s,ok){let b=-1;s.w.forEach((w,j)=>{if(w.o==="P"&&!w.core&&!w.sl&&(!ok||ok(w))&&(b<0||w.hp<s.w[b].hp))b=j});return b}
/* who wedge i reaches: ally=false the other side, ally=true its own side (never itself); reach = the NEAREST `reach` such wedges on each side; all = every wedge of that side */
function reachOf(s,i,reach,ally,all){const out=[];const me=s.w[i].o;
  if(all){s.w.forEach((w,j)=>{if(j!==i&&(w.o===me)===ally&&!w.sl&&!(me==="P"&&xShut(s,j)))out.push(j)});return out}
  for(const d of [1,-1]){let n=0;for(let k=1;k<N&&n<reach;k++){const j=mod(i+d*k);if((s.w[j].o===me)!==ally||s.w[j].sl>0||(me==="P"&&xShut(s,j)))continue;n++;if(!out.includes(j))out.push(j)}}
  return out.sort((a,b)=>a-b)}
function targets(s,i,ofs,reach,all,aim,X){X=X||{};if(aim&&!all){const me=s.w[i].o;return s.w.map((w,j)=>j).filter(j=>j!==i&&(pointed(s,j)||(X.aimR>0&&near(s,j,X.aimR)))&&(s.w[j].o===me)===!ofs&&!s.w[j].sl&&!(me==="P"&&xShut(s,j)))}
  const out=ofs?reachOf(s,i,reach,false,all):all?[i].concat(reachOf(s,i,reach,true,true)).sort((a,b)=>a-b):reachOf(s,i,reach,true,false);
  /* BACKDOOR: your ATTACK wedges also reach every corp wedge that has VIRUS */
  if(X.bd){let add=false;s.w.forEach((w,j)=>{if(w.o==="C"&&w.st.VIRUS>0&&!w.sl&&!xShut(s,j)&&!out.includes(j)){out.push(j);add=true}});if(add)out.sort((a,b)=>a-b)}
  return out}
/* PREDATOR's target: fixed when SEND IT starts (your buffs are used up before the corp acts), live while you plan */
/* HAYWIRE: the nearest wedges on each side, whoever owns them */
function hayTargets(s,i,reach){const out=[];for(const d of [1,-1])for(let k=1;k<=reach&&k<N;k++){const j=mod(i+d*k);if(j!==i&&!s.w[j].sl&&!xShut(s,j)&&!out.includes(j))out.push(j)}return out.sort((a,b)=>a-b)}
function predOf(s,pred){if(!pred)return null;const j=s.predT>-2?s.predT:predTarget(s);return j>=0&&s.w[j].o==="P"?[j]:null}
/* what wedge i will do this turn (the marker on the wedge reads this; the resolver uses the same numbers) */

/* CROSSFIRE NEXUS: what wedge x reaches as an ATTACK (null = it does not act as one) */
function nxOf(s,x){const q=info(s,x,true);return q.t==="ATTACK"&&!q.hay?q.tg:null}
/* PLAGUE HEART: a virus tick on a corp wedge counts as a hit of yours */
function heart(s,w){if(!s.pw.PLAGUEHEART||w.o!=="C")return 0;let a=0;if(w.st.MARK>0){a+=CFG.markBonus;if(!s.pw.BRAND)w.st.MARK--}if(s.pw.SIDEEFFECT)a+=CFG.sideEffect;return a}
/* TARGETING SUITE: the wheel turned; every corp wedge now under a needle takes damage */
function suite(s){if(!s.pw.TSUITE)return;s.w.forEach((w,j)=>{if(w.o==="C"&&needles(s).includes(pos(s,j))){w.hp-=CFG.suite+ex(w);brk(s,w,j,null)}});s.q=[];for(const t of s.w)if(t.o==="P")t.fl=false;settle(s)}
/* QUICK DRAW: at the start of a turn your first wedge(s) under a needle, clockwise from the top, do one plain action (no buffs read), like FIRE NOW */
function quick(s){if(!s.pk.QUICK||s.outcome)return;const is=s.w.map((w,i)=>i).filter(i=>s.w[i].o==="P"&&pointed(s,i)).sort((a,b)=>pos(s,a)-pos(s,b)).slice(0,pn(s,"QUICK"));
  for(const i of is){const w=s.w[i];if(w.o!=="P"||s.outcome)continue;const sv=w.b;w.b=[];const I=info(s,i);w.b=sv;if(w.st.JAM>0)w.st.JAM--;else doAct(s,i,I,[],false,0);s.q=[];for(const t of s.w)if(t.o==="P")t.fl=false;settle(s)}}
function info(s,i,flat){const w=s.w[i];const E=ENEMIES[s.eid];const cnt=k=>w.b.filter(x=>x===k).length;const pt=pointed(s,i);
  const corp=w.o==="C";const drain=cnt("DRAIN")>0;
  /* the type it ACTS as this turn (REWIRE): STAND DOWN, TURRET MODE, FIELD MEDIC; its order slot stays its own */
  const cv=Object.keys(CONV).find(k=>cnt(k)>0);const ty=w.sd?SDT[w.sd]||"DEFEND":cv?CONV[cv]:w.t;const ofs=ty==="ATTACK"||ty==="STATUS"||(ty==="HEAL"&&drain);
  const ptx=pt||(!corp&&cnt("LOCKON")>0)||(!corp&&!!s.pk.I_PILOTLIGHT&&w.t==="STATUS");
  /* the signature's wedge: one of yours holding the family's signature card. shot / lng = EXTRA MAG / LONG ARM on it; xst = the tag minors */
  const SG=sigOf(s);const sg=!corp&&cnt(SG)>0;const shot=sg?pn(s,"SHOT"):0;const lng=sg?pn(s,"REACH"):0;const xst=sg?tagSts(s):[];
  const times=1+cnt("OVERCLOCK")+(ptx?(!corp&&s.pw.FOCUS?CFG.focus:1)-(!corp&&s.x?xHeld(s):0):0)+(cnt("SALVO")?w.b.filter(x=>x!=="SALVO"&&x!=="ARMED").length:0);
  const amp=CFG.amp*(cnt("AMP")+cnt("SURGE"))+(cnt("CASCADE")?CFG.cascade:0)+CFG.overdraw*cnt("OVERDRAW")+(corp&&ofs?s.enr:0)
    +(corp&&pt&&ty==="ATTACK"?pn(s,"I_OVERVOLT")-pn(s,"I_HEATSINK"):0)+(!corp&&w.b.length&&!pt?pn(s,"I_AUTOLOADER"):0)+(sg&&(SG==="AIM"||SG==="DRAIN"||SG==="TURRET")?shot:0)+(!corp&&s.tk["rt"+i]?pn(s,"RETOOL"):0)
    +(corp&&ty==="ATTACK"&&uq(s,"NEXUS")&&i===(s.sn?s.sn.c:firstAtk(s))?CFG.nexusCost:0)+(corp?s.x||s.dmg?xAmp(s,i,ty,ofs):0:s.x?xOwn(s,i,ty):0);
  const sts=STAT.filter(k=>cnt(k)>0||(corp&&pt&&E.sig===k)||(!!s.x&&xSts(s,i,k)));
  const all=cnt("ALL")>0;const bomb=cnt("BOMB")>0;const armed=cnt("ARMED")>0;const reflect=cnt("REFLECT")>0;
  const reach=1+cnt("RANGE")+(corp&&ofs?Math.max(0,s.enr-1):0)+(!corp&&s.pw.WIDEBAND?pm(s):0)+(SG!=="HOT"&&SG!=="AIM"&&SG!=="HAYWIRE"?lng:0);
  const X={aimR:SG==="AIM"?lng:0,bd:!corp&&ty==="ATTACK"&&!!s.pk.I_BACKDOOR};
  const off=!!s.x&&(corp?xOff(s,i,ty):xSleeps(s,i));const talk=s.tl?R=>xTal(s,i,R):R=>R;const acts=w.fl||bomb||w.sl>0||off||ty==="NULL"?0:Math.max(0,times-w.st.JAM);
  const aim=cnt("AIM")>0;const pred=corp&&pt&&ty==="ATTACK"&&E.pw==="PREDATOR";const hay=w.st.HAYWIRE>0;let tg=hay?hayTargets(s,i,reach):predOf(s,pred)||targets(s,i,ofs,reach,all,aim,X);
  /* CROSSFIRE NEXUS: an ATTACK wedge of yours also hits what the ATTACK wedges of yours right beside it reach (during SEND IT: as they stood when it started) */
  if(!corp&&ty==="ATTACK"&&!hay&&s.pw.NEXUS&&!flat){const nl=[];for(const x of [mod(i+1),mod(i-1)]){if(s.w[x].o!=="P")continue;const q=s.sn?s.sn.t[x]:nxOf(s,x);if(q)for(const j of q)if(s.w[j].o==="C"&&!nl.includes(j))nl.push(j)}
    X.nx=nl;tg=tg.concat(nl.filter(j=>!tg.includes(j))).sort((a,b)=>a-b)}
  /* BLAST: +1 for each wedge it reaches beyond the first (max +3). SHAPED CHARGES: a damaging action of yours that reaches 3 or more is +1 */
  const bl=(cnt("BLAST")>0?Math.min(CFG.blastMax+(SG==="BLAST"?shot:0),Math.max(0,tg.length-1)):0)+(!corp&&ofs&&ty!=="STATUS"&&tg.length>=PERKS.I_SHAPED.n2?pn(s,"I_SHAPED"):0);
  return talk({t:ty,off,drain,hay,times,acts,amp,sts,reach,all,pt:ptx,aim,pred,hot:cnt("HOT")>0,blast:bl,probe:cnt("PROBE")>0,weak:w.st.WEAKENED,exploit:cnt("EXPLOIT")>0,scramble:false,ofs,enh:corp&&pt,val:Math.max(0,ty==="STATUS"?amp+bl:1+amp+bl)*(armed?2:1)*(corp&&s.x?xMul(s,i,ty):1),tg,sg,shot,xst,x:X,bomb,armed,reflect,
    thorns:cnt("THORNS"),delay:cnt("DELAY")>0,cascade:cnt("CASCADE")>0,follow:cnt("FOLLOWUP")>0,ramp:cnt("RAMPAGE")>0,counter:cnt("COUNTER")>0,idle:ty==="STATUS"&&!sts.length&&!reflect&&!drain&&!xst.length})}
/* ON_STATUS_APPLIED: you put a status on corp wedge t. SIDE EFFECT: it takes damage (block does not stop it). The caller checks for a break. */
function sideFx(s,t,k){if(t.o!=="C")return;if(s.pw.SIDEEFFECT)t.hp-=CFG.sideEffect+ex(t);
  /* implant riders: a status they add does not count as "applied" again */
  const add=(u,q,m)=>{if(u.o==="C"&&!u.res[q])u.st[q]=Math.min(CFG.stMax,u.st[q]+m)};
  if(k==="JAM"&&s.pk.I_SNARE)add(t,"MARK",pn(s,"I_SNARE"));
  if(k==="VIRUS"&&s.pk.I_ACIDTIP&&!s.tk.acid){s.tk.acid=1;add(t,"MARK",pn(s,"I_ACIDTIP"))}
  if(k==="VIRUS"&&t.blk>0&&s.pk.I_ETCHING)add(t,"CORRODE",pn(s,"I_ETCHING"));
  if(s.pk.I_LENS&&!s.tk.lens&&STAT.includes(k)){s.tk.lens=1;s.w.forEach((u,j)=>{if(u!==t&&pointed(s,j))add(u,k,pn(s,"I_LENS"))})}}
/* ANTIBODY: the first JAM the corp puts on one of your wedges each turn does not land */
function anti(s,t,k,from){if(k==="JAM"&&from==="C"&&t.o==="P"&&s.pk.I_ANTIBODY&&!s.tk.anti){s.tk.anti=1;return true}return false}
/* OVERRIDE: a corp wedge that just spent its last JAM takes damage (block does not stop it) */
function ovr(s,w,i){if(w.o==="C"&&w.st.JAM===0&&s.pk.OVERRIDE){w.hp-=pn(s,"OVERRIDE")+ex(w);brk(s,w,i,null)}}
/* a status lands on t (from wedge src): immunity stops it, a mirror sends it back, AMPLIFIER adds 1 to yours */
function applySt(s,t,k,n,src){if(t.res[k])return;if(anti(s,t,k,src.o))return;if(src.o==="P"&&s.pw.AMPLIFIER)n+=CFG.amplifier*pm(s);if(src.o==="P"&&k==="JAM")n+=pn(s,"SIGNAL");
  if((t.mir||t.ft===2||t.ft===3)&&src!==t){if(t.ft){xCatch(s,t,n);return}if(!src.res[k])src.st[k]=Math.min(CFG.stMax,src.st[k]+n);return}t.st[k]=Math.min(CFG.stMax,t.st[k]+xMore(s,t,k,n,src));if(src.o==="P")sideFx(s,t,k)}
/* a wedge broken to 0 FLIPS to the other side with flipHp; it does nothing until the next turn (BREACH: yours act at once) */
function brk(s,t,j,fx){if(s.x)xFelt(s,t,j,fx);if(t.hp>0||t.sl>0||xShut(s,j))return false;if(t.core){t.hp=0;s.down=true;return false}/* the core never changes sides: at 0 the operative is down */
  /* DEAD HAND: before the corp takes your wedge, the corp wedges right beside it take damage */
  if(t.o==="P"&&s.pw.DEADHAND)for(const x of [mod(j+1),mod(j-1)]){const u=s.w[x];if(u.o==="C"){u.hp-=CFG.deadHand+ex(u);brk(s,u,x,null)}}
  const v=t.st.VIRUS;const mk=t.st.MARK;const was=t.o;t.o=was==="P"?"C":"P";
  if(was==="P")loses(s,j);
  if(was==="P"&&s.pk.I_EMITTER)for(const x of [mod(j+1),mod(j-1)])if(s.w[x].o==="P")s.w[x].blk+=gb(s.w[x],pn(s,"I_EMITTER"));
  t.max=t.o==="P"?CFG.pHp:cHp(s);t.hp=(t.o==="P"&&uq(s,"MASTERKEY")&&s.turn<=CFG.fragileTurns?CFG.fragileHp:CFG.flipHp)+(t.o==="P"?pn(s,"FRESH"):0);t.blk=t.o==="P"&&s.pk.I_VIRALLOAD?v:0;t.kb=0;t.b=t.o==="P"&&s.pk.I_CHAINRX?t.b.filter(k=>CARDS[k]):[];t.res={};
  for(const k in STATUSES)t.st[k]=0;t.fl=true;t.rf=t.cm=t.mir=t.hw=false;t.sto=[];if(s.tl||s.pk.W_COUNTER)xClean(t);t.sd=false;t.sr=0;t.ch=0;t.fu=0;t.dr=false;if(fx)fx.flip=t.o;if(s.x)xTaken(s,t,j,was);
  /* HANDOFF: the MARK a taken corp wedge still held moves to the next corp wedge clockwise */
  if(was==="C"&&mk>0&&s.pk.HANDOFF)for(let k=1;k<N;k++){const u=s.w[mod(j+k)];if(u.o==="C"){if(!u.res.MARK)u.st.MARK=Math.min(CFG.stMax,u.st.MARK+mk);break}}
  if(t.o==="P"&&ENEMIES[s.eid].pw==="BULKHEAD")for(const x of reachOf(s,j,1,false,false)){const g=gb(s.w[x],CFG.bulkhead);s.w[x].blk+=g;s.w[x].kb+=g}/* kb: it survives the corp's own block reset, so it is still up on your next turn */
  if(t.o==="P"){const tn=s.fk.takes=(s.fk.takes||0)+1;const tt=s.tk.takes=(s.tk.takes||0)+1;/* wedges you took: this fight, this turn */
    if(tn===1)s.cred+=pn(s,"HEAD");
    /* RECLAIM: retaking a wedge the corp took restores a shield pip, once a fight */
    if(s.fk["L"+j]&&s.pk.I_RECLAIM&&!s.fk.recl){s.fk.recl=1;s.ib+=pn(s,"I_RECLAIM")}if(tt===PERKS.I_HOTSTREAK.n2&&s.pk.I_HOTSTREAK){s.spoil+=pn(s,"I_HOTSTREAK");s.bonus+=pn(s,"I_HOTSTREAK")}if(tn%PERKS.I_MOMCELL.n2===0)s.spoil+=pn(s,"I_MOMCELL");
    if(s.pw.SPOILS)s.spoil+=CFG.spoils*pm(s);if(s.pw.BREACH||(s.pk.I_LIVEWIRE&&tt===1))s.q.push(j);if(s.pw.CARRIER&&v>0)for(const x of reachOf(s,j,1,false,false)){const u=s.w[x];if(u.o!=="C")continue;u.st.VIRUS=Math.min(CFG.stMax,u.st.VIRUS+v);sideFx(s,u,"VIRUS");brk(s,u,x,null)}}
  return true}
/* one action of wedge i with the numbers in I. Returns how many enemy wedges it broke. */
function doAct(s,i,I,ev,late,n,rpt){const w=s.w[i];const own=w.o;const hay=!!I.gh||w.st.HAYWIRE>0;const T=I.t;const tg=I.gh?turned(s,i,I):hay?hayTargets(s,i,I.reach):predOf(s,I.pred)||targets(s,i,I.ofs,I.reach,I.all,I.aim,I.x);
  if(!hay&&I.x&&I.x.nx){let add=false;for(const j of I.x.nx)if(s.w[j].o!==own&&!tg.includes(j)){tg.push(j);add=true}if(add)tg.sort((a,b)=>a-b)}/* CROSSFIRE NEXUS */
  const TL=s.tl?xAim(s,i,I,tg,rpt||0,late):null;const SG=sigOf(s);const shot=I.shot||0;const xst=I.xst||[];
  /* FAR EDGE: the farthest corp wedge this action reaches (same distance: the one clockwise) */
  const far=own==="P"&&s.pk.FAR&&!hay?tg.filter(j=>s.w[j].o==="C").sort((a,b)=>Math.min(mod(b-i),mod(i-b))-Math.min(mod(a-i),mod(i-a))||mod(a-i)-mod(b-i))[0]:-1;
  /* CLUSTER PACK: your first action each turn that reaches 3 or more wedges marks the corp wedges among them (after the action) */
  const clus=own==="P"&&!!s.pk.I_CLUSTERPACK&&!s.tk.clus&&tg.length>=PERKS.I_CLUSTERPACK.n2;if(clus)s.tk.clus=1;const fx=[];let dealt=0,flips=0,again=0;
  const wk=w.st.WEAKENED>0?CFG.weakened:0;/* WEAKENED: this action is smaller (never below 0); one is used up when the action is done */
  const val=Math.max(0,I.val+(late&&own==="P"&&s.pw.DEADLINE?CFG.deadline*pm(s):0)+(I.hot?(n?n+CFG.hot:own==="P"?pn(s,"WARM"):0):0)-wk
    /* RED LINE: the wedge's third action and later; STEADY: the first action of a wedge under a needle */
    +(own==="P"?(n+1>=PERKS.REDLINE.n2?pn(s,"REDLINE"):0)+(!n&&!late&&I.pt?pn(s,"STEADY"):0):0)
    /* UNBROKEN LINE: +1 for every wedge you took earlier in this SEND IT */
    +(own==="P"&&s.pw.ULINE&&s.tk.ul0!==undefined?(s.tk.takes||0)-s.tk.ul0:0)
    /* FUSE; EXTRA MAG on DELAY (late action), HOT (each action after the first), FOLLOW-UP (a repeated action) */
    +(late&&own==="P"?pn(s,"W_FUSE")+(SG==="DELAY"?shot:0):0)+(I.hot&&n&&SG==="HOT"?shot:0)+(rpt&&SG==="FOLLOWUP"?shot:0));
  /* EXPLOIT: + for each different status on the wedge it lands on, counted before the action touches it */
  const vOf=t=>(TL?xNum(TL,val):val)+(I.exploit?CFG.exploit*kinds(t):0);
  /* SCRAMBLE: the corp buffs on a wedge it touches move to this wedge for next turn */
  const steal=t=>{if(I.scramble&&own==="P"&&t.o==="C"&&t.b.length){w.sto=w.sto.concat(t.b.filter(k=>USABLE.includes(k)));t.b=[]}};
  const dirOf=j=>mod(j-i)<=mod(i-j)?1:-1;
  /* CASCADE: the next wedge of that side in the same direction that still needs it */
  const nextOf=(j,d,ally,ok)=>{for(let k=1;k<N;k++){const x=mod(j+d*k);if(x===i||(s.w[x].o===own)!==ally||(own==="P"&&xShut(s,x)))continue;if(ok(s.w[x]))return x}return -1};
  const hit=(j,dmg,depth)=>{const t=s.w[j];let d=dmg;const swm=own==="P"&&swarmed(s,t);const marked=swm||t.st.MARK>0;if(marked){d+=CFG.markBonus+(swm?PERKS.SWARMTAC.n:0);if(swm);else if(own==="P"&&s.pw.BRAND);/* SPREADING BRAND: your hits do not use the mark up */else if(own==="P"&&s.pw.KILLLIST&&!s.kl)s.kl=1;else t.st.MARK--}if(own==="P"&&s.pw.SHORTCIRCUIT&&t.st.JAM>0)d+=CFG.shortCircuit*pm(s);if(own==="C"&&t.o==="C"&&s.pw.FEEDBACK)d+=CFG.feedback*pm(s);
    /* LONG SHOT: a corp wedge 2 or more steps away. RESONANCE: a second wedge of yours hits the same corp wedge this turn (tk.r<slot> = the first hitter + 1, tk.R<slot> = it resonates) */
    if(own==="P"&&t.o==="C"){if(s.pk.SCOPE&&Math.min(mod(j-i),mod(i-j))>=PERKS.SCOPE.n2)d+=pn(s,"SCOPE");
      if(s.pk.RESON){if(s.tk["R"+j]||(s.tk["r"+j]&&s.tk["r"+j]!==i+1)){d+=pn(s,"RESON");s.tk["R"+j]=1}else s.tk["r"+j]=i+1}
      if(uq(s,"ULINE"))s.tk["u"+j]=1}
    /* your hit on a corp wedge: the damage perks */
    if(own==="P"&&t.o==="C"){d+=(t.blk>0?pn(s,"TANK"):0)+(t.t==="ATTACK"?pn(s,"SKEET"):0)+(t.hp<=PERKS.I_HOLLOWPOINT.n2?pn(s,"I_HOLLOWPOINT"):0)+(marked?pn(s,"I_MARKSMAN"):0)+(s.tk["h"+j]?pn(s,"DMG"):0)+(!s.tk.edge?pn(s,"W_EDGE"):0)+(depth===0&&j===far?pn(s,"FAR"):0);
      if(s.pk.W_EDGE)s.tk.edge=1;if(s.pk.DMG)s.tk["h"+j]=1}
    /* AFTERSHOCK: your late actions ignore block. SHORT FUSE: corp damage to a corp wedge ignores 1 block */
    d+=ex(t);const b=own==="P"&&(s.pk.AP||(late&&s.pk.AFTER))?0:Math.min(own==="C"&&t.o==="C"?Math.max(0,t.blk-pn(s,"SHORTF")):t.blk,d);t.blk-=b;const hp0=t.hp;t.hp-=d-b;if(s.x)xHit(s,t,j,own,d-b);dealt+=Math.min(hp0,hp0-t.hp);
    const f={j,d:hp0-t.hp,b};fx.push(f);
    /* STRAY VOLTAGE: the first corp wedge a corp wedge damages each turn gets EXPOSED */
    if(own==="C"&&t.o==="C"&&d>b&&s.pk.I_STRAY&&!s.tk.stray){s.tk.stray=1;if(!t.res.EXPOSED)t.st.EXPOSED=Math.min(CFG.stMax,t.st.EXPOSED+pn(s,"I_STRAY"))}
    /* THORN COAT: a corp hit your block fully stops returns damage to the attacker */
    if(own==="C"&&t.o==="P"&&b>0&&d===b&&s.pk.I_THORNCOAT&&(s.fk.thorn||0)<PERKS.I_THORNCOAT.n2){s.fk.thorn=(s.fk.thorn||0)+1;const r=pn(s,"I_THORNCOAT")+ex(w);w.hp-=r;f.th=r}
    /* KINETIC WALL: a corp hit your block stops completely is dealt back in full */
    if(own==="C"&&t.o==="P"&&b>0&&d===b&&s.pw.KWALL){const r=d+ex(w);w.hp-=r;f.kw=r}
    /* THORNS (phase 2): a wedge that hits it takes its THORNS (block does not stop it) */
    if(t.st.THORNS>0&&j!==i){const r=t.st.THORNS+ex(w);w.hp-=r;f.tn=r}
    /* DRAIN on a DEFEND: the guarded wedge restores health equal to the damage blocked */
    if(b>0&&t.dr&&!t.core){const hl=healOn(s,t,b);if(hl>0)f.hl=hl;else if(hl<0)f.tx=-hl}
    if(t.ft)xStop(s,t,b);if(b>0&&t.rf){const r=b+(s.tl==="OVERSEER"&&t.o==="P"?PERKS.OVERSEER.n:0)+ex(w)+(t.o==="P"&&SG==="REFLECT"?pn(s,"SHOT"):0);w.hp-=r;f.rf=r}if(t.cm&&!anti(s,w,"JAM",t.o)){w.st.JAM=Math.min(CFG.stMax,w.st.JAM+CFG.counter+(t.o==="P"?pn(s,"SIGNAL"):0));if(t.o==="P")sideFx(s,w,"JAM")}
    /* EXECUTIONER: a hit that leaves a corp wedge low takes it */
    if(own==="P"&&t.o==="C"&&s.pk.EXEC&&t.hp>0&&t.hp<=pn(s,"EXEC")+(s.fam==="chain"?PERKS.EXEC.n2:0)){t.hp=0;if(s.x)know(s,t,j)}
    const j9=t.st.JAM;for(const k of I.sts)applySt(s,t,k,1+(own==="P"&&k===SG?shot:0),w);if(TL)xJammed(s,t,j9);if(own==="P"&&t.o==="C")for(const k of xst)applySt(s,t,k,1,w);steal(t);const over=-t.hp;
    const wasP=t.o==="P";
    if(brk(s,t,j,f)){flips++;
      /* DEAD MAN'S SWITCH: the first wedge a corp hit takes from you each turn leaves MARK on the wedge that took it */
      if(wasP&&own==="C"&&w.o==="C"&&s.pk.I_DEADMAN&&!s.tk.dm){s.tk.dm=1;if(!w.res.MARK)w.st.MARK=Math.min(CFG.stMax,w.st.MARK+pn(s,"I_DEADMAN"))}
      if(I.cascade&&over>0&&depth<N){const x=nextOf(j,dirOf(j),false,()=>true);if(x>=0)hit(x,over,depth+1)}}
    /* OVERPENETRATION: 1 more to the next corp wedge past the target (a plain hit: block stops it, no statuses, no mark used) */
    if(own==="P"&&s.pk.PIERCE&&depth===0&&T==="ATTACK"&&!hay){const x=nextOf(j,dirOf(j),false,()=>true);const u=x>=0?s.w[x]:null;
      if(u&&x!==j&&u.o==="C"){const pd=pn(s,"PIERCE")+ex(u);const pb=s.pk.AP?0:Math.min(u.blk,pd);u.blk-=pb;u.hp-=pd-pb;const pf={j:x,d:pd-pb,b:pb,pc:1};fx.push(pf);if(brk(s,u,x,pf))flips++}}};
  /* DRAIN on a STATUS moves statuses off your allies onto the enemies it reaches */
  if(I.drain&&T==="STATUS"&&!hay){const mv={};for(const x of reachOf(s,i,I.reach,true,false))for(const k of STAT){const q=s.w[x].st[k];if(q){mv[k]=(mv[k]||0)+q;s.w[x].st[k]=0}}
    const ks=Object.keys(mv);if(ks.length)for(const j of tg){const t=s.w[j];if(t.o===own)continue;for(const k of ks)applySt(s,t,k,mv[k],w);const f={j,st:ks};fx.push(f);if(brk(s,t,j,f))flips++}}
  for(const j0 of tg){if(w.o!==own||w.hp<=0)break;let j=j0;let t=s.w[j];if(TL)xPre(s,i,I,TL,j,fx);
    if(T==="ATTACK"){if(I.follow&&t.o!==own&&t.hp<t.max)again=1;if(hay||t.o!==own)hit(j,vOf(t)+(I.reflect&&!(TL&&TL.rk)?w.blk:0)+(TL&&TL.tl==="W_WRECK"?xBreak(t):0),0)}/* REFLECT on an ATTACK: its own block is added to the hit */
    else if(T==="DEFEND"){if(I.cascade&&t.blk>0){const x=nextOf(j,dirOf(j),true,u=>u.blk===0);if(x>=0){j=x;t=s.w[j]}}
      const v0=vOf(t)+(own==="P"?pn(s,"W_PATCH")+pn(s,"I_BLASTDOORS"):0);for(const k of I.sts){t.st[k]=0;t.res[k]=true}/* the cleanse comes before the block: a DEFEND holding CORRODE lets its ally take block again */
      const v=gb(t,v0);if(I.follow&&t.blk>0)again=1;t.blk+=v;if(I.drain)t.dr=true;if(late)t.kb+=v;if(I.reflect){if(TL)xGuard(s,TL,t);else t.rf=true}if(I.counter)t.cm=true;
      if(I.thorns)t.st.THORNS=Math.min(CFG.stMax,t.st.THORNS+CFG.thorns*I.thorns);/* per THORNS card the DEFEND holds */fx.push({j,blk:v})}
    else if(T==="HEAL"&&I.drain){if(t.o===own&&!hay)continue;const d=vOf(t)+ex(t);t.hp-=d;dealt+=d;const f={j,d,b:0};fx.push(f);if(brk(s,t,j,f))flips++}/* DRAIN: the heal is damage, block does not stop it */
    else if(T==="HEAL"){if(I.cascade&&t.hp>=t.max){const x=nextOf(j,dirOf(j),true,u=>u.hp<u.max);if(x>=0){j=x;t=s.w[j]}}
      for(const k of I.sts)t.st[k]=0;/* the cleanse comes first: a HEAL holding TOXIN is the antidote */const v=vOf(t);const h=t.core?0:healOn(s,t,v);
      if(h<0){const f={j,d:-h,b:0,tx:1};fx.push(f);brk(s,t,j,f);continue}/* TOXIN turned the heal into damage */
      if(I.follow&&!t.core&&t.hp<t.max)again=1;/* FOLLOW-UP on a HEAL: still wounded after the heal */if(I.reflect&&v>h)xOver(TL,t,v-h);fx.push({j,h});
      if(own==="C"&&ENEMIES[s.eid].pw==="STERILE")for(const k of STAT)t.st[k]=Math.max(0,t.st[k]-CFG.sterile)}
    else{if(t.o===own&&!hay)continue;if(I.cascade&&I.sts.length&&I.sts.every(k=>t.st[k]>0)){const x=nextOf(j,dirOf(j),false,u=>I.sts.some(k=>u.st[k]===0));if(x>=0){j=x;t=s.w[j]}}
      if(I.follow&&I.sts.some(k=>t.st[k]>0))again=1;/* FOLLOW-UP on a STATUS: the target already has that status, so the action repeats */
      const v=vOf(t);for(const k of I.sts){if(t.res[k])continue;if(t.mir||t.ft>1)applySt(s,t,k,1+v,w);else if(!anti(s,t,k,own)){const j9=t.st[k];t.st[k]=Math.min(CFG.stMax,Math.max(1,t.st[k]*2)+v+(own==="P"&&s.pw.AMPLIFIER?CFG.amplifier*pm(s):0)+(own==="P"&&k===SG?shot:0)+(own==="P"&&k==="JAM"?pn(s,"SIGNAL"):0));if(s.pk.W_LINES)t.st[k]=Math.min(CFG.stMax,j9+xMore(s,t,k,t.st[k]-j9,w));if(TL&&k==="JAM")xJammed(s,t,j9);if(own==="P")sideFx(s,t,k)}}
      if(own==="P"&&t.o==="C")for(const k of xst)applySt(s,t,k,1,w);
      const f={j,st:I.sts.concat(own==="P"?xst:[])};if(f.st.length)fx.push(f);steal(t);if(brk(s,t,j,f))flips++}}
  if(I.probe&&own==="P"){if(T==="ATTACK")s.bonus+=CFG.probe*fx.filter(f=>f.d!==undefined&&f.j!==i).length;else if(T==="STATUS")s.reveal=true;else s.bonus+=CFG.probe}
  if(T==="STATUS"&&I.reflect)w.mir=true;if(TL&&TL.tl)xDone(s,i,I,TL,xNum(TL,val),hit,fx);
  if(I.drain&&T==="ATTACK"&&w.o===own&&w.hp>0&&!w.core&&dealt>0)healOn(s,w,dealt);/* DRAIN on an ATTACK heals itself for what it dealt */
  if(hay&&!I.gh&&w.st.HAYWIRE>0)w.st.HAYWIRE--;/* a wedge taken during its own action was already cleared */
  if(wk&&w.st.WEAKENED>0)w.st.WEAKENED--;
  /* WILDFIRE: an action of yours that hit 3 or more wedges leaves EXPOSED and WEAKENED on the corp wedges it hit */
  if(own==="P"&&s.pw.WILDFIRE){const hs=[];for(const f of fx)if(f.d!==undefined&&f.j!==i&&!hs.includes(f.j))hs.push(f.j);
    if(hs.length>=CFG.wildfire)for(const j of hs){const t=s.w[j];if(t.o!=="C")continue;applySt(s,t,"EXPOSED",1,w);applySt(s,t,"WEAKENED",1,w);if(brk(s,t,j,null))flips++}}
  /* CHAIN BLAST: an action of yours that reaches 3 or more wedges took one of them: the other corp wedges it reached take damage (block does not stop it) */
  if(own==="P"&&s.pk.CHAINB&&tg.length>=PERKS.CHAINB.n2&&fx.some(f=>f.flip==="P"&&tg.includes(f.j)))for(const j of tg){const t=s.w[j];if(t.o!=="C")continue;const d=pn(s,"CHAINB")+ex(t);t.hp-=d;const f={j,d,b:0,cb:1};fx.push(f);if(brk(s,t,j,f))flips++}
  if(clus)for(const j of tg){const t=s.w[j];if(t.o==="C"&&!t.res.MARK)t.st.MARK=Math.min(CFG.stMax,t.st.MARK+pn(s,"I_CLUSTERPACK"))}
  if(w.o===own&&w.hp<=0){const f={j:i,d:0,b:0};fx.push(f);brk(s,w,i,f)}
  if(s.ac)xNote(s,i,own,fx);ev.push({k:"act",i,o:own,late:!!late,fx,snap:s.lite?null:clone(s.w)});return flips*10+again}
function activate(s,i,o,ev){const w=s.w[i];if(w.o!==o||w.fl||s.done[i]||w.sl>0)return;s.done[i]=1;const I=info(s,i);let acted=false,extra=0,na=0;const rq=[];if(I.t==="NULL"||I.off)return;/* v28: a NULL wedge does nothing (JAM and buffs on it are not spent) */
  if(I.bomb){w.b=w.b.filter(k=>k!=="BOMB").concat("ARMED");ev.push({k:"skip",arm:1,i,o,fx:[],snap:s.lite?null:clone(s.w)});return}
  /* PARALLAX: your wedge under a needle heals before it acts */
  if(o==="P"&&s.pk.I_PARALLAX&&pointed(s,i)&&!w.core&&healOn(s,w,pn(s,"I_PARALLAX"))<0)brk(s,w,i,null);
  /* SPARE PARTS: a wedge of yours whose type you changed this turn heals before it acts */
  if(o==="P"&&w.o==="P"&&s.pk.I_SPAREPARTS&&s.tk["rt"+i]&&!w.core&&healOn(s,w,pn(s,"I_SPAREPARTS"))<0)brk(s,w,i,null);
  for(let n=0;n<I.times+extra;n++){if(w.o!==o||w.fl)break;
    const J=w.jm&&s.tl?xJam(s,w,i,I):I;if(w.o!==o||w.fl)break;if(J===I&&w.st.JAM>0){w.st.JAM--;ovr(s,w,i);ev.push({k:"skip",i,o,fx:[],snap:s.lite?null:clone(s.w)})}else if(I.tl==="SHRAPNEL"){s.late.push({i,I,n:na++});acted=true}else{const f=doAct(s,i,J,ev,false,na++,n>=I.times&&(rq[n-I.times]||1));acted=true;if(I.tl==="VETHANDS"&&f%10&&n>=I.times&&extra<CFG.followMax){const L=(rq[n-I.times]||1)+1;if(I.val+(I.t==="STATUS"?1:0)>L-1)rq[extra++]=L}
      /* FOLLOW-UP: the target already had it, so the action repeats once (a repeat does not repeat again). RAMPAGE: once more per wedge it breaks. */
      if(I.follow&&f%10&&n<I.times&&extra<CFG.followMax)extra+=o==="P"&&s.pw.MOMENTUM?CFG.momentum:CFG.follow;
      if(I.ramp&&f>=10&&extra<CFG.followMax)extra+=Math.floor(f/10)}}
  if(o==="P"&&na>=2&&s.pk.I_CORTEX&&!s.fk.cortex){s.fk.cortex=1;s.spoil+=pn(s,"I_CORTEX")}
  if(acted&&w.o===o){if(I.delay&&o==="P")s.late.push({i,I,n:na});
    if(o==="P"&&s.pw.RECYCLE&&!s.rec&&!w.hw){const k=w.b.find(x=>CARDS[x]);if(k)s.rec=k}
    w.b=(w.hw?w.b.filter(k=>k!=="ARMED"):[]).concat(w.sto);w.sto=[]}}
/* the named states wedge i is in right now (names only: nothing reads this to resolve a turn) */
const STATE_CARD={EMPOWERED:"AMP",HASTED:"OVERCLOCK",HOT:"HOT",LATE:"DELAY",LOCKED_ON:"LOCKON"};
const STATE_NAMES=["BLOCK","IMMUNE","FORTIFIED","EMPOWERED","HASTED","HOT","LATE","LOCKED_ON","CONVERTED","THREAT","UNDER_NEEDLE","JUST_TAKEN","REFLECTING","COUNTER","MIRROR","LEECH","CHARGED"];
/* the guard flags (tag sheet v3): set by a DEFEND / STATUS action, cleared when the turn ends */
const STATE_FLAG={REFLECTING:"rf",COUNTER:"cm",MIRROR:"mir",LEECH:"dr"};
function states(s,i){const w=s.w[i];const I=info(s,i);const out=[];const pt=pointed(s,i);
  if(w.blk>0)out.push("BLOCK");if(Object.keys(w.res).length)out.push("IMMUNE");if(w.blk>0&&(w.kb>0||(w.o==="P"&&s.pw.BULWARK)))out.push("FORTIFIED");
  for(const k in STATE_CARD)if(w.b.includes(STATE_CARD[k])||(k==="EMPOWERED"&&w.o==="C"&&I.ofs&&s.enr>0))out.push(k);
  if(I.t!==w.t)out.push("CONVERTED");if(pt&&w.o==="C")out.push("THREAT");if(pt)out.push("UNDER_NEEDLE");if(w.fl)out.push("JUST_TAKEN");if(w.b.includes("ARMED"))out.push("CHARGED");/* TIME BOMB sat out: its next action counts double (either side) */for(const k in STATE_FLAG)if(w[STATE_FLAG[k]])out.push(k);return out}
const owned=(s,o)=>s.w.filter(w=>w.o===o).length;
function settle(s){if(s.mode==="core"){const c=s.w.find(w=>w.core);if(c)s.integ=Math.max(0,c.hp)}
  s.outcome=s.down?"lose":(s.x?xBeaten(s):!owned(s,"C"))?"win":!owned(s,"P")?"lose":"";
  if(s.outcome==="win"&&s.pk.W_TILL&&!s.fk.till){s.fk.till=1;s.cred+=pn(s,"W_TILL")}return s.outcome}
/* SEND IT: your wedges (HEAL, DEFEND, STATUS, ATTACK), corp wedges (same order), your DELAY wedges again, virus, outcome. Won when every wedge is yours. */
function resolve(s){const ev=[];if(s.outcome)return ev;const FZ=freeze(s);const ord=order(s);if(s.tl||s.pk.W_COUNTER)xBegin(s);s.late=[];s.q=[];s.kl=0;s.fuI={};s.predT=predTarget(s);
  /* v21: CROSSFIRE NEXUS reads the wheel as it stood when SEND IT started (sn: c = the corp's first ATTACK wedge, t = what each wedge of yours reaches as an ATTACK); UNBROKEN LINE counts takes from here */
  s.sn=null;if(s.pw.NEXUS||uq(s,"NEXUS")){const t={};s.w.forEach((w,x)=>{if(w.o==="P")t[x]=nxOf(s,x)});s.sn={c:firstAtk(s),t}}
  if(s.pw.ULINE)s.tk.ul0=s.tk.takes||0;
  /* start of SEND IT. TRACKER: every MARKED corp wedge takes damage. AUTO-DOC: one status off your weakest wedge that holds one */
  if(s.pk.I_TRACKER){const fx=[];s.w.forEach((w,j)=>{if(w.o==="C"&&w.st.MARK>0){const d=pn(s,"I_TRACKER")+ex(w);w.hp-=d;const f={j,d,b:0};fx.push(f);brk(s,w,j,f)}});if(fx.length)ev.push({k:"perk",id:"I_TRACKER",i:-1,fx,snap:s.lite?null:clone(s.w)})}
  if(s.pk.I_AUTODOC){const b=weakest(s,w=>kinds(w)>0);if(b>=0){const k=Object.keys(STATUSES).find(q=>!STATUSES[q].helps&&s.w[b].st[q]>0);s.w[b].st[k]=0}}
  /* the late step: your DELAY wedges act again (FUSE WIRE: before the corp's ATTACK wedges; DEMOLITIONS: a JAM does not stop it) */
  let lateDone=false;const runLate=()=>{if(lateDone)return;lateDone=true;
    for(const L of s.late)for(let q=0;q<(s.pw.DOUBLETAP?2:1);q++){const w=s.w[L.i];if(w.o!=="P"||w.fl||!owned(s,"C"))break;/* DOUBLE TAP: every late action happens twice */
      if(w.st.JAM>0&&!s.pk.I_DEMOLITIONS){w.st.JAM--;ev.push({k:"skip",i:L.i,o:"P",late:true,fx:[],snap:s.lite?null:clone(s.w)})}else doAct(s,L.i,L.I,ev,true,L.n+q)}
    s.late=[]};
  for(const o of ["P","C"]){s.done={};if(s.x)xPhase(s,o);
    for(const w of s.w)if(w.o===o){w.blk=o==="P"&&s.pw.BULWARK?w.blk:w.kb;w.kb=0;w.res={};w.rf=w.cm=w.mir=false;w.fu=0;w.dr=false;if(w.ft)delete w.ft;if(w.pd)delete w.pd}
    for(const i of ord){if(o==="C"&&s.pk.I_FUSEWIRE&&s.tl!=="SHRAPNEL"&&s.w[i].o==="C"&&s.w[i].t==="ATTACK")runLate();activate(s,i,o,ev);
      while(s.q.length){const j=s.q.shift();const x=s.w[j];if(o==="P"&&x.o==="P"&&x.fl){x.fl=false;activate(s,j,"P",ev)}}}
    s.q=[];if(!owned(s,"C")||!owned(s,"P"))break}
  runLate();s.q=[];s.done={};
  const fx=[];s.w.forEach((w,j)=>{if(w.st.VIRUS>0&&!xShut(s,j)){const d=w.st.VIRUS+ex(w)+(w.o==="C"?pn(s,"I_PLAGUE")+(w.st.VIRUS>=PERKS.I_PYRE.n2?pn(s,"I_PYRE"):0):0)+heart(s,w);w.hp-=d;if(!(w.o==="C"&&s.pw.INCUBATE))w.st.VIRUS--;const f={j,d,v:1};fx.push(f);brk(s,w,j,f)}if(w.st.EXPOSED>0)w.st.EXPOSED--;if(w.st.CORRODE>0)w.st.CORRODE--;if(w.st.THORNS>0)w.st.THORNS--});
  s.q=[];if(fx.length)ev.push({k:"tick",i:-1,fx,snap:s.lite?null:clone(s.w)});s.fuI={};
  /* v21, end of SEND IT (only while both sides own a wedge). DEAD AIR: corp wedges still holding JAM take damage. SPREADING BRAND: every marked corp wedge gives MARK to the corp wedges right beside it (all at once).
     UNBROKEN LINE's cost: corp wedges your wedges did not hit this turn heal */
  if(owned(s,"C")&&owned(s,"P")){const fx2=[];
    if(s.pw.DEADAIR)s.w.forEach((w,j)=>{if(w.o==="C"&&w.st.JAM>0){const d=CFG.deadAir+ex(w);w.hp-=d;const f={j,d,b:0};fx2.push(f);brk(s,w,j,f)}});
    if(s.pw.BRAND){const add={};s.w.forEach((w,j)=>{if(w.o==="C"&&w.st.MARK>0)for(const x of [mod(j+1),mod(j-1)])if(s.w[x].o==="C"&&!s.w[x].res.MARK)add[x]=(add[x]||0)+CFG.brand});
      for(const x in add)s.w[x].st.MARK=Math.min(CFG.stMax,s.w[x].st.MARK+add[x])}
    if(uq(s,"ULINE"))s.w.forEach((w,j)=>{if(w.o==="C"&&!s.tk["u"+j]&&healOn(s,w,CFG.harden)<0)brk(s,w,j,null)});
    s.q=[];if(fx2.length)ev.push({k:"perk",id:"DEADAIR",i:-1,fx:fx2,snap:s.lite?null:clone(s.w)})}
  /* v26: the SAPPER assist's charge goes off (block does not stop it) */
  {const fx3=[];s.w.forEach((w,j)=>{if(w.ch>0&&w.o==="C"&&!w.sl){const d=w.ch+ex(w);w.hp-=d;w.ch=0;const f={j,d,b:0};fx3.push(f);brk(s,w,j,f)}});s.q=[];if(fx3.length)ev.push({k:"perk",id:"AS_SAPPER",i:-1,fx:fx3,snap:s.lite?null:clone(s.w)})}
  /* end of SEND IT. OVERCHARGE: unspent energy heals your weakest wedge; OVERSEER: 1 per power in play */
  {const hn=(s.pk.I_OVERCHARGE?Math.min(s.en,pn(s,"I_OVERCHARGE")):0)+pn(s,"I_OVERSEER")*Object.keys(s.pw).length;
    if(hn>0&&owned(s,"C")){const b=weakest(s);if(b>=0&&healOn(s,s.w[b],hn)<0)brk(s,s.w[b],b,null)}}
  if(s.jq)xAfter(s,ev);if(s.x)xEnd(s,ev);xLate(s,ev);s.predT=-2;s.sn=null;thaw(s,FZ);settle(s);return ev}
/* the wheel turns, enrage, the corp's next buffs, new hand */
function advance(s){const E=ENEMIES[s.eid];const left=s.en;const turned=!s.anchor;const F0=freeze(s);if(!s.anchor){const k=spinOf(s);cleanse(s,k);s.rot=mod(s.rot+k)}s.anchor=false;s.turn++;for(const w of s.w){w.fl=false;w.fu=0;if(w.sr>0)w.sr--;else w.sd=false;/* FIELD REFIT: sr = turns a changed corp wedge stays changed */
    /* your block and guards did their job in the corp's turn: what would clear at SEND IT is not shown as still there */
    /* FORTIFIER: a wedge under a needle (after the turn) keeps its block; SANDBAG: every wedge keeps up to 1. What is kept also holds through the next SEND IT. */
    if(w.o==="P"){if(!s.pw.BULWARK)w.blk=w.kb=Math.max(w.kb,s.pk.FORT&&pointed(s,s.w.indexOf(w))?w.blk:0,Math.min(w.blk,pn(s,"W_SANDBAG")));w.rf=w.cm=w.mir=false;w.dr=false;w.res={}}}
  thaw(s,F0);bossTurn(s);xTurn(s,turned);const F1=freeze(s);/* v26: the boss's step; what is sealed now stays as it is through the start of the turn */
  if(turned)suite(s);/* TARGETING SUITE */
  {const n=s.turn-E.enrageFrom+1-pn(s,"I_FAILSAFE")+(uq(s,"DOUBLETAP")?CFG.doubleTapEnr:0)+(s.ens||0);s.enr=Math.max(0,Math.min(CFG.enrMax,n))+Math.max(0,n-CFG.enrMax-CFG.enrLift)}
  corpBuffs(s);s.discard.push(...s.hand);s.hand=[];drawN(s,handN(s)+s.bonus);s.bonus=0;
  if(s.rec){let x=s.discard.indexOf(s.rec);if(x>=0)s.discard.splice(x,1);else{x=s.draw.indexOf(s.rec);if(x>=0)s.draw.splice(x,1)}if(x>=0)s.hand.push(s.rec);s.rec=""}
  s.en=CFG.energy-(s.pw.FIRSTSTRIKE?CFG.firstStrikeCut:0)+s.spoil+(s.pw.CAPACITOR?left:0)+pn(s,"I_OVERVOLT")+(left===0?pn(s,"I_LEDGERCHIP"):0);s.spoil=0;s.belt=0;s.show=s.reveal;s.reveal=false;
  /* CHAIN RUNNER: one card costs 1 less for each wedge you took last turn */
  s.disc=s.pk.COMBO?(s.tk.takes||0)*pn(s,"COMBO"):0;s.tk={};xHand(s);dossier(s);quick(s);xFirstActs(s);thaw(s,F1)}
const board=s=>JSON.stringify([s.outcome,s.w.map(w=>[w.o,w.hp,w.blk,w.kb,w.st.VIRUS,w.st.JAM,w.st.MARK,w.b.join(","),w.fl?1:0,w.rf?1:0,w.cm?1:0,w.mir?1:0,w.hw?1:0,w.st.HAYWIRE,w.sd===true?1:w.sd||0,w.fu,w.dr?1:0,w.t[0],w.st.WEAKENED,w.st.TOXIN,w.st.EXPOSED,w.st.CORRODE,w.st.THORNS,w.sr,w.sl||0,w.ch||0].concat(w.jm||w.fs||w.ft||w.cw||w.pd?[[w.jm||0,w.fs||0,w.ft||0,w.cw||0].concat(w.pd?w.pd:[]).join()]:[]))].concat(s.x?[s.x,s.hand]:[]));
const kv=o=>Object.keys(o).sort().map(k=>k+":"+o[k]).join(",");
const digest=s=>JSON.stringify([s.turn,s.rot,s.en,s.enr,s.rng,s.hand,s.draw,s.discard,Object.keys(s.pw).sort(),s.spoil,s.bonus,s.show?1:0,s.rec,s.anchor?1:0,s.belt,s.integ,s.ib,s.down?1:0,s.life,Object.keys(s.pk).sort(),s.cred,s.disc,kv(s.tk),kv(s.fk),s.gi||0,kv(s.as||{}),s.bz?[s.bz.ph,s.bz.p3,s.bz.cur,s.bz.out.join("."),Object.keys(s.bz.off).sort().join(".")].join("/"):"",board(s)].concat(s.x?[s.x]:[],s.dmg?[s.dmg]:[],s.toll?["toll"+s.toll]:[]));
/* SURGE X spends all your energy; BELT FEED makes the first OVERCLOCK of a turn free */
const baseCost=(s,k)=>k==="SURGE"?Math.max(1,s.en):k==="OVERCLOCK"&&s.pw.BELT&&!s.belt?0:CARDS[k].cost;
/* perk discounts (never on SURGE X, never below 0): POWER CELL on powers, ZERO DAY on the turn's first card; then CHAIN RUNNER takes 1 more if something is left to pay */
const perkCut=(s,k)=>(CARDS[k].k==="power"?pn(s,"I_POWERCELL"):0)+(!s.tk.plays?pn(s,"I_ZERODAY"):0)+(k==="NUDGE"&&s.pk.I_SNAPNUDGE&&!s.tk.snap?CARDS[k].cost:0);/* SNAP NUDGE: the first NUDGE each turn is free */
const discUsed=(s,k)=>k!=="SURGE"&&s.disc>0&&baseCost(s,k)-perkCut(s,k)>0;
const costOf=(s,k)=>{const c=baseCost(s,k);return (k==="SURGE"||c<=0?c:Math.max(0,c-perkCut(s,k)-(discUsed(s,k)?1:0)))+(s.x?xCost(s,k):0)};
/* NUDGE: the one-step turn that puts wedge i under a needle (0 = none) */
const nudge=(s,i)=>{const L=needles(s),at=k=>L.includes(mod(i+s.rot+k));return at(1)?1:at(-1)?-1:!s.pk.I_LONGNUDGE?0:at(2)?2:at(-2)?-2:0};
/* i = one of your wedges for a buff or a targeted card, -1 for a card with no target */
function canPlay(s,h,i){const k=s.hand[h];if(s.outcome||!k)return false;{const g=guideStep(s);if(g&&!(g.do==="play"&&k===g.k&&i===g.i))return false}if(s.w[i]&&(s.w[i].sl>0||xShut(s,i)||(s.x&&xSleeps(s,i))))return false;const c=CARDS[k];if(costOf(s,k)>s.en)return false;const w=s.w[i];if(c.bs)return xCan(s,k,i);
  if(CONV[k]&&w&&w.o==="C")return !w.sd&&w.t!==CONV[k];
  if(c.k==="buff"||c.tg===1)return !!w&&w.o==="P"&&!(CONV[k]&&CONV[k]===w.t&&!w.sd)&&!(k==="TRIAGE"&&(w.core||w.hp>=w.max))&&(!c.only||w.t===c.only)&&!(k==="HARDWIRE"&&w.hw)&&!(k==="FIRENOW"&&w.fl)&&!(k==="OVERDRAW"&&(w.core||w.hp<=CFG.overdraw-pn(s,"I_BLOODBANK")));
  if(c.tg==="C")return !!w&&w.o==="C";if(c.tg==="X")return !!w&&w.o==="C"&&w.hp<CFG.execHp;if(c.tg==="H")return !!w&&w.o==="C"&&w.st.HAYWIRE>0;if(c.tg==="T")return !!w&&w.o==="C"&&pointed(s,i);if(c.tg==="N")return !!w&&nudge(s,i)!==0;
  return i===-1&&!(c.k==="power"&&s.pw[k])}
/* play a card, then the perks that count cards: BUFFERED CACHE, CAPACITOR (implant), GYRO STABILIZER, ROOT ACCESS, PRIMED */
function play(s,h,i){if(!canPlay(s,h,i))return false;if(guideStep(s))s.gi++;const FZ=freeze(s);const k=s.hand[h];const pay=costOf(s,k);const du=discUsed(s,k);const own0=owned(s,"P");const mine=i>=0&&s.w[i].o==="P"&&(CARDS[k].k==="buff"||CARDS[k].tg===1);
  const xa=s.x?xFirst(s):-1;play0(s,h,i);if(du)s.disc--;const np=s.tk.plays=(s.tk.plays||0)+1;if(s.x)xCard(s,k,np,xa,i);const sp0=s.tk.spent||0;s.tk.spent=sp0+pay;let dr=0;
  if(np===PERKS.I_BUFFERED.n2)dr+=pn(s,"I_BUFFERED");
  if(s.pk.I_CAPACITOR&&!s.fk.cap&&s.tk.spent>=PERKS.I_CAPACITOR.n2){s.fk.cap=1;dr+=pn(s,"I_CAPACITOR")}
  if(k==="NUDGE")dr+=pn(s,"I_GYROSTAB");
  /* v24: SNAP NUDGE is used; QUICK-CHANGE RIG (first mode card each turn); REMOTE; PLATED CHASSIS (the first card on a wedge of yours each turn: 1 block that holds through the corp's turn) */
  if(k==="NUDGE"&&s.pk.I_SNAPNUDGE)s.tk.snap=1;if(CONV[k]&&s.pk.I_QUICKCHANGE&&!s.tk.qc){s.tk.qc=1;dr+=pn(s,"I_QUICKCHANGE")}if(k==="HAYWIRE"||k==="PUPPET")dr+=pn(s,"I_REMOTE");
  if(mine&&s.pk.I_PLATED&&!s.tk.plate&&s.w[i].o==="P"){s.tk.plate=1;const g=gb(s.w[i],pn(s,"I_PLATED"));s.w[i].blk+=g;s.w[i].kb+=g}if(k==="JAM"||k==="BLACKOUT"||k==="SCRAMBLE")dr+=pn(s,"I_ROOTACCESS");
  if(s.pk.I_PRIMED&&!s.fk.primed&&CARDS[k].k==="now"&&owned(s,"P")>own0){s.fk.primed=1;dr+=pn(s,"I_PRIMED")}
  thaw(s,FZ);if(dr&&!s.outcome)drawN(s,dr);return true}
function play0(s,h,i){const k=s.hand.splice(h,1)[0];const c=CARDS[k];const x=s.en;s.en-=costOf(s,k);if(k==="OVERCLOCK"&&s.pw.BELT)s.belt=1;const w=s.w[i];
  if(CONV[k]&&w.o==="C"){w.sd=SDV[k];w.sr=pn(s,"REFIT");s.discard.push(k);return true}/* a mode card on a corp wedge: it acts as that type this turn, for its own side */
  /* FIELD MEDIC on your wedge: it also does one base HEAL action now (b = the buffs that action reads), like FIRE NOW */
  const medNow=b=>{if(w.fl)return;const sv=w.b;w.b=b;const I=info(s,i);w.b=sv;if(w.st.JAM>0)w.st.JAM--;else doAct(s,i,I,[],false,0);s.q=[];for(const t of s.w)if(t.o==="P")t.fl=false;settle(s)};
  if(c.k==="buff"){if(CONV[k]&&w.sd)w.sd=false;/* v28: a mode card of yours ends the type the corp gave this wedge */if(CONV[k]&&CONV[k]!==w.t&&(s.pk.RETOOL||s.pk.I_SPAREPARTS))s.tk["rt"+i]=1;/* RETOOL, SPARE PARTS: this wedge's type was changed this turn */
    /* SOLDER: every mode card on one of your wedges is permanent (the wedge IS that type from now on) */
    if(CONV[k]&&s.pw.SOLDER&&CONV[k]!==w.t){w.t=CONV[k];s.discard.push(k);if(k==="MEDIC")medNow([]);return true}
    if(k==="OVERDRAW")w.hp-=CFG.overdraw-pn(s,"I_BLOODBANK");/* BLOOD BANK: 1 less *//* paid when played, so the wheel shows it at once */
    const tw=s.pw.TWINSOUL&&!s.tk.twin;if(tw)s.tk.twin=1;/* TWIN SOUL: the first buff card each turn counts as two copies */
    for(let q=(k==="SURGE"?x:1)*(tw?2:1);q>0;q--)w.b.push(k);s.discard.push(k);if(k==="MEDIC")medNow(["MEDIC"]);return true}
  if(c.k==="power"){if(k==="HARDWIRE")w.hw=true;else s.pw[c.off?"_"+k:k]=1;if(k==="LIFELINE")s.ib+=CFG.lifeline*pm(s);/* +1 integrity shield for this fight */
    /* c.off: set only by the export's proof run; it switches a unique's LINE off (its cost stays) */
    if(!c.off){if(k==="ECHO"&&s.pw.LIFELINE)s.ib+=CFG.lifeline;/* ECHO CHAMBER after LIFELINE: the second shield comes now */
      if(k==="FIRSTSTRIKE")s.en+=CFG.firstStrike}
    if(k==="DEADHAND"||k==="TSUITE"){const b=weakest(s);if(b>=0)s.w[b].hp=Math.max(1,s.w[b].hp-CFG.uqPay)}
    return true}
  if(k==="BATTERY")s.en+=CFG.battery;
  else if(k==="BOOTSTRAP")drawN(s,CFG.bootstrap);
  else if(k==="FORTIFY"){const g=gb(w,CFG.fortify);w.blk+=g;w.kb+=g}
  else if(k==="PAYLOAD"){s.w.forEach((t,j)=>{if(t.o==="C"&&t.st.VIRUS>0){t.hp-=t.st.VIRUS+ex(t)+heart(s,t);brk(s,t,j,null)}});s.q=[]}
  else if(k==="MASTERKEY"){if(!c.off){w.hp=0;if(s.x)know(s,w,i);brk(s,w,i,null);s.q=[]}}/* takes the corp wedge under a needle, whatever its health */
  else if(k==="DETONATE"){const ev=[];s.w.forEach((t,j)=>{if(t.o!=="P"||t.fl||!t.b.includes("DELAY"))return;if(t.st.JAM>0)t.st.JAM--;else doAct(s,j,info(s,j),ev,false,0)});s.q=[]}
  else if(k==="FIRENOW"){const sv=w.b;w.b=[];const I=info(s,i);w.b=sv;if(w.st.JAM>0)w.st.JAM--;else doAct(s,i,I,[],false,0);s.q=[]}
  else if(k==="FIRESTORM"){s.w.forEach((t,j)=>{if(t.o!=="C"||xShut(s,j))return;const F=CFG.firestorm+ex(t);const b=Math.min(t.blk,F);t.blk-=b;if(F>b){t.hp-=F-b;brk(s,t,j,null)}});s.q=[]}
  else if(k==="SPIKE"){const d=CFG.spike+ex(w);const b=Math.min(w.blk,d);w.blk-=b;w.hp-=d-b;brk(s,w,i,null);s.q=[]}
  else if(k==="SCRAMBLE"){const n=w.st.JAM;if(n>0)for(const x of reachOf(s,i,1,true,false)){const u=s.w[x];if(u.o!=="C"||u.res.JAM)continue;u.st.JAM=Math.min(CFG.stMax,u.st.JAM+n);sideFx(s,u,"JAM");brk(s,u,x,null)}s.q=[]}
  else if(k==="PAINT"){if(!w.res.MARK){w.st.MARK=Math.min(CFG.stMax,w.st.MARK+CFG.paint);sideFx(s,w,"MARK");brk(s,w,i,null);s.q=[]}}
  else if(k==="BLACKOUT"){w.st.JAM=Math.min(CFG.stMax,w.st.JAM+CFG.blackout+pn(s,"SIGNAL"));sideFx(s,w,"JAM");brk(s,w,i,null);s.q=[]}
  else if(k==="HAYWIRE"){w.st.HAYWIRE=Math.min(CFG.stMax,w.st.HAYWIRE+(pointed(s,i)?CFG.haywireNeedle:CFG.haywire)+(s.fam==="haywire"?pn(s,"SHOT"):0));/* a THREAT acts twice, so both actions turn */sideFx(s,w,"HAYWIRE");
    /* BAD WIRING: the first HAYWIRE each turn also lands on the next corp wedge clockwise */
    if(s.pk.BADW&&!s.tk.bw){s.tk.bw=1;for(let q=1;q<N;q++){const x=mod(i+q);const u=s.w[x];if(u.o==="C"){u.st.HAYWIRE=Math.min(CFG.stMax,u.st.HAYWIRE+(pointed(s,x)?CFG.haywireNeedle:CFG.haywire));break}}}
    if(s.fam==="haywire")for(const q of tagSts(s))if(!w.res[q]){w.st[q]=Math.min(CFG.stMax,w.st[q]+1);sideFx(s,w,q)}/* the tag minors ride the signature card */brk(s,w,i,null);s.q=[]}
  else if(k==="PUPPET"){if(w.st.JAM>0){w.st.JAM--;ovr(s,w,i)}else doAct(s,i,info(s,i),[],false,0);s.q=[];s.late=[]}
  else if(k==="TRIAGE"){healOn(s,w,CFG.triage);brk(s,w,i,null);s.q=[]}
  else if(k==="EXECUTE"){w.hp=0;if(s.x)know(s,w,i);brk(s,w,i,null);s.q=[]}/* takes a weak corp wedge: no damage, so block does not stop it */
  else if(k==="NUDGE"){const d=nudge(s,i);cleanse(s,d);s.rot=mod(s.rot+d);suite(s)}
  else if(k==="ANCHOR")s.anchor=true;
  else if(k==="OVERDRIVE")s.en+=CFG.overdrive;
  /* a wedge you take while planning is yours for this SEND IT: it takes buffs and acts */
  for(const t of s.w)if(t.o==="P")t.fl=false;
  if(!c.x)s.discard.push(k);/* x: exhausted, out of the deck for the rest of the fight */settle(s);return true}
const needsWedge=k=>CARDS[k].k==="buff"||!!CARDS[k].tg;
function moves(s){const m=[];s.hand.forEach((k,h)=>{if(s.hand.indexOf(k)!==h)return;if(!needsWedge(k)){if(canPlay(s,h,-1))m.push({h,i:-1});return}s.w.forEach((w,i)=>{if(canPlay(s,h,i))m.push({h,i})})});return m}
function preview(s){const c=clone(s);c.lite=true;const ev=resolve(c);c.lite=false;return{after:c,ev,board:board(c)}}
/* a guided fight: null while the forced step is a card */
function endTurn(s){{const g=guideStep(s);if(g&&g.do!=="send")return null;if(g)s.gi++}const ev=resolve(s);const b=board(s);if(!s.outcome)advance(s);return{ev,board:b}}
/* a run: three fights in a row, after fights 1 and 2 a reward of 2 cards out of 4 (2 from the family, 2 from the pool) */
function newRun(fam,seed,mode){fam=FAMILIES[fam]?fam:"virus";seed=Math.max(1,Math.floor(+seed)||1);return{fam,seed,mode:mode||"",integ:null,idx:0,deck:STARTER(FAMILIES[fam].sig),rng:Math.imul(seed,40503)|0}}
/* the cards an operative can be offered: the growth cards of every family of its class, plus the shared pool; signatures are never offered */
function rewardPool(run){const cls=FAMILIES[run.fam].cls;let p=POOL.slice();for(const f in FAMILIES)if(FAMILIES[f].cls===cls)p=p.concat(FAMILIES[f].grow);return p.filter((k,n)=>p.indexOf(k)===n)}
/* each of the 4 cards: roll a rarity (CFG.rar), then a card of that rarity; no repeats inside one offer; an empty rarity falls to the next one down */
function offer(run){const r={rng:(run.rng+Math.imul(run.idx+1,7919))|0};const fresh=k=>!(CARDS[k].k==="power"&&!CARDS[k].tg&&run.deck.includes(k));
  const pool=rewardPool(run).filter(fresh);const out=[];
  for(let n=0;n<4&&out.length<pool.length;n++){const x=rnd(r)*100;const ra=x<CFG.rar.C?"C":x<CFG.rar.C+CFG.rar.U?"U":"R";const of=q=>pool.filter(k=>CARDS[k].r===q&&!out.includes(k));
    let c=of(ra);for(const q of ["C","U","R"])if(!c.length)c=of(q);out.push(c[Math.floor(rnd(r)*c.length)])}
  return out}
/* fight 2 is the family's counter enemy where one is built, else SEPSIS CLUSTER */
const COUNTER={virus:"purge",delay:"strike",chain:"firebreak",block:"sepsis"};
/* the elite set; a run's third fight is one of them (elite = its id, default the first) */
const ELITES=Object.keys(ENEMIES).filter(k=>ENEMIES[k].tier==="ELITE");
/* v27 the rack set. rackOrder(seed) = the set shuffled by the campaign seed (drawn once, at campaign start); street n (0-based) ends in rackOrder(seed)[n % set size]:
   the same street always ends in the same rack, and no rack comes twice before every rack came once */
const RACKS=Object.keys(ENEMIES).filter(k=>ENEMIES[k].tier==="RACK");
function rackOrder(seed){const r={rng:Math.imul(Math.max(1,Math.floor(+seed)||1),69069)|0};const a=RACKS.slice();for(let i=a.length-1;i>0;i--){const j=Math.floor(rnd(r)*(i+1));const x=a[i];a[i]=a[j];a[j]=x}return a}
const rackOf=(seed,street)=>rackOrder(seed)[(Math.max(0,Math.floor(+street)||0))%RACKS.length];
/* a run with a rack has a fourth fight: the rack (rack = its id) */
const runEnemies=(fam,elite,rack)=>[RUN[0],COUNTER[fam]||RUN[1],ELITES.includes(elite)?elite:RUN[2]].concat(RACKS.includes(rack)?[rack]:[]);
function runFight(run){return newFight(runEnemies(run.fam,run.elite,run.rack)[run.idx],run.seed+run.idx*101,run.fam,run.deck,{mode:run.mode,integ:run.integ})}
/* integrity carries from fight to fight */
function bank(run,s){if(run.mode)run.integ=s.integ;return run}
function take(run,cards){run.deck=run.deck.concat(cards);run.idx++;return run}
Object.assign(BOSS,MORE);return{TAL,paid,jmOf,swarmed,felt,whyHelp,whyPlay,idlePlay,added,wakes,helpHit,helpSpan,helperOf,LATE,tollOf,restSay,whyShut,fits:(a,b)=>FIT[a]===b,apart,poolSay,needles,share,offerSay,look,idle,spinsOf,openWheel,canDeal,deal,xShut,UNIQUES,PERKS,SIGNATURES,SIG_NUMBER,SIG_REACH,N,NEEDLES,CFG,STAT,STATUSES,KEYW,STATE_NAMES,tagsOf,states,kinds,CARDS,FAMILIES,POOL,RUN,STARTER,ENEMIES,ELITES,RACKS,rackOrder,rackOf,GUIDE,guideStep,BOSS,ASSIST,QORD,bars,bossPlan,canAssist,assist,assists,cname,mod,clone,pos,pointed,order,spinOf,script,newFight,reachOf,info,resolve,advance,board,digest,canPlay,play,moves,needsWedge,costOf,nudge,preview,endTurn,owned,newRun,offer,rewardPool,runFight,runEnemies,COUNTER,take,bank}
})();
/*ENGINE-END*/
if (typeof module === "object" && module.exports) module.exports = FW;

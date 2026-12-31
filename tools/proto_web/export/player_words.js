/* Player-text vocabulary pass (designer rulings 2026-11-17, brief RN1). Text only: ids, keys, ops and rules data are untouched.
   export_proto.js runs `fixWords` over each table before writing it; only the fields named in TEXT_KEYS are changed
   (the page's own text strings that reach the player), never code keys, "$fn:" references or dev notes.
   cards / programs -> payloads; runner (one person) -> operative; wedge -> segment. */
"use strict";
const TEXT_KEYS=new Set(["text","text_base","text_up1","text_up2","effect_text","plus","why","how","rule","weak","plan","netrun_passive","takeover_note","protocol_text","fire_text","tx"]);
/* tables whose top-level string values are player text keyed by id (protocol blurbs) */
const VALUE_TABLES=new Set(["protocols.json"]);
const SWAPS=[
  [/\bcards\b/g,"payloads"],[/\bCards\b/g,"Payloads"],[/\bCARDS\b/g,"PAYLOADS"],
  [/\bcard\b/g,"payload"],[/\bCard\b/g,"Payload"],[/\bCARD\b/g,"PAYLOAD"],
  [/\bprograms\b/g,"payloads"],[/\bPrograms\b/g,"Payloads"],[/\bPROGRAMS\b/g,"PAYLOADS"],
  [/\bprogram\b/g,"payload"],[/\bProgram\b/g,"Payload"],[/\bPROGRAM\b/g,"PAYLOAD"],
  [/\brunners\b/g,"operatives"],[/\brunner\b/g,"operative"],[/\bwedges\b/g,"segments"],[/\bwedge\b/g,"segment"]];
/* RN2 (designer 2026-11-18): the VIRUS card PAYLOAD is displayed as RUPTURE ("payloads" is the word for all cards). Applied BEFORE the swaps, so
   only the source's card-name mentions are renamed, never a PAYLOAD that the card -> payload swap produces. Ids and card keys stay. */
const CARD_RENAME=[[/\bPAYLOAD\b/g,"RUPTURE"]];
function fixText(s){if(typeof s!=="string"||s.startsWith("$fn:"))return s;let o=s;for(const [re,to] of CARD_RENAME)o=o.replace(re,to);for(const [re,to] of SWAPS)o=o.replace(re,to);return o}
function walk(v,key,all){
  if(typeof v==="string")return(all||TEXT_KEYS.has(key))?fixText(v):v;
  if(Array.isArray(v))return v.map(x=>walk(x,key,all));
  if(v&&typeof v==="object"){const o={};for(const k of Object.keys(v))o[k]=walk(v[k],k,all);if(o.id==="PAYLOAD"&&o.name==="PAYLOAD")o.name="RUPTURE";return o}
  return v}
/* rel = the table's file name (relative to data/) */
function fixWords(rel,obj){if(rel.startsWith("golden/")||rel==="code_only.json"||rel.startsWith("cell_"))return obj;/* V53: the cell tables keep the port's own words (card, wedge): they are the port's content text */return walk(obj,"",VALUE_TABLES.has(rel))}
module.exports={fixWords,fixText};

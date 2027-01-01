// FWB6: exports the wheel generator's data tables (pictogram / category-icon fragments, filter defs, constants) from the art
// generator chain (read-only source, default D:/rc_art/wv1) to scripts/ui/fw/wheel_glyphs.json, so FwWheelSvg never types a path.
// Run: node tools/fw_lab/gen/export_wheel_glyphs.mjs [--src D:/rc_art/wv1]
import fs from "node:fs"; import path from "node:path"; import vm from "node:vm"; import { fileURLToPath } from "node:url";
const here = path.dirname(fileURLToPath(import.meta.url));
const ai = process.argv.indexOf("--src"); const SRC = ai > 0 ? process.argv[ai + 1] : "D:/rc_art/wv1";
const FWD = path.join(SRC, "tools/art_pipeline/fourwedge"), WVD = path.join(SRC, "tools/art_pipeline/wheel");
const FW_FILES = ["fw7_lib.js","fw7_pages.js","fw8_lib.js","fw8_sheets.js","fw9_lib.js","fw9_sheets.js","fw9_more.js","fw10_data.js","fw10_lib.js","fw10_sheets.js",
  "fw11_lib.js","fw11_sheets.js","fw12_lib.js","fw12_sheets.js","fw13_data.js","fw13_lib.js","fw13_cards.js","fw13_sheets.js",
  "fw14_lib.js","fw14_cards.js","fw14_sheets.js","fw15_data.js","fw15_lib.js","fw15_cards.js","fw15_sheets.js","fw16_lib.js","fw16_cards.js","fw16_sheets.js","fw17_lib.js","fw17_sheets.js"];
const WV_FILES = ["wv1_lib.js","wv1_pages.js","wv2.js","wv3.js","wv4.js","wv5.js","wv6.js"];
const stub = new Proxy(function () {}, { get: (t, k) => k === Symbol.toPrimitive ? () => "" : stub, apply: () => stub, construct: () => stub });
const ctx = { console, Math, JSON, setTimeout: () => 0, document: stub, window: null, FW: stub, navigator: stub, performance: { now: () => 0 } };
ctx.window = ctx; vm.createContext(ctx);
const errs = [];
for (const [d, fs_] of [[FWD, FW_FILES], [WVD, WV_FILES]]) for (const f of fs_) {
  const p = path.join(d, f); if (!fs.existsSync(p)) { errs.push(f + ": missing"); continue; }
  try { vm.runInContext(fs.readFileSync(p, "utf8"), ctx, { filename: f }); } catch (e) { errs.push(f + ": " + String(e).slice(0, 160)); }
}
const out = vm.runInContext(`(()=>{const o={};
 o.OW10=OW10;o.INK9=INK9;o.WV=WV;o.WCAT=WCAT;o.TSHORT=TSHORT;o.BUFFC=BUFFC;o.BUFFT=BUFFT;o.SGLY=SGLY;o.HARM=HARM;o.SA=SA;o.RA=RA;
 o.FONTS={FPEN,FSTEN,FMONO,FUI};o.G3=G3;
 o.icon={};for(const t of Object.keys(ICON13))o.icon[t]=ICON13[t]();
 o.pic={};for(const n of ["VIRUS","JAM","MARK","HASBLOCK","IMMUNE"]){const P=PIC10[n];if(!P){o.pic[n]=null;continue}
   o.pic[n]=P.raw?{raw_solid:P.raw({solid:true}),raw:P.raw({solid:false})}:{w:P.w(),k:P.k?P.k():null}}
 for(const k of Object.keys(DEF7))delete DEF7[k];filtersWV2();filters14();o.defs=Object.assign({},DEF7);
 return o})()`, ctx);
out.source = SRC; out.load_errors = errs;
fs.writeFileSync(path.join(here, "../../../scripts/ui/fw/wheel_glyphs.json"), JSON.stringify(out, null, 1));
console.log("wrote wheel_glyphs.json; load errors:", errs.length); errs.forEach(e => console.log(" ", e));

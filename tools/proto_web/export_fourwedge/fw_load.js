/* Shared by export_fw.js and replay_golden.js: loads the engine block of four_wedge.html and builds the digest. */
"use strict";
const fs = require("fs"), path = require("path");
function load() { const page = fs.readFileSync(path.join(__dirname, "..", "four_wedge.html"), "utf8");
  const m = page.match(/\/\*ENGINE-BEGIN\*\/([\s\S]*?)\/\*ENGINE-END\*\//); if (!m) throw new Error("engine block not found");
  return { FW: new Function(m[1] + ";return FW")(), engineSrc: m[1], page }; }
/* the object literal after `const NAME=` in a source text, evaluated */
function literal(src, name) { const a = src.indexOf("const " + name + "="); if (a < 0) throw new Error("const " + name + " not found"); let i = a + name.length + 7, d = 0, q = "";
  const open = src[i]; if (open !== "{" && open !== "[") throw new Error(name + " is not a literal");
  for (let j = i; j < src.length; j++) { const ch = src[j]; if (q) { if (ch === "\\") j++; else if (ch === q) q = ""; continue; }
    if (ch === '"' || ch === "'" || ch === "`") q = ch; else if (ch === "{" || ch === "[") d++; else if (ch === "}" || ch === "]") { if (--d === 0) return new Function("return " + src.slice(i, j + 1))(); } }
  throw new Error(name + ": no end"); }
function fnSrc(src, name) { const a = src.indexOf("function " + name + "("); const b = src.indexOf("\n", a); return src.slice(a, b); }
/* the state after a step, as plain data: FW.digest with its board string unpacked */
function digest(FW, s) { const d = JSON.parse(FW.digest(s)); d[d.length - 1] = JSON.parse(d[d.length - 1]); return d; }
module.exports = { load, pageConst: literal, engineConst: literal, fnSrc, digest };

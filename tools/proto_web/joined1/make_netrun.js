#!/usr/bin/env node
/* Takes the two halves of the joined game from their own prototypes, neither of which is changed:
     netrun.js   from ../campaign_auto.html (Campaign B): its whole script inside one function, with net_glue.js and net_ui.js added at the end; its styles made to fit a shadow root
     raid.js     from ../raid_mock_slowburn13/: maps.js, ground.js, sim.js word for word
     raid_ui.js  from ../raid_mock_slowburn13/index.html: its page script inside one function, its styles and its body
   node tools/proto_web/joined1/make_netrun.js [--check]     --check writes nothing and says whether the files are up to date */
'use strict';
const fs = require('fs'), path = require('path'), HERE = __dirname, WEB = path.join(HERE, '..'), RAID = path.join(WEB, 'raid_mock_slowburn13');
const read = f => fs.readFileSync(f, 'utf8').replace(/\r\n/g, '\n');
/** Replaces one piece of source, which has to be there exactly once: a changed prototype then fails here and not in the game. */
function swap(text, from, to) { const n = text.split(from).length - 1; if (n !== 1) throw new Error('found ' + n + ' times, not once: ' + from.slice(0, 90)); return text.replace(from, () => to); }
/** Styles for a shadow root: the variables on the host, what was meant for the page's body on an element of the class body. */
const scoped = css => css.replace(/:root\b/g, ':host').replace(/(^|[\s,}>])html\s*,\s*body\b/g, '$1.body').replace(/(^|[\s,}])body(?=[\s,{.:\[])/g, '$1.body');

function netrun() {
  const html = read(path.join(WEB, 'campaign_auto.html')), css = html.match(/<style>([\s\S]*?)<\/style>/)[1], glue = read(path.join(HERE, 'net_glue.js')), ui = read(path.join(HERE, 'net_ui.js'));
  let code = html.match(/<script>([\s\S]*)<\/script>/)[1];
  code = swap(code, 'return{init,refresh}})();', ui + '\nreturn{init,refresh,jn:JN_UI}})();');
  code = swap(code, 'if(typeof document!=="undefined"){UI.init();if(DEV.ui)DEV.ui.mount()}', glue);
  return '/* Made by make_netrun.js from ../campaign_auto.html, net_glue.js and net_ui.js. Do not edit. */\n' +
    '(function (root, make) { if (typeof module === "object" && module.exports) module.exports = make; else root.JoinedNet = make; })(typeof self !== "undefined" ? self : this, function (env) {\n' +
    '"use strict"; const window = env.window, document = env.document, localStorage = env.localStorage, innerWidth = 1400, innerHeight = env.height || 800;\n' +
    'const JN_CSS = ' + JSON.stringify(scoped(css)) + ';\n' + code.replace(/^\s*"use strict";/, '') + '\n});\n';
}
function raid() {
  return '/* Made by make_netrun.js from ../raid_mock_slowburn13/ (maps.js, ground.js, sim.js, word for word). Do not edit. */\n' + ['maps.js', 'ground.js', 'sim.js'].map(f => '// ---- ' + f + ' ----\n' + read(path.join(RAID, f))).join('\n');
}
/** The page of Slow Burn 13 as a function (env): the script it had, on the fake document and window it is given. joined_page.js starts it. */
function raidUi() {
  const html = read(path.join(RAID, 'index.html')), css = html.match(/<style>([\s\S]*?)<\/style>/)[1], body = html.slice(html.indexOf('</style>') + 8, html.indexOf('<script src=')); let code = html.slice(html.lastIndexOf('<script>') + 8, html.lastIndexOf('</script>'));
  RAID_EDITS.forEach(([from, to]) => { code = swap(code, from, to); });
  return '/* Made by make_netrun.js from ../raid_mock_slowburn13/index.html. Do not edit. */\nself.JoinedRaid = { css: ' + JSON.stringify(scoped(css)) + ',\n body: ' + JSON.stringify(body) + ',\n run: function (env) {\n' +
    'const window = env.window, document = env.document, localStorage = env.localStorage, location = env.location, addEventListener = env.window.addEventListener, SlowBurn = env.S;\n' + code + '\nreturn { frame, begin, act, onward, help, busy: () => running || !!rush, ui: window.UI };\n} };\n';
}
/** What the page of the raids does differently here: the joined page starts it, starts over for it, and says how many would be left for the last netrun. */
const RAID_EDITS = [
  ["camp = S.newCampaign(seed, jump || false);", "camp = env.camp();"],
  ["if (k === 'over') { begin(camp.seed + 1); return; }", "if (k === 'over') return;"],
  ["const crew = '<div class=\"note\">Crew: '", "const crew = env.leftSay(s) + '<div class=\"note\">Crew: '"],
  ["{ const q = window.location && window.location.search ? new URLSearchParams(window.location.search) : null; begin(q && parseInt(q.get('seed'), 10) || 1, q && q.get('last') ? 'last' : q && q.get('raid') === '3'); }", ""],
  ["window.addEventListener('resize', () => frame());", "window.addEventListener('resize', () => { if (camp) frame(); });"]
];
const FILES = { 'netrun.js': netrun, 'raid.js': raid, 'raid_ui.js': raidUi };
module.exports = { read, swap, scoped, FILES, HERE, RAID, WEB, raid };
function main() {
  const check = process.argv.includes('--check'); let bad = 0;
  Object.entries(FILES).forEach(([f, make]) => { const now = make(), at = path.join(HERE, f), same = fs.existsSync(at) && read(at) === now; if (check) { if (!same) bad++; console.log((same ? 'up to date  ' : 'OLD         ') + f); } else { fs.writeFileSync(at, now); console.log(f + ' ' + Math.round(now.length / 1024) + ' KB' + (same ? ', as it was' : '')); } });
  process.exitCode = bad ? 1 : 0;
}
if (require.main === module) main();

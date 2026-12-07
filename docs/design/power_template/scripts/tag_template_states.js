// Refreshes states_v1_3 / states_cut_v1_3 in data/tag_template.json from data/tag_status_sheet.json (run after
// tag_status_sheet.js). Usage: node tag_template_states.js <power_template dir>
const fs = require('fs');
const root = process.argv[2] || '.';
const p = root + '/data/tag_template.json';
const j = JSON.parse(fs.readFileSync(p, 'utf8'));
const sheet = JSON.parse(fs.readFileSync(root + '/data/tag_status_sheet.json', 'utf8')).rows;
const st = r => r.kind === 'STATUS' || r.kind === 'STATE';
j.states_v1_3 = sheet.filter(r => st(r) && r.fw !== 'CUT' && r.fw !== 'RAID').map(r => ({ id: r.id, kind: r.kind === 'STATUS' ? 'harms' : 'helps',
  family: r.family, sub_family: r.sub_family, leaves: r.leaves, sides: r.sides, phase: r.phase }));
j.states_cut_v1_3 = sheet.filter(r => st(r) && r.fw === 'CUT').map(r => r.id);
fs.writeFileSync(p, JSON.stringify(j, null, 2) + '\n');
console.log('states', j.states_v1_3.length, 'cut', j.states_cut_v1_3.join(','), 'families', Object.keys(j.families).length);

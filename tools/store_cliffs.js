// Collects the ROW lines of tools/make_cliffs.gd into scripts/logic/clings.gd.
// usage: node tools/store_cliffs.js <log> ...   (rows already stored are kept)
const fs = require('fs'), out = 'scripts/logic/clings.gd', data = {};
const add = (k, r) => { (data[k] ??= new Map()).set(r.r, r); };
if (fs.existsSync(out)) for (const m of fs.readFileSync(out, 'utf8').matchAll(/^\t"(\w+)": \[\r?\n([\s\S]*?)^\t\],/gm)) for (const l of m[2].split('\n')) if (l.trim()) add(m[1], JSON.parse(l.trim().replace(/,$/, '')));
for (const f of process.argv.slice(2)) for (const l of fs.readFileSync(f, 'utf8').split('\n')) { const m = l.match(/^ROW (\w+) (\{.*\})/); if (m) add(m[1], JSON.parse(m[2])); }
let t = 'class_name Clings\n## Wall sections for free climbing, found by tools/make_cliffs.gd and stored by\n## tools/store_cliffs.js. Rows from the bottom up, see cling.gd for the letters.\n\nconst DATA := {\n';
for (const k of Object.keys(data).sort()) t += `\t"${k}": [\n` + [...data[k].values()].map(r => '\t\t' + JSON.stringify(r) + ',\n').join('') + '\t],\n';
fs.writeFileSync(out, t + '}\n');
console.log(Object.entries(data).map(([k, v]) => k + ':' + v.size).join(' '));

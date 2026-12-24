// Finds sliding-slab yards for three difficulties. For each random yard it maps
// every reachable position, then measures the distance to freedom from all of
// them, so a start with exactly the wanted number of slides can be picked.
// node tools/make_slabs.js [seed]  ->  BANK lines for scripts/logic/bank.gd
const N = 6, want = { slabs1: [9, 13], slabs2: [18, 24], slabs3: [26, 48] }, got = { slabs1: [], slabs2: [], slabs3: [] }, seen = new Set();
let seed = +(process.argv[2] || 1) * 7919;
const rnd = n => { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) % n; };
function next(b, s) { const g = new Int8Array(36).fill(-1), out = []; b.forEach((r, i) => { for (let t = 0; t < r[2]; t++) g[r[3] ? (s[i] + t) * 6 + r[0] : r[1] * 6 + s[i] + t] = i; });
  for (let i = 0; i < b.length; i++) for (const d of [-1, 1]) { const to = s[i] + d, L = b[i][2]; if (to < 0 || to + L > N) continue; const q = d > 0 ? to + L - 1 : to; if (g[b[i][3] ? q * 6 + b[i][0] : b[i][1] * 6 + q] >= 0) continue; const n = s.slice(); n[i] = to; out.push([n, i]); } return out; }
function explore(b) { const s0 = b.map(q => q[3] ? q[1] : q[0]), all = new Map([[s0.join(""), s0]]); let q = [s0];
  while (q.length) { const nx = []; for (const s of q) for (const [n] of next(b, s)) { const k = n.join(""); if (!all.has(k)) { all.set(k, n); nx.push(n); } } q = nx; if (all.size > 26000) return null; }
  const dist = new Map(); q = []; for (const [k, s] of all) if (s[0] === N - 2) { dist.set(k, [0, 0, 0]); q.push(s); } if (!q.length) return null;
  while (q.length) { const nx = []; for (const s of q) { const [d, o, c] = dist.get(s.join("")); for (const [n, i] of next(b, s)) { const k = n.join(""); if (!dist.has(k)) { dist.set(k, [d + 1, o + (b[i][3] ? 0 : 1), c + (b[i][3] ? 1 : 0)]); nx.push(n); } } } q = nx; }
  return [all, dist]; }
const t0 = Date.now();
while (Date.now() - t0 < 24000 && Object.values(got).some(a => a.length < 24)) {
  const g = new Int8Array(36), b = [], put = (x, y, L, v) => { const c = []; for (let t = 0; t < L; t++) { const X = v ? x : x + t, Y = v ? y + t : y; if (X > 5 || Y > 5 || g[Y * 6 + X]) return; c.push(Y * 6 + X); } c.forEach(k => g[k] = 1); b.push([x, y, L, v]); };
  put(rnd(2), 2, 2, 0); const n = 8 + rnd(5); for (let t = 0; t < 70 && b.length < n; t++) { const v = rnd(2); const y = rnd(6); if (!v && y === 2) continue; put(rnd(6), y, rnd(3) ? 2 : 3, v); }
  const id = JSON.stringify(b.map(q => [q[3] ? q[0] : q[1], q[2], q[3]]).sort()); if (seen.has(id)) continue; seen.add(id);
  const r = explore(b); if (!r) continue; let top = 0; for (const v of r[1].values()) top = Math.max(top, v[0]);
  for (const k of ["slabs3", "slabs2", "slabs1"]) { if (got[k].length >= 24 || top < want[k][0]) continue; const goal = Math.min(top, want[k][1]);
    for (const [key, v] of r[1]) if (v[0] === goal && Math.min(v[1], v[2]) >= 3) { const s = r[0].get(key); got[k].push(b.map((q, i) => q[3] ? [q[0], s[i], q[2], 1] : [s[i], q[1], q[2], 0])); break; } break; } }
for (const k in got) { console.log(`BANK ${k} ${JSON.stringify(got[k])}`); console.log(`INFO ${k} kept ${got[k].length}`); }

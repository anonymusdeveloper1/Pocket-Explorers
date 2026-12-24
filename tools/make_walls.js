// Finds climbing walls and gear puzzles for challenges 9 to 13 and proves each one:
// solvable, impossible without either explorer's gear, and within a length window.
//   node tools/make_walls.js <kind|list> [seconds] [seed]  prints one JSON line per kind
//   node tools/make_walls.js write <lines file>        writes scripts/logic/walls.gd
// The rules here must stay the same as in scripts/logic/climb.gd and gearplay.gd;
// tools/solve_test.gd replays every layout in the game's own rules.
const fs = require('fs');
const W = 7, DIR = [[1, 0], [-1, 0], [0, 1], [0, -1]];
let seed = 1;
const rnd = () => { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const ri = (a, b) => a + Math.floor(rnd() * (b - a + 1));
const pick = a => a[Math.floor(rnd() * a.length)];
const shuffle = a => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = ri(0, i);[a[i], a[j]] = [a[j], a[i]]; } return a; };

// ---------------------------------------------------------------- climbing walls
// state: orange cell | coral cell << 6 | what the gear changed << 12, the same number as in climb.gd
const RING8 = [[0, 1], [1, 1], [1, 0], [1, -1], [0, -1], [-1, -1], [-1, 0], [-1, 1]];
class Climb {
  constructor(l) {
    this.l = l; this.g = l.rows.join(''); this.H = l.rows.length; this.n = this.g.length; this.rule = l.rule; this.R = ['cliff', 'falls', 'clock', 'tree', 'giant'].indexOf(l.rule);
    const list = ch => [...this.g].map((c, i) => c === ch ? i : -1).filter(i => i >= 0);
    this.pegs = list('p'); this.rings = list('r'); this.water = list('w'); this.wh = l.wh || []; this.hail = l.hail || []; this.ray = l.ray || []; this.k = l.k || 0;
    this.nb = Array.from({ length: this.n }, (_, i) => DIR.map(([a, b]) => { const x = i % W + a, y = Math.floor(i / W) + b; return x < 0 || y < 0 || x >= W || y >= this.H ? -1 : y * W + x; }));
    this.at = [...this.g].map((c, i) => ({ p: this.pegs, r: this.rings, w: this.water })[c]?.indexOf(i) ?? 'abcABC123st'.indexOf(c));
    this.wk = [...this.g].map((c, i) => this.wh.findIndex(w => Math.abs(w[0] - i % W) <= 1 && Math.abs(w[1] - Math.floor(i / W)) <= 1 && i >= W && i < this.n - W));
    this.ws = [...this.g].map((c, i) => this.wk[i] < 0 ? -1 : RING8.findIndex(q => q[0] === i % W - this.wh[this.wk[i]][0] && q[1] === Math.floor(i / W) - this.wh[this.wk[i]][1]));
  }
  start() { return 2 | 4 << 6; }
  lit(o, x) { if (!x) return ''; const d = x === 1 ? 2 : 3; for (let i = this.nb[o][d]; i >= 0; i = this.nb[i][d]) { const c = this.g[i]; if (c === 'S') return 's'; if (c === 'T') return 't'; } return ''; }
  hold(o, x, i) {
    if (i < W || i >= this.n - W) return true; const c = this.g[i]; if (c === 'o') return true;
    switch (this.R) {
      case 0: { if (c === 'p' && x >> this.at[i] & 1) return true; const q = (x >> 12) - 1; if (q < 0) return false; const d = this.rings[q] - i; return d >= 0 && d <= 3 * W && d % W === 0; }
      case 1: { if (c !== 'w') return false; const q = this.at[i] + 1; return (x >> 1 & 15) === q || (x >> 5 & 15) === q || (x >> 9 & 15) === q; }
      case 2: { if (c === 'r') return true; const k = this.wk[i]; return k >= 0 && this.ws[i] >= 0 && !!(this.wh[k][2] >> ((this.ws[i] - 2 * (x >> 2 * k & 3) + 16) % 8) & 1); }
      case 3: { const q = this.at[i]; return q >= 0 && q < 6 && c !== 'r' && (q < 3 ? !(x >> q & 1) : !!(x >> q - 3 & 1)); }
      case 4: return c === 'r' || (c === 's' || c === 't') && this.lit(o, x) === c;
    }
  }
  valid(o, c, x) {
    if (o === c || !this.hold(o, x, o) || !this.hold(o, x, c)) return -1;
    if (this.R === 1 && c >= W && c < this.n - W && this.hail.includes(c % W) && !(x & 1 && o % W === c % W && o > c)) return -1;
    return o | c << 6 | x << 12;
  }
  line(i, d, far, test) { for (let k = 0; k < far; k++) { i = this.nb[i][d]; if (i < 0) return -1; if (test(i)) return i; } return -1; }
  hook(o, c, x, me, d) { const a = me ? c : o, f = me ? o : c, t = this.line(a, d, 4, i => i === f || this.g[i] === 'r'); if (t < 0 || t === this.nb[a][d]) return -1; if (t !== f) return me ? this.valid(o, t, x) : this.valid(t, c, x); const q = this.nb[a][d]; return me ? this.valid(q, c, this.R === 4 ? 0 : x) : this.valid(o, q, x); }
  step(s, m) {
    const o = s & 63, c = s >> 6 & 63, x = s >> 12, w = m >= 16 ? m - 16 : m >> 2 & 1, d = m & 3, me = w ? c : o, busy = !w && (this.R === 1 ? x & 1 : this.R === 4 && x);
    if (m >= 16) { if (me < W || me >= this.n - W || busy) return -1; return w ? this.valid(o, c % W, x) : this.valid(o % W, c, x); }
    const t = this.nb[me][d];
    if (m < 8) return busy || t < 0 || this.g[t] === '.' && this.R ? -1 : w ? this.valid(o, t, x) : this.valid(t, c, x);
    switch (this.R * 2 + w) {
      case 0: { if (t < 0 || this.g[t] !== 'p') return -1; const b = 1 << this.at[t]; if (x & b) return this.valid(o, c, x & ~b); let n = 0; for (let q = x & 4095; q; q &= q - 1) n++; return n >= this.k ? -1 : this.valid(o, c, x | b); }
      case 1: { const q = this.line(c, d, 9, i => this.g[i] === 'r'); return q < 0 || (x >> 12) - 1 === this.at[q] ? -1 : this.valid(o, c, x & 4095 | this.at[q] + 1 << 12); }
      case 2: return d === 2 ? this.valid(o, c, x ^ 1) : -1;
      case 3: { const q = this.line(c, d, 9, i => this.g[i] === 'w' && !this.hold(o, x, i)); if (q < 0) return -1; const z = this.k === 2 ? (x >> 5 & 15) << 1 | this.at[q] + 1 << 5 : (x >> 5 & 15) << 1 | (x >> 9 & 15) << 5 | this.at[q] + 1 << 9; return this.valid(o, c, z | x & 1); }
      case 4: return this.hook(o, c, x, 0, d);
      case 5: { const k = t < 0 ? -1 : this.wk[t]; if (k < 0 || this.wk[c] === k) return -1; const z = x & ~(3 << 2 * k) | ((x >> 2 * k) + 1 & 3) << 2 * k; let a = o; if (this.wk[o] === k) { const j = RING8[(this.ws[o] + 2) % 8]; a = (this.wh[k][1] + j[1]) * W + this.wh[k][0] + j[0]; } return this.valid(a, c, z); }
      case 6: { const q = this.line(o, d, 9, i => '123'.includes(this.g[i])); return q < 0 ? -1 : this.valid(o, c, x ^ 1 << '123'.indexOf(this.g[q])); }
      case 7: { if (d === 3 || t !== o) return -1; let q = this.nb[o][d]; if (q < 0 || this.hold(o, x, q)) return -1; for (let k = 0; k < 2; k++) { q = this.nb[q][d]; if (q < 0) return -1; if (this.hold(o, x, q)) return this.valid(q, c, x); } return -1; }
      case 8: return d < 2 || !this.ray.includes(Math.floor(o / W)) ? -1 : this.valid(o, c, x ? 0 : d - 1);
      case 9: return this.hook(o, c, x, 1, d);
    }
  }
  moves() { return 18; }
  won(s) { return (s & 63) >= this.n - W && (s >> 6 & 63) >= this.n - W; }
  who(m) { return m >= 16 ? m - 16 : m >> 2 & 1; }
  gear(m) { return m >= 8 && m < 16; }
}
function bfs(p, cap, banned) {
  const s0 = p.start(), seen = new Set([s0]), Q = [s0], from = [-1], by = [-1]; let end = -1, high = 0;
  for (let i = 0; i < Q.length; i++) {
    const s = Q[i], h = Math.floor((s & 63) / W) + Math.floor((s >> 6 & 63) / W); if (h > high) high = h;
    if (p.won(s)) { if (end < 0) end = i; continue; }
    if (Q.length > cap) return { over: true, high };
    for (let m = 0; m < 18; m++) { if (banned && banned(m)) continue; const n = p.step(s, m); if (n < 0 || seen.has(n)) continue; seen.add(n); Q.push(n); from.push(i); by.push(m); }
  }
  if (end < 0) return { size: Q.length, high };
  const path = []; for (let i = end; i > 0; i = from[i]) path.unshift(by[i]);
  return { path, size: Q.length, high };
}

const CHARS = { cliff: [['o', 9], ['p', 6], ['r', 2]], falls: [['o', 8], ['w', 6]], clock: [['o', 8], ['r', 2]], tree: [['o', 7], ['a', 2], ['A', 2], ['1', 1.4]], giant: [['o', 8], ['s', 3], ['S', 1.2], ['r', .8]] };
const MORE = { tree: [['b', 2], ['B', 2], ['2', 1.4]], giant: [['t', 2], ['T', 1]] };
// rounds: rows, wheels / hail / k, extra colours, wanted: total length, gear uses each, changes of turn
const WALLS = {};
for (const [rule, rs] of Object.entries({
  cliff: [{ H: 5, k: 2, len: [10, 17], g: [1, 1], sw: 3 }, { H: 7, k: 2, len: [16, 26], g: [2, 1], sw: 4 }, { H: 7, k: 2, len: [20, 34], g: [3, 2], sw: 5 }, { H: 7, k: 2, len: [25, 42], g: [5, 2], sw: 7 }, { H: 9, k: 2, len: [32, 54], g: [6, 3], sw: 8 }],
  falls: [{ H: 5, k: 2, len: [10, 19], g: [1, 1], sw: 3, hail: 3 }, { H: 7, k: 2, len: [16, 28], g: [2, 2], sw: 4, hail: 3 }, { H: 7, k: 3, len: [18, 36], g: [2, 3], sw: 5, hail: 3 }, { H: 7, k: 2, len: [22, 42], g: [2, 5], sw: 6, hail: 3 }, { H: 9, k: 2, len: [28, 56], g: [2, 6], sw: 7, hail: 2 }],
  clock: [{ H: 5, wh: 1, len: [9, 17], g: [1, 1], sw: 3 }, { H: 7, wh: 1, len: [15, 26], g: [2, 2], sw: 4 }, { H: 7, wh: 2, len: [18, 34], g: [2, 3], sw: 6 }, { H: 7, wh: 2, len: [24, 42], g: [3, 5], sw: 8 }, { H: 9, wh: 3, len: [28, 54], g: [4, 6], sw: 9 }],
  tree: [{ H: 5, len: [9, 17], g: [1, 1], sw: 3 }, { H: 7, len: [15, 26], g: [2, 1], sw: 4 }, { H: 7, more: 1, len: [20, 34], g: [3, 2], sw: 6 }, { H: 7, more: 1, len: [26, 42], g: [4, 2], sw: 7 }, { H: 9, more: 1, len: [34, 56], g: [5, 3], sw: 9 }],
  giant: [{ H: 5, ray: 1, len: [9, 18], g: [2, 1], sw: 3 }, { H: 7, ray: 1, len: [16, 28], g: [2, 1], sw: 4 }, { H: 7, ray: 2, len: [22, 36], g: [4, 2], sw: 6 }, { H: 7, ray: 2, more: 1, len: [28, 44], g: [5, 3], sw: 8 }, { H: 9, ray: 3, more: 1, len: [36, 58], g: [7, 4], sw: 10 }],
})) rs.forEach((r, i) => WALLS[rule + (i + 1)] = Object.assign({ rule }, r));

function chars(o) { return CHARS[o.rule].concat(o.more && MORE[o.rule] ? MORE[o.rule] : []); }
function roll(o, density) { if (rnd() > density) return '.'; const cs = chars(o); let t = rnd() * cs.reduce((a, c) => a + c[1], 0); for (const c of cs) { t -= c[1]; if (t <= 0) return c[0]; } return 'o'; }
function fresh(o) {
  const rows = []; const d = .30 + rnd() * .25;
  for (let y = 0; y < o.H; y++) rows.push(y === 0 || y === o.H - 1 ? '='.repeat(W) : Array.from({ length: W }, () => roll(o, d)).join(''));
  const l = { rule: o.rule, rows }; if (o.k) l.k = o.k;
  if (o.hail) l.hail = shuffle([0, 1, 2, 3, 4, 5, 6]).slice(0, o.hail);
  if (o.ray) l.ray = shuffle(Array.from({ length: o.H - 2 }, (_, i) => i + 1)).slice(0, o.ray).sort();
  if (o.wh) l.wh = wheels(o); return tidy(l);
}
function wheels(o) {
  for (let t = 0; t < 300; t++) {
    const w = []; for (let i = 0; i < o.wh; i++) w.push([ri(1, W - 2), ri(2, Math.max(2, o.H - 3)), 0]);
    if (w.every((a, i) => w.every((b, j) => i === j || Math.abs(a[0] - b[0]) > 2 || Math.abs(a[1] - b[1]) > 2))) return w.map(a => [a[0], a[1], knobs()]);
  } return [[3, 2, knobs()]];
}
const knobs = () => { let b = 0; const n = ri(2, 4); for (const i of shuffle([0, 1, 2, 3, 4, 5, 6, 7]).slice(0, n)) b |= 1 << i; return b; };
function tidy(l) { // wheels own their nine blocks
  if (l.wh) l.rows = l.rows.map((r, y) => [...r].map((c, x) => { const w = l.wh.find(w => Math.abs(w[0] - x) <= 1 && Math.abs(w[1] - y) <= 1); return w && y > 0 && y < l.rows.length - 1 ? (w[0] === x && w[1] === y ? 'x' : '*') : (c === 'x' || c === '*' ? '.' : c); }).join('')); return l;
}
function mutate(l, o) {
  const q = { ...l, rows: l.rows.slice() }; const n = ri(1, 3);
  for (let i = 0; i < n; i++) {
    const y = ri(1, o.H - 2), x = ri(0, W - 1); q.rows[y] = q.rows[y].slice(0, x) + roll(o, .5) + q.rows[y].slice(x + 1);
    if (o.wh && rnd() < .2) { q.wh = q.wh.map(w => w.slice()); const w = pick(q.wh); if (rnd() < .6) w[2] = knobs(); else q.wh = wheels(o); }
    if (o.hail && rnd() < .1) q.hail = shuffle([0, 1, 2, 3, 4, 5, 6]).slice(0, o.hail);
    if (o.ray && rnd() < .1) q.ray = shuffle(Array.from({ length: o.H - 2 }, (_, k) => k + 1)).slice(0, o.ray).sort();
  } return tidy(q);
}
const CAP = 14000;
function stats(l) {
  const p = new Climb(l), r = bfs(p, CAP); if (r.over || !r.path) { l.high = r.over ? 0 : r.high; return null; }
  const g = [0, 0]; let sw = 0, last = -1; for (const m of r.path) { const w = p.who(m); if (p.gear(m)) g[w]++; if (w !== last) sw++; last = w; }
  return { len: r.path.length, g, sw: sw - 1, size: r.size, path: r.path };
}
function count(l, set) { let n = 0; for (const r of l.rows) for (const c of r) if (set.includes(c)) n++; return n; }
function rate(l, o) {
  const s = stats(l); if (!s) return l.high - 60; // how high they got shows the way
  let v = Math.min(s.g[0], o.g[0]) * 3 + Math.min(s.g[1], o.g[1]) * 3 + Math.min(s.sw, o.sw) * 2 + Math.min(s.len, o.len[0]) * .5;
  if (s.len > o.len[1]) v -= (s.len - o.len[1]) * 2;
  v -= Math.max(0, count(l, 'o') - (o.H - 2) * 3) * .8; v -= Math.max(0, count(l, 'pwaAbBcCst') - (o.H - 2) * 2 - 1) * .8; v -= Math.max(0, count(l, 'rST123') - (o.H > 7 ? 5 : 4)) * 1.5;
  if (o.rule === 'cliff' && count(l, 'p') > 12) v -= 9;
  if (o.rule === 'falls' && count(l, 'w') > 12) v -= 9;
  l.s = s; return v;
}
function good(l, o) {
  const s = l.s; if (s.len < o.len[0] || s.len > o.len[1] || s.g[0] < o.g[0] || s.g[1] < o.g[1] || s.sw < o.sw) return false;
  if (count(l, 'rST123') > (o.H > 7 ? 5 : 4) || count(l, 'o') > (o.H - 2) * 3 + 1 || count(l, 'pwaAbBcCst') > (o.H - 2) * 2 + 2) return false;
  const p = new Climb(l); for (const w of [0, 1]) { const b = bfs(p, CAP, m => p.gear(m) && p.who(m) === w); if (b.over || b.path) return false; } return true;
}
function prune(l, o) { // drop everything the way up does not need, keep two decoys
  const spots = shuffle(Array.from({ length: (o.H - 2) * W }, (_, i) => i + W)); let decoys = 2;
  for (const i of spots) { const y = Math.floor(i / W), x = i % W, c = l.rows[y][x]; if ('.x*'.includes(c)) continue; const q = { ...l, rows: l.rows.slice() }; q.rows[y] = q.rows[y].slice(0, x) + '.' + q.rows[y].slice(x + 1); const v = stats(q); if (v && v.len === l.s.len) { if (c !== 'S' && c !== 'T' && decoys > 0) { decoys--; continue; } q.s = v; if (good(q, o)) l = q; } } return l;
}
function walls(kind, secs, want) {
  const o = WALLS[kind], out = [], t0 = Date.now(), want_ = Math.min(o.g[0] * 3 + o.g[1] * 3 + o.sw * 2 + o.len[0] * .5 - 4, 99);
  while (out.length < want && Date.now() - t0 < secs * 1000) {
    let l = fresh(o), v = rate(l, o); for (let t = 0; t < 25 && v < 0; t++) { l = fresh(o); v = rate(l, o); }
    let stale = 0; const t1 = Date.now();
    while (stale < 500 && Date.now() - t1 < 9000) { const q = mutate(l, o), u = rate(q, o); if (u >= v || rnd() < Math.exp((u - v) / (1.3 * (1.02 - stale / 500)))) { if (u > v) stale = 0; l = q; v = u; } stale++; if (v >= want_ && good(l, o)) { l = prune(l, o); if (good(l, o)) { out.push(l); } break; } }
  }
  return { rows: out.map(l => { const a = { r: l.rows.slice(1, -1).join('/'), n: l.s.len }; for (const k of ['k', 'hail', 'ray', 'wh']) if (l[k]) a[k] = l[k]; return a; }), info: out.map(l => `${l.s.len}/${l.s.g}/${l.s.sw}/${l.s.size}`) };
}

// ---------------------------------------------------------------- puzzles on the ground
// Snowball run: three rows of flippers. Every flipper a ball passes turns over.
class Run {
  constructor(l) { this.l = l; } // l.f flips at start (bits), l.t baskets wanted, l.o / l.c shots
  start() { return [this.l.f, 0, this.l.o, this.l.c]; }
  static roll(bits) { let i = 0, b = bits; for (let r = 0; r < 3; r++) { const k = r * (r + 1) / 2 + i, d = bits >> k & 1; b ^= 1 << k; i += d; } return [i, b]; }
  who(m) { return m === 6 ? -1 : m % 2; }
  moves() { return 7; }
  step(s, m) { if (m < 6) { const w = 2 + m % 2; if (s[w] < 1) return null; const r = s.slice(); r[0] ^= 1 << m; r[w]--; return r; } const [b, f] = Run.roll(s[0]); return b === this.l.t[s[1]] ? [f, s[1] + 1, s[2], s[3]] : null; }
  won(s) { return s[1] >= this.l.t.length; }
}
// Weights: slide until something stops them. The gold one must rest on the plate.
class Heavy {
  constructor(l) { this.l = l; this.N = l.n; this.post = new Set(l.p); }
  start() { return this.l.b.slice(); }
  moves() { return this.N * 4; }
  who(m) { return (Math.floor(m / this.N) + m) % 2; }
  // side 0 west, 1 east, 2 north, 3 south; line = row or column. Orange pulls, Coral pushes.
  step(s, m) {
    const N = this.N, side = Math.floor(m / N), k = m % N, d = [[1, 0], [-1, 0], [0, 1], [0, -1]][side]; let x = side === 0 ? 0 : side === 1 ? N - 1 : k, y = side === 2 ? 0 : side === 3 ? N - 1 : k;
    while (x >= 0 && y >= 0 && x < N && y < N) { const at = y * N + x; if (this.post.has(at)) return null; const w = s.indexOf(at); if (w >= 0) { const q = this.who(m) === 0 ? [-d[0], -d[1]] : d; let a = x, b = y; for (;;) { const c = a + q[0], e = b + q[1]; if (c < 0 || e < 0 || c >= N || e >= N || this.post.has(e * N + c) || s.includes(e * N + c)) break; a = c; b = e; } if (a === x && b === y) return null; const r = s.slice(); r[w] = b * N + a; if (w > 0) { const t = r.slice(1).sort((i, j) => i - j); return [r[0], ...t]; } return r; } x += d[0]; y += d[1]; }
    return null;
  }
  won(s) { return s[0] === this.l.g; }
}
// Totem: Orange cuts, so the top part lands upside down. Coral hooks the lowest one or two stones out and
// drops them on top. Orange alone never reaches the low stones, Coral alone never changes their order.
class Totem {
  constructor(l) { this.l = l; }
  start() { return this.l.s.slice(); } // bottom first
  moves() { return 4; }
  who(m) { return m < 2 ? 0 : 1; }
  step(s, m) { const n = s.length; if (m < 2) { const k = m + 2; return s.slice(0, n - k).concat(s.slice(n - k).reverse()); } const j = m - 1; return s.slice(j).concat(s.slice(0, j)); }
  won(s) { return s.every((v, i) => v === i); }
}
// Nuts: Orange shoots the top nut of a hollow loose, Coral bats it onto the same colour or into an empty one.
class Nuts {
  constructor(l) { this.l = l; this.T = l.t.length; this.c = l.c; }
  start() { return this.l.t.map(t => t.slice()).concat([[-1, -1]]); }
  moves() { return this.T * 2; }
  who(m) { return m < this.T ? 0 : 1; }
  step(s, m) {
    const T = this.T, h = s[T]; const r = s.map(t => t.slice());
    if (m < T) { if (h[0] >= 0 || !s[m].length || s[m].length === this.c && s[m].every(v => v === s[m][0])) return null; r[T] = [r[m].pop(), m]; return r; }
    const j = m - T; if (h[0] < 0 || s[j].length >= this.c || !(j === h[1] || !s[j].length || s[j][s[j].length - 1] === h[0])) return null; r[j].push(h[0]); r[T] = [-1, -1]; return r;
  }
  won(s) { return s[this.T][0] < 0 && s.slice(0, this.T).every(t => !t.length || t.length === this.c && t.every(v => v === t[0])); }
}
// Frost picture: Coral freezes a whole row or column, Orange's shield shatters one. The last move wins.
const Frost = {
  peel(w, h, goal, from) { // works backwards from the picture: which line can have been last?
    const a = goal.slice(), ops = []; for (;;) { if (a.every((v, i) => v < 0 || v === from[i])) return ops.reverse(); let hit = false; for (let l = 0; l < w + h && !hit; l++) { const c = l < h ? Array.from({ length: w }, (_, x) => l * w + x) : Array.from({ length: h }, (_, y) => y * w + l - h); const v = [...new Set(c.map(i => a[i]).filter(q => q >= 0))]; if (v.length === 1) { ops.push(l * 2 + (v[0] ? 0 : 1)); c.forEach(i => a[i] = -1); hit = true; } } if (!hit) return null; }
  },
  apply(w, h, a, m) { const l = m >> 1, v = m & 1 ? 0 : 1; a = a.slice(); if (l < h) for (let x = 0; x < w; x++) a[l * w + x] = v; else for (let y = 0; y < h; y++) a[y * w + l - h] = v; return a; }
};
const GROUND = {
  run1: { n: 3, len: 2 }, run2: { n: 4, len: 3 }, run3: { n: 6, len: 5 },
  heavy1: { n: 5, b: 2, p: 2, len: [4, 5] }, heavy2: { n: 5, b: 3, p: 3, len: [7, 9] }, heavy3: { n: 6, b: 3, p: 4, len: [10, 14] },
  totem1: { n: 4, len: [3, 3] }, totem2: { n: 5, len: [5, 6] }, totem3: { n: 6, len: [7, 8] },
  nuts1: { t: 4, k: 2, c: 3, len: [10, 16] }, nuts2: { t: 4, k: 3, c: 3, len: [16, 24] }, nuts3: { t: 5, k: 4, c: 3, len: [24, 36] },
  frost1: { w: 3, h: 3, ops: 3 }, frost2: { w: 4, h: 4, ops: 5 }, frost3: { w: 5, h: 4, ops: 7 }
};
const deepKey = s => JSON.stringify(s);
function bfsAny(p, cap, banned) { const s0 = p.start(), seen = new Set([deepKey(s0)]); let Q = [[s0, null, -1]]; for (let i = 0; i < Q.length; i++) { if (p.won(Q[i][0])) { const path = []; for (let q = Q[i]; q[1]; q = q[1]) path.unshift(q[2]); return { path, size: Q.length }; } if (Q.length > cap) return { over: true }; for (let m = 0; m < p.moves(); m++) { if (banned && banned(m)) continue; const n = p.step(Q[i][0], m); if (!n) continue; const k = deepKey(n); if (!seen.has(k)) { seen.add(k); Q.push([n, Q[i], m]); } } } return { size: Q.length }; }
function ground(kind, secs, want) {
  const o = GROUND[kind], out = [], info = [], t0 = Date.now(), name = kind.slice(0, -1), had = new Set();
  while (out.length < want && Date.now() - t0 < secs * 1000) {
    let l, p, r;
    if (name === 'run') {
      l = { f: ri(0, 63), t: Array.from({ length: o.n }, () => ri(0, 3)), o: 9, c: 9 }; if (new Set(l.t).size < 3) continue;
      let best = null; // fewest shots, then set the limits to exactly that
      for (let a = 0; a <= 5 && !best; a++) for (let b = 0; b <= a; b++) { const q = { ...l, o: a - b, c: b }; if (bfsAny(new Run(q), 4000).path) { best = q; break; } }
      if (!best || best.o + best.c < o.len || best.o < 1 || best.c < 1) continue; l = best; p = new Run(l); r = bfsAny(p, 4000);
      let s = l.f, used = 0; for (const t of l.t) { let c = null; for (let k = 0; k < 64; k++) { const n = [0, 1, 2, 3, 4, 5].filter(i => (s ^ k) >> i & 1).length; if (Run.roll(k)[0] === t && (!c || n < c[0])) c = [n, k]; } used += c[0]; s = Run.roll(c[1])[1]; } if (o.n > 3 && used <= l.o + l.c) continue; // looking only at the next ball must not be enough
    } else if (name === 'heavy') {
      const c = shuffle(Array.from({ length: o.n * o.n }, (_, i) => i)); l = { n: o.n, b: c.slice(0, o.b), p: c.slice(o.b, o.b + o.p).sort((a, b) => a - b), g: c[o.b + o.p] }; l.b = [l.b[0], ...l.b.slice(1).sort((a, b) => a - b)]; p = new Heavy(l); r = bfsAny(p, 30000); if (!r.path || r.path.length < o.len[0] || r.path.length > o.len[1]) continue;
      const t = [0, 0]; r.path.forEach(m => t[p.who(m)]++); if (Math.min(...t) < (o.n > 5 ? 3 : 1)) continue; if ([0, 1].some(w => bfsAny(p, 30000, m => p.who(m) === w).path)) continue;
    } else if (name === 'totem') {
      l = { s: shuffle(Array.from({ length: o.n }, (_, i) => i)) }; p = new Totem(l); r = bfsAny(p, 3000); if (!r.path || r.path.length < o.len[0] || r.path.length > o.len[1]) continue; if ([0, 1].some(w => bfsAny(p, 3000, m => p.who(m) === w).path)) continue;
    } else if (name === 'nuts') {
      const all = shuffle([].concat(...Array.from({ length: o.k }, (_, i) => Array(o.c).fill(i)))); l = { c: o.c, t: Array.from({ length: o.t }, (_, i) => i < o.k ? all.slice(i * o.c, i * o.c + o.c) : []) }; if (l.t.some(t => t.length && t.every(v => v === t[0]))) continue; p = new Nuts(l); r = bfsAny(p, 60000); if (!r.path || r.path.length < o.len[0] || r.path.length > o.len[1]) continue;
    } else {
      const { w, h } = o; let a = Array(w * h).fill(0); const n = w + h; const ls = shuffle(Array.from({ length: n }, (_, i) => i)).slice(0, o.ops); for (const q of ls) a = Frost.apply(w, h, a, q * 2 + (rnd() < .55 ? 0 : 1)); const z = Array(w * h).fill(0), ops = Frost.peel(w, h, a, z); if (!ops || ops.length !== o.ops) continue; const sh = ops.filter(m => m & 1).length; if (sh < Math.floor(o.ops / 3) || ops.length - sh < 2) continue; const full = l => l < h ? Array.from({ length: w }, (_, x) => l * w + x) : Array.from({ length: h }, (_, y) => y * w + l - h); const own = new Set(); for (let l = 0; l < n; l++) if (full(l).every(i => a[i])) full(l).forEach(i => own.add(i)); if (a.every((v, i) => !v || own.has(i))) continue; // Coral could freeze this one alone
      l = { w, h, g: a.join('') }; r = { path: ops, size: 0 };
    }
    const k = JSON.stringify(l); if (had.has(k)) continue; had.add(k); l.L = r.path.length; out.push(l); info.push(l.L + '/' + r.size);
  }
  return { rows: out, info };
}

const [, , what, arg] = process.argv;
if (what === 'write') {
  const got = {}; for (const f of process.argv.slice(3)) for (const line of fs.readFileSync(f, 'utf8').split('\n')) if (line.startsWith('{')) { const j = JSON.parse(line); const a = got[j.kind] = got[j.kind] || []; for (const r of j.rows) if (a.length < 24 && !a.some(o => JSON.stringify(o) === JSON.stringify(r))) a.push(r); }
  let s = 'class_name Walls\n## Layouts found and proven by tools/make_walls.js, checked again by tools/solve_test.gd.\n## Climbing walls: rows from the bottom up, without the two ledges.\n\nconst DATA := {\n';
  for (const k of Object.keys(got).sort()) s += `\t"${k}": [\n${got[k].map(r => '\t\t' + JSON.stringify(r)).join(',\n')}],\n`;
  fs.writeFileSync(__dirname + '/../scripts/logic/walls.gd', s + '}\n'); console.log('wrote', Object.entries(got).map(([k, v]) => k + ':' + v.length).join(' '));
} else {
  const kinds = what === 'list' ? [] : what.split(','); if (what === 'list') console.log([...Object.keys(WALLS), ...Object.keys(GROUND)].join(' '));
  for (const kind of kinds) { seed = [...kind].reduce((a, c) => a * 31 + c.charCodeAt(0) & 0xffffff, 7) + 7919 * +(process.argv[4] || 0); const t = Date.now(), r = (WALLS[kind] ? walls : ground)(kind, +(arg || 40), 24); console.log(JSON.stringify({ kind, rows: r.rows })); console.error(`${kind}: ${r.rows.length} in ${((Date.now() - t) / 1000).toFixed(1)}s  ${r.info.slice(0, 8).join('  ')}`); }
}

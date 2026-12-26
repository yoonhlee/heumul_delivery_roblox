// 짓기 도구(노드): 상자·원기둥·공·쐐기만으로 세상을 쌓는다. 단위는 미터, 굽을 때 4배.
import { pathToFileURL } from 'node:url';
export const SRC = process.env.HEUMUL_SRC || '/home/user/yoonhlee/heumul_delivery';
export const T = await import(pathToFileURL(SRC + '/vendor/three.module.js').href);
const V = (a, b, c) => new T.Vector3(a, b, c), r4 = (x) => Math.round(x * 1e4) / 1e4, r5 = (x) => Math.round(x * 1e5) / 1e5;
export const rng = (a) => () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
export const mix = (a, b, k) => { const c = new T.Color(a).lerp(new T.Color(b), k); return '#' + c.getHexString(); };
export const mul = (a, k) => '#' + new T.Color(a).multiplyScalar(k).getHexString();
const MATS = []; const matId = (m) => { let i = MATS.indexOf(m); if (i < 0) i = MATS.push(m) - 1; return i; };
const COLS = []; const CI = new Map(); const colId = (c) => { if (!CI.has(c)) CI.set(c, COLS.push(c) - 1); return CI.get(c); };
export const F = { shadow: 1, glassy: 2 };

export class Kit {
  constructor(name) { this.name = name; this.M = new T.Matrix4(); this.st = []; this.parts = []; this.nodes = []; this.grp = 'Town'; this.path = null; this.lod = 1; this.dropped = 0; }
  push(m) { this.st.push(this.M.clone()); if (m) this.M.multiply(m); return this; }
  pop() { this.M = this.st.pop(); return this; }
  with(m, f) { this.push(m); f(this); return this.pop(); }
  abs(arr, f) { this.st.push(this.M.clone()); this.M = new T.Matrix4().fromArray(arr); f(this); return this.pop(); }
  at(x, y, z, ry, f) { return this.with(new T.Matrix4().makeRotationY(ry || 0).setPosition(x, y, z), f); }
  tf(p, e, f) { return this.with(new T.Matrix4().compose(V(...p), new T.Quaternion().setFromEuler(new T.Euler(...e)), V(1, 1, 1)), f); }
  dist(p) { if (!this.path) return 0; let d = 1e9; const P = this.path; for (let i = 0; i < P.length; i++) { const a = P[i], b = P[Math.min(P.length - 1, i + 1)], dx = b[0] - a[0], dz = b[1] - a[1], l = dx * dx + dz * dz || 1, t = Math.max(0, Math.min(1, ((p.x - a[0]) * dx + (p.z - a[1]) * dz) / l)); d = Math.min(d, Math.hypot(p.x - a[0] - dx * t, p.z - a[1] - dz * t)); } return d; }
  // sh: 0 상자 1 원기둥(길이가 X) 2 공 3 쐐기
  raw(sh, m, s, col, mat, o = {}) {
    const p = V(), q = new T.Quaternion(), k = V(); this.M.clone().multiply(m).decompose(p, q, k); const S = [s[0] * Math.abs(k.x), s[1] * Math.abs(k.y), s[2] * Math.abs(k.z)];
    const big = Math.max(...S); if (!o.keep && this.path) { const d = this.dist(p); if (big < (d - 6) * 0.011 * this.lod) { this.dropped++; return this; } }
    if (mat === 'Glass' && !o.t && o.refl === undefined) o = { ...o, refl: 0.12 };
    const sorted = [...S].sort((a, b) => a - b), sh1 = o.shadow ?? (sorted[1] > 0.16 && big > 0.35 && !o.t && mat !== 'Neon');
    this.parts.push([sh, r4(p.x), r4(p.y), r4(p.z), r5(q.x), r5(q.y), r5(q.z), r5(q.w), r4(S[0]), r4(S[1]), r4(S[2]), colId(new T.Color(col).getHexString()), matId(mat), sh1 ? 1 : 0, o.t ? r4(o.t) : 0, o.refl ? r4(o.refl) : 0, o.g || this.grp]); return this;
  }
  box(x, y, z, w, h, d, col, mat = 'SmoothPlastic', o) { return this.raw(0, new T.Matrix4().setPosition(x, y, z), [w, h, d], col, mat, o); }
  slab(x, y0, z, w, h, d, col, mat, o) { return this.box(x, y0 + h / 2, z, w, h, d, col, mat, o); }
  // 세운 원기둥: 밑면 y0
  cyl(x, y0, z, r, h, col, mat = 'SmoothPlastic', o) { return this.raw(1, new T.Matrix4().makeRotationZ(Math.PI / 2).setPosition(x, y0 + h / 2, z), [h, r * 2, r * 2], col, mat, o); }
  ball(x, y, z, r, col, mat = 'SmoothPlastic', o) { return this.raw(2, new T.Matrix4().setPosition(x, y, z), [r * 2, r * 2, r * 2], col, mat, o); }
  // a→b 막대
  rod(a, b, r, col, mat = 'SmoothPlastic', o) { const A = V(...a), d = V(...b).sub(A), l = d.length(); if (l < 1e-4) return this; const q = new T.Quaternion().setFromUnitVectors(V(1, 0, 0), d.clone().normalize()); return this.raw(1, new T.Matrix4().compose(A.addScaledVector(d, 0.5), q, V(1, 1, 1)), [l, r * 2, r * 2], col, mat, o); }
  bar(a, b, w, h, col, mat = 'SmoothPlastic', o) { const A = V(...a), d = V(...b).sub(A), l = d.length(); if (l < 1e-4) return this; const x = d.clone().normalize(), up = Math.abs(x.y) > 0.95 ? V(1, 0, 0) : V(0, 1, 0), z = V().crossVectors(x, up).normalize(), y = V().crossVectors(z, x); const m = new T.Matrix4().makeBasis(x, y, z).setPosition(A.addScaledVector(d, 0.5)); return this.raw(0, m, [l, h, w], col, mat, o); }
  // 꺾은선 막대: 거의 곧은 마디는 합친다
  tube(pts, r, col, mat, o = {}) { let P = pts.map((p) => V(...p)); const tol = o.tol ?? (Array.isArray(r) ? Math.max(...r) : r) * 0.5 + 0.02; const rdp = (a, b) => { let m = 0, k = -1; const A = P[a], d = P[b].clone().sub(A), L = d.lengthSq() || 1; for (let i = a + 1; i < b; i++) { const v = P[i].clone().sub(A), t = Math.max(0, Math.min(1, v.dot(d) / L)), e = v.addScaledVector(d, -t).length(); if (e > m) { m = e; k = i; } } return m > tol ? [...rdp(a, k), ...rdp(k, b).slice(1)] : [a, b]; }; const I = rdp(0, P.length - 1), R = (i) => (Array.isArray(r) ? r[i] : r); for (let i = 0; i < I.length - 1; i++) { const q = (R(I[i]) + R(I[i + 1])) / 2; this.rod(P[I[i]].toArray(), P[I[i + 1]].toArray(), q, col, mat, o); if (i && q > 0.05) this.ball(...P[I[i]].toArray(), q, col, mat, o); } return this; }
  // 돌림체를 원기둥 몇 겹으로
  lathe(x, y, z, prof, col, mat, o = {}) {
    const q = prof.filter((p, i) => i === 0 || Math.hypot(p[0] - prof[i - 1][0], p[1] - prof[i - 1][1]) > 1e-4), rm = Math.max(...q.map((p) => p[0])), ys = q.map((p) => p[1]), H = Math.max(...ys) - Math.min(...ys); if (H < 0.03 * rm || rm < 0.004) return this.cyl(x, y + Math.min(...ys) - 0.004, z, rm, Math.max(H, 0.02), col, mat, o);
    // 바깥 윤곽만: 높이마다 가장 바깥 반지름
    const N = 24, y0 = Math.min(...ys), prf = []; for (let i = 0; i < N; i++) { const t = y0 + H * (i + 0.5) / N; let r = 0; for (let j = 0; j < q.length - 1; j++) { const [ra, ya] = q[j], [rb, yb] = q[j + 1]; if ((t - ya) * (t - yb) <= 0 && ya !== yb) r = Math.max(r, ra + (rb - ra) * (t - ya) / (yb - ya)); } prf.push(r); }
    // 공 모양이면 공으로
    const mid = prf.indexOf(Math.max(...prf)); if (Math.abs(H / 2 - rm) < rm * 0.22 && prf[0] < rm * 0.62 && prf[N - 1] < rm * 0.62) return this.ball(x, y + y0 + H / 2, z, Math.max(rm, H / 2) , col, mat, o); void mid;
    const kmax = o.steps ?? 6, seg = []; let s = 0; const err = o.err ?? 0.13; for (let i = 1; i <= N; i++) { const w = prf.slice(s, i + 1), hi = Math.max(...w), lo = Math.min(...w); if (i === N || hi - lo > err * rm) { const a = prf.slice(s, i); seg.push([s, i, a.reduce((p, c) => p + c, 0) / a.length]); s = i; } }
    while (seg.length > kmax) { let k = 0, best = 1e9; for (let i = 0; i < seg.length - 1; i++) { const e = Math.abs(seg[i][2] - seg[i + 1][2]) * Math.min(seg[i][1] - seg[i][0], seg[i + 1][1] - seg[i + 1][0]); if (e < best) { best = e; k = i; } } const [a, b] = [seg[k], seg[k + 1]], la = a[1] - a[0], lb = b[1] - b[0]; seg.splice(k, 2, [a[0], b[1], (a[2] * la + b[2] * lb) / (la + lb)]); }
    for (const [a, b, r] of seg) if (r > 0.003) this.cyl(x, y + y0 + H * a / N, z, r, H * (b - a) / N, col, mat, o); return this;
  }
  // 삼각형 판: 쐐기 두 개 (두께 th 만큼 뒤로)
  tri(a, b, c, col, mat, th = 0.05, o) {
    let P = [V(...a), V(...b), V(...c)]; const e = [P[1].distanceTo(P[2]), P[2].distanceTo(P[0]), P[0].distanceTo(P[1])], k = e.indexOf(Math.max(...e)); P = [P[k], P[(k + 1) % 3], P[(k + 2) % 3]]; const [A, B, C] = P, bc = C.clone().sub(B), L = bc.length(); if (L < 1e-4) return this; bc.divideScalar(L); const n = V().crossVectors(B.clone().sub(A), C.clone().sub(A)).normalize(), t = A.clone().sub(B).dot(bc), D = B.clone().addScaledVector(bc, t), up = A.clone().sub(D), h = up.length(); if (h < 1e-4) return this; up.divideScalar(h);
    // WedgePart: 앞(-Z)이 낮고 뒤(+Z)가 높다. 두께는 X
    for (const [E, s] of [[B, 1], [C, -1]]) { const w = E.distanceTo(D); if (w < 1e-3) continue; const zAx = bc.clone().multiplyScalar(s), xAx = V().crossVectors(up, zAx), m = new T.Matrix4().makeBasis(xAx, up, zAx); const cen = E.clone().add(D).multiplyScalar(0.5).addScaledVector(up, h / 2).addScaledVector(n, -th / 2); m.setPosition(cen); this.raw(3, m, [th, h, w], col, mat, o); } return this;
  }
  quad(q, col, mat, th = 0.04, o) { // 네모면 상자, 아니면 삼각형 둘
    const P = q.map((p) => V(...p)), u = P[1].clone().sub(P[0]), v = P[3].clone().sub(P[0]), w = P[1].clone().add(P[3]).sub(P[0]); const lu = u.length(), lv = v.length(); if (P[2].distanceTo(w) < 0.02 * (lu + lv) && Math.abs(u.dot(v)) < 0.03 * lu * lv && lu > 1e-3 && lv > 1e-3) { const X = u.clone().divideScalar(lu), Y = v.clone().addScaledVector(X, -v.dot(X)).normalize(), Z = V().crossVectors(X, Y), m = new T.Matrix4().makeBasis(X, Y, Z); m.setPosition(P[0].clone().add(P[2]).multiplyScalar(0.5).addScaledVector(Z, -th / 2)); return this.raw(0, m, [lu, lv, th], col, mat, o); }
    if (P[0].distanceTo(P[1]) > 1e-3) this.tri(q[0], q[1], q[2], col, mat, th, o); if (P[2].distanceTo(P[3]) > 1e-3 || true) this.tri(q[0], q[2], q[3], col, mat, th, o); return this;
  }
  // 노랑 검정 조심 띠: 긴 쪽으로 번갈아
  haz(x, y, z, w, h, d, o = {}) { const s = [w, h, d], a = s.indexOf(Math.max(...s)), n = Math.max(2, Math.round(s[a] / (o.step ?? 0.42))), l = s[a] / n; for (let i = 0; i < n; i++) { const p = [x, y, z], q = [...s]; p[a] += -s[a] / 2 + l * (i + 0.5); q[a] = l; this.box(...p, ...q, i % 2 ? '#26221e' : '#f7bd1c', 'SmoothPlastic', { keep: 1, ...o }); } return this; }
  // 글자판·불빛 같은 것: 임의의 물건
  node(c, name, m, props = {}, kids = [], extra = {}) { const n = { c, n: name, m: m ? this.M.clone().multiply(m).toArray().map(r5) : null, p: props, k: kids, g: this.grp, ...extra }; this.nodes.push(n); return n; }
  light(x, y, z, col, range, bright, o = {}) { return this.node('Part', 'Lamp', new T.Matrix4().setPosition(x, y, z), { Size: [0.05, 0.05, 0.05], Transparency: 1, CastShadow: false }, [{ c: 'PointLight', n: 'L', p: { Color: '#' + new T.Color(col).getHexString(), Range: range * 4, Brightness: bright, Shadows: o.shadow || false } }]); }
  out() { return { name: this.name, mats: MATS, cols: COLS, parts: this.parts, nodes: this.nodes }; }
}

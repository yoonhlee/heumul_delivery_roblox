// 네 동네와 광장이 함께 쓰는 짓기: 원본 기록을 부품으로 옮기는 규칙, 집, 창, 화분, 간판
import { readFileSync } from 'node:fs';
import { Kit, T, mix, mul, rng } from './kit.mjs';
export const BASE = { 0: 'Plaster', 1: 'Concrete', 2: 'Wood', 3: 'Cobblestone', 4: 'SmoothPlastic', 5: 'Pavement', 6: 'SmoothPlastic', 7: 'Grass', 8: 'Rock', 9: 'SmoothPlastic', 10: 'Glass', 11: 'SmoothPlastic', 12: 'Neon', 13: 'Fabric', 14: 'Concrete', 15: 'LeafyGrass' };
export const load = (m) => JSON.parse(readFileSync(new URL(`../../build/rec_${m}.json`, import.meta.url)));
export const TRIM = '#f6f3ea';

export function windowUnit(k, w, h, R, near = true) {
  const fr = R() < 0.8 ? '#f7f5ef' : '#7b6a5a', z = 0.05;
  if (!near) { k.box(0, 0, 0.03, w, h, 0.08, '#414b58', 'SmoothPlastic', { shadow: 0 }); return; }
  k.box(0, 0, z, w, h, 0.14, fr); const iw = (w - 0.07 * 3) / 2, ih = h - 0.14; for (const s of [-1, 1]) k.box(s * (iw / 2 + 0.035), 0, z + 0.022, iw, ih, 0.12, '#414b58', 'SmoothPlastic', { refl: 0.1, shadow: 0 });
  const c = R(); if (c < 0.42) { const cc = ['#efe0d0', '#d5e4e8', '#f2d2cd', '#e4eacf'][Math.floor(R() * 4)]; for (const s of c < 0.26 ? [-1, 1] : [-1]) k.box(s * (w / 2 - 0.07 - iw * 0.21), 0, z + 0.028, iw * 0.42, ih, 0.12, cc, 'Fabric', { shadow: 0 }); }
  k.box(0, -h / 2 - 0.05, 0.12, w + 0.18, 0.09, 0.28, '#e2ddd1', 'Concrete');
}
const DOORS = ['#3d7f8f', '#c8553d', '#44688e', '#8a6440', '#4f8a5b', '#d99a2b', '#8b3f4f'], AWN = ['#d9604a', '#4f8f80', '#e6b14e', '#5f8fba'];
export function doorUnit(k, R, near = true) {
  const c = DOORS[Math.floor(R() * DOORS.length)], w = 0.95, h = 2.05; if (!near) { k.box(0, h / 2, 0.03, w, h, 0.1, c); return; }
  k.box(0, h / 2 + 0.03, 0.03, w + 0.2, h + 0.12, 0.12, '#f2ecdf'); k.box(0, h / 2, 0.06, w, h, 0.12, c); k.box(0, h * 0.72, 0.1, w * 0.62, h * 0.3, 0.07, mix(c, '#ffffff', 0.2)); k.box(0, h * 0.28, 0.1, w * 0.62, h * 0.34, 0.07, mix(c, '#ffffff', 0.12)); k.ball(w * 0.36, h * 0.49, 0.17, 0.045, '#e2c25a');
  k.tf([0, h + 0.36, 0.42], [0.32, 0, 0], () => k.box(0, 0, 0, w + 0.66, 0.07, 0.9, AWN[Math.floor(R() * 4)])); k.box(0, 0.05, 0.34, w + 0.4, 0.14, 0.6, '#c4beb0', 'Concrete');
}
export function tank(k, x, y, z, R, near = true) {
  const c = R() < 0.62 ? '#2f86cc' : R() < 0.6 ? '#f0bd2e' : '#dfe3df', r = 0.62 + R() * 0.16, h = 1.15 + R() * 0.35; if (!near) { k.cyl(x, y + 0.3, z, r, h, c); return; }
  for (const [a, b] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) k.box(x + a * r * 0.62, y + 0.21, z + b * r * 0.62, 0.1, 0.42, 0.1, '#8f8f8a'); k.box(x, y + 0.45, z, r * 1.8, 0.09, r * 1.8, '#b3ab9b', 'Concrete');
  k.cyl(x, y + 0.49, z, r * 0.95, h, c); for (let i = 0; i < 4; i++) k.cyl(x, y + 0.53 + i * h / 4, z, r, h / 4 * 0.62, c); k.cyl(x, y + 0.49 + h, z, r * 0.72, 0.12, mix(c, '#fff', 0.12)); k.cyl(x, y + 0.6 + h, z, r * 0.32, 0.1, mix(c, '#fff', 0.2));
}
export function ac(k) { k.box(0, 0.31, 0.24, 0.86, 0.6, 0.36, '#eeece4'); k.raw(1, new T.Matrix4().makeRotationY(Math.PI / 2).setPosition(-0.12, 0.31, 0.42), [0.05, 0.46, 0.46], '#53595e', 'SmoothPlastic', { shadow: 0 }); k.box(0, -0.03, 0.22, 0.9, 0.06, 0.44, '#7d796f'); }
const FLOW = ['#ff7f9e', '#ffd34f', '#ffffff', '#ff9f4a', '#c58bff', '#ff5f5f'];
export function pot(k, x, y, z, R, s = 0.9 + R() * 0.5, kind) {
  const herb = kind ? kind === 'herb' : R() < 0.45, c = herb ? '#8a3328' : ['#c4704a', '#efe8d8', '#5d8fb0', '#e0aa50'][Math.floor(R() * 4)], r = (herb ? 0.33 : 0.21) * s, h = (herb ? 0.3 : 0.36) * s; k.cyl(x, y, z, r * 0.82, h, c); k.cyl(x, y + h * 0.72, z, r, h * 0.3, c); k.cyl(x, y + h, z, r * 0.8, 0.02, '#4a3425', 'Ground', { shadow: 0 });
  const g = ['#4f8f3a', '#5da045', '#3f7f38'][Math.floor(R() * 3)], n = herb ? 4 : 3; for (let i = 0; i < n; i++) { const a = i / n * 6.28 + R(), q = r * (0.45 + R() * 0.3); k.ball(x + Math.cos(a) * q, y + h + r * (0.45 + R() * 0.4), z + Math.sin(a) * q, r * (0.55 + R() * 0.25), g, 'LeafyGrass'); } k.ball(x, y + h + r * 0.9, z, r * 0.7, mix(g, '#a8d060', 0.25), 'LeafyGrass');
  if (!herb) { const f = FLOW[Math.floor(R() * FLOW.length)]; for (let i = 0; i < 6; i++) { const a = i * 1.05 + R() * 0.4, q = r * (0.5 + R() * 0.55); k.ball(x + Math.cos(a) * q, y + h + r * (1.0 + R() * 0.75), z + Math.sin(a) * q, r * 0.24, f, 'SmoothPlastic', { shadow: 0 }); } }
}
const CLOTH = ['#fbf8f2', '#fbf8f2', '#f0968c', '#86bce6', '#f7d983', '#a6d3b0', '#e0cbee', '#48699a'];
export function laundry(k, x0, y, z0, x1, z1, R) {
  const P = []; for (let i = 0; i <= 6; i++) { const t = i / 6; P.push([x0 + (x1 - x0) * t, y - 0.16 * 4 * t * (1 - t), z0 + (z1 - z0) * t]); } k.tube(P, 0.014, '#f2efe6', 'SmoothPlastic', { shadow: 0, tol: 0.03 }); const L = Math.hypot(x1 - x0, z1 - z0), a = Math.atan2(-(z1 - z0), x1 - x0); let s = 0.35;
  while (s < L - 0.7) { const w = 0.42 + R() * 0.42, h = 0.5 + R() * 0.5, t = (s + w / 2) / L, c = CLOTH[Math.floor(R() * 8)], py = y - 0.64 * t * (1 - t); k.at(x0 + (x1 - x0) * t, py, z0 + (z1 - z0) * t, a, () => k.tf([0, 0, 0], [(R() - 0.5) * 0.22, 0, 0], () => { k.box(0, -h / 2, 0, w, h, 0.03, c, 'Fabric', { shadow: 1 }); if (R() < 0.4) for (const q of [-1, 1]) k.box(q * (w / 2 + 0.07), -0.14, 0, 0.16, 0.24, 0.03, c, 'Fabric', { shadow: 1 }); })); s += w + 0.12 + R() * 0.25; }
}
export function house(k, o, R) {
  const { w, d } = o, fh = 2.7, H = o.floors * fh, wall = o.wall, base = o.base ?? 1.2, D = k.dist(new T.Vector3(o.x, 0, o.z).applyMatrix4(k.M)), near = D < 26, mid = D < 48, W = near ? 'Plaster' : 'SmoothPlastic';
  k.at(o.x, o.y, o.z, o.ry || 0, () => {
    k.box(0, -base / 2 + 0.06, 0, w + 0.18, base + 0.12, d + 0.18, near ? '#b8ae9e' : '#a89b85', base > 1.6 && near ? 'Cobblestone' : 'Concrete'); const parapet = !o.gable, ph = 0.5;
    if (o.gable) {
      k.box(0, H / 2, 0, w, H, d, wall, W); const e = 0.42, rh = w * 0.24, col = o.gable, len = Math.hypot(w / 2 + e, rh), an = Math.atan2(rh, w / 2 + e);
      for (const s of [-1, 1]) k.tf([s * (w / 4 + e / 2), H + rh / 2 + 0.05, 0], [0, 0, -s * an], () => { k.box(0, 0, 0, len, 0.14, d + e * 2, col, 'SmoothPlastic'); if (near) { const n = Math.round((d + e * 2) / 0.36); for (let i = 0; i <= n; i++) k.box(0, 0.09, -d / 2 - e + 0.05 + i * (d + e * 2 - 0.1) / n, len, 0.09, 0.11, mul(col, 1.18), 'SmoothPlastic', { shadow: 0 }); } });
      k.box(0, H + rh + 0.12, 0, 0.3, 0.2, d + e * 2 + 0.06, mul(col, 0.8)); for (const s of [-1, 1]) { const z = s * (d / 2 - 0.1); k.tri(s > 0 ? [-w / 2, H, d / 2] : [w / 2, H, -d / 2], s > 0 ? [w / 2, H, d / 2] : [-w / 2, H, -d / 2], [0, H + rh, s * d / 2], wall, W, 0.2); void z; }
    } else if (near) { k.box(0, H / 2, 0, w, H, d, wall, W); k.box(0, H + 0.02, 0, w - 0.05, 0.1, d - 0.05, o.roof, 'SmoothPlastic'); const pt = 0.16, pc = mix(wall, '#ffffff', 0.4); for (const s of [-1, 1]) { k.box(0, H + ph / 2, s * (d / 2 - pt / 2), w, ph, pt, wall, W); k.box(s * (w / 2 - pt / 2), H + ph / 2, 0, pt, ph, d - pt * 2, wall, W); k.box(0, H + ph + 0.03, s * (d / 2 - pt / 2), w + 0.12, 0.08, pt + 0.12, pc, 'Concrete'); k.box(s * (w / 2 - pt / 2), H + ph + 0.03, 0, pt + 0.12, 0.08, d - pt * 2 - 0.12, pc, 'Concrete'); }
    } else { k.box(0, (H + ph) / 2, 0, w, H + ph, d, wall, W); k.box(0, H + ph + 0.01, 0, w + 0.1, 0.09, d + 0.1, mix(wall, '#ffffff', 0.4), 'SmoothPlastic', { shadow: 0 }); k.box(0, H + ph + 0.045, 0, w - 0.5, 0.06, d - 0.5, o.roof, 'SmoothPlastic', { shadow: 0 }); }
    if (parapet) { const ry = near ? H + 0.07 : H + ph + 0.07; if (R() < 0.62) tank(k, (R() < 0.5 ? -1 : 1) * (w / 2 - 1.1), ry, (R() < 0.5 ? -1 : 1) * (d / 2 - 1.15), R, near);
      if (w > 5 && R() < 0.33) { const hw = 1.9 + R() * 0.7, hd = Math.min(2.4, d - 1.2), c = mix(wall, '#ffffff', 0.15); k.box(w / 2 - hw / 2 - 0.3, ry + 1.05, 0, hw, 2.1, hd, c, W); k.box(w / 2 - hw / 2 - 0.3, ry + 2.16, 0, hw + 0.4, 0.12, hd + 0.4, o.roof); if (mid) k.box(w / 2 - hw - 0.32, ry + 0.95, 0, 0.09, 1.8, 0.8, '#6f8fa5'); }
      else if (near && R() < 0.65 && w > 4) { const zz = (R() - 0.5) * (d - 2.4); for (const s of [-1, 1]) k.box(s * (w / 2 - 0.7), ry + 0.95, zz, 0.07, 1.9, 0.07, '#c5c9c9'); laundry(k, -w / 2 + 0.7, ry + 1.8, zz, w / 2 - 0.7, zz, R); }
      if (near && R() < 0.75) for (let i = 0; i < 2 + R() * 3; i++) pot(k, -w / 2 + 0.6 + i * 0.66, ry, d / 2 - 0.5, R); }
    const faces = [[0, d / 2, w], [Math.PI, d / 2, w], [Math.PI / 2, w / 2, d], [-Math.PI / 2, w / 2, d]];
    faces.forEach(([a, off, len], fi) => { k.push(new T.Matrix4().makeRotationY(a)); k.push(new T.Matrix4().makeTranslation(0, 0, off));
      // 길에서 안 보이는 뒷벽은 비워 둔다
      const c = new T.Vector3(0, 0, 0).applyMatrix4(k.M), n = new T.Vector3(0, 0, 1).transformDirection(k.M), q = k.nearest(c), seen = (q[0] - c.x) * n.x + (q[1] - c.z) * n.z > -Math.max(2.5, D * 0.12); if (seen || near && D < 14) {
      const nW = Math.max(1, Math.floor((len - 0.6) / (mid ? 2.05 : 2.6))), doorAt = o.door === fi ? Math.floor(R() * nW) : -1; for (let f = 0; f < o.floors; f++) { for (let i = 0; i < nW; i++) { const x = (i - (nW - 1) / 2) * (len - 0.5) / nW; k.push(new T.Matrix4().makeTranslation(x, 0, 0)); if (f === 0 && i === doorAt) doorUnit(k, R, near); else if (R() < 0.14) { if (near && f > 0 && R() < 0.8) { k.push(new T.Matrix4().makeTranslation(0, f * fh + 0.7, 0)); ac(k); k.pop(); } } else { const ww = 1.0 + (R() < 0.4 ? 0.35 : 0), hh = R() < 0.2 ? 0.7 : 1.15; k.push(new T.Matrix4().makeTranslation(0, f * fh + 1.52 + (1.15 - hh) / 2, 0)); windowUnit(k, ww, hh, R, near); k.pop(); } k.pop(); } if (f > 0 && mid) k.box(0, f * fh, 0.02, len + 0.06, 0.13, 0.1, mix(wall, '#ffffff', 0.45), 'SmoothPlastic'); } }
      k.pop(); k.pop(); });
  });
}
Kit.prototype.nearest = function (p) { let d = 1e9, o = [0, 0]; const P = this.path; for (let i = 0; i < P.length; i++) { const a = P[i], b = P[Math.min(P.length - 1, i + 1)], dx = b[0] - a[0], dz = b[1] - a[1], l = dx * dx + dz * dz || 1, t = Math.max(0, Math.min(1, ((p.x - a[0]) * dx + (p.z - a[1]) * dz) / l)), x = a[0] + dx * t, z = a[1] + dz * t, e = Math.hypot(p.x - x, p.z - z); if (e < d) { d = e; o = [x, z]; } } return o; };

// 원본의 기본 도형 하나를 부품으로
export function prim(k, p, mats, tweak) {
  if (p.m === 16 && p.k === 'box') { k.abs(p.M, () => { const [w, h, d] = p.s, thin = Math.min(w, h, d) < 0.03; k.haz(p.p[0], p.p[1] + (thin ? 0.01 : 0), p.p[2], w, h, d); }); return; }
  const q = { ...p, mat: mats[Math.round(p.m)] ?? 'SmoothPlastic', o: {} }; if (tweak && tweak(q, k) === false) return; const { mat, o } = q;
  k.abs(p.M, () => {
    if (p.k === 'box') { let [x, y, z] = p.p; const [w, h, d] = p.s; if (h < 0.03) y += 0.009; k.box(x, y, z, w, h, d, q.c, mat, o); }
    else if (p.k === 'cyl') { const n = Math.abs(p.r - p.r1) > 0.25 * p.r ? 3 : 1; for (let i = 0; i < n; i++) k.cyl(p.p[0], p.p[1] + p.h * i / n, p.p[2], p.r + (p.r1 - p.r) * (i + 0.5) / n, p.h / n, q.c, mat, o); }
    else if (p.k === 'lathe') k.lathe(...p.p, p.prof, q.c, mat, o);
    else if (p.k === 'tube') k.tube(p.pts, p.r, q.c, mat, o);
    else if (p.k === 'quad') k.quad(p.q, q.c, mat, 0.04, o);
  });
}
// 길 바닥 이음매: 넓은 판 위에 얇은 줄을 긋는다
export function joints(k, x0, x1, z0, z1, y, step = 1.45, c = '#a59d8e') { const nx = Math.max(1, Math.round((x1 - x0) / step)), nz = Math.max(1, Math.round((z1 - z0) / step)); for (let i = 1; i < nx; i++) k.box(x0 + (x1 - x0) * i / nx, y + 0.004, (z0 + z1) / 2, 0.045, 0.016, z1 - z0, c, 'Concrete', { shadow: 0, keep: 1 }); for (let i = 1; i < nz; i++) k.box((x0 + x1) / 2, y + 0.004, z0 + (z1 - z0) * i / nz, x1 - x0, 0.016, 0.045, c, 'Concrete', { shadow: 0, keep: 1 }); }

// 언덕 마을
import { Kit, T, rng, mix } from './kit.mjs';
import { BASE, load, house, pot, laundry, windowUnit, prim, joints } from './common.mjs';
import { warehouse } from './warehouse.mjs';
export default function () {
  const r = load('hill'), k = new Kit('hill'), R = rng(77); k.path = [[0, 9], [0, -2], [0, -18], [0, -31.6], [9, -31.6], [20, -31.6], [36, -31.6], [51, -31.6]];
  const mats = { ...BASE, 4: 'SmoothPlastic' };
  warehouse(k, r, 'hill'); k.grp = 'Town';
  const big = (p) => Math.max(...p.s);
  for (const p of r.prims) {
    if (p.tag === 'wh' || p.k === 'rock') continue; // 바위는 땅에 심는다
    if (p.k === 'tube' && p.tag !== 'wh' && p.pts.some(([x, y, z]) => Math.abs(x) < 7 && z > 0 && z < 15.5 && y < 19.6)) continue; // 창고를 뚫고 가는 전깃줄
    if (p.k === 'tube' && p.m === 1) { // 테트라포드: 하나 걸러 하나, 굵은 막대로
      const y = p.M[13]; if (y < -1.6) continue; k.abs(p.M, () => k.rod(p.pts[0], p.pts[2], 0.31, '#b3aea2', 'Concrete', { keep: 1 })); continue; }
    prim(k, p, mats, (q) => {
      if (q.mat === 'Pavement' && p.k === 'box') { q.o.keep = 1; const flat = Math.abs(p.M[5] - 1) < 1e-3; if (flat && p.s[0] > 2.5 && p.s[2] > 2.5) k.abs(p.M, () => joints(k, p.p[0] - p.s[0] / 2, p.p[0] + p.s[0] / 2, p.p[2] - p.s[2] / 2, p.p[2] + p.s[2] / 2, p.p[1] + p.s[1] / 2)); q.mat = 'Concrete'; q.c = mix(q.c, '#ffffff', 0.18); }
      if (q.mat === 'Cobblestone') { q.o.keep = 1; q.c = '#b7ad9d'; }
      if (q.mat === 'Plaster' && p.k === 'box' && big(p) > 2) q.o.keep = 1;
      if (p.m === 9 && p.k === 'cyl') q.c = mix(q.c, '#ffffff', 0.14);
    });
  }
  for (const it of r.items) {
    if (it.tag === 'wh') continue; const a = it.a;
    if (it.k === 'house') k.abs(it.M, () => house(k, { ...a[0], floors: a[0].floors }, R)); else if (it.k === 'pot') k.abs(it.M, () => pot(k, a[0], a[1], a[2], R, a[5]?.s ?? 1.0)); else if (it.k === 'laundry') k.abs(it.M, () => laundry(k, a[1], a[2], a[3], a[4], a[5], R)); else if (it.k === 'windowUnit') k.abs(it.M, () => windowUnit(k, a[0], a[1], R, true));
  }
  for (const l of r.plants.leaves) if (l.k === 'flower' && Math.abs(l.x - 51.4) < 0.4) { k.ball(l.x, l.y + 0.1, l.z, 0.17, '#4f8f3a', 'LeafyGrass', { keep: 1 }); for (let i = 0; i < 3; i++) k.ball(l.x - 0.05 + (R() - 0.5) * 0.2, l.y + 0.24 + R() * 0.08, l.z + (R() - 0.5) * 0.24, 0.05, ['#ff6f8f', '#ffd34f', '#fff'][i], 'SmoothPlastic', { shadow: 0, keep: 1 }); }
  k.grp = 'Lights'; for (const [x, z, y] of [[3.98, -18.78, 8.4], [16.35, -30.05, 7.2], [38.6, -29.25, 7.2], [47.5, -34.1, 9.4]]) k.light(x, y + 3.2, z, '#ffd9a0', 5, 0.35);
  // 집 사이 빈자리에 숲을 심는다: 집 바닥을 피하고, 서로 띄우고, 길과 바다 쪽 무대를 비운다
  const H = r.items.filter((t) => t.k === 'house').map((t) => { const o = t.a[0], m = new T.Matrix4().fromArray(t.M).multiply(new T.Matrix4().makeTranslation(o.x, o.y, o.z)).multiply(new T.Matrix4().makeRotationY(o.ry || 0)); return { i: m.clone().invert(), w: o.w / 2, d: o.d / 2, x: m.elements[12], z: m.elements[14] }; });
  const gap = (x, z) => { let g = 99; for (const h of H) { if (Math.abs(h.x - x) + Math.abs(h.z - z) > 20) continue; const p = new T.Vector3(x, 0, z).applyMatrix4(h.i); g = Math.min(g, Math.hypot(Math.max(0, Math.abs(p.x) - h.w), Math.max(0, Math.abs(p.z) - h.d))); } return g; };
  const G = [], Q = rng(404), wh = (x, z) => x > -11 && x < 11 && z > -8 && z < 20; // 원본 창고 자리
  for (let i = 0; i < 30000 && G.length < 230; i++) {
    const x = -104 + Q() * 260, z = -40 + Q() * 124, g = gap(x, z); if (g < 1.15 || g > 9 || wh(x, z)) continue;
    const s = Math.min(1.15, 0.5 + g * 0.16 + Q() * 0.2), e = k.nearest(new T.Vector3(x, 0, z)); if (Math.hypot(e[0] - x, e[1] - z) < 3.4) continue;
    if (G.some((q) => Math.hypot(q[0] - x, q[1] - z) < 3.0 * (q[2] + s) / 2 + 0.6) || r.plants.trees.some((t) => Math.hypot(t.x - x, t.z - z) < 2.6)) continue;
    G.push([+x.toFixed(2), +z.toFixed(2), +s.toFixed(2)]);
  }
  k.plants = { groves: G, near: [[0, 0], [0, -20], [8, -32], [21, -32], [36, -32], [50, -32]], trees: r.plants.trees.map((t) => [t.k, +t.x.toFixed(2), +t.y.toFixed(2), +t.z.toFixed(2), +t.s.toFixed(2), t.seed]), bushes: r.plants.bushes.map((b) => [+b.x.toFixed(2), +b.y.toFixed(2), +b.z.toFixed(2), +b.s.toFixed(2), +b.k.toFixed(2)]), rocks: r.prims.filter((p) => p.k === 'rock').map((p) => [...p.M.slice(12, 15), ...p.s].map((v) => +v.toFixed(2)).concat(p.c)) };
  return k;
}

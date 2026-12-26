// 붉은 협곡: 신전, 돌담, 오아시스 흙집. 땅·벼랑·버섯바위·선인장·야자수는 서버가 켜질 때 빚는다.
import { Kit, T, rng, mix, mul } from './kit.mjs';
import { BASE, load, prim } from './common.mjs';
import { warehouse } from './warehouse.mjs';
export default function () {
  const r = load('canyon'), k = new Kit('canyon'), R = rng(31), Z = -26.6; k.path = [[0, 9], [0, -2], [0, -26.6], [20, -26.6], [40, -26.6], [58, -26.6]];
  const mats = { ...BASE, 20: 'Sandstone', 21: 'Sand', 23: 'Sandstone', 0: 'Plaster' }, tr = (M, p) => new T.Vector3(...p).applyMatrix4(new T.Matrix4().fromArray(M));
  warehouse(k, r, 'canyon'); k.grp = 'Town';
  // 마름돌: 한 장짜리 벽을 엇갈려 쌓은 돌로 나눈다
  const ashlar = (x, y, z, w, h, d, c) => {
    const L = Math.max(w, d), al = w >= d, th = al ? d : w, ny = Math.max(1, Math.round(h / 0.48)), hh = h / ny, nx = Math.max(1, Math.round(L / 0.95)), bw = L / nx;
    if (th < 0.12 || (ny === 1 && nx === 1)) { k.box(x, y, z, w, h, d, c, 'Sandstone', { shadow: th < 0.12 ? 0 : 1 }); return; }
    const put = (s, yy, l, hg, t, col, o) => (al ? k.box(x + s, yy, z, l, hg, t, col, 'Sandstone', o) : k.box(x, yy, z + s, t, hg, l, col, 'Sandstone', o));
    put(0, y, L - 0.05, h - 0.03, th - 0.05, mul(c, 0.42), { shadow: 1 });
    for (let j = 0; j < ny; j++) { const E = [0]; for (let e = (j % 2 ? bw / 2 : bw); e < L - 0.12; e += bw) E.push(e); E.push(L); for (let i = 0; i < E.length - 1; i++) { const l = E[i + 1] - E[i]; put(E[i] + l / 2 - L / 2, y - h / 2 + (j + 0.5) * hh, l - 0.022, hh - 0.022, th + (R() - 0.35) * 0.035, mul(mix(c, ['#d07a4c', '#e2b98a', c][Math.floor(R() * 3)], 0.28), 0.86 + R() * 0.2), { shadow: 0 }); } }
  };
  let quads = 0;
  for (const p of r.prims) {
    if (p.tag === 'wh' || p.k === 'rock') continue;
    if (p.k === 'quad' && p.m === 13) { quads++; continue; }
    if (p.m === 3 && p.k === 'box') { k.box(...p.p.map((v, i) => (i === 1 ? v - 0.02 : v)), ...p.s, '#8a5236', 'Sandstone', { shadow: 0, keep: 1 }); continue; } // 판돌 바닥은 서버가 덮는다
    if (p.m === 23 && p.k === 'box') { k.abs(p.M, () => ashlar(...p.p, ...p.s, p.c)); continue; }
    prim(k, p, mats, (q) => {
      if (p.m === 20) return false;
      if (p.m === 0) { if (Math.max(...p.s) > 2) q.o.keep = 1; q.c = mix(p.c, '#c9906a', 0.35); }
      if (p.m === 11 || p.m === 9 || p.m === 10) q.o.shadow = 0;
    });
  }
  // 차양: 붉은 줄과 크림 줄
  const X = 58.2, y = 12.2; for (const s of [-1, 1]) { const n = 10, m = 4, z0 = Z + s * 1.75, z1 = Z + s * 3.3, f = (v) => [X - 1.95 * v, y + 2.98 - 0.24 * v - 0.12 * Math.sin(v * Math.PI)]; for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) { const [ax, ay] = f(j / m), [bx, by] = f((j + 1) / m), z = z0 + (z1 - z0) * (i + 0.5) / n; k.tf([(ax + bx) / 2, (ay + by) / 2 - 0.05 * Math.sin((i + 0.5) / n * Math.PI), z], [0, 0, Math.atan2(ay - by, ax - bx)], () => k.box(0, 0, 0, Math.hypot(ax - bx, ay - by) + 0.02, 0.03, Math.abs(z1 - z0) / n, i % 2 ? '#d9512f' : '#f1dcb4', 'Fabric', { keep: 1 })); } for (let i = 0; i < n; i++) k.box(X - 1.96, y + 2.66, z0 + (z1 - z0) * (i + 0.5) / n, 0.03, 0.2, Math.abs(z1 - z0) / n, i % 2 ? '#d9512f' : '#f1dcb4', 'Fabric', { keep: 1 }); }
  const cacti = [], palms = [], r2 = (v) => +v.toFixed(3);
  for (const it of r.items) {
    if (it.tag === 'wh') continue; const a = it.a;
    if (it.k === 'saguaro' || it.k === 'barrel' || it.k === 'prickly') cacti.push([it.k, ...a.slice(0, 4).map(r2)]);
    else if (it.k === 'palm') palms.push(a.slice(0, 4).map(r2));
    else if (it.k === 'column') { const [x, y0, z, rr, h, broken, , c] = a, S = 'Sandstone'; k.box(x, y0 + 0.14, z, rr * 2.7, 0.28, rr * 2.7, c, S, { keep: 1 }); k.cyl(x, y0 + 0.28, z, rr * 1.3, 0.1, c, S); k.cyl(x, y0 + 0.38, z, rr * 1.1, 0.1, c, S);
      const n = Math.round((h - 0.5) / 0.62); for (let i = 0; i < n; i++) { const q = rr * (1 - 0.12 * i / n), last = broken && i === n - 1, col = mul(mix(c, '#c98a5a', R() * 0.4), 0.88 + R() * 0.2); k.tf([x + (R() - 0.5) * 0.03, y0 + 0.48 + i * 0.62, z + (R() - 0.5) * 0.03], [last ? 0.1 : 0, R() * 0.3, last ? -0.08 : 0], () => { k.cyl(0, 0, 0, q * 0.95, 0.62, mul(col, 0.62), S, { shadow: 0 }); k.cyl(0, 0.03, 0, q, 0.56, col, S, { keep: 1 }); }); }
      if (!broken) { k.cyl(x, y0 + h, z, rr * 1.1, 0.12, c, S); k.cyl(x, y0 + h + 0.12, z, rr * 1.35, 0.14, c, S); k.box(x, y0 + h + 0.36, z, rr * 2.8, 0.22, rr * 2.8, c, S, { keep: 1 }); } }
  }
  for (const b of r.plants.leaves ?? []) for (let i = 0; i < 6; i++) { const a = i * 1.05 + R(), q = b.r * (i ? 0.5 : 0); k.ball(b.x + Math.cos(a) * q, b.y + b.r * (i ? 0.25 : 0.55), b.z + Math.sin(a) * q, b.r * (0.45 + R() * 0.2), ['#5b8a3a', '#6f9c42', '#4d7a33'][i % 3], 'LeafyGrass'); }
  const hue = (y0) => { const t = R(), a = y0 < 4.5 ? ['#93503a', '#a9634a', '#7d4433', '#b57a58'] : ['#b8673f', '#c97f54', '#a65a3b', '#cf9468']; return mul(a[Math.floor(t * 4)], 0.92 + R() * 0.16); };
  const seen = r.prims.filter((p) => p.k === 'rock').filter((p) => { const d = k.dist(new T.Vector3(...p.p)), s = Math.max(...p.s); return s > 0.12 || d < 14; });
  k.plants = { dry: true, near: r.plants.near.concat([[-3, -34], [20, -36], [44, -36]]), trees: r.plants.trees.map((t) => [t.k, r2(t.x), r2(t.y), r2(t.z), r2(t.s)]), bushes: r.plants.bushes.map((b) => [r2(b.x), r2(b.y), r2(b.z), r2(b.s), r2(b.k)]), rocks: seen.map((p) => [...p.p.map(r2), ...p.s.map(r2), hue(p.p[1])]), cacti, palms };
  console.log('천', quads, '선인장', cacti.length, '바위', seen.length); return k;
}

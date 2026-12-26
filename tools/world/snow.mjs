// 눈꽃 산장: 통나무집, 정류장, 곤돌라 탑, 깃대. 땅·눈·고드름·숲은 서버가 켜질 때 빚는다.
import { Kit, T, rng, mix } from './kit.mjs';
import { BASE, load, prim } from './common.mjs';
import { warehouse } from './warehouse.mjs';
export default function () {
  const r = load('snow'), k = new Kit('snow'), R = rng(77); k.path = [[0, 9], [0, -2], [0, -25.4], [20, -25.4], [40, -25.4], [68, -25.4]];
  const mats = { ...BASE, 6: 'SmoothPlastic', 20: 'Snow', 23: 'Neon', 24: 'WoodPlanks', 26: 'Neon', 2: 'Wood', 3: 'Cobblestone' }, tr = (M, p) => new T.Vector3(...p).applyMatrix4(new T.Matrix4().fromArray(M)), r2 = (v) => +v.toFixed(3), va = (v) => [r2(v.x), r2(v.y), r2(v.z)];
  warehouse(k, r, 'snow'); k.grp = 'Town'; const gab = new Map(), smoke = [];
  for (const p of r.prims) {
    if (p.tag === 'wh' || p.k === 'rock') continue; // 바위는 땅에 심는다
    if (p.k === 'quad' && (p.m === 2 || p.m === 24)) { const q = p.q.map((v) => tr(p.M, v)), n = q[1].clone().sub(q[0]).cross(q[3].clone().sub(q[0])).normalize(), key = [n.x, n.z, Math.round(n.dot(q[0]) * 4) / 4].map((v) => v.toFixed(1)).join(); if (!gab.has(key)) gab.set(key, { n, q: [], c: p.c }); gab.get(key).q.push(...q); continue; }
    if (p.k === 'box' && p.m === 3 && p.c === '#8c857b') { const c = tr(p.M, p.p); smoke.push([c.x, c.y + 1.25, c.z]); }
    if (p.k === 'lathe' && p.m === 20) { const h = p.prof.map((v) => v[1]), w = Math.max(...p.prof.map((v) => v[0])); k.abs(p.M, () => k.ball(...p.p, (w + Math.max(...h)) / 2, '#f3f6fb', 'Snow', { keep: 1 })); continue; }
    prim(k, p, mats, (q) => {
      if (p.m === 23) { q.c = '#d98a35'; q.o.shadow = 0; }
      if (p.m === 26) q.o.shadow = 0;
      if (p.m === 6 && p.k === 'box' && Math.max(...p.s) > 5) q.o.keep = 1;
      if (p.m === 24) { q.mat = p.s && Math.min(...p.s) < 0.12 ? 'Wood' : 'WoodPlanks'; if (p.s && p.s[1] === 0.1) q.o.keep = 1; }
      if (p.k === 'box' && p.c === '#6a4429') q.o.keep = 1;
    });
  }
  // 박공: 널 한 장씩 대신 세모 한 장과 세로 이음줄
  for (const { n, q, c } of gab.values()) { const s = new T.Vector3(0, 1, 0).cross(n).normalize(), u = q.map((v) => v.dot(s)), a = Math.min(...u), b = Math.max(...u), y0 = Math.min(...q.map((v) => v.y)), top = q.reduce((m, v) => (v.y > m.y ? v : m)), o = q[0].clone().addScaledVector(s, -q[0].dot(s)); o.y = 0; const P = (e, y) => [o.x + s.x * e, y, o.z + s.z * e], mid = top.dot(s), eave = Math.max(y0, Math.min(...q.filter((v) => Math.abs(v.dot(s) - a) < 0.4).map((v) => v.y).sort((x, y) => y - x).slice(0, 1)));
    if (eave - y0 > 0.05) k.quad([P(a, y0), P(b, y0), P(b, eave), P(a, eave)], '#7c4f2f', 'WoodPlanks', 0.06); k.tri(P(a, eave), P(b, eave), P(mid, top.y), '#7c4f2f', 'WoodPlanks', 0.08, { keep: 1 }); void c;
    if (k.dist(top) < 45) for (let e = a + 0.3; e < b - 0.2; e += 0.32) { const h = eave + (top.y - eave) * (1 - Math.abs(e - mid) / (b - mid)); const m = new T.Matrix4().makeBasis(s, new T.Vector3(0, 1, 0), n).setPosition(new T.Vector3(...P(e, (y0 + h) / 2)).addScaledVector(n, 0.012)); k.raw(0, m, [0.035, h - y0, 0.03], '#4e2f1b', 'Wood', { shadow: 0, keep: 1 }); } }
  const slabs = [], ice = [];
  for (const it of r.items) {
    if (it.tag === 'wh') continue; const a = it.a;
    if (it.k === 'log') k.abs(it.M, () => { const far = k.dist(tr(it.M, a[0])) > 40; k.rod(a[0], a[1], a[2] * (far ? 1.02 : 1), typeof a[3] === 'number' ? '#' + a[3].toString(16).padStart(6, '0') : a[3], 'Wood', { keep: a[2] > 0.1 ? 1 : 0 }); });
    else if (it.k === 'snowSlab') { const o = a[4] ?? {}, M = new T.Matrix4().fromArray(it.M), up = new T.Vector3(...(o.up ?? [0, 1, 0])).transformDirection(M), P = a.slice(0, 3).map((v) => tr(it.M, v)); slabs.push([...P.flatMap(va), r2(a[3]), r2(o.step ?? 0.16), r2((o.seed ?? 0) % 97), ...va(up), r2(o.r ?? a[3] * 1.05), r2(o.wob ?? 0.05)]); }
    else if (it.k === 'icicles') { const o = a[a.length - 1] ?? {}; ice.push([...va(tr(it.M, a[0])), ...va(tr(it.M, a[1])), o.s ?? 1]); }
  }
  k.grp = 'Lights'; for (const s of [-1, 1]) k.light(69.1, 14.4, -25.4 + s * 1.35, '#ffb765', 5, 0.7);
  k.grp = 'Smoke'; smoke.forEach(([x, y, z], i) => k.node('Part', 'Smoke', new T.Matrix4().setPosition(x, y, z), { Size: [0.4, 0.05, 0.4], Transparency: 1, CastShadow: false }, [{ c: 'ParticleEmitter', n: 'P', p: { Texture: 'rbxasset://textures/particles/smoke_main.dds', Rate: i ? 2.2 : 4, Lifetime: { nr: [4, 5.5] }, Speed: { nr: [2.6, 3.8] }, SpreadAngle: { v2: [7, 7] }, Rotation: { nr: [0, 360] }, RotSpeed: { nr: [-14, 14] }, Acceleration: [0.9, 0.4, 0.7], Size: { ns: [[0, 1.4], [1, 8]] }, Transparency: { ns: [[0, 1], [0.1, 0.72], [0.6, 0.86], [1, 1]] }, Color: { cs: [[0, '#dfe5f2'], [1, '#dfe5f2']] }, LightInfluence: 1 } }]));
  k.plants = { near: r.spruce.near.map((q) => [q[0], q[1]]), spruces: r.spruce.trees.map((t) => [+t.x.toFixed(2), +t.y.toFixed(2), +t.z.toFixed(2), +t.h.toFixed(2)]), tufts: r.spruce.tufts.map((b) => [+b.x.toFixed(2), +b.y.toFixed(2), +b.z.toFixed(2), +b.h.toFixed(2)]), slabs, icicles: ice, frocks: r.prims.filter((p) => p.k === 'rock').map((p) => [...p.M.slice(12, 15), ...p.s].map((v) => +v.toFixed(2))) };
  void R; void mix; return k;
}

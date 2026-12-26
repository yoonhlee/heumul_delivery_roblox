// 출발 창고. 안쪽은 어느 동네나 같고 지붕만 다르다
import { T, rng, mix } from './kit.mjs';
import { BASE, prim, windowUnit, joints } from './common.mjs';
export function warehouse(k, r, map) {
  k.grp = 'Shop'; const R = rng(5), mats = { ...BASE };
  for (const p of r.prims) if (p.tag === 'wh') prim(k, p, mats, (q) => { q.o.keep = 1; if (p.m === 14) { q.mat = 'Concrete'; q.c = '#cbc6ba'; } if (p.k === 'tube' && p.c === '#7d8b8a' && 0) return false; if (p.m === 6) q.mat = 'SmoothPlastic'; if (p.k === 'lathe') Object.assign(q.o, { steps: 16, err: 0.03 }); });
  for (const it of r.items) if (it.tag === 'wh' && it.k === 'windowUnit') k.abs(it.M, () => { // 뿌연 유리창: 햇빛이 들어온다
    const [w, h] = it.a, f = '#aab2b0'; for (const s of [-1, 1]) { k.box(s * (w / 2 - 0.04), 0, 0.06, 0.08, h, 0.16, f, 'Metal'); k.box(0, s * (h / 2 - 0.04), 0.06, w, 0.08, 0.16, f, 'Metal'); } k.box(0, 0, 0.06, 0.06, h, 0.14, f, 'Metal');
    k.box(0, 0, 0.05, w - 0.1, h - 0.1, 0.03, '#bfe0cf', 'SmoothPlastic', { t: 0.3, refl: 0.12, shadow: 0 }); k.box(0, -h / 2 - 0.05, 0.12, w + 0.18, 0.08, 0.26, '#e2d8c2', 'SmoothPlastic'); });
  joints(k, -6.4, 6.4, 0.2, 15, 12, 3.1, '#8f887a');
  // 창으로 든 햇살 (창문은 벽에 붙은 판이라 진짜 햇빛은 못 들어온다)
  for (const [x, z] of [[-2.9, 8.6], [-3.5, 12.9], [2.6, 12.2]]) k.tf([x, 12.012, z], [0, -0.5, 0], () => { for (const s of [-1, 1]) k.box(s * 0.52, 0, s * 0.12, 0.94, 0.02, 1.5, '#fff1c9', 'SmoothPlastic', { t: 0.62, shadow: 0, keep: 1 }); });
  // 벽 널빤지 이음
  for (let z = 0.7; z < 15; z += 0.62) for (const s of [-1, 1]) if (![3.2, 7.6, 12].some((c) => Math.abs(z - c) < 1.2)) k.box(s * 6.49, 16.45, z, 0.03, 6.2, 0.035, '#cfbf9f', 'Plaster', { shadow: 0, keep: 1 });
  for (let x = -6.2; x < 6.3; x += 0.62) k.box(x, 18.35, 0.262, 0.035, 2.5, 0.03, '#cfbf9f', 'Plaster', { shadow: 0, keep: 1 });
  k.grp = 'Lights'; for (const [x, z] of [[-3.6, 3.4], [3.6, 3.4], [-3.6, 9.4], [3.6, 9.4]]) k.light(x, 16.9, z, '#ffe2b4', 11, 1.7); void T; void mix; void R;
}

// 출발 창고. 안쪽은 어느 동네나 같고 지붕만 다르다
import { T, rng, mix } from './kit.mjs';
import { BASE, prim, windowUnit, joints } from './common.mjs';
export function warehouse(k, r, map) {
  k.grp = 'Shop'; const R = rng(5), mats = { ...BASE };
  for (const p of r.prims) if (p.tag === 'wh') prim(k, p, mats, (q) => { q.o.keep = 1; if (p.m === 14) { q.mat = 'Concrete'; q.c = '#c9c2b0'; } if (p.k === 'tube' && p.c === '#7d8b8a' && 0) return false; if (p.m === 6) q.mat = 'SmoothPlastic'; });
  for (const it of r.items) if (it.tag === 'wh' && it.k === 'windowUnit') k.abs(it.M, () => windowUnit(k, it.a[0], it.a[1], () => 0.9, true));
  joints(k, -6.4, 6.4, 0.2, 15, 12, 1.6, '#aaa392');
  k.grp = 'Lights'; for (const [x, z] of [[-3.6, 3.4], [3.6, 3.4], [-3.6, 9.4], [3.6, 9.4]]) k.light(x, 16.9, z, '#ffe0ae', 11, 0.9); void T; void mix; void R;
}

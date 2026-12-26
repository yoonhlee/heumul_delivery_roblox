const V = (x) => (x === undefined ? null : typeof x === 'function' ? null : x);
const flat = (a) => a.slice(1).map((x) => { if (typeof x === 'function') return null; try { return JSON.parse(JSON.stringify(V(x), (k, v) => (typeof v === 'function' ? null : v))); } catch { return null; } });
const FULL = new Set((process.env.FULL || '').split(','));
const REC = globalThis.REC = {
  geos: [], items: [], signs: [], mute: 0, tag: null,
  call(k, a, f) {
    const g = a[0];
    if (REC.mute) return f();
    if (k === 'warehouse') { REC.tag = 'wh'; try { return f(); } finally { REC.tag = null; } }
    const it = { k, M: g.M.toArray(), tag: REC.tag, a: flat(a) };
    if (k === 'cliff') { // 높이 함수는 값으로 풀어 적는다
      const [, pts, top, bot, o = {}] = a, S = []; let L = 0; const seg = []; for (let i = 0; i < pts.length - 1; i++) { const l = Math.hypot(pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1]); seg.push([L, l, i]); L += l; }
      const n = Math.max(2, Math.ceil(L / 1.0)); for (let i = 0; i <= n; i++) { const s = i / n * L, q = seg.find((v) => s <= v[0] + v[1] + 1e-6) || seg.at(-1), t = (s - q[0]) / q[1], A = pts[q[2]], B = pts[q[2] + 1], x = A[0] + (B[0] - A[0]) * t, z = A[1] + (B[1] - A[1]) * t; S.push([x, z, (B[1] - A[1]) / q[1], -(B[0] - A[0]) / q[1], top(s, x, z), bot(s, x, z)]); }
      it.a = [S, { ...JSON.parse(JSON.stringify(o)) }];
    }
    REC.items.push(it);
    REC.mute++; try { return f(); } finally { REC.mute--; }
  },
};
REC.Signs = class {
  constructor() { this.lights = []; }
  text(t, col, st = 'tube', o = {}) { const S = o.s || 104, ch = [...t], W = ch.reduce((a, c) => a + (c.charCodeAt(0) > 255 ? 0.92 : c === ' ' ? 0.3 : 0.6), 0) * S, pad = S * 0.34, w = o.v ? S * 1.42 : W + pad * 2.2, h = o.v ? ch.length * S * 1.06 + pad * 1.6 : S * (o.sub ? 1.9 : 1.5); return { a: w / h, t, col, st, o, bg: o.bg }; }
  draw(w, h, f) { return { a: w / h, pic: String(f).slice(0, 4000), w, h }; }
  quad(M, x, y, z, w, h, r, k = 3, fl = 0, light = 1) { REC.signs.push({ M: M.toArray(), p: [x, y, z], w, h, r: { ...r, o: r.o }, k, fl, light }); if (light) this.lights.push({ p: [0, 0, 0], sign: REC.signs.length - 1, c: [1, 1, 1], r: 8 }); }
  build() { return {}; }
};

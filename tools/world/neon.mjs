// 네온 야시장: 젖은 큰길, 천막 골목, 육교, 옥상. 불빛은 간판과 전구에서 나온다.
import { Kit, T, rng, mix, mul } from './kit.mjs';
import { BASE, load, prim } from './common.mjs';
import { warehouse } from './warehouse.mjs';
const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), M4 = (a) => new T.Matrix4().fromArray(a), Y = 12, ST = 3, Z = -34.6;
const FONT = { font: ['rbxasset://fonts/families/BuilderSans.json', 'Heavy'] };
const FULL = { Size: { u2: [1, 0, 1, 0] }, BackgroundTransparency: 1, BorderSizePixel: 0 };
const frame = (p, kids = []) => ({ c: 'Frame', n: 'F', p: { BorderSizePixel: 0, ...p }, k: kids });
const px = (x, y, w, h) => ({ Position: { u2: [0, x, 0, y] }, Size: { u2: [0, w, 0, h] } });
const round = (r) => ({ c: 'UICorner', n: 'C', p: { CornerRadius: { ud: [0, r] } } });
const grad = (stops, rot = 90, alpha) => ({ c: 'UIGradient', n: 'G', p: { Rotation: rot, ...(stops ? { Color: { cs: stops } } : {}), ...(alpha ? { Transparency: { ns: alpha } } : {}) } });
const stroke = (col, th, t = 0) => ({ c: 'UIStroke', n: 'S', p: { Color: col, Thickness: th, Transparency: t, LineJoinMode: { e: 'LineJoinMode', v: 'Round' } } });
const text = (t, size, col, p = {}, kids = []) => ({ c: 'TextLabel', n: 'T', p: { ...FULL, Text: t, TextSize: size, FontFace: FONT, TextColor3: col, ...p }, k: kids });
const gui = (w, h, bright, kids, dist = 700) => ({ c: 'SurfaceGui', n: 'Gui', p: { Face: { e: 'NormalId', v: 'Back' }, SizingMode: { e: 'SurfaceGuiSizingMode', v: 'FixedSize' }, CanvasSize: { v2: [Math.round(w), Math.round(h)] }, LightInfluence: 0, Brightness: bright, MaxDistance: dist, ClipsDescendants: true }, k: kids });

// 간판 한 면. 원본 글자판의 비율을 그대로 쓴다
function face(s) {
  const { t, col, st, o = {} } = s.r, S = 62, ch = [...t], v = o.v, pad = S * 0.34, H = v ? ch.length * S * 1.06 + pad * 1.6 : S * (o.sub ? 1.9 : 1.5), W = H * s.w / s.h, c = '#' + new T.Color(col).getHexString(), hot = mix(c, '#ffffff', 0.82);
  const lines = (f) => v ? ch.map((q, i) => f(q, { Position: { u2: [0, 0, 0, pad * 0.8 + S * 1.06 * i] }, Size: { u2: [1, 0, 0, S * 1.06] } })) : [f(t, { Size: { u2: [1, 0, 0, o.sub ? S * 1.5 : H] } })];
  const TS = v ? S * 0.98 : Math.min(S, W * 0.9 / Math.max(1, ch.reduce((a, q) => a + (/[ -~]/.test(q) ? 0.5 : 0.93), 0))), sub = (cc) => o.sub ? [text(o.sub, Math.min(S * 0.34, W * 0.92 / [...o.sub].length / 0.78), cc, { Position: { u2: [0, 0, 0, H - S * 0.68] }, Size: { u2: [1, 0, 0, S * 0.5] } })] : [];
  if (st === 'box') { const bg = o.bg || '#fff3d8'; return gui(W, H, 1.15, [frame({ Size: { u2: [1, 0, 1, 0] }, BackgroundColor3: '#ffffff' }, [grad([[0, mul(bg, 0.72)], [0.5, mix(bg, '#ffffff', 0.18)], [1, mul(bg, 0.66)]], v ? 90 : 0), stroke('#17110f', 7), ...lines((q, p) => text(q, TS, c, p)), ...sub(c)])]); }
  const m = S * 0.12, kids = [];
  kids.push(...lines((q, p) => text(q, TS, c, { ...p, TextTransparency: 1 }, [stroke(c, 13, 0.86)])), ...lines((q, p) => text(q, TS, c, { ...p, TextTransparency: 0.9 }, [stroke(c, 4.6, 0.05)])), ...lines((q, p) => text(q, TS, hot, { ...p, TextTransparency: 1 }, [stroke(hot, 1.7, 0)])), ...sub(o.subc || '#ffffff'));
  if (st === 'tube') { const ring = (th, cc, al) => frame({ ...px(m + 3, m + 3, W - 2 * m - 6, H - 2 * m - 6), BackgroundTransparency: 1 }, [round(S * 0.16), stroke(cc, th, al)]); kids.push(ring(9, c, 0.82), ring(4, c, 0.05), ring(1.4, hot, 0)); }
  else { const n = Math.max(4, Math.round((W - m) / (S * 0.21))), n2 = Math.max(4, Math.round((H - m) / (S * 0.21))), d = S * 0.105, dot = (x, y) => frame({ ...px(x - d / 2, y - d / 2, d, d), BackgroundColor3: '#fff0b8' }, [round(d)]); const e = S * 0.1; for (let i = 0; i <= n; i++) for (const y of [e, H - e]) kids.push(dot(e + (W - 2 * e) * i / n, y)); for (let i = 1; i < n2; i++) for (const x of [e, W - e]) kids.push(dot(x, e + (H - 2 * e) * i / n2)); }
  return gui(W, H, 2.3, [frame({ Size: { u2: [1, 0, 1, 0] }, BackgroundColor3: '#0a0b12' }), ...kids]);
}
// 창문 너머 방
function room(k, R, x, y, z, w, h, tint) {
  const P = 60, W = w * P, H = h * P, wall = mix(tint, '#ffffff', 0.12), kids = [frame({ Size: { u2: [1, 0, 1, 0] }, BackgroundColor3: '#ffffff' }, [grad([[0, wall], [0.35, tint], [1, mul(tint, 0.34)]], 90)])], lx = W * (0.3 + R() * 0.4), dk = mul(tint, 0.13), dk2 = mul(tint, 0.24);
  kids.push(frame({ ...px(lx - 19, H * 0.12, 38, 15), BackgroundColor3: '#fff4d8' }, [round(8)]), frame({ ...px(lx - 1, 0, 2, H * 0.12), BackgroundColor3: dk }));
  const q = R(); if (q < 0.35) { kids.push(frame({ ...px(W * 0.06, H * 0.42, W * 0.3, H * 0.6), BackgroundColor3: dk2 })); for (let i = 0; i < 3; i++) kids.push(frame({ ...px(W * 0.08, H * (0.46 + i * 0.17), W * 0.26, H * 0.11), BackgroundColor3: mul(tint, 0.5) })); } else if (q < 0.7) kids.push(frame({ ...px(W * 0.3, H * 0.7, W * 0.75, H * 0.4), BackgroundColor3: dk }, [round(8)]), frame({ ...px(W * 0.62, H * 0.34, W * 0.22, H * 0.2), BackgroundColor3: mul(tint, 0.42) }));
  if (R() < 0.26) { const X = W * (0.25 + R() * 0.45); kids.push(frame({ ...px(X, H * 0.5, 30, H * 0.6), BackgroundColor3: dk }, [round(14)]), frame({ ...px(X + 4, H * 0.5 - 20, 22, 24), BackgroundColor3: dk }, [round(12)])); }
  if (R() < 0.6) { const cc = mul(['#b05848', '#d8c8a0', '#6a8cb0', '#c9a0a8'][Math.floor(R() * 4)], 0.75), cw = W * (0.16 + R() * 0.16); for (const s of R() < 0.6 ? [0, 1] : [1]) kids.push(frame({ ...px(s ? W - cw : 0, 0, cw, H), BackgroundColor3: '#ffffff' }, [grad([[0, cc], [0.3, mul(cc, 0.6)], [0.55, cc], [0.8, mul(cc, 0.55)], [1, cc]], 0)])); }
  k.node('Part', 'Window', new T.Matrix4().setPosition(x, y, z), { Size: [w, h, 0.05], Color: dk, CastShadow: false }, [gui(W, H, 1.5, kids, 420)]);
}
const WARM = ['#ffb765', '#ffcf8c', '#ffa04e', '#ffd9a6'], COOL = ['#cfe6ff', '#e6f2ff'], ODD = ['#ff5a8c', '#7a8cff', '#5ad6c0'];
function facade(k, w, h, R, o, spots) {
  const FH = 3.1, nf = Math.max(1, Math.floor((h - 0.3) / FH)), nb = Math.max(1, Math.round(w / 2.7)), bw = w / nb, tr = '#2b2d36', pick = (a) => a[Math.floor(R() * a.length)], n = V(0, 0, 1).transformDirection(k.M), inv = k.M.clone().invert(), loc = spots.map((p) => p.clone().applyMatrix4(inv)).filter((p) => p.z > -0.3 && p.z < 1.9), hit = (x, y, r) => loc.some((p) => Math.abs(p.x - x) < r + 0.5 && Math.abs(p.y - y) < 2.4);
  const c0 = V(0, h / 2, 0).applyMatrix4(k.M), q0 = k.nearest(c0); if ((q0[0] - c0.x) * n.x + (q0[1] - c0.z) * n.z < -1) return; // 등 돌린 벽
  for (let f = 0; f < nf; f++) { const y = f * FH, yw = V(0, y + 1.5, 0).applyMatrix4(k.M).y; if (k.dist(c0) < 30) k.box(0, y + 0.06, 0.05, w, 0.14, 0.16, tr, 'Concrete', { shadow: 0, keep: 1 });
    for (let b = 0; b < nb; b++) { const x = -w / 2 + bw * (b + 0.5), t = R(), r = R(), c = r < 0.46 ? null : r < 0.86 ? pick(WARM) : r < 0.96 ? pick(COOL) : pick(ODD), dim = 0.5 + R() * 0.45, P = V(x, y + 1.5, 0).applyMatrix4(k.M), D = Math.hypot(k.dist(P), Math.max(0, Math.abs(yw - 15) - 5)), near = D < 11.5, mid = D < 19; if (yw < ST) continue;
      const pane = (px_, py, pw, ph) => { if (!c) { if (D < 34) k.box(px_, py, 0.03, pw, ph, 0.05, '#151b28', 'SmoothPlastic', { refl: 0.12, shadow: 0, keep: mid ? 1 : 0 }); } else if (near) room(k, R, px_, py, 0.03, pw, ph, mul(c, dim * 1.05)); else k.box(px_, py, 0.03, pw, ph, 0.05, mul(c, dim * 0.8), 'Neon', { shadow: 0, keep: 1 }); };
      if (t < 0.17 && D < 40 && !hit(x, y + 1.5, bw * 0.42)) { const ww = bw * 0.84; k.box(x, y + 0.18, 0.55, ww, 0.12, 1.0, tr, 'Concrete', { keep: 1 }); if (mid) { const nn = near ? 8 : 3; for (let i = 0; i <= nn; i++) k.box(x - ww / 2 + 0.03 + i * (ww - 0.06) / nn, y + 0.68, 1.02, 0.035, 0.92, 0.035, '#5a606c', 'Metal', { shadow: 0, keep: 1 }); for (const e of near ? [-1, 1] : []) k.box(x + e * ww / 2, y + 0.68, 0.55, 0.035, 0.05, 0.95, '#5a606c', 'Metal', { shadow: 0 }); } k.box(x, y + 1.15, 1.02, ww, 0.06, 0.07, '#6b7280', 'Metal', { shadow: 0, keep: 1 }); pane(x, y + 1.45, ww * 0.82, 2.3); if (mid) { k.box(x, y + 1.45, 0.08, 0.07, 2.3, 0.06, tr, 'SmoothPlastic', { shadow: 0, keep: 1 }); if (R() < 0.6) { let q = x - ww / 2 + 0.25; k.box(x, y + 2.17, 0.95, ww, 0.02, 0.02, '#888888', 'SmoothPlastic', { shadow: 0 }); while (q < x + ww / 2 - 0.3) { const cw = 0.28 + R() * 0.3, h2 = 0.4 + R() * 0.5; k.box(q + cw / 2, y + 2.15 - h2 / 2, 0.95, cw, h2, 0.04, pick(['#e8e4da', '#b8485a', '#5a7fb0', '#d8b860', '#6a9a80']), 'Fabric', { shadow: 0 }); q += cw + 0.08 + R() * 0.2; } } }
      } else if (t < 0.92) { const ww = bw * (0.46 + R() * 0.22), wh = 1.25 + R() * 0.35, yc = y + 1.7; if (mid) k.box(x, yc, 0.0, ww + 0.16, wh + 0.16, 0.07, tr, 'SmoothPlastic', { shadow: 0, keep: 1 }); pane(x, yc, ww, wh); if (mid) { k.box(x, yc, 0.06, 0.055, wh, 0.05, tr, 'SmoothPlastic', { shadow: 0, keep: 1 }); k.box(x, yc - wh / 2 - 0.02, 0.09, ww + 0.2, 0.08, 0.2, '#3a3d46', 'Concrete', { shadow: 0, keep: 1 }); if (near && R() < 0.35) for (let i = 1; i < 6; i++) k.box(x - ww / 2 + i * ww / 6, yc, 0.16, 0.025, wh, 0.025, '#8a8f98', 'Metal', { shadow: 0, keep: 1 }); } }
      if (D < 28 && R() < 0.34 && !hit(x + bw * 0.34, y + 0.6, 0.5)) { const ax = x + bw * 0.34, ay = y + 0.62, col = pick(['#7d8186', '#8a867c', '#6f757c']); k.box(ax, ay, 0.30, 0.84, 0.58, 0.34, col, 'SmoothPlastic', { keep: 1 }); if (mid) { k.raw(1, new T.Matrix4().makeRotationY(Math.PI / 2).setPosition(ax - 0.12, ay, 0.47), [0.03, 0.46, 0.46], '#3c4048', 'Metal', { shadow: 0, keep: 1 }); k.box(ax, ay - 0.33, 0.25, 0.9, 0.05, 0.42, '#4a4e56', 'Metal', { shadow: 0 }); if (near) k.box(ax + 0.44, ay + 0.9, 0.1, 0.05, 1.5, 0.05, '#d8d4c8', 'SmoothPlastic', { shadow: 0 }); } }
    } }
  if (k.dist(c0) < 26) for (let i = 0; i <= nb; i += 2 + Math.floor(R() * 2)) { const x = -w / 2 + bw * i + 0.08; if (Math.abs(x) < w / 2 && !hit(x, h / 2, 0.1)) k.cyl(x, 0, 0.12, 0.055, h, '#4f535c', 'Metal', { shadow: 0, keep: 1 }); }
}
const STR = (c) => '#' + new T.Color(c).getHexString();
function awning(k, x, y, z, w, d, drop, C) { const n = Math.max(4, Math.round(w / 0.3)), c = C.map(STR), L = Math.hypot(d, drop), an = Math.atan2(drop, d), f = 'Fabric'; k.tf([x, y - drop / 2, z + d / 2], [an, 0, 0], () => { k.box(0, 0, 0, w, 0.03, L, c[0], f, { keep: 1 }); for (let i = 1; i < n; i += 2) k.box(-w / 2 + (i + 0.5) * w / n, 0, 0, w / n, 0.044, L + 0.01, c[1 % c.length], f, { shadow: 0, keep: 1 }); }); for (let i = 0; i < n; i++) k.box(x - w / 2 + (i + 0.5) * w / n, y - drop - 0.085 - (i % 2) * 0.012, z + d + 0.005, w / n, 0.17 + (i % 2) * 0.024, 0.03, c[i % c.length], f, { shadow: 0, keep: 1 }); k.box(x, y - drop, z + d - 0.03, w, 0.035, 0.035, '#99aaaa', 'Metal', { shadow: 0 }); }
function parasol(k, x, y, z, r, C, H = 2.35, tilt = [0, 0]) { k.cyl(x, y, z, 0.03, H - 0.1, '#c8ccd0', 'Metal', { shadow: 0 }); k.tf([x, y + H, z], [tilt[0], 0, tilt[1]], () => { const n = 8, dr = r * 0.36, P = (i) => [Math.cos(i / n * 6.2832) * r, -dr, Math.sin(i / n * 6.2832) * r]; for (let i = 0; i < n; i++) k.tri([0, 0, 0], P(i + 1), P(i), STR(C[i % C.length]), 'Fabric', 0.03, { keep: 1 }); k.ball(0, 0.03, 0, 0.05, '#dddddd'); }); }
function bulbs(k, a, b, n, sag, col) { const C = (Array.isArray(col) ? col : [col]).map(STR), P = Array.from({ length: n + 1 }, (_, i) => { const t = i / n; return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - sag * 4 * t * (1 - t), a[2] + (b[2] - a[2]) * t]; }); k.tube(P, 0.014, '#15161a', 'SmoothPlastic', { shadow: 0, tol: 0.05, keep: 1 }); P.forEach((p, i) => { if (!i || i === n) return; k.ball(p[0], p[1] - 0.11, p[2], 0.062, C[i % C.length], 'Neon', { shadow: 0, keep: 1 }); }); }
function bungeo(k) { const c = '#c98a45', d = '#8a5426'; k.raw(2, new T.Matrix4().setPosition(0, 0.03, 0), [0.2, 0.07, 0.12], c, 'SmoothPlastic', { shadow: 0, keep: 1 }); k.tf([-0.12, 0.03, 0], [0, 0.7, 0], () => k.box(0, 0, 0, 0.08, 0.035, 0.08, c, 'SmoothPlastic', { shadow: 0, keep: 1 })); k.box(0.02, 0.055, 0, 0.012, 0.025, 0.1, d, 'SmoothPlastic', { shadow: 0 }); k.ball(0.06, 0.055, 0.025, 0.012, '#3a2010', 'SmoothPlastic', { shadow: 0 }); }

export default function () {
  const r = load('neon'), k = new Kit('neon'), R = rng(77); k.path = [[0, 9], [0, -4], [0, -18], [0, -34.6], [10, -34.6], [22, -34.6], [36, -34.6], [52, -34.6]];
  const mats = { ...BASE, 1: 'Concrete', 2: 'Wood', 6: 'Metal', 20: 'Asphalt', 21: 'Brick', 22: 'Neon', 23: 'Neon', 24: 'Fabric', 25: 'Concrete', 26: 'SmoothPlastic', 27: 'Concrete' };
  warehouse(k, r, 'neon'); k.grp = 'Town'; const towers = [], onRoad = (p) => p[2] < 0.45 && p[2] > -18.35 && Math.abs(p[0]) < 34.1;
  // ── 기록된 물건 ──
  let bars = 0;
  for (const p of r.prims) {
    if (p.tag === 'wh') continue; const w = V(...(p.p ?? p.pts?.[0] ?? p.q[0])).applyMatrix4(M4(p.M));
    if (p.m === 26) { const c = parseInt(p.c.slice(5), 16); towers.push([w.x, w.y, w.z, ...p.s, c].map((v) => +v.toFixed(2))); k.box(w.x, w.y, w.z, ...p.s, mix(['#191521', '#1d1826', '#16141f'][c % 3], '#4a2c58', Math.min(0.8, Math.max(0, (Math.hypot(w.x - 22, w.z + 22) - 60) / 230))), 'SmoothPlastic', { shadow: 0, keep: 1 }); continue; }
    if (p.m === 20 && p.k === 'quad' && Math.abs(w.x) > 100) { k.box(15, ST - 0.5, -50, 330, 1, 220, '#1a1b22', 'Asphalt', { shadow: 0, keep: 1 }); continue; }
    if (p.m === 20 && p.k === 'box' && p.p[1] > 10 && p.p[1] < 11.8) { const [x, y, z] = p.p, [a, b, d] = p.s; if (a > 200) { for (const e of [-1, 1]) k.box(e * 82, y, z, 96, b, d, '#22232b', 'Asphalt', { shadow: 0, keep: 1 }); continue; } if (z - d / 2 > -18.4 && a < 80 && Math.abs(x) < 34) continue; } // 큰길과 인도는 아래에서 다시 깐다
    if (p.k === 'box' && p.c === '#4d8f82' && p.s[0] < 0.03) { bars++; if (Math.abs(w.x) > 16 ? bars % 4 : Math.abs(w.x) > 9 ? bars % 2 : 0) continue; }
    prim(k, p, mats, (q) => {
      if (p.m === 20) { q.c = p.k === 'quad' ? mul(q.c, 0.9) : mul(q.c, 1.15); q.o.shadow = 0; q.o.keep = 1; if (p.k === 'box') q.mat = 'Pavement'; if (p.k === 'quad') q.mat = 'SmoothPlastic'; if (p.k === 'lathe') { q.mat = 'SmoothPlastic'; if (Math.round(p.p[0] / 0.23) % 1) return false; } }
      if (p.m === 22) { q.c = mul(q.c, 0.62); q.o.shadow = 0; q.o.keep = 1; }
      if (p.m === 23) { q.o.shadow = 0; q.o.keep = k.dist(w) < 40; }
      if (p.m === 21 || p.m === 27) { q.o.keep = 1; q.o.shadow = 0; q.c = mul(q.c, 0.8); }
      if (p.m === 1) q.o.shadow = 0;
      if (p.m === 11 && p.k === 'box' && Math.max(...p.s) > 2) q.o.keep = 1;
      if (p.m === 15) { q.o.shadow = 0; if (p.k === 'quad') { if (R() < 0.7) return false; const a = V(...p.q[0]), c = V(...p.q[2]); k.abs(p.M, () => k.bar(a.toArray(), c.toArray(), 0.07, 0.012, p.c, 'LeafyGrass', { shadow: 0, keep: 1 })); return false; } }
      if (p.k === 'tube' && p.m === 0) { q.o.shadow = 0; if (R() < 0.45) return false; }
      if (p.m === 25) { q.o.keep = 1; q.c = '#2c6e4b'; }
    });
  }
  // ── 건물 앞면 ──
  const spots = r.signs.map((s) => V(...s.p).applyMatrix4(M4(s.M)));
  for (const it of r.items) { if (it.tag === 'wh') continue; const a = it.a; k.abs(it.M, () => { if (it.k === 'facade') facade(k, a[0], a[1], R, a[3], spots); else if (it.k === 'awning') awning(k, ...a); else if (it.k === 'parasol') parasol(k, ...a); else if (it.k === 'bulbs') bulbs(k, ...a.slice(0, 5)); else if (it.k === 'bungeo') bungeo(k); }); }
  // ── 간판 ──
  k.grp = 'Signs'; let guis = 0;
  for (const s of r.signs) { const m = M4(s.M), c = V(...s.p).applyMatrix4(m), n = V(0, 0, 1).transformDirection(m), D = k.dist(c), q = k.nearest(c), toward = (q[0] - c.x) * n.x + (9 + q[1] - c.z) * n.z; if (D > 16 && toward < 0) continue;
    k.abs(s.M, () => { const base = s.r.st === 'box' ? s.r.o?.bg || '#fff3d8' : STR(s.r.col), L = new T.Matrix4().setPosition(s.p[0], s.p[1], s.p[2] - 0.015); if (D > 34) { k.raw(0, L, [s.w, s.h, 0.04], s.r.st === 'box' ? mul(base, 0.8) : '#0a0b12', s.r.st === 'box' ? 'Neon' : 'SmoothPlastic', { shadow: 0, keep: 1 }); if (s.r.st === 'box') k.box(s.p[0], s.p[1], s.p[2] + 0.02, s.w * 0.5, s.h * 0.72, 0.03, mul(s.r.col, 0.8), 'SmoothPlastic', { shadow: 0, keep: 1 }); else { const v = s.r.o?.v, n2 = v ? [...s.r.t].length : 1; for (let i = 0; i < n2; i++) k.box(s.p[0], s.p[1] + (v ? (i - (n2 - 1) / 2) * s.h * 0.9 / n2 : 0), s.p[2] + 0.02, s.w * 0.55, v ? s.h * 0.55 / n2 : s.h * 0.45, 0.03, base, 'Neon', { shadow: 0, keep: 1 }); } return; }
      guis++; k.node('Part', 'Sign', L, { Size: [s.w, s.h, 0.03], Color: s.r.st === 'box' ? mul(base, 0.5) : '#0a0b12', CastShadow: false }, [face(s)], s.fl > 0 ? { t: ['Flicker'], a: { Seed: s.fl } } : {}); }); }
  // ── 젖은 길: 거꾸로 선 불빛 위에 비치는 바닥을 덮는다 ──
  k.grp = 'Road'; k.box(0, (ST + 11.9) / 2, -18.45, 68.4, 11.9 - ST, 0.2, '#0b0a12', 'SmoothPlastic', { shadow: 0, keep: 1 }); k.box(0, ST + 0.1, -9, 68.4, 0.2, 19, '#0b0a12', 'SmoothPlastic', { shadow: 0, keep: 1 }); for (const e of [-1, 1]) k.box(e * 34.15, 7.5, -9, 0.2, 9, 19, '#0b0a12', 'SmoothPlastic', { shadow: 0, keep: 1 }); k.box(0, 7.5, 0.35, 68.4, 8.8, 0.15, '#0b0a12', 'SmoothPlastic', { shadow: 0, keep: 1 });
  k.grp = 'Floor'; for (const [x0, x1, z0, z1, c] of [[-34, 34, -17.4, -4.6, '#1f2028'], [-34, 34, -4.6, 0.4, '#5a5b64'], [-34, 34, -18.35, -17.4, '#5a5b64']]) k.box((x0 + x1) / 2, 11.98, (z0 + z1) / 2, x1 - x0, 0.04, z1 - z0, c, 'Asphalt', { t: 0.2, shadow: 0, keep: 1 });
  k.grp = 'Road'; for (const z of [-4.6, -17.4]) k.box(0, 11.97, z, 68, 0.07, 0.16, '#7b7d86', 'Concrete', { shadow: 0, keep: 1 });
  const smears = [], E = V(0, 16.8, -2.5), ZW = -18.3, smear = (c, w, h, col, g = 1) => { // 벽 앞에 눌러 붙인 거꾸로 선 빛. 위아래로 길게 번진다
    const m = V(c.x, 24 - c.y, c.z), t = m.z < ZW + 0.1 ? (E.z - ZW) / (E.z - m.z) : 1, p = E.clone().addScaledVector(m.clone().sub(E), t); if (Math.abs(p.x) > 33.8 || p.y < ST + 0.4 || p.y > 11.7) return; w = Math.max(0.16, w * t); h = Math.max(0.5, h * t * 1.35 + 0.7); smears.push([p.x, p.y, t < 1 ? ZW : p.z, w, h].map((v) => +v.toFixed(3)).concat(STR(col).slice(1), +g.toFixed(2))); k.grp = 'Smear'; const N = h > 2 ? 9 : 5; for (let i = 0; i < N; i++) { const u = (i + 0.5) / N * 2 - 1, a = Math.exp(-u * u * 2.6) * g, y = p.y + u * h / 2; if (y > 11.85 || y < ST + 0.3 || a < 0.05) continue; k.box(p.x + (i % 2 ? 0.02 : -0.02) * w, y, (t < 1 ? ZW : p.z) + 0.004 * i, w * (0.72 + 0.36 * (1 - u * u)), h / N + 0.01, 0.05, mul(col, Math.min(1, a)), 'Neon', { shadow: 0, keep: 1 }); } };
  for (const s of r.signs) { const m = M4(s.M), c = V(...s.p).applyMatrix4(m), n = V(0, 0, 1).transformDirection(m); if (c.z < -46 || c.z > -17 || Math.abs(c.x) > 34) continue; const base = s.r.st === 'box' ? s.r.o?.bg || '#fff3d8' : STR(s.r.col); if (n.z > 0.5) smear(c, s.w * 0.92, s.h, base, s.r.st === 'box' ? 0.55 : 0.8); else if (n.x > 0.5 && c.z > -18.6) smear(V(c.x, c.y, -18.0), 0.5, s.h, base, 0.6); }
  for (const p of r.prims) { if (p.tag === 'wh') continue; if (p.m === 22 && p.k === 'box') { const c = V(...p.p).applyMatrix4(M4(p.M)); if (c.z > -18.5 && c.z < -17.8 && Math.abs(c.x) < 34) smear(c, p.s[0] * 0.9, p.s[1] * 0.8, p.c, 0.42); } if (p.m === 23 && p.k === 'lathe') { const c = V(...p.p).applyMatrix4(M4(p.M)); if (c.y > 11.9 && c.y < 20 && c.z > -30 && c.z < -1 && Math.abs(c.x) < 12) smear(c, 0.24, 1.1, p.c, 0.9); } }
  for (const e of [-1, 1]) smear(V(e * 3.3, 14.9, -17.2), 0.3, 1.4, '#ff2a1c', 1);
  // 모퉁이·육교·승강장: 바닥에 누운 불빛 자국 위로 비치는 판
  k.grp = 'Sheen'; const streak = (x, z, w, l, col, ry = 0, g = 1, y = 11.6) => k.at(x, y, z, ry, () => { for (let i = 0; i < 6; i++) { const q = 1 - i / 6; k.box(0, i * 0.012, 0, w * q, 0.01, l * q, mul(col, g * (0.10 + 0.9 * ((i + 1) / 6) ** 2.2)), 'Neon', { shadow: 0, keep: 1 }); } });
  void streak;
  // ── 등불: 가까운 불빛끼리 묶는다 ──
  k.grp = 'Lights'; const cl = []; for (const l of r.lights) { const q = l.sign !== undefined ? r.signs[l.sign] : null, p = q ? V(q.p[0], q.p[1], q.p[2] + 0.9).applyMatrix4(M4(q.M)) : V(...l.p); let c = l.c; if (q) { const cc = new T.Color(q.r.st === 'box' ? q.r.o?.bg || '#fff3d8' : q.r.col), a = Math.sqrt(q.w * q.h); c = [cc.r, cc.g, cc.b].map((v) => v * a * (q.r.st === 'box' ? 1.5 : 2.1)); } if (k.dist(p) > 25) continue; const lum = Math.max(...c); let b = null, bd = 1e9; for (const o of cl) { const d = o.p.clone().divideScalar(o.w).distanceTo(p); if (d < bd) { bd = d; b = o; } } if (b && bd < (k.dist(p) < 9 ? 3.6 : 6)) { b.p.addScaledVector(p, lum); b.w += lum; b.c = b.c.map((v, i) => v + c[i]); } else cl.push({ p: p.clone().multiplyScalar(lum), w: lum, c: [...c] }); }
  for (const o of cl) { const p = o.p.divideScalar(o.w), m = Math.max(...o.c), c = new T.Color(...o.c.map((v) => v / m)); k.light(p.x, p.y, p.z, '#' + c.getHexString(), Math.min(14, 7 + Math.sqrt(m) * 1.9), Math.min(6.5, 1.5 + Math.sqrt(m) * 1.25)); }
  // 도시의 붉은 보랏빛 하늘 언저리
  k.grp = 'Glow'; for (let i = 0; i < 28; i++) for (let j = 0; j < 9; j++) { const a = i / 28 * 6.2832, rr = 292 + j * 0.4; k.at(22 + Math.cos(a) * rr, 0, -22 + Math.sin(a) * rr, -a, () => k.box(0, -6 + j * 13 + 6.5, 0, 0.6, 13.1, 67, mix('#50305e', '#0d0b1a', (j / 8) ** 0.75), 'Neon', { shadow: 0, keep: 1 })); }
  k.plants = { near: [[0, 0]], towers, smears }; console.log('간판', guis, '등', cl.length); return k;
}

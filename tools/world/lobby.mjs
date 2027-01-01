// 흐물택배 광장: 바닷가 섬 위의 본사, 대회장 문, 시상대, 물건 창고, 순위판, 젤리 가게, 부두와 등대.
// 문과 가게의 흐물이, 만국기와 애드벌룬은 각자 화면이 빚는다(client/view/Plaza). 여기에는 부딪히는 몸과 자리만 둔다.
import { Kit, T, rng, mix, mul } from './kit.mjs';
import { house, pot, tank, windowUnit } from './common.mjs';
const { PI, sin, cos, hypot, atan2, max, min, abs } = Math, M4 = () => new T.Matrix4();
const sm = (a, b, x) => { const t = max(0, min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
// 섬의 높이 (server/Land.luau 의 BUILD.Lobby 와 같은 식)
export function H(x, z) {
  const zz = z < 0 ? z * 0.72 : z, a = atan2(z, x), hd = hypot(x - 35, z + 13); let d = hypot(x, zz) - sin(3 * a + 1) * 1.8 - sin(5 * a + 4) * 1.2 - 11 * sm(15, 4, hd);
  let y = -0.5 + 0.55 * sm(21.5, 24, d) - 0.65 * sm(24, 30, d) - 2.0 * sm(30, 38, d) - 4.6 * sm(38, 50, d); y += 5.5 * sm(25, 37, -z) * (1 - sm(18, 36, abs(x))) * (1 - sm(34, 42, d)) + 3.0 * sm(9, 3.5, hd);
  const p = max(hypot(x, z) - 20.6, 0), q = hypot(max(abs(x) - 13.8, 0), max(z + 16, -26 - z, 0)), k = 1 - sm(0, 1.2, min(p, q)); return y + (-0.5 - y) * k;
}
const FONT = (w = 'Heavy') => ({ font: ['rbxasset://fonts/families/BuilderSans.json', w] });
const px = (x, y, w, h) => ({ Position: { u2: [0, x, 0, y] }, Size: { u2: [0, w, 0, h] } });
const el = (c, n, p, k = []) => ({ c, n, p, k });
const fr = (x, y, w, h, col, k = [], p = {}, n = 'F') => el('Frame', n, { BorderSizePixel: 0, ...px(x, y, w, h), BackgroundColor3: col, ...p }, k);
const round = (r) => el('UICorner', 'C', { CornerRadius: { ud: [0, r] } });
const stroke = (col, th) => el('UIStroke', 'S', { Color: col, Thickness: th, LineJoinMode: { e: 'LineJoinMode', v: 'Round' } });
const grad = (stops, rot = 90) => el('UIGradient', 'G', { Rotation: rot, Color: { cs: stops } });
const tx = (t, x, y, w, h, size, col, o = {}, n = 'T') => el('TextLabel', n, { BackgroundTransparency: 1, BorderSizePixel: 0, ...px(x, y, w, h), Text: t, TextSize: size, FontFace: FONT(o.w), TextColor3: col, ...(o.left ? { TextXAlignment: { e: 'TextXAlignment', v: 'Left' } } : o.right ? { TextXAlignment: { e: 'TextXAlignment', v: 'Right' } } : {}), ...(o.p || {}) }, o.k || []);
const gui = (w, h, kids, o = {}) => el('SurfaceGui', 'Gui', { Face: { e: 'NormalId', v: 'Back' }, SizingMode: { e: 'SurfaceGuiSizingMode', v: 'FixedSize' }, CanvasSize: { v2: [Math.round(w), Math.round(h)] }, LightInfluence: o.li ?? 0.85, Brightness: o.b ?? 1, MaxDistance: o.dist ?? 600, ClipsDescendants: true }, kids);
const INK = '#2b1a14', CREAM = '#fff7e6', RED = '#e8392b', BLUE = '#1f8ff0', GOLD = '#ffc628';

export default function () {
  const k = new Kit('Lobby'), R = rng(5); k.path = null;
  const K = (o) => ({ keep: 1, ...o });
  // ── 바닥 ──
  k.grp = 'Base'; k.cyl(0, -1.4, 0, 20.4, 1.388, '#c9b892', 'Concrete', { shadow: 0 }); k.box(0, -0.7, -21, 27.4, 1.4, 9.6, '#cfc4ae', 'Concrete', { shadow: 0 });
  // 광장 둘레: 낮은 돌담과 꽃밭. 남쪽(부두) 서쪽(모래밭) 동쪽(등대)은 터 둔다
  k.grp = 'Edge'; const open = [[PI / 2, 0.17], [PI, 0.24], [-0.36, 0.13]]; // [방향, 반각]
  for (let i = 0; i < 64; i++) {
    const a = (i + 0.5) / 64 * 2 * PI, x = cos(a) * 19.9, z = sin(a) * 19.9; if (z < -14.4 && abs(x) < 14.4) continue; if (open.some(([b, w]) => abs(atan2(sin(a - b), cos(a - b))) < w)) continue;
    k.at(x, 0, z, -a - PI / 2, () => { k.box(0, 0.1, 0.36, 1.99, 0.56, 0.26, '#e6dcc6', 'Concrete'); k.box(0, 0.4, 0.36, 2.0, 0.08, 0.36, '#f6efdd', 'Concrete'); k.box(0, 0.12, -0.12, 1.96, 0.36, 0.8, '#6b4a34', 'Ground', { shadow: 0 });
      const c = ['#ff6f8f', '#ffd34f', '#ffffff', '#ff9a4a', '#b98cff'][Math.floor(i / 3) % 5]; for (let j = 0; j < 5; j++) { const X = -0.8 + j * 0.4 + (R() - 0.5) * 0.16, Z = -0.12 + (R() - 0.5) * 0.4; k.ball(X, 0.36 + R() * 0.05, Z, 0.2 + R() * 0.06, ['#4f8f3a', '#5da045', '#3f7f38'][j % 3], 'LeafyGrass'); if (j % 2 === 0 || R() < 0.5) for (let q = 0; q < 2; q++) k.ball(X + (R() - 0.5) * 0.3, 0.58 + R() * 0.07, Z + (R() - 0.5) * 0.36, 0.065, c, 'SmoothPlastic', { shadow: 0 }); } });
  }
  // 드나드는 길목의 기둥
  for (const [b, w] of open) for (const s of [-1, 1]) { const a = b + s * (w - 0.01), x = cos(a) * 19.6, z = sin(a) * 19.6; k.box(x, 0.55, z, 0.62, 1.1, 0.62, '#e6dcc6', 'Concrete'); k.box(x, 1.15, z, 0.78, 0.12, 0.78, '#f6efdd', 'Concrete'); k.ball(x, 1.5, z, 0.3, s > 0 ? '#ff5a4c' : '#3a9bff', 'SmoothPlastic', { refl: 0.08 }); }

  hq(k, R); gates(k); shop(k); depot(k); poles(k); boards(k); street(k, R); pier(k, R); lighthouse(k, R);
  // ── 뒷동네 집들 ──
  k.grp = 'Houses'; k.path = [[0, 0], [0, -2]]; k.nearest = (p) => [p.x, p.z]; // 섬을 돌아다닐 수 있으니 뒷벽도 비우지 않는다
  const roofs = ['#d9603f', '#e0793f', '#c8503a', '#3f8f86', '#d9603f', '#4a7fb0'], walls = ['#fbf0da', '#ffe2c4', '#f6d3c4', '#dfeee6', '#fff6e0', '#e6ecf6'];
  [[-20.5, -21.5, 5.4, 5.0, 2, 0.35], [21.5, -22.5, 5.6, 5.2, 2, -0.3], [-13.2, -33.5, 5.2, 4.8, 2, 0.12], [-4.6, -35.5, 5.8, 5, 2, 0], [5.4, -34.6, 5.2, 4.8, 3, -0.06], [14.2, -33.2, 5.6, 5, 2, -0.2], [-25.4, -12.8, 4.8, 4.6, 1, 0.95]].forEach(([x, z, w, d, fl, ry], i) => house(k, { x, y: H(x, z) + 0.12, z, w, d, floors: fl, wall: walls[i % 6], roof: roofs[i % 6], gable: i % 3 !== 1 ? roofs[i % 6] : 0, base: 2.6, ry, door: 0 }, R));
  k.path = null;
  // ── 시작 자리 ──
  k.grp = ''; k.node('SpawnLocation', 'Spawn', M4().setPosition(0, 0.03, 12.5), { Size: [4, 0.06, 4], Transparency: 1, CanCollide: true, CastShadow: false, Duration: 0, Neutral: true });
  const tr = []; for (let i = 0; i < 40; i++) { const a = R() * 2 * PI, r = 23 + R() * 9, x = cos(a) * r, z = sin(a) * r * (z0(a) ? 1.25 : 1); const y = H(x, z); if (y < -0.35 || hq0(x, z) || hypot(x - 35, z + 13) < 8 || abs(atan2(sin(a - PI / 2), cos(a - PI / 2))) < 0.2) continue; if (tr.some((t) => hypot(t[1] - x, t[3] - z) < 3.6)) continue; tr.push([i % 5 === 4 ? 'broad' : 'cherry', +x.toFixed(2), +(y - 0.05).toFixed(2), +z.toFixed(2), +(0.8 + R() * 0.35).toFixed(2), i]); }
  for (const [x, z, kd, s] of [[-9, -31, 'pine', 0.85], [0.4, -31.5, 'cherry', 1], [9.8, -31, 'broad', 1.05], [-17.6, -29, 'pine', 0.95], [18.8, -28.6, 'pine', 0.9], [-0.4, -40, 'pine', 1.1], [9, -40, 'pine', 1.2], [-9.5, -39.5, 'broad', 1.2], [17, -39, 'cherry', 1.1], [-18, -38, 'cherry', 1.1], [29, -16, 'pine', 0.8]]) tr.push([kd, x, +(H(x, z) - 0.05).toFixed(2), z, s, tr.length]);
  const bs = []; for (let i = 0; i < 340; i++) { const a = R() * 2 * PI, r = 21.8 + R() * 13, x = cos(a) * r, z = sin(a) * r * (sin(a) < 0 ? 1.3 : 1), y = H(x, z); if (y < -0.6 || hq0(x, z) || abs(atan2(sin(a - PI / 2), cos(a - PI / 2))) < 0.13) continue; bs.push([+x.toFixed(2), +y.toFixed(2), +z.toFixed(2), +(0.35 + R() * 0.4).toFixed(2), +R().toFixed(2)]); }
  const rk = []; for (let i = 0; i < 60; i++) { const a = R() * 2 * PI, r = 33 + R() * 7, x = cos(a) * r, z = sin(a) * r * (sin(a) < 0 ? 1.3 : 1), y = H(x, z), s = 0.3 + R() * R() * 1.5; if (y > -0.7 || y < -4) continue; rk.push([+x.toFixed(2), +(y + s * 0.15).toFixed(2), +z.toFixed(2), +(s * (0.8 + R() * 0.5)).toFixed(2), +(s * 0.7).toFixed(2), +(s * (0.8 + R() * 0.5)).toFixed(2), mix('#b9ab98', '#94897c', R())]); }
  for (let i = 0; i < 26; i++) { const a = i / 26 * 2 * PI, r = 5.6 + R() * 2.4, x = 35 + cos(a) * r, z = -13 + sin(a) * r, s = 0.9 + R() * 1.3; rk.push([+x.toFixed(2), +(H(x, z) + 0.1).toFixed(2), +z.toFixed(2), +s.toFixed(2), +(s * 0.8).toFixed(2), +(s * 1.1).toFixed(2), mix('#b9ab98', '#94897c', R())]); }
  k.plants = { near: [[0, 12], [0, 0], [-16, 0], [16, 0], [0, -20], [0, 26]], trees: tr, bushes: bs, rocks: rk };
  return k;
}
const z0 = (a) => sin(a) < 0, hq0 = (x, z) => abs(x) < 16 && z < -14 && z > -28;

const parcel = (k, x, y, z, w, h, d, ry = 0, c = '#cf9a62') => k.at(x, y, z, ry, () => { k.box(0, h / 2, 0, w, h, d, c, 'Cardboard'); k.box(0, h / 2, 0, w * 0.16, h + 0.012, d + 0.012, '#f0dcb0', 'SmoothPlastic', { shadow: 0 }); k.box(w * 0.26, h * 0.62, d / 2 + 0.004, w * 0.28, h * 0.26, 0.012, '#fbf8f0', 'SmoothPlastic', { shadow: 0 }); });
function awning(k, x, y, z, w, dep, drop, c = '#e8463a', n = Math.round(w / 0.5)) { const l = hypot(dep, drop), a = atan2(drop, dep), sw = w / n; for (let i = 0; i < n; i++) { const X = x - w / 2 + sw * (i + 0.5), cc = i % 2 ? '#fff8ea' : c; k.tf([X, y - drop / 2, z + dep / 2], [a, 0, 0], () => k.box(0, 0, 0, sw, 0.07, l, cc, 'Fabric')); k.box(X, y - drop - 0.13, z + dep - 0.02, sw, 0.26, 0.05, cc, 'Fabric'); k.raw(1, M4().makeRotationY(PI / 2).setPosition(X, y - drop - 0.26, z + dep - 0.02), [0.05, sw * 0.98, sw * 0.98], cc, 'Fabric', { shadow: 0 }); } }

function hq(k, R) {
  const W = 26, F = -17, D = 8, HT = 6.3, wall = '#f8ecd2', dado = '#3f9d8a', trim = '#fffaf0'; k.grp = 'HQ';
  const wl = (x0, x1, y0, y1) => k.box((x0 + x1) / 2, (y0 + y1) / 2, F - 0.2, x1 - x0, y1 - y0, 0.4, wall, 'Plaster');
  wl(-W / 2, -3, 0, HT); wl(3, W / 2, 0, HT); wl(-3, 3, 3.5, HT); for (const s of [-1, 1]) k.box(s * (W / 2 - 0.2), HT / 2, F - D / 2, 0.4, HT, D, wall, 'Plaster'); k.box(0, HT / 2, F - D + 0.2, W, HT, 0.4, wall, 'Plaster'); k.box(0, HT - 0.1, F - D / 2, W - 0.4, 0.2, D - 0.4, '#a9b4b2', 'Concrete');
  for (const s of [-1, 1]) { k.box(s * 8, 0.62, F + 0.03, 9.9, 1.0, 0.12, dado, 'SmoothPlastic'); k.box(s * 8, 1.16, F + 0.05, 10, 0.1, 0.18, trim); k.box(s * 8, 0.1, F + 0.08, 10, 0.24, 0.26, '#b7ad9c', 'Concrete'); }
  for (const x of [-12.75, -7.6, 7.6, 12.75]) { k.box(x, HT / 2, F + 0.06, 0.52, HT, 0.36, trim); k.box(x, 0.3, F + 0.1, 0.66, 0.6, 0.5, '#cfc5b2', 'Concrete'); }
  k.box(0, HT + 0.12, F - D / 2, W + 0.9, 0.26, D + 0.9, trim); k.box(0, HT + 0.36, F + 0.18, W + 0.6, 0.26, 0.3, '#e2543f'); k.box(0, HT + 0.62, F + 0.1, W + 0.3, 0.3, 0.3, trim); for (const s of [-1, 1]) k.box(s * (W / 2 + 0.1), HT + 0.5, F - D / 2, 0.3, 0.5, D, trim); k.box(0, HT + 0.5, F - D - 0.1, W + 0.3, 0.5, 0.3, trim);
  for (let i = 0; i < 27; i++) k.box(-W / 2 + (i + 0.5) * W / 27, HT - 0.16, F + 0.16, 0.34, 0.24, 0.28, trim, 'SmoothPlastic', { shadow: 0 });
  // 가운데 하역장: 활짝 열린 셔터와 안쪽 선반
  k.haz(-3.16, 1.75, F + 0.1, 0.32, 3.5, 0.5, { step: 0.5 }); k.haz(3.16, 1.75, F + 0.1, 0.32, 3.5, 0.5, { step: 0.5 }); k.haz(0, 3.62, F + 0.1, 6.64, 0.32, 0.5, { step: 0.5 }); k.box(0, 3.3, F - 0.12, 6, 0.5, 0.2, '#8f9aa0', 'CorrodedMetal' && 'Metal'); for (let i = 0; i < 3; i++) k.box(0, 3.12 + i * 0.16, F + 0.0, 6, 0.05, 0.05, '#b9c2c6', 'Metal', { shadow: 0 });
  k.box(0, 0.012, F - 2.2, 6.3, 0.03, 4.4, '#d8d0bf', 'Concrete', { shadow: 0 }); k.box(0, 1.75, F - 4.5, 6.4, 3.6, 0.2, '#f1dfb8', 'Plaster'); for (const s of [-1, 1]) k.box(s * 3.2, 1.75, F - 2.4, 0.2, 3.6, 4.2, '#f1dfb8', 'Plaster'); k.box(0, 3.55, F - 2.4, 6.4, 0.1, 4.2, '#e6d3aa', 'Plaster');
  for (let j = 0; j < 3; j++) { k.box(0, 0.75 + j * 0.95, F - 4.05, 6, 0.08, 0.8, '#9a6b41', 'WoodPlanks'); let x = -2.8; while (x < 2.5) { const w = 0.45 + R() * 0.55, h = 0.35 + R() * 0.42; if (x + w > 2.9) break; parcel(k, x + w / 2, 0.79 + j * 0.95, F - 4.05, w, h, 0.55, (R() - 0.5) * 0.16, mix('#d9a56b', '#b9824c', R())); x += w + 0.06 + R() * 0.2; } } for (const s of [-1, 0, 1]) k.box(s * 2.96, 1.4, F - 4.05, 0.1, 2.8, 0.8, '#7f5634', 'Wood');
  // 줄지어 나오는 물건: 흐르는 건 화면이 맡고 여기엔 롤러만
  k.box(0, 0.42, F - 0.6, 1.5, 0.12, 6.0, '#3c444c', 'DiamondPlate'); for (const s of [-1, 1]) { k.box(s * 0.8, 0.46, F - 0.6, 0.12, 0.26, 6.0, GOLD); for (const z of [-3.2, -0.2, 2.1]) k.box(s * 0.74, 0.2, F + z, 0.12, 0.42, 0.12, '#7d868c', 'Metal'); } for (let i = 0; i < 15; i++) k.raw(1, M4().setPosition(0, 0.46, F - 3.4 + i * 0.4), [1.46, 0.16, 0.16], '#aab3b8', 'Metal', { shadow: 0 });
  k.at(0, 0, F + 3.4, 0, () => { for (const s of [-1, 1]) { k.box(s * 0.95, 0.55, 0, 0.1, 0.9, 1.5, '#2f86d8'); k.box(0, 0.55, s * 0.75, 2.0, 0.9, 0.1, '#2f86d8'); } k.box(0, 0.14, 0, 1.9, 0.08, 1.5, '#23679f'); for (const s of [-1, 1]) { k.box(s * 0.95, 1.02, 0, 0.16, 0.08, 1.62, '#fffaf0'); k.box(0, 1.02, s * 0.75, 2.06, 0.08, 0.16, '#fffaf0'); } for (const a of [-0.7, 0.7]) for (const b of [-0.5, 0.5]) k.raw(1, M4().makeRotationY(0).setPosition(a, 0.1, b), [0.1, 0.22, 0.22], '#2a2a2e', 'SmoothPlastic'); const w = 340, h = 130; k.node('Part', 'Bin', M4().setPosition(0, 0.58, 0.81), { Size: [1.6, 0.6, 0.02], Color: '#2f86d8', CastShadow: false }, [gui(w, h, [fr(0, 0, w, h, '#2f86d8'), tx('오늘 배달', 0, -4, w, h, 74, '#ffffff')], { dist: 260 })]); });
  k.light(0, 2.9, F - 2.2, '#ffd9a0', 6, 1.0); for (const s of [-1, 1]) { k.cyl(s * 1.8, 2.75, F - 1.8, 0.03, 0.75, '#3a3a3a'); k.cyl(s * 1.8, 2.6, F - 1.8, 0.32, 0.16, '#e2543f'); k.ball(s * 1.8, 2.56, F - 1.8, 0.14, '#ffe9b8', 'Neon', { shadow: 0 }); }
  awning(k, 0, 6.28, F + 0.1, 7.2, 0.75, 0.3);
  // 양쪽 날개: 창과 차양, 화분
  for (const s of [-1, 1]) for (const x of [9.05, 11.3]) for (const y of [2.35, 4.75]) { k.at(s * x, y, F + 0.02, 0, () => { windowUnit(k, 1.35, 1.45, R); k.box(0, -0.86, 0.3, 1.5, 0.1, 0.42, trim); for (let i = 0; i < 4; i++) { k.ball(-0.5 + i * 0.33, -0.62, 0.32, 0.17, ['#4f8f3a', '#5da045'][i % 2], 'LeafyGrass'); k.ball(-0.5 + i * 0.33, -0.48, 0.4, 0.07, ['#ff6f8f', '#ffd34f', '#fff', '#ff9a4a'][i], 'SmoothPlastic', { shadow: 0 }); } }); awning(k, s * x, y + 1.18, F + 0.08, 1.75, 0.62, 0.3, s < 0 ? '#e8463a' : '#2f86d8', 5); }
  for (const s of [-1, 1]) for (const z of [-19, -21.1, -23.2]) for (const y of [2.35, 4.75]) k.at(s * W / 2, y, z, s * PI / 2, () => windowUnit(k, 1.1, 1.3, R)); for (const x of [-10, -6, -2, 2, 6, 10]) k.at(x, 4.6, F - D, PI, () => windowUnit(k, 1.2, 1.3, R)); for (const s of [-1, 1]) { k.box(s * (W / 2 + 0.03), 0.62, F - D / 2, 0.1, 1.0, D, dado); k.box(s * (W / 2 + 0.05), 1.16, F - D / 2, 0.14, 0.1, D + 0.1, trim); } k.box(0, 0.62, F - D - 0.03, W, 1.0, 0.1, dado); k.box(0, 1.35, F - D - 0.05, 1.7, 2.7, 0.14, trim); k.box(0, 1.3, F - D - 0.09, 1.4, 2.5, 0.12, '#2f86d8');
  // 옥상
  tank(k, 10, HT + 0.26, F - 4.6, R); k.box(-9.4, HT + 1.1, F - 4.4, 3, 1.8, 2.6, mix(wall, '#ffffff', 0.2), 'Plaster'); k.box(-9.4, HT + 2.06, F - 4.4, 3.4, 0.16, 3, '#e2543f'); k.box(-9.4, HT + 1.0, F - 3.06, 0.8, 1.5, 0.08, dado); for (let i = 0; i < 4; i++) parcel(k, 6.4 + (i % 2) * 0.9 - 0.4 * (i > 1), HT + 0.26 + (i > 2 ? 0.7 : 0), F - 5.6 + (i > 1 ? 1 : 0), 0.8, 0.7, 0.75, i * 0.4);
  // 큰 간판: 뽑기 기계를 닮은 빨간 상자, 둘레 전구는 두 줄로 나눠 번갈아 켠다
  const SY = HT + 2.55, SW = 13, SH = 3.0; for (const x of [-5.4, -1.8, 1.8, 5.4]) k.box(x, HT + 0.7, F - 0.5, 0.26, 1.2, 0.26, '#7d868c', 'Metal'); for (const s of [-1, 1]) k.bar([s * 4.6, HT + 0.3, F - 2.6], [s * 4.6, SY + 0.4, F - 0.8], 0.16, 0.16, '#7d868c', 'Metal');
  k.box(0, SY, F - 0.4, SW, SH, 0.8, '#d9281c'); k.box(0, SY, F - 0.02, SW - 0.95, SH - 0.95, 0.16, '#f2a516'); for (const s of [-1, 1]) { k.box(0, SY + s * (SH / 2 + 0.05), F - 0.4, SW + 0.24, 0.18, 0.96, '#ffb81f'); k.box(s * (SW / 2 + 0.05), SY, F - 0.4, 0.18, SH + 0.28, 0.96, '#ffb81f'); }
  const bulbs = []; const nx = 26, ny = 6, hx = SW / 2 - 0.235, hy = SH / 2 - 0.235; for (let i = 0; i <= nx; i++) for (const s of [-1, 1]) bulbs.push([-hx + 2 * hx * i / nx, s * hy, i + (s > 0 ? 0 : 1)]); for (let i = 1; i < ny; i++) for (const s of [-1, 1]) bulbs.push([s * hx, -hy + 2 * hy * i / ny, i + (s > 0 ? nx : 1)]);
  for (const [x, y, i] of bulbs) k.ball(x, SY + y, F + 0.03, 0.115, '#fff0c0', 'Neon', { shadow: 0, g: i % 2 ? 'BulbA' : 'BulbB' });
  const gw = 1180, gh = Math.round(1180 * (SH - 1.15) / (SW - 1.15)); k.node('Part', 'Sign', M4().setPosition(0, SY, F + 0.09), { Size: [SW - 1.15, SH - 1.15, 0.08], Color: '#fff2d2', CastShadow: false }, [gui(gw, gh, [fr(0, 0, gw, gh, '#ffffff', [grad([[0, '#ffe3a6'], [0.5, '#fffbee'], [1, '#ffdf9c']])]), tx('흐물 배달', 0, -6, gw, gh, 166, RED, { k: [stroke('#fffdf6', 16)] }), tx('흐물 배달', 0, -6, gw, gh, 166, RED, { k: [stroke(INK, 7)] }), tx('흐물 배달', 0, -10, gw, gh, 166, '#ff4a38')], { li: 0.25, b: 1.15, dist: 1200 })]);
  k.box(0, SY + SH / 2 + 0.3, F - 0.4, 4.6, 0.34, 1.0, '#fff8ea'); k.box(0, SY + SH / 2 + 0.52, F - 0.4, 4.2, 0.14, 0.9, '#ffb81f'); // 동상 받침
  k.node('Part', 'Statue', M4().setPosition(0, SY + SH / 2 + 0.6, F - 0.4), { Size: [0.2, 0.05, 0.2], Transparency: 1, CastShadow: false });
}

// 대회장 문과 시상대 자리: 부딪히는 투명한 벽. 모습은 화면이 빚는다
export const GATE = [-9.2, -8.8, 0.56], PODIUM = [9.5, -8.9, -0.56];
const node = (k, n, x, y, z, w, h, d, o = {}, t) => k.node('Part', n, M4().setPosition(x, y, z), { Size: [w, h, d], Transparency: 1, CastShadow: false, ...o }, [], t ? { t: [t] } : undefined);
function gates(k) {
  const wall = (x, y, z, w, h, d) => node(k, 'Wall', x, y, z, w, h, d, { CanCollide: true });
  k.grp = 'Gate'; k.at(GATE[0], 0, GATE[1], GATE[2], () => { for (const s of [-1, 1]) wall(s * 2.2, 1.6, -0.2, 1.7, 3.2, 2.2); wall(0, 4.0, -0.2, 6, 2.2, 2.2); wall(0, 1.6, -1.35, 6, 3.2, 0.3); node(k, 'Spot', 0, 0, 0, 0.2, 0.05, 0.2, {}, 'ContestGate'); node(k, 'Zone', 0, 1.3, 0.1, 2.3, 2.6, 1.5, {}, 'GateZone'); });
  k.grp = 'Podium'; k.at(PODIUM[0], 0, PODIUM[1], PODIUM[2], () => { wall(0, 0.75, -0.2, 2.3, 1.5, 2.3); wall(-2.55, 0.53, 0, 2.1, 1.06, 2.1); wall(2.55, 0.39, 0, 2.1, 0.78, 2.1); for (const s of [-1, 1]) wall(s * 4.5, 1.8, -1.55, 0.9, 3.6, 0.9); node(k, 'Spot', 0, 0, 0, 0.2, 0.05, 0.2, {}, 'Podium'); });
}
// 만국기를 거는 줄무늬 기둥. 줄은 화면이 건다
export const POLES = [[17.4, -5.4], [17.6, 7.6], [10.2, 16.0], [3.5, 19.1]];
function poles(k) {
  k.grp = 'Poles'; for (const s of [-1, 1]) for (const [x, z] of POLES) { const X = s * x; k.cyl(X, 0, z, 0.26, 0.28, '#e6dcc6', 'Concrete'); for (let i = 0; i < 10; i++) k.cyl(X, 0.28 + i * 0.58, z, 0.085, 0.581, i % 2 ? '#fffaf0' : '#e8463a'); k.ball(X, 6.2, z, 0.19, GOLD, 'SmoothPlastic', { refl: 0.12 }); }
}

function depot(k) { // 물건 창고: 대회에서 나오는 스무 가지를 세 단에 늘어놓는다
  k.grp = 'Depot'; k.at(15.6, 0, 0.6, -1.36, () => {
    k.box(0, 0.09, -0.4, 7.6, 0.18, 3.4, '#e9d5b2', 'WoodPlanks');
    for (let j = 0; j < 3; j++) { const h = 0.24 + j * 0.84, z = 0.62 - j * 0.80; k.box(0, 0.18 + h / 2, z, 7.1, h, 0.80, ['#bfe6dd', '#a9dccf', '#8fcfc0'][j]); k.box(0, 0.18 + h + 0.02, z, 7.16, 0.05, 0.84, '#fffaf0'); }
    k.box(0, 2.05, -1.95, 7.6, 4.1, 0.2, '#2f9d8a'); for (let i = 0; i < 8; i++) k.box(-3.32 + i * 0.95, 2.6, -1.84, 0.46, 2.9, 0.03, '#3fb09c', 'SmoothPlastic', { shadow: 0 }); for (const s of [-1, 1]) { k.box(s * 3.7, 1.95, 1.0, 0.16, 3.9, 0.16, '#fffaf0'); k.box(s * 3.7, 2.05, -1.8, 0.24, 4.1, 0.4, '#fffaf0'); }
    awning(k, 0, 4.26, -1.9, 7.9, 3.1, 0.55, '#1f9c86', 13); k.box(0, 5.0, -1.4, 5.0, 1.15, 0.24, '#1f9c86'); k.box(0, 5.0, -1.26, 4.8, 0.95, 0.06, '#fffaf0');
    const w = 960, h = 190; k.node('Part', 'Name', M4().setPosition(0, 5.0, -1.2), { Size: [4.7, 0.93, 0.06], Color: '#fffaf0', CastShadow: false }, [gui(w, h, [tx('물건 창고', 0, -4, w, h, 132, '#12806c', { k: [stroke('#ffffff', 10)] }), tx('물건 창고', 0, -4, w, h, 132, '#12806c', { k: [stroke(INK, 5)] }), tx('물건 창고', 0, -4, w, h, 132, '#12806c')], { dist: 500 })]);
    for (let i = 0; i < 20; i++) { const j = i < 7 ? 0 : i < 13 ? 1 : 2, a = i - [0, 7, 13][j], n = [7, 6, 7][j], X = (a - (n - 1) / 2) * 1.0, y = 0.18 + 0.24 + j * 0.84 + 0.045, z = 0.62 - j * 0.80; k.node('Part', 'Slot' + (i + 1), M4().setPosition(X, y, z), { Size: [0.6, 0.02, 0.4], Transparency: 1, CastShadow: false }, [], { t: ['ItemSlot'], a: { I: i + 1 } }); }
  });
}

function shop(k) { // 젤리 가게: 세 단 진열대
  k.grp = 'Shop'; k.at(-15.6, 0, 0.6, 1.36, () => {
    k.box(0, 0.09, -0.4, 7.6, 0.18, 3.4, '#e9d5b2', 'WoodPlanks'); for (let j = 0; j < 3; j++) { k.box(0, 0.3 + j * 0.36, 0.55 - j * 0.72, 7.1, 0.24 + j * 0.72, 0.72, ['#ffd9e0', '#ffc6d2', '#ffb2c4'][j]); k.box(0, 0.3 + j * 0.36 + (0.24 + j * 0.72) / 2 + 0.02, 0.55 - j * 0.72, 7.16, 0.05, 0.76, '#fffaf0'); }
    k.box(0, 1.9, -1.95, 7.6, 3.8, 0.2, '#ff8fa8'); for (let i = 0; i < 8; i++) k.box(-3.32 + i * 0.95, 2.4, -1.84, 0.46, 2.8, 0.03, '#ffa6ba', 'SmoothPlastic', { shadow: 0 }); for (const s of [-1, 1]) { k.box(s * 3.7, 1.75, 0.9, 0.16, 3.5, 0.16, '#fffaf0'); k.box(s * 3.7, 1.9, -1.8, 0.24, 3.8, 0.4, '#fffaf0'); }
    awning(k, 0, 3.86, -1.9, 7.9, 3.1, 0.55, '#ff5f7e', 13); k.box(0, 4.3, -1.4, 5.0, 1.15, 0.24, '#ff5f7e'); k.box(0, 4.3, -1.26, 4.8, 0.95, 0.06, '#fffaf0');
    const w = 960, h = 190; k.node('Part', 'Name', M4().setPosition(0, 4.3, -1.2), { Size: [4.7, 0.93, 0.06], Color: '#fffaf0', CastShadow: false }, [gui(w, h, [tx('젤리 가게', 0, -4, w, h, 132, '#ff4f72', { k: [stroke('#ffffff', 10)] }), tx('젤리 가게', 0, -4, w, h, 132, '#ff4f72', { k: [stroke(INK, 5)] }), tx('젤리 가게', 0, -6, w, h, 132, '#ff6584')], { dist: 700 })]);
    for (let i = 0; i < 12; i++) { const j = Math.floor(i / 4), X = -2.95 + (i % 4) * 1.7 + (j === 1 ? 0.85 : 0), y = 0.44 + j * 0.72, z = 0.55 - j * 0.72; k.node('Part', 'Slot' + (i + 1), M4().setPosition(X, y, z), { Size: [0.6, 0.02, 0.4], Transparency: 1, CastShadow: false }, [], { t: ['SkinSlot'], a: { I: i + 1 } }); }
  });
}

function boards(k) {
  const board = (kind, title, sub, x, y, w, h, col, rows, two) => {
    k.grp = 'Boards'; const z = -16.98; k.box(x, y, z + 0.06, w + 0.34, h + 0.34, 0.2, '#8a5a34', 'Wood'); k.box(x, y, z + 0.1, w + 0.14, h + 0.14, 0.2, GOLD);
    const P = 160, W = w * P, HH = h * P, kids = [fr(0, 0, W, HH, '#ffffff', [grad([[0, '#fffaf0'], [1, '#fbeccb']])]), fr(0, 0, W, 104, col, []), tx(title, 0, sub ? 4 : 0, W, sub ? 62 : 104, sub ? 50 : 56, '#ffffff', { k: [stroke(mul(col, 0.45), 4)] })]; if (sub) kids.push(tx(sub, 0, 64, W, 30, 25, '#fff3dc', { w: 'Bold' }));
    const cols = two ? 2 : 1, per = Math.ceil(rows / cols), rh = (HH - 104 - 18) / per, cw = (W - 24) / cols; for (let i = 0; i < rows; i++) { const c = Math.floor(i / per), r = i % per, medal = !two && i < 3 ? ['#ffc628', '#c9d2da', '#e09a5a'][i] : null; kids.push(fr(12 + c * cw, 112 + r * rh, cw, rh - 4, r % 2 ? '#fff6df' : '#f8e6bf', [round(10), ...(two ? [] : [fr(8, (rh - 4 - 34) / 2, 34, 34, medal || '#e5d3ab', [round(17), tx(String(i + 1), 0, 0, 34, 34, 22, medal ? INK : '#8a745c')])]), tx('—', two ? 16 : 54, 0, cw * (two ? 0.62 : 0.6), rh - 4, two ? 26 : 27, INK, { left: 1, w: 'Bold', p: { TextTruncate: { e: 'TextTruncate', v: 'AtEnd' } } }, 'Who'), tx('', cw * 0.5, 0, cw * 0.5 - 16, rh - 4, two ? 24 : 27, col, { right: 1 }, 'Val')], { BackgroundTransparency: 0 }, 'Row' + (i + 1))); }
    k.node('Part', 'Board', M4().setPosition(x, y, z + 0.2), { Size: [w, h, 0.06], Color: '#fffaf0', CastShadow: false }, [gui(W, HH, kids, { dist: 420 })], { t: ['Board'], a: { Kind: kind } });
  };
  board('wins', '배달왕 순위', '대회에서 우승한 횟수', -5.4, 3.35, 3.5, 4.3, '#e8463a', 10); board('pass', '완주 순위', '무사히 통과한 경주', 5.4, 3.35, 3.5, 4.3, '#2f86d8', 10); board('live', '오늘의 배달왕', null, 0, 4.72, 5.6, 1.5, '#2f9d6a', 4, true);
}

function lamp(k, x, z, ry = 0) { k.cyl(x, 0, z, 0.2, 0.3, '#2f4a52', 'SmoothPlastic'); k.cyl(x, 0.3, z, 0.075, 2.7, '#3a5b64'); k.ball(x, 1.4, z, 0.12, '#3a5b64'); k.cyl(x, 2.95, z, 0.16, 0.08, '#2f4a52'); k.ball(x, 3.24, z, 0.27, '#fff3cf', 'Neon', { shadow: 0 }); k.cyl(x, 3.45, z, 0.2, 0.1, '#2f4a52'); k.ball(x, 3.58, z, 0.07, GOLD); void ry; }
function street(k, R) {
  k.grp = 'Street'; for (const a of [0.72, 1.18, PI - 1.18, PI - 0.72, 0.42, PI + 0.38]) lamp(k, cos(a) * 17.9, sin(a) * 17.9); for (const s of [-1, 1]) lamp(k, s * 4.4, -14.9);
  // 벤치
  const bench = (a) => k.at(cos(a) * 17.7, 0, sin(a) * 17.7, -a - PI / 2, () => { for (const s of [-1, 1]) { k.box(s * 0.72, 0.18, 0, 0.1, 0.36, 0.5, '#3a5b64'); k.tf([s * 0.72, 0.62, -0.27], [-0.16, 0, 0], () => k.box(0, 0, 0, 0.08, 0.56, 0.08, '#3a5b64')); } for (let i = 0; i < 3; i++) k.box(0, 0.4, -0.18 + i * 0.18, 1.8, 0.07, 0.15, '#c98a52', 'Wood'); for (let i = 0; i < 2; i++) k.tf([0, 0.6 + i * 0.2, -0.24 - i * 0.03], [-0.16, 0, 0], () => k.box(0, 0, 0, 1.8, 0.14, 0.06, '#c98a52', 'Wood')); k.node('Seat', 'Seat', M4().setPosition(0, 0.42, 0), { Size: [1.5, 0.1, 0.5], Transparency: 1, CanCollide: true, CastShadow: false }); });
  for (const a of [0.45, 0.95, PI - 0.95, PI - 0.45]) bench(a);
  // 갈림길 안내 기둥
  k.at(-7.5, 0, 6.2, 0.35, () => { k.cyl(0, 0, 0, 0.32, 0.22, '#b7ad9c', 'Concrete'); k.cyl(0, 0.2, 0, 0.09, 3.3, '#8a5a34', 'Wood'); k.ball(0, 3.6, 0, 0.16, GOLD); const arm = (t, y, ry, c, dx) => k.at(0, y, 0, ry, () => { k.box(dx * 0.98, 0, 0.1, 1.9, 0.52, 0.1, c); k.tf([dx * 2.05, 0, 0.1], [0, 0, dx > 0 ? -PI / 4 : PI * 3 / 4], () => k.box(0, 0, 0, 0.36, 0.36, 0.098, c)); const w = 460, h = 126; k.node('Part', 'Arm', M4().setPosition(dx * 0.98, 0, 0.16), { Size: [1.86, 0.5, 0.03], Color: c, CastShadow: false }, [gui(w, h, [fr(0, 0, w, h, c), tx(t, 0, -3, w, h, 74, '#ffffff', { k: [stroke(mul(c, 0.42), 7)] })], { dist: 400 })]); }); arm('대회장', 3.0, 0.32, RED, -1); arm('물건 창고', 2.42, -0.42, '#1f9c86', 1); arm('젤리 가게', 1.84, 0.5, '#ff5f7e', -1); });
  // 처음 온 선수를 위한 안내판
  k.at(9.9, 0, 7.2, -1.08, () => { for (const s of [-1, 1]) { k.cyl(s * 2.3, 0, -0.05, 0.1, 3.1, '#8a5a34', 'Wood'); k.ball(s * 2.3, 3.16, -0.05, 0.14, GOLD); } k.box(0, 1.78, 0, 4.7, 2.2, 0.16, '#8a5a34', 'Wood'); k.tf([0, 3.05, 0.1], [0.5, 0, 0], () => k.box(0, 0, 0, 5.1, 0.1, 0.8, '#e2543f')); const w = 1040, h = 470, cell = (i, n, t, d, c) => { const x = 22 + i * 336; return fr(x, 98, 324, 350, '#fffdf6', [round(24), stroke('#e8d3a4', 4), fr(20, 18, 58, 58, c, [round(29), tx(String(n), 0, 0, 58, 58, 40, '#ffffff')]), tx(t, 90, 18, 224, 58, 38, INK, { left: 1 }), tx(d, 24, 92, 276, 240, 29, '#5a4438', { left: 1, w: 'Bold', p: { TextWrapped: true, TextYAlignment: { e: 'TextYAlignment', v: 'Top' }, LineHeight: 1.18 } })]); };
    k.node('Part', 'HowTo', M4().setPosition(0, 1.78, 0.1), { Size: [4.5, 2.03, 0.04], Color: '#fff2d2', CastShadow: false }, [gui(w, h, [fr(0, 0, w, h, '#ffffff', [grad([[0, '#fff3cf'], [1, '#ffe2a2']])]), tx('배달 대회 규칙', 0, 8, w, 84, 60, RED, { k: [stroke(INK, 5)] }), cell(0, 1, '받는다', '대회마다 물건 하나를 받아요. 스무 명이 저마다 다른 물건을 듭니다.', RED), cell(1, 2, '달린다', '머리에 이고 장애물을 넘어요. 떨어뜨리면 얼른 주워 다시 이고 가요.', '#f2a516'), cell(2, 3, '살아남는다', '경주는 세 번. 늦으면 탈락, 마지막까지 남은 한 명이 배달왕!', '#1f9c86')], { dist: 420 })]); });
  // 상자 더미: 오르내리며 놀 수 있다
  const stack = (x, z, ry, l) => k.at(x, 0, z, ry, () => l.forEach(([a, b, c, w, h, d, r]) => parcel(k, a, b, c, w, h, d, r || 0, mix('#d9a56b', '#b9824c', R())))); stack(12.4, -14.9, 0.2, [[0, 0, 0, 1.5, 1.2, 1.4], [1.7, 0, 0.2, 1.2, 0.9, 1.2, 0.2], [0.2, 1.2, 0, 1.1, 0.9, 1.1, 0.3], [2.6, 0, 1.0, 0.8, 0.55, 0.8, 0.5]]); stack(-13.6, -13.6, -0.3, [[0, 0, 0, 1.6, 1.3, 1.5], [-1.5, 0, 0.4, 1.1, 0.8, 1.2, -0.2], [0, 1.3, 0, 1.0, 0.8, 1.0, 0.4], [-0.6, 0, 1.4, 0.8, 0.5, 0.7, 0.3]]);
  for (const [x, z] of [[-6.6, -15.6], [6.6, -15.6]]) pot(k, x, 0, z, R, 2.0, 'herb');
  // 배달 손수레
  k.at(-8.2, 0, 11.2, -2.2, () => { k.box(0, 0.36, 0, 1.0, 0.08, 1.5, '#2f86d8'); for (const s of [-1, 1]) for (const z of [-0.5, 0.5]) k.raw(1, M4().setPosition(s * 0.42, 0.15, z), [0.1, 0.3, 0.3], '#2a2a2e', 'Rubber'); for (const s of [-1, 1]) k.rod([s * 0.42, 0.38, -0.72], [s * 0.42, 1.2, -0.92], 0.035, '#c9d2d6', 'Metal'); k.rod([-0.42, 1.2, -0.92], [0.42, 1.2, -0.92], 0.04, '#e2543f'); parcel(k, 0, 0.4, 0.2, 0.8, 0.6, 0.8, 0.1); parcel(k, 0.05, 1.0, 0.2, 0.5, 0.4, 0.5, 0.5); });
}

function pier(k, R) {
  const W = 3.4, y = -0.32; k.grp = 'Pier'; for (let i = 0; i < 9; i++) { const z = 20.5 + i * 0.78; for (const s of [-1, 0, 1]) k.at(s * 1.08 + (i % 2) * 0.1, H(s, z) - 0.07, z, (R() - 0.5) * 0.12, () => k.box(0, 0, 0, 0.98 + R() * 0.06, 0.52, 0.7, mix('#e6dcc6', '#cfc2a6', R()), 'Concrete')); }
  for (let i = 0; i < 40; i++) k.box((R() - 0.5) * 0.06, y - 0.05, 27.2 + i * 0.44, W, 0.1, 0.41, mix('#c08a58', '#a8744a', R()), 'WoodPlanks'); for (const s of [-1, 1]) { k.box(s * (W / 2 - 0.3), y - 0.2, 35.8, 0.2, 0.22, 17.8, '#8a5e3c', 'Wood'); for (let i = 0; i < 6; i++) { const z = 27.6 + i * 3.4; k.cyl(s * (W / 2 + 0.05), -6.5, z, 0.16, 7.1, '#7d5636', 'Wood'); k.cyl(s * (W / 2 + 0.05), 0.6, z, 0.2, 0.1, '#fffaf0'); if (i < 5) { const P = []; for (let j = 0; j <= 4; j++) P.push([s * (W / 2 + 0.05), 0.42 - 0.9 * (j / 4) * (1 - j / 4), z + 3.4 * j / 4]); k.tube(P, 0.04, '#e9d9b4', 'Fabric', { shadow: 0, tol: 0.02 }); } } }
  // 배달선 흐물호 (물결 따라 흔들리는 건 화면이 맡는다)
  k.grp = 'Boat'; k.at(-4.6, -2.0, 38.4, 0.08, () => { const L = 6.4, c = '#e8392b'; k.box(0, 0.35, 0.4, 2.5, 1.1, L - 1.6, c); k.box(0, 0.98, 0.4, 2.62, 0.18, L - 1.55, '#fffaf0'); for (const s of [-1, 1]) { k.raw(3, M4().makeRotationZ(s > 0 ? PI / 2 : -PI / 2).multiply(M4().makeRotationY(0)).setPosition(s * 0.625, 0.35, -2.7), [1.1, 1.25, 1.4], c, 'SmoothPlastic'); k.raw(3, M4().makeRotationZ(s > 0 ? PI / 2 : -PI / 2).setPosition(s * 0.655, 0.98, -2.72), [0.18, 1.31, 1.46], '#fffaf0', 'SmoothPlastic'); } k.box(0, 0.92, 0.5, 2.2, 0.1, L - 2.1, '#c98a52', 'WoodPlanks'); k.box(0, 1.75, 1.5, 1.7, 1.5, 1.6, '#fffaf0'); k.box(0, 2.56, 1.5, 2.1, 0.14, 2.0, '#2f86d8'); k.box(0, 2.0, 0.68, 1.3, 0.62, 0.05, '#8fd0ea', 'Glass', { refl: 0.2 }); for (const s of [-1, 1]) k.box(s * 0.86, 2.0, 1.5, 0.05, 0.6, 1.0, '#8fd0ea', 'Glass', { refl: 0.2 }); k.cyl(0.4, 2.6, 1.9, 0.18, 0.7, '#3a3a40'); k.cyl(0.4, 3.0, 1.9, 0.2, 0.16, '#e8392b'); parcel(k, -0.3, 0.97, -0.9, 0.9, 0.75, 0.9, 0.2); parcel(k, 0.55, 0.97, -0.5, 0.7, 0.55, 0.7, -0.3); parcel(k, 0, 1.72, -0.85, 0.6, 0.45, 0.6, 0.6); for (const s of [-1, 1]) for (let i = 0; i < 3; i++) k.raw(1, M4().setPosition(s * 1.33, 0.45, -1.2 + i * 1.5), [0.18, 0.62, 0.62], '#2d3238', 'Rubber');
    const w = 380, h = 100; k.node('Part', 'BoatName', M4().makeRotationY(PI / 2).setPosition(1.262, 0.42, 2.1), { Size: [1.9, 0.5, 0.02], Color: c, CastShadow: false }, [gui(w, h, [fr(0, 0, w, h, c), tx('흐물호', 0, -2, w, h, 78, '#ffffff')], { dist: 300 })]); });
  // 파라솔과 모래밭
  k.grp = 'Beach'; const par = (x, z, c) => { const y = H(x, z); k.tf([x, y, z], [0.1, 0, 0.12], () => { k.cyl(0, -0.2, 0, 0.05, 2.9, '#fffaf0'); for (let i = 0; i < 10; i++) { const a = i / 10 * 2 * PI, a1 = (i + 1) / 10 * 2 * PI, r = 1.5; k.tri([0, 2.75, 0], [cos(a1) * r, 2.2, sin(a1) * r], [cos(a) * r, 2.2, sin(a) * r], i % 2 ? '#fffaf0' : c, 'Fabric', 0.05); } k.ball(0, 2.8, 0, 0.09, c); }); k.at(x + 1.3, y + 0.03, z + 0.5, 0.4 + z, () => { k.box(0, 0, 0, 0.95, 0.05, 2.0, mix(c, '#ffffff', 0.35), 'Fabric'); for (let i = 0; i < 4; i++) k.box(0, 0.006, -0.75 + i * 0.5, 0.95, 0.05, 0.2, '#fffaf0', 'Fabric', { shadow: 0 }); }); }; par(-28.6, 9.6, '#ff5a4c'); par(-24.4, 17.4, '#2f9dff'); par(23.8, 18.6, '#ffc628');
  for (const [x, z, r, c, i] of [[-26.4, 2.4, 1.5, '#ff4b3e', 1], [-29.4, -0.6, 1.25, '#ffc81f', 2], [-29.8, 4.6, 1.35, '#4fc95a', 3], [22.4, 11.4, 1.5, '#9a4dff', 4]]) k.node('Part', 'Bounce', M4().setPosition(x, H(x, z) + 0.36, z), { Size: [r * 1.75, 0.7, r * 1.75], Color: c, Transparency: 1, CanCollide: true, CastShadow: false }, [], { t: ['Bounce'], a: { R: r } });
}
function lighthouse(k, R) {
  k.grp = 'Lighthouse'; const x = 35, z = -13, y = H(35, -13) - 0.1, n = 9, h = 10.4; k.cyl(x, y - 1, z, 3.0, 1.5, '#cfc5b2', 'Concrete'); k.cyl(x, y + 0.5, z, 2.7, 0.18, '#e9dfcb', 'Concrete'); for (let i = 0; i < n; i++) k.cyl(x, y + 0.6 + h * i / n, z, 1.85 - 0.075 * i, h / n + 0.01, Math.floor(i / 1.5) % 2 ? '#e8463a' : '#fffaf0', 'Plaster'); const t = y + 0.6 + h; k.cyl(x, t, z, 1.8, 0.2, '#fffaf0'); k.cyl(x, t + 0.2, z, 0.85, 1.5, '#ffe9a8', 'Glass', { t: 0.35 }); k.ball(x, t + 0.95, z, 0.42, '#fff3c4', 'Neon', { shadow: 0 }); k.cyl(x, t + 1.7, z, 1.15, 0.16, '#e8463a'); for (let i = 0; i < 5; i++) k.cyl(x, t + 1.86 + i * 0.16, z, 1.0 - i * 0.19, 0.17, '#e8463a'); k.ball(x, t + 2.78, z, 0.16, GOLD);
  for (let i = 0; i < 12; i++) { const a = i / 12 * 2 * PI, b = (i + 1) / 12 * 2 * PI, r = 1.7; k.cyl(x + cos(a) * r, t + 0.2, z + sin(a) * r, 0.035, 0.75, '#3a5b64'); for (const q of [0.55, 0.92]) k.rod([x + cos(a) * r, t + q, z + sin(a) * r], [x + cos(b) * r, t + q, z + sin(b) * r], 0.03, '#3a5b64', 'SmoothPlastic', { shadow: 0 }); if (i < 8 && i % 2 === 0) k.box(x + cos(a) * 0.86, t + 0.95, z + sin(a) * 0.86, 0.07, 1.5, 0.07, '#e8463a'); }
  k.at(x, y + 0.6, z, -PI / 2 + 0.36, () => { k.box(0, 0.95, 1.74, 1.1, 2.0, 0.3, '#fffaf0'); k.box(0, 0.9, 1.86, 0.84, 1.75, 0.16, '#2f86d8'); k.ball(0.28, 0.9, 1.97, 0.06, GOLD); for (const Y of [4, 6.6]) { k.box(0, Y, 1.72 - Y * 0.055, 0.6, 0.86, 0.3, '#fffaf0'); k.box(0, Y, 1.77 - Y * 0.055, 0.42, 0.66, 0.26, '#414b58', 'SmoothPlastic', { refl: 0.1 }); } });
  for (let i = 0; i < 9; i++) { const u = (i + 0.6) / 9.4, X = 19.6 + (32.4 - 19.6) * u, Z = -7.2 + (-12.3 + 7.2) * u; k.at(X, H(X, Z) - 0.08, Z, 0.38 + (R() - 0.5) * 0.3, () => k.box(0, 0, 0, 0.95, 0.5, 1.5 + R() * 0.3, mix('#e6dcc6', '#cfc2a6', R()), 'Slate' && 'Concrete')); }
}

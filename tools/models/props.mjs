// 움직이는 소품: 원본 조립 코드를 돌려 상자·원기둥·공 목록으로 적고, 둥근 몸은 메시로 뽑는다.
// node tools/models/props.mjs → src/shared/models/Props.luau, 눈덩이·쿵돌이·돌판·배달기사·손
import { registerHooks } from 'node:module';
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { Kit, T, SRC, mix } from '../world/kit.mjs';
import { prim } from '../world/common.mjs';
globalThis.REC = { geos: [], tag: '', mute: false };
const PX = `const P=(d={})=>new Proxy(function(){},{get:(t,k)=>k===Symbol.toPrimitive?()=>0:k==='then'?undefined:k in d?d[k]:P(),set:(t,k,v)=>{d[k]=v;return true},apply:()=>P(),construct:()=>P()});`;
const names = (f) => [...readFileSync(SRC + '/src/view/' + f, 'utf8').matchAll(/export (?:const|function|class|let) ([\w$]+)/g)].map((m) => m[1]);
const three = pathToFileURL(SRC + '/vendor/three.module.js').href;
registerHooks({ load(url, ctx, next) {
  if (url.includes('/src/view/')) {
    const f = url.split('/src/view/')[1];
    if (['materials.js', 'glsl.js', 'streetlife.js'].includes(f) || f.startsWith('mat/')) return { format: 'module', shortCircuit: true, source: PX + `import * as T from '${three}';` + [...new Set([...names(f), 'propMaterial', 'jellyMaterial', 'mk', 'AMB', 'U', 'COMMON', 'pool'])].map((n) => `export const ${n}=${n === 'pool' ? '()=>new T.Group()' : /^[A-Z_]+$/.test(n) && n !== 'U' ? '""' : 'P()'};`).join('') };
    if (f === 'geo.js') return { format: 'module', shortCircuit: true, source: readFileSync(new URL('../world/rec/geo.mjs', import.meta.url), 'utf8').replace('THREE', three).replace('return g; }\n}', 'g.prims = this.out; return g; }\n}') };
    if (f === 'character.js') return { format: 'module', shortCircuit: true, source: `import * as T from '${three}';export const bodyGeometry=()=>new T.BoxGeometry(1,1,1);` };
  }
  if (url.endsWith('/view/hazards.js')) return { format: 'module', shortCircuit: true, source: readFileSync(fileURLToPath(url), 'utf8').replace('b + 0.35], 0.062)', 'b + 0.35], 0.105)').replace('c.hw + 0.1], 0.07)', 'c.hw + 0.1], 0.125)').replace('1.1, 1.1, 1.1], 0.075)', '1.1, 1.1, 1.1], 0.1)') };
  if (url.includes('/src/') || url.includes('/vendor/')) return { format: 'module', shortCircuit: true, source: readFileSync(fileURLToPath(url), 'utf8') };
  return next(url, ctx);
} });
const any = () => new Proxy(function () {}, { get: (t, k) => (k === Symbol.toPrimitive ? () => 0 : k === 'then' ? undefined : any()), set: () => true, apply: () => any(), construct: () => any() });
globalThis.document = { createElement: () => any() };
const U = (p) => pathToFileURL(SRC + '/src/view/' + p).href, P = await import(U('props.js')), H = await import(U('hazards.js')), S = await import(U('sdf.js'));

// ── 부품 목록 ──
const OUT = {}, MATS = [];
function part(name, objs, o = {}) {
  const k = new Kit(name); k.path = null; const root = o.root ? o.root.matrixWorld.clone().invert() : new T.Matrix4();
  for (const m of objs) { m.updateWorldMatrix(true, false); const W = root.clone().multiply(m.matrixWorld);
    for (const p of m.geometry.prims || []) { const q = { ...p, M: W.clone().multiply(new T.Matrix4().fromArray(p.M)).toArray() }; if (o.drop?.(q)) continue; const rough = p.m; if (p.m === 2 && p.c === '#ffffff') { q.m = 16; if (q.k === 'box') { q.m = 16; } } else if (q.m === 16) q.m = 15;
      prim(k, q, [], (e) => { const c = new T.Color(e.c), g = Math.max(c.r, c.g, c.b) - Math.min(c.r, c.g, c.b) < 0.08; e.mat = rough > 10 ? 'Neon' : o.wood && rough >= 0.6 ? 'WoodPlanks' : rough <= 0.3 && g && c.r < 0.7 ? 'Metal' : 'SmoothPlastic'; if (rough <= 0.35) e.o.refl = 0.1; o.tweak?.(e, p); }); } }
  const O = k.out(), L = O.parts.map((p) => [p[0], ...p.slice(1, 11), O.cols[p[11]], O.mats[p[12]], p[13], p[14], p[15]]); OUT[name] = L; return L;
}
const scene = () => new T.Scene(), F = { at: (u, v = 0) => [u, v], r: [0, 1], f: [1, 0] };
{ const s = scene(), v = new P.SlotView(s); part('sign', [v.casters[0]]); part('leverBase', [v.casters[1]]); part('leverArm', [v.arm], { root: v.arm }); }
{ const v = new P.BoardView(scene()); part('board', [v.frame]); }
{ const v = new P.PadView(scene(), { x: 0, y: 0, z: 0, r: 1.55 }); part('pad', [v.m], { drop: (q) => q.k === 'lathe' }); }
for (const [n, c] of Object.entries({ hill: undefined, snow: { door: ['#b8402f', '#cf5a44', '#c24c38', '#da6a52'] }, neon: { door: ['#2f7f74', '#3f988b', '#378a7e', '#48a698'] }, canyon: { door: ['#2a7f8c', '#3a97a4', '#318b98', '#45a3b0'] } })) { const v = new P.CustomerView(scene(), { x: 0, y: 0, z: 0 }, c || {}); part('door_' + n, [v.door], { root: v.pivot }); if (n === 'hill') part('room', [v.room, v.lamp], { tweak: (e, p) => { if (p.c === '#b98352') e.mat = 'WoodPlanks'; if (p.c === '#ffe2a6') e.mat = 'Neon'; } }); }
{ const b = { x0: 21, x1: 35, z: 0, hw: 1.02, open: 1.46, n: 14, missing: [3, 7, 11], y: 0 }; const v = new P.BridgeView(scene(), b), w = new P.BridgeView(scene(), { ...b, missing: [] }); const tw = (e, p) => { e.mat = p.c === '#f0b62c' ? 'SmoothPlastic' : p.c === '#4a4a4a' ? 'Metal' : 'WoodPlanks'; }; for (let i = 0; i < 4; i++) part('plank' + i, [w.planks[i * 3 + 1]], { root: w.planks[i * 3 + 1], tweak: tw }); part('stub', [v.stubs[0].m], { root: v.stubs[0].m, tweak: tw }); }
{ const v = new P.GateView(scene(), { x: 0, y: 0, z0: -1.65, z1: 1.65, h: 2.5 }); v.leaves.forEach((l, i) => part('leaf' + i, [l.m], { root: l.m })); v.lamps[0].updateWorldMatrix(true, false); part('gateLamp', [v.lamps[0].children[0]], { root: v.lamps[0] }); }
// 장애물
const ri = (kind, half, side) => ({ c: { half, side, kind }, bars: [], pos: [0, 0, 0], q: new T.Quaternion() });
import('node:fs'); const mk = (G, h) => H.makeHazards(G, h)[0];
{ const G = scene(), v = mk(G, { ride: ri('gondola', [2.0, 1.6], 0) }); part('gondola', [v.casters.at(-1)], { root: v.g, wood: 1 }); part('gondolaRoof', v.roof, { root: v.g, wood: 1, tweak: (e, p) => { if (p.c === '#ffffff' && p.m === 0.9) e.mat = 'Snow'; } }); }
{ const G = scene(), v = mk(G, { ride: ri('lift', [1.9, 1.55], 0) }); part('lift', [v.casters.at(-1)], { root: v.g }); }
{ const G = scene(), v = mk(G, { bikes: { c: { r: 0.6 }, items: [{}, {}] } }); v.items.forEach((o, i) => { part('bike' + i, [o.grp.children[0]], { root: o.grp }); part('helmet' + i, [o.grp.children[2]], { root: o.grp }); }); }
{ const G = scene(), v = mk(G, { swing: { c: { half: [0.2, 1.15, 0.75], len: 5.2, py: 0, floor: 0 }, F, items: [{ l: { u: 0 } }, { l: { u: 0 } }] } }); part('swing', [v.items[0].grp.children[0]], { root: v.items[0].grp }); }
{ const G = scene(), v = mk(G, { balls: { c: { r: 0.85, lanes: [] }, F, P: [], items: [{}, {}] } }); v.items.forEach((o, i) => part('junk' + i, [o.m.children[0]], { root: o.m })); mesh('snowball', v.items[0].m.geometry, (p, n) => { const u = 0.5 + 0.5 * n[1]; void u; return [0.93, 0.955, 0.985]; }); }
{ const G = scene(), v = mk(G, { stomp: { c: { half: [1.15, 1.95], y: 0, hi: 5 }, items: [{ x: 0, z: 0 }] } }); mesh('stomper', v.items[0].m.geometry, (p, n) => { const s = Math.sin(p[1] * 5.2 + Math.sin(p[2] * 2) * 0.3) * 0.5 + 0.5, eye = Math.abs(p[0]) > 0.9 && Math.abs(p[1] - 1.68) < 0.17 && Math.abs(Math.abs(p[2]) - 0.71) < 0.22; const a = [0.68, 0.50, 0.40], b = [0.57, 0.40, 0.31], k = s * 0.55 + (n[1] < -0.3 ? 0.45 : 0); let c = a.map((x, i) => x + (b[i] - x) * Math.min(1, k)); if (Math.abs(p[0]) > 0.86 && p[1] > 0.52 && p[1] < 0.9 && Math.abs(p[2]) < 1.1) c = Math.abs(n[0]) > 0.6 ? [0.88, 0.80, 0.66] : [0.25, 0.14, 0.10]; if (eye) c = Math.hypot((p[1] - 1.66) / 0.09, (Math.abs(p[2]) - 0.70) / 0.09) < 1 ? [0.13, 0.08, 0.06] : [0.92, 0.86, 0.72]; return c; }); }
{ const C = { w: 1.55, hw: 1.65, hold: 1 }, items = [0, 1, 2, 4].map((i) => ({ i, solid: i === 0, x: 0, y: 0, z: 0 })), v = mk(scene(), { crumble: { c: C, items } }); v.items.forEach((o, i) => { const c0 = new T.Color(i === 0 ? '#c98a5c' : ['', '#e0b084', '#d8a478', '#e6bb92'][i]); const q = c0.clone().convertLinearToSRGB(); mesh('slab' + i, o.m.geometry, (p, n) => { const d = n[1] > 0.6 ? 1 : 0.8 + 0.12 * Math.sin(p[1] * 22); const e = Math.max(Math.abs(p[0]) / 0.745, Math.abs(p[2]) / 1.65); const k = d * (n[1] > 0.6 && e > 0.94 ? 0.88 : 1); return [q.r * k, q.g * k, q.b * k]; }); }); }
{ const v = mk(scene(), { bikes: { c: { r: 0.6 }, items: [{}, {}] } }); mesh('rider', v.items[0].grp.children[1].geometry, () => [1, 1, 1]); }
{ const v = new P.CustomerView(scene(), { x: 0, y: 0, z: 0 }, {}); mesh('hand', v.hand.geometry, () => [1, 1, 1]); }
{ const g = new T.SphereGeometry(1, 28, 20), a = g.attributes.position; for (let i = 0; i < a.count; i++) { const u = (a.getY(i) + 1) / 2; a.setXYZ(i, a.getX(i) * 0.52 * (1 - 0.18 * (1 - u)), a.getY(i) * 0.62 * (1 + 0.12 * (1 - u)), a.getZ(i) * 0.52 * (1 - 0.18 * (1 - u))); } g.computeVertexNormals(); mesh('balloon', g, (p, n) => { const h = Math.max(0, n[0] * -0.4 + n[1] * 0.7 + n[2] * 0.5) ** 14; return [1, 0.35 + h * 0.6, 0.46 + h * 0.5]; }); }

function mesh(name, g, paint) {
  const A = g.attributes.position, N = g.attributes.normal, nv = A.count, I = g.index ? g.index.array : Array.from({ length: nv }, (_, i) => i), nt = I.length / 3, lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9]; for (let i = 0; i < nv; i++) for (let k = 0; k < 3; k++) { const x = A.array[i * 3 + k]; lo[k] = Math.min(lo[k], x); hi[k] = Math.max(hi[k], x); }
  const B = Buffer.alloc(30 + nv * 20 + nt * 7); B.writeUInt16LE(nv, 0); B.writeUInt16LE(nt, 2); let o = 4; for (const x of [...lo, ...hi]) { B.writeFloatLE(x, o); o += 4; }
  for (let i = 0; i < nv; i++) { const p = [0, 1, 2].map((k) => A.array[i * 3 + k]), n = [0, 1, 2].map((k) => N.array[i * 3 + k]), c = paint(p, n); for (let k = 0; k < 3; k++) B.writeUInt16LE(Math.round((p[k] - lo[k]) / Math.max(1e-6, hi[k] - lo[k]) * 65535), o + k * 2); for (let k = 0; k < 3; k++) B.writeInt8(Math.round(Math.max(-1, Math.min(1, n[k])) * 127), o + 6 + k); for (let k = 0; k < 3; k++) B.writeUInt8(Math.round(Math.max(0, Math.min(1, c[k])) * 255), o + 9 + k); B.writeUInt8(255, o + 15); o += 20; }
  for (const i of I) { B.writeUInt16LE(i, o); o += 2; } o += nt; B.writeUInt16LE(nt, o); const s = B.toString('base64'); writeFileSync(new URL(`../../src/shared/models/${name}.luau`, import.meta.url), `-- tools/models/props.mjs 가 만든 파일\nreturn "${s}"\n`); console.log(name, nv, nt, (s.length / 1024 | 0) + 'KB');
}
void mix; void S; void MATS;
let out = '-- tools/models/props.mjs 가 만든 파일: 손으로 고치지 말 것\n-- { 모양(0 상자 1 원기둥 2 공 3 쐐기), 자리 xyz, 회전 xyzw, 크기 xyz, 색, 재질, 그림자, 투명, 비침 } 단위 m\nreturn {\n'; for (const [n, L] of Object.entries(OUT)) { out += `\t${n} = {\n` + L.map((p) => '\t\t{ ' + p.map((x) => (typeof x === 'string' ? `"${x}"` : x)).join(', ') + ' },\n').join('') + '\t},\n'; console.log(n, L.length); } writeFileSync(new URL('../../src/shared/models/Props.luau', import.meta.url), out + '}\n');

// node record.mjs <원본 저장소> <동네> <나갈 파일>
import './rec.mjs';
import './hook.mjs';
import { writeFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
globalThis.document = { fonts: { load: async () => {} }, createElement: () => any() };
const any = () => new Proxy(function () {}, { get: (t, k) => (k === Symbol.toPrimitive ? () => 0 : k === 'then' ? undefined : k === 'length' ? 0 : any()), apply: () => any(), set: () => true, construct: () => any() });
const [src, map, out] = process.argv.slice(2), U = (p) => pathToFileURL(src + '/src/' + p).href;
globalThis.T3 = await import(pathToFileURL(src + '/vendor/three.module.js').href);
const { levelOf } = await import(U('sim/level.js')).catch(() => ({}));
const M = await import(U(`view/maps/${map}.js`));
const stage = any(), G = { add() {} };
let lv; try { lv = levelOf(map, 2); } catch (e) { lv = undefined; console.error('level', e.message); }
const r = await M.build({ stage, G, say: async () => {}, lv });
const keep = (k) => JSON.parse(JSON.stringify(REC[k] ?? null));
const pl = REC.plants && Object.fromEntries(['trees', 'bushes', 'leaves', 'poles', 'near', 'dry'].map((k) => [k, REC.plants[k]]));
const o = { map, prims: REC.geos.flatMap((g) => g.out), items: REC.items, plants: pl, cloths: REC.cloths ?? REC.plants?.cloths, spruce: keep('spruce'), signs: REC.signs, lights: keep('lights'), life: keep('life'), customer: r?.customer, sea: REC.sea };
writeFileSync(out, JSON.stringify(o));
const cnt = {}; for (const p of o.prims) cnt[p.k] = (cnt[p.k] || 0) + 1; const it = {}; for (const p of o.items) it[p.k] = (it[p.k] || 0) + 1;
console.log(map, cnt, it, 'trees', pl?.trees?.length, 'bush', pl?.bushes?.length, 'leaves', pl?.leaves?.length, 'cloth', o.cloths?.length, 'spruce', o.spruce?.trees?.length, 'signs', o.signs?.length, 'lights', o.lights?.length);

import * as T from 'THREE';
export const MAT = { plaster: 0, concrete: 1, wood: 2, stone: 3, roof: 4, path: 5, metal: 6, grass: 7, rock: 8, tile: 9, glass: 10, paint: 11, glow: 12, cloth: 13, whfloor: 14, leafy: 15 };
const hex = (c) => { const k = new T.Color(c); return '#' + k.getHexString(); };
export class Geo {
  constructor() { this.p = []; this.n = []; this.c = []; this.m = []; this.i = []; this.M = new T.Matrix4(); this.stack = []; this.seg = 1.3; this.out = []; REC.geos.push(this); }
  push(m) { this.stack.push(this.M.clone()); if (m) this.M.multiply(m); return this; }
  pop() { this.M = this.stack.pop(); return this; }
  at(x, y, z, ry = 0, f) { this.push(new T.Matrix4().makeRotationY(ry).setPosition(x, y, z)); f?.(this); if (f) this.pop(); return this; }
  tf(pos, euler, f, s = 1) { this.push(new T.Matrix4().compose(new T.Vector3(...pos), new T.Quaternion().setFromEuler(new T.Euler(...euler)), typeof s === 'number' ? new T.Vector3(s, s, s) : new T.Vector3(...s))); f(this); this.pop(); return this; }
  add(k, o) { if (!REC.mute) this.out.push({ k, M: this.M.toArray(), tag: REC.tag, ...o }); return this; }
  vert() { this.p.length += 3; this.m.push(0); this.c.push(0, 0, 0); return 0; }
  begin() {}
  box(x, y, z, w, h, d, col, mat = 0, o = {}) { return this.add('box', { p: [x, y, z], s: [w, h, d], c: hex(col), m: mat, r: o.r }); }
  slab(x, y0, z, w, h, d, col, mat, o) { return this.box(x, y0 + h / 2, z, w, h, d, col, mat, o); }
  lathe(x, y, z, prof, col, mat = 0, seg = 14) { return this.add('lathe', { p: [x, y, z], prof: prof.map((q) => [...q]), c: hex(col), m: mat, seg }); }
  cyl(x, y0, z, r, h, col, mat = 0, seg = 12, o = {}) { return this.add('cyl', { p: [x, y0, z], r, r1: o.r1 ?? r, h, c: hex(col), m: mat, seg }); }
  tube(pts, r, col, mat = 0) { return this.add('tube', { pts: pts.map((p) => (p.isVector3 ? p.toArray() : [...p])), r, c: hex(col), m: mat }); }
  rock(x, y, z, rx, ry, rz, col, mat, R, seg = 18) { for (let i = 0; i < 27; i++) R(); return this.add('rock', { p: [x, y, z], s: [rx, ry, rz], c: hex(col), m: mat, seg }); }
  quad(a, b, c, d, col, mat = 0) { return this.add('quad', { q: [[...a], [...b], [...c], [...d]], c: hex(col), m: mat }); }
  merge(o) { this.out.push(...o.out); return this; }
  build() { const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute([0, 0, 0], 3)); return g; }
}

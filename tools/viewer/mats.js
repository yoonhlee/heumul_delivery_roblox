// 로블록스 재료 흉내: 상자 매핑 + 잡음 무늬 한 장. 실제 엔진의 PBR 무늬를 닮게만 한다.
import * as THREE from 'three';
export const MAT = { SmoothPlastic: 0, Plastic: 1, Wood: 2, WoodPlanks: 3, Brick: 4, Concrete: 5, Cobblestone: 6, Slate: 7, Grass: 8, Sand: 9, Snow: 10, Fabric: 11, Metal: 12, CorrodedMetal: 13, DiamondPlate: 14, Ice: 15, Rock: 16, Sandstone: 17, Asphalt: 18, Pavement: 19, Ground: 20, LeafyGrass: 21, Neon: 22, Glass: 23, Foil: 24, RoofShingles: 25, ClayRoofTiles: 25, CeramicTiles: 26, Plaster: 27, Cardboard: 28, Leather: 29, Rubber: 30, Carpet: 11, Marble: 31, Granite: 5, Pebble: 6, Limestone: 17, Basalt: 16, Mud: 20, Glacier: 15, Salt: 10, CrackedLava: 16, ForceField: 23, Water: 0 };
// [거칠기, 금속]
const PBR = { 0: [.42, 0], 1: [.5, 0], 2: [.72, 0], 3: [.75, 0], 4: [.9, 0], 5: [.92, 0], 6: [.88, 0], 7: [.8, 0], 8: [.95, 0], 9: [.95, 0], 10: [.85, 0], 11: [.96, 0], 12: [.35, .75], 13: [.8, .3], 14: [.4, .75], 15: [.18, 0], 16: [.93, 0], 17: [.93, 0], 18: [.95, 0], 19: [.9, 0], 20: [.96, 0], 21: [.95, 0], 22: [1, 0], 23: [.06, 0], 24: [.25, .9], 25: [.8, 0], 26: [.25, 0], 27: [.95, 0], 28: [.93, 0], 29: [.6, 0], 30: [.8, 0], 31: [.2, 0] };
export const pbrTable = Array.from({ length: 32 }, (_, i) => new THREE.Vector2(...(PBR[i] || [.8, 0])));
let noise;
export function noiseTex() { // r: 부드러운 구름, g: 잔 알갱이, b: 결(가로로 긴), a: 얼룩
  if (noise) return noise; const N = 256, d = new Uint8Array(N * N * 4); let s = 7; const R = () => (s = (s * 48271) % 2147483647) / 2147483647;
  const lat = (n) => { const a = new Float32Array(n * n).map(R); return (x, y) => { const X = Math.floor(x), Y = Math.floor(y), f = x - X, g = y - Y, u = f * f * (3 - 2 * f), v = g * g * (3 - 2 * g), q = (i, j) => a[((i % n) + n) % n + n * (((j % n) + n) % n)]; return (q(X, Y) * (1 - u) + q(X + 1, Y) * u) * (1 - v) + (q(X, Y + 1) * (1 - u) + q(X + 1, Y + 1) * u) * v; }; };
  const A = [8, 16, 32, 64].map(lat), B = [64, 128].map(lat), C = [4, 8].map(lat), D = lat(8), E = lat(64);
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { const i = (x + N * y) * 4, k = (f, n, m = n) => f(x / N * n, y / N * m); d[i] = 255 * (k(A[0], 8) * .5 + k(A[1], 16) * .25 + k(A[2], 32) * .15 + k(A[3], 64) * .1); d[i + 1] = 255 * (k(B[0], 64) * .5 + k(B[1], 128) * .3 + R() * .2); d[i + 2] = 255 * (k(D, 8, 8) * .3 + D(x / N * 8, y / N * 8 * 1) * 0 + E(x / N * 64, y / N * 64 / 16) * .7); d[i + 3] = 255 * (k(C[0], 4) * .6 + k(C[1], 8) * .4); }
  noise = new THREE.DataTexture(d, N, N); noise.wrapS = noise.wrapT = THREE.RepeatWrapping; noise.magFilter = THREE.LinearFilter; noise.minFilter = THREE.LinearMipmapLinearFilter; noise.generateMipmaps = true; noise.anisotropy = 4; noise.needsUpdate = true; return noise;
}
// uv: 스터드 좌표, m: 재료. 되돌림: 색 곱(rgb), 거칠기 더하기(a)와 높이(h)
export const DETAIL = `
uniform sampler2D uNoise; uniform vec2 uPbr[32];
float hsh(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec4 detail(int m, vec2 uv, out float h){
  vec4 a = texture2D(uNoise, uv * .045), b = texture2D(uNoise, uv * .35); h = 0.; vec3 c = vec3(1.); float r = 0.;
  if (m <= 1) { if (m == 1) { h = b.g * .04; } return vec4(c, r); }
  if (m == 2) { vec4 g = texture2D(uNoise, vec2(uv.y * .22, uv.x * .03)); c *= .84 + .3 * g.b; h = g.b * .25; }
  else if (m == 3) { float w = 1.; float row = floor(uv.y / w), fx = fract(uv.y / w); float sh = hsh(vec2(row, 3.)); float seg = floor((uv.x + sh * 9.) / 7.), sx = fract((uv.x + sh * 9.) / 7.); vec4 g = texture2D(uNoise, vec2(uv.y * .22, uv.x * .03 + sh)); float gap = smoothstep(.0, .05, fx) * smoothstep(1., .95, fx) * smoothstep(0., .01, sx) * smoothstep(1., .99, sx); c *= (.84 + .26 * hsh(vec2(row, seg))) * (.88 + .22 * g.b) * mix(.45, 1., gap); h = gap * .7 + g.b * .15; }
  else if (m == 4) { vec2 q = uv / vec2(2., 1.); q.x += mod(floor(q.y), 2.) * .5; vec2 f = fract(q), i = floor(q); float g = smoothstep(.0, .05, f.x) * smoothstep(1., .95, f.x) * smoothstep(0., .09, f.y) * smoothstep(1., .91, f.y); c = mix(vec3(.82, .8, .78), vec3(.84 + .26 * hsh(i)) * (.9 + .2 * b.g), g); h = g + b.g * .1; }
  else if (m == 6) { vec2 q = uv / 1.5; vec2 i = floor(q); float d1 = 9., d2 = 9.; float id = 0.; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); vec2 p = i + o; vec2 k = p + .5 + (vec2(hsh(p), hsh(p + 7.)) - .5) * .7; float d = length(q - k); if (d < d1) { d2 = d1; d1 = d; id = hsh(p + 3.); } else d2 = min(d2, d); } float e = smoothstep(.02, .16, d2 - d1); c *= mix(.55, .84 + .3 * id, e) * (.93 + .14 * b.g); h = e * .9; }
  else if (m == 8 || m == 21) { c *= .74 + .3 * a.r + .3 * b.g; c.r *= .92 + .2 * a.a; h = b.g * .8; }
  else if (m == 9) { c *= .9 + .12 * a.r + .1 * b.g; h = b.g * .12 + a.r * .1; }
  else if (m == 10) { c *= .96 + .05 * a.r + .02 * b.g; h = a.r * .25 + b.g * .05; }
  else if (m == 11) { vec2 q = uv * 6.; c *= .9 + .1 * sin(q.x * 6.283) * sin(q.y * 6.283) + .06 * b.g; h = .1 * b.g; }
  else if (m == 12) { c *= .93 + .1 * texture2D(uNoise, vec2(uv.x * .02, uv.y * .9)).g; r = .1 * a.r; }
  else if (m == 13) { float k = smoothstep(.45, .62, a.r * .6 + b.r * .4); c *= mix(vec3(1.), vec3(.66, .42, .3), k) * (.9 + .2 * b.g); r = .1 * k; h = b.g * .15; }
  else if (m == 14) { vec2 q = uv * 1.4; vec2 f = fract(q) - .5; float o = mod(floor(q.x) + floor(q.y), 2.); vec2 z = o > .5 ? vec2(f.x + f.y, f.x - f.y) : vec2(f.x - f.y, f.x + f.y); float k = smoothstep(.12, .06, abs(z.x)) * smoothstep(.42, .34, abs(z.y)); c *= .92 + .14 * k; h = k * .5; }
  else if (m == 15) { c *= .9 + .2 * a.r; h = a.r * .1; r = .1 * b.r; }
  else if (m == 16 || m == 7) { c *= .7 + .38 * a.r + .22 * b.r; h = a.r * 1.2 + b.r * .7; }
  else if (m == 17) { float l = texture2D(uNoise, vec2(uv.x * .01, uv.y * .12)).r; c *= .78 + .3 * l + .14 * b.g; h = l * .9 + b.g * .15; }
  else if (m == 18) { c *= .82 + .3 * b.g + .1 * a.r; h = b.g * .3; }
  else if (m == 19) { vec2 q = uv / 4.; vec2 f = fract(q); float g = smoothstep(0., .015, f.x) * smoothstep(1., .985, f.x) * smoothstep(0., .015, f.y) * smoothstep(1., .985, f.y); c *= (.88 + .12 * hsh(floor(q))) * mix(.6, 1., g) * (.94 + .1 * b.g); h = g * .5; }
  else if (m == 20) { c *= .72 + .34 * a.r + .24 * b.g; h = b.r * .5 + b.g * .3; }
  else if (m == 5 || m == 27) { c *= .9 + .12 * a.r + .06 * b.g; h = b.g * .08; }
  else if (m == 25) { vec2 q = uv / vec2(1.2, 1.); q.x += mod(floor(q.y), 2.) * .5; vec2 f = fract(q); float g = smoothstep(0., .22, f.y) ; c *= (.8 + .25 * hsh(floor(q))) * mix(.55, 1., g) * mix(.75, 1., smoothstep(0., .06, f.x) * smoothstep(1., .94, f.x)); h = f.y * -.8; }
  else if (m == 26) { vec2 q = uv / 2.; vec2 f = fract(q); float g = smoothstep(0., .03, f.x) * smoothstep(1., .97, f.x) * smoothstep(0., .03, f.y) * smoothstep(1., .97, f.y); c *= mix(.72, 1., g); r = mix(.5, 0., g); h = g * .4; }
  else if (m == 28) { c *= .93 + .06 * texture2D(uNoise, vec2(uv.x * .02, uv.y * .9)).g + .06 * a.r; }
  else if (m == 31) { float v = abs(a.r - .5) * 6.; c *= mix(.72, 1.04, smoothstep(0., .6, v)); }
  else { c *= .92 + .12 * b.g; }
  return vec4(c, r);
}`;

// 하늘·안개·해. Lighting / Sky / Atmosphere / Clouds 값을 읽어 비슷하게 그린다.
import * as THREE from 'three';
export class SkyDome {
  constructor(noise) {
    this.mat = new THREE.ShaderMaterial({ side: THREE.BackSide, depthWrite: false, depthTest: false, uniforms: { uSun: { value: new THREE.Vector3(0, 1, 0) }, uNight: { value: 0 }, uTop: { value: new THREE.Color() }, uHor: { value: new THREE.Color() }, uHaze: { value: new THREE.Vector4(0, 0, 0, 0) }, uCloud: { value: new THREE.Vector4(1, 1, 1, .5) }, uDen: { value: .7 }, uNoise: { value: noise }, uT: { value: 0 }, uStars: { value: 1 }, uGlow: { value: 1 }, uDisc: { value: 1 } },
      vertexShader: `varying vec3 vD; void main(){ vD = position; vec4 p = projectionMatrix * mat4(mat3(viewMatrix)) * vec4(position, 1.); gl_Position = p.xyww; }`,
      fragmentShader: `varying vec3 vD; uniform vec3 uSun, uTop, uHor; uniform vec4 uHaze, uCloud; uniform float uNight, uT, uDen, uStars, uGlow, uDisc; uniform sampler2D uNoise;
      float h3(vec3 p){ return fract(sin(dot(p, vec3(12.98, 78.23, 37.7))) * 43758.5); }
      float fb(vec2 p){ return texture2D(uNoise, p).r * .55 + texture2D(uNoise, p * 2.7 + .3).r * .28 + texture2D(uNoise, p * 7.1).r * .17; }
      void main(){ vec3 d = normalize(vD); float y = max(d.y, 0.); vec3 c = mix(uHor, uTop, pow(smoothstep(0., .75, y), .62)); float s = max(dot(d, uSun), 0.);
        c += vec3(1., .9, .72) * (pow(s, 6.) * .10 + pow(s, 60.) * .22) * uGlow; 
        if (uNight > .01) { vec3 q = floor(d * 220.); float st = step(.9975, h3(q)) * h3(q + 3.); c += st * uNight * uStars * smoothstep(0., .2, d.y); }
        c = mix(c, vec3(1., .97, .88) * 14., smoothstep(.99935, .9996, s) * uDisc);
        if (d.y > .015 && uCloud.a > .01) { vec2 p = d.xz / (d.y + .16) * .085 + uT * .0006; float n = fb(p); float cov = mix(.72, .30, uCloud.a); float k = smoothstep(cov, cov + .16, n) * smoothstep(.015, .16, d.y); float lit = fb(p + uSun.xz * .018); float sh = clamp(.5 + (n - lit) * 3.2, 0., 1.); vec3 cc = uCloud.rgb * mix(vec3(.60, .66, .76), vec3(1.05), sh) * mix(1., .16, uNight); c = mix(c, cc, k * clamp(uDen * 1.3, 0., 1.)); }
        float hz = exp(-max(d.y, 0.) * 9.) * uHaze.a; c = mix(c, uHaze.rgb, clamp(hz, 0., 1.));
        gl_FragColor = vec4(c, 1.); }` });
    this.mesh = new THREE.Mesh(new THREE.SphereGeometry(1, 48, 32), this.mat); this.mesh.frustumCulled = false; this.mesh.renderOrder = -100;
  }
}
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
// 시각·위도로 해 방향 (로블록스와 같은 식: 12시에 머리 위, 위도만큼 기움)
export function sunDir(clock, lat) { const t = clock / 24 * Math.PI * 2 - Math.PI / 2, a = (lat - 23.5 * 0) * Math.PI / 180; const x = Math.cos(t), y = Math.sin(t); return new THREE.Vector3(x, y * Math.cos(a), y * Math.sin(a)).normalize(); }
export function skyState(L, kids) { // L: Lighting 속성, kids: {Sky, Atmosphere, Clouds, …}
  const clock = L.ClockTime ?? 14.5, sun = sunDir(clock, L.GeographicLatitude ?? 0), day = Math.min(1, Math.max(0, (sun.y + .08) / .25)), dusk = Math.max(0, 1 - Math.abs(sun.y) / .32) * (sun.y > -.12 ? 1 : 0);
  let top = mix([.012, .018, .05], [.13, .34, .74], day), hor = mix([.03, .04, .09], [.56, .74, .92], day); top = mix(top, [.16, .2, .48], dusk * .55); hor = mix(hor, [1, .56, .3], dusk * .8);
  const A = kids.Atmosphere, atm = A ? { d: A.Density ?? .395, h: A.Haze ?? 0, c: A.Color ?? [.78, .67, .42], dec: A.Decay ?? [.36, .24, .05], g: A.Glare ?? 0, o: A.Offset ?? 0 } : { d: 0, h: 0, c: [.8, .9, 1], dec: [.5, .6, .7], g: 0, o: 0 };
  const lum = .12 + .88 * day; const haze = mix(atm.c, mix(hor, atm.c, .6), .35).map((v) => v * lum); hor = mix(hor, haze, Math.min(.75, atm.d * 1.1 + atm.h * .06));
  return { clock, sun, day, dusk, top, hor, haze, atm };
}

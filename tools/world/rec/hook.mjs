// 원본 게임의 지도 코드를 그대로 돌리되, 그림 그리는 부분만 "무엇을 어디에 놓았나" 받아 적는 것으로 바꿔 끼운다.
import { registerHooks } from 'node:module';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const STUB = {
  'materials.js': 'export const staticMaterial=()=>({}),propMaterial=()=>({}),jellyMaterial=()=>({}),mk=()=>({userData:{}}),AMB="";',
  'plants.js': 'const N={group:{},casters:[]};export const buildPlants=(t)=>{REC.plants=t;return N},buildCloths=(c)=>{REC.cloths=c;return {morphAttributes:{}}};export class Buf{};export const LEAF_V="",alphaMips=()=>{};',
  'spruce.js': 'export const plantSpruces=(G,trees,tufts,near)=>{REC.spruce={trees,tufts,near};return []},freeShade=()=>{},TSH=new Proxy({},{get:()=>({value:{set(){}}}),set:()=>true});',
  'sea.js': 'export const bakeShore=()=>({free(){}}),makeSea=(s,o)=>{REC.sea=o||{};return {}};',
  'sky.js': 'export const makeSkyDome=()=>({});',
  'weather.js': 'export class Weather{constructor(G,k){REC.weather=k;this.m={}}render(){}}',
  'streetlife.js': 'export class StreetLife{constructor(G,mat,ST,walkers,traffic){REC.life={ST,walkers,traffic}}render(){}};export const pool=()=>({});',
  'glsl.js': 'const p=new Proxy({},{get:()=>({value:{set(){},setRGB(){}}}),set:()=>true});export const U=p,COMMON="",CUTAWAY="";',
};
// 이름만 바꿔 감싼다: 부른 자리와 값을 적고, 원래 함수도 (조용히) 돌려 난수 차례를 지킨다
const WRAP = {
  'warehouse.js': ['warehouse'],
  'houses.js': ['house', 'pot', 'waterTank', 'acUnit', 'laundry', 'windowUnit', 'doorUnit'],
  'snowkit.js': ['snowSlab', 'icicles', 'log'],
  'rockkit.js': ['cliff', 'hoodoo', 'saguaro', 'barrel', 'prickly', 'palm', 'column'],
  'neonkit.js': ['facade', 'bulbs', 'parasol', 'awning'],
  'foods.js': ['bungeo'],
};
registerHooks({
  load(url, ctx, next) {
    const f = url.split('/').pop();
    if (url.includes('/src/view/')) {
      if (STUB[f] && !url.includes('/mat/')) return { format: 'module', source: STUB[f], shortCircuit: true };
      if (url.includes('/mat/')) { const src = readFileSync(fileURLToPath(url), 'utf8'), n = [...src.matchAll(/export const (\w+)/g)].map((m) => m[1]); return { format: 'module', source: n.map((k) => `export const ${k}="";`).join(''), shortCircuit: true }; }
      if (f === 'geo.js') return { format: 'module', source: readFileSync(new URL('./geo.mjs', import.meta.url), 'utf8').replace('THREE', new URL('../../vendor/three.module.js', url).href), shortCircuit: true };
      if (WRAP[f]) {
        let s = readFileSync(fileURLToPath(url), 'utf8');
        for (const n of WRAP[f]) s = s.replace(`export function ${n}(`, `export function ${n}(...a){return REC.call('${n}',a,()=>${n}$0(...a))}\nfunction ${n}$0(`);
        if (f === 'neonkit.js') { s = s.replace('export class Signs {', 'class Signs0 {').replace('export async function bakeLights(', 'async function bakeLights0(') + '\nexport const Signs=REC.Signs,bakeLights=async(L)=>{REC.lights=L;return()=>{}};'; }
        return { format: 'module', source: s, shortCircuit: true };
      }
    }
    if (url.includes('/src/')) return { format: 'module', source: readFileSync(fileURLToPath(url), 'utf8'), shortCircuit: true };
    return next(url, ctx);
  },
});

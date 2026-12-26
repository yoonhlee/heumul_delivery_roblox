// node tools/world/build.mjs hill … → build/scene_*.json
import { writeFileSync } from 'node:fs';
for (const m of process.argv.slice(2)) { const k = (await import(`./${m}.mjs`)).default(), o = k.out(); if (k.plants) o.plants = k.plants; o.solid = m === 'lobby'; writeFileSync(new URL(`../../build/scene_${o.name}.json`, import.meta.url), JSON.stringify(o)); const by = {}; for (const p of o.parts) by[p[16]] = (by[p[16]] || 0) + 1; console.log(m, '부품', o.parts.length, by, '그 밖', o.nodes.length, '버림', k.dropped); }

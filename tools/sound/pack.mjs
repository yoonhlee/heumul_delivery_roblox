// 원본 소리 110개를 두 파일로 묶는다: node tools/sound/pack.mjs <원본 assets/sound 폴더>
// 로블록스는 소리 파일을 하나씩 올려야 하므로, 효과음 한 장 + 음악 한 장으로 만들고 어디부터 어디까지인지 표를 적는다.
import { execFileSync as X } from 'node:child_process';
import { readdirSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
const IN = process.argv[2], ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..'), R = 44100;
if (!IN) { console.error('원본 소리 폴더를 적어 주세요'); process.exit(1); }
// 되풀이하는 소리: [시작, 길이]
const LOOP = { sea: [0.12, 20], music: [0.25, 60], music_snow: [0.25, 60], music_neon: [0.25, 60], music_canyon: [0.25, 60], amb_snow: [0.12, 16], amb_neon: [0.12, 16], amb_canyon: [0.12, 16], stretch: [0.08, 1.0] };
const big = ['music', 'music_snow', 'music_neon', 'music_canyon', 'sea', 'amb_snow', 'amb_neon', 'amb_canyon'];
const names = readdirSync(IN).filter((f) => f.endsWith('.mp3')).map((f) => f.slice(0, -4)).sort();
const pcm = (n, ch) => { const b = X('ffmpeg', ['-v', 'error', '-i', join(IN, n + '.mp3'), '-f', 'f32le', '-ac', ch, '-ar', R, '-'], { maxBuffer: 1 << 28 }); return new Float32Array(b.buffer.slice(b.byteOffset, b.byteOffset + b.length)); };
const tmp = mkdtempSync(join(tmpdir(), 'snd')), rows = [];
function sheet(list, ch, k, out, q) {
  const GAP = Math.round(0.15 * R); let at = GAP; const bits = [];
  for (const n of list) {
    const a = pcm(n, ch); let len = a.length / ch;
    if (!LOOP[n]) { let e = len - 1; while (e > 0 && Math.abs(a[e * ch]) < 0.0012 && Math.abs(a[e * ch + ch - 1]) < 0.0012) e--; len = Math.min(len, e + Math.round(0.02 * R)); }
    bits.push([at, a.subarray(0, len * ch)]); const s = at / R, l = LOOP[n];
    rows.push(`\t${n} = { ${k}, ${s.toFixed(4)}, ${(s + len / R).toFixed(4)}${l ? `, ${(s + l[0]).toFixed(4)}, ${(s + l[0] + l[1]).toFixed(4)}` : ''} },`); at += len + GAP;
  }
  const all = new Float32Array(at * ch); for (const [p, a] of bits) all.set(a, p * ch);
  const raw = join(tmp, out + '.f32'); writeFileSync(raw, Buffer.from(all.buffer)); X('ffmpeg', ['-v', 'error', '-y', '-f', 'f32le', '-ar', R, '-ac', ch, '-i', raw, '-c:a', 'libvorbis', '-q:a', q, join(ROOT, 'sound', out)]); console.log(out, (at / R).toFixed(1) + '초');
}
sheet(names.filter((n) => !big.includes(n)), 1, 1, 'heumul_sfx.ogg', 6);
sheet(big, 2, 2, 'heumul_music.ogg', 5);
writeFileSync(join(ROOT, 'src/shared/SoundSheet.luau'), `--!strict\n-- tools/sound/pack.mjs 가 만든다. 이름 = { 몇 번째 파일, 시작, 끝, 되풀이 시작, 되풀이 끝 } (초)\nreturn {\n${rows.join('\n')}\n}\n`);
rmSync(tmp, { recursive: true });

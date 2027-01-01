// 원본 소리를 두 파일로 묶는다: node tools/sound/pack.mjs <참고 레포 폴더>   (ffmpeg, espeak-ng 필요)
// 로블록스는 소리 파일을 하나씩 올려야 하므로, 효과음 한 장 + 음악 한 장으로 만들고 어디부터 어디까지인지 표를 적는다.
// 물건 이름은 원본에 여섯 개뿐이라 나머지 열네 개는 원본과 같은 방법(낮은 합성 목소리)으로 여기서 만든다.
import { execFileSync as X } from 'node:child_process';
import { readdirSync, readFileSync, writeFileSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
const REF = process.argv[2], IN = join(REF || '', 'assets/sound'), ROOT = join(dirname(fileURLToPath(import.meta.url)), '../..'), R = 44100;
if (!REF) { console.error('참고 레포 폴더를 적어 주세요'); process.exit(1); }
// 되풀이하는 소리: [시작, 길이]
const LOOP = { sea: [0.12, 20], music: [0.25, 60], music_race: [0.25, 50.5263], r_crowd: [0.12, 9] };
const big = ['music', 'music_race', 'sea', 'r_crowd'];
const WORDS = readFileSync(join(ROOT, 'src/shared/race/Words.luau'), 'utf8'), say = [...WORDS.matchAll(/\{ id = "(\w+)", ko = "([^"]+)"/g)].map((m) => [m[1], m[2]]);
const USE = 'bell birds boing bonk crack doorbell fanfare flat flop gold grab hit_glass hit_metal hit_porc hit_soft hit_wet jump land oof0 oof1 pad0 pad1 pad2 pop rescue respawn scream0 scream1 shatter splash splat stamp0 stamp1 stamp2 step0 step1 step2 step3 swinghit ui unflat whoosh yay0 yay1'.split(' ');
const have = readdirSync(IN).filter((f) => f.endsWith('.mp3')).map((f) => f.slice(0, -4)), names = [...USE, ...have.filter((n) => n.startsWith('r_') && n !== 'r_crowd'), ...say.map(([id]) => 'say_' + id)].sort();
const dsp = await import(join(process.cwd(), REF, 'tools/dsp.mjs')).catch(() => import(join(REF, 'tools/dsp.mjs')));
function speak(ko) { // 원본 tools/make-sounds.mjs 의 say_* 와 같은 순서
  const { filt, norm, reverb, fade, clip } = dsp, f = join(tmp, 's.wav'); X('espeak-ng', ['-v', 'ko', '-p', '12', '-s', '118', '-a', '170', '-w', f, ko]);
  const q = X('ffmpeg', ['-loglevel', 'error', '-i', f, '-af', 'asetrate=22050*0.90,aresample=44100,silenceremove=start_periods=1:start_threshold=-45dB', '-ac', '1', '-ar', R, '-f', 'f32le', '-'], { maxBuffer: 1 << 26 });
  let b = new Float32Array(q.buffer.slice(q.byteOffset, q.byteOffset + q.length)), e = b.length; while (e > 0 && Math.abs(b[e - 1]) < 0.004) e--; b = b.slice(0, e + 600);
  b = filt(filt(filt(b, 'hp', 90, 0.7), 'pk', 180, 0.9, 5), 'pk', 2800, 1, 3); const o = norm(reverb(fade(clip(norm(b, 1), 1.5)), { t: 1.5, wet: 0.11, damp: 3000, tail: 0.8, size: 1.3, pre: 0.03 }), 0.9); return Float32Array.from(Array.isArray(o) ? dsp.toMono(o) : o);
}
const pcm = (n, ch) => { if (!have.includes(n)) return speak(say.find(([id]) => 'say_' + id === n)[1]); const b = X('ffmpeg', ['-v', 'error', '-i', join(IN, n + '.mp3'), '-f', 'f32le', '-ac', ch, '-ar', R, '-'], { maxBuffer: 1 << 28 }); return new Float32Array(b.buffer.slice(b.byteOffset, b.byteOffset + b.length)); };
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
sheet(names, 1, 1, 'heumul_sfx.ogg', 6);
sheet(big, 2, 2, 'heumul_music.ogg', 5);
writeFileSync(join(ROOT, 'src/shared/SoundSheet.luau'), `--!strict\n-- tools/sound/pack.mjs 가 만든다. 이름 = { 몇 번째 파일, 시작, 끝, 되풀이 시작, 되풀이 끝 } (초)\nreturn {\n${rows.join('\n')}\n}\n`);
rmSync(tmp, { recursive: true });

// Campagne 3 : rendu vérifié des vidéos et des miniatures dans out/campagne-3/.
// Chaque film est rendu deux fois en images. Celles qui diffèrent (Chrome rate parfois
// un dessin) sont refaites à part ; l'encodage n'a lieu que si chacune concorde.
// Usage : node scripts/campagne3-render.mjs [composition…]   (défaut : tout ; suffixe « Voix » pour la version avec voix off)
import { execFile } from 'node:child_process';
import { copyFileSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, renameSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { promisify } from 'node:util';

const exec = promisify(execFile);
const run = (cmd, args) => exec(cmd, args, { maxBuffer: 1 << 26 });
const B = 'out/.bundle-c3';
const OUT = 'out/campagne-3';
const CHROME = ['--log=error', '--browser-executable=/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '--chrome-mode=chrome-for-testing'];
const FILMS = {
  Campagne3Vertical: 'vertical-35s', Campagne3Carre: 'carre-35s', Campagne3Horizontal: 'horizontal-35s',
  Campagne3Statut30Vertical: 'statut-whatsapp-30s', Campagne3Court15Vertical: 'vertical-15s',
};
for (const [id, slug] of Object.entries(FILMS)) FILMS[`${id}Voix`] = `${slug}-voix`;
const STILLS = { Campagne3MiniatureVerticale: 'miniature-verticale', Campagne3MiniatureHorizontale: 'miniature-horizontale' };
const MIN_PSNR = 42;

const only = process.argv.slice(2);
const pick = (o) => Object.entries(o).filter(([id]) => !only.length || only.includes(id));
const work = mkdtempSync(path.join(tmpdir(), 'c3-'));
const name = (n) => `f${String(n).padStart(5, '0')}.jpeg`;

/** Rend le film en images et les renomme f00000.jpeg, f00001.jpeg… */
async function frames(id, dir) {
  await run('npx', ['remotion', 'render', B, id, dir, '--sequence', '--image-format=jpeg', '--jpeg-quality=95', '--muted', '--concurrency=2', ...CHROME]);
  const files = readdirSync(dir).filter((f) => f.endsWith('.jpeg'));
  for (const f of files) renameSync(path.join(dir, f), path.join(dir, name(Number(f.match(/(\d+)\.jpeg$/)[1]))));
  return files.length;
}
/** PSNR image par image entre deux entrées ffmpeg. */
async function psnr(a, b, log) {
  await run('ffmpeg', ['-v', 'error', '-i', a, '-i', b, '-lavfi', `psnr=stats_file=${log}`, '-f', 'null', '-']);
  return readFileSync(log, 'utf8').trim().split('\n').map((l) => { const v = l.match(/psnr_avg:(\S+)/)[1]; return v === 'inf' ? 99 : Number(v); });
}

async function film([id, slug]) {
  const d = path.join(work, slug);
  const [a, b, fix] = ['a', 'b', 'fix'].map((x) => path.join(d, x));
  mkdirSync(fix, { recursive: true });
  const n = await frames(id, a);
  if ((await frames(id, b)) !== n) throw new Error(`${slug} : nombre d'images différent`);
  const scores = await psnr(path.join(a, 'f%05d.jpeg'), path.join(b, 'f%05d.jpeg'), path.join(d, 'ab.log'));
  if (scores.length !== n) throw new Error(`${slug} : comparaison incomplète`);
  const bad = scores.flatMap((v, i) => (v < MIN_PSNR ? [i] : []));
  const redo = async (i) => {
    for (let k = 0; k < 4; k++) {
      const f = path.join(fix, name(i));
      await run('npx', ['remotion', 'still', B, id, f, `--frame=${i}`, '--image-format=jpeg', '--jpeg-quality=95', '--overwrite', ...CHROME]);
      for (const x of [a, b]) {
        if ((await psnr(f, path.join(x, name(i)), path.join(d, `${i}.log`)))[0] >= MIN_PSNR) return copyFileSync(f, path.join(a, name(i)));
      }
    }
    throw new Error(`${slug} : l'image ${i} ne concorde jamais`);
  };
  const queue = [...bad];
  await Promise.all([0, 1, 2].map(async () => { while (queue.length) await redo(queue.shift()); }));

  const wav = path.join(d, 'son.wav');
  await run('npx', ['remotion', 'render', B, id, wav, '--codec=wav', ...CHROME]);
  const mp4 = `${OUT}/ma-caisse-campagne3-${slug}.mp4`;
  await run('ffmpeg', ['-v', 'error', '-y', '-framerate', '30', '-i', path.join(a, 'f%05d.jpeg'), '-i', wav,
    '-vf', 'scale=in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p',
    '-c:v', 'libx264', '-crf', '18', '-preset', 'medium', '-color_range', 'tv', '-colorspace', 'bt709', '-color_primaries', 'bt709', '-color_trc', 'bt709',
    // Marge pour que le réglage à −14 LUFS et la compression AAC ne saturent pas.
    '-af', `alimiter=limit=${id.endsWith('Voix') ? 0.42 : 0.55}:attack=2:release=60:level=disabled`,
    '-c:a', 'aac', '-b:a', '320k', '-t', String(n / 30), mp4]);
  await run('node', ['scripts/master-audio.mjs', mp4]);
  console.log(`✓ ${slug} : ${n} images, ${bad.length} refaites, toutes concordantes`);
}

mkdirSync(OUT, { recursive: true });
await run('npx', ['remotion', 'bundle', 'src/index.ts', `--out-dir=${B}`, '--log=error']);
const films = pick(FILMS);
let failed = false;
await Promise.all([0, 1].map(async () => {
  while (films.length) await film(films.shift()).catch((e) => { failed = true; console.error(`✗ ${e.message}`); });
}));
for (const [id, slug] of pick(STILLS)) await run('npx', ['remotion', 'still', B, id, `${OUT}/ma-caisse-campagne3-${slug}.png`, '--overwrite', ...CHROME]);
if (failed) { console.error(`Images de travail gardées : ${work}`); process.exit(1); }
rmSync(work, { recursive: true });

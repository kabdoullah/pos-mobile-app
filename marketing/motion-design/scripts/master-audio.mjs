// Mastering : normalise le son des MP4 rendus à −14 LUFS (crête −1 dBTP), sans réencoder l'image.
// Usage : node scripts/master-audio.mjs [fichiers.mp4…]   (par défaut : tous les MP4 de out/)
import { spawnSync, execFileSync } from 'node:child_process';
import { readdirSync, renameSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const out = fileURLToPath(new URL('../out/', import.meta.url));
const args = process.argv.slice(2);
const files = args.length ? args : readdirSync(out).filter((f) => f.endsWith('.mp4')).map((f) => path.join(out, f));

const TARGET = 'I=-14:TP=-1:LRA=11';

for (const file of files) {
  // 1re passe : mesure (ffmpeg écrit le rapport JSON sur stderr).
  const probe = spawnSync('ffmpeg', ['-hide_banner', '-nostats', '-i', file, '-af', `loudnorm=${TARGET}:print_format=json`, '-f', 'null', '-'], {
    encoding: 'utf8',
  });
  const report = probe.stderr;
  const m = JSON.parse(report.slice(report.lastIndexOf('{'), report.lastIndexOf('}') + 1));
  // 2e passe : correction linéaire à partir des mesures, image copiée telle quelle.
  const filter = `loudnorm=${TARGET}:measured_I=${m.input_i}:measured_TP=${m.input_tp}:measured_LRA=${m.input_lra}:measured_thresh=${m.input_thresh}:offset=${m.target_offset}:linear=true`;
  const tmp = file.replace(/\.mp4$/, '.master.mp4');
  execFileSync('ffmpeg', ['-hide_banner', '-v', 'error', '-y', '-i', file, '-c:v', 'copy', '-af', filter, '-ar', '48000', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', tmp]);
  renameSync(tmp, file);
  console.log(`✓ ${path.basename(file)} : ${m.input_i} LUFS → −14 LUFS`);
}

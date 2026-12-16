// Contrôle visuel : rend quelques images d'une composition en PNG (un seul bundle).
// Usage : node scripts/preview-stills.mjs MaCaisseVertical 10 150 300 [--safe] [--out=dossier]
import { bundle } from '@remotion/bundler';
import { renderStill, selectComposition } from '@remotion/renderer';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

const root = fileURLToPath(new URL('..', import.meta.url));
const args = process.argv.slice(2);
const id = args[0] ?? 'MaCaisseVertical';
const safe = args.includes('--safe');
const outArg = args.find((a) => a.startsWith('--out='));
const outDir = outArg ? outArg.slice(6) : path.join(root, 'out', 'stills');
const frames = args.slice(1).filter((a) => !a.startsWith('--')).map(Number);
mkdirSync(outDir, { recursive: true });

const serveUrl = await bundle({ entryPoint: path.join(root, 'src', 'index.ts') });
const inputProps = { showSafeZone: safe, musicVolume: 0.62, sfxVolume: 1 };
const composition = await selectComposition({ serveUrl, id, inputProps });
for (const frame of frames.length ? frames : [0]) {
  const output = path.join(outDir, `${id}-${String(frame).padStart(4, '0')}.png`);
  await renderStill({ composition, serveUrl, output, frame, inputProps });
  console.log(`✓ ${output}`);
}

// Contrôle visuel : une image par phrase du tutoriel, dans un seul navigateur.
// Avec « verticales » à la place des numéros : une image par phrase des versions verticales.
// Usage : node scripts/tutoriel-controle.mjs <dossier de sortie> [chapitres, ex. 1,2,3] [position dans la phrase, 0 à 1]
import { openBrowser, renderStill, selectComposition } from '@remotion/renderer';
import { readFileSync } from 'node:fs';
const [sortie, liste, pos = '0.7'] = process.argv.slice(2);
const { chapitres, verticales } = JSON.parse(readFileSync(new URL('../src/tutoriel/montage.json', import.meta.url), 'utf8'));
const films = liste === 'verticales' ? verticales : chapitres;
const voulus = liste === 'verticales' ? verticales.map((c) => c.slug) : liste ? liste.split(',').map(Number) : chapitres.map((c) => c.n);
const serveUrl = new URL('../out/.bundle-tuto', import.meta.url).pathname.replaceAll('%20', ' ');
const chromeMode = 'chrome-for-testing';
const browserExecutable = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const navigateur = await openBrowser('chrome', { browserExecutable, chromeMode });
const file = films.filter((c) => voulus.includes(c.slug ?? c.n)).flatMap((c) => c.phrases.map((p) => ({ c: c.slug ?? c.n, n: c.slug ? `${c.slug}-${p.n}` : p.n, frame: p.de + Math.round(p.duree * Number(pos)) })));
const comps = {};
for (const c of voulus) comps[c] = await selectComposition({ serveUrl, id: typeof c === 'string' ? `TutorielVertical-${c}` : `TutorielChapitre${c}`, puppeteerInstance: navigateur, browserExecutable, chromeMode });
const ouvrier = async () => {
  for (let x = file.shift(); x; x = file.shift())
    await renderStill({ serveUrl, composition: comps[x.c], frame: x.frame, output: `${sortie}/${x.n}.jpeg`, imageFormat: 'jpeg', scale: 0.34, puppeteerInstance: navigateur, browserExecutable, chromeMode });
};
await Promise.all([ouvrier(), ouvrier(), ouvrier()]);
await navigateur.close({ silent: true });

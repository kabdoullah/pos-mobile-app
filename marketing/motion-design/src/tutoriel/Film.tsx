/**
 * Tutoriel vidéo : captures réelles du téléphone, commentées pas à pas.
 * `montage.json` est écrit par `scripts/tutoriel-montage.py` ; ne pas l'éditer à la main.
 */
import React from 'react';
import { AbsoluteFill, Easing, Freeze, Img, OffthreadVideo, Sequence, interpolate, staticFile, useCurrentFrame, useVideoConfig } from 'remotion';
import { Audio } from '@remotion/media';
import { brand, fonts } from '../config/theme';
import { StoreBadges } from '../components/Showcase';
import montage from './montage.json';

interface Clip { src: string; a: number; vitesse: number; de: number; avant: number; jeu: number; duree: number }
interface Appui { f: number; x: number; y: number; cadre: number[] }
interface Phrase { n: number; de: number; duree: number; parle: number; voix: boolean; etape: string; repere: number[] | null; clips: Clip[]; taps: Appui[]; sousTitres: { texte: string; de: number; a: number }[] }
interface Plan { f: number; z: number; y: number }
/** `n` vaut 0 pour une version verticale ; `appel` est l'image où commence l'écran de fin. */
export interface Chapitre { n: number; slug?: string; titre: string; duree: number; appel: number | null; phrases: Phrase[]; camera: Plan[] }
export const chapitres = montage.chapitres as Chapitre[];
export const verticales = montage.verticales as Chapitre[];
export const dureeTotale = chapitres.reduce((s, c) => s + c.duree, 0);

const ECRAN = { w: 1080, h: 2268 };
const doux = Easing.bezier(0.45, 0, 0.15, 1);
const borne = { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' } as const;

/** Position de la caméra : fondu de 20 images d'un cadrage au suivant. */
const cadrer = (camera: Plan[], frame: number): { z: number; y: number } => {
  let v = { z: camera[0]!.z, y: camera[0]!.y };
  for (const c of camera.slice(1)) {
    if (frame < c.f) break;
    const p = interpolate(frame, [c.f, c.f + 20], [0, 1], { ...borne, easing: doux });
    v = { z: v.z + (c.z - v.z) * p, y: v.y + (c.y - v.y) * p };
  }
  return v;
};

/** Un extrait : image fixe avant, lecture, puis image fixe jusqu'à la fin de la phrase. */
const Extrait: React.FC<{ clip: Clip }> = ({ clip }) => {
  const src = staticFile(`tutoriel/ecrans/${clip.src}.mp4`);
  const style: React.CSSProperties = { width: '100%', height: '100%', display: 'block' };
  const fin = clip.a + Math.round(clip.jeu * clip.vitesse);
  const apres = clip.duree - clip.avant - clip.jeu;
  return (
    <>
      {clip.avant > 0 && (
        <Sequence durationInFrames={clip.avant}><Freeze frame={0}><OffthreadVideo src={src} trimBefore={clip.a} muted style={style} /></Freeze></Sequence>
      )}
      <Sequence from={clip.avant} durationInFrames={clip.jeu}><OffthreadVideo src={src} trimBefore={clip.a} playbackRate={clip.vitesse} muted style={style} /></Sequence>
      {apres > 0 && (
        <Sequence from={clip.avant + clip.jeu} durationInFrames={apres}><Freeze frame={0}><OffthreadVideo src={src} trimBefore={fin} muted style={style} /></Freeze></Sequence>
      )}
    </>
  );
};

/** Cadre autour du bouton, puis doigt et onde au moment de l'appui. */
const Doigt: React.FC<{ tap: Appui }> = ({ tap }) => {
  const f = useCurrentFrame() - tap.f;
  if (f < -24 || f > 14) return null;
  const [x1, y1, x2, y2] = tap.cadre as [number, number, number, number];
  const vu = interpolate(f, [-24, -14, 0, 4], [0, 1, 1, 0], borne);
  const doigt = interpolate(f, [-12, -3, 2, 8], [0, 1, 1, 0], borne);
  const onde = interpolate(f, [0, 12], [0, 1], borne);
  const grand = (x2 - x1) * (y2 - y1) > 500000;
  return (
    <>
      {!grand && <div style={{ position: 'absolute', left: x1 - 8, top: y1 - 8, width: x2 - x1 + 16, height: y2 - y1 + 16, boxSizing: 'border-box', border: '9px solid #E08A2E', borderRadius: 30, opacity: vu, boxShadow: '0 0 0 6px rgba(224,138,46,0.25)' }} />}
      {f >= 0 && <div style={{ position: 'absolute', left: tap.x - 130 * onde, top: tap.y - 130 * onde, width: 260 * onde, height: 260 * onde, boxSizing: 'border-box', border: '10px solid #E08A2E', borderRadius: '50%', opacity: 1 - onde }} />}
      <div style={{ position: 'absolute', left: tap.x - 52, top: tap.y - 52, width: 104, height: 104, boxSizing: 'border-box', borderRadius: '50%', background: 'rgba(224,138,46,0.55)', border: '7px solid #fff', boxShadow: '0 8px 28px rgba(0,0,0,0.35)', opacity: doigt, transform: `scale(${interpolate(f, [-12, -2, 0, 5], [1.5, 1.05, 0.8, 1], borne)})` }} />
    </>
  );
};

/** Entoure ce que la voix cite, sans simuler d'appui. */
const Repere: React.FC<{ cadre: number[]; duree: number }> = ({ cadre, duree }) => {
  const f = useCurrentFrame();
  const [x1, y1, x2, y2, debut, fin] = cadre as [number, number, number, number, number?, number?];
  const de = debut === undefined ? Math.round(duree * 0.35) : debut * 30;
  const a = fin === undefined ? duree : fin * 30;
  const vu = interpolate(f, [de, de + 10, a - 10, a], [0, 1, 1, 0], borne);
  return <div style={{ position: 'absolute', left: x1 + 4, top: y1 - 6, width: x2 - x1 - 8, height: y2 - y1 + 12, boxSizing: 'border-box', border: '9px solid #E08A2E', borderRadius: 30, opacity: vu, boxShadow: '0 0 0 6px rgba(224,138,46,0.25)' }} />;
};

const Telephone: React.FC<{ ch: Chapitre }> = ({ ch }) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const vertical = height > width;
  const zone = vertical ? { cx: width / 2, haut: 470, bas: 1540 } : { cx: 1450, haut: 0, bas: height };
  const { z, y } = cadrer(ch.camera, frame);
  const plein = ((zone.bas - zone.haut - (vertical ? 20 : 90)) / ECRAN.h) * ECRAN.w;
  const large = plein + ((vertical ? 900 : 740) - plein) * z;
  const k = large / ECRAN.w;
  const h = ECRAN.h * k;
  const milieu = (zone.haut + zone.bas) / 2;
  const marge = vertical ? 10 : 45;
  const libre = milieu - y * k;
  const top = h <= zone.bas - zone.haut - 2 * marge + 1 ? milieu - h / 2 : Math.min(zone.haut + marge, Math.max(zone.bas - marge - h, libre));
  const bord = 26 * k + 6;
  return (
    <div style={{ position: 'absolute', left: 0, right: 0, top: zone.haut, height: zone.bas - zone.haut, overflow: 'hidden' }}>
      <div style={{ position: 'absolute', left: zone.cx - large / 2 - bord, top: top - zone.haut - bord, width: large + 2 * bord, height: h + 2 * bord, borderRadius: 90 * k + bord, background: '#1D1511', boxShadow: '0 30px 80px rgba(60,30,14,0.35)' }} />
      <div style={{ position: 'absolute', left: zone.cx - large / 2, top: top - zone.haut, width: large, height: h, borderRadius: 80 * k, overflow: 'hidden', background: '#EDEBE6' }}>
        <div style={{ position: 'absolute', width: ECRAN.w, height: ECRAN.h, transform: `scale(${k})`, transformOrigin: '0 0' }}>
          {ch.phrases.map((p, i) => (
            // La première image couvre le carton de titre, la dernière reste jusqu'à la fin du chapitre.
            <React.Fragment key={p.n}>
              {i === 0 && <Sequence durationInFrames={p.de}><Freeze frame={0}><Extrait clip={{ ...p.clips[0]!, de: 0, avant: 0, jeu: 1, duree: 1 }} /></Freeze></Sequence>}
              {p.clips.map((c, j) => {
                const reste = i === ch.phrases.length - 1 && j === p.clips.length - 1 ? ch.duree - p.de - p.duree : 0;
                return <Sequence key={j} name={`${p.n} ${c.src}`} from={p.de + c.de} durationInFrames={c.duree + reste}><Extrait clip={{ ...c, duree: c.duree + reste }} /></Sequence>;
              })}
              <Sequence from={p.de} durationInFrames={p.duree + 20} layout="none">{p.repere && <Repere cadre={p.repere} duree={p.duree} />}{p.taps.map((t, j) => <Doigt key={j} tap={t} />)}</Sequence>
            </React.Fragment>
          ))}
        </div>
      </div>
    </div>
  );
};

/** Consigne courte de l'étape en cours. */
const Consigne: React.FC<{ ch: Chapitre }> = ({ ch }) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const vertical = height > width;
  const p = ch.phrases.find((x) => frame >= x.de && frame < x.de + x.duree) ?? ch.phrases[ch.phrases.length - 1]!;
  const v = interpolate(frame, [p.de, p.de + 12], [0, 1], { ...borne, easing: Easing.out(Easing.cubic) });
  const etapes = ch.phrases.filter((x) => x.etape);
  const rang = etapes.findIndex((x) => x.n === p.n);
  return (
    <div style={{ position: 'absolute', fontFamily: fonts.sans, color: brand.ink, ...(vertical ? { left: 60, right: 60, top: 150, textAlign: 'center' } : { left: 100, width: 880, top: 120 }) }}>
      <div style={{ fontSize: 34, fontWeight: 600, color: '#945935' }}>{ch.n ? `Chapitre ${ch.n}` : 'Ma Caisse'}</div>
      <div style={{ fontSize: vertical ? 46 : 44, fontWeight: 600, letterSpacing: '-0.02em', marginTop: 4, color: '#6A4A38' }}>{ch.titre}</div>
      {p.etape && (
        <div style={{ marginTop: vertical ? 26 : 130, opacity: v, transform: `translateY(${(1 - v) * 22}px)` }}>
          <div style={{ fontSize: vertical ? 62 : 82, fontWeight: 600, lineHeight: 1.12, letterSpacing: '-0.03em', textWrap: 'balance' }}>{p.etape}</div>
        </div>
      )}
      {!vertical && p.etape && (
        <div style={{ display: 'flex', gap: 12, marginTop: 46 }}>
          {etapes.map((x, i) => <div key={x.n} style={{ width: 54, height: 9, borderRadius: 5, background: i <= rang ? '#A8653D' : '#DFCBB8' }} />)}
        </div>
      )}
    </div>
  );
};

const SousTitres: React.FC<{ ch: Chapitre }> = ({ ch }) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const vertical = height > width;
  const tous = ch.phrases.flatMap((p) => p.sousTitres.map((s) => ({ texte: s.texte, de: p.de + s.de * 30, a: p.de + s.a * 30 })));
  const centre = vertical || (ch.appel !== null && frame >= ch.appel);
  const i = tous.findIndex((s, k) => frame >= s.de - 2 && frame < Math.min(s.a + 10, (tous[k + 1]?.de ?? Infinity) - 2));
  if (i < 0) return null;
  return (
    <div style={{ position: 'absolute', display: 'flex', ...(vertical ? { left: 50, right: 50, top: 1590, justifyContent: 'center' } : { left: 100, width: centre ? 1720 : 900, bottom: 80, justifyContent: centre ? 'center' : 'flex-start' }) }}>
      <span style={{ fontFamily: fonts.sans, fontWeight: 600, fontSize: vertical ? 48 : 42, lineHeight: 1.25, letterSpacing: '-0.01em', color: brand.cream, background: 'rgba(43,20,9,0.92)', borderRadius: 18, padding: '12px 28px 14px', maxWidth: 900, textAlign: centre ? 'center' : 'left' }}>{tous[i]!.texte}</span>
    </div>
  );
};

/** Carton de titre du chapitre, qui se retire vers le haut. */
const Carton: React.FC<{ ch: Chapitre }> = ({ ch }) => {
  const frame = useCurrentFrame();
  const { width, height } = useVideoConfig();
  const vertical = height > width;
  const fin = ch.phrases[0]!.de;
  if (frame > fin + 4) return null;
  const sort = interpolate(frame, [fin - 14, fin + 2], [0, 1], { ...borne, easing: Easing.in(Easing.cubic) });
  const p = interpolate(frame, [2, 18], [0, 1], { ...borne, easing: Easing.out(Easing.cubic) });
  const intro = ch.n === 1;
  return (
    <AbsoluteFill style={{ background: brand.cacaoDeep, transform: `translateY(${-sort * 100}%)`, alignItems: 'center', justifyContent: 'center', fontFamily: fonts.sans, color: brand.cream, textAlign: 'center' }}>
      <div style={{ opacity: p, transform: `translateY(${(1 - p) * 30}px)`, display: 'flex', flexDirection: 'column', alignItems: 'center', padding: '0 80px' }}>
        <Img src={staticFile('brand/icone-1024.png')} style={{ width: intro ? 210 : 110, borderRadius: '22%' }} />
        {intro ? (
          <>
            <div style={{ fontSize: vertical ? 104 : 128, fontWeight: 600, letterSpacing: '-0.035em', marginTop: 34 }}>Ma Caisse</div>
            <div style={{ fontSize: 48, fontWeight: 500, color: brand.gold, marginTop: 8 }}>Le tutoriel complet, pas à pas</div>
          </>
        ) : (
          <>
            <div style={{ fontSize: 40, fontWeight: 600, color: brand.gold, marginTop: 36 }}>{ch.n ? `Chapitre ${ch.n}` : 'Ma Caisse'}</div>
            <div style={{ fontSize: vertical ? 88 : 104, fontWeight: 600, letterSpacing: '-0.035em', lineHeight: 1.08, marginTop: 10, maxWidth: 1400, textWrap: 'balance' }}>{ch.titre}</div>
          </>
        )}
      </div>
    </AbsoluteFill>
  );
};

/** Fin du tutoriel : logo et badges officiels, sur la dernière phrase. */
const Appel: React.FC<{ de: number }> = ({ de }) => {
  const { width, height } = useVideoConfig();
  const frame = useCurrentFrame() - de;
  if (frame < 0) return null;
  const p = interpolate(frame, [0, 16], [0, 1], { ...borne, easing: Easing.out(Easing.cubic) });
  return (
    <AbsoluteFill style={{ background: brand.cacaoDeep, opacity: p, alignItems: 'center', justifyContent: 'center', fontFamily: fonts.sans, color: brand.cream, textAlign: 'center' }}>
      <Img src={staticFile('brand/icone-1024.png')} style={{ width: 180, borderRadius: '22%' }} />
      <div style={{ fontSize: height > width ? 92 : 108, fontWeight: 600, letterSpacing: '-0.035em', margin: '30px 60px 44px' }}>À vous de jouer</div>
      <StoreBadges height={height > width ? 100 : 112} start={de + 14} />
    </AbsoluteFill>
  );
};

const SonChapitre: React.FC<{ ch: Chapitre }> = ({ ch }) => (
  <>
    {ch.phrases.map((p) => (
      <Sequence key={p.n} from={p.de} durationInFrames={p.duree + 20} layout="none">
        {p.voix && <Audio src={staticFile(`audio/tutoriel/voix/${p.n}.wav`)} />}
        {p.taps.map((t, i) => <Sequence key={i} from={t.f} durationInFrames={12} layout="none"><Audio src={staticFile('audio/sfx/tap.wav')} volume={0.28} /></Sequence>)}
      </Sequence>
    ))}
  </>
);

export const FilmChapitre: React.FC<{ ch: Chapitre }> = ({ ch }) => {
  return (
    <AbsoluteFill style={{ background: 'linear-gradient(160deg, #FBF3E6 0%, #F3E1CB 100%)' }}>
      <Telephone ch={ch} />
      <Consigne ch={ch} />
      {ch.appel !== null && <Appel de={ch.appel} />}
      <SousTitres ch={ch} />
      <Carton ch={ch} />
      <SonChapitre ch={ch} />
    </AbsoluteFill>
  );
};

const THEME = 40 * 30;
/** Musique en boucle : discrète sous la voix, un peu plus présente sur les cartons. */
const Musique: React.FC<{ debuts: { de: number; ch: Chapitre }[]; total: number }> = ({ debuts, total }) => {
  const niveau = (f: number): number => {
    const b = debuts.filter((x) => f >= x.de).pop() ?? debuts[0]!;
    const parole = b.ch.phrases[0]!.de;
    const bas = interpolate(f - b.de, [0, 8, parole - 10, parole + 4], [0.05, 0.2, 0.2, 0.05], borne);
    return bas * interpolate(f, [0, 10, total - 45, total - 2], [0, 1, 1, 0], borne);
  };
  return (
    <>
      {Array.from({ length: Math.ceil(total / THEME) }, (_, i) => (
        <Sequence key={i} from={i * THEME} durationInFrames={THEME} layout="none"><Audio src={staticFile('audio/music/ma-caisse-theme.wav')} volume={(f) => niveau(f + i * THEME)} /></Sequence>
      ))}
    </>
  );
};

/** Une version verticale (`slug`), un chapitre seul (`n`) ou tout le tutoriel (`n` = 0). */
export const Tutoriel: React.FC<{ n: number; slug?: string }> = ({ n, slug }) => {
  const liste = slug ? verticales.filter((c) => c.slug === slug) : n ? chapitres.filter((c) => c.n === n) : chapitres;
  let t = 0;
  const debuts = liste.map((ch) => { const de = t; t += ch.duree; return { de, ch }; });
  return (
    <AbsoluteFill>
      {debuts.map(({ de, ch }) => <Sequence key={ch.n} name={`${ch.n}. ${ch.titre}`} from={de} durationInFrames={ch.duree}><FilmChapitre ch={ch} /></Sequence>)}
      <Musique debuts={debuts} total={t} />
    </AbsoluteFill>
  );
};

/** Miniature YouTube : lisible en tout petit, donc peu de mots et un vrai écran de l'app. */
export const MiniatureTutoriel: React.FC = () => (
  <AbsoluteFill style={{ background: 'linear-gradient(135deg, #6B3C25 0%, #4A2716 100%)', fontFamily: fonts.sans, color: brand.cream }}>
    <div style={{ position: 'absolute', left: 64, top: 58, display: 'flex', alignItems: 'center', gap: 22 }}>
      <Img src={staticFile('brand/icone-1024.png')} style={{ width: 92, borderRadius: '22%' }} />
      <div style={{ fontSize: 58, fontWeight: 600, letterSpacing: '-0.03em' }}>Ma Caisse</div>
    </div>
    <div style={{ position: 'absolute', left: 60, top: 206, width: 740, fontSize: 134, fontWeight: 600, lineHeight: 0.98, letterSpacing: '-0.045em' }}>Tutoriel complet</div>
    <div style={{ position: 'absolute', left: 64, top: 520, fontSize: 50, fontWeight: 600, color: '#3A2015', background: brand.gold, borderRadius: 18, padding: '14px 28px 18px' }}>Pas à pas, pour débutants</div>
    <div style={{ position: 'absolute', left: 812, top: 40, width: 400, height: 840, borderRadius: 56, background: '#1D1511', padding: 12, boxShadow: '0 30px 80px rgba(0,0,0,0.5)', transform: 'rotate(4deg)' }}>
      <div style={{ width: 376, height: 816, borderRadius: 46, overflow: 'hidden', background: '#EDEBE6' }}>
        <OffthreadVideo src={staticFile('tutoriel/ecrans/ch14-1.mp4')} trimBefore={30} muted style={{ width: 376, display: 'block' }} />
      </div>
    </div>
  </AbsoluteFill>
);

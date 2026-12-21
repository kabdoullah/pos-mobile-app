/**
 * Écrans propres à la campagne 3, dessinés d'après le code de l'app 1.8.1
 * (`sale_checkout_page.dart`, `sale_confirmation_sheet.dart`,
 * `sync_status_page.dart`). Vendre et Stock viennent de la campagne 2.
 */
import React from 'react';
import { Icon } from '../components/primitives';
import { Dot } from '../campagne2/kit';
import { SH, SW } from '../campagne2/phone';
import { StatusBar } from '../campagne2/screens';
import { fcfa, formatNumber, product } from '../campagne2/data';
import { CHANGE, RECEIVED, TOTAL, offlineSale } from './data';
import { ui } from './theme';

const TAB: React.CSSProperties = { fontFeatureSettings: '"tnum" 1' };
export type Net = { time: string; bars: number[]; wifi: number };
export const OFF: Net = { time: '12:04', bars: [0, 0, 0, 0], wifi: 0 };
export const ON: Net = { time: '12:26', bars: [1, 1, 1, 1], wifi: 1 };

/** Remplace la barre d'état d'un écran de la campagne 2 qui la dessine pleine. */
export const StatusOverride: React.FC<{ net: Net }> = ({ net }) => (
  <div style={{ position: 'absolute', left: 0, right: 0, top: 0, height: 50, background: ui.canvas, zIndex: 151 }}>
    <StatusBar {...net} />
  </div>
);

const Btn: React.FC<{ label: string; top: number; left?: number; right?: number; h?: number; primary?: boolean; disabled?: boolean; pressed?: number }> = ({ label, top, left = 16, right = 16, h = 48, primary = false, disabled = false, pressed = 0 }) => (
  <div
    style={{
      position: 'absolute', left, right, top, height: h, borderRadius: 8, display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 16, fontWeight: 600,
      background: primary ? (disabled ? ui.sunken : pressed > 0 ? ui.actionText : ui.action) : ui.surface,
      border: primary ? 'none' : `1px solid ${disabled ? ui.border : ui.borderStrong}`,
      color: disabled ? ui.textDisabled : primary ? '#FFFFFF' : ui.text,
      transform: `scale(${1 - pressed * 0.03})`,
      ...TAB,
    }}
  >
    {label}
  </div>
);

export const VALIDATE = { x: 201, y: 800 } as const;
export const CASH_10000 = { x: 322, y: 596 } as const;

/** Encaisser, en espèces : 10 000 reçus pour 5 500. */
export const Checkout: React.FC<{ net: Net; received: boolean; press?: number }> = ({ net, received, press = 0 }) => (
  <div style={{ position: 'absolute', inset: 0, background: ui.canvas }}>
    <StatusBar {...net} />
    <div style={{ position: 'absolute', left: 16, right: 16, top: 72, height: 40, display: 'flex', alignItems: 'center', gap: 28 }}>
      <Icon name="back" size={24} color={ui.text} stroke={1.9} />
      <span style={{ fontSize: 22, fontWeight: 600, flex: 1 }}>Encaisser</span>
      <span style={{ fontSize: 16, fontWeight: 600, color: ui.textSecondary }}>Vider</span>
    </div>
    <div style={{ position: 'absolute', left: 16, right: 16, top: 136, display: 'flex', justifyContent: 'space-between', fontSize: 16, fontWeight: 600, color: ui.textSecondary }}>
      <span>Articles · 3</span>
      <span style={{ fontSize: 14, fontWeight: 500 }}>Touchez pour modifier</span>
    </div>
    {offlineSale.lines.map((l, i) => {
      const p = product(l.id);
      return (
        <div key={l.id} style={{ position: 'absolute', left: 0, top: 168 + i * 67, width: SW, height: 67, background: ui.surface, borderBottom: `1px solid ${ui.border}`, display: 'flex', alignItems: 'center', gap: 12, padding: '0 16px' }}>
          <div style={{ width: 40, height: 40, borderRadius: 8, background: ui.sunken, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
            <Icon name="cube" size={19} color={ui.textSecondary} stroke={1.6} />
          </div>
          <div style={{ flex: 1 }}>
            <div style={{ fontSize: 16 }}>{p.name}</div>
            <div style={{ fontSize: 14, color: ui.textSecondary, ...TAB }}>{l.qty} × {fcfa(p.price)}</div>
          </div>
          <span style={{ fontSize: 16, alignSelf: 'flex-start', marginTop: 14, ...TAB }}>{fcfa(p.price * l.qty)}</span>
        </div>
      );
    })}
    <div style={{ position: 'absolute', left: 16, right: 16, top: 318 }}>
      <div style={{ display: 'flex', alignItems: 'center', gap: 8, color: ui.actionText, fontSize: 16, fontWeight: 600, paddingBottom: 12, borderBottom: `1px solid ${ui.border}` }}>
        <Icon name="tag" size={20} color={ui.actionText} stroke={1.7} />
        Remise sur le total
      </div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginTop: 10 }}>
        <span style={{ fontSize: 16, fontWeight: 500 }}>Total</span>
        <span style={{ fontSize: 24, fontWeight: 600, ...TAB }}>{fcfa(TOTAL)}</span>
      </div>
    </div>
    <div style={{ position: 'absolute', left: 16, top: 422, fontSize: 14, fontWeight: 500, color: ui.textSecondary }}>Paiement</div>
    <div style={{ position: 'absolute', left: 16, right: 16, top: 446, height: 48, borderRadius: 8, background: ui.sunken, display: 'flex', padding: 4, fontSize: 16 }}>
      {['Espèces', 'Mobile money', 'Les deux'].map((m, i) => (
        <span key={m} style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', borderRadius: 6, background: i === 0 ? ui.surface : 'transparent', color: i === 0 ? ui.text : ui.textSecondary, fontWeight: i === 0 ? 600 : 500 }}>{m}</span>
      ))}
    </div>
    <div style={{ position: 'absolute', left: 16, top: 506, fontSize: 14, fontWeight: 500 }}>Montant reçu</div>
    <div style={{ position: 'absolute', left: 16, right: 16, top: 528, height: 42, borderRadius: 8, border: `1px solid ${ui.borderStrong}`, background: ui.surface, display: 'flex', alignItems: 'center', padding: '0 16px', fontSize: received ? 20 : 16, fontWeight: received ? 600 : 400, color: received ? ui.text : ui.textSecondary, ...TAB }}>
      {formatNumber(received ? RECEIVED : TOTAL)}
    </div>
    <div style={{ position: 'absolute', left: 16, right: 16, top: 578, display: 'flex', gap: 8 }}>
      {['Exact', formatNumber(6000), formatNumber(RECEIVED)].map((label, i) => {
        const on = received ? i === 2 : i === 0;
        return (
          <span key={label} style={{ flex: 1, height: 44, borderRadius: 8, border: on ? `2px solid ${ui.action}` : `1px solid ${ui.border}`, background: ui.surface, display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 16, fontWeight: on ? 600 : 500, ...TAB }}>{label}</span>
        );
      })}
    </div>
    <div style={{ position: 'absolute', left: 0, top: 712, width: SW, height: SH - 712, background: ui.surface, borderTop: `1px solid ${ui.border}` }}>
      <div style={{ position: 'absolute', left: 16, right: 16, top: 10, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <span style={{ fontSize: 16, color: ui.textSecondary }}>À rendre au client</span>
        <span style={{ fontSize: 32, fontWeight: 600, ...TAB }}>{fcfa(received ? CHANGE : 0)}</span>
      </div>
      <Btn label="Valider la vente" top={60} h={56} primary pressed={press} />
    </div>
  </div>
);

export const PRINT = { x: 201, y: 610 } as const;

/** Feuille « Vente enregistrée » hors ligne : en attente, monnaie, PDF indisponible. */
export const DoneSheet: React.FC<{ rise: number; printed: boolean; press?: number }> = ({ rise, printed, press = 0 }) => {
  const top = 398;
  const shift = printed ? 24 : 0;
  return (
    <>
      <div style={{ position: 'absolute', inset: 0, background: ui.scrim, opacity: rise, zIndex: 152 }} />
      <div style={{ position: 'absolute', left: 0, top: top + (1 - rise) * (SH - top), width: SW, height: SH - top + 20, background: ui.surface, borderRadius: '16px 16px 0 0', zIndex: 153 }}>
        <div style={{ position: 'absolute', left: 16, top: 24, fontSize: 20, fontWeight: 600 }}>Vente enregistrée</div>
        <div style={{ position: 'absolute', left: 16, top: 58 }}>
          <Dot color={ui.warning} label="En attente de synchro · n° de reçu au retour du réseau" size={13.5} />
        </div>
        <div style={{ position: 'absolute', left: 16, right: 16, top: 92, height: 66, borderTop: `1px solid ${ui.border}`, borderBottom: `1px solid ${ui.border}`, display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <span style={{ fontSize: 16, color: ui.textSecondary }}>À rendre au client</span>
          <span style={{ fontSize: 32, fontWeight: 600, ...TAB }}>{fcfa(CHANGE)}</span>
        </div>
        <Btn label={printed ? 'Imprimer de nouveau' : 'Imprimer le reçu'} top={176} h={56} primary pressed={press} />
        {printed ? <div style={{ position: 'absolute', left: 16, top: 236 }}><Dot color={ui.success} label="Reçu imprimé" size={14} /></div> : null}
        <Btn label="WhatsApp" top={240 + shift} right={SW / 2 + 4} />
        <Btn label="Reçu PDF" top={240 + shift} left={SW / 2 + 4} disabled />
        <Btn label="Nouvelle vente" top={296 + shift} />
        <div style={{ position: 'absolute', left: 30, right: 30, top: 354 + shift, textAlign: 'center', fontSize: 14, lineHeight: 1.4, color: ui.textSecondary }}>Le reçu PDF sera disponible au retour de la connexion.</div>
      </div>
    </>
  );
};

/** Paramètres › Synchronisation : ce qui attend, puis « Tout est envoyé ». */
export const SyncScreen: React.FC<{ net: Net; pending: number; online: boolean; sending: boolean }> = ({ net, pending, online, sending }) => (
  <div style={{ position: 'absolute', inset: 0, background: ui.canvas }}>
    <StatusBar {...net} />
    <div style={{ position: 'absolute', left: 16, right: 16, top: 72, height: 40, display: 'flex', alignItems: 'center', gap: 28 }}>
      <Icon name="back" size={24} color={ui.text} stroke={1.9} />
      <span style={{ fontSize: 22, fontWeight: 600 }}>Synchronisation</span>
    </div>
    <div style={{ position: 'absolute', left: 16, right: 16, top: 132, padding: 16, borderRadius: 12, background: ui.surface, border: `1px solid ${ui.border}`, minHeight: 116 }}>
      <div style={{ fontSize: 16, color: ui.textSecondary }}>En attente d’envoi</div>
      <div style={{ fontSize: 32, fontWeight: 600, margin: '4px 0', ...TAB }}>{pending === 0 ? 'Tout est envoyé' : pending === 1 ? '1 modification' : `${pending} modifications`}</div>
      <div style={{ fontSize: 16, color: ui.textSecondary, lineHeight: 1.45 }}>{pending === 0 ? 'Ventes, retours, produits et caisse sont à jour sur le serveur.' : 'Gardées sur ce téléphone, rien n’est perdu.'}</div>
    </div>
    <div style={{ position: 'absolute', left: 16, right: 16, top: 296, opacity: online ? 0 : 1 }}>
      <Dot color={ui.textSecondary} label="Pas de réseau" size={16} weight={600} />
      <div style={{ marginTop: 4, fontSize: 16, lineHeight: 1.45, color: ui.textSecondary }}>Ventes et caisse fonctionnent. L’envoi reprendra tout seul au retour de la connexion.</div>
    </div>
    <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, height: 112, background: ui.surface, borderTop: `1px solid ${ui.border}` }}>
      <Btn label={sending ? 'Envoi en cours…' : 'Envoyer maintenant'} top={12} h={56} primary disabled={!online} />
    </div>
  </div>
);

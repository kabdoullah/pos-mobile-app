# Script de voix off — Ma Caisse (40 s)

Version prévue pour une **voix humaine ivoirienne**, chaleureuse et posée : celle d'un commerçant qui parle à un autre, pas d'un présentateur.
La vidéo actuelle n'a pas de voix : elle se comprend avec les textes à l'écran. Ce script se cale sur la même timeline (`src/config/timeline.json`, 30 i/s, 112,5 BPM).

Conseils d'enregistrement :
- Débit d'environ 2,5 mots par seconde, sans précipitation. Les silences laissent la place aux effets sonores (bip, imprimante, coupure réseau).
- Prononcer « FCFA » « éf-cé-éf-a » ou dire simplement « francs ».
- Enregistrer en WAV 48 kHz, 24 bits, dans une pièce sans écho. Garder 1 s de silence au début et à la fin.
- Au mixage : musique abaissée de 6 dB sous la voix (`musicVolume` ≈ 0,3), voix vers −16 LUFS, master final vers −14 LUFS.

| Temps | Scène | Voix off | À l'écran |
|---|---|---|---|
| 0,0 – 4,2 s | 1. Accroche | « Vous gérez encore votre boutique… dans un cahier ? » *(petite pause, ton complice)* | Le cahier, le total raturé |
| 4,3 – 8,5 s | 2. Révélation | « Découvrez Ma Caisse. Votre commerce, tout simplement. » | Logo, liste des produits |
| 8,6 – 14,4 s | 3. Vente | « Vous touchez le produit, ou vous scannez le code-barres. Vous encaissez. C'est fait. » | Vente de 3 500 FCFA, monnaie rendue |
| 14,4 – 19,2 s | 4. Stock | « Le stock se met à jour tout seul, et vous voyez tout de suite ce qui va manquer. » | Sucre : 5 → 4, « Stock bas » |
| 19,2 – 24,0 s | 5. Caisse | « Le soir, vous fermez la caisse : vous savez exactement ce que vous avez encaissé. » | Clôture, écart 0 FCFA |
| 24,0 – 29,3 s | 6. Reçus | « Un reçu propre pour chaque client : imprimé, ou envoyé sur WhatsApp. » | Imprimante Bluetooth, message |
| 29,3 – 34,1 s | 7. Hors ligne | « Pas de réseau ? Pas de problème. Vous continuez à vendre. Tout se synchronise au retour d'Internet. » | Vente hors ligne, puis « À jour » |
| 34,1 – 40,0 s | 8. Appel à l'action | « Ma Caisse, c'est gratuit. Téléchargez-la sur Google Play ou l'App Store. Ma Caisse : votre commerce sous contrôle. » | Logo, badges, signature |

Environ 95 mots : le script tient dans les 40 s avec de l'air.

## Ce qu'il ne faut pas dire

Le script ne promet que ce que l'application 1.7.0 fait réellement :
- le mobile money est **enregistré** comme mode de paiement : l'application n'encaisse pas à la place de l'opérateur ;
- les alertes de stock sont des **indicateurs à l'écran**, pas des notifications ;
- le reçu PDF demande une connexion : on ne l'associe pas au hors ligne ;
- le billetage et les entrées/sorties de caisse sont réservés aux formules payantes : on ne les cite pas à côté de « gratuit ».

Si la voix est ajoutée, placer le fichier dans `public/audio/voix-off.wav`, ajouter `<Audio src={staticFile('audio/voix-off.wav')} />` dans `Soundtrack` (`src/Main.tsx`), puis baisser `musicVolume`.

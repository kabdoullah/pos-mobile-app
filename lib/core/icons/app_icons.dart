import 'package:flutter/widgets.dart';

/// Icônes de l'app : la famille Phosphor (licence MIT), embarquée dans
/// `assets/fonts/`.
///
/// Les constantes sont déclarées ici plutôt que par un paquet :
/// `phosphor_flutter` 2.1.0 ne compile plus depuis que `IconData` est `final`.
/// Elles doivent rester `const` : Flutter retire alors des polices les icônes
/// inutilisées à la compilation.
///
/// Le trait normal sert partout ; la version pleine (`…Fill`) est réservée à
/// l'onglet ouvert. Une icône seule porte toujours un nom pour les lecteurs
/// d'écran.
abstract final class AppIcons {
  static const String _regular = 'Phosphor';
  static const String _fill = 'PhosphorFill';

  /// Accueil, boutique.
  static const IconData storefront = IconData(0xe470, fontFamily: _regular);

  /// Vendre, caisse.
  static const IconData cashRegister = IconData(0xed80, fontFamily: _regular);

  /// Stock, produit sans photo.
  static const IconData package = IconData(0xe390, fontFamily: _regular);

  /// Historique, reçu.
  static const IconData receipt = IconData(0xe3ec, fontFamily: _regular);

  /// Paramètres.
  static const IconData gearSix = IconData(0xe272, fontFamily: _regular);

  /// Rechercher.
  static const IconData magnifyingGlass = IconData(
    0xe30c,
    fontFamily: _regular,
  );

  /// Scanner un code-barres.
  static const IconData barcode = IconData(0xe0b8, fontFamily: _regular);

  /// Imprimer.
  static const IconData printer = IconData(0xe3dc, fontFamily: _regular);

  /// Ajouter.
  static const IconData plus = IconData(0xe3d4, fontFamily: _regular);

  /// Enlever un.
  static const IconData minus = IconData(0xe32a, fontFamily: _regular);

  /// Fermer, effacer.
  static const IconData x = IconData(0xe4f6, fontFamily: _regular);

  /// Choisi, terminé.
  static const IconData check = IconData(0xe182, fontFamily: _regular);

  /// Ouvrir le détail.
  static const IconData caretRight = IconData(0xe13a, fontFamily: _regular);

  /// Élément précédent.
  static const IconData caretLeft = IconData(0xe138, fontFamily: _regular);

  /// Retour.
  static const IconData arrowLeft = IconData(0xe058, fontFamily: _regular);

  /// Déplier vers le haut.
  static const IconData caretUp = IconData(0xe13c, fontFamily: _regular);

  /// Baisse.
  static const IconData caretDown = IconData(0xe136, fontFamily: _regular);

  /// Affichage en grille.
  static const IconData squaresFour = IconData(0xe464, fontFamily: _regular);

  /// Affichage en liste.
  static const IconData listBullets = IconData(0xe2f2, fontFamily: _regular);

  /// Supprimer.
  static const IconData trash = IconData(0xe4a6, fontFamily: _regular);

  /// Modifier.
  static const IconData pencilSimple = IconData(0xe3b4, fontFamily: _regular);

  /// Personne.
  static const IconData user = IconData(0xe4c2, fontFamily: _regular);

  /// Équipe.
  static const IconData users = IconData(0xe4d6, fontFamily: _regular);

  /// Accès protégé.
  static const IconData lockSimple = IconData(0xe308, fontFamily: _regular);

  /// Montrer le mot de passe.
  static const IconData eye = IconData(0xe220, fontFamily: _regular);

  /// Masquer le mot de passe.
  static const IconData eyeSlash = IconData(0xe224, fontFamily: _regular);

  /// Prendre une photo.
  static const IconData camera = IconData(0xe10e, fontFamily: _regular);

  /// Hors ligne.
  static const IconData cloudSlash = IconData(0xe1b6, fontFamily: _regular);

  /// Tout est envoyé.
  static const IconData cloudCheck = IconData(0xe1b0, fontFamily: _regular);

  /// Synchroniser, réessayer.
  static const IconData arrowsClockwise = IconData(
    0xe094,
    fontFamily: _regular,
  );

  /// À surveiller.
  static const IconData warning = IconData(0xe4e0, fontFamily: _regular);

  /// Information.
  static const IconData info = IconData(0xe2ce, fontFamily: _regular);

  /// Catégorie, remise.
  static const IconData tag = IconData(0xe478, fontFamily: _regular);

  /// Espèces.
  static const IconData money = IconData(0xe588, fontFamily: _regular);

  /// Mobile money, téléphone.
  static const IconData deviceMobile = IconData(0xe1e0, fontFamily: _regular);

  /// Envoyer par WhatsApp.
  static const IconData whatsappLogo = IconData(0xe5d0, fontFamily: _regular);

  /// Écrire un e-mail.
  static const IconData envelope = IconData(0xe214, fontFamily: _regular);

  /// Appeler.
  static const IconData phone = IconData(0xe3b8, fontFamily: _regular);

  /// Reçu PDF, document.
  static const IconData fileText = IconData(0xe23a, fontFamily: _regular);

  /// Exporter, partager.
  static const IconData export = IconData(0xeaf0, fontFamily: _regular);

  /// Choisir une date.
  static const IconData calendarBlank = IconData(0xe10a, fontFamily: _regular);

  /// Mouvement de caisse ou de stock.
  static const IconData arrowsDownUp = IconData(0xe098, fontFamily: _regular);

  /// Retour d'articles.
  static const IconData arrowUUpLeft = IconData(0xe08a, fontFamily: _regular);

  /// Aide.
  static const IconData question = IconData(0xe3e8, fontFamily: _regular);

  /// Se déconnecter.
  static const IconData signOut = IconData(0xe42a, fontFamily: _regular);

  /// Copier.
  static const IconData copy = IconData(0xe1ca, fontFamily: _regular);

  /// Autres actions.
  static const IconData dotsThreeVertical = IconData(
    0xe208,
    fontFamily: _regular,
  );

  /// Imprimante Bluetooth.
  static const IconData bluetooth = IconData(0xe0da, fontFamily: _regular);

  /// Produit favori, offre.
  static const IconData star = IconData(0xe46a, fontFamily: _regular);

  /// Heure, en attente.
  static const IconData clock = IconData(0xe19a, fontFamily: _regular);

  /// Effacer un chiffre.
  static const IconData backspace = IconData(0xe0ae, fontFamily: _regular);

  /// Lampe du scanner.
  static const IconData flashlight = IconData(0xe246, fontFamily: _regular);

  /// Sécurité.
  static const IconData shieldCheck = IconData(0xe40c, fontFamily: _regular);

  /// Thème clair.
  static const IconData sun = IconData(0xe472, fontFamily: _regular);

  /// Accueil, boutique, onglet ouvert.
  static const IconData storefrontFill = IconData(0xe470, fontFamily: _fill);

  /// Vendre, caisse, onglet ouvert.
  static const IconData cashRegisterFill = IconData(0xed80, fontFamily: _fill);

  /// Stock, produit sans photo, onglet ouvert.
  static const IconData packageFill = IconData(0xe390, fontFamily: _fill);

  /// Historique, reçu, onglet ouvert.
  static const IconData receiptFill = IconData(0xe3ec, fontFamily: _fill);

  /// Paramètres, onglet ouvert.
  static const IconData gearSixFill = IconData(0xe272, fontFamily: _fill);

  /// Toutes les icônes, par nom : planche de contrôle des tests.
  @visibleForTesting
  static const Map<String, IconData> all = {
    'storefront': storefront,
    'cashRegister': cashRegister,
    'package': package,
    'receipt': receipt,
    'gearSix': gearSix,
    'magnifyingGlass': magnifyingGlass,
    'barcode': barcode,
    'printer': printer,
    'plus': plus,
    'minus': minus,
    'x': x,
    'check': check,
    'caretRight': caretRight,
    'caretLeft': caretLeft,
    'arrowLeft': arrowLeft,
    'caretUp': caretUp,
    'caretDown': caretDown,
    'squaresFour': squaresFour,
    'listBullets': listBullets,
    'trash': trash,
    'pencilSimple': pencilSimple,
    'user': user,
    'users': users,
    'lockSimple': lockSimple,
    'eye': eye,
    'eyeSlash': eyeSlash,
    'camera': camera,
    'cloudSlash': cloudSlash,
    'cloudCheck': cloudCheck,
    'arrowsClockwise': arrowsClockwise,
    'warning': warning,
    'info': info,
    'tag': tag,
    'money': money,
    'deviceMobile': deviceMobile,
    'whatsappLogo': whatsappLogo,
    'envelope': envelope,
    'phone': phone,
    'fileText': fileText,
    'export': export,
    'calendarBlank': calendarBlank,
    'arrowsDownUp': arrowsDownUp,
    'arrowUUpLeft': arrowUUpLeft,
    'question': question,
    'signOut': signOut,
    'copy': copy,
    'dotsThreeVertical': dotsThreeVertical,
    'bluetooth': bluetooth,
    'star': star,
    'clock': clock,
    'backspace': backspace,
    'flashlight': flashlight,
    'shieldCheck': shieldCheck,
    'sun': sun,
    'storefrontFill': storefrontFill,
    'cashRegisterFill': cashRegisterFill,
    'packageFill': packageFill,
    'receiptFill': receiptFill,
    'gearSixFill': gearSixFill,
  };
}

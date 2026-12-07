import 'dart:io';

import 'package:dio/dio.dart';

import 'api_exception.dart';

const _detailMap = <String, String>{
  // Authentification
  'This phone number is already registered.': 'Ce numéro est déjà enregistré.',
  'Phone number does not exist (check the number of digits and prefix).':
      "Ce numéro n'existe pas, vérifiez-le.",
  'Phone number does not exist (unknown country code).':
      "Ce numéro n'existe pas, vérifiez-le.",
  'Phone number must be a mobile number.':
      'Saisissez un numéro mobile (01, 05 ou 07).',
  'This email is already registered.': 'Cet email est déjà enregistré.',
  'A verified email cannot be changed.':
      'Cette adresse est déjà confirmée et ne peut plus être modifiée.',
  'Invalid phone number or password.': 'Numéro ou mot de passe incorrect.',
  'Invalid email or password.': 'Email ou mot de passe incorrect.',
  'Account is disabled.': 'Le compte est désactivé.',
  'Invalid password.': 'Mot de passe incorrect.',
  'You do not have permission to do this.':
      "Vous n'avez pas accès à cette action.",
  'Sign in with your PIN to do this.':
      'Saisissez votre PIN pour faire cette action.',
  'Invalid or expired refresh token.':
      'Session expirée, veuillez vous reconnecter',
  'User not found or disabled.': 'Utilisateur introuvable ou désactivé',
  'Invalid or expired token.': 'Lien invalide ou expiré',
  'Not authenticated': 'Authentification requise',
  'Invalid device refresh.': 'Session expirée, veuillez vous reconnecter',
  // Appareils (phase 3 Business)
  'Only the store owner can enroll a device.':
      'Seul le propriétaire peut enregistrer cet appareil.',
  'Step-up authentication required.': 'Confirmez avec votre mot de passe.',
  'Device not found.': 'Appareil introuvable.',
  'This request does not come from an enrolled device.':
      'Cet appareil n’est pas enregistré : reconnectez-vous pour '
      'l’enregistrer.',
  'Close the cash session open on this device first.':
      'Clôturez d’abord la caisse ouverte sur cet appareil.',
  'Invalid credentials': 'Session expirée, veuillez vous reconnecter',
  // Rate limiting (429)
  'Too many requests. Try again later.':
      'Trop de tentatives. Réessayez dans quelques minutes.',
  // Catalogue
  'Product not found.': 'Produit introuvable',
  'A product with this barcode already exists.':
      'Un produit avec ce code-barres existe déjà',
  // Ventes
  'Sale not found.': 'Vente introuvable',
  // Boutiques
  'Store not found.': 'Boutique introuvable',
  'Store is suspended.': 'Votre boutique est suspendue.',
  'A store already exists for this user.':
      'Une boutique existe déjà pour cet utilisateur',
  // Synchro
  'since must be timezone-aware': 'Paramètre de date invalide',
};

/// Messages par code d'erreur (stables, contrairement aux détails).
const _codeMap = <String, String>{
  // Employés (phase 7a Business)
  'OWNER_PIN_MIGRATION_REQUIRED':
      'Définissez d’abord votre code PIN à 6 chiffres.',
  'DEVICES_OUTDATED':
      'Mettez l’application à jour sur tous les appareils de la boutique, '
      'ou retirez l’ancien appareil.',
  'MEMBER_NAME_TAKEN': 'Ce nom est déjà utilisé par un membre de la boutique.',
  'OWNER_NOT_EDITABLE': 'Le propriétaire se modifie depuis son compte.',
  'ACTIVATION_INVALID':
      'Code faux, expiré ou déjà utilisé. Demandez un nouveau code au '
      'propriétaire.',
};

/// Convertit n'importe quelle exception en message utilisateur en français.
String errorToFrench(Object e) {
  // Erreur Dio brute (non convertie par le repository) : on la convertit ici,
  // en gardant l'exception du projet si un intercepteur l'a déjà produite.
  if (e is DioException) {
    final wrapped = e.error;
    // Erreur inattendue côté app (requête invalide, fichier illisible…), sans
    // échange réseau : ce n'est pas une coupure, ne pas l'annoncer comme telle.
    if (e.type == DioExceptionType.unknown &&
        wrapped is! SocketException &&
        wrapped is! HttpException &&
        wrapped is! NetworkException) {
      return 'Une erreur est survenue.';
    }
    return errorToFrench(
      wrapped is NetworkException ? wrapped : parseException(e),
    );
  }
  if (e is ApiException) {
    final byCode = _codeMap[e.code];
    if (byCode != null) return byCode;
    final known = _detailMap[e.message];
    if (known != null) return known;
    // Le détail Pydantic varie selon le défaut ("must have an @-sign"…) :
    // seul le champ concerné est stable.
    if (e.code == 'VALIDATION_ERROR' && e.field == 'email') {
      return 'Adresse email invalide.';
    }
    return _statusMessage(e.statusCode);
  }
  if (e is ConnectionException) {
    return e.message; // déjà en français
  }
  return 'Une erreur est survenue.';
}

/// Message selon le code HTTP quand le détail renvoyé n'est pas connu.
String _statusMessage(int statusCode) => switch (statusCode) {
  401 => 'Session expirée, veuillez vous reconnecter',
  403 => "Vous n'avez pas accès à cette action.",
  404 => 'Élément introuvable. Synchronisez puis réessayez.',
  409 => 'Conflit avec une modification récente. Actualisez puis réessayez.',
  422 || 400 => 'Les informations saisies sont invalides.',
  429 => 'Trop de tentatives. Réessayez dans quelques minutes.',
  >= 500 => 'Le serveur a rencontré un problème. Réessayez dans un instant.',
  _ => 'Une erreur est survenue.',
};

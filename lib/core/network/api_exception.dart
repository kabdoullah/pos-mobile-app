import 'dart:io';

import 'package:dio/dio.dart';

/// Exception de base pour toutes les erreurs réseau.
sealed class NetworkException implements Exception {
  /// Crée une NetworkException avec un message destiné à l'utilisateur.
  NetworkException(this.message);

  /// Message destiné à l'utilisateur, en français.
  final String message;
}

/// Aucune réponse du serveur. Un seul type pour toutes les pannes (le PIN
/// hors ligne et le renouvellement de session en dépendent) ; le message, en
/// français, dit laquelle et quoi faire.
class ConnectionException extends NetworkException {
  /// Aucun réseau sur l'appareil.
  ConnectionException() : super(offlineMessage);

  /// Connexion jamais ouverte sur ce réseau : DNS en panne ou filtré, Wi-Fi
  /// sans accès à internet, ou délai de connexion dépassé.
  ConnectionException.serverNotFound() : super(serverNotFoundMessage);

  /// Serveur trouvé mais injoignable (connexion refusée ou coupée).
  ConnectionException.unreachable() : super(unreachableMessage);

  /// Connecté, mais l'envoi ou la réponse dépasse le délai.
  ConnectionException.timeout() : super(timeoutMessage);

  /// Message affiché sans aucun réseau.
  static const offlineMessage =
      'Pas de connexion internet. Activez le Wi-Fi ou les données mobiles.';

  /// Message affiché quand le nom du serveur est introuvable.
  static const serverNotFoundMessage =
      'Serveur Ma Caisse introuvable sur ce réseau. Essayez un autre Wi-Fi '
      'ou les données mobiles.';

  /// Message affiché quand le serveur est injoignable.
  static const unreachableMessage =
      'Le serveur Ma Caisse ne répond pas. Réessayez dans quelques minutes.';

  /// Message affiché quand le délai est dépassé.
  static const timeoutMessage =
      'La connexion est trop lente. Réessayez ou changez de réseau.';
}

/// L'API a renvoyé un 4xx ou 5xx avec un corps d'erreur structuré.
/// Fournit un code d'erreur lisible par la machine, un message utilisateur et
/// un champ optionnel.
class ApiException extends NetworkException {
  /// Crée une ApiException.
  ApiException({
    required this.statusCode,
    required this.code,
    required String detail,
    this.field,
  }) : super(detail);

  /// Code de statut HTTP (400–599).
  final int statusCode;

  /// Code d'erreur lisible par la machine (ex. 'INVALID_EMAIL').
  final String code;

  /// Nom du champ concerné en cas d'erreur de validation (optionnel).
  final String? field;
}

/// 401 Unauthorized — token invalide ou expiré, rafraîchissement échoué.
/// Étend ApiException pour conserver le statut HTTP et le code d'erreur.
class UnauthorizedException extends ApiException {
  /// Crée une UnauthorizedException.
  UnauthorizedException({
    required super.code,
    required super.detail,
    super.field,
  }) : super(statusCode: 401);
}

/// 401 DEVICE_REVOKED — cet appareil a été retiré de la boutique (par le
/// propriétaire, par sécurité ou après une réinitialisation du mot de passe).
/// Aucun renouvellement n'est tenté : jetons et secret sont effacés, la base
/// locale et la file de synchronisation sont conservées.
class DeviceRevokedException extends UnauthorizedException {
  /// Crée une DeviceRevokedException.
  DeviceRevokedException({required super.detail}) : super(code: errorCode);

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'DEVICE_REVOKED';
}

/// 403 STEP_UP_REQUIRED — action sensible sans jeton d'authentification
/// renforcée valide (absent, expiré ou obtenu sur un autre appareil) :
/// redemander le mot de passe.
class StepUpRequiredException extends ApiException {
  /// Crée une StepUpRequiredException.
  StepUpRequiredException({required super.detail})
    : super(statusCode: 403, code: errorCode);

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'STEP_UP_REQUIRED';
}

/// 401 OPERATOR_SESSION_EXPIRED — la session d'opérateur a pris fin (12 h
/// dépassées, PIN changé ou réinitialisé, membre désactivé) : PIN redemandé,
/// aucun renouvellement.
class OperatorSessionExpiredException extends UnauthorizedException {
  /// Crée une OperatorSessionExpiredException.
  OperatorSessionExpiredException({required super.detail})
    : super(code: errorCode);

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'OPERATOR_SESSION_EXPIRED';
}

/// 403 PIN_INVALID — PIN faux. [retryAfter] : attente imposée par le barème
/// à partir de cet échec (5e échec et suivants), sinon null. Jamais réessayé
/// automatiquement (un 403, pas un 401).
class PinInvalidException extends ApiException {
  /// Crée une PinInvalidException.
  PinInvalidException({required super.detail, this.retryAfter})
    : super(statusCode: 403, code: errorCode);

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'PIN_INVALID';

  /// Attente avant le prochain essai, ou null.
  final Duration? retryAfter;
}

/// 429 PIN_LOCKED — attente du barème en cours.
class PinWaitException extends ApiException {
  /// Crée une PinWaitException.
  PinWaitException({required super.detail, required this.retryAfter})
    : super(statusCode: 429, code: errorCode);

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'PIN_LOCKED';

  /// Attente restante.
  final Duration retryAfter;
}

/// 403 PIN_BLOCKED — 10 échecs : le PIN doit être réinitialisé (propriétaire :
/// mot de passe puis nouveau PIN).
class PinBlockedException extends ApiException {
  /// Crée une PinBlockedException.
  PinBlockedException({required super.detail})
    : super(statusCode: 403, code: errorCode);

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'PIN_BLOCKED';
}

/// 403 PIN_NOT_SET — le membre n'a pas de PIN serveur (propriétaire :
/// migration ; employé : activation).
class PinNotSetException extends ApiException {
  /// Crée une PinNotSetException.
  PinNotSetException({required super.detail})
    : super(statusCode: 403, code: errorCode);

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'PIN_NOT_SET';
}

/// 422 PIN_TOO_WEAK — PIN prévisible. [reason] : `details.reason` du serveur
/// (`repeated`, `sequence`, `pattern`, `common`, `predictable_date`).
class PinTooWeakException extends ApiException {
  /// Crée une PinTooWeakException.
  PinTooWeakException({required super.detail, this.reason})
    : super(statusCode: 422, code: errorCode, field: 'pin');

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'PIN_TOO_WEAK';

  /// Motif du refus, ou null.
  final String? reason;
}

/// 403 PERMISSION_DENIED — le rôle du membre n'accorde pas cette action.
/// Le rôle a pu changer : le profil est relu ; ni déconnexion ni
/// renouvellement du jeton.
class PermissionDeniedException extends ApiException {
  /// Crée une PermissionDeniedException.
  PermissionDeniedException({required super.detail})
    : super(statusCode: 403, code: errorCode);

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'PERMISSION_DENIED';
}

/// 403 OPERATOR_SESSION_REQUIRED — boutique avec des employés actifs et
/// requête faite avec le jeton de l'appareil seul : PIN redemandé, jamais de
/// déconnexion.
class OperatorSessionRequiredException extends ApiException {
  /// Crée une OperatorSessionRequiredException.
  OperatorSessionRequiredException({required super.detail})
    : super(statusCode: 403, code: errorCode);

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'OPERATOR_SESSION_REQUIRED';
}

/// 409 Conflict — conflit de synchro ou violation de contrainte d'unicité.
/// Étend ApiException pour conserver le statut HTTP et le code d'erreur.
class ConflictException extends ApiException {
  /// Crée une ConflictException.
  ConflictException({required super.code, required super.detail, super.field})
    : super(statusCode: 409);
}

/// 403 STORE_SUSPENDED — la plateforme a suspendu la boutique. Temporaire :
/// rien de ce qui attend l'envoi ne doit être abandonné.
class StoreSuspendedException extends ApiException {
  /// Crée une StoreSuspendedException.
  StoreSuspendedException({
    required super.detail,
    this.supportContact,
    this.supportWhatsApp,
  }) : super(statusCode: 403, code: errorCode);

  /// Code d'erreur renvoyé par l'API.
  static const errorCode = 'STORE_SUSPENDED';

  /// Contact du support à afficher (téléphone ou email), null s'il n'est pas
  /// configuré côté serveur.
  final String? supportContact;

  /// Numéro WhatsApp du support (indicatif pays inclus), null s'il n'est pas
  /// configuré côté serveur.
  final String? supportWhatsApp;
}

/// La suspension portée par [error] (réponse HTTP, exception déjà convertie ou
/// enveloppée par un intercepteur), ou null s'il s'agit d'une autre erreur.
StoreSuspendedException? storeSuspensionOf(Object error) {
  if (error is StoreSuspendedException) return error;
  if (error is! DioException) return null;
  final wrapped = error.error;
  if (wrapped is StoreSuspendedException) return wrapped;
  final response = error.response;
  if (response?.statusCode != 403 || response?.data is! Map<String, dynamic>) {
    return null;
  }
  final parsed = parseException(error);
  return parsed is StoreSuspendedException ? parsed : null;
}

/// Convertit une DioException en NetworkException propre au projet.
NetworkException parseException(DioException e) {
  // Erreurs réseau (aucune réponse reçue).
  if (e.type == DioExceptionType.connectionTimeout) {
    // Un DNS muet ou lent à répondre « nom inconnu » dépasse ce délai.
    return ConnectionException.serverNotFound();
  }
  if (e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout) {
    return ConnectionException.timeout();
  }
  if (e.type == DioExceptionType.connectionError || e.response == null) {
    return switch (e.error) {
      // Cause déjà connue (échec d'un renouvellement de session).
      final ConnectionException cause => cause,
      SocketException(:final message)
          when message.contains('Failed host lookup') =>
        ConnectionException.serverNotFound(),
      _ => ConnectionException.unreachable(),
    };
  }

  final statusCode = e.response!.statusCode ?? 500;
  final (
    code: code,
    detail: detail,
    field: field,
    supportContact: supportContact,
    supportWhatsApp: supportWhatsApp,
    retryAfter: retryAfter,
    reason: reason,
  ) = _parseBody(
    // Un proxy (502) peut renvoyer du HTML : corps ignoré.
    switch (e.response!.data) {
      final Map<String, dynamic> body => body,
      _ => null,
    },
  );

  // Codes de statut spécifiques.
  if (statusCode == 403 && code == StoreSuspendedException.errorCode) {
    return StoreSuspendedException(
      detail: detail,
      supportContact: supportContact,
      supportWhatsApp: supportWhatsApp,
    );
  }
  if (statusCode == 403 && code == StepUpRequiredException.errorCode) {
    return StepUpRequiredException(detail: detail);
  }
  if (statusCode == 401 && code == DeviceRevokedException.errorCode) {
    return DeviceRevokedException(detail: detail);
  }
  if (statusCode == 401 && code == OperatorSessionExpiredException.errorCode) {
    return OperatorSessionExpiredException(detail: detail);
  }
  if (statusCode == 403 && code == PinInvalidException.errorCode) {
    return PinInvalidException(detail: detail, retryAfter: retryAfter);
  }
  if (statusCode == 429 && code == PinWaitException.errorCode) {
    return PinWaitException(
      detail: detail,
      retryAfter: retryAfter ?? const Duration(seconds: 30),
    );
  }
  if (statusCode == 403 && code == PinBlockedException.errorCode) {
    return PinBlockedException(detail: detail);
  }
  if (statusCode == 403 && code == PinNotSetException.errorCode) {
    return PinNotSetException(detail: detail);
  }
  if (statusCode == 403 && code == PermissionDeniedException.errorCode) {
    return PermissionDeniedException(detail: detail);
  }
  if (statusCode == 403 && code == OperatorSessionRequiredException.errorCode) {
    return OperatorSessionRequiredException(detail: detail);
  }
  if (statusCode == 422 && code == PinTooWeakException.errorCode) {
    return PinTooWeakException(detail: detail, reason: reason);
  }
  if (statusCode == 401) {
    return UnauthorizedException(code: code, detail: detail, field: field);
  }
  if (statusCode == 409) {
    return ConflictException(code: code, detail: detail, field: field);
  }

  // 4xx/5xx génériques.
  return ApiException(
    statusCode: statusCode,
    code: code,
    detail: detail,
    field: field,
  );
}

({
  String code,
  String detail,
  String? field,
  String? supportContact,
  String? supportWhatsApp,
  Duration? retryAfter,
  String? reason,
})
_parseBody(Map<String, dynamic>? data) {
  if (data == null) {
    return (
      code: 'UNKNOWN',
      detail: 'Erreur serveur.',
      field: null,
      supportContact: null,
      supportWhatsApp: null,
      retryAfter: null,
      reason: null,
    );
  }

  // Lecture tolérante : un champ au mauvais type (ex. `detail` en liste,
  // format 422 par défaut de FastAPI) ne doit pas faire planter le parsing.
  String? stringOf(String key) {
    final value = data[key];
    return value is String ? value : null;
  }

  final code = stringOf('code') ?? 'UNKNOWN';
  final detail = stringOf('detail') ?? 'Erreur serveur.';
  final field = stringOf('field');
  final details = data['details'];
  String? detailValue(String key) {
    if (details is! Map<String, dynamic>) return null;
    final value = details[key];
    // Le serveur envoie ses détails en texte ; un nombre est toléré.
    final text = (value is num ? value.toString() : value as String?)?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  final retrySeconds = int.tryParse(detailValue('retry_after_seconds') ?? '');
  return (
    code: code,
    detail: detail,
    field: field,
    supportContact: detailValue('support_contact'),
    supportWhatsApp: detailValue('support_whatsapp'),
    retryAfter: retrySeconds == null ? null : Duration(seconds: retrySeconds),
    reason: detailValue('reason'),
  );
}

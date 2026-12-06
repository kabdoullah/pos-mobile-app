import 'package:dio/dio.dart';

/// Exception de base pour toutes les erreurs réseau.
sealed class NetworkException implements Exception {
  /// Crée une NetworkException avec un message destiné à l'utilisateur.
  NetworkException(this.message);

  /// Message destiné à l'utilisateur, en français.
  final String message;
}

/// Aucune réponse du serveur : réseau injoignable ou délai dépassé.
/// Le message destiné à l'utilisateur est en français.
class ConnectionException extends NetworkException {
  /// Réseau injoignable (pas d'internet, DNS, connexion refusée).
  ConnectionException() : super(offlineMessage);

  /// Délai dépassé : en pratique, le serveur (Render, offre gratuite) sort de
  /// veille et met près d'une minute à répondre.
  ConnectionException.timeout() : super(timeoutMessage);

  /// Message affiché quand le réseau est injoignable.
  static const offlineMessage =
      'Pas de connexion internet. Vérifiez votre réseau puis réessayez.';

  /// Message affiché quand le serveur ne répond pas à temps.
  static const timeoutMessage =
      'Le serveur démarre, cela peut prendre une minute. '
      'Réessayez dans quelques secondes.';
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
  if (e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout) {
    return ConnectionException.timeout();
  }
  if (e.type == DioExceptionType.connectionError || e.response == null) {
    return ConnectionException();
  }

  final statusCode = e.response!.statusCode ?? 500;
  final (
    code: code,
    detail: detail,
    field: field,
    supportContact: supportContact,
    supportWhatsApp: supportWhatsApp,
  ) = _parseBody(
    // Un proxy (Render en veille, 502) peut renvoyer du HTML : corps ignoré.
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
})
_parseBody(Map<String, dynamic>? data) {
  if (data == null) {
    return (
      code: 'UNKNOWN',
      detail: 'Erreur serveur.',
      field: null,
      supportContact: null,
      supportWhatsApp: null,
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
    final value = (details[key] as String?)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  return (
    code: code,
    detail: detail,
    field: field,
    supportContact: detailValue('support_contact'),
    supportWhatsApp: detailValue('support_whatsapp'),
  );
}

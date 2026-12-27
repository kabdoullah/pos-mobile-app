import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../models/auth_models.dart';

part 'auth_remote_datasource.g.dart';

/// Data source distante pour l'authentification via l'API HTTP.
@RestApi()
abstract class AuthRemoteDataSource {
  /// Crée une instance AuthRemoteDataSource.
  factory AuthRemoteDataSource(Dio dio, {String baseUrl}) =
      _AuthRemoteDataSource;

  /// Crée un compte utilisateur.
  /// Endpoint : POST /api/v1/auth/register
  @POST('/api/v1/auth/register')
  Future<RegisterResponseDto> register(@Body() RegisterRequestDto request);

  /// Connexion par téléphone et mot de passe.
  /// Endpoint : POST /api/v1/auth/login
  @POST('/api/v1/auth/login')
  Future<TokenResponseDto> login(@Body() LoginRequestDto request);

  /// Demande un email de réinitialisation du mot de passe.
  /// Endpoint : POST /api/v1/auth/forgot-password
  @POST('/api/v1/auth/forgot-password')
  Future<void> forgotPassword(@Body() ForgotPasswordRequestDto request);

  /// Confirme la réinitialisation du mot de passe.
  /// Endpoint : POST /api/v1/auth/reset-password
  @POST('/api/v1/auth/reset-password')
  Future<void> resetPassword(@Body() ResetPasswordRequestDto request);

  /// Coordonnées du support, lisibles sans être connecté.
  /// Endpoint : GET /api/v1/support
  @GET('/api/v1/support')
  Future<SupportContactDto> getSupportContact();

  /// Renvoie le lien de vérification à l'email de l'utilisateur connecté.
  /// Endpoint : POST /api/v1/auth/resend-verification (204, même si déjà
  /// vérifié ; 429 au-delà de 3 demandes par heure)
  @POST('/api/v1/auth/resend-verification')
  Future<void> resendVerification();

  /// Profil de l'utilisateur connecté (nom affiché sur les reçus).
  /// Endpoint : GET /api/v1/users/me
  @GET('/api/v1/users/me')
  Future<UserMeDto> getMe();

  /// Met à jour le profil.
  /// Endpoint : PATCH /api/v1/users/me
  @PATCH('/api/v1/users/me')
  Future<UserMeDto> updateMe(@Body() UserMeUpdateDto request);

  /// Ajoute un email (comptes créés sans) ou corrige un email non vérifié,
  /// puis envoie le lien de vérification.
  /// Endpoint : PUT /api/v1/users/me/email (403 mot de passe faux, 409 email
  /// déjà pris ou email actuel déjà vérifié)
  @PUT('/api/v1/users/me/email')
  Future<UserMeDto> updateEmail(@Body() UpdateEmailRequestDto request);

  /// Membre de cet appareil (le propriétaire en phase 4).
  /// Endpoint : GET /api/v1/members/me
  @GET('/api/v1/members/me')
  Future<MemberDto> getMyMember();

  /// Ouvre une session d'opérateur par PIN.
  /// Endpoint : POST /api/v1/auth/operator (403 PIN_INVALID, 429
  /// PIN_LOCKED, 403 PIN_BLOCKED, 403 PIN_NOT_SET)
  @POST('/api/v1/auth/operator')
  Future<OperatorTokenDto> openOperatorSession(
    @Body() OperatorLoginRequestDto request,
  );

  /// Active un employé : code du propriétaire et PIN choisi.
  /// Endpoint : POST /api/v1/auth/activate (403 ACTIVATION_INVALID, 422
  /// PIN_TOO_WEAK)
  @POST('/api/v1/auth/activate')
  Future<OperatorTokenDto> activate(@Body() ActivateRequestDto request);

  /// Premier PIN du propriétaire : autorisation reçue à la connexion
  /// ([firstPinToken], ADR-0022 du backend) ou step-up.
  /// Endpoint : POST /api/v1/members/me/pin/initialize (422 PIN_TOO_WEAK,
  /// 409 PIN_ALREADY_SET, 403 STEP_UP_REQUIRED)
  @POST('/api/v1/members/me/pin/initialize')
  Future<OperatorTokenDto> initializePin(
    @Body() PinInitializeRequestDto request, {
    @Header('X-First-Pin-Token') String? firstPinToken,
    @Header('X-Step-Up-Token') String? stepUpToken,
  });

  /// Change le PIN ; sans PIN actuel, le step-up est requis (oublié,
  /// bloqué).
  /// Endpoint : PUT /api/v1/members/me/pin (422 PIN_TOO_WEAK)
  @PUT('/api/v1/members/me/pin')
  Future<OperatorTokenDto> changePin(
    @Body() PinChangeRequestDto request,
    @Header('X-Step-Up-Token') String stepUpToken,
  );

  /// Supprime définitivement le compte et toutes les données de la boutique.
  /// Endpoint : DELETE /api/v1/users/me (403 si le mot de passe est faux)
  @DELETE('/api/v1/users/me')
  Future<void> deleteMe(@Body() DeleteAccountRequestDto request);
}

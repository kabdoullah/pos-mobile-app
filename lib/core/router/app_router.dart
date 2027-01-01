import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:logger/logger.dart';

import 'page_transitions.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/pin_setup_page.dart';
import '../../features/auth/presentation/pages/operator_unlock_page.dart';
import '../../features/members/presentation/pages/member_detail_page.dart';
import '../../features/members/presentation/pages/team_page.dart';
import '../../features/auth/presentation/pages/phone_login_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/auth/presentation/pages/store_setup_page.dart';
import '../../features/auth/presentation/pages/store_suspended_page.dart';
import '../../features/onboarding/presentation/pages/tutorial_page.dart';
import '../../features/onboarding/presentation/pages/welcome_page.dart';
import '../../features/auth/domain/entities/permission.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/providers/permissions_provider.dart';
import '../../features/auth/presentation/widgets/require_permission.dart';
import '../../features/cash_register/presentation/pages/cash_register_page.dart';
import '../../features/cash_register/presentation/pages/cash_session_detail_page.dart';
import '../../features/cash_register/presentation/pages/cash_session_history_page.dart';
import '../../features/cash_register/presentation/pages/close_cash_session_page.dart';
import '../../features/cash_register/presentation/widgets/handover_sheet.dart';
import '../../features/activity/presentation/pages/activity_page.dart';
import '../../features/activity/presentation/pages/operations_to_review_page.dart';
import '../../features/catalog/presentation/pages/categories_page.dart';
import '../../features/catalog/presentation/pages/product_form_page.dart';
import '../../features/catalog/presentation/pages/product_import_page.dart';
import '../../features/catalog/presentation/pages/barcode_scanner_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/inventory/presentation/pages/product_detail_page.dart';
import '../../features/inventory/presentation/pages/stock_history_page.dart';
import '../../features/inventory/presentation/pages/stock_overview_page.dart';
import '../../features/sales/presentation/pages/new_sale_page.dart';
import '../../features/sales/presentation/pages/sale_checkout_page.dart';
import '../../features/sales/presentation/pages/sale_scanner_page.dart';
import '../../features/sales/presentation/pages/sales_history_page.dart';
import '../../features/returns/presentation/pages/sale_return_page.dart';
import '../../features/sales/presentation/pages/sale_detail_page.dart';
import '../../features/sales/domain/entities/sale.dart';
import '../../features/settings/presentation/pages/account_page.dart';
import '../../features/settings/presentation/pages/change_pin_page.dart';
import '../../features/settings/presentation/pages/receipt_settings_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/settings/presentation/pages/rejected_operations_page.dart';
import '../../features/settings/presentation/pages/sync_status_page.dart';
import '../../features/devices/presentation/pages/devices_page.dart';
import '../../features/subscription/domain/entities/subscription.dart';
import '../../features/subscription/presentation/pages/subscription_page.dart';
import '../../features/subscription/presentation/pages/subscription_payment_page.dart';
import '../../features/printing/presentation/pages/bluetooth_setup_page.dart';
import 'main_shell.dart';

part 'app_router.g.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

/// Routes de navigation de l'app.
abstract class Routes {
  /// Écran de démarrage / chargement.
  static const String splash = '/splash';

  /// Parcours d'inscription (inscription par téléphone + mot de passe).
  static const String register = '/register';

  /// Création du PIN après la première connexion.
  static const String pinSetup = '/pin-setup';

  /// Connexion d'un opérateur : choix du profil (appareil partagé), PIN ou
  /// activation d'un employé, sur un seul écran.
  static const String pinLogin = '/pin-login';

  /// Connexion par téléphone pour la récupération de compte / un nouvel
  /// appareil.
  static const String emailLogin = '/email-login';

  /// Nouveau mot de passe, ouvert par le lien de l'email (App Link,
  /// paramètre de requête `token`). Chemin imposé par l'URL de l'email.
  static const String resetPassword = '/auth/reset-password';

  /// Écran de configuration de la boutique.
  static const String storeSetup = '/store-setup';

  /// Tutoriel d'onboarding.
  static const String tutorial = '/tutorial';

  /// « Votre boutique est prête » : après le PIN d'une inscription.
  static const String welcome = '/welcome';

  /// Boutique suspendue par la plateforme : l'app y reste bloquée.
  static const String storeSuspended = '/store-suspended';

  // Les 5 onglets principaux (Racines des branches)

  /// Écran d'accueil / tableau de bord.
  static const String home = '/home';

  /// Vue d'ensemble du stock (produits à réapprovisionner, ajustement rapide).
  static const String inventory = '/stock';

  /// Historique des ventes (ventes passées avec filtre par date).
  static const String salesHistory = '/sales/history';

  /// Page des paramètres.
  static const String settings = '/settings';

  // Sous-routes (Détails)

  /// Création d'un produit.
  static const String productNew = '/catalog/new';

  /// Création d'un produit avec [name] déjà écrit (recherche sans résultat).
  static String productNewNamed(String name) => Uri(
    path: productNew,
    queryParameters: {newProductNameParameter: name},
  ).toString();

  /// Paramètre de [productNewNamed].
  static const String newProductNameParameter = 'nom';

  /// Gestion des catégories (ouverte depuis l'onglet Stock).
  static const String categories = '/catalog/categories';

  /// Fiche produit (paramètre de chemin :id).
  static const String productDetail = '/catalog/:id';

  /// Mouvements de stock de tous les produits.
  static const String stockMovements = '/stock/movements';

  /// Modification d'un produit (paramètre de chemin :id).
  static const String productEdit = '/catalog/:id/edit';

  /// Historique des mouvements de stock d'un produit (paramètre de chemin :id).
  static const String productStockHistory = '/catalog/:id/movements';

  /// Import de produits en masse depuis un fichier CSV/Excel.
  static const String productImport = '/catalog/import';

  /// Modale de scan de code-barres.
  static const String barcodeScanner = '/scan';

  /// Onglet Vendre : catalogue, recherche et panier en cours.
  static const String newSale = '/sales/new';

  /// Fin de vente sur téléphone : Encaisser, puis « Vente enregistrée » à la
  /// même place. Se ferme sans résultat.
  static const String saleCheckout = '/sales/checkout';

  /// Scanner de vente plein écran, en continu. Se ferme avec un
  /// `SaleScannerExit` (encaisser, saisie manuelle) ou `null`.
  static const String saleScanner = '/sales/scan';

  /// Détail d'une vente (reçoit la [Sale] via `extra`).
  static const String saleDetail = '/sales/detail';

  /// Retour d'articles d'une vente (extra : la [Sale]).
  static const String saleReturn = '/sales/return';

  /// « Mon magasin » (nom, adresse, informations fiscales).
  static const String storeSettings = '/settings/store';

  /// « Reçus » (logo, pied de page, aperçu).
  static const String receiptSettings = '/settings/receipts';

  /// « Mon compte » (téléphone, e-mail, nom du vendeur).
  static const String account = '/settings/account';

  /// « Modifier le PIN », depuis « Mon compte ».
  static const String changePin = '/settings/account/pin';

  /// Configuration de l'imprimante Bluetooth.
  static const String bluetoothSetup = '/settings/printer';

  /// État de la synchronisation : ce qui attend, l'éventuel échec.
  static const String syncStatus = '/settings/sync';

  /// Appareils enregistrés de la boutique (propriétaire).
  static const String devices = '/settings/devices';

  /// « Équipe » (propriétaire) : employés, opérations à vérifier,
  /// raccourcis vers l'activité et les appareils.
  static const String team = '/settings/team';

  /// Fiche d'un employé ; `?id=<member_id>`.
  static const String teamMember = '/settings/team/member';

  /// Opérations refusées définitivement par le serveur (propriétaire).
  static const String rejectedOperations = '/settings/rejected';

  /// « Opérations à vérifier » : faites hors ligne pendant un changement de
  /// droits de leur auteur (`activity.view`).
  static const String operationsToReview = '/settings/to-review';

  /// « Activité » de la boutique (`activity.view`, formule Business) ;
  /// `?member=<id>` fixe le membre (fiche d'un employé).
  static const String activity = '/settings/activity';

  /// « Mon abonnement » : formule, statut, formules disponibles (ADR-0017).
  static const String subscription = '/settings/subscription';

  /// Paiement Wave d'une formule (extra : `PlanId`).
  static const String subscriptionPayment = '/settings/subscription/pay';

  /// Caisse : session ouverte (solde, mouvements) ou invitation à ouvrir.
  static const String cashRegister = '/cash';

  /// Clôture de la session de caisse ouverte.
  static const String cashClose = '/cash/close';

  /// Historique des sessions de caisse.
  static const String cashHistory = '/cash/history';

  /// Détail d'une session de caisse (paramètre de chemin :id).
  static const String cashSessionDetail = '/cash/sessions/:id';
}

/// Routes accessibles sans être connecté.
const _publicRoutes = {Routes.register, Routes.emailLogin};

/// Routes du parcours d'authentification (quittées une fois authentifié).
const _authRoutes = {
  Routes.splash,
  Routes.register,
  Routes.emailLogin,
  Routes.pinSetup,
  Routes.pinLogin,
  Routes.storeSetup,
  Routes.storeSuspended,
};

/// Redirection pilotée par l'état d'auth : seule source de la navigation du
/// parcours d'authentification (les pages ne naviguent pas elles-mêmes).
///
/// Retourne la route cible, ou null pour rester sur [location]. Chaque état
/// non authentifié impose une seule route (ou les routes publiques) : pas de
/// boucle possible.
String? authRedirect(AsyncValue<AuthStatus> auth, String? location) {
  // Lien de l'email : ouvrable quel que soit l'état (PIN demandé, connecté…),
  // sinon le lien serait avalé par la redirection d'auth.
  if (location == Routes.resetPassword) return null;
  final target = auth.when(
    loading: () => null,
    // Erreur d'une action (connexion, PIN…) : on reste sur la page qui
    // l'affiche.
    error: (_, _) {
      if (_publicRoutes.contains(location)) return null;
      if (const {Routes.pinLogin, Routes.pinSetup}.contains(location)) {
        return null;
      }
      return Routes.emailLogin;
    },
    data: (status) => switch (status) {
      AuthUnauthenticated() =>
        _publicRoutes.contains(location) ? null : Routes.emailLogin,
      AuthStoreSetupRequired() => Routes.storeSetup,
      AuthPinSetupRequired() => Routes.pinSetup,
      AuthPinRequired() => Routes.pinLogin,
      // Profil et code sur un seul écran (OperatorUnlockPage) : changer de
      // profil ne change pas de route.
      AuthProfileSelection() => Routes.pinLogin,
      AuthActivationRequired() => Routes.pinLogin,
      // Ancien PIN à 4 chiffres, en ligne : choix du PIN à 6 chiffres
      // proposé (« Plus tard » possible), sur l'écran de création du PIN.
      AuthAuthenticated(pinMigrationDue: true) => Routes.pinSetup,
      AuthAuthenticated() =>
        _authRoutes.contains(location) ? Routes.home : null,
      AuthStoreSuspended() => Routes.storeSuspended,
    },
  );
  return target != null && target != location ? target : null;
}

/// Permission exigée par chaque page protégée (phase 5 du backend). Les
/// onglets n'y figurent pas : ils restent visibles et affichent
/// `NoAccessView`. Un nouvel écran protégé s'ajoute ici **et** son point
/// d'entrée est masqué (`RequirePermission`).
const _routePermissions = <String, AppPermission>{
  Routes.productNew: AppPermission.catalogEdit,
  Routes.productEdit: AppPermission.catalogEdit,
  Routes.categories: AppPermission.catalogEdit,
  Routes.productImport: AppPermission.catalogEdit,
  Routes.productDetail: AppPermission.catalogView,
  Routes.stockMovements: AppPermission.catalogView,
  Routes.productStockHistory: AppPermission.catalogView,
  Routes.barcodeScanner: AppPermission.catalogView,
  Routes.saleCheckout: AppPermission.salesCreate,
  Routes.saleScanner: AppPermission.salesCreate,
  Routes.saleDetail: AppPermission.salesViewOwn,
  Routes.saleReturn: AppPermission.returnsCreate,
  Routes.cashHistory: AppPermission.cashView,
  Routes.cashSessionDetail: AppPermission.cashView,
  Routes.cashClose: AppPermission.cashClose,
  Routes.storeSettings: AppPermission.storeSettings,
  Routes.receiptSettings: AppPermission.storeSettings,
  Routes.account: AppPermission.accountManage,
  Routes.changePin: AppPermission.accountManage,
  Routes.subscription: AppPermission.subscriptionManage,
  Routes.subscriptionPayment: AppPermission.subscriptionManage,
  Routes.devices: AppPermission.devicesRevoke,
  Routes.team: AppPermission.membersManage,
  Routes.teamMember: AppPermission.membersManage,
  // Propriétaire : les refus portent sur les membres et leurs rôles.
  Routes.rejectedOperations: AppPermission.membersManage,
  Routes.operationsToReview: AppPermission.activityView,
  Routes.activity: AppPermission.activityView,
};

/// Garde des pages protégées : sans la permission de la page [location]
/// (motif de la route, ex. `/catalog/:id/edit`), retour à l'accueil. Le
/// serveur refuse de toute façon l'action.
String? permissionRedirect(String? location, OperatorPermissions permissions) {
  final required = _routePermissions[location];
  return required == null || permissions.can(required) ? null : Routes.home;
}

/// Configuration racine du routeur.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final logger = Logger();
  logger.i('[Router] Creating router instance');

  late GoRouter router;

  // CORRECTIF ESSENTIEL : Force GoRouter à réévaluer le 'redirect' dès que l'état d'authentification change
  ref.listen(authProvider, (previous, next) {
    logger.i('[Router] Auth state changed, refreshing router');
    router.refresh();
  });

  router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: Routes.splash,
    redirect: (BuildContext context, GoRouterState state) =>
        authRedirect(ref.read(authProvider), state.fullPath) ??
        permissionRedirect(state.fullPath, ref.read(permissionsProvider)),
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: Routes.register,
        pageBuilder: (context, state) =>
            PageTransitions.fade(context, state, const RegisterPage()),
      ),
      GoRoute(
        path: Routes.storeSuspended,
        pageBuilder: (context, state) =>
            PageTransitions.fade(context, state, const StoreSuspendedPage()),
      ),
      GoRoute(
        path: Routes.emailLogin,
        pageBuilder: (context, state) =>
            PageTransitions.fade(context, state, const PhoneLoginPage()),
      ),
      GoRoute(
        path: Routes.resetPassword,
        pageBuilder: (context, state) => PageTransitions.fade(
          context,
          state,
          ResetPasswordPage(token: resetTokenFrom(state.uri)),
        ),
      ),
      GoRoute(
        path: Routes.pinSetup,
        pageBuilder: (context, state) =>
            PageTransitions.fade(context, state, const PinSetupPage()),
      ),
      GoRoute(
        path: Routes.pinLogin,
        pageBuilder: (context, state) =>
            PageTransitions.fade(context, state, const OperatorUnlockPage()),
      ),
      GoRoute(
        path: Routes.storeSetup,
        pageBuilder: (context, state) =>
            PageTransitions.fade(context, state, const StoreSetupPage()),
      ),
      GoRoute(
        path: Routes.tutorial,
        pageBuilder: (context, state) =>
            PageTransitions.fade(context, state, const TutorialPage()),
      ),
      GoRoute(
        path: Routes.welcome,
        pageBuilder: (context, state) =>
            PageTransitions.fade(context, state, const WelcomePage()),
      ),

      // ==========================================
      // IMPLEMENTATION DU STATEFUL SHELL ROUTE
      // ==========================================
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) {
          return PageTransitions.fade(
            context,
            state,
            // Passation de caisse proposée au déverrouillage (TD-5).
            HandoverGate(child: MainShell(navigationShell: navigationShell)),
          );
        },
        // Ordre des branches = ordre de l'enum ShellBranch (main_shell.dart).
        branches: [
          // BRANCHE 1 : ACCUEIL
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          // BRANCHE 2 : VENDRE (caisse). La page reste montée quand on change
          // d'onglet : le panier est conservé, la caméra se coupe d'elle-même.
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.newSale,
                builder: (context, state) => const RequirePermission(
                  permission: AppPermission.salesCreate,
                  fallback: NoAccessView(),
                  child: NewSalePage(),
                ),
              ),
            ],
          ),
          // BRANCHE 3 : STOCK
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.inventory,
                builder: (context, state) => const RequirePermission(
                  permission: AppPermission.catalogView,
                  fallback: NoAccessView(),
                  child: StockOverviewPage(),
                ),
              ),
            ],
          ),
          // BRANCHE 4 : HISTORIQUE DES VENTES
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.salesHistory,
                builder: (context, state) => const RequirePermission(
                  // Caissier : ses ventes du jour seulement (salesScope).
                  permission: AppPermission.salesViewOwn,
                  fallback: NoAccessView(),
                  child: SalesHistoryPage(),
                ),
              ),
            ],
          ),
          // BRANCHE 5 : PARAMÈTRES
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (context, state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),

      // Écrans hors des onglets : plein écran, empilés par-dessus la shell.
      //
      // Ne JAMAIS déclarer une page plein écran comme sous-route d'une branche
      // (même avec parentNavigatorKey racine) : un `push` depuis une page déjà
      // au-dessus de la shell (caisse, détail de vente) reconstruit la shell
      // et fait planter le Navigator (clés de page dupliquées). Les chemins
      // restent ceux d'origine (/catalog/new…), seule la déclaration change.
      GoRoute(
        path: Routes.productNew,
        // extra : code-barres scanné en caisse, pré-rempli dans le formulaire.
        builder: (context, state) => ProductFormPage(
          initialBarcode: state.extra is String ? state.extra! as String : null,
          initialName:
              state.uri.queryParameters[Routes.newProductNameParameter],
        ),
      ),
      GoRoute(
        path: Routes.productImport,
        builder: (context, state) => const ProductImportPage(),
      ),
      GoRoute(
        path: Routes.productEdit,
        builder: (context, state) =>
            ProductFormPage(productId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.productStockHistory,
        builder: (context, state) =>
            StockHistoryPage(productId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.storeSettings,
        builder: (context, state) => const StoreSetupPage(isEditMode: true),
      ),
      GoRoute(
        path: Routes.receiptSettings,
        builder: (context, state) => const ReceiptSettingsPage(),
      ),
      GoRoute(
        path: Routes.account,
        builder: (context, state) => const AccountPage(),
      ),
      GoRoute(
        path: Routes.changePin,
        builder: (context, state) => const ChangePinPage(),
      ),
      GoRoute(
        path: Routes.bluetoothSetup,
        builder: (context, state) => const BluetoothSetupPage(),
      ),
      GoRoute(
        path: Routes.syncStatus,
        builder: (context, state) => const SyncStatusPage(),
      ),
      GoRoute(
        path: Routes.operationsToReview,
        builder: (context, state) => const OperationsToReviewPage(),
      ),
      GoRoute(
        path: Routes.activity,
        builder: (context, state) =>
            ActivityPage(memberId: state.uri.queryParameters['member']),
      ),
      GoRoute(
        path: Routes.rejectedOperations,
        builder: (context, state) => const RejectedOperationsPage(),
      ),
      GoRoute(
        path: Routes.devices,
        builder: (context, state) => const DevicesPage(),
      ),
      GoRoute(path: Routes.team, builder: (context, state) => const TeamPage()),
      GoRoute(
        path: Routes.teamMember,
        builder: (context, state) =>
            MemberDetailPage(memberId: state.uri.queryParameters['id'] ?? ''),
      ),
      GoRoute(
        path: Routes.subscription,
        builder: (context, state) => const SubscriptionPage(),
      ),
      GoRoute(
        path: Routes.subscriptionPayment,
        builder: (context, state) => SubscriptionPaymentPage(
          plan: state.extra is PlanId ? state.extra! as PlanId : PlanId.starter,
        ),
      ),
      GoRoute(
        path: Routes.categories,
        builder: (context, state) => const CategoriesPage(),
      ),
      // Déclarée après /catalog/new, /catalog/import et /catalog/categories :
      // sinon ces segments seraient pris pour un :id.
      GoRoute(
        path: Routes.productDetail,
        // extra : écran d'où l'on vient, dit sur iPhone (« ‹ Stock »).
        builder: (context, state) => ProductDetailPage(
          productId: state.pathParameters['id']!,
          backLabel: state.extra is String ? state.extra! as String : null,
        ),
      ),
      GoRoute(
        path: Routes.stockMovements,
        builder: (context, state) => const StockHistoryPage(),
      ),
      GoRoute(
        path: Routes.saleDetail,
        pageBuilder: (context, state) {
          Sale? sale;
          try {
            sale = state.extra as Sale?;
          } on TypeError {
            sale = null;
          }
          final child = sale == null
              ? const SalesHistoryPage()
              : SaleDetailPage(sale: sale);
          return PageTransitions.scale(context, state, child);
        },
      ),
      GoRoute(
        path: Routes.saleCheckout,
        builder: (context, state) => const SaleCheckoutPage(),
      ),
      GoRoute(
        path: Routes.saleScanner,
        builder: (context, state) => const SaleScannerPage(),
      ),
      GoRoute(
        path: Routes.saleReturn,
        builder: (context, state) {
          final sale = state.extra;
          return sale is Sale
              ? SaleReturnPage(sale: sale)
              : const SalesHistoryPage();
        },
      ),
      GoRoute(
        path: Routes.cashRegister,
        // extra : écran d'où l'on vient, dit sur iPhone (« ‹ Accueil »).
        builder: (context, state) => CashRegisterPage(
          backLabel: state.extra is String ? state.extra! as String : null,
        ),
      ),
      GoRoute(
        path: Routes.cashClose,
        builder: (context, state) => CloseCashSessionPage(
          then: CloseFollowUp.fromQuery(state.uri.queryParameters['then']),
        ),
      ),
      GoRoute(
        path: Routes.cashHistory,
        builder: (context, state) => const CashSessionHistoryPage(),
      ),
      GoRoute(
        path: Routes.cashSessionDetail,
        builder: (context, state) =>
            CashSessionDetailPage(sessionId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.barcodeScanner,
        pageBuilder: (context, state) =>
            PageTransitions.scale(context, state, const BarcodeScannerPage()),
      ),
    ],
  );

  return router;
}

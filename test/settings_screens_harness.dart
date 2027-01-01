import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/providers/connectivity_provider.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/router/main_shell.dart';
import 'package:mobile/core/sync/rejected_operation.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/core/sync/sync_providers.dart';
import 'package:mobile/features/activity/providers/activity_di_providers.dart';
import 'package:mobile/features/auth/domain/entities/account_email.dart';
import 'package:mobile/features/auth/domain/entities/member.dart';
import 'package:mobile/features/auth/domain/entities/permission.dart';
import 'package:mobile/features/auth/domain/entities/store.dart';
import 'package:mobile/features/auth/domain/entities/user.dart';
import 'package:mobile/features/auth/presentation/pages/store_setup_page.dart';
import 'package:mobile/features/auth/presentation/providers/auth_providers.dart';
import 'package:mobile/features/auth/providers/account_email_provider.dart';
import 'package:mobile/features/auth/providers/seller_profile_provider.dart';
import 'package:mobile/features/auth/providers/store_provider.dart';
import 'package:mobile/features/cash_register/providers/cash_register_di_providers.dart';
import 'package:mobile/features/devices/providers/devices_di_providers.dart';
import 'package:mobile/features/members/providers/members_di_providers.dart';
import 'package:mobile/features/onboarding/providers/onboarding_di_providers.dart';
import 'package:mobile/features/printing/domain/repositories/bluetooth_refusal_repository.dart';
import 'package:mobile/features/printing/domain/repositories/printer_repository.dart';
import 'package:mobile/features/printing/domain/repositories/saved_printer_repository.dart';
import 'package:mobile/features/printing/presentation/pages/bluetooth_setup_page.dart';
import 'package:mobile/features/printing/presentation/providers/printer_provider.dart';
import 'package:mobile/features/printing/providers/printing_di_providers.dart';
import 'package:mobile/features/sales/domain/entities/cart_item.dart';
import 'package:mobile/features/sales/domain/entities/sale.dart';
import 'package:mobile/features/sales/presentation/providers/last_receipt_provider.dart';
import 'package:mobile/features/settings/presentation/pages/account_page.dart';
import 'package:mobile/features/settings/presentation/pages/change_pin_page.dart';
import 'package:mobile/features/settings/presentation/pages/receipt_settings_page.dart';
import 'package:mobile/features/settings/presentation/pages/settings_page.dart';
import 'package:mobile/features/settings/presentation/pages/sync_status_page.dart';
import 'package:mobile/features/subscription/domain/entities/subscription.dart';
import 'package:mobile/features/subscription/domain/repositories/subscription_repository.dart';
import 'package:mobile/features/subscription/presentation/pages/subscription_page.dart';
import 'package:mobile/features/subscription/presentation/pages/subscription_payment_page.dart';
import 'package:mobile/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:mobile/features/subscription/providers/subscription_di_providers.dart';

import 'onboarding_tour_harness.dart' show FakeTours;
import 'team_screens_harness.dart'
    show
        FakeActivity,
        FakeDevices,
        FakeMembers,
        FakeQueue,
        TeamCash,
        mockReview;

/// Heure des maquettes « Paramètres ».
final settingsNow = DateTime(2026, 12, 27, 11, 50);

/// Propriétaire des maquettes.
const settingsOwner = Member(
  id: 'awa',
  displayName: 'Awa',
  role: 'owner',
  credentialVersion: 1,
  pinSet: true,
);

const _cashier = {
  AppPermission.catalogView,
  AppPermission.salesCreate,
  AppPermission.salesViewOwn,
  AppPermission.cashOpen,
  AppPermission.cashClose,
  AppPermission.storeView,
};

/// Caissier, avec les permissions que le serveur donne à ce rôle.
const settingsCashier = Member(
  id: 'koffi',
  displayName: 'Koffi',
  role: 'cashier',
  credentialVersion: 1,
  pinSet: true,
  permissions: _cashier,
);

/// Gérant, avec les permissions que le serveur donne à ce rôle.
const settingsManager = Member(
  id: 'mariam',
  displayName: 'Mariam',
  role: 'manager',
  credentialVersion: 1,
  pinSet: true,
  permissions: {
    ..._cashier,
    AppPermission.catalogEdit,
    AppPermission.salesViewAll,
    AppPermission.returnsCreate,
    AppPermission.cashMovement,
    AppPermission.cashView,
    AppPermission.stockAdjust,
    AppPermission.activityView,
  },
);

/// Boutique des maquettes.
const settingsStore = Store(
  name: 'Boutique Chez Awa',
  address: 'Cocody, Abidjan',
  phone: '+2250700000000',
  isSubjectToVat: false,
  receiptFooterText: 'Merci de votre visite !',
);

/// Session ouverte par [member] ; note les actions.
class SettingsAuth extends Auth {
  /// Crée la session.
  SettingsAuth(this.member);

  /// Membre connecté.
  final Member? member;

  /// Codes enregistrés.
  final savedPins = <String>[];

  /// Erreurs des prochains enregistrements, dans l'ordre.
  final pinErrors = <Object>[];

  /// Retient l'enregistrement du code.
  Future<void>? pinGate;

  /// Déconnexions demandées.
  int logouts = 0;

  /// Mots de passe reçus par la suppression du compte.
  final deletions = <String>[];

  @override
  Future<AuthStatus> build() async => AuthAuthenticated(
    const User(id: 'u1', phoneNumber: '+2250700000000'),
    member: member,
  );

  @override
  Future<void> changePin(String pin) async {
    await pinGate;
    if (pinErrors.isNotEmpty) throw pinErrors.removeAt(0);
    savedPins.add(pin);
  }

  @override
  Future<void> logout() async => logouts++;

  @override
  Future<void> deleteAccount(String password) async => deletions.add(password);
}

/// Boutique en mémoire. [gate] retient l'enregistrement.
class SettingsStoreConfig extends StoreConfig {
  /// Crée la boutique.
  SettingsStoreConfig([this.initial = settingsStore]);

  /// Boutique de départ ; `null` = pas encore configurée.
  final Store? initial;

  /// Enregistrements reçus.
  final saved = <Store>[];

  /// Retient l'enregistrement.
  Future<void>? gate;

  /// Erreur du prochain enregistrement.
  Object? error;

  @override
  Future<Store?> build() async => initial;

  @override
  Future<void> save(Store store) async {
    await gate;
    if (error case final e?) {
      error = null;
      throw e;
    }
    saved.add(store);
    state = AsyncData(store);
  }
}

/// Nom du vendeur en mémoire.
class SettingsSeller extends SellerProfile {
  /// Crée le profil.
  SettingsSeller([this.name = 'Awa']);

  /// Nom de départ.
  final String? name;

  /// Noms enregistrés.
  final saved = <String?>[];

  @override
  Future<String?> build() async => name;

  @override
  Future<void> save(String? displayName) async {
    saved.add(displayName);
    state = AsyncData(displayName);
  }
}

/// État de l'e-mail en mémoire.
class SettingsEmail extends AccountEmailStatus {
  /// Crée l'état.
  SettingsEmail([
    this.account = const AccountEmail(
      email: 'boutique@gmail.com',
      isVerified: false,
    ),
  ]);

  /// E-mail du compte.
  final AccountEmail account;

  /// Erreur du renvoi.
  Object? resendError;

  /// Liens renvoyés.
  int resends = 0;

  @override
  Future<AccountEmail> build() async => account;

  @override
  Future<void> resendVerification() async {
    resends++;
    if (resendError case final e?) throw e;
  }
}

/// Synchro figée dans [initial] ; compte les envois demandés.
class SettingsSync extends SyncOrchestrator {
  /// Crée la synchro.
  SettingsSync([SyncStatus? initial, this.result])
    : initial =
          initial ?? SyncStatusIdle(lastSyncAt: DateTime(2026, 12, 27, 11, 48));

  /// État de départ.
  final SyncStatus initial;

  /// État après un envoi.
  final SyncStatus? result;

  /// Envois demandés.
  int calls = 0;

  @override
  SyncStatus build() => initial;

  @override
  Future<void> syncNow({bool forceFullPull = false}) async {
    calls++;
    if (result case final r?) state = r;
  }
}

/// Imprimante simulée.
class SettingsPrinter extends Printer {
  /// Crée l'imprimante.
  SettingsPrinter({
    this.initial = const PrinterDisconnected(),
    this.connects = true,
    this.testError,
  });

  /// État de départ.
  final PrinterState initial;

  /// La connexion réussit.
  final bool connects;

  /// Erreur du ticket de test.
  final Object? testError;

  /// Tickets de test demandés.
  int tests = 0;

  @override
  PrinterState build() => initial;

  @override
  Future<void> connect(String mac, String name) async {
    state = const PrinterConnecting();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    state = connects
        ? PrinterConnected(mac: mac, name: name)
        : PrinterError(message: 'injoignable', savedMac: mac);
  }

  @override
  Future<void> printTest() async {
    tests++;
    if (testError case final e?) throw e;
    // Le lien est rendu après chaque impression.
    state = const PrinterDisconnected(savedMac: 'AA', savedName: 'MTP-II');
  }

  @override
  Future<void> forget() async => state = const PrinterDisconnected();
}

class _PrinterRepository extends Mock implements PrinterRepository {}

class _SavedPrinter implements SavedPrinterRepository {
  _SavedPrinter(this.printer);

  final SavedPrinter? printer;

  @override
  Future<SavedPrinter?> read() async => printer;

  @override
  Future<void> save(SavedPrinter printer) async {}

  @override
  Future<void> clear() async {}
}

class _Refusal implements BluetoothRefusalRepository {
  _Refusal(this.refusal);

  final BluetoothRefusal? refusal;

  @override
  Future<BluetoothRefusal?> read() async => refusal;

  @override
  Future<void> save(BluetoothRefusal? refusal) async {}
}

/// Abonnement figé.
class SettingsSubscription extends CurrentSubscription {
  /// Crée l'abonnement.
  SettingsSubscription(this.subscription);

  /// État renvoyé.
  final MySubscription subscription;

  @override
  Future<MySubscription> build() async => subscription;

  @override
  Future<void> refresh() async {}
}

/// Serveur des abonnements en mémoire.
class FakeSubscriptions extends Fake implements SubscriptionRepository {
  /// Crée le serveur.
  FakeSubscriptions({SubscriptionCatalog? catalog})
    : catalog = catalog ?? serverCatalog();

  /// Catalogue renvoyé ; une erreur si [catalogError] est renseignée.
  final SubscriptionCatalog catalog;

  /// Erreur de lecture du catalogue.
  Object? catalogError;

  /// Demandes reçues.
  final drafts = <PaymentRequestDraft>[];

  /// Retient l'envoi.
  Future<void>? gate;

  /// Erreur du prochain envoi.
  Object? error;

  @override
  Future<SubscriptionCatalog> fetchCatalog() async {
    if (catalogError case final e?) throw e;
    return catalog;
  }

  @override
  Future<PaymentRequest> submitPaymentRequest(PaymentRequestDraft draft) async {
    drafts.add(draft);
    await gate;
    if (error case final e?) {
      error = null;
      throw e;
    }
    return paymentRequest(plan: draft.plan);
  }
}

/// Droits de Starter, comme sur le serveur.
const starterFeatures = {
  PlanFeature.unlimitedHistory,
  PlanFeature.returns,
  PlanFeature.cashMovements,
  PlanFeature.cashCount,
};

/// Droits de Business, comme sur le serveur.
const businessFeatures = {
  ...starterFeatures,
  PlanFeature.employees,
  PlanFeature.roles,
  PlanFeature.employeeActivity,
};

/// Catalogue tel que le serveur l'envoie aujourd'hui (textes et prix
/// compris) : l'app n'en écrit aucun.
SubscriptionCatalog serverCatalog({bool available = true}) =>
    SubscriptionCatalog(
      freeHistoryDays: 30,
      payment: PaymentInstructions(
        available: available,
        receiverPhone: available ? '+2250700000000' : null,
        receiverName: available ? 'Ma Caisse' : null,
      ),
      plans: [
        PlanOffer(
          plan: PlanId.discovery,
          name: 'Découverte',
          price: Decimal.zero,
          durationMonths: 1,
          features: const {},
          highlights: const [
            'Enregistrement des ventes',
            'Catalogue produits',
            'Gestion basique du stock',
            'Ouverture et fermeture de caisse',
            'Historique des 30 derniers jours',
            'Fonctionnement hors connexion',
          ],
        ),
        PlanOffer(
          plan: PlanId.starter,
          name: 'Starter',
          price: Decimal.fromInt(2000),
          durationMonths: 1,
          features: starterFeatures,
          highlights: const [
            'Tout Découverte',
            'Historique illimité',
            'Retours clients',
            'Entrées et sorties de caisse',
            'Billetterie et écarts de caisse',
          ],
        ),
        PlanOffer(
          plan: PlanId.business,
          name: 'Business',
          price: Decimal.fromInt(4000),
          durationMonths: 1,
          features: businessFeatures,
          highlights: const [
            'Tout Starter',
            'Gestion des employés',
            'Rôles et permissions',
            'Suivi des activités par employé',
          ],
        ),
      ],
    );

/// Demande de paiement des maquettes.
PaymentRequest paymentRequest({
  PlanId plan = PlanId.business,
  PaymentRequestStatus status = PaymentRequestStatus.pending,
  String? reason,
}) => PaymentRequest(
  id: 'r1',
  plan: plan,
  amount: Decimal.fromInt(plan == PlanId.business ? 4000 : 2000),
  senderPhone: '+2250700000000',
  paidOn: DateTime(2026, 12, 27),
  status: status,
  createdAt: settingsNow,
  rejectionReason: reason,
);

/// Abonnement en cours à la formule [plan].
MySubscription activePlan(
  PlanId plan, {
  SubscriptionStatus status = SubscriptionStatus.active,
  PaymentRequest? request,
}) => plan == PlanId.discovery
    ? MySubscription(
        plan: plan,
        status: status == SubscriptionStatus.active
            ? SubscriptionStatus.free
            : status,
        features: const {},
        historyDays: 30,
        latestRequest: request,
      )
    : MySubscription(
        plan: plan,
        status: status,
        features: plan == PlanId.business ? businessFeatures : starterFeatures,
        startsAt: DateTime(2026, 12, 14),
        expiresAt: DateTime(2027, 1, 14),
        paidUntil: DateTime(2027, 1, 14),
        latestRequest: request,
      );

/// Dernière vente des maquettes.
final mockReceipt = (
  sale: Sale(
    id: 's13',
    receiptNumber: 13,
    totalAmount: Decimal.fromInt(9000),
    vatAmount: Decimal.zero,
    discountAmount: Decimal.zero,
    paymentMethod: PaymentMethod.cash,
    createdAt: DateTime(2026, 12, 27, 11, 42),
  ),
  items: [
    for (final (name, price, quantity) in [
      ('Riz parfumé 5 kg', 4500, 1),
      ('Huile végétale 1 L', 1500, 1),
      ('Lait en poudre 400 g', 2500, 1),
      ('Eau minérale 1,5 L', 500, 1),
    ])
      CartItem(
        productId: name,
        productName: name,
        unitPrice: Decimal.fromInt(price),
        quantity: quantity,
      ),
  ],
);

/// Autorisation Bluetooth accordée (1) ou refusée (0).
void mockBluetoothPermission({bool isGranted = true}) {
  const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(
          channel,
          (call) async => call.method == 'requestPermissions'
              ? {for (final p in call.arguments as List) p: isGranted ? 1 : 0}
              : (isGranted ? 1 : 0),
        );
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

/// Affiche [location] ; les autres onglets et écrans sont des pages de texte.
/// À appeler dans `withClock(Clock.fixed(settingsNow), …)`.
Future<GoRouter> pumpSettings(
  WidgetTester tester,
  String location, {
  Object? extra,
  Member? member = settingsOwner,
  SettingsAuth? auth,
  SettingsStoreConfig? store,
  SettingsSeller? seller,
  SettingsEmail? email,
  SettingsSync? sync,
  SettingsPrinter? printer,
  List<BluetoothInfo>? paired,
  SavedPrinter? savedPrinter,
  bool isBluetoothAllowed = true,
  BluetoothRefusal? refusal,
  MySubscription? subscription,
  FakeSubscriptions? subscriptions,
  SaleReceipt? receipt,
  bool hasReceipt = true,
  FakeDevices? devices,
  FakeActivity? activity,
  TeamCash? cash,
  FakeTours? tours,
  int pending = 0,
  Map<String, int> pendingByType = const {},
  List<RejectedOperation> rejected = const [],
  bool hasTeam = true,
  bool isOnline = true,
  Size size = const Size(390, 844),
  ThemeData? theme,
  TargetPlatform platform = TargetPlatform.android,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  mockBluetoothPermission(isGranted: isBluetoothAllowed);
  final printers = _PrinterRepository();
  when(printers.getPairedDevices).thenAnswer(
    (_) async => paired ?? [BluetoothInfo(name: 'MTP-II', macAdress: 'AA')],
  );
  Page<void> textPage(String path) => MaterialPage(
    child: Scaffold(body: Center(child: Text('page $path'))),
  );
  final router = GoRouter(
    initialLocation: Routes.settings,
    routes: [
      for (final path in [
        Routes.home,
        Routes.newSale,
        Routes.inventory,
        Routes.salesHistory,
        Routes.cashClose,
        Routes.cashRegister,
        Routes.team,
        Routes.devices,
        Routes.activity,
        Routes.operationsToReview,
        Routes.rejectedOperations,
      ])
        GoRoute(path: path, pageBuilder: (_, _) => textPage(path)),
      GoRoute(
        path: Routes.settings,
        // La navigation autour de l'onglet, comme dans l'app.
        builder: (_, _) => const ShellFrame(
          branch: ShellBranch.settings,
          child: SettingsPage(),
        ),
      ),
      GoRoute(
        path: Routes.storeSettings,
        builder: (_, _) => const StoreSetupPage(isEditMode: true),
      ),
      GoRoute(
        path: Routes.receiptSettings,
        builder: (_, _) => const ReceiptSettingsPage(),
      ),
      GoRoute(path: Routes.account, builder: (_, _) => const AccountPage()),
      GoRoute(path: Routes.changePin, builder: (_, _) => const ChangePinPage()),
      GoRoute(
        path: Routes.bluetoothSetup,
        builder: (_, _) => const BluetoothSetupPage(),
      ),
      GoRoute(
        path: Routes.syncStatus,
        builder: (_, _) => const SyncStatusPage(),
      ),
      GoRoute(
        path: Routes.subscription,
        builder: (_, _) => const SubscriptionPage(),
      ),
      GoRoute(
        path: Routes.subscriptionPayment,
        builder: (_, state) =>
            SubscriptionPaymentPage(plan: state.extra! as PlanId),
      ),
    ],
  );
  addTearDown(router.dispose);
  // Second affichage dans un même test : rien ne reste du premier.
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        tourRepositoryProvider.overrideWithValue(
          tours ?? FakeTours(isAllSeen: true),
        ),
        authProvider.overrideWith(() => auth ?? SettingsAuth(member)),
        storeConfigProvider.overrideWith(() => store ?? SettingsStoreConfig()),
        storeLogoBytesProvider.overrideWith((ref) async => null),
        sellerProfileProvider.overrideWith(() => seller ?? SettingsSeller()),
        accountEmailStatusProvider.overrideWith(() => email ?? SettingsEmail()),
        syncOrchestratorProvider.overrideWith(() => sync ?? SettingsSync()),
        syncQueueRepositoryProvider.overrideWithValue(FakeQueue(pending)),
        pendingSyncCountProvider.overrideWith((ref) => Stream.value(pending)),
        pendingSyncByTypeProvider.overrideWith(
          (ref) => Stream.value(pendingByType),
        ),
        rejectedOperationsProvider.overrideWith(
          (ref) => Stream.value(rejected),
        ),
        isOnlineProvider.overrideWith((ref) => Stream.value(isOnline)),
        printerRepositoryProvider.overrideWithValue(printers),
        savedPrinterRepositoryProvider.overrideWithValue(
          _SavedPrinter(savedPrinter),
        ),
        bluetoothRefusalRepositoryProvider.overrideWithValue(_Refusal(refusal)),
        printerProvider.overrideWith(() => printer ?? SettingsPrinter()),
        currentSubscriptionProvider.overrideWith(
          () =>
              SettingsSubscription(subscription ?? activePlan(PlanId.business)),
        ),
        subscriptionRepositoryProvider.overrideWithValue(
          subscriptions ?? FakeSubscriptions(),
        ),
        lastReceiptProvider.overrideWith(
          (ref) async => hasReceipt ? receipt ?? mockReceipt : null,
        ),
        membersRepositoryProvider.overrideWithValue(
          hasTeam ? FakeMembers() : FakeMembers(const []),
        ),
        deviceRepositoryProvider.overrideWithValue(devices ?? FakeDevices()),
        activityRepositoryProvider.overrideWithValue(
          activity ?? FakeActivity(review: [mockReview().first]),
        ),
        cashRegisterRepositoryProvider.overrideWithValue(cash ?? TeamCash()),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: (theme ?? AppTheme.light()).copyWith(platform: platform),
        // Comme dans l'app, où l'accueil suit la connexion en permanence.
        builder: (context, child) => Consumer(
          builder: (context, ref, _) {
            ref.watch(isOnlineProvider);
            return MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            );
          },
        ),
        routerConfig: router,
      ),
    ),
  );
  await settle(tester);
  if (location != Routes.settings) {
    unawaited(router.push(location, extra: extra));
    await settle(tester);
  }
  return router;
}

/// Laisse les animations finies se terminer ; un indicateur peut tourner sans
/// fin.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Appuie sur [text], amené à l'écran.
Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pump();
  await tester.tap(find.text(text));
  await settle(tester);
}

/// Mot de passe refusé par le serveur : à redemander.
StepUpRequiredException stepUpExpired() =>
    StepUpRequiredException(detail: 'Step-up authentication required.');

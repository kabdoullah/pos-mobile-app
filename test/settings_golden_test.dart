import 'package:clock/clock.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/core/router/app_router.dart';
import 'package:mobile/core/sync/rejected_operation.dart';
import 'package:mobile/core/sync/sync_orchestrator.dart';
import 'package:mobile/features/printing/presentation/providers/printer_provider.dart';
import 'package:mobile/features/subscription/domain/entities/subscription.dart';

import 'golden_harness.dart';
import 'settings_screens_harness.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    await loadAppFonts();
  });

  void golden(String name, Future<void> Function(WidgetTester tester) pump) =>
      testWidgets('image de référence : $name', (tester) async {
        await withClock(Clock.fixed(settingsNow), () => pump(tester));
        // Les images se chargent hors du temps simulé.
        for (final element in find.byType(Image).evaluate()) {
          final image = (element.widget as Image).image;
          await tester.runAsync(() => precacheImage(image, element));
        }
        await tester.pump();
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/settings_$name.png'),
        );
      }, skip: skipGoldens);

  const small = Size(320, 568);
  const large = Size(360, 760);
  const tablet = Size(1180, 820);
  const portrait = Size(820, 1180);
  const landscape = Size(844, 390);
  const ios = TargetPlatform.iOS;
  final dark = AppTheme.dark();
  const settings = Routes.settings;
  const connected = PrinterConnected(mac: 'AA', name: 'MTP-II');
  final rejected = [
    RejectedOperation(
      entityType: 'sale',
      entityId: 's1',
      code: 'member_disabled',
      createdAt: DateTime(2026, 12, 26, 9, 30),
      amount: Decimal.fromInt(1200),
    ),
  ];

  // Onglet Paramètres.
  Future<void> owner(
    WidgetTester t, {
    ThemeData? theme,
    TargetPlatform platform = TargetPlatform.android,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) => pumpSettings(
    t,
    settings,
    printer: SettingsPrinter(initial: connected),
    rejected: rejected,
    theme: theme,
    platform: platform,
    size: size,
    textScale: textScale,
  );
  Future<void> toEnd(WidgetTester t) async {
    await t.drag(find.byType(ListView).first, const Offset(0, -2000));
    await settle(t);
  }

  golden('owner', owner);
  golden('owner_dark', (t) => owner(t, theme: dark));
  golden('owner_ios', (t) => owner(t, platform: ios));
  golden('owner_small', (t) => owner(t, size: small));
  golden('owner_text_200', (t) => owner(t, size: large, textScale: 2));
  golden('owner_end', (t) => owner(t).then((_) => toEnd(t)));
  golden('owner_end_dark', (t) => owner(t, theme: dark).then((_) => toEnd(t)));
  golden('owner_tablet', (t) => owner(t, size: tablet));
  golden('owner_tablet_dark', (t) => owner(t, size: tablet, theme: dark));
  golden('owner_tablet_portrait', (t) => owner(t, size: portrait));
  golden('owner_landscape', (t) => owner(t, size: landscape));
  golden(
    'manager',
    (t) => pumpSettings(
      t,
      settings,
      member: settingsManager,
      printer: SettingsPrinter(initial: connected),
    ),
  );
  golden(
    'cashier',
    (t) => pumpSettings(
      t,
      settings,
      member: settingsCashier,
      printer: SettingsPrinter(initial: connected),
    ),
  );
  for (final (name, row) in [
    ('store', 'Mon magasin'),
    ('receipts', 'Reçus'),
    ('subscription', 'Mon abonnement'),
    ('account', 'Mon compte'),
    ('sync', 'Synchronisation'),
  ]) {
    golden(
      'tablet_$name',
      (t) => owner(t, size: tablet).then((_) => tapText(t, row)),
    );
  }

  // Pages, sur téléphone.
  for (final (name, route) in [
    ('store', Routes.storeSettings),
    ('receipts', Routes.receiptSettings),
    ('account', Routes.account),
    ('sync', Routes.syncStatus),
    ('subscription', Routes.subscription),
  ]) {
    golden(name, (t) => pumpSettings(t, route));
    golden('${name}_dark', (t) => pumpSettings(t, route, theme: dark));
    golden('${name}_ios', (t) => pumpSettings(t, route, platform: ios));
    golden(
      '${name}_text_200',
      (t) => pumpSettings(t, route, size: large, textScale: 2),
    );
  }
  golden(
    'receipts_no_sale',
    (t) => pumpSettings(t, Routes.receiptSettings, hasReceipt: false),
  );
  golden('change_pin', (t) => pumpSettings(t, Routes.changePin));
  golden(
    'change_pin_tablet',
    (t) => pumpSettings(t, Routes.changePin, size: tablet),
  );

  // Synchronisation.
  final failed = SyncStatusError(
    message: 'Serveur introuvable.',
    failedAt: DateTime(2026, 12, 27, 11, 48),
    lastSyncAt: DateTime(2026, 12, 27, 11, 12),
  );
  final earlier = SyncStatusIdle(lastSyncAt: DateTime(2026, 12, 27, 11, 12));
  const byType = {'sale': 2, 'cash_movement': 1};
  golden(
    'sync_offline',
    (t) => pumpSettings(
      t,
      Routes.syncStatus,
      sync: SettingsSync(earlier),
      isOnline: false,
      pending: 3,
      pendingByType: byType,
    ),
  );
  golden(
    'sync_failed',
    (t) => pumpSettings(
      t,
      Routes.syncStatus,
      sync: SettingsSync(failed),
      pending: 3,
      pendingByType: byType,
    ),
  );
  golden(
    'sync_sending',
    (t) => pumpSettings(
      t,
      Routes.syncStatus,
      sync: SettingsSync(const SyncStatusSyncing()),
      pending: 3,
      pendingByType: byType,
    ),
  );

  // Imprimante.
  const printer = Routes.bluetoothSetup;
  golden(
    'printer_permission',
    (t) => pumpSettings(t, printer, isBluetoothAllowed: false),
  );
  golden('printer_choose', (t) => pumpSettings(t, printer));
  golden('printer_choose_dark', (t) => pumpSettings(t, printer, theme: dark));
  golden(
    'printer_choose_text_200',
    (t) => pumpSettings(t, printer, size: large, textScale: 2),
  );
  golden('printer_none', (t) => pumpSettings(t, printer, paired: const []));
  golden(
    'printer_connected',
    (t) =>
        pumpSettings(t, printer, printer: SettingsPrinter(initial: connected)),
  );
  golden(
    'printer_failed',
    (t) => pumpSettings(
      t,
      printer,
      printer: SettingsPrinter(connects: false),
      savedPrinter: (mac: 'AA', name: 'MTP-II'),
    ).then((_) => tapText(t, 'Connecter')),
  );

  // Formules.
  const plans = Routes.subscription;
  golden(
    'plans_discovery',
    (t) => pumpSettings(t, plans, subscription: activePlan(PlanId.discovery)),
  );
  golden(
    'plans_starter',
    (t) => pumpSettings(t, plans, subscription: activePlan(PlanId.starter)),
  );
  golden(
    'plans_expired',
    (t) => pumpSettings(
      t,
      plans,
      subscription: activePlan(
        PlanId.discovery,
        status: SubscriptionStatus.expired,
        request: paymentRequest(status: PaymentRequestStatus.approved),
      ),
    ),
  );
  golden(
    'plans_rejected',
    (t) => pumpSettings(
      t,
      plans,
      subscription: activePlan(
        PlanId.discovery,
        status: SubscriptionStatus.rejected,
        request: paymentRequest(status: PaymentRequestStatus.rejected),
      ),
    ),
  );
  golden(
    'plans_pending',
    (t) => pumpSettings(
      t,
      plans,
      subscription: activePlan(
        PlanId.discovery,
        status: SubscriptionStatus.pending,
        request: paymentRequest(),
      ),
    ),
  );

  // Paiement.
  Future<void> pay(
    WidgetTester t, {
    ThemeData? theme,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) => pumpSettings(
    t,
    Routes.subscriptionPayment,
    extra: PlanId.business,
    theme: theme,
    size: size,
    textScale: textScale,
  );
  golden('pay', pay);
  golden('pay_dark', (t) => pay(t, theme: dark));
  golden('pay_text_200', (t) => pay(t, size: large, textScale: 2));
  golden('pay_tablet', (t) => pay(t, size: tablet));
  golden('pay_sent', (t) async {
    await pay(t);
    await t.enterText(find.byType(TextField).first, '0700000000');
    await tapText(t, 'Envoyer ma demande');
  });

  // Compte et sécurité.
  golden(
    'email_sheet',
    (t) => pumpSettings(
      t,
      Routes.account,
    ).then((_) => tapText(t, 'Adresse e-mail')),
  );
  golden('delete_dialog', (t) async {
    await owner(t);
    await toEnd(t);
    await tapText(t, 'Supprimer mon compte');
  });
  golden('delete_sheet', (t) async {
    await owner(t);
    await toEnd(t);
    await tapText(t, 'Supprimer mon compte');
    await tapText(t, 'Continuer');
  });
  golden('logout_dialog', (t) async {
    await owner(t);
    await toEnd(t);
    await tapText(t, 'Se déconnecter');
  });
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:mobile/app/theme/app_theme.dart';
import 'package:mobile/features/printing/domain/repositories/bluetooth_refusal_repository.dart';
import 'package:mobile/features/printing/domain/repositories/printer_repository.dart';
import 'package:mobile/features/printing/presentation/pages/bluetooth_setup_page.dart';
import 'package:mobile/features/printing/presentation/providers/printer_provider.dart';
import 'package:mobile/features/printing/providers/printing_di_providers.dart';

class _MockPrinterRepository extends Mock implements PrinterRepository {}

class _NoPrinter extends Printer {
  @override
  PrinterState build() => const PrinterDisconnected();
}

/// Mémoire lente : l'écriture finit après la lecture lancée au retour.
class _SlowRefusals implements BluetoothRefusalRepository {
  BluetoothRefusal? _value;

  @override
  Future<BluetoothRefusal?> read() async => _value;

  @override
  Future<void> save(BluetoothRefusal? refusal) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _value = refusal;
  }
}

/// Codes de `permission_handler`.
const _denied = 0;
const _granted = 1;
const _blocked = 4;

/// Autorisation Bluetooth simulée, comme Android : la lecture ne distingue
/// jamais « jamais demandé », « refusé » et « bloqué » (toujours refusé) ;
/// seule une demande répond [answer].
class _Android {
  int status = _denied;
  int answer = _denied;
  int requests = 0;
  int settingsOpened = 0;

  void install() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const permissions = MethodChannel(
      'flutter.baseflow.com/permissions/methods',
    );
    const settings = MethodChannel('com.spencerccf.app_settings/methods');
    messenger
      ..setMockMethodCallHandler(permissions, (call) async {
        if (call.method == 'checkPermissionStatus') return status;
        requests++;
        if (answer == _granted) status = _granted;
        return {for (final id in call.arguments as List<Object?>) id: answer};
      })
      ..setMockMethodCallHandler(settings, (call) async {
        settingsOpened++;
        return null;
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(permissions, null)
        ..setMockMethodCallHandler(settings, null);
    });
  }
}

Future<void> _open(
  WidgetTester tester, {
  BluetoothRefusalRepository? refusals,
}) async {
  final repo = _MockPrinterRepository();
  when(repo.getPairedDevices).thenAnswer(
    (_) async => [BluetoothInfo(name: 'PT-210', macAdress: '00:11:22:33')],
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        printerRepositoryProvider.overrideWithValue(repo),
        printerProvider.overrideWith(_NoPrinter.new),
        if (refusals != null)
          bluetoothRefusalRepositoryProvider.overrideWithValue(refusals),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const BluetoothSetupPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Passage par une autre app (réglages du téléphone), puis retour.
Future<void> _leaveAndReturn(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pumpAndSettle();
}

void main() {
  late _Android android;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    android = _Android();
  });

  testWidgets('première visite : pas de « refusé », rien n’a été demandé '
      '(UX-10)', (tester) async {
    android.install();
    await _open(tester);
    expect(find.text('Connectez votre imprimante'), findsOneWidget);
    expect(find.text('Autoriser le Bluetooth'), findsOneWidget);
    expect(find.textContaining('refusé'), findsNothing);
    expect(android.requests, 0);
  });

  testWidgets('autorisation accordée : la liste s’affiche', (tester) async {
    android
      ..install()
      ..answer = _granted;
    await _open(tester);
    await tester.tap(find.text('Autoriser le Bluetooth'));
    await tester.pumpAndSettle();
    expect(find.text('PT-210'), findsOneWidget);
  });

  testWidgets('refus : « Accès Bluetooth refusé », gardé à la visite '
      'suivante, « Réessayer » redemande', (tester) async {
    android.install();
    await _open(tester);
    await tester.tap(find.text('Autoriser le Bluetooth'));
    await tester.pumpAndSettle();
    expect(find.text('Accès Bluetooth refusé'), findsOneWidget);

    await _open(tester);
    expect(find.text('Accès Bluetooth refusé'), findsOneWidget);
    android.answer = _granted;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('PT-210'), findsOneWidget);
  });

  testWidgets('refus définitif : « bloqué », les réglages ne s’ouvrent que '
      'sur demande, la liste s’affiche au retour', (tester) async {
    android
      ..install()
      ..answer = _blocked;
    await _open(tester);
    await tester.tap(find.text('Autoriser le Bluetooth'));
    await tester.pumpAndSettle();
    expect(find.text('Accès Bluetooth bloqué'), findsOneWidget);
    expect(android.settingsOpened, 0);

    await tester.tap(find.text('Ouvrir les réglages'));
    await tester.pumpAndSettle();
    expect(android.settingsOpened, 1);

    android.status = _granted;
    await _leaveAndReturn(tester);
    expect(find.text('PT-210'), findsOneWidget);
    expect(find.text('Accès Bluetooth bloqué'), findsNothing);
  });

  testWidgets('retour sur l’app juste après la réponse : le refus n’est pas '
      'oublié', (tester) async {
    android.install();
    await _open(tester, refusals: _SlowRefusals());
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Autoriser le Bluetooth'));
    await tester.pump();
    await _leaveAndReturn(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Accès Bluetooth refusé'), findsOneWidget);
  });

  testWidgets('accordée puis retirée dans les réglages : pas de « refusé »', (
    tester,
  ) async {
    android.install();
    await _open(tester);
    await tester.tap(find.text('Autoriser le Bluetooth'));
    await tester.pumpAndSettle();
    android.status = _granted;
    await _open(tester);
    expect(find.text('PT-210'), findsOneWidget);

    android.status = _denied;
    await _open(tester);
    expect(find.text('Connectez votre imprimante'), findsOneWidget);
  });
}

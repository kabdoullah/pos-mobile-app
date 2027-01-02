import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/sales/presentation/providers/sale_catalog_layout_provider.dart';

/// Grille pour qui n'a jamais choisi ; un choix déjà fait est gardé.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SaleCatalogLayout> layoutWith(Map<String, String> stored) async {
    FlutterSecureStorage.setMockInitialValues(stored);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    return container.read(saleCatalogLayoutPreferenceProvider.future);
  }

  test('jamais choisi : grille', () async {
    expect(await layoutWith({}), SaleCatalogLayout.grid);
  });

  test('liste déjà choisie : liste', () async {
    expect(
      await layoutWith({'sale_catalog_grid': 'false'}),
      SaleCatalogLayout.list,
    );
  });

  test('grille déjà choisie : grille', () async {
    expect(
      await layoutWith({'sale_catalog_grid': 'true'}),
      SaleCatalogLayout.grid,
    );
  });
}

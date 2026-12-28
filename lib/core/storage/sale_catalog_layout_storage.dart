import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Mémorise l'affichage du catalogue de l'écran Vendre : grille ou liste.
/// Clé : `sale_catalog_grid`.
///
/// Préférence de l'appareil, gardée au changement de compte. Une préférence
/// perdue n'est pas grave : toute erreur est ignorée, comme si rien n'avait
/// été choisi.
class SaleCatalogLayoutStorage {
  /// Crée le stockage de l'affichage du catalogue.
  SaleCatalogLayoutStorage({FlutterSecureStorage? secureStorage})
    : _storage = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _key = 'sale_catalog_grid';

  /// Vrai pour la grille, faux pour la liste, `null` si le commerçant n'a
  /// jamais choisi.
  Future<bool?> readGrid() async {
    try {
      return switch (await _storage.read(key: _key)) {
        'true' => true,
        'false' => false,
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  /// Enregistre l'affichage choisi.
  Future<void> writeGrid(bool grid) async {
    try {
      await _storage.write(key: _key, value: '$grid');
    } catch (_) {
      // Préférence non enregistrée : l'affichage vaut pour cette session.
    }
  }
}

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/repositories/bluetooth_refusal_repository.dart';

/// [BluetoothRefusalRepository] dans les préférences de l'appareil.
///
/// Propre au téléphone, pas au compte : rien à effacer au changement de
/// compte.
class BluetoothRefusalStorage implements BluetoothRefusalRepository {
  /// Crée le stockage du refus.
  BluetoothRefusalStorage({SharedPreferencesAsync? prefs})
    : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  static const _key = 'bluetooth_refusal';

  @override
  Future<BluetoothRefusal?> read() async =>
      BluetoothRefusal.values.asNameMap()[await _prefs.getString(_key)];

  @override
  Future<void> save(BluetoothRefusal? refusal) => refusal == null
      ? _prefs.remove(_key)
      : _prefs.setString(_key, refusal.name);
}

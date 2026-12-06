import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../storage/device_id_storage.dart';

/// Objet `device` envoyé au login et à `POST /devices/enroll` pour
/// enregistrer cette installation comme appareil de la boutique.
class DeviceDescriptor {
  /// Crée la description d'un appareil.
  const DeviceDescriptor({
    required this.installationId,
    required this.name,
    required this.platform,
    required this.appBuild,
  });

  /// Identifiant d'installation : le `cash_device_id` déjà utilisé par la
  /// caisse (il survit à l'effacement des données métier).
  final String installationId;

  /// Nom affiché dans l'écran « Appareils » (1 à 60 caractères).
  final String name;

  /// `android` ou `ios`.
  final String platform;

  /// Numéro de build de l'app.
  final int appBuild;

  /// Longueur maximale du nom acceptée par le serveur.
  static const maxNameLength = 60;

  /// Corps JSON attendu par l'API.
  Map<String, Object> toJson() => {
    'installation_id': installationId,
    'device_name': name,
    'platform': platform,
    'app_build': appBuild,
  };
}

/// Lit la description de cet appareil : identifiant d'installation, modèle
/// du téléphone, plateforme et build.
Future<DeviceDescriptor> loadDeviceDescriptor({
  DeviceIdStorage? deviceIdStorage,
}) async {
  final installationId = await (deviceIdStorage ?? DeviceIdStorage())
      .getOrCreate();
  final build = (await PackageInfo.fromPlatform()).buildNumber;
  final info = DeviceInfoPlugin();
  final String platform;
  final String model;
  if (Platform.isIOS) {
    platform = 'ios';
    model = (await info.iosInfo).modelName;
  } else {
    platform = 'android';
    final android = await info.androidInfo;
    model = '${_capitalize(android.manufacturer)} ${android.model}';
  }
  return DeviceDescriptor(
    installationId: installationId,
    name: deviceNameOf(model, platform: platform),
    platform: platform,
    appBuild: int.tryParse(build) ?? 0,
  );
}

/// Nom présentable de l'appareil : le modèle, borné à 60 caractères, ou le
/// nom de la plateforme s'il est vide.
String deviceNameOf(String model, {required String platform}) {
  final name = model.trim();
  if (name.isEmpty) return platform == 'ios' ? 'iPhone' : 'Android';
  return name.length <= DeviceDescriptor.maxNameLength
      ? name
      : name.substring(0, DeviceDescriptor.maxNameLength).trim();
}

String _capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

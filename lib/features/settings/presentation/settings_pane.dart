import '../../../core/router/app_router.dart';

/// Réglage qui s'ouvre en plein écran sur téléphone et à droite de la liste
/// sur tablette. Les autres lignes (Équipe, Activité…) ouvrent toujours un
/// écran, qui a sa propre mise en page.
enum SettingsPane {
  /// Nom, adresse, téléphone, informations fiscales.
  store(Routes.storeSettings, isForm: true),

  /// Logo, pied de page et aperçu.
  receipts(Routes.receiptSettings, isForm: true),

  /// Imprimante Bluetooth. Visible par tous : affichée par défaut.
  printer(Routes.bluetoothSetup),

  /// Formule en cours et formules proposées.
  subscription(Routes.subscription),

  /// Téléphone, e-mail, nom du vendeur, code PIN.
  account(Routes.account, isForm: true),

  /// Ce qui attend, dernier envoi.
  sync(Routes.syncStatus);

  const SettingsPane(this.route, {this.isForm = false});

  /// Écran du même réglage.
  final String route;

  /// Une saisie y est possible : en paysage sur téléphone, elle s'ouvre en
  /// plein écran, pour survivre à une rotation.
  final bool isForm;
}

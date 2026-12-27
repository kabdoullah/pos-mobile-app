/// Réponse négative du commerçant à la dernière demande d'autorisation
/// Bluetooth.
enum BluetoothRefusal {
  /// Refusée : une nouvelle demande peut encore s'afficher.
  denied,

  /// Refusée définitivement : seuls les réglages du téléphone la changent.
  blocked,
}

/// Mémorise le dernier refus de l'autorisation Bluetooth.
///
/// Android répond « refusé » même quand rien n'a été demandé, et ne signale
/// un refus définitif qu'en réponse à une demande : sans cette mémoire,
/// l'écran Imprimante ne peut pas distinguer les trois cas.
abstract interface class BluetoothRefusalRepository {
  /// Le dernier refus, ou null si rien n'a été demandé ou refusé.
  Future<BluetoothRefusal?> read();

  /// Mémorise [refusal] (null : autorisation accordée, refus oublié).
  Future<void> save(BluetoothRefusal? refusal);
}

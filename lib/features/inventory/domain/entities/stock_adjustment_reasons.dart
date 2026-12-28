/// Motifs proposés pour un ajustement de stock. Ils sont enregistrés tels
/// quels dans la note du mouvement.
abstract final class StockAdjustmentReasons {
  /// Livraison d'un fournisseur.
  static const supplierDelivery = 'Réception fournisseur';

  /// Article rendu par un client.
  static const customerReturn = 'Retour client';

  /// Écart constaté en comptant.
  static const inventoryCorrection = 'Correction inventaire';

  /// Motifs d'une entrée.
  static const entry = [supplierDelivery, customerReturn, inventoryCorrection];

  /// Marchandise perdue.
  static const losses = ['Casse', 'Périmé', 'Vol'];

  /// Motifs d'une sortie.
  static const exit = [...losses, inventoryCorrection];
}

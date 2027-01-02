/// Place donnée à une étape de la vente (« Encaisser », « Vente enregistrée »).
enum SaleStepLayout {
  /// Page entière, une colonne : téléphone en portrait.
  page,

  /// Page entière, deux colonnes : téléphone en paysage.
  compact,

  /// Panneau à droite du catalogue : tablette.
  panel,
}

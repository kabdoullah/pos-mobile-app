/// Endroit de l'écran montré pendant une visite, avec sa bulle.
enum TourStop {
  /// Accueil : « Nouvelle vente ».
  newSale(
    'Vendez depuis ici',
    'Ce grand bouton ouvre vos produits. C’est le geste le plus fréquent de '
        'la journée.',
  ),

  /// Accueil : la caisse du jour.
  drawer(
    'Votre tiroir en direct',
    'Ma Caisse calcule ce que vous devriez avoir. Touchez « Gérer » pour '
        'noter une entrée ou une sortie.',
  ),

  /// Vendre : un produit.
  product(
    'Touchez un produit pour l’ajouter',
    'Les boutons − et + apparaissent ensuite pour changer la quantité.',
  ),

  /// Vendre : grille ou liste.
  catalogLayout(
    'Grille ou liste, au choix',
    'La liste convient aux noms longs. Votre choix est gardé.',
  ),

  /// Vendre, sur téléphone : la barre du panier, encore vide.
  cartBar(
    'Encaissez quand le panier est prêt',
    'Le bouton « Encaisser » apparaît ici dès le premier article. Touchez le '
        'total, à gauche, pour vérifier le panier.',
  ),

  /// Vendre, sur tablette : le panier est déjà à l'écran.
  cartPanel(
    'Encaissez quand le panier est prêt',
    'Vos articles et le total s’affichent ici. Le bouton « Encaisser » '
        's’active dès le premier article.',
  ),

  /// Stock : « Ajuster ».
  adjustStock(
    'Une livraison ? Touchez « Ajuster »',
    'Indiquez combien vous avez reçu. Le nouveau stock s’affiche avant de '
        'valider.',
  ),

  /// Ma caisse, fermée : « Ouvrir la caisse ».
  openRegister(
    'On commence par ouvrir la caisse',
    'Comptez l’argent du tiroir. C’est le point de départ pour savoir, ce '
        'soir, s’il manque quelque chose.',
  ),

  /// Clôture : les billets à compter.
  countBills(
    'Comptez, Ma Caisse additionne',
    'Indiquez le nombre de billets et de pièces. Vous comparez ensuite avec '
        'le montant attendu.',
  ),

  /// Détail d'une vente : « Retourner des articles ».
  returnItems(
    'Un client rapporte un article ?',
    'Ouvrez sa vente et touchez ce bouton. Le stock et la caisse sont '
        'corrigés pour vous.',
  );

  const TourStop(this.title, this.text);

  /// Titre de la bulle.
  final String title;

  /// Phrase sous le titre.
  final String text;
}

/// Visite guidée d'un écran : trois étapes au plus. Le nom sert de clé sur
/// l'appareil : ne pas le changer.
enum Tour {
  /// Accueil.
  home([TourStop.newSale, TourStop.drawer]),

  /// Vendre.
  sale([
    TourStop.product,
    TourStop.catalogLayout,
    // L'un ou l'autre, selon la place.
    TourStop.cartBar,
    TourStop.cartPanel,
  ]),

  /// Stock.
  stock([TourStop.adjustStock]),

  /// Ma caisse, quand elle est fermée.
  openRegister([TourStop.openRegister]),

  /// Comptage de la clôture.
  closeRegister([TourStop.countBills]),

  /// Détail d'une vente.
  saleDetail([TourStop.returnItems]);

  const Tour(this.stops);

  /// Étapes, dans l'ordre. Celles qui ne sont pas à l'écran sont sautées.
  final List<TourStop> stops;
}

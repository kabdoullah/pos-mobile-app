/// Action protégée, accordée par le rôle du membre (phase 5 du backend,
/// `app/core/permissions.py`). L'app ne connaît que les clés : la liste d'un
/// membre vient du serveur, jamais d'une matrice rôle → permissions locale.
enum AppPermission {
  /// Catalogue, recherche, code-barres.
  catalogView('catalog.view'),

  /// Créer, modifier, supprimer un produit ou une catégorie, import.
  catalogEdit('catalog.edit'),

  /// Encaisser.
  salesCreate('sales.create'),

  /// Historique des ventes, détail, réimpression, résumé du jour.
  salesViewAll('sales.view_all'),

  /// Ses ventes du jour (caissier).
  salesViewOwn('sales.view_own'),

  /// Retours.
  returnsCreate('returns.create'),

  /// Ouvrir la caisse.
  cashOpen('cash.open'),

  /// Clôturer la caisse.
  cashClose('cash.close'),

  /// Entrées et sorties d'espèces.
  cashMovement('cash.movement'),

  /// Historique des sessions de caisse.
  cashView('cash.view'),

  /// Ajuster le stock.
  stockAdjust('stock.adjust'),

  /// Infos de la boutique, logo, formule en cours.
  storeView('store.view'),

  /// Modifier la boutique, le logo, les reçus.
  storeSettings('store.settings'),

  /// Changer de formule, demandes, historique.
  subscriptionManage('subscription.manage'),

  /// Employés.
  membersManage('members.manage'),

  /// Enregistrer un appareil.
  devicesEnroll('devices.enroll'),

  /// Écran « Appareils », révocation.
  devicesRevoke('devices.revoke'),

  /// Profil du compte, e-mail.
  accountManage('account.manage'),

  /// Supprimer le compte.
  storeDelete('store.delete'),

  /// Opérations à vérifier.
  activityView('activity.view');

  const AppPermission(this.key);

  /// Clé envoyée par le serveur.
  final String key;

  static final _byKey = {for (final p in values) p.key: p};

  /// Permissions connues parmi [keys] ; une clé inconnue (serveur plus
  /// récent) est ignorée.
  static Set<AppPermission> fromKeys(Iterable<String> keys) => {
    for (final key in keys) ?_byKey[key],
  };
}

/// Permissions de l'opérateur courant.
///
/// Le propriétaire a toutes les permissions (contrat de la phase 5), ainsi
/// qu'un ancien jeton sans membre : rien ne change pour lui.
class OperatorPermissions {
  const OperatorPermissions._(this._granted, {required bool all}) : _all = all;

  /// Permissions accordées à [granted] seulement.
  factory OperatorPermissions.only(Set<AppPermission> granted) =>
      OperatorPermissions._(granted, all: false);

  /// Toutes les permissions (propriétaire, ancien jeton).
  static const all = OperatorPermissions._({}, all: true);

  /// Aucune permission (pas de session ouverte).
  static const none = OperatorPermissions._({}, all: false);

  final Set<AppPermission> _granted;
  final bool _all;

  /// True si l'opérateur peut faire l'action [permission].
  bool can(AppPermission permission) => _all || _granted.contains(permission);

  @override
  bool operator ==(Object other) =>
      other is OperatorPermissions &&
      other._all == _all &&
      other._granted.length == _granted.length &&
      other._granted.containsAll(_granted);

  @override
  int get hashCode => Object.hash(_all, Object.hashAllUnordered(_granted));
}

import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'operation_author.dart';

part 'current_operator.g.dart';

/// Membre au nom duquel les opérations sont créées, tant que la session est
/// déverrouillée. Écrit par la couche auth (déverrouillage, verrouillage,
/// changement de compte), lu par la file de synchronisation au moment de
/// figer l'auteur.
@Riverpod(keepAlive: true)
class CurrentOperator extends _$CurrentOperator {
  @override
  Operator? build() => null;

  /// Session ouverte (ou rouverte) par [memberId].
  void set(String memberId, AuthLevel level) =>
      state = (memberId: memberId, level: level);

  /// Opérateur courant, lu au moment de figer l'auteur d'une opération.
  Operator? get current => state;

  /// Plus d'opérateur (verrouillage, déconnexion).
  void clear() => state = null;
}

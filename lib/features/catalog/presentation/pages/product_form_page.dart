import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/index.dart';
import '../widgets/product_form.dart';

/// Page de création ou de modification d'un produit.
class ProductFormPage extends StatelessWidget {
  /// Crée une [ProductFormPage].
  const ProductFormPage({
    super.key,
    this.productId,
    this.initialBarcode,
    this.initialName,
  });

  /// ID du produit en mode édition, null en mode création.
  final String? productId;

  /// Code-barres pré-rempli quand on arrive d'une recherche par scan
  /// infructueuse.
  final String? initialBarcode;

  /// Nom pré-rempli quand on arrive d'une recherche sans résultat.
  final String? initialName;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: PageAppBar(
      title: productId == null ? 'Nouveau produit' : 'Modifier le produit',
    ),
    body: ContentWidth(
      child: ProductForm(
        productId: productId,
        initialBarcode: initialBarcode,
        initialName: initialName,
        onDone: (_) => context.pop(),
      ),
    ),
  );
}

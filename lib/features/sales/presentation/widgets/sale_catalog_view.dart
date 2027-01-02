import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../catalog/domain/entities/product.dart';
import '../../../onboarding/domain/entities/tour.dart';
import '../../../onboarding/presentation/widgets/tour_launcher.dart';
import '../providers/sale_catalog_layout_provider.dart';
import 'sale_product_row.dart';
import 'sale_product_tile.dart';

/// Espace entre deux tuiles.
const double _gap = AppSpacing.sm;

/// Largeur minimale d'une tuile : 2 colonnes sur un téléphone, 4 à côté du
/// panier d'une tablette.
const double _minTileWidth = 150;

/// En dessous, les mots se couperaient au milieu : une seule colonne. Sinon,
/// toujours deux sur un téléphone.
const double _narrowTileWidth = 120;

/// Produits à vendre, en grille ou en liste, dans leur propre défilement.
///
/// La hauteur de chaque rangée est mesurée d'après les noms, au fur et à mesure
/// du défilement : aucun nom n'est coupé, un catalogue de 1 000 produits reste
/// fluide, et le premier produit visible le reste quand on passe de la grille
/// à la liste ou qu'on tourne l'appareil.
class SaleCatalogView extends StatefulWidget {
  /// Crée le catalogue.
  const SaleCatalogView({
    required this.products,
    required this.cartQuantities,
    required this.layout,
    required this.onAdd,
    required this.onDecrease,
    required this.onEditQuantity,
    this.margin = AppSpacing.md,
    super.key,
  });

  /// Produits affichés, dans l'ordre.
  final List<Product> products;

  /// Quantité déjà au panier, par id de produit.
  final Map<String, int> cartQuantities;

  /// Grille ou liste.
  final SaleCatalogLayout layout;

  /// Ajoute une unité (toucher le produit, ou « + »).
  final ValueChanged<Product> onAdd;

  /// Retire une unité.
  final ValueChanged<Product> onDecrease;

  /// Ouvre la saisie détaillée de la quantité (appui long, chiffre).
  final ValueChanged<Product> onEditQuantity;

  /// Marge à gauche et à droite.
  final double margin;

  @override
  State<SaleCatalogView> createState() => _SaleCatalogViewState();
}

class _SaleCatalogViewState extends State<SaleCatalogView>
    with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  late final _appearance = AnimationController(
    vsync: this,
    duration: AppAnimations.viewSwitch,
    value: 1,
  );

  /// Hauteurs déjà mesurées, par disposition : revenir de la liste à la grille,
  /// ou tourner l'appareil deux fois, ne mesure rien de nouveau.
  final _heightsByShape = <Object, Map<(String, double), double>>{};
  _Rows? _rows;

  static const double _topPadding = 6;

  @override
  void didUpdateWidget(SaleCatalogView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout &&
        !MediaQuery.disableAnimationsOf(context)) {
      unawaited(_appearance.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _appearance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth - 2 * widget.margin;
      final rows = _measure(context, width);
      _keepPosition(rows);
      _rows = rows;
      return FadeTransition(
        opacity: _appearance,
        child: CustomScrollView(
          controller: _scroll,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                widget.margin,
                _topPadding,
                widget.margin,
                AppSpacing.md,
              ),
              sliver: SliverVariedExtentList.builder(
                key: ValueKey((widget.layout, rows.columns)),
                itemCount: rows.count,
                itemExtentBuilder: (index, _) => rows.extentOf(index),
                itemBuilder: (context, index) =>
                    rows.isGrid ? _tiles(rows, index) : _row(rows, index),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _tiles(_Rows rows, int row) => Padding(
    padding: const EdgeInsets.only(bottom: _gap),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _gap,
      children: [
        for (var i = 0; i < rows.columns; i++)
          Expanded(
            child: switch (rows.productAt(row, i)) {
              null => const SizedBox.shrink(),
              final product => _asTourTarget(
                row == 0 && i == 0,
                SaleProductTile(
                  key: ValueKey(product.id),
                  product: product,
                  inCart: widget.cartQuantities[product.id] ?? 0,
                  onAdd: () => widget.onAdd(product),
                  onDecrease: () => widget.onDecrease(product),
                  onEditQuantity: () => widget.onEditQuantity(product),
                ),
              ),
            },
          ),
      ],
    ),
  );

  Widget _row(_Rows rows, int index) {
    final product = rows.products[index];
    return _asTourTarget(
      index == 0,
      SaleProductRow(
        key: ValueKey(product.id),
        product: product,
        inCart: widget.cartQuantities[product.id] ?? 0,
        isStacked: rows.isStacked,
        onAdd: () => widget.onAdd(product),
        onDecrease: () => widget.onDecrease(product),
        onEditQuantity: () => widget.onEditQuantity(product),
      ),
    );
  }

  /// La visite de « Vendre » montre le premier produit.
  static Widget _asTourTarget(bool isFirst, Widget product) =>
      isFirst ? TourTarget(stop: TourStop.product, child: product) : product;

  _Rows _measure(BuildContext context, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    final isGrid = widget.layout == SaleCatalogLayout.grid;
    final scale = scaler.scale(1);
    final columns = isGrid
        ? ((width + _gap) / (_minTileWidth * math.max(1, scale) + _gap))
              .floor()
              .clamp(
                width + _gap >= 2 * (_narrowTileWidth * scale + _gap) ? 2 : 1,
                6,
              )
        : 1;
    final isStacked =
        !isGrid && context.hasLargeText && width < ResponsiveBreakpoints.medium;

    final measuredFor = (isGrid, width, columns, scaler, isStacked);
    // Fenêtre redimensionnée à la main : pas d'accumulation.
    if (_heightsByShape.length > 6) _heightsByShape.clear();
    final heights = _heightsByShape[measuredFor] ??= {};
    final tileWidth = (width - _gap * (columns - 1)) / columns;
    return _Rows(
      products: widget.products,
      columns: columns,
      isGrid: isGrid,
      isStacked: isStacked,
      shape: measuredFor,
      heightOf: (product) {
        final inCart = widget.cartQuantities[product.id] ?? 0;
        final textWidth = isGrid
            ? SaleProductTile.textWidthFor(tileWidth)
            : SaleProductRow.textWidthFor(
                width,
                product: product,
                inCart: inCart,
                isStacked: isStacked,
              );
        // Le prix et l'état du stock comptent aussi : ils peuvent passer à la
        // ligne.
        final key = isGrid
            ? product.name
            : '${product.name}\n${product.sellingPrice}'
                  '\n${SaleProductRow.stockNoteOf(product)}';
        return heights[(key, textWidth)] ??= isGrid
            ? SaleProductTile.heightFor(context, product, textWidth) + _gap
            : SaleProductRow.heightFor(
                context,
                product,
                textWidth,
                isStacked: isStacked,
              );
      },
    );
  }

  /// Garde le premier produit visible en haut quand la disposition change :
  /// grille ou liste, nombre de colonnes, largeur.
  void _keepPosition(_Rows next) {
    final previous = _rows;
    if (previous == null ||
        !_scroll.hasClients ||
        previous.shape == next.shape ||
        previous.count == 0) {
      return;
    }
    final offset = _scroll.position.pixels - _topPadding;
    // Tout en haut : rien à rattraper.
    if (offset <= 0) return;
    final row = previous.rowAt(offset);
    final first = previous.products[row * previous.columns].id;
    final index = next.products.indexWhere((product) => product.id == first);
    if (index < 0) return;
    // Avant la mise en page du défilement : aucune image intermédiaire.
    _scroll.position.correctPixels(
      next.offsetOf(index ~/ next.columns) + _topPadding,
    );
  }
}

/// Rangées du catalogue et leurs hauteurs, mesurées à la demande.
class _Rows {
  _Rows({
    required this.products,
    required this.columns,
    required this.isGrid,
    required this.isStacked,
    required this.shape,
    required this.heightOf,
  });

  final List<Product> products;
  final int columns;
  final bool isGrid;
  final bool isStacked;

  /// Ce dont dépendent les hauteurs : affichage, largeur, taille du texte.
  final Object shape;
  final double Function(Product product) heightOf;

  /// Début de chaque rangée mesurée ; le dernier est la fin de la dernière.
  final _starts = <double>[0];

  int get count => (products.length / columns).ceil();

  Product? productAt(int row, int column) {
    final index = row * columns + column;
    return index < products.length ? products[index] : null;
  }

  double? extentOf(int row) =>
      row < count ? offsetOf(row + 1) - offsetOf(row) : null;

  double offsetOf(int row) {
    while (_starts.length <= row) {
      final index = _starts.length - 1;
      var height = 0.0;
      for (var i = 0; i < columns; i++) {
        final product = productAt(index, i);
        if (product != null) height = math.max(height, heightOf(product));
      }
      _starts.add(_starts.last + height);
    }
    return _starts[row];
  }

  /// Rangée affichée à [offset].
  int rowAt(double offset) {
    var row = 0;
    while (row < count - 1 && offsetOf(row + 1) <= offset) {
      row++;
    }
    return row;
  }
}

/// Hauteur de [text] sur [width] points, comme l'affichera un `Text` ici.
double measureText(BuildContext context, InlineSpan text, double width) {
  final painter = TextPainter(
    text: TextSpan(style: DefaultTextStyle.of(context).style, children: [text]),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout(maxWidth: math.max(0, width));
  final height = painter.height;
  painter.dispose();
  return height.ceilToDouble();
}

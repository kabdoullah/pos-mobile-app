import 'dart:async';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:logger/logger.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/barcode_utils.dart';
import '../../../../core/utils/grouped_amount_formatter.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/product.dart';
import '../../providers/catalog_di_providers.dart';
import '../providers/catalog_providers.dart';
import '../providers/category_providers.dart';
import '../providers/product_image_providers.dart';
import 'category_choice.dart';
import 'category_picker.dart';
import 'product_form_parts.dart';

/// Place donnée au formulaire d'un produit.
enum ProductFormLayout {
  /// Page entière ; l'en-tête est celui de la page.
  page,

  /// Panneau à droite de la liste, sur tablette (création seulement).
  panel,
}

/// Formulaire de création ou de modification d'un produit : un nom et un prix
/// suffisent, le reste est facultatif.
class ProductForm extends ConsumerStatefulWidget {
  /// Crée le formulaire.
  const ProductForm({
    required this.onDone,
    this.productId,
    this.initialBarcode,
    this.initialName,
    this.layout = ProductFormLayout.page,
    this.onClose,
    super.key,
  });

  /// ID du produit à modifier ; `null` = création.
  final String? productId;

  /// Code-barres pré-rempli, après un scan sans résultat.
  final String? initialBarcode;

  /// Nom pré-rempli, après une recherche sans résultat.
  final String? initialName;

  /// Place disponible.
  final ProductFormLayout layout;

  /// Ferme le panneau ([ProductFormLayout.panel]).
  final VoidCallback? onClose;

  /// Enregistré (avec le produit créé) ou supprimé : le formulaire a fini.
  final ValueChanged<Product?> onDone;

  @override
  ConsumerState<ProductForm> createState() => ProductFormState();
}

/// État de [ProductForm], public pour l'écran qui l'héberge.
class ProductFormState extends ConsumerState<ProductForm> {
  /// Quelque chose a été saisi : fermer le formulaire le perdrait.
  bool get hasInput =>
      _photo != null ||
      [
        _nameController,
        _priceController,
        _purchasePriceController,
        _barcodeController,
        _stockController,
        _minStockController,
      ].any((controller) => controller.text.trim().isNotEmpty);

  /// Un enregistrement est en cours.
  bool get isSaving => _isLoading;

  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _purchasePriceController;
  late TextEditingController _barcodeController;
  late TextEditingController _stockController;
  late TextEditingController _minStockController;
  String? _nameError;
  String? _priceError;
  String? _purchasePriceError;
  String? _stockError;
  String? _minStockError;
  String? _barcodeError;
  bool _isLoading = false;

  /// Un appui sur « Enregistrer » est en cours de traitement, question sur le
  /// nom comprise.
  bool _isSubmitting = false;
  bool _prefilled = false;

  // Prix de vente en cours de saisie : « 15 » en route vers « 1500 » ne doit
  // pas déjà annoncer une vente à perte.
  bool _sellingPriceFocused = false;

  // Enchaînement « Suivant » : la catégorie (sélecteur) est sautée pour ne
  // pas fermer le clavier.
  final _barcodeFocus = FocusNode();
  final _nameFocus = FocusNode();
  final _purchasePriceFocus = FocusNode();
  final _priceFocus = FocusNode();
  final _stockFocus = FocusNode();
  final _minStockFocus = FocusNode();

  /// Stock déjà suivi à l'ouverture (modification) : il ne se change plus
  /// ici mais par « Ajuster » (mouvement tracé).
  bool _stockTracked = false;
  static final _logger = Logger();

  // Code-barres (normalisé) dont vient le nom affiché, tant que l'utilisateur
  // n'a pas retouché ce nom ; null sinon. Un nom suggéré peut être remplacé
  // par un nouveau scan, un nom saisi jamais.
  String? _nameSuggestedFor;
  bool get _nameSuggested => _nameSuggestedFor != null;
  String? _categoryId;
  String? _initialCategoryId;

  /// Photo choisie à la création, envoyée une fois le produit enregistré.
  File? _photo;

  /// Le champ du code-barres remplace la touche « Scanner le code-barres » dès
  /// qu'il y a un code, ou pour le saisir à la main.
  late bool _hasBarcodeField =
      widget.productId != null || widget.initialBarcode != null;

  bool get _isEditing => widget.productId != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _priceController = TextEditingController();
    _purchasePriceController = TextEditingController();
    _barcodeController = TextEditingController(
      text: widget.initialBarcode ?? '',
    );
    _stockController = TextEditingController();
    _minStockController = TextEditingController();
    _priceFocus.addListener(_onPriceFocusChanged);
    final initialBarcode = widget.initialBarcode;
    if (widget.productId == null && initialBarcode != null) {
      unawaited(_suggestName(initialBarcode));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _purchasePriceController.dispose();
    _barcodeController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    for (final node in [
      _barcodeFocus,
      _nameFocus,
      _purchasePriceFocus,
      _priceFocus,
      _stockFocus,
      _minStockFocus,
    ]) {
      node.dispose();
    }
    super.dispose();
  }

  void _onPriceFocusChanged() =>
      setState(() => _sellingPriceFocused = _priceFocus.hasFocus);

  /// Passe au champ [next] (« Suivant » du clavier) ; la vue défile jusqu'à
  /// lui, le clavier reste ouvert.
  void _focus(FocusNode next) => next.requestFocus();

  Future<void> _openScanner() async {
    final code = await context.push<String>(Routes.barcodeScanner);
    if (code != null && mounted) {
      setState(() => _hasBarcodeField = true);
      _barcodeController.text = code;
      await _suggestName(code);
    }
  }

  /// Le nom peut être (re)rempli : vide, ou encore tel que suggéré.
  bool get _nameReplaceable =>
      _nameController.text.trim().isEmpty || _nameSuggested;

  /// Pré-remplit le nom depuis le référentiel embarqué (création seulement).
  ///
  /// Ne remplace jamais un nom saisi, même pendant la recherche, et ignore une
  /// réponse arrivée alors que le champ code-barres a changé entre-temps.
  Future<void> _suggestName(String barcode) async {
    if (widget.productId != null || !_nameReplaceable) return;
    final code = normalizeBarcode(barcode);
    String? name;
    if (code != null) {
      try {
        name = await ref
            .read(barcodeReferenceRepositoryProvider)
            .suggestName(code);
      } catch (e, st) {
        // Suggestion facultative : la saisie manuelle reste possible.
        _logger.w(
          'Référentiel de codes-barres illisible',
          error: e,
          stackTrace: st,
        );
      }
    }
    if (!mounted ||
        normalizeBarcode(_barcodeController.text) != code ||
        !_nameReplaceable) {
      return;
    }
    if (name != null) {
      setState(() {
        _nameController.text = name!;
        _nameSuggestedFor = code;
        _nameError = null;
      });
    } else {
      _dropSuggestedName();
    }
  }

  /// Retire un nom suggéré qui ne correspond plus au code-barres affiché.
  void _dropSuggestedName() {
    if (!_nameSuggested) return;
    setState(() {
      _nameController.clear();
      _nameSuggestedFor = null;
    });
  }

  void _onBarcodeEdited(String text) {
    if (_nameSuggested && normalizeBarcode(text) != _nameSuggestedFor) {
      _dropSuggestedName();
    }
  }

  /// Montant saisi, sans les espaces de milliers ; `null` s'il est illisible.
  static Decimal? _parseAmount(String text) =>
      Decimal.tryParse(ungroupAmount(text.trim()));

  static const _amountError = 'Entrez un montant en chiffres, sans virgule.';

  bool _validate() {
    String? nameError;
    String? priceError;
    String? purchasePriceError;
    String? stockError;
    String? minStockError;
    String? barcodeError;

    if (_nameController.text.trim().isEmpty) {
      nameError = 'Le nom est obligatoire.';
    }

    final sellingPrice = _parseAmount(_priceController.text);
    if (_priceController.text.trim().isEmpty) {
      priceError = 'Le prix de vente est obligatoire.';
    } else if (sellingPrice == null || sellingPrice < Decimal.zero) {
      priceError = _amountError;
    }

    // Prix d'achat optionnel ; vendre à perte reste permis (ADR-0009).
    final purchaseText = _purchasePriceController.text.trim();
    final purchasePrice = _parseAmount(purchaseText);
    if (purchaseText.isNotEmpty &&
        (purchasePrice == null || purchasePrice < Decimal.zero)) {
      purchasePriceError = _amountError;
    }

    final stockText = _stockController.text.trim();
    if (stockText.isNotEmpty && int.tryParse(stockText) == null) {
      stockError = 'Entrez un nombre entier valide';
    }

    final minStockText = _minStockController.text.trim();
    if (minStockText.isNotEmpty && int.tryParse(minStockText) == null) {
      minStockError = 'Entrez un nombre entier valide';
    }

    // Sans ce contrôle, normalizeBarcode écarterait le code en silence et le
    // produit serait introuvable au scan.
    final barcodeText = _barcodeController.text.trim();
    if (barcodeText.isNotEmpty && normalizeBarcode(barcodeText) == null) {
      barcodeError = '6 à 50 lettres ou chiffres, sans espace ni tiret';
    }

    setState(() {
      _nameError = nameError;
      _priceError = priceError;
      _purchasePriceError = purchasePriceError;
      _stockError = stockError;
      _minStockError = minStockError;
      _barcodeError = barcodeError;
    });

    return nameError == null &&
        priceError == null &&
        purchasePriceError == null &&
        stockError == null &&
        minStockError == null &&
        barcodeError == null;
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_validate()) return;
    // Verrouillé avant toute attente : deux appuis rapides ne créent pas deux
    // produits.
    _isSubmitting = true;
    try {
      if (!await _confirmDuplicateName() || !mounted) return;
      setState(() => _isLoading = true);
      final product = _isEditing ? await _update() : await _create();
      if (mounted) widget.onDone(product);
    } catch (e) {
      _showError(e);
    } finally {
      _isSubmitting = false;
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? get _purchasePrice {
    final text = ungroupAmount(_purchasePriceController.text.trim());
    return text.isEmpty ? null : text;
  }

  String? get _barcode {
    final text = _barcodeController.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<Product> _create() async {
    final product = await ref
        .read(productEditorProvider.notifier)
        .create(
          name: _nameController.text.trim(),
          sellingPrice: ungroupAmount(_priceController.text.trim()),
          purchasePrice: _purchasePrice,
          barcode: _barcode,
          currentStock: int.tryParse(_stockController.text.trim()),
          minStock: int.tryParse(_minStockController.text.trim()),
          categoryId: _categoryId,
        );
    final photo = _photo;
    if (photo != null && mounted) _sendPhoto(product, photo);
    return product;
  }

  /// Envoie la photo d'un produit déjà enregistré, sans retenir l'écran. Un
  /// échec (pas d'Internet, serveur) ne touche pas au produit : un message dit
  /// où ajouter la photo.
  void _sendPhoto(Product product, File photo) {
    final messenger = ScaffoldMessenger.of(context);
    final editor = ref.read(productImageEditorProvider.notifier);
    final isOnline = ref.read(isOnlineProvider).value ?? true;
    Future<void> send() async {
      try {
        if (isOnline) {
          await editor.upload(product.id, photo);
          return;
        }
      } catch (e, st) {
        _logger.w(
          'Photo du nouveau produit non envoyée',
          error: e,
          stackTrace: st,
        );
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '« ${product.name} » est enregistré, mais pas sa photo. '
            'Ajoutez-la depuis sa fiche quand vous aurez Internet.',
          ),
        ),
      );
    }

    unawaited(send());
  }

  Future<Product?> _update() async {
    final id = widget.productId!;
    final repository = ref.read(catalogRepositoryProvider);
    // Stock suivi : il ne se change que par « Ajuster » ; on renvoie le stock
    // actuel relu, jamais celui affiché à l'ouverture (des ventes ont pu le
    // modifier entre-temps).
    final currentStock = _stockTracked
        ? (await repository.getProduct(id))?.currentStock
        : int.tryParse(_stockController.text.trim());
    await ref
        .read(productEditorProvider.notifier)
        .update(
          id: id,
          name: _nameController.text.trim(),
          sellingPrice: ungroupAmount(_priceController.text.trim()),
          purchasePrice: _purchasePrice,
          barcode: _barcode,
          currentStock: currentStock,
          minStock: int.tryParse(_minStockController.text.trim()),
        );
    if (_categoryId != _initialCategoryId) {
      await ref
          .read(categoryEditorProvider.notifier)
          .setProductCategory(id, _categoryId);
    }
    return null;
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(errorToFrench(error))));
  }

  /// Un autre produit porte déjà ce nom : demande confirmation (deux
  /// variantes peuvent être voulues, mais se confondent en caisse).
  Future<bool> _confirmDuplicateName() async {
    final products = await ref
        .read(catalogRepositoryProvider)
        .watchProducts()
        .first;
    final same = findProductWithSameName(
      products,
      _nameController.text,
      excludeId: widget.productId,
    );
    if (same == null || !mounted) return true;
    final saveAnyway = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AppDialog(
        title: '« ${same.name} » existe déjà',
        message:
            'Un produit du même nom est vendu '
            '${formatFcfa(same.sellingPrice)}. En caisse, les deux se '
            'confondront. Ajoutez un détail au nom (taille, marque) pour les '
            'distinguer.',
        actions: [
          PrimaryButton(
            label: 'Modifier le nom',
            onPressed: () => Navigator.of(context).pop(false),
          ),
          SecondaryButton(
            label: 'Enregistrer quand même',
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (saveAnyway ?? false) return true;
    if (mounted) _nameFocus.requestFocus();
    return false;
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Supprimer « ${_nameController.text.trim()} » ?',
      message:
          'Il ne sera plus proposé en caisse ni dans le stock. Ses ventes '
          'passées restent dans l’historique.',
      confirmLabel: 'Supprimer',
      isDangerous: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(productEditorProvider.notifier).delete(widget.productId!);
      if (mounted) widget.onDone(null);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickPhoto() async {
    final choice = await showImageSourceSheet(
      context,
      title: 'Photo du produit',
      canRemove: _photo != null,
    );
    if (choice == null || !mounted) return;
    setState(() => _photo = choice is File ? choice : null);
  }

  /// Remplit le formulaire en modification — une seule fois, quels que soient
  /// les changements suivants.
  void _prefill(Product product) {
    _prefilled = true;
    _nameController.text = product.name;
    _priceController.text = groupAmount(product.sellingPrice.toString());
    _purchasePriceController.text = groupAmount(
      product.purchasePrice?.toString() ?? '',
    );
    _barcodeController.text = product.barcode ?? '';
    final stock = product.currentStock;
    if (stock != null) {
      _stockController.text = '$stock';
      _stockTracked = true;
    }
    _minStockController.text = product.minStock?.toString() ?? '';
    _categoryId = product.categoryId;
    _initialCategoryId = product.categoryId;
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.productId;
    if (id != null) {
      final product = ref.watch(productProvider(id)).value;
      if (product != null && !_prefilled) _prefill(product);
    }
    final isPanel = widget.layout == ProductFormLayout.panel;
    final margin = isPanel ? AppSpacing.s20 : AppSpacing.md;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isPanel)
          PanelHeader(
            title: 'Nouveau produit',
            actions: [
              IconButton(
                tooltip: 'Fermer',
                onPressed: _isLoading ? null : widget.onClose,
                icon: const Icon(AppIcons.x),
              ),
            ],
          ),
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(margin, 0, margin, AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: isPanel ? AppSpacing.s12 : 14,
              children: _isEditing ? _editFields() : _createFields(),
            ),
          ),
        ),
        BottomActionBar(
          margin: margin,
          child: PrimaryButton(
            label: _isEditing
                ? 'Enregistrer les modifications'
                : 'Enregistrer le produit',
            height: AppSpacing.buttonHeight,
            isProminent: true,
            onPressed: _isLoading ? null : _submit,
            isLoading: _isLoading,
          ),
        ),
      ],
    );
  }

  List<Widget> _createFields() => [
    _nameField(next: _priceFocus),
    MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.6,
      child: _priceField(
        next: _hasBarcodeField ? _barcodeFocus : _stockFocus,
        isLarge: true,
      ),
    ),
    if (_hasBarcodeField)
      _barcodeField(next: _stockFocus)
    else
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SecondaryButton(
            label: 'Scanner le code-barres',
            icon: AppIcons.barcode,
            onPressed: _openScanner,
          ),
          TextButton(
            onPressed: () {
              setState(() => _hasBarcodeField = true);
              _barcodeFocus.requestFocus();
            },
            child: const Text('Saisir le code à la main'),
          ),
        ],
      ),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(height: 1, color: AppColors.of(context).border),
        const SizedBox(height: 6),
        const SectionHeader('Facultatif'),
        FieldPair(
          first: _stockField(next: _minStockFocus),
          second: _minStockField(next: _purchasePriceFocus),
        ),
        const SizedBox(height: AppSpacing.s12),
        FieldPair(
          first: _purchasePriceField(next: null),
          second: CategoryPicker(
            value: _categoryId,
            onChanged: (id) => setState(() => _categoryId = id),
          ),
        ),
      ],
    ),
    ..._margin(),
    ProductPhotoField(photo: _photo, onTap: _isLoading ? null : _pickPhoto),
  ];

  List<Widget> _editFields() => [
    _nameField(next: _priceFocus),
    FieldPair(
      first: _priceField(next: _purchasePriceFocus),
      second: _purchasePriceField(
        next: _stockTracked ? _minStockFocus : _stockFocus,
      ),
    ),
    ..._margin(),
    FieldPair(
      first: _stockField(next: _minStockFocus),
      second: _minStockField(next: _barcodeFocus),
    ),
    _barcodeField(next: null),
    CategoryChoice(
      value: _categoryId,
      onChanged: (id) => setState(() => _categoryId = id),
    ),
    PrimaryButton(
      label: 'Supprimer le produit',
      icon: AppIcons.trash,
      isDangerous: true,
      onPressed: _isLoading ? null : _delete,
    ),
  ];

  /// La marge, seulement quand elle se calcule : pas d'espace vide sinon.
  List<Widget> _margin() {
    final selling = _parseAmount(_priceController.text);
    final purchase = _parseAmount(_purchasePriceController.text);
    if (selling == null || purchase == null) return const [];
    // Vente à perte : annoncée une fois le prix de vente quitté, pas sur une
    // saisie inachevée.
    if (selling < purchase && _sellingPriceFocused) return const [];
    return [
      EstimatedMargin(
        selling: selling,
        purchase: purchase,
        showRate: _isEditing,
      ),
    ];
  }

  /// Champ dont « Suivant » mène à [next] ; `null` = dernier champ, « Terminé ».
  AppTextField _field({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    required FocusNode? next,
    String? hint,
    String? errorText,
    String? suffixText,
    Widget? suffixAction,
    Widget? helper,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
    bool isLarge = false,
    bool readOnly = false,
  }) => AppTextField(
    label: label,
    hint: hint,
    controller: controller,
    focusNode: focusNode,
    errorText: errorText,
    suffixText: suffixText,
    suffixAction: suffixAction,
    helper: helper,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    onChanged: onChanged,
    large: isLarge,
    readOnly: readOnly,
    textInputAction: next == null ? TextInputAction.done : TextInputAction.next,
    onSubmitted: next == null ? null : (_) => _focus(next),
  );

  Widget _nameField({required FocusNode next}) => _field(
    label: 'Nom du produit',
    hint: 'ex. : Riz blanc',
    controller: _nameController,
    focusNode: _nameFocus,
    next: next,
    errorText: _nameError,
    onChanged: (_) {
      if (_nameSuggested) setState(() => _nameSuggestedFor = null);
    },
    helper: _nameSuggested ? const SuggestedNameHint() : null,
  );

  Widget _priceField({required FocusNode next, bool isLarge = false}) => _field(
    label: 'Prix de vente',
    hint: '0',
    suffixText: 'FCFA',
    controller: _priceController,
    focusNode: _priceFocus,
    next: next,
    errorText: _priceError,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: const [GroupedAmountFormatter()],
    onChanged: (_) => setState(() {}),
    isLarge: isLarge,
  );

  Widget _purchasePriceField({required FocusNode? next}) => _field(
    label: 'Prix d’achat',
    hint: 'Facultatif',
    suffixText: _isEditing ? 'FCFA' : null,
    controller: _purchasePriceController,
    focusNode: _purchasePriceFocus,
    next: next,
    errorText: _purchasePriceError,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: const [GroupedAmountFormatter()],
    onChanged: (_) => setState(() {}),
  );

  Widget _stockField({required FocusNode next}) => _field(
    label: _stockTracked ? 'Stock actuel' : 'Stock initial',
    hint: 'Facultatif',
    controller: _stockController,
    focusNode: _stockFocus,
    next: next,
    errorText: _stockError,
    keyboardType: TextInputType.number,
    readOnly: _stockTracked,
    helper: _stockTracked
        ? Text(
            'Se modifie par « Ajuster ».',
            style: AppTypography.caption.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          )
        : null,
  );

  Widget _minStockField({required FocusNode next}) => _field(
    label: 'Seuil d’alerte',
    hint: 'ex. : 5',
    controller: _minStockController,
    focusNode: _minStockFocus,
    next: next,
    errorText: _minStockError,
    keyboardType: TextInputType.number,
  );

  Widget _barcodeField({required FocusNode? next}) => _field(
    label: 'Code-barres',
    hint: 'Facultatif',
    controller: _barcodeController,
    focusNode: _barcodeFocus,
    next: next,
    errorText: _barcodeError,
    onChanged: _onBarcodeEdited,
    suffixAction: IconButton(
      tooltip: 'Scanner un code-barres',
      onPressed: _openScanner,
      icon: Icon(AppIcons.barcode, color: AppColors.of(context).actionText),
    ),
  );
}

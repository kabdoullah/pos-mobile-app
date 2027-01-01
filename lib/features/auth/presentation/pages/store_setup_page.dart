import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

import '../../../../core/icons/app_icons.dart';
import '../../../../app/theme/app_animations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../core/router/main_shell.dart';
import '../../../../core/router/shell_page.dart';
import '../../../../core/utils/phone_formatter.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/store.dart';
import '../../providers/store_provider.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_layout.dart';
import '../widgets/registration_exit.dart';
import '../widgets/registration_stepper.dart';

/// Page de création/configuration de la boutique.
///
/// Mode création : étape 2 de l'inscription (atteinte via le routeur, y compris
/// au relancement si l'app a été fermée à cette étape). Mode édition : ouverte
/// depuis les paramètres, se ferme après l'enregistrement.
///
/// À l'inscription, les informations fiscales (NCC, TVA) sont repliées : la
/// plupart des petits commerces n'en ont pas besoin pour démarrer.
class StoreSetupPage extends ConsumerStatefulWidget {
  /// Crée une page de configuration de la boutique.
  const StoreSetupPage({
    this.isEditMode = false,
    this.isPanel = false,
    super.key,
  });

  /// Si true, la page est en mode édition (depuis les paramètres) et se ferme
  /// au lieu de router.
  final bool isEditMode;

  /// Mode édition affiché à droite des Paramètres (tablette).
  final bool isPanel;

  @override
  ConsumerState<StoreSetupPage> createState() => _StoreSetupPageState();
}

class _StoreSetupPageState extends ConsumerState<StoreSetupPage>
    with UnsavedForm {
  static final _logger = Logger();

  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _nccController = TextEditingController();
  final _phoneController = TextEditingController();

  String? _nameError;
  String? _phoneError;
  String? _saveError;
  bool _isSubjectToVat = false;
  bool _showFiscal = false;
  bool _isLoading = false;

  /// Passe à true une fois le formulaire pré-rempli depuis la boutique
  /// existante. Évite d'écraser les modifications de l'utilisateur si le
  /// provider réémet.
  bool _prefilled = false;

  /// Saisie enregistrée, à comparer à celle du formulaire (mode édition).
  _StoreInput _saved = const ('', '', '', '', false);

  _StoreInput get _input => (
    _nameController.text.trim(),
    _addressController.text.trim(),
    _nccController.text.trim(),
    _phoneController.text.trim(),
    _isSubjectToVat,
  );

  @override
  bool get isSaving => _isLoading;

  @override
  bool get hasChanges => widget.isEditMode && _input != _saved;

  /// Pré-remplit le formulaire depuis la boutique dès que ses données sont
  /// disponibles.
  ///
  /// Gère la course asynchrone où `storeConfigProvider` est encore en
  /// chargement au premier build : appelé à la fois depuis le `ref.read`
  /// initial et depuis un `ref.listen`, pour qu'une valeur arrivée en retard
  /// remplisse quand même les champs.
  void _prefillFrom(AsyncValue<Store?> async) {
    if (_prefilled) return;
    final store = async.asData?.value;
    if (store == null) return;
    _prefilled = true;
    _nameController.text = store.name;
    _addressController.text = store.address ?? '';
    _nccController.text = store.ncc ?? '';
    final phone = store.phone;
    // E.164 (+225XXXXXXXXXX) → saisie locale espacée (07 00 00 00 00).
    if (phone != null && phone.startsWith('+225')) {
      _phoneController.text = const SpacedPhoneFormatter()
          .formatEditUpdate(
            TextEditingValue.empty,
            TextEditingValue(text: phone.substring(4)),
          )
          .text;
    }
    // Reporte le setState hors de la phase de build (ceci peut s'exécuter
    // pendant le build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _isSubjectToVat = store.isSubjectToVat;
        _saved = _input;
        _showFiscal = store.isSubjectToVat || (store.ncc ?? '').isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _nccController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  bool _validateForm() {
    final phone = _phoneController.text.trim();
    setState(() {
      _nameError = _nameController.text.trim().isEmpty
          ? 'Donnez un nom à votre boutique.'
          : null;
      _phoneError = phone.isEmpty || isValidLocalPhoneCi(phone)
          ? null
          : 'Numéro à 10 chiffres, ex. 07 00 00 00 00.';
    });
    return _nameError == null && _phoneError == null;
  }

  String? _trimmedOrNull(TextEditingController c) {
    final text = c.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _saveStore() async {
    if (_isLoading || !_validateForm()) return;
    if (!await ensureOnline(
          context,
          ref,
          action: 'L’enregistrement de la boutique',
        ) ||
        !mounted) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _saveError = null;
    });

    try {
      // Réglages hors de ce formulaire (Paramètres → Reçus) : conservés.
      final current = ref.read(storeConfigProvider).value;
      final phone = _trimmedOrNull(_phoneController);
      final store = Store(
        name: _nameController.text.trim(),
        address: _trimmedOrNull(_addressController),
        ncc: _trimmedOrNull(_nccController),
        isSubjectToVat: _isSubjectToVat,
        receiptFooterText: current?.receiptFooterText,
        logoVersion: current?.logoVersion,
        phone: phone == null ? null : toE164Ci(phone),
      );

      await ref.read(storeConfigProvider.notifier).save(store);
      if (!mounted) return;

      if (widget.isEditMode) {
        setState(() {
          _saved = _input;
          _isLoading = false;
        });
        if (widget.isPanel) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Magasin enregistré'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          popOnce<void>(context);
        }
      } else {
        // Le routeur passe à l'étape PIN.
        await ref.read(authProvider.notifier).proceedToPinSetup();
      }
    } catch (e) {
      _logger.e('Error saving store configuration - $e');
      if (mounted) setState(() => _saveError = errorToFrench(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Pré-remplissage : en édition, et au retour depuis l'étape PIN (la
    // boutique est déjà enregistrée). Pas à la première visite : le serveur
    // a créé une boutique « Ma boutique » par défaut qu'il faut renommer.
    final isRevisit =
        !widget.isEditMode &&
        switch (ref.watch(authProvider).value) {
          AuthStoreSetupRequired(:final isRevisit) => isRevisit,
          _ => false,
        };
    if ((widget.isEditMode || isRevisit) && !_prefilled) {
      ref.listen<AsyncValue<Store?>>(storeConfigProvider, (_, next) {
        _prefillFrom(next);
      });
      _prefillFrom(ref.read(storeConfigProvider));
    }

    final isEditMode = widget.isEditMode;
    final saveError = _saveError;
    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isEditMode)
          Text(
            'Ces informations apparaissent sur vos reçus.',
            style: AppTypography.body.copyWith(
              color: AppColors.of(context).textSecondary,
            ),
          )
        else ...[
          const RegistrationStepper(currentStep: 2),
          const SizedBox(height: 18),
          const AuthHeader(
            title: 'Configurez votre boutique',
            subtitle: 'Seul le nom est obligatoire. Il apparaît sur vos reçus.',
          ),
        ],
        const SizedBox(height: 18),
        if (saveError != null) ...[
          AuthBanner(title: 'Enregistrement impossible', message: saveError),
          const SizedBox(height: 18),
        ],
        AppTextField(
          label: 'Nom de la boutique',
          hint: 'ex. Boutique Awa',
          controller: _nameController,
          errorText: _nameError,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
            _onInput();
          },
        ),
        const SizedBox(height: 18),
        AppTextField(
          label: 'Adresse (facultatif)',
          hint: 'ex. Marché de Cocody',
          controller: _addressController,
          onChanged: (_) => _onInput(),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 18),
        AppTextField(
          label: 'Téléphone (facultatif)',
          hint: '07 00 00 00 00',
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          inputFormatters: const [SpacedPhoneFormatter()],
          errorText: _phoneError,
          onChanged: (_) {
            if (_phoneError != null) setState(() => _phoneError = null);
            _onInput();
          },
          // En édition, la première phrase le dit déjà.
          helper: isEditMode ? null : const FieldHint('Imprimé sur vos reçus.'),
        ),
        const SizedBox(height: 18),
        if (isEditMode) ...[
          const SectionHeader('Informations fiscales'),
          const SizedBox(height: AppSpacing.s12),
          _buildFiscalFields(),
        ] else
          AnimatedSize(
            duration: AppMotion.of(context, AppAnimations.viewSwitch),
            alignment: Alignment.topCenter,
            child: _showFiscal ? _buildFiscalFields() : _buildFiscalToggle(),
          ),
      ],
    );

    if (isEditMode) {
      final margin = ShellPage.marginOf(context, isPanel: widget.isPanel);
      final page = ShellPage(
        branch: ShellBranch.settings,
        title: 'Mon magasin',
        backLabel: 'Paramètres',
        isPanel: widget.isPanel,
        confirmLeave: confirmLeave,
        bottom: PrimaryButton(
          label: 'Enregistrer',
          loadingLabel: 'Enregistrement…',
          height: AppSpacing.buttonHeight,
          onPressed: _saveStore,
          isLoading: _isLoading,
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(margin, 0, margin, AppSpacing.lg),
          child: form,
        ),
      );
      return widget.isPanel ? page : guardBack(page);
    }
    // Étape 2 : aucun retour possible vers « Compte » (déjà créé). La flèche
    // et le retour du téléphone proposent de quitter.
    void askToLeave() => unawaited(confirmRegistrationExit(context));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isLoading) askToLeave();
      },
      child: AuthScaffold(
        backLabel: 'Quitter l’inscription',
        onBack: _isLoading ? null : askToLeave,
        footer: PrimaryButton(
          label: 'Continuer',
          loadingLabel: 'Enregistrement…',
          height: AppSpacing.buttonHeight,
          onPressed: _saveStore,
          isLoading: _isLoading,
        ),
        child: form,
      ),
    );
  }

  /// État replié : un seul lien, pour ne pas donner l'impression d'un
  /// formulaire fiscal.
  Widget _buildFiscalToggle() => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      onPressed: () => setState(() => _showFiscal = true),
      icon: const Icon(AppIcons.plus),
      label: const Text('Ajouter mes informations fiscales'),
    ),
  );

  Widget _buildFiscalFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppTextField(
        label: 'NCC (facultatif)',
        hint: 'Numéro de compte contribuable',
        controller: _nccController,
        onChanged: (_) => _onInput(),
        helper: const FieldHint('Attribué par la DGI, imprimé sur vos reçus.'),
      ),
      const SizedBox(height: AppSpacing.sm),
      _VatRow(
        value: _isSubjectToVat,
        onChanged: (value) => setState(() => _isSubjectToVat = value),
      ),
    ],
  );

  /// Le retour ne demande confirmation que si la saisie a changé.
  void _onInput() {
    if (widget.isEditMode) setState(() {});
  }
}

/// Champs du formulaire : nom, adresse, NCC, téléphone, TVA.
typedef _StoreInput = (String, String, String, String, bool);

/// « Assujetti à la TVA » : toute la ligne bascule l'interrupteur.
class _VatRow extends StatelessWidget {
  const _VatRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: onChanged,
      title: Text(
        'Assujetti à la TVA',
        style: AppTypography.bodyStrong.copyWith(color: colors.textPrimary),
      ),
      subtitle: Text(
        'Votre boutique facture avec TVA.',
        style: AppTypography.metaRegular.copyWith(color: colors.textSecondary),
      ),
    );
  }
}

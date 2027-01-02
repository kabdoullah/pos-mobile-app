import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/network/error_mapper.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/index.dart';
import '../../domain/entities/product_import_result.dart';
import '../providers/product_import_providers.dart';

/// Import de produits en 3 étapes (modèle à partager, une ligne par produit,
/// fichier CSV ou Excel), puis rapport : produits importés et lignes à
/// corriger, une par une.
class ProductImportPage extends ConsumerStatefulWidget {
  /// Crée une [ProductImportPage].
  const ProductImportPage({super.key});

  @override
  ConsumerState<ProductImportPage> createState() => _ProductImportPageState();
}

class _ProductImportPageState extends ConsumerState<ProductImportPage> {
  File? _selectedFile;
  String? _downloadingFormat;
  bool _isImporting = false;
  ProductImportResult? _result;

  Future<void> _downloadTemplate(String format) async {
    if (!await ensureOnline(
          context,
          ref,
          action: 'Le téléchargement du modèle',
        ) ||
        !mounted) {
      return;
    }
    setState(() => _downloadingFormat = format);
    try {
      final bytes = await ref.read(
        downloadProductImportTemplateProvider(format: format).future,
      );
      final dir = await getTemporaryDirectory();
      final filename = 'modele_import_produits.$format';
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(bytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              file.path,
              mimeType: format == 'csv'
                  ? 'text/csv'
                  : 'application/vnd.openxmlformats-officedocument'
                        '.spreadsheetml.sheet',
            ),
          ],
          subject: 'Modèle import produits',
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorToFrench(e))));
      }
    } finally {
      if (mounted) {
        setState(() => _downloadingFormat = null);
      }
    }
  }

  Future<void> _pickFile() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx'],
    );
    final path = picked?.path;
    if (path != null && mounted) {
      setState(() {
        _selectedFile = File(path);
        _result = null;
      });
    }
  }

  Future<void> _import() async {
    final file = _selectedFile;
    if (file == null) return;
    if (!await ensureOnline(context, ref, action: 'L’import de produits') ||
        !mounted) {
      return;
    }

    setState(() => _isImporting = true);
    try {
      final result = await ref.read(
        importProductsFromFileProvider(file).future,
      );
      if (mounted) {
        setState(() => _result = result);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(errorToFrench(e))));
      }
    } finally {
      if (mounted) {
        setState(() => _isImporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      appBar: const PageAppBar(title: 'Importer des produits'),
      body: ContentWidth(
        child: result == null ? _steps(context) : _ImportReport(result: result),
      ),
      bottomNavigationBar: BottomActionBar(
        child: ContentWidth.bottom(
          child: result == null
              ? PrimaryButton(
                  label: 'Importer les produits',
                  height: AppSpacing.buttonHeight,
                  isProminent: true,
                  isLoading: _isImporting,
                  onPressed: _selectedFile == null || _isImporting
                      ? null
                      : _import,
                )
              : _ReportActions(
                  canRetry: result.failedCount > 0,
                  onRetry: _pickFile,
                  onDone: () => Navigator.of(context).maybePop(),
                ),
        ),
      ),
    );
  }

  Widget _steps(BuildContext context) {
    final colors = AppColors.of(context);
    final file = _selectedFile;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      children: [
        Text(
          'Beaucoup de produits ? Ajoutez-les d’un coup depuis un tableau.',
          style: AppTypography.body.copyWith(color: colors.textSecondary),
        ),
        _Step(
          number: 1,
          title: 'Récupérez le modèle',
          message: 'Un fichier Excel prêt à remplir.',
          children: [
            SecondaryButton(
              label: 'Partager le modèle Excel',
              icon: AppIcons.export,
              isLoading: _downloadingFormat == 'xlsx',
              onPressed: _downloadingFormat != null
                  ? null
                  : () => _downloadTemplate('xlsx'),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _downloadingFormat != null
                    ? null
                    : () => _downloadTemplate('csv'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                child: const Text('ou au format CSV'),
              ),
            ),
          ],
        ),
        const _Step(
          number: 2,
          title: 'Remplissez une ligne par produit',
          message: 'Colonnes : nom, code-barres, prix unitaire, stock.',
        ),
        _Step(
          number: 3,
          title: 'Choisissez le fichier',
          message: file?.uri.pathSegments.last ?? 'Un fichier Excel ou CSV.',
          children: [
            SecondaryButton(
              label: file == null ? 'Choisir un fichier' : 'Changer de fichier',
              icon: AppIcons.fileText,
              onPressed: _isImporting ? null : _pickFile,
            ),
          ],
        ),
      ],
    );
  }
}

/// Étape numérotée : pastille, titre, explication et actions.
class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.message,
    this.children = const [],
  });

  final int number;
  final String title;
  final String message;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.actionSubtle,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              textScaler: TextScaler.noScaling,
              style: AppTypography.price.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: AppTypography.weight(
                    AppTypography.heading,
                    800,
                  ).copyWith(color: colors.textPrimary, height: 1.4),
                ),
                Text(
                  message,
                  style: AppTypography.metaRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                if (children.isNotEmpty) const SizedBox(height: 10),
                ...children,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// « Corriger et réimporter » et « Terminé », côte à côte si la place le
/// permet.
class _ReportActions extends StatelessWidget {
  const _ReportActions({
    required this.canRetry,
    required this.onRetry,
    required this.onDone,
  });

  final bool canRetry;
  final VoidCallback onRetry;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final done = PrimaryButton(label: 'Terminé', height: 58, onPressed: onDone);
    if (!canRetry) return done;
    final retry = SecondaryButton(
      label: 'Corriger et réimporter',
      height: 58,
      onPressed: onRetry,
    );
    if (context.hasLargeText || context.isSmallScreen) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [done, retry],
      );
    }
    return Row(
      spacing: 10,
      children: [
        Expanded(child: retry),
        SizedBox(width: 130, child: done),
      ],
    );
  }
}

/// Rapport d'import : ce qui est passé, puis les lignes à corriger.
class _ImportReport extends StatelessWidget {
  const _ImportReport({required this.result});

  final ProductImportResult result;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final failures = result.items
        .where((item) => item.status == ProductImportItemStatus.failed)
        .toList();
    final created = result.createdCount;
    final failed = result.failedCount;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.lg,
      ),
      children: [
        if (created > 0)
          NoticeBanner(
            tone: StatusTone.success,
            title: created == 1
                ? '1 produit importé'
                : '$created produits importés',
            message: created == 1
                ? 'Il est déjà dans Vendre et dans Stock.'
                : 'Ils sont déjà dans Vendre et dans Stock.',
          ),
        if (failed > 0) ...[
          const SizedBox(height: 14),
          NoticeBanner(
            tone: StatusTone.warning,
            title: failed == 1
                ? '1 ligne à corriger'
                : '$failed lignes à corriger',
            // Le serveur ne reconnaît un produit déjà importé qu'à son
            // code-barres : réimporter tout le fichier créerait des doublons.
            message:
                '${created == 0 ? '' : 'Le reste est bien enregistré. '}'
                'Ne gardez que ${failed == 1 ? 'cette ligne' : 'ces lignes'} '
                'dans votre fichier, corrigez-${failed == 1 ? 'la' : 'les'}, '
                'puis réimportez-le.',
          ),
        ],
        if (failures.isNotEmpty) ...[
          const SizedBox(height: 14),
          const SectionHeader('Lignes en erreur'),
          for (final item in failures)
            MergeSemantics(
              child: IconRow(
                leading: IconTile(
                  AppIcons.warning,
                  size: 44,
                  color: colors.warning,
                  background: colors.warningSubtle,
                ),
                title: 'Ligne ${item.index + 1}',
                subtitle: item.error ?? 'Erreur inconnue',
              ),
            ),
        ],
      ],
    );
  }
}

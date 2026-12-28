import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../icons/app_icons.dart';
import 'app_sheet.dart';
import 'icon_row.dart';
import 'icon_tile.dart';

/// Côté maximal envoyé au serveur : la photo est redimensionnée sur le
/// téléphone avant l'envoi (données mobiles), le serveur la ramène ensuite à
/// 512 px (ADR-0008).
const _maxUploadSide = 1024.0;

/// Propose « Prendre une photo » / « Choisir dans la galerie » (et « Retirer »
/// si [canRemove]). Retourne le fichier choisi, [ImageSourceChoice.remove],
/// ou null si l'utilisateur annule.
Future<Object?> showImageSourceSheet(
  BuildContext context, {
  required String title,
  bool canRemove = false,
}) async {
  final choice = await showAppSheet<Object>(
    context: context,
    builder: (context) => SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 26),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: AppSpacing.s20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md, right: 6),
              child: AppSheetHeader(
                title: title,
                onClose: () => Navigator.of(context).pop(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.s12,
                AppSpacing.md,
                0,
              ),
              child: Column(
                children: [
                  IconRow(
                    leading: const IconTile(AppIcons.camera),
                    title: 'Prendre une photo',
                    onTap: () => Navigator.of(context).pop(ImageSource.camera),
                  ),
                  IconRow(
                    leading: const IconTile(AppIcons.deviceMobile),
                    title: 'Choisir dans la galerie',
                    onTap: () => Navigator.of(context).pop(ImageSource.gallery),
                  ),
                  if (canRemove)
                    IconRow(
                      leading: IconTile(
                        AppIcons.trash,
                        color: AppColors.of(context).error,
                      ),
                      title: 'Retirer',
                      titleColor: AppColors.of(context).error,
                      onTap: () =>
                          Navigator.of(context).pop(ImageSourceChoice.remove),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (choice is! ImageSource) return choice;
  final picked = await ImagePicker().pickImage(
    source: choice,
    maxWidth: _maxUploadSide,
    maxHeight: _maxUploadSide,
    imageQuality: 85,
  );
  return picked == null ? null : File(picked.path);
}

/// Choix « Retirer l'image » de [showImageSourceSheet].
enum ImageSourceChoice {
  /// Retirer l'image actuelle.
  remove,
}

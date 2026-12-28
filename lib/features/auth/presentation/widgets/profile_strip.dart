import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../members/domain/entities/store_member.dart';
import '../providers/profile_providers.dart';
import 'pin_numpad.dart';

/// État d'un profil dans la rangée : ce qui s'affiche sous son nom.
enum ProfileAvailability {
  /// Code à saisir (rôle affiché).
  ready,

  /// Employé sans PIN : activation avec le code du propriétaire.
  toActivate,

  /// Indisponible sur ce téléphone hors ligne.
  needsNetwork,
}

/// Disponibilité de [choice] pour la rangée de profils.
ProfileAvailability profileAvailability(ProfileChoice choice) {
  if (!choice.available) return ProfileAvailability.needsNetwork;
  final member = choice.member;
  if (!member.pinSet && !member.isOwner) return ProfileAvailability.toActivate;
  return ProfileAvailability.ready;
}

/// Initiales d'un nom (« Koffi Yao » → « KY », « Koffi » → « KO »).
String profileInitials(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) return '?';
  if (words.length == 1) {
    return words.first.characters.take(2).toString().toUpperCase();
  }
  return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
}

/// Ligne sous le nom : rôle, « À activer » ou « En ligne requis ». Null
/// quand elle répéterait le nom (propriétaire nommé « Propriétaire »).
String? _statusLabel(ProfileChoice choice) {
  final label = switch (profileAvailability(choice)) {
    ProfileAvailability.ready => choice.member.role.label,
    ProfileAvailability.toActivate => 'À activer',
    ProfileAvailability.needsNetwork => 'En ligne requis',
  };
  final name = choice.member.displayName.trim().toLowerCase();
  return label.toLowerCase() == name ? null : label;
}

/// Annonce d'un profil : « Koffi, Caissier », ou le nom seul.
String _semanticLabel(ProfileChoice choice) => switch (_statusLabel(choice)) {
  final String status => '${choice.member.displayName}, $status',
  null => choice.member.displayName,
};

/// Avatar à initiales d'un profil. Choisi : cacao plein, entouré d'un
/// anneau et légèrement agrandi (160 ms). Les autres restent neutres.
class ProfileAvatar extends StatelessWidget {
  /// Crée l'avatar.
  const ProfileAvatar({
    required this.name,
    required this.size,
    this.selected = false,
    this.availability = ProfileAvailability.ready,
    this.ring = true,
    super.key,
  });

  /// Nom du membre (initiales).
  final String name;

  /// Diamètre en px.
  final double size;

  /// Profil choisi.
  final bool selected;

  /// Badge (horloge, nuage barré) et atténuation.
  final ProfileAvailability availability;

  /// Anneau autour de l'avatar choisi (rangée du téléphone).
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160);
    final offline = availability == ProfileAvailability.needsNetwork;
    final filled = selected && !offline;
    final badge = switch (availability) {
      ProfileAvailability.ready => null,
      ProfileAvailability.toActivate => (Icons.schedule, colors.warning),
      ProfileAvailability.needsNetwork => (
        Icons.cloud_off_outlined,
        colors.textSecondary,
      ),
    };
    return Opacity(
      opacity: offline ? 0.6 : 1,
      child: AnimatedScale(
        scale: selected ? 1.04 : 1,
        duration: duration,
        curve: Curves.easeOut,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: duration,
                curve: Curves.easeOut,
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: filled ? colors.action : colors.surfaceSunken,
                  // Anneau : un liseré couleur du fond, puis un trait cacao.
                  boxShadow: selected && ring
                      ? [
                          BoxShadow(
                            color: colors.selectedBorder,
                            spreadRadius: 5,
                          ),
                          BoxShadow(color: colors.canvas, spreadRadius: 3),
                        ]
                      : const [],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: Text(
                      profileInitials(name),
                      style:
                          (size >= 56
                                  ? AppTypography.heading
                                  : AppTypography.bodyStrong)
                              .copyWith(
                                color: filled
                                    ? colors.onAction
                                    : colors.textPrimary,
                              ),
                    ),
                  ),
                ),
              ),
              if (badge case (final icon, final color))
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.surface,
                    ),
                    child: Icon(icon, size: 14, color: color),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un profil, annoncé comme un bouton radio : « Koffi, Caissier ».
class _ProfileOption extends StatelessWidget {
  const _ProfileOption({
    required this.choice,
    required this.selected,
    required this.enabled,
    required this.onSelect,
    required this.child,
  });

  final ProfileChoice choice;
  final bool selected;
  final bool enabled;
  final ValueChanged<StoreMember> onSelect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final onTap = enabled
        ? () {
            if (selected) return;
            unawaited(HapticFeedback.selectionClick());
            onSelect(choice.member);
          }
        : null;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: enabled,
      label: _semanticLabel(choice),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: child,
      ),
    );
  }
}

/// Couleur de la ligne d'état sous le nom.
Color _statusColor(AppColors colors, ProfileChoice choice) =>
    profileAvailability(choice) == ProfileAvailability.toActivate
    ? colors.warning
    : colors.textSecondary;

/// Rangée de profils défilante, en haut de l'écran de connexion d'un
/// appareil partagé. Un profil indisponible reste sélectionnable : l'écran
/// explique alors pourquoi, sans clavier.
class ProfileStrip extends StatelessWidget {
  /// Crée la rangée.
  const ProfileStrip({
    required this.choices,
    required this.selectedId,
    required this.onSelect,
    this.enabled = true,
    super.key,
  });

  /// Profils actifs, dans l'ordre du miroir local.
  final List<ProfileChoice> choices;

  /// Profil choisi, ou null.
  final String? selectedId;

  /// Appelé au choix d'un autre profil.
  final ValueChanged<StoreMember> onSelect;

  /// False pendant une vérification.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final compact = isCompactPinScreen(context);
    final avatar = compact ? 48.0 : 56.0;
    final width = compact ? 68.0 : 76.0;
    // Largeur disponible, comme `AuthScaffold` (lecture limitée à 480, marge
    // la plus large) : pas de `LayoutBuilder`, la rangée est mesurée par
    // `FillOrScroll` (hauteur intrinsèque).
    final available =
        math.min(MediaQuery.sizeOf(context).width, 480) - 2 * AppSpacing.lg;
    // Peu de profils : rangée centrée, sans défilement. Sinon elle défile,
    // sans halo ni barre au bord.
    final fits = choices.length * width + 2 * AppSpacing.xs <= available;
    final row = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: fits ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (final choice in choices)
          _ProfileOption(
            choice: choice,
            selected: choice.member.id == selectedId,
            enabled: enabled,
            onSelect: onSelect,
            child: SizedBox(
              width: width,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Column(
                  children: [
                    ProfileAvatar(
                      name: choice.member.displayName,
                      size: avatar,
                      selected: choice.member.id == selectedId,
                      availability: profileAvailability(choice),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      choice.member.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          (choice.member.id == selectedId
                                  ? AppTypography.label
                                  : AppTypography.metaRegular)
                              .copyWith(color: colors.textPrimary),
                    ),
                    Text(
                      // Vide plutôt qu'absent : les noms restent alignés.
                      _statusLabel(choice) ?? '',
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(
                        color: _statusColor(colors, choice),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
    const padding = EdgeInsets.symmetric(
      horizontal: AppSpacing.xs,
      vertical: AppSpacing.sm,
    );
    return Semantics(
      label: 'Profils',
      container: true,
      explicitChildNodes: true,
      child: fits
          ? Padding(padding: padding, child: row)
          : ScrollConfiguration(
              behavior: ScrollConfiguration.of(
                context,
              ).copyWith(overscroll: false, scrollbars: false),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: padding,
                child: row,
              ),
            ),
    );
  }
}

/// Grille de cartes de profils (tablette, colonne de gauche).
class ProfileGrid extends StatelessWidget {
  /// Crée la grille.
  const ProfileGrid({
    required this.choices,
    required this.selectedId,
    required this.onSelect,
    this.enabled = true,
    super.key,
  });

  /// Profils actifs.
  final List<ProfileChoice> choices;

  /// Profil choisi, ou null.
  final String? selectedId;

  /// Appelé au choix d'un autre profil.
  final ValueChanged<StoreMember> onSelect;

  /// False pendant une vérification.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / 150).floor().clamp(2, 4);
        return Semantics(
          label: 'Profils',
          container: true,
          explicitChildNodes: true,
          child: GridView.count(
            crossAxisCount: columns,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            mainAxisExtent: 148,
            children: [
              for (final choice in choices)
                _ProfileOption(
                  choice: choice,
                  selected: choice.member.id == selectedId,
                  enabled: enabled,
                  onSelect: onSelect,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusSurface,
                      ),
                      border: Border.all(
                        color: choice.member.id == selectedId
                            ? colors.action
                            : colors.border,
                        width: choice.member.id == selectedId ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ProfileAvatar(
                          name: choice.member.displayName,
                          size: 60,
                          selected: choice.member.id == selectedId,
                          availability: profileAvailability(choice),
                          ring: false,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          choice.member.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyStrong.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        Text(
                          // Vide plutôt qu'absent : les noms restent alignés.
                          _statusLabel(choice) ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.metaRegular.copyWith(
                            color: _statusColor(colors, choice),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/config.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/widgets/index.dart';
import '../../../members/domain/entities/store_member.dart';
import '../../domain/usecases/pin_policy.dart';
import '../../providers/store_provider.dart';
import '../providers/auth_providers.dart';
import '../providers/profile_providers.dart';
import '../widgets/activation_panel.dart';
import '../widgets/auth_layout.dart';
import '../widgets/code_entry_panel.dart';
import '../widgets/pin_entry_panel.dart';
import '../widgets/pin_numpad.dart';
import '../widgets/profile_strip.dart';

/// Largeur à partir de laquelle profils et clavier passent côte à côte.
const double _wideLayoutWidth = 600;

/// Écran de connexion d'un opérateur : profil et code sur un seul écran.
///
/// Sert les trois états `AuthProfileSelection`, `AuthPinRequired` et
/// `AuthActivationRequired` : toucher un autre avatar change de profil
/// sans quitter l'écran (`Auth.selectProfile`), seule la zone du code se
/// met à jour. Une boutique sans employé n'a pas de rangée de profils.
/// Sur tablette (≥ 600 dp), grille de profils et clavier côte à côte.
class OperatorUnlockPage extends ConsumerStatefulWidget {
  /// Crée l'écran.
  const OperatorUnlockPage({super.key});

  @override
  ConsumerState<OperatorUnlockPage> createState() => _OperatorUnlockPageState();
}

class _OperatorUnlockPageState extends ConsumerState<OperatorUnlockPage> {
  /// Dernier état de connexion vu : par prudence, si une vérification ou un
  /// refus ne portait plus de valeur, l'écran garde le profil en cours.
  AuthStatus? _status;

  void _onSelect(StoreMember member) =>
      ref.read(authProvider.notifier).selectProfile(member);

  @override
  Widget build(BuildContext context) {
    final authValue = ref.watch(authProvider);
    if (authValue.value case final AuthStatus status
        when status is AuthProfileSelection ||
            status is AuthPinRequired ||
            status is AuthActivationRequired) {
      _status = status;
    }
    final status = _status;
    final showProfiles =
        ref.watch(hasSeveralProfilesProvider) || status is AuthProfileSelection;
    final choicesValue = showProfiles
        ? ref.watch(profileChoicesProvider)
        : const AsyncData(<ProfileChoice>[]);
    final choices = choicesValue.value ?? const <ProfileChoice>[];
    final selectedId = switch (status) {
      AuthPinRequired(:final member?) => member.id,
      // Ancien PIN : celui du propriétaire.
      AuthPinRequired() =>
        choices.where((c) => c.member.isOwner).firstOrNull?.member.id,
      AuthActivationRequired(:final member) => member.id,
      _ => null,
    };
    final selected = choices
        .where((c) => c.member.id == selectedId)
        .firstOrNull;
    final enabled = !authValue.isLoading;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = showProfiles && constraints.maxWidth >= _wideLayoutWidth;
        final panel = _panel(
          status,
          selected,
          canSwitchProfile: showProfiles,
          wide: wide,
        );
        final Widget profiles = switch (choicesValue) {
          AsyncError() => const _ProfilesError(),
          _ when wide => ProfileGrid(
            choices: choices,
            selectedId: selectedId,
            onSelect: _onSelect,
            enabled: enabled,
          ),
          _ => ProfileStrip(
            choices: choices,
            selectedId: selectedId,
            onSelect: _onSelect,
            enabled: enabled,
          ),
        };
        if (wide) {
          return _WideLayout(
            profiles: profiles,
            selected: selected,
            panel: panel,
          );
        }
        return AuthScaffold(
          scrollable: false,
          resizeToAvoidBottomInset: false,
          child: FillOrScroll(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.md),
                const _StoreHeader(),
                if (showProfiles) ...[
                  const SizedBox(height: AppSpacing.lg),
                  const _ScreenTitle(),
                  profiles,
                ],
                const Spacer(),
                const SizedBox(height: AppSpacing.sm),
                panel,
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Zone du code selon l'état et le profil choisi.
  Widget _panel(
    AuthStatus? status,
    ProfileChoice? selected, {
    required bool canSwitchProfile,
    required bool wide,
  }) {
    // Profil qui ne peut pas s'ouvrir sur ce téléphone hors ligne : on
    // explique pourquoi, sans clavier.
    if (selected != null && !selected.available) {
      return _UnavailablePanel(choice: selected, wide: wide);
    }
    return switch (status) {
      AuthPinRequired(:final member) => PinEntryPanel(
        key: ValueKey('pin-${member?.id}'),
        legacy: status.legacyPin,
        isEmployee: member != null && !member.isOwner,
        memberName: member?.displayName ?? selected?.member.displayName,
        canSwitchProfile: canSwitchProfile,
        wide: wide,
      ),
      AuthActivationRequired(:final member) => ActivationPanel(
        key: ValueKey('activation-${member.id}'),
        memberName: member.displayName,
        wide: wide,
      ),
      AuthProfileSelection() => _IdlePanel(
        title: 'Choisissez votre profil',
        subtitle: 'Touchez votre nom pour saisir votre code.',
        wide: wide,
      ),
      // Transitoire (la route n'est atteinte que dans les états ci-dessus) :
      // zone neutre, sans attente affichée.
      _ => _IdlePanel(title: unlockGreeting(DateTime.now()), wide: wide),
    };
  }
}

/// « Qui utilise la caisse ? »
class _ScreenTitle extends StatelessWidget {
  const _ScreenTitle();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        'Qui utilise la caisse ?',
        style: AppTypography.screenTitle.copyWith(
          color: AppColors.of(context).textPrimary,
        ),
      ),
    );
  }
}

/// Nom de la boutique et état du réseau.
class _StoreHeader extends ConsumerWidget {
  const _StoreHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final storeName =
        ref.watch(storeConfigProvider).whenOrNull(data: (s) => s?.name) ??
        'Ma boutique';
    final online = ref.watch(isOnlineProvider).value ?? true;
    final initial = storeName.trim().isEmpty
        ? 'M'
        : storeName.trim().characters.first.toUpperCase();
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.action,
              borderRadius: BorderRadius.circular(AppSpacing.xs + 2),
            ),
            child: Text(
              initial,
              style: AppTypography.caption.copyWith(color: colors.onAction),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            storeName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.meta.copyWith(color: colors.actionText),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        // Texte très agrandi : l'état se réduit, le nom garde une place.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: StatusIndicator(
              label: online ? 'En ligne' : 'Hors ligne',
              tone: online ? StatusTone.success : StatusTone.warning,
            ),
          ),
        ),
      ],
    );
  }
}

/// Lecture du miroir des membres impossible.
class _ProfilesError extends StatelessWidget {
  const _ProfilesError();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Text(
        'Les profils n’ont pas pu être lus.',
        style: AppTypography.body.copyWith(color: AppColors.of(context).error),
      ),
    );
  }
}

/// Zone du code sans saisie possible : clavier atténué.
class _IdlePanel extends StatelessWidget {
  const _IdlePanel({
    required this.title,
    required this.wide,
    this.subtitle,
    this.detail,
  });

  final String title;
  final String? subtitle;
  final String? detail;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return CodeEntryPanel(
      title: title,
      subtitle: subtitle,
      length: memberPinLength,
      filledCount: 0,
      messageDetail: detail,
      messageTone: PinTone.normal,
      onDigit: (_) {},
      onBackspace: () {},
      keypadEnabled: false,
      wide: wide,
    );
  }
}

/// Profil indisponible hors ligne : la raison, sans clavier actif.
class _UnavailablePanel extends StatelessWidget {
  const _UnavailablePanel({required this.choice, required this.wide});

  final ProfileChoice choice;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final member = choice.member;
    final name = member.displayName;
    if (!member.pinSet && !member.isOwner) {
      return _IdlePanel(
        title: 'Bienvenue, $name',
        subtitle: 'Connexion internet requise pour activer ce profil',
        detail: 'Reconnectez le téléphone pour saisir le code d’activation.',
        wide: wide,
      );
    }
    if (choice.offlineTooLong) {
      return _IdlePanel(
        title: 'Connexion internet requise pour ce profil',
        subtitle:
            'Ce téléphone n’a pas été connecté depuis plus de '
            '${AppConfig.maxOfflineDays} jours.',
        detail: 'Le propriétaire peut toujours ouvrir sa session.',
        wide: wide,
      );
    }
    return _IdlePanel(
      title: '$name doit se connecter une fois',
      subtitle: 'Connexion internet requise pour ce profil',
      detail: 'Ce code n’a pas encore été vérifié sur ce téléphone.',
      wide: wide,
    );
  }
}

/// Tablette : grille de profils à gauche, code et clavier à droite.
class _WideLayout extends StatelessWidget {
  const _WideLayout({
    required this.profiles,
    required this.panel,
    this.selected,
  });

  final Widget profiles;
  final Widget panel;
  final ProfileChoice? selected;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = this.selected;
    // Téléphone en paysage : panneau plus large (clavier à droite des
    // points), marges réduites, pas de grand avatar.
    final landscape = isLandscapePin(context, wide: true);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Comme `AuthScaffold` : barre d'état transparente, icônes au thème.
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(
                    landscape ? AppSpacing.lg : AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _StoreHeader(),
                      const SizedBox(height: AppSpacing.md),
                      const _ScreenTitle(),
                      const SizedBox(height: AppSpacing.lg),
                      profiles,
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(left: BorderSide(color: colors.border)),
                ),
                child: SizedBox(
                  width: landscape ? 520 : 440,
                  child: FillOrScroll(
                    child: Padding(
                      padding: landscape
                          ? const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.md,
                            )
                          : const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xxl,
                              vertical: AppSpacing.xl,
                            ),
                      child: Column(
                        children: [
                          const Spacer(),
                          if (selected != null && !landscape) ...[
                            ExcludeSemantics(
                              child: ProfileAvatar(
                                name: selected.member.displayName,
                                size: 72,
                                selected: true,
                                ring: false,
                                availability: profileAvailability(selected),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          panel,
                          const Spacer(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

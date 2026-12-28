import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/config.dart';
import '../../../../core/icons/app_icons.dart';
import '../../../../core/providers/connectivity_provider.dart';
import '../../../../core/widgets/index.dart';
import '../../providers/store_provider.dart';
import '../providers/auth_providers.dart';
import '../providers/profile_providers.dart';
import '../widgets/activation_panel.dart';
import '../widgets/auth_layout.dart';
import '../widgets/code_entry_panel.dart';
import '../widgets/pin_entry_panel.dart';
import '../widgets/profile_list.dart';

/// Connexion d'un opérateur, en deux écrans : le choix du profil, puis son
/// code.
///
/// L'état d'auth décide de l'écran : `AuthProfileSelection` → les profils,
/// `AuthPinRequired` → le PIN, `AuthActivationRequired` → l'activation. Au
/// démarrage et après un verrouillage, l'app est déjà sur le PIN du dernier
/// profil : ouvrir la caisse ne demande que le code. Le retour mène aux
/// profils, sauf dans une boutique sans employé.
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

  void _chooseProfile() => ref.read(authProvider.notifier).chooseProfile();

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
    if (status is AuthProfileSelection) return const _ProfilesView();

    final canSwitch = ref.watch(hasSeveralProfilesProvider);
    final choices = canSwitch
        ? ref.watch(profileChoicesProvider).value ?? const <ProfileChoice>[]
        : const <ProfileChoice>[];
    final selected = choices
        .where(
          (choice) => switch (status) {
            AuthPinRequired(:final member?) => choice.member.id == member.id,
            // Ancien PIN : celui du propriétaire.
            AuthPinRequired() => choice.member.isOwner,
            AuthActivationRequired(:final member) =>
              choice.member.id == member.id,
            _ => false,
          },
        )
        .firstOrNull;

    // L'activation gère elle-même ses étapes et son retour.
    if (status is AuthActivationRequired && (selected?.available ?? true)) {
      return ActivationPanel(
        key: ValueKey('activation-${status.member.id}'),
        memberName: status.member.displayName,
      );
    }
    return PopScope(
      // Retour du téléphone : vers les profils plutôt que quitter l'app.
      canPop: !canSwitch,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !authValue.isLoading) _chooseProfile();
      },
      child: switch (status) {
        _ when selected != null && !selected.available => _UnavailableView(
          choice: selected,
          onBack: _chooseProfile,
        ),
        AuthPinRequired(:final member) => PinEntryPanel(
          key: ValueKey('pin-${member?.id}'),
          legacy: status.legacyPin,
          isEmployee: member != null && !member.isOwner,
          memberName: member?.displayName ?? selected?.member.displayName,
          canSwitchProfile: canSwitch,
        ),
        // Transitoire (la route n'est atteinte que dans les états ci-dessus) :
        // écran neutre, sans attente affichée.
        _ => const AuthScaffold(child: SizedBox.shrink()),
      },
    );
  }
}

/// « Qui utilise la caisse ? »
class _ProfilesView extends ConsumerWidget {
  const _ProfilesView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choices = ref.watch(profileChoicesProvider);
    final wide = MediaQuery.sizeOf(context).width >= 600;
    return AuthScaffold(
      maxWidth: wide ? 860 : 480,
      centered: wide,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _StoreHeader(),
          SizedBox(height: wide ? AppSpacing.xl : 22),
          const AuthHeader(
            title: 'Qui utilise la caisse ?',
            subtitle: 'Touchez votre nom pour saisir votre code.',
          ),
          SizedBox(height: wide ? AppSpacing.xl : 22),
          if (choices.hasError)
            const NoticeBanner(
              message: 'Les profils n’ont pas pu être lus.',
              tone: StatusTone.error,
            )
          else
            ProfileList(
              choices: choices.value ?? const [],
              onSelect: ref.read(authProvider.notifier).selectProfile,
            ),
        ],
      ),
    );
  }
}

/// Icône de l'app, nom de la boutique et état du réseau.
class _StoreHeader extends ConsumerWidget {
  const _StoreHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final storeName =
        ref.watch(storeConfigProvider).whenOrNull(data: (s) => s?.name) ??
        'Ma boutique';
    final online = ref.watch(isOnlineProvider).value ?? true;
    return Row(
      children: [
        const AppLogo(size: 48),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                storeName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.navTitle.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              if (online)
                Text(
                  'En ligne',
                  style: AppTypography.metaRegular.copyWith(
                    color: colors.textSecondary,
                  ),
                )
              else
                const StatusIndicator(
                  label: 'Hors ligne',
                  tone: StatusTone.warning,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Profil indisponible hors ligne : la raison, et un clavier inactif.
class _UnavailableView extends StatelessWidget {
  const _UnavailableView({required this.choice, required this.onBack});

  final ProfileChoice choice;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final member = choice.member;
    final name = member.displayName;
    final (title, message) = !member.pinSet && !member.isOwner
        ? (
            'Connexion internet requise pour activer ce profil',
            'Reconnectez le téléphone pour saisir le code d’activation.',
          )
        : choice.offlineTooLong
        ? (
            'Connexion internet requise pour ce profil',
            'Ce téléphone n’a pas été connecté depuis plus de '
                '${AppConfig.maxOfflineDays} jours. Le propriétaire peut '
                'toujours ouvrir sa session.',
          )
        : (
            '$name doit se connecter une fois',
            'Ce code n’a pas encore été vérifié sur ce téléphone : une '
                'connexion internet est requise.',
          );
    return CodeEntryView(
      backLabel: changeProfileLabel,
      onBack: onBack,
      header: ProfileGreeting(name: name),
      notice: AuthBanner(
        title: title,
        message: message,
        tone: StatusTone.neutral,
        icon: AppIcons.cloudSlash,
      ),
      onDigit: (_) {},
      onBackspace: () {},
      keypadEnabled: false,
    );
  }
}

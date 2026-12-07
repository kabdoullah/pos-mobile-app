import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/index.dart';
import '../../../members/domain/entities/store_member.dart';
import '../providers/auth_providers.dart';
import '../providers/profile_providers.dart';
import '../widgets/auth_layout.dart';

/// Choix du profil sur un appareil partagé : les membres actifs du miroir
/// local. Hors ligne, un membre qui n'a jamais ouvert sa session ici
/// (ou dont le PIN a changé ailleurs) n'est pas disponible.
class ProfilePickerPage extends ConsumerWidget {
  /// Crée l'écran.
  const ProfilePickerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choices = ref.watch(profileChoicesProvider);
    final cs = Theme.of(context).colorScheme;
    return AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.xl),
          const AuthHeader(
            title: 'Qui utilise la caisse ?',
            subtitle: 'Choisissez votre profil, puis saisissez votre code.',
            centered: true,
          ),
          const SizedBox(height: AppSpacing.lg),
          switch (choices) {
            AsyncData(:final value) => FlatList(
              children: [
                for (final choice in value)
                  _ProfileTile(
                    member: choice.member,
                    available: choice.available,
                    onTap: () => ref
                        .read(authProvider.notifier)
                        .selectProfile(choice.member),
                  ),
              ],
            ),
            AsyncError() => Text(
              'Les profils n’ont pas pu être lus.',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(color: cs.error),
            ),
            _ => const Center(child: AppLoadingIndicator()),
          },
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.member,
    required this.available,
    required this.onTap,
  });

  final StoreMember member;
  final bool available;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final secondary = AppTypography.metaRegular.copyWith(
      color: cs.onSurfaceVariant,
    );
    final detail = !available
        ? 'Connexion internet requise pour ce profil'
        : member.pinSet || member.isOwner
        ? member.role.label
        : '${member.role.label} · à activer avec le code du propriétaire';
    // Une seule annonce par profil : « Koffi, Caissier, bouton ».
    return MergeSemantics(
      child: Semantics(
        button: true,
        enabled: available,
        child: InkWell(
          onTap: available ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                // Initiales décoratives : le nom est lu juste après.
                ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 20,
                    backgroundColor: cs.surfaceContainerHighest,
                    child: Text(
                      _initials(member.displayName),
                      style: AppTypography.bodyStrong.copyWith(
                        color: available ? cs.onSurface : cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.displayName,
                        style: AppTypography.bodyStrong.copyWith(
                          color: available ? cs.onSurface : cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(detail, style: secondary),
                    ],
                  ),
                ),
                if (available)
                  Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    return words
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first.toUpperCase())
        .join();
  }
}

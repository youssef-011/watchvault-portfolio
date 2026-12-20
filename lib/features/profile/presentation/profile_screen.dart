import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/models/media_type.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../../core/widgets/load_state_view.dart';
import '../../auth/application/auth_scope.dart';
import '../../library/application/library_scope.dart';
import '../../library/domain/watch_status.dart';
import 'profile_account_actions.dart';
import 'profile_photo.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = LibraryScope.of(context);
    final auth = AuthScope.maybeOf(context);
    final account = auth?.account;
    final name = account?.displayName?.trim();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final averageRating = controller.averageRating;
          final theme = Theme.of(context);
          return RefreshIndicator(
            onRefresh: controller.load,
            child: UtilityPage(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ProfilePhoto(
                      uid:
                          auth?.sessionFailed == false &&
                              auth?.restoring == false
                          ? account?.uid
                          : null,
                      enabled:
                          !kIsWeb &&
                          defaultTargetPlatform == TargetPlatform.android,
                      fallback: CircleAvatar(
                        radius: 26,
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        foregroundColor: theme.colorScheme.onSecondaryContainer,
                        child: name != null && name.isNotEmpty
                            ? ExcludeSemantics(
                                child: Text(
                                  String.fromCharCode(name.runes.first)
                                      .toUpperCase(),
                                ),
                              )
                            : const Icon(Icons.person_outline_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    auth?.restoring == true
                        ? 'Profile'
                        : account == null
                        ? 'Guest profile'
                        : (name == null || name.isEmpty
                              ? 'WatchVault account'
                              : name),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    auth?.restoring == true
                        ? 'Restoring your session…'
                        : account?.email ?? 'Browse and keep a library for this session. Sign in to use your saved account library.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (account != null)
                    OutlinedButton(
                      onPressed: auth!.busy || auth.sessionFailed
                          ? null
                          : () => Navigator.pushNamed(
                              context,
                              AppRoutes.editProfile,
                              arguments: account,
                            ),
                      child: const Text('Edit display name'),
                    ),
                  const ProfileAccountActions(),
                  const SizedBox(height: AppSpacing.xl),
                  const Divider(),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Library statistics',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LoadStateView(
                    key: ObjectKey(controller),
                    compact: true,
                    status: controller.loadState,
                    errorMessage: controller.errorMessage,
                    onRetry: controller.canRetry
                        ? () => unawaited(controller.load())
                        : null,
                    childBuilder: (context) => Column(
                      children: [
                        if (controller.items.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(bottom: AppSpacing.md),
                            child: Text('Your library is empty.'),
                          ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: Row(
                            children: [
                              for (final type in MediaType.values)
                                Expanded(
                                  child: _StatItem(
                                    count: controller.items
                                        .where(
                                          (item) => item.media.type == type,
                                        )
                                        .length,
                                    label: type == MediaType.movie
                                        ? 'Movies'
                                        : 'TV series',
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (controller.items.isNotEmpty || account != null)
                          const Divider(height: AppSpacing.md),
                        if (controller.errorMessage case final message?)
                          Text(message, semanticsLabel: message),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.lg,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _StatItem(
                                  count: controller.countFor(
                                    WatchStatus.wantToWatch,
                                  ),
                                  label: 'Want to Watch',
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 48,
                                color: theme.colorScheme.outlineVariant,
                              ),
                              Expanded(
                                child: _StatItem(
                                  count: controller.countFor(
                                    WatchStatus.watching,
                                  ),
                                  label: 'Watching',
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 48,
                                color: theme.colorScheme.outlineVariant,
                              ),
                              Expanded(
                                child: _StatItem(
                                  count: controller.countFor(
                                    WatchStatus.watched,
                                  ),
                                  label: 'Watched',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.sm,
                          children: [
                            Text(
                              'Average rating',
                              style: theme.textTheme.titleMedium,
                            ),
                            if (averageRating != null)
                              Icon(
                                Icons.star_rounded,
                                color: theme.colorScheme.tertiary,
                              ),
                            Text(
                              averageRating?.toStringAsFixed(1) ?? '—',
                              style: theme.textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.about),
                    child: const Text('About'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.count, required this.label});

  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      key: ValueKey(label),
      children: [
        Text(
          '$count',
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.primary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          label,
          maxLines: 2,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../models/load_status.dart';
import '../theme/app_spacing.dart';
import 'archive_layout.dart';
import 'empty_state.dart';

class LoadStateView extends StatelessWidget {
  const LoadStateView({
    super.key,
    required this.status,
    required this.errorMessage,
    required this.onRetry,
    required this.childBuilder,
    this.compact = false,
    this.loadingLabel = 'Loading library',
    this.loadingPlaceholder,
  });

  final LoadStatus status;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final WidgetBuilder childBuilder;
  final bool compact;
  final String loadingLabel;
  final Widget? loadingPlaceholder;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: ArchiveLayout.transition(context),
    child: switch (status) {
      LoadStatus.loading => Center(
        key: const ValueKey(LoadStatus.loading),
        child: loadingPlaceholder == null
            ? Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Semantics(
                  liveRegion: true,
                  child: MediaQuery.disableAnimationsOf(context)
                      ? Text(loadingLabel)
                      : CircularProgressIndicator(semanticsLabel: loadingLabel),
                ),
              )
            : Semantics(
                label: loadingLabel,
                liveRegion: true,
                child: ExcludeSemantics(child: loadingPlaceholder!),
              ),
      ),
      LoadStatus.error =>
        compact
            ? Padding(
                key: const ValueKey(LoadStatus.error),
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        errorMessage ?? 'Please try again.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                    if (onRetry != null)
                      OutlinedButton(
                        onPressed: onRetry,
                        child: const Text('Retry'),
                      ),
                  ],
                ),
              )
            : EmptyState(
                key: const ValueKey(LoadStatus.error),
                icon: Icons.error_outline,
                title: 'Something went wrong',
                subtitle: errorMessage ?? 'Please try again.',
                action: onRetry == null
                    ? null
                    : FilledButton(
                        onPressed: onRetry,
                        child: const Text('Retry'),
                      ),
              ),
      LoadStatus.ready => KeyedSubtree(
        key: const ValueKey(LoadStatus.ready),
        child: childBuilder(context),
      ),
    },
  );
}

import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'archive_wordmark.dart';

class WatchVaultStartup extends StatefulWidget {
  const WatchVaultStartup({
    super.key,
    required this.initialize,
    required this.ready,
  });

  final Future<void> Function() initialize;
  final Widget ready;

  @override
  State<WatchVaultStartup> createState() => _WatchVaultStartupState();
}

class _WatchVaultStartupState extends State<WatchVaultStartup> {
  late Future<void> _attempt = Future.sync(widget.initialize);

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _attempt,
    builder: (context, result) {
      final complete = result.connectionState == ConnectionState.done;
      if (complete && !result.hasError) return widget.ready;
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: Scaffold(
          appBar: AppBar(title: const ArchiveWordmark()),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: complete
                  ? Builder(
                      builder: (context) => Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.refresh,
                            size: 40,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'WatchVault couldn’t start',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          const Text(
                            'Try starting WatchVault again.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          FilledButton(
                            onPressed: () => setState(() {
                              _attempt = Future.sync(widget.initialize);
                            }),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : const CircularProgressIndicator(
                      semanticsLabel: 'Starting WatchVault',
                    ),
            ),
          ),
        ),
      );
    },
  );
}

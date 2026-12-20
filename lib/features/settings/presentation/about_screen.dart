import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/archive_layout.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  // Flutter supplies the version from pubspec.yaml at build time.
  static const version = String.fromEnvironment(
    'FLUTTER_BUILD_NAME',
    defaultValue: '2.0.0',
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('About WatchVault')),
    body: UtilityPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('WatchVault', style: Theme.of(context).textTheme.headlineMedium),
          const Text('Version $version'),
          const SizedBox(height: AppSpacing.lg),
          const Text(
            'Discover movies and TV series, track what you watch, and rate finished titles.',
          ),
          const SizedBox(height: AppSpacing.lg),
          const Text('Developed by Youssef Zenhom for Mobile App Programming.'),
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          const Text('TMDB attribution'),
          const Text(
            'This product uses the TMDB API but is not endorsed or certified by TMDB.',
          ),
        ],
      ),
    ),
  );
}

import 'package:flutter/material.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/archive_layout.dart';
import '../application/appearance_controller.dart';
import '../domain/appearance_repository.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppearanceController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) => UtilityPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Appearance',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const Text('Applies to WatchVault on this device.'),
            const SizedBox(height: AppSpacing.sm),
            if (controller.busy)
              const LinearProgressIndicator(
                semanticsLabel: 'Saving or loading appearance',
              ),
            RadioGroup<Appearance>(
              groupValue: controller.appearance,
              onChanged: (appearance) {
                if (appearance != null) controller.select(appearance);
              },
              child: Column(
                children: [
                  for (final appearance in Appearance.values)
                    RadioListTile<Appearance>(
                      title: Text(switch (appearance) {
                        Appearance.system => 'System',
                        Appearance.dark => 'Dark',
                        Appearance.light => 'Light',
                      }),
                      secondary: Icon(switch (appearance) {
                        Appearance.system => Icons.brightness_auto_outlined,
                        Appearance.dark => Icons.dark_mode_outlined,
                        Appearance.light => Icons.light_mode_outlined,
                      }),
                      value: appearance,
                      enabled: !controller.busy,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (controller.message case final message?)
              Semantics(liveRegion: true, child: Text(message)),
            const Divider(),
            ListTile(
              title: const Text('About WatchVault'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pushNamed(context, AppRoutes.about),
            ),
          ],
        ),
      ),
    ),
  );
}

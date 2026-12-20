import 'package:flutter/material.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/application/auth_scope.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_message.dart';

class ProfileAccountActions extends StatelessWidget {
  const ProfileAccountActions({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    if (auth == null) return const SizedBox.shrink();
    if (auth.restoring) {
      return const LinearProgressIndicator(semanticsLabel: 'Restoring session');
    }
    final account = auth.account;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (auth.sessionFailed)
          const Text(
            'Could not check your session. You can still use WatchVault.',
          ),
        if (account == null) ...[
          FilledButton(
            onPressed: auth.busy
                ? null
                : () => Navigator.pushNamed(context, AppRoutes.signIn),
            child: const Text('Sign in'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: auth.busy
                ? null
                : () => Navigator.pushNamed(context, AppRoutes.register),
            child: const Text('Create account'),
          ),
          TextButton(
            onPressed: auth.busy
                ? null
                : () => Navigator.pushNamed(context, AppRoutes.resetPassword),
            child: const Text('Forgot password?'),
          ),
        ] else ...[
          if (auth.busy)
            const LinearProgressIndicator(semanticsLabel: 'Updating account'),
          OutlinedButton(
            onPressed: auth.busy
                ? null
                : () async {
                    try {
                      await auth.signOut();
                    } on AuthException catch (error) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(authMessage(error.failure))),
                      );
                    }
                  },
            child: const Text('Sign out'),
          ),
        ],
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/archive_animated_size.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../../core/widgets/archive_wordmark.dart';
import '../application/auth_controller.dart';
import '../application/auth_scope.dart';
import '../domain/auth_repository.dart';
import 'auth_message.dart';

enum AuthMode {
  signIn('Sign in'),
  register('Create account'),
  reset('Reset password');

  const AuthMode(this.label);
  final String label;
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.mode});

  final AuthMode mode;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _resetRequested = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthController auth) async {
    if (auth.busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    try {
      await switch (widget.mode) {
        AuthMode.signIn => auth.signIn(_email.text, _password.text),
        AuthMode.register => auth.register(_email.text, _password.text),
        AuthMode.reset => auth.resetPassword(_email.text),
      };
      if (!mounted) return;
      if (widget.mode == AuthMode.reset) {
        setState(() => _resetRequested = true);
      } else {
        Navigator.of(context).pop();
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = authMessage(error.failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    final title = widget.mode.label;
    final reset = widget.mode == AuthMode.reset;
    final busy = auth?.busy ?? false;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(),
        body: ArchiveAnimatedSize(
          child: UtilityPage(
            child: AutofillGroup(
              onDisposeAction: AutofillContextAction.cancel,
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ArchiveWordmark(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: SizedBox(
                        width: 74,
                        child: Divider(
                          thickness: 2,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (!_resetRequested) ...[
                      Text(switch (widget.mode) {
                        AuthMode.signIn => 'Open your saved watch library.',
                        AuthMode.register =>
                          'Keep your library across sessions.',
                        AuthMode.reset =>
                          'Enter the email address for your account.',
                      }),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    if (_resetRequested) ...[
                      Semantics(
                        liveRegion: true,
                        child: const Text(
                          'If an account exists for that email, a reset link will be sent. Check your inbox and spam folder.',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Back to Profile'),
                      ),
                    ] else if (auth == null) ...[
                      const Text('Account access is unavailable right now.'),
                    ] else ...[
                      TextFormField(
                        key: const ValueKey('auth-email'),
                        controller: _email,
                        enabled: !busy,
                        autofillHints: const [AutofillHints.email],
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: reset
                            ? TextInputAction.done
                            : TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'Email'),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(email)
                              ? null
                              : 'Enter a valid email address.';
                        },
                        onFieldSubmitted: reset ? (_) => _submit(auth) : null,
                      ),
                      if (!reset) ...[
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          key: const ValueKey('auth-password'),
                          controller: _password,
                          enabled: !busy,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          autocorrect: false,
                          enableSuggestions: false,
                          autofillHints: [
                            widget.mode == AuthMode.register
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Password',
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Enter your password.';
                            }
                            if (widget.mode == AuthMode.register &&
                                value.length < 6) {
                              return 'Use at least 6 characters.';
                            }
                            return null;
                          },
                          onFieldSubmitted: (_) => _submit(auth),
                        ),
                      ],
                      if (_error case final message?) ...[
                        const SizedBox(height: AppSpacing.md),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            message,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      if (busy)
                        const LinearProgressIndicator(
                          semanticsLabel: 'Working',
                        ),
                      FilledButton(
                        onPressed: busy ? null : () => _submit(auth),
                        child: Text(reset ? 'Send reset link' : title),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

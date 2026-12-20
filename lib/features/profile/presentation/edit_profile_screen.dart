import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/archive_layout.dart';
import '../../auth/application/auth_scope.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_message.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.account});

  final AuthAccount account;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.account.displayName);
  String? _message;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final auth = AuthScope.maybeOf(context);
    if (auth == null || auth.account?.uid != widget.account.uid) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await auth.updateDisplayName(widget.account.uid, _name.text);
      if (mounted && auth.account?.uid == widget.account.uid) {
        Navigator.of(context).pop();
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _message = authMessage(error.failure));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.maybeOf(context);
    final isCurrent =
        auth != null &&
        auth.account?.uid == widget.account.uid &&
        !auth.sessionFailed;
    return PopScope(
      canPop: !_saving || !isCurrent,
      child: Scaffold(
        appBar: AppBar(title: const Text('Edit display name')),
        body: UtilityPage(
          child: !isCurrent
              ? const Text('This account is no longer active.')
              : Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('This name is shown on your profile.'),
                      const SizedBox(height: AppSpacing.lg),
                      TextFormField(
                        controller: _name,
                        enabled: !_saving,
                        maxLength: 80,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Display name',
                        ),
                        validator: (value) => (value?.trim().isEmpty ?? true)
                            ? 'Enter a display name.'
                            : null,
                        onFieldSubmitted: (_) => _save(),
                      ),
                      if (_message case final message?)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            message,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.md),
                      if (_saving)
                        const LinearProgressIndicator(
                          semanticsLabel: 'Saving display name',
                        ),
                      FilledButton(
                        onPressed: auth.busy ? null : _save,
                        child: const Text('Save name'),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../auth_service.dart';
import 'account_type_selection_page.dart';
import 'manage_child_accounts_page.dart';

class AccountSettingsPage extends StatefulWidget {
  const AccountSettingsPage({
    super.key,
    required this.name,
    this.showChildAccounts = false,
  });

  final String name;
  final bool showChildAccounts;

  @override
  State<AccountSettingsPage> createState() => _AccountSettingsPageState();
}

class _AccountSettingsPageState extends State<AccountSettingsPage> {
  final _nameFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.name;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  String? _validatePassword(String? value) {
    final requiredError = _validateRequired(value, 'Password');
    if (requiredError != null) return requiredError;
    if (value!.length < 8) return 'Use at least 8 characters';
    if (!value.contains(RegExp(r'[A-Z]'))) {
      return 'Include at least one uppercase letter';
    }
    if (!value.contains(RegExp(r'[0-9]'))) {
      return 'Include at least one number';
    }
    return null;
  }

  String _capitalizeFirstLetter(String value) {
    final trimmed = value.trim();
    return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
  }

  Future<void> _saveName() async {
    if (!_nameFormKey.currentState!.validate()) return;

    final name = _capitalizeFirstLetter(_nameController.text);
    setState(() => _isBusy = true);
    try {
      await AuthService().updateName(name: name);
      if (!mounted) return;
      Navigator.of(context).pop(name);
    } on FirebaseAuthException catch (error) {
      _showError('Could not update your name', error);
    } catch (error) {
      _showError('Could not update your name', error);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _selectPalette(AppPalette? palette) async {
    if (palette == null) return;
    try {
      await AppThemeSettings.select(palette);
    } catch (error) {
      _showError('Could not save the app theme', error);
    }
  }

  void _manageChildAccounts() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ManageChildAccountsPage()),
    );
  }

  Future<List<String>?> _requestPasswordChange() {
    return showDialog<List<String>>(
      context: context,
      builder: (_) => _PasswordChangeDialog(
        currentPasswordValidator: (value) =>
            _validateRequired(value, 'Current password'),
        newPasswordValidator: _validatePassword,
      ),
    );
  }

  Future<String?> _requestCurrentPassword() {
    return showDialog<String>(
      context: context,
      builder: (_) => const _CurrentPasswordDialog(),
    );
  }

  Future<void> _changePassword() async {
    if (_isBusy) return;
    final values = await _requestPasswordChange();
    if (values == null) return;

    setState(() => _isBusy = true);
    try {
      await AuthService().changePassword(
        currentPassword: values[0],
        newPassword: values[1],
      );
      if (!mounted) return;
      _showMessage('Password updated.');
    } on FirebaseAuthException catch (error) {
      _showError('Could not update your password', error);
    } catch (error) {
      _showError('Could not update your password', error);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _deleteAccount() async {
    if (_isBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently deletes your account, profile, and child profiles. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final password = await _requestCurrentPassword();
    if (password == null) return;

    setState(() => _isBusy = true);
    try {
      await AuthService().deleteAccount(currentPassword: password);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const AccountTypeSelectionPage(accountDeleted: true),
        ),
        (_) => false,
      );
    } on FirebaseAuthException catch (error) {
      _showError('Could not delete your account', error);
    } catch (error) {
      _showError('Could not delete your account', error);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showError(String action, Object error) {
    final message = error is FirebaseAuthException
        ? switch (error.code) {
            'wrong-password' ||
            'invalid-credential' => 'Current password is incorrect.',
            'weak-password' => 'Choose a stronger password.',
            'requires-recent-login' =>
              'Please sign in again before trying this action.',
            'network-request-failed' =>
              'Check your internet connection and try again.',
            _ => error.message ?? error.code,
          }
        : '$action: $error';
    _showMessage(message);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF2F7F6),
        title: const Text('Account settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Profile',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Form(
              key: _nameFormKey,
              child: TextFormField(
                controller: _nameController,
                enabled: !_isBusy,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  prefixIcon: Icon(Icons.badge_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => _validateRequired(value, 'Name'),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _isBusy ? null : _saveName,
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save name'),
            ),
            const SizedBox(height: 24),
            const Text(
              'Appearance',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<AppPalette>(
              valueListenable: AppThemeSettings.selectedPalette,
              builder: (context, selectedPalette, _) => InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Color theme',
                  border: OutlineInputBorder(),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<AppPalette>(
                    value: selectedPalette,
                    isExpanded: true,
                    items: AppPalette.values.map((palette) {
                      return DropdownMenuItem<AppPalette>(
                        value: palette,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 10,
                              backgroundColor: palette.seedColor,
                            ),
                            const SizedBox(width: 12),
                            Text(palette.label),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: _isBusy ? null : _selectPalette,
                  ),
                ),
              ),
            ),
            if (widget.showChildAccounts) ...[
              const Divider(height: 40),
              const Text(
                'Child accounts',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.child_care_outlined),
                title: const Text('Manage accounts'),
                subtitle: const Text('View, edit, or remove child accounts.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _manageChildAccounts,
              ),
              const Divider(height: 40),
            ],
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.lock_outline),
              title: const Text('Change password'),
              subtitle: const Text('You will need your current password.'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _isBusy ? null : _changePassword,
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _isBusy ? null : _deleteAccount,
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete account'),
            ),
            if (_isBusy) ...[
              const SizedBox(height: 20),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }
}

class _CurrentPasswordDialog extends StatefulWidget {
  const _CurrentPasswordDialog();

  @override
  State<_CurrentPasswordDialog> createState() => _CurrentPasswordDialogState();
}

class _CurrentPasswordDialogState extends State<_CurrentPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Confirm your password'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Current password'),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Password is required'
              : null,
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Continue')),
      ],
    );
  }
}

class _PasswordChangeDialog extends StatefulWidget {
  const _PasswordChangeDialog({
    required this.currentPasswordValidator,
    required this.newPasswordValidator,
  });

  final FormFieldValidator<String> currentPasswordValidator;
  final FormFieldValidator<String> newPasswordValidator;

  @override
  State<_PasswordChangeDialog> createState() => _PasswordChangeDialogState();
}

class _PasswordChangeDialogState extends State<_PasswordChangeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscureNewPassword = true;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context)
        .pop([_currentPasswordController.text, _newPasswordController.text]);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Change password'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _currentPasswordController,
              obscureText: true,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Current password'),
              validator: widget.currentPasswordValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _newPasswordController,
              obscureText: _obscureNewPassword,
              decoration: InputDecoration(
                labelText: 'New password',
                suffixIcon: IconButton(
                  tooltip: _obscureNewPassword
                      ? 'Show password'
                      : 'Hide password',
                  onPressed: () => setState(
                    () => _obscureNewPassword = !_obscureNewPassword,
                  ),
                  icon: Icon(
                    _obscureNewPassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                ),
              ),
              validator: widget.newPasswordValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm new password',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Confirm password is required';
                }
                if (value != _newPasswordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Update password')),
      ],
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../auth_service.dart';

class ManageChildAccountsPage extends StatefulWidget {
  const ManageChildAccountsPage({super.key});

  @override
  State<ManageChildAccountsPage> createState() =>
      _ManageChildAccountsPageState();
}

class _ManageChildAccountsPageState extends State<ManageChildAccountsPage> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _childAccounts;
  String? _busyChildUid;

  @override
  void initState() {
    super.initState();
    _childAccounts = AuthService().watchChildAccounts();
  }

  Future<void> _editName(String childUid, String currentName) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _EditChildNameDialog(initialName: currentName),
    );
    if (!mounted || newName == null) return;

    await _runChildAction(
      childUid,
      () => AuthService().renameChildAccount(childUid: childUid, name: newName),
      successMessage: 'Child name updated.',
      failureMessage: 'Could not update child name',
    );
  }

  Future<void> _deleteAccount(String childUid, String childName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove child account?'),
        content: Text(
          'Remove $childName from this app? Their Firebase sign-in account '
          'cannot be deleted on the Spark plan, and the username will remain '
          'reserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    await _runChildAction(
      childUid,
      () => AuthService().deleteChildAccount(childUid: childUid),
      successMessage: 'Account successfully deleted from the app.',
      failureMessage: 'Could not remove child app access',
    );
  }

  Future<void> _runChildAction(
    String childUid,
    Future<void> Function() action, {
    required String successMessage,
    required String failureMessage,
  }) async {
    setState(() => _busyChildUid = childUid);
    try {
      await action();
      if (!mounted) return;
      _showMessage(successMessage, backgroundColor: Colors.green.shade700);
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        '$failureMessage: $error',
        backgroundColor: Theme.of(context).colorScheme.error,
      );
    } finally {
      if (mounted) setState(() => _busyChildUid = null);
    }
  }

  void _showMessage(String message, {required Color backgroundColor}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: backgroundColor,
          content: Text(message, style: const TextStyle(color: Colors.white)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage child accounts')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _childAccounts,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Could not load child accounts: ${snapshot.error}'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final children = [...snapshot.data!.docs]
            ..sort((first, second) {
              final firstName = first.data()['name'];
              final secondName = second.data()['name'];
              final firstText = firstName is String ? firstName : '';
              final secondText = secondName is String ? secondName : '';
              return firstText.toLowerCase().compareTo(
                secondText.toLowerCase(),
              );
            });

          if (children.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('No child accounts have been added yet.'),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: children.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final child = children[index];
              final data = child.data();
              final rawName = data['name'];
              final childName = rawName is String && rawName.trim().isNotEmpty
                  ? rawName.trim()
                  : 'Name missing';
              final rawUsername = data['username'];
              final username =
                  rawUsername is String && rawUsername.trim().isNotEmpty
                  ? '@${rawUsername.trim()}'
                  : 'Username unavailable';
              final isBusy = _busyChildUid == child.id;

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.child_care)),
                  title: Text(childName),
                  subtitle: Text(username),
                  trailing: isBusy
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Wrap(
                          spacing: 0,
                          children: [
                            IconButton(
                              tooltip: 'Edit name',
                              onPressed: () => _editName(
                                child.id,
                                rawName is String ? rawName : '',
                              ),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Remove account access',
                              onPressed: () =>
                                  _deleteAccount(child.id, childName),
                              color: Theme.of(context).colorScheme.error,
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _EditChildNameDialog extends StatefulWidget {
  const _EditChildNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditChildNameDialog> createState() => _EditChildNameDialogState();
}

class _EditChildNameDialogState extends State<_EditChildNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_nameController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit child name'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 100,
          decoration: const InputDecoration(labelText: 'Name'),
          validator: (value) =>
              value == null || value.trim().isEmpty ? 'Name is required' : null,
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

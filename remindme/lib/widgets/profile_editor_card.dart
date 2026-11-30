import 'dart:async';

import 'package:flutter/material.dart';

import '../auth_service.dart';
import '../screens/profile_avatar_picker_page.dart';

class ProfileEditorCard extends StatefulWidget {
  const ProfileEditorCard({
    super.key,
    required this.initialName,
    required this.onNameChanged,
    this.demoMode = false,
    this.footer,
  });

  final String initialName;
  final ValueChanged<String> onNameChanged;
  final bool demoMode;
  final Widget? footer;

  @override
  State<ProfileEditorCard> createState() => _ProfileEditorCardState();
}

class _ProfileEditorCardState extends State<ProfileEditorCard> {
  late String _name;
  String _avatarId = 'person';
  String _backgroundId = 'lavender';
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _name = widget.initialName;
    if (!widget.demoMode) unawaited(_loadProfile());
  }

  @override
  void didUpdateWidget(covariant ProfileEditorCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialName != oldWidget.initialName &&
        _name == oldWidget.initialName) {
      _name = widget.initialName;
    }
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await AuthService().getCurrentProfileData();
      if (!mounted || profile == null) return;

      final avatarId = profile['avatarId'];
      final backgroundId = profile['avatarBackground'];
      final name = profile['name'];
      final profileName = name is String && name.trim().isNotEmpty
          ? name.trim()
          : _name;
      setState(() {
        _name = profileName;
        _avatarId = _findAvatar(avatarId is String ? avatarId : null).id;
        _backgroundId = _findBackground(
          backgroundId is String ? backgroundId : null,
        ).id;
      });
      widget.onNameChanged(profileName);
    } catch (error) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _showMessage('Could not load your profile picture: $error');
        }
      });
    }
  }

  Future<void> _editName() async {
    if (_isBusy) return;
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _EditProfileNameDialog(initialName: _name),
    );
    if (!mounted || newName == null) return;

    setState(() => _isBusy = true);
    try {
      if (!widget.demoMode) {
        await AuthService().updateCurrentProfileName(name: newName);
      }
      if (!mounted) return;
      setState(() => _name = newName);
      widget.onNameChanged(newName);
      _showMessage('Name updated.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not update your name: $error');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _editPicture() async {
    if (_isBusy) return;
    final selection = await Navigator.of(context).push<ProfileAvatarSelection>(
      MaterialPageRoute<ProfileAvatarSelection>(
        builder: (_) => ProfileAvatarPickerPage(
          initialAvatarId: _avatarId,
          initialBackgroundId: _backgroundId,
          demoMode: widget.demoMode,
        ),
      ),
    );
    if (!mounted || selection == null) return;
    setState(() {
      _avatarId = selection.avatarId;
      _backgroundId = selection.backgroundId;
    });
    _showMessage('Avatar updated.');
  }

  ProfileAvatarOption _findAvatar(String? id) {
    return profileAvatarOptions.firstWhere(
      (avatar) => avatar.id == id,
      orElse: () => profileAvatarOptions.first,
    );
  }

  ProfileAvatarBackground _findBackground(String? id) {
    return profileAvatarBackgrounds.firstWhere(
      (background) => background.id == id,
      orElse: () => profileAvatarBackgrounds.first,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final avatar = _findAvatar(_avatarId);
    final background = _findBackground(_backgroundId);
    final primary = Theme.of(context).colorScheme.primary;
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: background.color,
                  child: Icon(avatar.icon, size: 40, color: Colors.black87),
                ),
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: Material(
                    color: primary,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Edit profile picture',
                      onPressed: _isBusy ? null : _editPicture,
                      color: Colors.white,
                      iconSize: 18,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    _name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit name',
                  onPressed: _isBusy ? null : _editName,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            if (widget.footer != null) ...[
              const SizedBox(height: 12),
              widget.footer!,
            ],
            if (_isBusy) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }
}

class _EditProfileNameDialog extends StatefulWidget {
  const _EditProfileNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditProfileNameDialog> createState() => _EditProfileNameDialogState();
}

class _EditProfileNameDialogState extends State<_EditProfileNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit name'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          maxLength: 100,
          textCapitalization: TextCapitalization.words,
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

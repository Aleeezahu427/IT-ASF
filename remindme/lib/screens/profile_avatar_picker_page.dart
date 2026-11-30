import 'package:flutter/material.dart';

import '../auth_service.dart';

const profileAvatarOptions = <ProfileAvatarOption>[
  ProfileAvatarOption('male', 'Male', Icons.face_6_outlined),
  ProfileAvatarOption('female', 'Female', Icons.face_3_outlined),
  ProfileAvatarOption('person', 'Person', Icons.person_outline),
  ProfileAvatarOption('child', 'Child', Icons.child_care),
  ProfileAvatarOption('cat', 'Cat', Icons.pets),
  ProfileAvatarOption('dog', 'Dog', Icons.cruelty_free_outlined),
  ProfileAvatarOption('star', 'Star', Icons.star_outline),
  ProfileAvatarOption('rocket', 'Rocket', Icons.rocket_launch_outlined),
  ProfileAvatarOption('robot', 'Robot', Icons.smart_toy_outlined),
  ProfileAvatarOption('flower', 'Flower', Icons.local_florist_outlined),
  ProfileAvatarOption('music', 'Music', Icons.music_note_outlined),
  ProfileAvatarOption('ball', 'Ball', Icons.sports_basketball_outlined),
];

const profileAvatarBackgrounds = <ProfileAvatarBackground>[
  ProfileAvatarBackground('lavender', 'Lavender', Color(0xFFE9DDF7)),
  ProfileAvatarBackground('sky', 'Sky', Color(0xFFDCE8F7)),
  ProfileAvatarBackground('mint', 'Mint', Color(0xFFDDEEDB)),
  ProfileAvatarBackground('peach', 'Peach', Color(0xFFFFE0C2)),
  ProfileAvatarBackground('rose', 'Rose', Color(0xFFF7DCE5)),
  ProfileAvatarBackground('yellow', 'Yellow', Color(0xFFFFF0B8)),
  ProfileAvatarBackground('teal', 'Teal', Color(0xFFCDEBE5)),
  ProfileAvatarBackground('slate', 'Slate', Color(0xFFE0E5EA)),
];

class ProfileAvatarOption {
  const ProfileAvatarOption(this.id, this.label, this.icon);

  final String id;
  final String label;
  final IconData icon;
}

class ProfileAvatarBackground {
  const ProfileAvatarBackground(this.id, this.label, this.color);

  final String id;
  final String label;
  final Color color;
}

class ProfileAvatarSelection {
  const ProfileAvatarSelection({
    required this.avatarId,
    required this.backgroundId,
  });

  final String avatarId;
  final String backgroundId;
}

class ProfileAvatarPickerPage extends StatefulWidget {
  const ProfileAvatarPickerPage({
    super.key,
    required this.initialAvatarId,
    required this.initialBackgroundId,
    this.demoMode = false,
  });

  final String initialAvatarId;
  final String initialBackgroundId;
  final bool demoMode;

  @override
  State<ProfileAvatarPickerPage> createState() =>
      _ProfileAvatarPickerPageState();
}

class _ProfileAvatarPickerPageState extends State<ProfileAvatarPickerPage> {
  late String _avatarId;
  late String _backgroundId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _avatarId = _findAvatar(widget.initialAvatarId).id;
    _backgroundId = _findBackground(widget.initialBackgroundId).id;
  }

  ProfileAvatarOption _findAvatar(String id) {
    return profileAvatarOptions.firstWhere(
      (avatar) => avatar.id == id,
      orElse: () => profileAvatarOptions.first,
    );
  }

  ProfileAvatarBackground _findBackground(String id) {
    return profileAvatarBackgrounds.firstWhere(
      (background) => background.id == id,
      orElse: () => profileAvatarBackgrounds.first,
    );
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      if (!widget.demoMode) {
        await AuthService().updateCurrentProfileAvatar(
          avatarId: _avatarId,
          backgroundId: _backgroundId,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        ProfileAvatarSelection(
          avatarId: _avatarId,
          backgroundId: _backgroundId,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: Theme.of(context).colorScheme.error,
            content: Text('Could not save your avatar: $error'),
          ),
        );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatar = _findAvatar(_avatarId);
    final background = _findBackground(_backgroundId);
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit avatar')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: CircleAvatar(
                radius: 48,
                backgroundColor: background.color,
                child: Icon(avatar.icon, size: 50, color: Colors.black87),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Choose an avatar',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: profileAvatarOptions.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisExtent: 80,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (context, index) {
                final option = profileAvatarOptions[index];
                final isSelected = option.id == _avatarId;
                return Tooltip(
                  message: option.label,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _isSaving
                        ? null
                        : () => setState(() => _avatarId = option.id),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? primary : Colors.transparent,
                          width: 2,
                        ),
                        color: isSelected
                            ? primary.withValues(alpha: 0.08)
                            : Colors.transparent,
                      ),
                      child: Center(
                        child: Icon(option.icon, size: 34, color: primary),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Background color',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: profileAvatarBackgrounds.map((option) {
                final isSelected = option.id == _backgroundId;
                return Tooltip(
                  message: option.label,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _isSaving
                        ? null
                        : () => setState(() => _backgroundId = option.id),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: option.color,
                        border: Border.all(
                          color: isSelected ? primary : Colors.black12,
                          width: isSelected ? 3 : 1,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(Icons.check, size: 20)
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save avatar'),
            ),
          ],
        ),
      ),
    );
  }
}

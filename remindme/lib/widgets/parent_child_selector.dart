import 'package:flutter/material.dart';

import '../screens/profile_avatar_picker_page.dart';

class ParentChildAccount {
  const ParentChildAccount({
    required this.id,
    required this.name,
    required this.avatarId,
    required this.avatarBackground,
  });

  factory ParentChildAccount.fromData(String id, Map<String, dynamic> data) {
    final name = data['name'];
    final avatarId = data['avatarId'];
    final avatarBackground = data['avatarBackground'];
    return ParentChildAccount(
      id: id,
      name: name is String && name.trim().isNotEmpty ? name.trim() : 'Child',
      avatarId: avatarId is String ? avatarId : 'person',
      avatarBackground: avatarBackground is String
          ? avatarBackground
          : 'lavender',
    );
  }

  final String id;
  final String name;
  final String avatarId;
  final String avatarBackground;
}

class ParentChildSelector extends StatelessWidget {
  const ParentChildSelector({
    super.key,
    required this.children,
    required this.selectedChildId,
    required this.onSelected,
  });

  final List<ParentChildAccount> children;
  final String selectedChildId;
  final ValueChanged<ParentChildAccount> onSelected;

  @override
  Widget build(BuildContext context) {
    if (children.length <= 4) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: children.map((child) {
            final isSelected = child.id == selectedChildId;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: _avatar(child),
                label: Text(child.name),
                selected: isSelected,
                showCheckmark: false,
                selectedColor: const Color(0xFFCFEBE4),
                backgroundColor: Colors.transparent,
                side: BorderSide(
                  color: isSelected
                      ? Colors.transparent
                      : const Color(0xFFBAC6C5),
                ),
                onSelected: (_) => onSelected(child),
              ),
            );
          }).toList(),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBAC6C5)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedChildId,
          isExpanded: true,
          items: children.map((child) {
            return DropdownMenuItem<String>(
              value: child.id,
              child: Row(
                children: [
                  _avatar(child),
                  const SizedBox(width: 8),
                  Expanded(child: Text(child.name)),
                ],
              ),
            );
          }).toList(),
          onChanged: (id) {
            if (id == null) return;
            for (final child in children) {
              if (child.id == id) {
                onSelected(child);
                break;
              }
            }
          },
        ),
      ),
    );
  }

  Widget _avatar(ParentChildAccount child) {
    final avatar = profileAvatarOptions.firstWhere(
      (option) => option.id == child.avatarId,
      orElse: () => profileAvatarOptions.first,
    );
    final background = profileAvatarBackgrounds.firstWhere(
      (option) => option.id == child.avatarBackground,
      orElse: () => profileAvatarBackgrounds.first,
    );
    return CircleAvatar(
      radius: 13,
      backgroundColor: background.color,
      child: Icon(avatar.icon, size: 17, color: Colors.black87),
    );
  }
}

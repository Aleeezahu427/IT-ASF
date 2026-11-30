import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../auth_service.dart';
import '../widgets/parent_child_selector.dart';
import '../widgets/profile_editor_card.dart';
import 'account_settings_page.dart';
import 'account_type_selection_page.dart';
import 'create_child_account_page.dart';
import 'manage_child_accounts_page.dart';

class ParentHomePage extends StatefulWidget {
  const ParentHomePage({super.key, required this.name, this.demoMode = false});

  final String name;
  final bool demoMode;

  @override
  State<ParentHomePage> createState() => _ParentHomePageState();
}

class _ParentHomePageState extends State<ParentHomePage> {
  int _tab = 0;
  late String _name;
  final List<ParentChildAccount> _children = [];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _childrenSubscription;
  String? _selectedChildUid;
  String? _childrenError;
  bool _childrenLoading = false;

  static const _pages = ['Home', 'Tasks', 'Routines', 'Rewards', 'Profile'];

  @override
  void initState() {
    super.initState();
    _name = widget.name;
    if (!widget.demoMode) _listenForChildren();
  }

  @override
  void dispose() {
    _childrenSubscription?.cancel();
    super.dispose();
  }

  void _listenForChildren() {
    _childrenLoading = true;
    try {
      _childrenSubscription = AuthService().watchChildAccounts().listen(
        (snapshot) {
          if (!mounted) return;
          final children = snapshot.docs
              .map(
                (document) =>
                    ParentChildAccount.fromData(document.id, document.data()),
              )
              .toList();
          setState(() {
            _children
              ..clear()
              ..addAll(children);
            _childrenLoading = false;
            _childrenError = null;
            if (!_children.any((child) => child.id == _selectedChildUid)) {
              _selectedChildUid = null;
            }
          });
        },
        onError: (Object error) {
          if (!mounted) return;
          setState(() {
            _childrenLoading = false;
            _childrenError = error.toString();
          });
        },
      );
    } catch (error) {
      _childrenLoading = false;
      _childrenError = error.toString();
    }
  }

  ParentChildAccount? get _selectedChild {
    if (_children.isEmpty) return null;
    for (final child in _children) {
      if (child.id == _selectedChildUid) return child;
    }
    return _children.first;
  }

  void _selectChild(ParentChildAccount child) {
    setState(() => _selectedChildUid = child.id);
  }

  Future<void> _openAccountSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const AccountSettingsPage()),
    );
  }

  void _createChildAccount() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CreateChildAccountPage()),
    );
  }

  void _manageChildAccounts() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ManageChildAccountsPage()),
    );
  }

  Future<void> _selectPalette(AppPalette? palette) async {
    if (palette == null) return;
    try {
      await AppThemeSettings.select(palette);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save the app theme: $error')),
      );
    }
  }

  Future<void> _logout() async {
    try {
      if (!widget.demoMode) {
        await FirebaseAuth.instance.signOut();
      }

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const AccountTypeSelectionPage(),
        ),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not log out: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final selectedChild = _selectedChild;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF2F7F6),
        title: const Text(
          'RemindMe',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: _tab == 0
              ? _homeContent(primary, selectedChild)
              : _tab == 4
              ? _profileContent(primary)
              : [
                  Text(
                    _pages[_tab],
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _card(
                    child: Column(
                      children: [
                        const Icon(Icons.construction, size: 40),
                        const SizedBox(height: 16),
                        Text('Parent ${_pages[_tab]} page coming soon'),
                        const Text(
                          'Navigation placeholder for the team’s future page.',
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () => setState(() => _tab = 0),
                          child: const Text('Back to Home'),
                        ),
                      ],
                    ),
                  ),
                ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        indicatorColor: const Color(0xFFCFEBE4),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.repeat), label: 'Routines'),
          NavigationDestination(
            icon: Icon(Icons.card_giftcard_outlined),
            label: 'Rewards',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  List<Widget> _profileContent(Color primary) {
    return [
      ProfileEditorCard(
        initialName: _name,
        onNameChanged: (name) => setState(() => _name = name),
        demoMode: widget.demoMode,
      ),
      if (!widget.demoMode) ...[
        const SizedBox(height: 24),
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'Child account',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.person_add_alt_1, color: primary),
          title: const Text('Create child account'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _createChildAccount,
        ),
        const Divider(height: 1),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.manage_accounts_outlined, color: primary),
          title: const Text('Manage child accounts'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _manageChildAccounts,
        ),
        const SizedBox(height: 24),
      ],
      const Padding(
        padding: EdgeInsets.only(left: 4, bottom: 10),
        child: Text(
          'App settings',
          style: TextStyle(
            color: Colors.black54,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      ValueListenableBuilder<AppPalette>(
        valueListenable: AppThemeSettings.selectedPalette,
        builder: (context, selectedPalette, _) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.palette_outlined, color: primary),
          title: const Text('Color theme'),
          trailing: DropdownButtonHideUnderline(
            child: DropdownButton<AppPalette>(
              value: selectedPalette,
              items: AppPalette.values.map((palette) {
                return DropdownMenuItem<AppPalette>(
                  value: palette,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 9,
                        backgroundColor: palette.seedColor,
                      ),
                      const SizedBox(width: 8),
                      Text(palette.label),
                    ],
                  ),
                );
              }).toList(),
              onChanged: _selectPalette,
            ),
          ),
        ),
      ),
      const SizedBox(height: 24),
      const Padding(
        padding: EdgeInsets.only(left: 4, bottom: 10),
        child: Text(
          'Account',
          style: TextStyle(
            color: Colors.black54,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      if (!widget.demoMode) ...[
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.settings_outlined, color: primary),
          title: const Text('Account settings'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _openAccountSettings,
        ),
        const Divider(height: 1),
      ],
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.logout, color: primary),
        title: const Text('Log out'),
        trailing: const Icon(Icons.chevron_right),
        onTap: _logout,
      ),
    ];
  }

  List<Widget> _homeContent(Color primary, ParentChildAccount? selectedChild) {
    return [
      Text(
        'Hi, $_name!',
        style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 22),
      const Text(
        'Your family',
        style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 10),
      if (_childrenLoading)
        const Center(child: CircularProgressIndicator())
      else if (_childrenError != null)
        _card(child: Text('Could not load child accounts: $_childrenError'))
      else if (_children.isEmpty)
        _card(
          child: const Text(
            'No child accounts yet. Create a child account to see it here.',
          ),
        )
      else
        ParentChildSelector(
          children: _children,
          selectedChildId: selectedChild!.id,
          onSelected: _selectChild,
        ),
      if (_childrenError == null && selectedChild != null) ...[
        const SizedBox(height: 16),
        _card(
          color: primary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${selectedChild.name}’s day',
                style: const TextStyle(color: Colors.white, fontSize: 20),
              ),
              const SizedBox(height: 12),
              const Text(
                'Task progress will appear here.',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Coming up',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        _card(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.menu_book_outlined, color: primary),
            title: const Text('Upcoming tasks will appear here.'),
            subtitle: Text('Tasks for ${selectedChild.name} will appear here.'),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Needs your attention',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        _card(
          color: const Color(0xFFFFF1D8),
          child: const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.card_giftcard_outlined,
              color: Color(0xFF906100),
            ),
            title: Text('Request status will appear here.'),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Recent activity',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.task_alt, color: primary),
          title: Text('${selectedChild.name}’s activity'),
          subtitle: const Text('Recent updates will appear here.'),
        ),
      ],
    ];
  }

  Widget _card({required Widget child, Color color = Colors.white}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'account_type_selection_page.dart';
import 'account_settings_page.dart';
import 'create_child_account_page.dart';
import 'parent_tasks_page.dart';

class ParentHomePage extends StatefulWidget {
  const ParentHomePage({super.key, required this.name, this.demoMode = false});
  final String name;
  final bool demoMode;

  @override
  State<ParentHomePage> createState() => _ParentHomePageState();
}

class _ParentHomePageState extends State<ParentHomePage> {
  int _tab = 0;
  String _child = 'Alex';
  bool _approved = false;
  late String _name;
  final List<ParentTask> _tasks = [
    ParentTask('Finish homework', 'Complete school homework', 'Alex', 10),
    ParentTask('Pack school bag', 'Prepare for school', 'Alex', 10, ParentTaskStatus.complete),
    ParentTask('Reading time', 'Read for 15 minutes', 'Sam', 10, ParentTaskStatus.awaitingApproval),
  ];
  static const _children = ['Alex', 'Sam'];
  final _pages = ['Home', 'Tasks', 'Routines', 'Rewards', 'Profile'];

  @override
  void initState() {
    super.initState();
    _name = widget.name;
  }

  Future<void> _openAccountSettings() async {
    final updatedName = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) =>
            AccountSettingsPage(name: _name, showChildAccounts: true),
      ),
    );
    if (!mounted || updatedName == null) return;
    setState(() => _name = updatedName);
  }

  Future<void> _assignTask() async {
    final task = await Navigator.of(context).push<ParentTask>(
      MaterialPageRoute(builder: (_) => AssignParentTaskPage(
        children: _children, initialAssignee: _child)));
    if (!mounted || task == null) return;
    setState(() => _tasks.add(task));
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not log out: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final childTasks = _tasks.where((task) => task.assignee == _child).toList();
    final completed = childTasks.where((task) => task.status == ParentTaskStatus.complete).toList();
    final progress = childTasks.isEmpty ? 0.0 : completed.length / childTasks.length;
    final points = completed.fold<int>(0, (sum, task) => sum + task.points);
    return Scaffold(
    backgroundColor: const Color(0xFFF2F7F6),
    appBar: AppBar(backgroundColor: const Color(0xFFF2F7F6), title: const Text('RemindMe', style: TextStyle(fontWeight: FontWeight.bold))),
    body: SafeArea(child: _tab == 1 ? ParentTasksPage(tasks: _tasks, children: _children, onChanged: () => setState(() {})) : ListView(padding: const EdgeInsets.all(20), children: _tab == 0 ? [
      Text('Hi, $_name! 👋', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      const Text('A little support makes a big difference.'),
      const SizedBox(height: 22),
      const Text('Your family', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Wrap(spacing: 10, children: ['Alex', 'Sam'].map((name) => ChoiceChip(label: Text(name), avatar: const Icon(Icons.face), selected: _child == name, onSelected: (_) => setState(() => _child = name))).toList()),
      const SizedBox(height: 16),
      _card(color: primary, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$_child’s day', style: const TextStyle(color: Colors.white, fontSize: 20)),
        const SizedBox(height: 12),
        Text('${completed.length}/${childTasks.length} tasks completed', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24)),
        const SizedBox(height: 14),
        LinearProgressIndicator(value: progress, minHeight: 10, color: Color(0xFFB9F1DB), backgroundColor: Color(0xFF0C5C52)),
        const SizedBox(height: 12),
        Text('${(progress * 100).round()}% finished • $points points', style: const TextStyle(color: Colors.white)),
      ])),
      const SizedBox(height: 18),
      FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: primary, padding: const EdgeInsets.all(16)), onPressed: _assignTask, icon: const Icon(Icons.add), label: const Text('Create task')),
      const SizedBox(height: 20),
      const Text('Coming up', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      _card(child: ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.menu_book_outlined, color: primary), title: Text(_child == 'Alex' ? 'Finish homework' : 'Reading time'), subtitle: Text('$_child • Due in 20 min'))),
      const Text('Sample family • Task changes are local to this session.'),
      const SizedBox(height: 20),
      const Text('Needs your attention', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      _card(color: const Color(0xFFFFF1D8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.card_giftcard_outlined, color: Color(0xFF906100)),
        const SizedBox(height: 10),
        const Text('Sam requested screen time', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const Text('Previously earned reward • Ready for review'),
        const SizedBox(height: 12),
        FilledButton(onPressed: !widget.demoMode || _approved ? null : () => setState(() => _approved = true), child: Text(_approved ? 'Approved in demo' : 'Approve reward')),
      ])),
      const SizedBox(height: 20),
      const Text('Recent activity', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.task_alt, color: primary), title: const Text('Alex packed their school bag'), subtitle: const Text('Sample activity • +10 points')),
    ] : _tab == 4 ? [
      const Text('Profile', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      const SizedBox(height: 24),
      _card(child: Column(children: [
        const CircleAvatar(radius: 32, child: Icon(Icons.person_outline, size: 36)),
        const SizedBox(height: 12),
        Text(_name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CreateChildAccountPage(),
              ),
            ),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Create child account'),
          ),
        ),
        const SizedBox(height: 12),
        if (!widget.demoMode) ...[
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openAccountSettings,
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Account settings'),
            ),
          ),
          const SizedBox(height: 12),
        ],
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ),
      ])),
    ] : [
      Text(_pages[_tab], style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      const SizedBox(height: 24),
      _card(child: Column(children: [const Icon(Icons.construction, size: 40), const SizedBox(height: 16), Text('Parent ${_pages[_tab]} page coming soon'), const Text('Navigation placeholder for the team’s future page.', textAlign: TextAlign.center), TextButton(onPressed: () => setState(() => _tab = 0), child: const Text('Back to Home'))])),
    ])),
    bottomNavigationBar: NavigationBar(selectedIndex: _tab, onDestinationSelected: (index) => setState(() => _tab = index), indicatorColor: const Color(0xFFCFEBE4), destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.checklist), label: 'Tasks'),
      NavigationDestination(icon: Icon(Icons.repeat), label: 'Routines'),
      NavigationDestination(icon: Icon(Icons.card_giftcard_outlined), label: 'Rewards'),
      NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
    ]),
    );
  }

  Widget _card({required Widget child, Color color = Colors.white}) => Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)), child: child);
}

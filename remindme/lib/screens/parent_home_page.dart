import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../auth_service.dart';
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
  String _child = '';
  bool _approved = false;
  late String _name;

  List<Map<String, dynamic>> _children = [];
  bool _loadingChildren = true;

  final List<ParentTask> _tasks = [
    ParentTask('Finish homework', 'Complete school homework', 'Alex', 10),
    ParentTask('Pack school bag', 'Prepare for school', 'Alex', 10, ParentTaskStatus.complete),
    ParentTask('Reading time', 'Read for 15 minutes', 'Sam', 10, ParentTaskStatus.awaitingApproval),
  ];
  final _pages = ['Home', 'Tasks', 'Routines', 'Rewards', 'Profile'];

  @override
  void initState() {
    super.initState();
    _name = widget.name;

    if (!widget.demoMode) {
      _loadChildren();
    } else {
      _loadingChildren = false;
    }
  }

  Future<void> _loadChildren() async {
  try {
    final children = await AuthService().getMyChildren();

    if (!mounted) return;

    setState(() {
      _children = children;

      if (_children.isNotEmpty) {
        _child = _children.first['name'] as String;
      }

      _loadingChildren = false;
    });
  } catch (error) {
    if (!mounted) return;

    setState(() {
      _loadingChildren = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Could not load children: $error'),
      ),
    );
  }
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

    if (_children.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a child account first.'),
        ),
      );
      return;
    }

    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final pointsController = TextEditingController(text: '10');
    final timeController = TextEditingController(text: '30');

    String selectedChildUid = _children.first['id'] as String;

    final form = GlobalKey<FormState>();

    final created = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Create task'),
              content: Form(
                key: form,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: selectedChildUid,
                        decoration: const InputDecoration(
                          labelText: 'Assign to',
                        ),
                        items: _children.map((child) {
                          return DropdownMenuItem<String>(
                            value: child['id'] as String,
                            child: Text(child['name'] as String),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;

                          setDialogState(() {
                            selectedChildUid = value;
                          });
                        },
                      ),

                      const SizedBox(height: 12),

                      TextFormField(
                        controller: titleController,
                        maxLength: 60,
                        decoration: const InputDecoration(
                          labelText: 'Task title',
                          hintText: 'e.g. Finish homework',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter a task title';
                          }

                          return null;
                        },
                      ),

                      TextFormField(
                        controller: descriptionController,
                        maxLength: 150,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText: 'e.g. Complete pages 20-22',
                        ),
                      ),

                      TextFormField(
                        controller: pointsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Points',
                          hintText: 'e.g. 20',
                        ),
                        validator: (value) {
                          final points = int.tryParse(value ?? '');

                          if (points == null || points < 0) {
                            return 'Enter a valid number of points';
                          }

                          return null;
                        },
                      ),

                      TextFormField(
                        controller: timeController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Time limit (minutes)',
                          hintText: 'e.g. 30',
                        ),
                        validator: (value) {
                          final minutes = int.tryParse(value ?? '');

                          if (minutes == null || minutes <= 0) {
                            return 'Enter a time greater than 0';
                          }

                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!form.currentState!.validate()) {
                      return;
                    }

                    try {
                      await AuthService().addTask(
                        childUid: selectedChildUid,
                        title: titleController.text,
                        description: descriptionController.text,
                        points: int.parse(pointsController.text),
                        timeLimitMinutes: int.parse(timeController.text),
                      );

                      if (!context.mounted) return;

                      Navigator.pop(context, true);
                    } catch (error) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Could not create task: $error'),
                        ),
                      );
                    }
                  },
                  child: const Text('Create task'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    descriptionController.dispose();
    pointsController.dispose();
    timeController.dispose();

    if (!mounted || created != true) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Task created successfully.'),
      ),
    );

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
    body: SafeArea(child: _tab == 1 ? ParentTasksPage(tasks: _tasks, children: _children.map((child) => child['name'] as String).toList(), onChanged: () => setState(() {})) : ListView(padding: const EdgeInsets.all(20), children: _tab == 0 ? [
      Text('Hi, $_name! 👋', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      const Text('A little support makes a big difference.'),
      const SizedBox(height: 22),
      const Text('Your family', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      if (_loadingChildren)
        const Center(
          child: CircularProgressIndicator(),
        )
      else if (_children.isEmpty)
        const Text('No child accounts yet.')
      else
        Wrap(
          spacing: 10,
          children: _children.map((child) {
            final name = child['name'] as String;

            return ChoiceChip(
              label: Text(name),
              avatar: const Icon(Icons.face),
              selected: _child == name,
              onSelected: (_) => setState(() => _child = name),
            );
          }).toList(),
        ),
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
      FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: primary, padding: const EdgeInsets.all(16)), onPressed: _children.isEmpty ? null : _assignTask, icon: const Icon(Icons.add), label: const Text('Create task')),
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
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CreateChildAccountPage(),
                ),
              );

              if (!mounted) return;

              await _loadChildren();
            },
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

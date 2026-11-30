import 'package:flutter/material.dart';

enum ParentTaskStatus { pending, awaitingApproval, complete }

class ParentTask {
  ParentTask(this.title, this.description, this.assignee, this.points,
      [this.status = ParentTaskStatus.pending]);
  final String title, description, assignee;
  final int points;
  ParentTaskStatus status;
}

class ParentTasksPage extends StatefulWidget {
  const ParentTasksPage({super.key, required this.tasks, required this.children,
    required this.onChanged});
  final List<ParentTask> tasks;
  final List<String> children;
  final VoidCallback onChanged;

  @override
  State<ParentTasksPage> createState() => _ParentTasksPageState();
}

class _ParentTasksPageState extends State<ParentTasksPage> {
  void _changed() {
    setState(() {});
    widget.onChanged();
  }

  Future<void> _edit([ParentTask? task]) async {
    final result = await Navigator.of(context).push<ParentTask>(
      MaterialPageRoute(builder: (_) => AssignParentTaskPage(
        children: widget.children, task: task)));
    if (!mounted || result == null) return;
    if (task == null) {
      widget.tasks.add(result);
    } else {
      final index = widget.tasks.indexOf(task);
      if (index < 0) return;
      widget.tasks[index] = result;
    }
    _changed();
  }

  Future<void> _delete(ParentTask task) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) =>
      AlertDialog(title: const Text('Delete task?'), content: Text(task.title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ]));
    if (!mounted || confirmed != true) return;
    widget.tasks.remove(task);
    _changed();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Text('Tasks', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      const Text('Demo tasks and sample children — changes are not saved to Firebase.'),
      const SizedBox(height: 16),
      for (final child in widget.children) ...[
        Builder(builder: (context) {
          final tasks = widget.tasks.where((t) => t.assignee == child).toList();
          final complete = tasks.where((t) => t.status == ParentTaskStatus.complete).toList();
          final points = complete.fold<int>(0, (sum, t) => sum + t.points);
          return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(child, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text('${complete.length}/${tasks.length} tasks completed • $points points'),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: tasks.isEmpty ? 0 : complete.length / tasks.length),
            ])));
        }),
      ],
      const SizedBox(height: 16),
      FilledButton.icon(onPressed: () => _edit(), icon: const Icon(Icons.add), label: const Text('Assign new task')),
      const SizedBox(height: 16),
      if (widget.tasks.isEmpty) const Text('No tasks assigned yet.'),
      for (final task in widget.tasks) Card(child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ListTile(contentPadding: EdgeInsets.zero, title: Text(task.title),
            subtitle: Text('${task.assignee} • ${task.points} points\n${task.description}'),
            trailing: Text(switch (task.status) {
              ParentTaskStatus.pending => 'Pending',
              ParentTaskStatus.awaitingApproval => 'Awaiting approval',
              ParentTaskStatus.complete => 'Complete',
            })),
          if (task.status == ParentTaskStatus.pending)
            Wrap(spacing: 8, children: [
              TextButton.icon(onPressed: () => _edit(task), icon: const Icon(Icons.edit_outlined), label: const Text('Edit')),
              TextButton.icon(onPressed: () => _delete(task), icon: const Icon(Icons.delete_outline), label: const Text('Delete')),
              TextButton(onPressed: () { task.status = ParentTaskStatus.awaitingApproval; _changed(); }, child: const Text('Simulate child submission')),
            ]),
          if (task.status == ParentTaskStatus.awaitingApproval)
            Wrap(spacing: 8, children: [
              FilledButton(onPressed: () { task.status = ParentTaskStatus.complete; _changed(); }, child: const Text('Approve')),
              OutlinedButton(onPressed: () { task.status = ParentTaskStatus.pending; _changed(); }, child: const Text('Reject')),
            ]),
        ]),
      )),
    ],
  );
}

class AssignParentTaskPage extends StatefulWidget {
  const AssignParentTaskPage({super.key, required this.children, this.task, this.initialAssignee});
  final List<String> children;
  final ParentTask? task;
  final String? initialAssignee;
  @override
  State<AssignParentTaskPage> createState() => _AssignParentTaskPageState();
}

class _AssignParentTaskPageState extends State<AssignParentTaskPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title, _description, _points;
  late String _assignee;
  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.task?.title);
    _description = TextEditingController(text: widget.task?.description);
    _points = TextEditingController(text: (widget.task?.points ?? 10).toString());
    _assignee = widget.task?.assignee ?? widget.initialAssignee ?? widget.children.first;
  }
  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _points.dispose();
    super.dispose();
  }
  String? _required(String? value) => value == null || value.trim().isEmpty ? 'Required' : null;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.task == null ? 'Assign new task' : 'Edit task')),
    body: SafeArea(child: Form(key: _form, child: ListView(
      padding: const EdgeInsets.all(20), children: [
        TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Task title'), maxLength: 60, validator: _required),
        const SizedBox(height: 12),
        TextFormField(controller: _description, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3, validator: _required),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(initialValue: _assignee, decoration: const InputDecoration(labelText: 'Assignee'),
          items: widget.children.map((child) => DropdownMenuItem(value: child, child: Text(child))).toList(),
          onChanged: (value) { if (value != null) setState(() => _assignee = value); }),
        const SizedBox(height: 12),
        TextFormField(controller: _points, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Reward points'),
          validator: (value) { final points = int.tryParse(value ?? ''); return points == null || points < 0 ? 'Enter a non-negative whole number' : null; }),
        const SizedBox(height: 24),
        FilledButton(onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.pop(context, ParentTask(_title.text.trim(), _description.text.trim(), _assignee, int.parse(_points.text)));
        }, child: Text(widget.task == null ? 'Assign task' : 'Save changes')),
      ],
    ))),
  );
}

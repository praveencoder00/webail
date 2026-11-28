import 'package:flutter/material.dart';
import 'package:mailmind/app_state.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/common.dart';


class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final ctrl = TextEditingController();

  void _add() {
    final v = ctrl.text.trim();
    if (v.isEmpty) return;
    appState.addTask(v);
    ctrl.clear();
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);
        final t = appState.tasks;
        final open = t.where((x) => !x.done).length;
        final over = t.where((x) => x.overdue && !x.done).length;
        return Column(children: [
          const PageHeader('Tasks & commitments'),
          TwoCol(
            MCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Label('All tasks'),
                if (t.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text('No tasks yet — the agent will add them from your emails.', style: TextStyle(color: c.mu))),
                for (final x in t) TaskTile(x),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: TextField(controller: ctrl, onSubmitted: (_) => _add(), decoration: const InputDecoration(hintText: 'Add a manual task…', isDense: true))),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: _add, child: const Text('Add')),
                ]),
              ]),
            ),
            MCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Label('Summary'),
                Text.rich(TextSpan(children: [
                  TextSpan(text: '$open', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const TextSpan(text: ' open · '),
                  TextSpan(text: '$over', style: const TextStyle(fontWeight: FontWeight.w700, color: MM.er)),
                  const TextSpan(text: ' overdue · '),
                  TextSpan(text: '${t.length - open}', style: const TextStyle(fontWeight: FontWeight.w700, color: MM.ok)),
                  const TextSpan(text: ' done'),
                ])),
                const SizedBox(height: 8),
                Text('Tap a task to mark it complete. Reminders go out 1 day before each deadline.', style: TextStyle(fontSize: 12, color: c.mu)),
              ]),
            ),
            flexL: 2,
          ),
        ]);
      });
}

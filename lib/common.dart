import 'package:flutter/material.dart';
import 'package:mailmind/app_state.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/models.dart';


Color levelColor(Level l) => switch (l) { Level.high => MM.er, Level.medium => MM.wa, Level.low => MM.ok };
String levelName(Level l) => switch (l) { Level.high => 'High', Level.medium => 'Medium', Level.low => 'Low' };

void toast(BuildContext c, String m) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 2)));

String todayLabel() {
  const d = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  const m = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  final n = DateTime.now();
  return '${d[n.weekday - 1]}, ${n.day} ${m[n.month - 1]} ${n.year}';
}

/// Rebuilds its child whenever [appState] changes.
class Observe extends StatelessWidget {
  final Widget Function(BuildContext) builder;
  const Observe(this.builder, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: appState, builder: (c, _) => builder(c));
}

class MCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const MCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) {
    final c = MM.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(color: c.s1, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.bd)),
      child: child,
    );
  }
}

class Label extends StatelessWidget {
  final String text;
  const Label(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text.toUpperCase(), style: TextStyle(fontSize: 12, letterSpacing: .8, fontWeight: FontWeight.w600, color: MM.of(context).mu)),
      );
}

class Tag extends StatelessWidget {
  final String text;
  final Color? color;
  const Tag(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) {
    final col = color ?? MM.of(context).mu;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: col.withAlpha(34), borderRadius: BorderRadius.circular(10)),
      child: Text(text, style: TextStyle(fontSize: 11, color: col)),
    );
  }
}

/// Light / dark mode switch (sun and moon).
class ThemeSwitch extends StatelessWidget {
  const ThemeSwitch({super.key});
  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);
        final dark = appState.mode == ThemeMode.dark;
        Widget icon(IconData i, bool on) => AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 30,
              height: 26,
              decoration: BoxDecoration(color: on ? MM.ac : Colors.transparent, borderRadius: BorderRadius.circular(13)),
              child: Icon(i, size: 15, color: on ? Colors.white : c.mu),
            );
        return Tooltip(
          message: 'Switch light / dark mode',
          child: GestureDetector(
            onTap: appState.toggleTheme,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(color: c.s2, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.bd)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [icon(Icons.light_mode, !dark), icon(Icons.dark_mode, dark)]),
            ),
          ),
        );
      });
}

/// Title row with theme switch, agent status and the always-visible pause control.
class PageHeader extends StatelessWidget {
  final String title;
  const PageHeader(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);
        final p = appState.paused;
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                Text(todayLabel(), style: TextStyle(color: c.mu, fontSize: 12)),
              ]),
              Row(mainAxisSize: MainAxisSize.min, children: [
                const ThemeSwitch(),
                const SizedBox(width: 12),
                Icon(Icons.circle, size: 9, color: p ? MM.wa : MM.ok),
                const SizedBox(width: 6),
                Text(p ? 'Agent paused' : 'Agent active', style: const TextStyle(fontSize: 12)),
                const SizedBox(width: 10),
                p
                    ? FilledButton.icon(onPressed: appState.togglePause, icon: const Icon(Icons.play_arrow, size: 18), label: const Text('Resume'))
                    : OutlinedButton.icon(
                        onPressed: () { appState.togglePause(); toast(context, 'Agent paused — nothing will run'); },
                        icon: const Icon(Icons.pause, size: 18, color: MM.er),
                        label: const Text('Pause agent', style: TextStyle(color: MM.er))),
              ]),
            ],
          ),
        );
      });
}

/// Two columns on wide screens, stacked on narrow ones.
class TwoCol extends StatelessWidget {
  final Widget left, right;
  final int flexL, flexR;
  const TwoCol(this.left, this.right, {super.key, this.flexL = 1, this.flexR = 1});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, k) {
        if (k.maxWidth >= 900) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(flex: flexL, child: left),
            const SizedBox(width: 14),
            Expanded(flex: flexR, child: right),
          ]);
        }
        return Column(children: [left, const SizedBox(height: 14), right]);
      });
}

class MailTile extends StatelessWidget {
  final Mail mail;
  final bool selected;
  final VoidCallback onTap;
  const MailTile(this.mail, {super.key, this.selected = false, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = MM.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: selected ? c.s2 : null, borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(mail.from, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
            Tag(levelName(mail.level), color: levelColor(mail.level)),
          ]),
          Text(mail.subject, style: const TextStyle(fontSize: 13)),
          Text(mail.summary, style: TextStyle(fontSize: 12, color: c.mu)),
          const SizedBox(height: 4),
          Text('→ ${mail.next}${mail.deadline != '—' ? ' · ⏰ ${mail.deadline}' : ''}', style: const TextStyle(fontSize: 12, color: MM.ac2)),
        ]),
      ),
    );
  }
}

class TaskTile extends StatelessWidget {
  final TaskItem task;
  const TaskTile(this.task, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = MM.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => appState.toggleTask(task),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(color: task.done ? MM.ok : null, borderRadius: BorderRadius.circular(6), border: Border.all(color: task.done ? MM.ok : c.bd, width: 2)),
            child: task.done ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(task.title, style: TextStyle(decoration: task.done ? TextDecoration.lineThrough : null, color: task.done ? c.mu : c.tx)),
              Text('${task.source} · due ${task.due}', style: TextStyle(fontSize: 12, color: c.mu)),
            ]),
          ),
          if (task.overdue && !task.done) const Tag('Overdue', color: MM.er) else Tag(task.due, color: levelColor(task.level)),
        ]),
      ),
    );
  }
}

/// Approve / Edit / Reject list for pending agent actions.
class ApprovalList extends StatelessWidget {
  const ApprovalList({super.key});

  Future<void> _edit(BuildContext context, Approval approval) async {
    final title = TextEditingController(text: approval.title);
    final detail = TextEditingController(text: approval.detail);
    final saved = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Edit pending action'),
      content: SizedBox(width: 380, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, decoration: const InputDecoration(labelText: 'Action')),
        const SizedBox(height: 12),
        TextField(controller: detail, maxLines: 3, decoration: const InputDecoration(labelText: 'Details')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save'))],
    ));
    if (saved == true && title.text.trim().isNotEmpty) {
      approval.title = title.text.trim();
      approval.detail = detail.text.trim();
      appState.log('Approval edited', approval.title, waiting: true);
      appState.notifyListeners();
    }
    title.dispose(); detail.dispose();
  }

  @override
  Widget build(BuildContext context) => Observe((context) {
    final c = MM.of(context);
    if (appState.approvals.isEmpty) {
      return Padding(padding: const EdgeInsets.all(12), child: Text('✓ Nothing waiting for approval.', style: TextStyle(color: c.mu)));
    }
    return Column(children: [
      for (final a in List.of(appState.approvals))
        Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
          Text(a.detail, style: TextStyle(fontSize: 12, color: c.mu)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            FilledButton(onPressed: () { appState.resolve(a, true); toast(context, 'Demo action approved'); }, child: const Text('Approve')),
            OutlinedButton(onPressed: () => _edit(context, a), child: const Text('Edit')),
            TextButton(onPressed: () { appState.resolve(a, false); toast(context, 'Action rejected'); }, child: const Text('Reject', style: TextStyle(color: MM.er))),
          ]),
        ])),
    ]);
  });
}

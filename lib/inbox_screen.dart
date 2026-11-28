import 'package:flutter/material.dart';
import 'package:mailmind/app_state.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/common.dart';
import 'package:mailmind/models.dart';


class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  String filter = 'All';

  bool _match(Mail m) => switch (filter) {
        'All' => true,
        'Priority' => m.level == Level.high,
        'Needs Reply' => m.needsReply,
        _ => m.category == filter,
      };

  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);
        final idx = [for (var i = 0; i < seedMails.length; i++) if (_match(seedMails[i])) i];
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const PageHeader('Inbox intelligence'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in filters) ChoiceChip(label: Text(f, style: const TextStyle(fontSize: 12)), selected: f == filter, onSelected: (_) => setState(() => filter = f)),
          ]),
          const SizedBox(height: 14),
          TwoCol(
            MCard(
              child: idx.isEmpty
                  ? Padding(padding: const EdgeInsets.all(20), child: Center(child: Text('No emails in this category 🎉', style: TextStyle(color: c.mu))))
                  : Column(children: [for (final i in idx) MailTile(seedMails[i], selected: i == appState.openMail, onTap: () => appState.openMailAt(i))]),
            ),
            _MailDetail(key: ValueKey(appState.openMail), mail: seedMails[appState.openMail]),
            flexL: 5,
            flexR: 7,
          ),
        ]);
      });
}

class _MailDetail extends StatefulWidget {
  final Mail mail;
  const _MailDetail({super.key, required this.mail});
  @override
  State<_MailDetail> createState() => _MailDetailState();
}

class _MailDetailState extends State<_MailDetail> {
  late final TextEditingController draft = TextEditingController(text: widget.mail.draft);

  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = MM.of(context);
    final m = widget.mail;
    return MCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Label(m.from),
        Text(m.subject, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(m.body, style: TextStyle(color: c.mu)),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: c.s2, borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('✦ AI summary', style: TextStyle(color: MM.ac2, fontWeight: FontWeight.w700)),
            Text(m.summary),
            const SizedBox(height: 4),
            Text('Deadline: ${m.deadline} · Reply needed: ${m.needsReply ? 'Yes' : 'No'} · Suggested: ${m.next}', style: TextStyle(fontSize: 12, color: c.mu)),
          ]),
        ),
        const SizedBox(height: 14),
        if (m.draft.isEmpty)
          Text('No reply needed.', style: TextStyle(color: c.mu))
        else ...[
          const Label('Suggested reply'),
          TextField(controller: draft, maxLines: 7),
          const SizedBox(height: 10),
          Wrap(spacing: 8, children: [
            FilledButton(
              onPressed: () {
                appState.log('Email sent', 'Reply to ${m.from.split(' ·').first}');
                toast(context, 'Approved — email sent');
              },
              child: const Text('Approve & Send'),
            ),
            OutlinedButton(onPressed: () => toast(context, 'Regenerating draft…'), child: const Text('Regenerate')),
            TextButton(onPressed: () { draft.clear(); toast(context, 'Draft discarded'); }, child: const Text('Reject', style: TextStyle(color: MM.er))),
          ]),
        ],
      ]),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:mailmind/app_state.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/common.dart';
import 'package:mailmind/models.dart';
import 'package:mailmind/voice_sphere.dart';

class OverviewScreen extends StatefulWidget {
  const OverviewScreen({super.key});
  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  static const _steps = ['Reading emails', 'Checking calendar', 'Preparing answer'];
  static const _prompts = ['What are my priority emails?', 'Which emails need a reply today?', 'Find a time for a meeting tomorrow', 'Draft a reply to the latest email'];
  VoiceMode mode = VoiceMode.idle;
  String status = 'Tap the sphere to talk';
  String transcript = '“What are my priority emails?”';
  int step = -1;

  void _tapSphere() async {
    if (appState.paused) return toast(context, 'Agent is paused');
    if (mode == VoiceMode.listening) return await _ask(_prompts[0]);
    if (mode != VoiceMode.idle) return;
    setState(() { mode = VoiceMode.listening; status = 'Listening…'; transcript = 'Speak now, or tap again to send'; });
  }

  Future<void> _ask(String q) async {
    if (appState.paused) return toast(context, 'Agent is paused');
    setState(() { mode = VoiceMode.thinking; status = 'Thinking…'; transcript = '“$q”'; });
    for (var i = 0; i < _steps.length; i++) {
      setState(() => step = i);
      await Future.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
    }
    setState(() {
      step = _steps.length;
      mode = VoiceMode.speaking;
      status = 'Speaking';
      transcript = "You have 3 priority emails. The most urgent is Priya Nair's contract renewal, due Friday at 5 PM. I've drafted a reply for your approval.";
    });
    await Future.delayed(const Duration(seconds: 5));
    if (!mounted) return;
    setState(() { mode = VoiceMode.idle; status = 'Tap the sphere to talk'; step = -1; });
  }

  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);
        final w = MediaQuery.of(context).size.width;
        return Column(children: [
          const PageHeader('Good morning, Alex'),
          MCard(
            child: Column(children: [
              VoiceSphere(mode: mode, size: w < 340 ? 250 : 300, onTap: _tapSphere),
              Text(status, style: const TextStyle(fontWeight: FontWeight.w600)),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Text(transcript, textAlign: TextAlign.center, style: TextStyle(color: c.mu)),
                ),
              ),
              if (step >= 0)
                Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
                  for (var i = 0; i < _steps.length; i++)
                    Tag(i < step ? '✓ ${_steps[i]}' : _steps[i], color: i < step ? MM.ok : i == step ? MM.ac2 : null),
                ]),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                for (final q in _prompts) ActionChip(label: Text(q, style: const TextStyle(fontSize: 12)), onPressed: () => _ask(q)),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          TwoCol(
            MCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Label('Daily briefing'),
                const Text('You have 3 priority emails and 2 deadlines this week. The Northwind renewal is the most urgent — due Friday 17:00. Your calendar is free from 14:00–16:00 today. I prepared 2 drafts that need your approval.'),
                const SizedBox(height: 12),
                Row(children: [
                  _stat(c, '128', 'Emails processed'),
                  _stat(c, '9', 'Tasks extracted'),
                  _stat(c, '3', 'Deadlines'),
                  _stat(c, '${appState.approvals.length}', 'Awaiting'),
                ]),
              ]),
            ),
            MCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Label("Today's schedule"),
                for (final e in const [('10:00', 'Design review'), ('13:00', 'Client call — Northwind'), ('16:30', '1:1 with Maya')])
                  Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [SizedBox(width: 50, child: Text(e.$1, style: const TextStyle(fontWeight: FontWeight.w700))), Expanded(child: Text(e.$2))])),
              ]),
            ),
            flexL: 2,
          ),
          const SizedBox(height: 14),
          TwoCol(
            MCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Label('Priority emails'),
                for (var i = 0; i < 3; i++) MailTile(seedMails[i], onTap: () => appState.openMailAt(i)),
              ]),
            ),
            MCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Label('Needs your approval'),
                const ApprovalList(),
                const SizedBox(height: 10),
                const Label('Due soon'),
                for (final t in appState.tasks.take(3)) TaskTile(t),
              ]),
            ),
            flexL: 6,
            flexR: 5,
          ),
        ]);
      });

  Widget _stat(MM c, String v, String l) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: c.s2, borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Text(l, style: TextStyle(fontSize: 11, color: c.mu)),
          ]),
        ),
      );
}

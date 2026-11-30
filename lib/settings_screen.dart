import 'package:mailmind/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/common.dart';


class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _s = <(String, String, bool)>[
    ('Gmail', 'Connected · read, draft, send (with approval)', true),
    ('Google Calendar', 'Connected · read & create events (with approval)', true),
    ('Require approval to send emails', 'Always ask before sending', true),
    ('Require approval for invitations', 'Always ask for meeting changes', true),
    ('Voice commands', 'Microphone enabled for the assistant', true),
    ('Notifications', 'Deadline reminders & priority alerts', true),
    ('Auto-archive newsletters', 'Move informational emails out of the inbox', false),
  ];

  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);
        return Column(children: [
          const PageHeader('Settings'),
          Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: MCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Label('Integrations & permissions'),
                  for (var i = 0; i < _s.length; i++)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_s[i].$1, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(_s[i].$2, style: TextStyle(fontSize: 12, color: c.mu)),
                      value: _s[i].$3,
                      onChanged: (v) => setState(() => _s[i] = (_s[i].$1, _s[i].$2, v)),
                    ),
              const SizedBox(height: 24),

SizedBox(
  width: double.infinity,
  child: OutlinedButton.icon(
    icon: const Icon(Icons.logout, color: Colors.red),
    label: const Text(
      'Logout from MailMind',
      style: TextStyle(color: Colors.red),
    ),
    onPressed: () async {
      await AuthService().signOut();
    },
  ),
),]),
              ),
            ),
          ),
        ]);
      });
}

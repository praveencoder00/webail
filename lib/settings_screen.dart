
import 'package:flutter/material.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/common.dart';
import 'package:mailmind/services/auth_service.dart';
import 'package:mailmind/services/gmail_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String gmailEmail = 'shasibusan.17@gmail.com';

  bool gmailConnected = false;
  bool checking = false;
  bool connecting = false;

  final _s = <(String, String, bool)>[
    (
      'Require approval to send emails',
      'Always ask before sending',
      true
    ),
    (
      'Require approval for invitations',
      'Always ask before meeting changes',
      true
    ),
    (
      'Voice commands',
      'Microphone enabled for the assistant',
      true
    ),
    (
      'Notifications',
      'Deadline reminders and priority alerts',
      true
    ),
    (
      'Auto-archive newsletters',
      'Move informational emails out of inbox',
      false
    ),
  ];

  @override
  void initState() {
    super.initState();
    _checkGmail();
  }

  Future<void> _checkGmail() async {
    setState(() => checking = true);

    try {
      final connected =
          await GmailService.checkConnection(gmailEmail);

      if (mounted) {
        setState(() => gmailConnected = connected);
      }
    } catch (e) {
      if (mounted) {
        setState(() => gmailConnected = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gmail status error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => checking = false);
      }
    }
  }

  Future<void> _connectGmail() async {
    setState(() => connecting = true);

    try {
      await GmailService.connectGmail();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Complete Google sign-in, return to MailMind, and refresh Gmail status.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gmail connection error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => connecting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);

        return Column(
          children: [
            const PageHeader('Settings'),
            Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: MCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Label('Integrations & permissions'),

                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.email_outlined),
                        title: const Text(
                          'Gmail',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          checking
                              ? 'Checking connection...'
                              : gmailConnected
                                  ? 'Connected · Read emails'
                                  : 'Not connected',
                          style: TextStyle(
                            fontSize: 12,
                            color: c.mu,
                          ),
                        ),
                        trailing: checking
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                gmailConnected
                                    ? Icons.check_circle
                                    : Icons.link,
                                color: gmailConnected
                                    ? Colors.green
                                    : null,
                              ),
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: connecting
                                  ? null
                                  : _connectGmail,
                              child: Text(
                                connecting
                                    ? 'Opening...'
                                    : gmailConnected
                                        ? 'Reconnect Gmail'
                                        : 'Connect Gmail',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Refresh Gmail status',
                            onPressed:
                                checking ? null : _checkGmail,
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ),

                      const Divider(height: 28),

                      const Text(
                        'Google Calendar',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Google Calendar API connected in backend · 14 events verified. This demo screen uses sample events.',
                        style: TextStyle(
                          fontSize: 12,
                          color: c.mu,
                        ),
                      ),

                      const SizedBox(height: 20),

                      for (var i = 0; i < _s.length; i++)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            _s[i].$1,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            _s[i].$2,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.mu,
                            ),
                          ),
                          value: _s[i].$3,
                          onChanged: (v) {
                            setState(() {
                              _s[i] = (
                                _s[i].$1,
                                _s[i].$2,
                                v
                              );
                            });
                          },
                        ),

                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(
                            Icons.logout,
                            color: Colors.red,
                          ),
                          label: const Text(
                            'Logout from MailMind',
                            style: TextStyle(color: Colors.red),
                          ),
                          onPressed: () async {
                            await AuthService().signOut();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      });
}

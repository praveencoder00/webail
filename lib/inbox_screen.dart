
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/common.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  static const String email = 'shasibusan.17@gmail.com';
  static const String baseUrl = 'http://127.0.0.1:8000';

  List<Map<String, dynamic>> messages = [];

  Map<String, dynamic>? selectedDetails;

  int selectedIndex = 0;
  int detailRequestVersion = 0;

  bool loading = false;
  bool detailLoading = false;

  String? error;
  String? detailError;

  @override
  void initState() {
    super.initState();
    fetchEmails();
  }

  Future<void> fetchEmails() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final uri = Uri.parse('$baseUrl/api/gmail/inbox')
          .replace(queryParameters: {'email': email});

      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        throw Exception('Server error: ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (data['success'] != true) {
        throw Exception(data['message'] ?? 'Could not load emails');
      }

      final fetched = (data['messages'] as List<dynamic>? ?? [])
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        messages = fetched;
        selectedIndex = 0;
        selectedDetails = null;
        detailError = null;
      });

      if (fetched.isNotEmpty) {
        loadEmailDetails(fetched[0], 0);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e.toString());
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> loadEmailDetails(
    Map<String, dynamic> mail,
    int index,
  ) async {
    final messageId = mail['id']?.toString();

    if (messageId == null || messageId.isEmpty) {
      setState(() {
        selectedDetails = null;
        detailLoading = false;
        detailError = 'This email has no message ID.';
      });
      return;
    }

    final requestVersion = ++detailRequestVersion;

    setState(() {
      selectedIndex = index;
      selectedDetails = null;
      detailLoading = true;
      detailError = null;
    });

    try {
      final uri = Uri.parse(
        '$baseUrl/api/gmail/message/${Uri.encodeComponent(messageId)}',
      ).replace(
        queryParameters: {'email': email},
      );

      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        throw Exception(
          'Could not load email details (${response.statusCode})',
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (data['success'] != true || data['message'] == null) {
        throw Exception('Invalid email details response.');
      }

      final details = Map<String, dynamic>.from(data['message']);

      if (!mounted || requestVersion != detailRequestVersion) return;

      setState(() {
        selectedDetails = details;
        detailLoading = false;
      });
    } catch (e) {
      if (!mounted || requestVersion != detailRequestVersion) return;

      setState(() {
        detailLoading = false;
        detailError = e.toString();
      });
    }
  }

  String getDate(String? value) {
    if (value == null || value.isEmpty) {
      return 'Date unavailable';
    }

    try {
      final date = DateTime.parse(value).toLocal();

      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return value;
    }
  }

  Widget buildEmailList(BuildContext context, dynamic c) {
    return MCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Label('Your Gmail messages'),
          const SizedBox(height: 10),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: messages.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final mail = messages[index];
              final sender = (mail['from'] ?? 'G').toString();
              final isSelected = selectedIndex == index;

              return Material(
                color: isSelected ? c.s2 : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(
                      sender.isNotEmpty
                          ? sender.substring(0, 1).toUpperCase()
                          : 'G',
                    ),
                  ),
                  title: Text(
                    mail['subject']?.toString() ?? '(No subject)',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: Text(
                    '$sender\n${getDate(mail['date']?.toString())}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.mu, fontSize: 11),
                  ),
                  isThreeLine: true,
                  onTap: () => loadEmailDetails(mail, index),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget buildEmailDetails(
    Map<String, dynamic>? selected,
    dynamic c,
  ) {
    if (selected == null) {
      return const MCard(child: Text('Select an email'));
    }

    final details = selectedDetails;

    return MCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Label('EMAIL DETAILS'),
          const SizedBox(height: 12),

          Text(
            details?['subject']?.toString() ??
                selected['subject']?.toString() ??
                '(No subject)',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 14),

          Text(
            'From: ${details?['from'] ?? selected['from'] ?? 'Unknown'}',
            style: TextStyle(color: c.mu, fontSize: 13),
          ),

          if (details?['to'] != null &&
              details!['to'].toString().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'To: ${details['to']}',
              style: TextStyle(color: c.mu, fontSize: 12),
            ),
          ],

          const SizedBox(height: 6),

          Text(
            'Date: ${getDate((details?['date'] ?? selected['date'])?.toString())}',
            style: TextStyle(color: c.mu, fontSize: 12),
          ),

          const Divider(height: 28),

          if (detailLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (detailError != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  detailError!,
                  style: const TextStyle(color: Colors.red),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => loadEmailDetails(
                    selected,
                    selectedIndex,
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            )
          else if (details != null) ...[
            const Text(
              'EMAIL CONTENT',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            SelectableText(
              details['body_text']?.toString().trim().isNotEmpty == true
                  ? details['body_text'].toString()
                  : 'No readable email content found.',
              style: TextStyle(
                color: c.mu,
                height: 1.6,
                fontSize: 13,
              ),
            ),
          ] else ...[
            const Text('Select an email to view its full content.'),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);

        final selected = messages.isNotEmpty &&
                selectedIndex < messages.length
            ? messages[selectedIndex]
            : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader('Inbox intelligence'),

            Row(
              children: [
                Expanded(
                  child: Text(
                    '${messages.length} Gmail messages',
                    style: TextStyle(color: c.mu, fontSize: 13),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: loading ? null : fetchEmails,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Refresh'),
                ),
              ],
            ),

            const SizedBox(height: 14),

            if (loading && messages.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (error != null && messages.isEmpty)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 40,
                    ),
                    const SizedBox(height: 12),
                    const Text('Unable to load Gmail messages'),
                    const SizedBox(height: 8),
                    Text(
                      error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.mu),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: fetchEmails,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              )
            else if (messages.isEmpty)
              const Center(child: Text('No Gmail messages found.'))
            else
              TwoCol(
                buildEmailList(context, c),
                buildEmailDetails(selected, c),
                flexL: 5,
                flexR: 7,
              ),
          ],
        );
      });
}

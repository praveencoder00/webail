import 'package:flutter/material.dart';
import 'package:mailmind/activity_screen.dart';
import 'package:mailmind/app_state.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/calendar_screen.dart';
import 'package:mailmind/common.dart';
import 'package:mailmind/inbox_screen.dart';
import 'package:mailmind/overview_screen.dart';
import 'package:mailmind/settings_screen.dart';
import 'package:mailmind/tasks_screen.dart';


const _items = [
  (Icons.dashboard_outlined, 'Overview'),
  (Icons.mail_outline, 'Inbox'),
  (Icons.check_circle_outline, 'Tasks'),
  (Icons.calendar_month_outlined, 'Calendar'),
  (Icons.timeline, 'Activity'),
  (Icons.settings_outlined, 'Settings'),
];

Widget _page(int i) => switch (i) {
      0 => const OverviewScreen(),
      1 => const InboxScreen(),
      2 => const TasksScreen(),
      3 => const CalendarScreen(),
      4 => const ActivityScreen(),
      _ => const SettingsScreen(),
    };

/// Sidebar on desktop, bottom navigation bar on mobile.
class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);
        final body = SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: _page(appState.tab)));
        return LayoutBuilder(builder: (_, k) {
          if (k.maxWidth >= 860) {
            return Scaffold(
              body: Row(children: [
                Container(
                  width: 220,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: c.s1, border: Border(right: BorderSide(color: c.bd))),
                  child: SafeArea(
                    child: Column(children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(10, 8, 10, 18),
                        child: Row(children: [
                          CircleAvatar(radius: 11, backgroundColor: MM.ac),
                          SizedBox(width: 9),
                          Text('MailMind', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                      for (var i = 0; i < _items.length; i++)
                        ListTile(
                          dense: true,
                          selected: appState.tab == i,
                          selectedTileColor: c.s2,
                          selectedColor: c.tx,
                          iconColor: c.mu,
                          textColor: c.mu,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          leading: Icon(_items[i].$1, size: 20),
                          title: Text(_items[i].$2),
                          trailing: i == 4 && appState.approvals.isNotEmpty ? Tag('${appState.approvals.length}', color: MM.ac) : null,
                          onTap: () => appState.setTab(i),
                        ),
                    ]),
                  ),
                ),
                Expanded(child: body),
              ]),
            );
          }
          return Scaffold(
            body: body,
            bottomNavigationBar: NavigationBar(
              selectedIndex: appState.tab,
              labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
              onDestinationSelected: appState.setTab,
              destinations: [for (final e in _items) NavigationDestination(icon: Icon(e.$1), label: e.$2)],
            ),
          );
        });
      });
}

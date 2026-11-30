import 'package:flutter/material.dart';
import 'package:mailmind/models.dart';


/// Single shared app state (theme, agent pause, tasks, approvals, activity log).
class AppState extends ChangeNotifier {
  ThemeMode mode = ThemeMode.dark;
  bool paused = false;
  int tab = 0;
  int openMail = 0;

  final tasks = <TaskItem>[
    TaskItem('Countersign Northwind renewal', 'Priya Nair', 'Fri', Level.high),
    TaskItem('Pay Cloudly invoice #4821', 'Billing', 'Mon', Level.medium),
    TaskItem('Send roadmap notes to Maya', 'Maya Chen', 'Yesterday', Level.medium, overdue: true),
    TaskItem('Book venue for offsite', 'Daniel Okafor', 'Next week', Level.low, done: true),
  ];
  final approvals = <Approval>[
    Approval('Send reply to Priya Nair', 'Draft ready · 2 sentences'),
    Approval('Create meeting "Sync" Fri 10:00 with Daniel', 'Invite will be sent to 1 attendee'),
  ];
  final activity = <Activity>[
    Activity('09:42', 'Email detected', 'Contract renewal from Northwind'),
    Activity('09:42', 'Priority assigned', 'High — deadline Friday 17:00'),
    Activity('09:43', 'Task extracted', 'Countersign Northwind renewal'),
    Activity('09:43', 'Calendar checked', 'No conflicts before Friday'),
    Activity('09:44', 'Draft prepared', 'Reply to Priya Nair'),
    Activity('09:44', 'Approval requested', 'Send reply to Priya Nair', waiting: true),
  ];

  String _now() {
    final n = DateTime.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  void toggleTheme() { mode = mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark; notifyListeners(); }
  void togglePause() { paused = !paused; notifyListeners(); }
  void setTab(int i) { tab = i; notifyListeners(); }
  void openMailAt(int i) { openMail = i; tab = 1; notifyListeners(); }
  void toggleTask(TaskItem t) { t.done = !t.done; log(t.done ? 'Task completed' : 'Task reopened', t.title); notifyListeners(); }
  void addTask(String title) { tasks.add(TaskItem(title, 'Manual', 'Today', Level.medium)); log('Task created', title); notifyListeners(); }
  void addApproval(String t, String d) { approvals.add(Approval(t, d)); notifyListeners(); }
  void log(String title, String detail, {bool waiting = false}) { activity.add(Activity(_now(), title, detail, waiting: waiting)); notifyListeners(); }
  void resolve(Approval a, bool ok) {
    approvals.remove(a);
    log(ok ? 'Demo action approved' : 'Action rejected', a.title);
  }
}

final appState = AppState();

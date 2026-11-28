enum Level { high, medium, low }

class Mail {
  final String from, subject, summary, category, deadline, next, body, draft;
  final Level level;
  final bool needsReply;
  const Mail({required this.from, required this.subject, required this.summary, required this.category, required this.level, required this.needsReply, required this.deadline, required this.next, required this.body, this.draft = ''});
}

class TaskItem {
  String title, source, due;
  Level level;
  bool done, overdue;
  TaskItem(this.title, this.source, this.due, this.level, {this.done = false, this.overdue = false});
}

class Approval {
  final String title, detail;
  Approval(this.title, this.detail);
}

class Activity {
  final String time, title, detail;
  final bool waiting;
  Activity(this.time, this.title, this.detail, {this.waiting = false});
}

const filters = ['All', 'Priority', 'Needs Reply', 'Action Required', 'Meetings', 'Waiting for Response', 'Informational', 'Archived'];

const seedMails = <Mail>[
  Mail(from: 'Priya Nair · Northwind', subject: 'Contract renewal — signature needed by Friday', summary: 'Northwind needs the signed renewal by Fri 5 PM or pricing reverts.', category: 'Priority', level: Level.high, needsReply: true, deadline: 'Fri, 5:00 PM', next: 'Sign & reply', body: 'Hi, attached is the renewal. Please countersign by Friday 5 PM so the current pricing holds. Happy to jump on a call if anything is unclear.', draft: "Hi Priya,\n\nThanks for sending this over. I'll countersign before Friday 5 PM and send it back tomorrow.\n\nBest,\nAlex"),
  Mail(from: 'Daniel Okafor', subject: "Can we move Thursday's sync?", summary: 'Daniel asks to shift the Thursday sync; offers Fri 10:00 or Mon 14:00.', category: 'Meetings', level: Level.medium, needsReply: true, deadline: '—', next: 'Propose Fri 10:00', body: 'Something came up Thursday. Could we do Friday 10:00 or Monday 14:00 instead?', draft: "Hi Daniel,\n\nFriday 10:00 works well for me. I'll send an updated invite once you confirm.\n\nBest,\nAlex"),
  Mail(from: 'Billing · Cloudly', subject: 'Invoice #4821 due in 3 days', summary: 'Invoice of \$240 is due Monday. Auto-pay is not enabled.', category: 'Action Required', level: Level.medium, needsReply: false, deadline: 'Mon', next: 'Create payment task', body: 'Your invoice #4821 for \$240.00 is due Monday.'),
  Mail(from: 'Maya Chen', subject: 'Re: Q4 roadmap feedback', summary: 'Maya is waiting on your comments on the roadmap deck.', category: 'Waiting for Response', level: Level.low, needsReply: false, deadline: '—', next: 'Follow up in 2 days', body: "Thanks for the deck. I'll review and share notes by midweek."),
  Mail(from: 'Product Weekly', subject: 'This week in product', summary: 'Newsletter — no action required.', category: 'Informational', level: Level.low, needsReply: false, deadline: '—', next: 'Archive', body: 'Top stories this week…'),
];

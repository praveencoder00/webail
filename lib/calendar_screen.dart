import 'package:flutter/material.dart';
import 'package:mailmind/app_state.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/common.dart';

class _DemoEvent {
  String title;
  TimeOfDay start;
  int minutes;
  String person;
  _DemoEvent(this.title, this.start, this.minutes, this.person);
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  int dayOffset = 0;
  bool listView = false;
  final List<_DemoEvent> events = [
    _DemoEvent('Design review', const TimeOfDay(hour: 10, minute: 0), 60, 'Product team'),
    _DemoEvent('Client call — Northwind', const TimeOfDay(hour: 13, minute: 0), 90, 'Priya Nair'),
    _DemoEvent('Sync with Daniel', const TimeOfDay(hour: 13, minute: 30), 60, 'Daniel Okafor'),
    _DemoEvent('1:1 with Maya', const TimeOfDay(hour: 16, minute: 30), 50, 'Maya Chen'),
  ];

  DateTime get selectedDate => DateTime.now().add(Duration(days: dayOffset));
  String get dateLabel {
    final d = selectedDate;
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${weekdays[d.weekday - 1]}, ${d.day} ${months[d.month - 1]} ${d.year}';
  }
  String _time(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _addEvent() async {
    final title = TextEditingController();
    final person = TextEditingController(text: 'Personal');
    TimeOfDay start = const TimeOfDay(hour: 11, minute: 0);
    final result = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
      title: const Text('Add demo event'),
      content: SizedBox(width: 360, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: title, autofocus: true, decoration: const InputDecoration(labelText: 'Event title')),
        const SizedBox(height: 12),
        TextField(controller: person, decoration: const InputDecoration(labelText: 'Person / calendar')),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: () async { final t = await showTimePicker(context: ctx, initialTime: start); if (t != null) setDialog(() => start = t); }, icon: const Icon(Icons.schedule), label: Text('Start time: ${_time(start)}')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add event'))],
    )));
    if (result == true && title.text.trim().isNotEmpty) {
      setState(() => events.add(_DemoEvent(title.text.trim(), start, 60, person.text.trim().isEmpty ? 'Personal' : person.text.trim())));
      appState.log('Demo event added', title.text.trim());
      if (mounted) toast(context, 'Event added to this demo calendar');
    }
    title.dispose(); person.dispose();
  }

  void _showEvent(_DemoEvent e) {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text(e.title),
      content: Text('${dateLabel}\n${_time(e.start)} · ${e.minutes} minutes\n${e.person}\n\nSample event stored locally for this demo.'),
      actions: [TextButton(onPressed: () { setState(() => events.remove(e)); Navigator.pop(ctx); appState.log('Demo event removed', e.title); }, child: const Text('Remove')), FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
    ));
  }

  @override
  Widget build(BuildContext context) => Observe((context) {
    final c = MM.of(context);
    final sorted = [...events]..sort((a, b) => (a.start.hour * 60 + a.start.minute).compareTo(b.start.hour * 60 + b.start.minute));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const PageHeader('Calendar'),
      MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconButton(tooltip: 'Previous day', onPressed: () => setState(() => dayOffset--), icon: const Icon(Icons.chevron_left)),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(dayOffset == 0 ? 'Today' : dateLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)), Text(dateLabel, style: TextStyle(color: c.mu, fontSize: 12))])),
          IconButton(tooltip: 'Next day', onPressed: () => setState(() => dayOffset++), icon: const Icon(Icons.chevron_right)),
          SegmentedButton<bool>(segments: const [ButtonSegment(value: false, icon: Icon(Icons.view_agenda_outlined)), ButtonSegment(value: true, icon: Icon(Icons.list))], selected: {listView}, onSelectionChanged: (v) => setState(() => listView = v.first)),
          const SizedBox(width: 8),
          FilledButton.icon(onPressed: _addEvent, icon: const Icon(Icons.add, size: 18), label: const Text('Add event')),
        ]),
        const SizedBox(height: 10),
        Container(width: double.infinity, padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: c.s2, borderRadius: BorderRadius.circular(10)), child: const Text('DEMO CALENDAR · Sample events are stored locally. Google Calendar API is connected in the backend, but this screen is not yet syncing live events.', style: TextStyle(fontSize: 11))),
        const SizedBox(height: 14),
        if (listView) ...[
          if (sorted.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('No events for this day.')),
          for (final e in sorted) ListTile(leading: const Icon(Icons.event), title: Text(e.title), subtitle: Text('${_time(e.start)} · ${e.minutes} min · ${e.person}'), trailing: const Icon(Icons.chevron_right), onTap: () => _showEvent(e)),
        ] else ...[
          for (var h = 8; h <= 19; h++)
            SizedBox(height: 54, child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 58, child: Padding(padding: const EdgeInsets.only(top: 4), child: Text('${h.toString().padLeft(2, '0')}:00', style: TextStyle(color: c.mu, fontSize: 11)))),
              Expanded(child: Container(height: 54, decoration: BoxDecoration(border: Border(top: BorderSide(color: c.bd))), child: Stack(clipBehavior: Clip.none, children: [
                for (final e in sorted.where((e) => e.start.hour == h))
                  Positioned(left: 4, right: 4, top: 2, height: 47, child: InkWell(onTap: () => _showEvent(e), borderRadius: BorderRadius.circular(8), child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: MM.ac.withAlpha(35), borderRadius: BorderRadius.circular(8), border: const Border(left: BorderSide(color: MM.ac, width: 3))), child: Text('${_time(e.start)}  ${e.title}', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))))),
              ]))),
            ])),
        ],
      ])),
      const SizedBox(height: 14),
      TwoCol(
        MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Label('AI SCHEDULING INSIGHT'), const Text('A possible overlap appears around 13:30 between the Northwind call and Daniel sync. Review the timing before confirming.'), const SizedBox(height: 10), FilledButton(onPressed: () { appState.addApproval('Review schedule: resolve 13:30 overlap', 'Check Northwind call and Daniel sync before sending an invite'); appState.log('Scheduling suggestion created', 'Resolve possible 13:30 overlap', waiting: true); toast(context, 'Schedule review added to approvals'); }, child: const Text('Request schedule review'))])),
        MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Label('SAFETY'), Text('MailMind prepares calendar changes for your review. No invitation is sent from this demo screen.', style: TextStyle(color: c.mu, fontSize: 12))])),
      ),
    ]);
  });
}

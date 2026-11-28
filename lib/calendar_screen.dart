import 'package:flutter/material.dart';
import 'package:mailmind/app_state.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/common.dart';


enum _Kind { normal, conflict, free }

class _Ev {
  final double start, hours;
  final String title;
  final _Kind kind;
  const _Ev(this.start, this.hours, this.title, this.kind);
}

const _events = [
  _Ev(10, 1, 'Design review', _Kind.normal),
  _Ev(13, 1.5, 'Client call — Northwind', _Kind.normal),
  _Ev(13.5, 1, 'Sync with Daniel (conflict)', _Kind.conflict),
  _Ev(15, 1.5, 'Free · suggested slot for Daniel', _Kind.free),
  _Ev(16.5, .8, '1:1 with Maya', _Kind.normal),
];

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});
  static const _rowH = 56.0;

  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);
        final hours = [for (var h = 9; h <= 17; h++) h];
        Color col(_Kind k) => switch (k) { _Kind.normal => MM.ac, _Kind.conflict => MM.er, _Kind.free => MM.ok };
        return Column(children: [
          const PageHeader('Calendar'),
          TwoCol(
            MCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Label('Today'),
                SizedBox(
                  height: hours.length * _rowH,
                  child: Stack(children: [
                    Column(children: [
                      for (final h in hours)
                        Container(
                          height: _rowH,
                          decoration: BoxDecoration(border: Border(top: BorderSide(color: c.bd))),
                          alignment: Alignment.topLeft,
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('$h:00', style: TextStyle(fontSize: 12, color: c.mu)),
                        ),
                    ]),
                    for (final e in _events)
                      Positioned(
                        top: (e.start - 9) * _rowH,
                        left: 54,
                        right: 4,
                        height: e.hours * _rowH - 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: col(e.kind).withAlpha(45),
                            borderRadius: BorderRadius.circular(10),
                            border: Border(left: BorderSide(color: col(e.kind), width: 3)),
                          ),
                          child: Text(e.title, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                        ),
                      ),
                  ]),
                ),
              ]),
            ),
            MCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Label('AI suggestion'),
                const Text.rich(TextSpan(children: [
                  TextSpan(text: "Conflict at 13:30 with Daniel's request. Best free slot: "),
                  TextSpan(text: 'Fri 10:00', style: TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: '.'),
                ])),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () {
                    appState.addApproval('Send invite: Sync, Fri 10:00', '1 attendee');
                    toast(context, 'Invite drafted — awaiting your approval');
                  },
                  child: const Text('Prepare invite'),
                ),
                const SizedBox(height: 12),
                Text('Invitations are never sent without approval.', style: TextStyle(fontSize: 12, color: c.mu)),
              ]),
            ),
            flexL: 2,
          ),
        ]);
      });
}

import 'package:flutter/material.dart';
import 'package:mailmind/app_state.dart';
import 'package:mailmind/app_theme.dart';
import 'package:mailmind/common.dart';


class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) => Observe((context) {
        final c = MM.of(context);
        final items = appState.activity.reversed.toList();
        return Column(children: [
          const PageHeader('Agent activity'),
          TwoCol(
            MCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Label('Execution timeline'),
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.only(left: 16),
                  decoration: BoxDecoration(border: Border(left: BorderSide(color: c.bd, width: 2))),
                  child: Column(children: [
                    for (final a in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Stack(clipBehavior: Clip.none, children: [
                          Positioned(left: -23, top: 5, child: Container(width: 10, height: 10, decoration: BoxDecoration(shape: BoxShape.circle, color: a.waiting ? MM.wa : MM.ok))),
                          SizedBox(
                            width: double.infinity,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(width: 8),
                                Text(a.time, style: TextStyle(fontSize: 12, color: c.mu)),
                              ]),
                              Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                                Text(a.detail, style: TextStyle(fontSize: 12, color: c.mu)),
                                Tag(a.waiting ? 'Waiting for approval' : 'Completed', color: a.waiting ? MM.wa : MM.ok),
                              ]),
                            ]),
                          ),
                        ]),
                      ),
                  ]),
                ),
              ]),
            ),
            MCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Label('Awaiting approval'), const ApprovalList()])),
            flexL: 7,
            flexR: 5,
          ),
        ]);
      });
}

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import 'shop.dart';

class WeekPlanScreen extends StatelessWidget {
  const WeekPlanScreen({super.key, required this.sub, this.initialWeek = 0});
  final Subscription sub;
  final int initialWeek;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = DateTime.now();
    final today = sub.dayIndex(now);
    final order = [for (var w = 0; w < sub.weeks.length; w++) w]..sort((a, b) => ((a - initialWeek) % sub.weeks.length).compareTo((b - initialWeek) % sub.weeks.length));
    return AppPage(title: 'Your weekly herbs', children: [
      NoteCard('New herbs every week. Where there is enough variety, a herb does not come back for ${s.gapWeeks} weeks.', color: C.mint, ink: C.green, icon: Icons.autorenew_rounded),
      const SizedBox(height: 12),
      for (final w in order) WeekCard(index: w, week: sub.weeks[w], slots: sub.slots, days: (sub.days - w * 7).clamp(0, 7), current: today != null && today ~/ 7 == w),
    ]);
  }
}

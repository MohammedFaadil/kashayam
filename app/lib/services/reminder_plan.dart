import '../data/store.dart';
import '../models/models.dart';

enum ReminderKind { cup, followUp, starts, ending }

/// One reminder that should reach the phone. Pure data, so the rules can be tested without a device.
class PlannedReminder {
  PlannedReminder(this.kind, this.when, this.title, this.body, {this.sub, this.day = 0, this.slot = 0, this.blend});
  final ReminderKind kind;
  final DateTime when;
  final String title, body;
  final Subscription? sub;
  final int day, slot;
  final Blend? blend;
  String get payload => sub == null ? '' : '${sub!.id}|$day|$slot';
  bool get isCup => kind == ReminderKind.cup || kind == ReminderKind.followUp;
}

const kFollowUpMinutes = 45;

/// Every reminder due after [now] in the next [daysAhead] days, soonest first.
List<PlannedReminder> planReminders(AppState s, DateTime now, {int daysAhead = 14}) {
  final out = <PlannedReminder>[];
  if (!s.remindersOn) return out;
  for (final sub in s.subs.where((x) => x.startDate != null)) {
    final end = sub.endDate!;
    final last = DateTime(now.year, now.month, now.day + daysAhead - 1);
    for (var offset = 0; offset < daysAhead; offset++) {
      final date = DateTime(now.year, now.month, now.day + offset);
      final day = sub.dayIndex(date);
      if (day == null) continue;
      for (var c = 0; c < sub.cups; c++) {
        final slot = sub.slots[c];
        if (!slot.enabled || s.checkIn(sub, day, c) != null) continue;
        final blend = s.blend(sub.blendFor(day, c));
        if (s.conflicts(blend)) continue; // never remind someone to drink what their safety answers now rule out
        final when = DateTime(date.year, date.month, date.day, slot.minutes ~/ 60, slot.minutes % 60);
        final name = blend == null ? 'Your Kashayam' : s.blendName(blend);
        if (when.isAfter(now)) {
          out.add(PlannedReminder(ReminderKind.cup, when, 'Time for your ${slot.meal.periodKey} cup 🌿', '$name · ${s.timingText(blend, slot.meal)}', sub: sub, day: day, slot: c, blend: blend));
        }
        final nudge = when.add(const Duration(minutes: kFollowUpMinutes));
        if (s.followUp && nudge.isAfter(now) && nudge.day == when.day) {
          out.add(PlannedReminder(ReminderKind.followUp, nudge, 'Did you have your ${slot.meal.periodKey} cup?', '$name is not logged yet. Tap to mark it.', sub: sub, day: day, slot: c, blend: blend));
        }
      }
    }
    if (s.planAlerts) {
      final firstCup = sub.slots.map((c) => c.minutes).reduce((a, b) => a < b ? a : b);
      final startEve = DateTime(sub.startDate!.year, sub.startDate!.month, sub.startDate!.day - 1, 20);
      if (startEve.isAfter(now) && !startEve.isAfter(last)) {
        out.add(PlannedReminder(ReminderKind.starts, startEve, 'Your routine starts tomorrow 🌱', 'Keep your box handy. First cup at ${CupSlot(sub.slots.first.meal, minutes: firstCup).timeText}.', sub: sub));
      }
      final soon = DateTime(end.year, end.month, end.day - 3, 10);
      if (soon.isAfter(now) && !soon.isAfter(last)) {
        out.add(PlannedReminder(ReminderKind.ending, soon, 'Your box ends in 3 days 📦', 'Order your next box so your routine continues without a gap.', sub: sub));
      }
    }
  }
  out.sort((a, b) => a.when.compareTo(b.when));
  return out;
}

String relativeTime(DateTime when, DateTime now) {
  final d = when.difference(now);
  if (d.inMinutes < 1) return 'now';
  if (d.inMinutes < 60) return 'in ${d.inMinutes} min';
  if (d.inHours < 24) {
    final m = d.inMinutes % 60;
    return 'in ${d.inHours} h${m == 0 ? '' : ' $m min'}';
  }
  final days = DateTime(when.year, when.month, when.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  return days == 1 ? 'tomorrow' : 'in $days days';
}

String clockText(DateTime t) => CupSlot(MealTime.beforeBreakfast, minutes: t.hour * 60 + t.minute).timeText;

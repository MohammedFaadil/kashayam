import 'dart:math';

import 'package:flutter/material.dart';

import '../core/meal_card.dart';
import '../core/progress.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import 'herbs.dart';
import 'milestones.dart';
import 'profile.dart';

/// One routine day with how its cups were logged.
class DayLog {
  DayLog(this.index, this.date, this.done, this.skipped, this.cups, this.past, this.today);
  final int index, done, skipped, cups;
  final DateTime date;
  final bool past, today;
  bool get full => done == cups;
}

List<DayLog> dayLogs(AppState s, Subscription sub, DateTime now) {
  final today = Subscription.dateOnly(now);
  final out = <DayLog>[];
  var d = sub.startDate!;
  for (var i = 0; i < sub.days; d = Subscription.addDays(d, 1)) {
    if (sub.isPaused(d)) continue;
    var done = 0, skipped = 0;
    for (var c = 0; c < sub.cups; c++) {
      final status = s.checkIn(sub, i, c)?.status;
      if (status == CheckStatus.done) done++;
      if (status == CheckStatus.skipped) skipped++;
    }
    out.add(DayLog(i, d, done, skipped, sub.cups, d.isBefore(today), d == today));
    i++;
  }
  return out;
}

/// Longest run of days on which every cup was done.
int bestStreak(List<DayLog> days) {
  var best = 0, run = 0;
  for (final d in days) {
    run = d.full ? run + 1 : 0;
    best = max(best, run);
  }
  return best;
}

const _skippedColor = Color(0xFFF2B233);
const _missedColor = Color(0xFFE06A5F);
const _partColor = Color(0xFF93C9AC);
const _comingColor = Color(0xFFD5E2DA);

/// One colour for each day of the plan, for [DayDial].
List<Color> dialTicks(List<DayLog> days) => [
      for (final d in days)
        d.full ? C.green : (d.done > 0 ? _partColor : (d.past ? (d.skipped > 0 ? _skippedColor : _missedColor) : (d.today ? C.ink : _comingColor)))
    ];

/// "November 2026", "November – December 2026" or "December 2026 – January 2027".
String monthSpan(DateTime from, DateTime to) {
  if (from.year != to.year) return '${monthName(from.month)} ${from.year} – ${monthName(to.month)} ${to.year}';
  return from.month == to.month ? '${monthName(from.month)} ${from.year}' : '${monthName(from.month)} – ${monthName(to.month)} ${from.year}';
}

String _shortMonth(DateTime d) => monthName(d.month).substring(0, 3);

String _dayMonth(DateTime d) => '${d.day} ${_shortMonth(d)}';

/// The dates of the longest run of full days, such as "23 – 25 Nov".
String bestRunDates(List<DayLog> days) {
  var best = 0, run = 0, end = -1;
  for (var i = 0; i < days.length; i++) {
    run = days[i].full ? run + 1 : 0;
    if (run > best) {
      best = run;
      end = i;
    }
  }
  if (best == 0) return 'Not started yet';
  final a = days[end - best + 1].date, b = days[end].date;
  if (best == 1) return 'On ${_dayMonth(a)}';
  return a.month == b.month ? '${a.day} – ${_dayMonth(b)}' : '${_dayMonth(a)} – ${_dayMonth(b)}';
}

/// Small leaf-shaped marks for the last seven days: filled green when every cup was done.
class RecentDays extends StatelessWidget {
  const RecentDays(this.days, {super.key, this.size = 13});
  final List<DayLog> days;
  final double size;
  @override
  Widget build(BuildContext context) {
    final reached = days.where((d) => d.past || d.today).toList();
    final recent = reached.skip(max(0, reached.length - 7)).toList();
    return Semantics(
      label: '${recent.where((d) => d.full).length} of the last ${recent.length} days with every cup done',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 7; i++)
            Container(
              width: size,
              height: size,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                borderRadius: leafCorners(size),
                color: i >= recent.length ? Colors.white.withValues(alpha: .6) : (recent[i].full ? C.green : (recent[i].done > 0 ? _partColor : Colors.white)),
              ),
            ),
        ]),
      ),
    );
  }
}

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final sub = s.activeSub ?? s.subs.where((x) => x.startDate != null).firstOrNull;
    if (sub == null) return const AppPage(title: 'Your progress', children: [NoteCard('Progress appears once your routine starts.', color: C.mint, ink: C.green)]);
    final p = s.progress(sub);
    final days = dayLogs(s, sub, DateTime.now());
    final reached = days.where((d) => d.past || d.today).toList();
    final fullDays = days.where((d) => d.full).length;
    final due = p.done + p.skipped + p.notMarked;
    final adherence = due == 0 ? 0.0 : p.done / due;
    final best = bestStreak(days);
    final allDone = s.checkins.values.where((c) => c.status == CheckStatus.done).length;
    final cheer = due == 0
        ? 'Your journey starts with the first cup.'
        : (adherence >= .85 ? 'Wonderful consistency. Keep it going!' : (adherence >= .6 ? 'You’re doing well. Keep your cups coming.' : 'Every cup counts. Start fresh with your next one.'));
    final tasted = <String>{
      for (final d in reached)
        for (var c = 0; c < sub.cups; c++)
          if (s.checkIn(sub, d.index, c)?.status == CheckStatus.done)
            if (sub.blendFor(d.index, c) case final id?) id,
    }.map(s.blend).whereType<Blend>().toList();

    final milestones = <(String, IconData, int, int)>[
      ('First cup', Icons.local_cafe_rounded, allDone, 1),
      ('3-day streak', Icons.local_fire_department_rounded, best, 3),
      ('7 full days', Icons.eco_rounded, fullDays, 7),
      ('30 cups', Icons.emoji_events_rounded, allDone, 30),
      ('15-day streak', Icons.workspace_premium_rounded, best, 15),
      ('Box complete', Icons.inventory_2_rounded, p.done, (sub.totalServings * .8).ceil()),
    ];

    const milestoneDetails = ['Log your first cup', '3 full days in a row', 'Every cup, 7 days', 'Log thirty cups', '15 full days in a row', 'Log 80% of this box'];

    return AppPage(title: 'Your progress', children: [
      // the box at a glance: every day of the plan around the dial
      AppCard(
        radius: 30,
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            Expanded(child: Text('${sub.planName} box', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(18, w8))),
            const SizedBox(width: 8),
            Pill('${p.done} of ${p.total} cups', icon: Icons.local_cafe_rounded, color: C.mint, textColor: C.green, size: 11.5),
          ]),
          const SizedBox(height: 2),
          Align(alignment: Alignment.centerLeft, child: Text(monthSpan(sub.startDate!, sub.endDate!), style: ts(12.5, w7, C.muted))),
          const SizedBox(height: 14),
          DayDial(
            ticks: dialTicks(days),
            today: days.indexWhere((d) => d.today) < 0 ? null : days.indexWhere((d) => d.today),
            size: 214,
            child: Column(mainAxisSize: MainAxisSize.min, children: [Text('DAY', style: ts(11, w8, C.muted)), Text('${reached.length}', style: ts(46, w8, C.ink, 1.02)), Text('of ${sub.days}', style: ts(13, w7, C.muted))]),
          ),
          const SizedBox(height: 6),
          Text('${_dayMonth(sub.startDate!)}  →  ${_dayMonth(sub.endDate!)}', style: ts(12, w8, C.green)),
          const SizedBox(height: 10),
          const Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 6, children: [_Key(C.green, 'All cups'), _Key(_partColor, 'Some cups'), _Key(_missedColor, 'Missed'), _Key(_comingColor, 'To come')]),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [const Icon(Icons.eco_rounded, size: 18, color: C.green), const SizedBox(width: 8), Expanded(child: Text(cheer, style: ts(12.5, w7, C.greenDark, 1.35)))]),
          ),
          const SizedBox(height: 14),
          // each state has its own shape of tile, so done and not done can never be mistaken
          Row(children: [
            _Count(p.done, 'Done', Icons.check_rounded, fill: C.green, ink: Colors.white),
            const SizedBox(width: 7),
            _Count(p.skipped, 'Skipped', Icons.skip_next_rounded, fill: const Color(0xFFFFF1C9), ink: C.butterInk),
            const SizedBox(width: 7),
            _Count(p.notMarked, 'Not marked', Icons.priority_high_rounded, fill: C.rose, ink: C.roseInk),
            const SizedBox(width: 7),
            _Count(p.pending, 'To come', Icons.schedule_rounded, fill: Colors.white, ink: const Color(0xFF7C8D84), dashed: true),
          ]),
        ]),
      ),
      const SizedBox(height: 12),
      Row(children: [
        _Tile('Streak', '${p.streak}', p.streak == 1 ? 'day' : 'days', Icons.local_fire_department_rounded, C.peach, C.peachInk, footer: RecentDays(days)),
        const SizedBox(width: 10),
        _Tile('Best streak', '$best', best == 1 ? 'day' : 'days', Icons.emoji_events_rounded, C.lavender, C.lavenderInk, caption: bestRunDates(days)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        _Tile('Full days', '$fullDays', 'of ${reached.length}', Icons.eco_rounded, C.mint, C.green, caption: 'Every cup done'),
        const SizedBox(width: 10),
        _Tile('On track', due == 0 ? '—' : '${(adherence * 100).round()}', due == 0 ? '' : '%', Icons.task_alt_rounded, C.butter, C.butterInk, caption: due == 0 ? 'Nothing due yet' : '${p.done} of $due cups due'),
      ]),
      const SectionTitle('Week by week'),
      _WeekCard(sub: sub, days: days),
      const SectionTitle('By time of day'),
      for (var c = 0; c < sub.cups; c++) _CupTimeCard(sub: sub, cup: c, days: days, done: p.slotDone[c], due: p.slotDue[c]),
      if (tasted.isNotEmpty) ...[
        SectionTitle('Kashayam you’ve had · ${tasted.length}'),
        SizedBox(height: kShelfCardHeight, child: ListView.separated(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, itemCount: tasted.length, separatorBuilder: (_, _) => const SizedBox(width: 10), itemBuilder: (_, i) => SizedBox(width: kShelfCardWidth, child: BlendPhotoCard(tasted[i])))),
      ],
      const SectionTitle('Milestones'),
      MilestoneShelf([
        for (var i = 0; i < milestones.length; i++) Milestone(milestones[i].$1, milestoneDetails[i], milestones[i].$2, min(milestones[i].$3, milestones[i].$4), milestones[i].$4),
      ]),
      const SizedBox(height: 14),
      const NoteCard('This tracks your check-ins only. It does not measure any health effect.'),
      const SizedBox(height: 10),
      SoftButton('Give feedback on your box', icon: Icons.rate_review_outlined, onTap: () => push(context, const FeedbackScreen())),
    ]);
  }
}

class _Count extends StatelessWidget {
  const _Count(this.value, this.label, this.icon, {required this.fill, required this.ink, this.dashed = false});
  final int value;
  final String label;
  final IconData icon;
  final Color fill, ink;
  final bool dashed;
  @override
  Widget build(BuildContext context) {
    final solid = fill == C.green;
    return Expanded(
      child: Semantics(
        label: '$value cups $label',
        excludeSemantics: true,
        child: CustomPaint(
          foregroundPainter: dashed ? _DashedBox(const Color(0xFFB9CAC0)) : null,
          child: Container(
            height: 96,
            padding: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(20), boxShadow: solid ? [BoxShadow(color: C.green.withValues(alpha: .4), blurRadius: 12, offset: const Offset(0, 6), spreadRadius: -4)] : null),
            child: MediaQuery.withNoTextScaling(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Container(width: 28, height: 28, decoration: BoxDecoration(color: solid ? Colors.white : (dashed ? const Color(0xFFEEF3F0) : Colors.white), shape: BoxShape.circle), child: Icon(icon, size: 18, color: solid ? C.green : ink)),
                const SizedBox(height: 4),
                FittedBox(fit: BoxFit.scaleDown, child: Text('$value', style: ts(21, w8, solid ? Colors.white : (dashed ? ink : C.ink), 1.1))),
                FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: ts(10.5, w8, ink))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBox extends CustomPainter {
  _DashedBox(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(.8), const Radius.circular(19)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = color;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBox old) => old.color != color;
}

class _Key extends StatelessWidget {
  const _Key(this.color, this.label);
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [CircleAvatar(radius: 4.5, backgroundColor: color), const SizedBox(width: 5), Text(label, style: ts(11, w6, C.muted))]);
}

/// A pastel tile with a soft leaf in the corner. All four share one height.
class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value, this.unit, this.icon, this.bg, this.ink, {this.caption, this.footer});
  final String label, value, unit;
  final IconData icon;
  final Color bg, ink;
  final String? caption;
  final Widget? footer;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          height: 134,
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(26)),
          clipBehavior: Clip.antiAlias,
          child: MediaQuery.withNoTextScaling(
            child: Stack(children: [
              Positioned(right: -14, top: -16, child: Icon(Icons.eco_rounded, size: 84, color: Colors.white.withValues(alpha: .55))),
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 12, 12, 11),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(width: 32, height: 32, decoration: BoxDecoration(color: Colors.white, borderRadius: leafCorners(32)), child: Icon(icon, size: 18, color: ink)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, w8, ink))),
                  ]),
                  const Spacer(),
                  Text.rich(TextSpan(children: [TextSpan(text: value, style: ts(31, w8, C.ink, 1.05)), TextSpan(text: unit == '%' ? '%' : ' $unit', style: ts(13, w7, C.muted))]), maxLines: 1),
                  const SizedBox(height: 5),
                  SizedBox(height: 15, child: footer ?? Text(caption ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w7, C.muted))),
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// How one cup time is going: this week's Kashayam, the share done and the last seven days.
class _CupTimeCard extends StatelessWidget {
  const _CupTimeCard({required this.sub, required this.cup, required this.days, required this.done, required this.due});
  final Subscription sub;
  final int cup, done, due;
  final List<DayLog> days;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final slot = sub.slots[cup];
    final reached = days.where((d) => d.past || d.today).toList();
    final recent = reached.skip(max(0, reached.length - 7)).toList();
    final blend = reached.isEmpty ? null : s.blend(sub.blendFor(reached.last.index, cup));
    final value = due == 0 ? 0.0 : done / due;
    return MealCard(
      meal: slot.meal,
      image: blend == null ? '' : s.blendImage(blend),
      overline: '${slot.timeText} · ${s.t(slot.meal.periodKey)}',
      title: s.t(slot.meal.key),
      detail: blend == null ? 'This week’s cup' : s.blendName(blend),
      trailing: Container(
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        padding: const EdgeInsets.all(4),
        child: ThemeRing(value: value, size: 56, stroke: 6, color: slot.meal.ink, track: slot.meal.tint, child: Text(due == 0 ? '—' : '${(value * 100).round()}%', style: ts(14, w8))),
      ),
      child: MediaQuery.withNoTextScaling(
        child: Column(children: [
              Row(children: [Expanded(child: Text('Last ${recent.length} days', style: ts(11, w8, C.muted))), Text('$done of $due cups done', style: ts(11.5, w8, slot.meal.ink))]),
              const SizedBox(height: 7),
              Row(children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: i >= recent.length
                        ? const SizedBox.shrink()
                        : Column(children: [
                            _Mark(recent[i], s.checkIn(sub, recent[i].index, cup)?.status, ringed: true),
                            const SizedBox(height: 3),
                            Text(_dayMonth(recent[i].date), maxLines: 1, softWrap: false, overflow: TextOverflow.visible, style: ts(9, w7, C.muted)),
                          ]),
                  ),
              ]),
            ]),
      ),
    );
  }
}

/// A week as a grid: one row for each cup time, one column for each day.
class _WeekCard extends StatefulWidget {
  const _WeekCard({required this.sub, required this.days});
  final Subscription sub;
  final List<DayLog> days;
  @override
  State<_WeekCard> createState() => _WeekCardState();
}

class _WeekCardState extends State<_WeekCard> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final sub = widget.sub;
    final weeks = <List<DayLog>>[for (var i = 0; i < widget.days.length; i += 7) widget.days.sublist(i, min(i + 7, widget.days.length))];
    // opens on this week, or the last one reached
    final current = weeks.lastIndexWhere((w) => w.any((d) => d.past || d.today));
    final week = (_picked ?? max(0, current)).clamp(0, weeks.length - 1);
    final days = weeks[week];
    final done = days.fold(0, (a, d) => a + d.done);

    return AppCard(
      radius: 28,
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (_, box) {
          // every week stays visible: five to a row, longer plans continue below
          final columns = min(weeks.length, 5);
          final width = ((box.maxWidth - (columns - 1) * 6) / columns).floorToDouble();
          return Wrap(spacing: 6, runSpacing: 6, children: [
            for (var w = 0; w < weeks.length; w++)
              SizedBox(
                width: width,
                height: 38,
                child: Material(
                  color: w == week ? C.green : C.bg,
                  borderRadius: BorderRadius.circular(13),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () => setState(() => _picked = w),
                    child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text('Week ${w + 1}', style: ts(11.5, w8, w == week ? Colors.white : C.muted)))),
                  ),
                ),
              ),
          ]);
        }),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            const Icon(Icons.calendar_month_rounded, size: 22, color: C.green),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(monthSpan(days.first.date, days.last.date), maxLines: 2, style: ts(14.5, w8, C.greenDark)),
                Text('${_dayMonth(days.first.date)} to ${_dayMonth(days.last.date)} · $done of ${days.length * sub.cups} cups done', style: ts(11.5, w6, C.muted)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const SizedBox(width: 38),
          for (var d = 0; d < 7; d++)
            Expanded(
              child: d >= days.length
                  ? const SizedBox.shrink()
                  : MediaQuery.withNoTextScaling(
                      child: Column(children: [
                        Text(weekdayShort(days[d].date).substring(0, 1), style: ts(10.5, w7, C.muted)),
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: days[d].today ? C.ink : Colors.transparent, shape: BoxShape.circle),
                          child: Text('${days[d].date.day}', style: ts(11.5, w8, days[d].today ? Colors.white : C.ink)),
                        ),
                        Text(_shortMonth(days[d].date), style: ts(9.5, w8, C.green)),
                      ]),
                    ),
            ),
        ]),
        for (var c = 0; c < sub.cups; c++)
          Container(
            margin: const EdgeInsets.only(top: 8),
            height: 40,
            decoration: BoxDecoration(color: sub.slots[c].meal.tint, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              SizedBox(width: 38, child: Icon(sub.slots[c].meal.icon, size: 18, color: sub.slots[c].meal.ink, semanticLabel: s.t(sub.slots[c].meal.key))),
              for (var d = 0; d < 7; d++) Expanded(child: d >= days.length ? const SizedBox.shrink() : Center(child: _Mark(days[d], s.checkIn(sub, days[d].index, c)?.status))),
            ]),
          ),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 6, children: [
          for (final e in const [(C.green, 'Done'), (_skippedColor, 'Skipped'), (_missedColor, 'Not marked'), (Color(0xFFC6D5CC), 'To come')])
            Row(mainAxisSize: MainAxisSize.min, children: [CircleAvatar(radius: 4.5, backgroundColor: e.$1), const SizedBox(width: 5), Text(e.$2, style: ts(11, w6, C.muted))]),
        ]),
      ]),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark(this.day, this.status, {this.ringed = false});
  final bool ringed; // outlines an upcoming mark on a white background
  final DayLog day;
  final CheckStatus? status;
  @override
  Widget build(BuildContext context) {
    final (fill, icon, label) = switch (status) {
      CheckStatus.done => (C.green, Icons.check_rounded, 'done'),
      CheckStatus.skipped => (_skippedColor, Icons.remove_rounded, 'skipped'),
      null => day.past ? (_missedColor, Icons.priority_high_rounded, 'not marked') : (Colors.white, null, 'to come'),
    };
    return Semantics(
      label: 'Day ${day.index + 1} $label',
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(color: fill, shape: BoxShape.circle, border: ringed && icon == null ? Border.all(color: _comingColor, width: 2) : null),
        child: icon == null ? null : Icon(icon, size: 15, color: Colors.white),
      ),
    );
  }
}

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../core/jute.dart';
import '../core/meal_card.dart';
import '../core/motion.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/reminder_plan.dart';
import 'brew.dart';
import 'home.dart';
import 'notification_screens.dart';
import 'onboarding.dart';
import 'profile.dart';
import 'progress_screen.dart';
import 'routine.dart';
import 'shop.dart';

/// The routine: today's progress, a calendar where each day's ring shows its cups, and the selected day as a timeline.
class RoutineTab extends StatefulWidget {
  const RoutineTab({super.key});
  @override
  State<RoutineTab> createState() => _RoutineTabState();
}

class _RoutineTabState extends State<RoutineTab> {
  DateTime _selected = Subscription.dateOnly(DateTime.now());
  late DateTime _month = DateTime(_selected.year, _selected.month);
  bool _weekView = false;
  String? _subId; // a past box chosen from the list, otherwise the current one
  final _dayKey = GlobalKey();
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _select(DateTime d) => setState(() {
        _selected = d;
        _month = DateTime(d.year, d.month);
      });

  /// Selects the tapped date and scrolls down to its cups.
  void _open(DateTime d) {
    _select(d);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _dayKey.currentContext;
      if (mounted && target != null) Scrollable.ensureVisible(target, duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 550), curve: Curves.easeInOutCubic);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final started = s.subs.where((x) => x.startDate != null).toList();
    final sub = started.where((x) => x.id == _subId).firstOrNull ?? s.activeSub ?? started.firstOrNull;
    if (sub == null) return _empty(context, s);

    final today = Subscription.dateOnly(DateTime.now());
    final idx = sub.dayIndex(_selected);
    final p = s.progress(sub);

    return SingleChildScrollView(padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 28), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [

        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s.t('routine'), style: ts(24, w8)), Text('${sub.planName} · ${fmtDate(sub.startDate!)} to ${fmtDate(sub.endDate!)}', style: ts(12, w6, C.muted))])),
        IconBox(Icons.notifications_active_outlined, tooltip: 'Reminders', onTap: () => push(context, const ReminderScreen())),
        const SizedBox(width: 8),
        IconBox(Icons.insights_rounded, tooltip: 'Progress', onTap: () => push(context, const InsightsScreen())),
      ]),
      if (started.length > 1) ...[
        const SizedBox(height: 10),
        ChoiceChips<Subscription>(
          options: started,
          selected: (x) => x.id == sub.id,
          label: (x) => x.state == SubState.completed ? '${x.planName} · finished' : '${x.planName} · current',
          onTap: (x) {
            _subId = x.id;
            _select(x.state == SubState.completed ? x.endDate! : today);
          },
        ),
      ],
      const SizedBox(height: 14),
      FadeSlideIn(order: 1, child: _TodayCard(sub: sub)),
      const SizedBox(height: 12),
      Row(children: [
        _Stat(Icons.local_fire_department_rounded, '${p.streak}', 'day streak', C.peach, C.peachInk),
        const SizedBox(width: 8),
        _Stat(Icons.check_circle_rounded, '${p.done}', 'cups done', C.mint, C.green),
        const SizedBox(width: 8),
        _Stat(Icons.donut_large_rounded, '${_adherence(p)}%', 'on track', C.lavender, C.lavenderInk),
      ]),
      const SizedBox(height: 14),
      FadeSlideIn(order: 2, child: _calendar(context, s, sub, today)),
      const SizedBox(height: 6),
      _DayHeader(key: _dayKey, sub: sub, date: _selected, onWeek: idx == null ? null : () => push(context, WeekPlanScreen(sub: sub, initialWeek: idx ~/ 7))),
      if (idx == null)
        NoteCard(sub.isPaused(_selected) ? 'Your routine is paused on this day. No cups are due, and your end date moved forward.' : 'No cups are scheduled on this day.', color: C.mint, ink: C.green, icon: sub.isPaused(_selected) ? Icons.pause_circle_outline_rounded : Icons.event_busy_outlined)
      else ...[
        for (var c = 0; c < sub.cups; c++) _TimelineCup(sub: sub, day: idx, slot: c, date: _selected, last: c == sub.cups - 1),
        if (_selected.isBefore(today) && List.generate(sub.cups, (c) => s.checkIn(sub, idx, c)).contains(null))
          const NoteCard('“Not marked” only means nothing was logged. Tap a cup to record whether you had it or skipped it.', color: C.butter, ink: C.butterInk),
      ],
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: SoftButton('Weekly herbs', icon: Icons.autorenew_rounded, onTap: () => push(context, WeekPlanScreen(sub: sub, initialWeek: (idx ?? 0) ~/ 7)))),
        const SizedBox(width: 8),
        Expanded(child: SoftButton('Pause / travel', icon: Icons.flight_takeoff_rounded, onTap: () => push(context, const PauseScreen()))),
      ]),
    ]));
  }

  int _adherence(Progress p) {
    final due = p.done + p.skipped + p.notMarked;
    return due == 0 ? 100 : (p.done * 100 / due).round();
  }

  Widget _calendar(BuildContext context, AppState s, Subscription sub, DateTime today) {
    final first = DateTime(_month.year, _month.month, 1);
    final count = DateTime(_month.year, _month.month + 1, 0).day;
    final monday = DateTime(_selected.year, _selected.month, _selected.day - (_selected.weekday - 1));
    final cells = <DateTime?>[
      if (_weekView)
        for (var i = 0; i < 7; i++) DateTime(monday.year, monday.month, monday.day + i)
      else ...[
        for (var i = 0; i < first.weekday - 1; i++) null,
        for (var d = 1; d <= count; d++) DateTime(_month.year, _month.month, d),
      ]
    ];
    void step(int direction) => _weekView ? _select(Subscription.addDays(_selected, 7 * direction)) : setState(() => _month = DateTime(_month.year, _month.month + direction));
    final inMonth = dayLogs(s, sub, DateTime.now()).where((d) => d.date.year == _month.year && d.date.month == _month.month).toList();
    final fullDays = inMonth.where((d) => d.full).length;
    final reachedDays = inMonth.where((d) => d.past || d.today).length;

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() > 250) step(v < 0 ? 1 : -1);
      },
      child: AppCard(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
      child: Column(children: [
        Row(children: [
          IconButton(tooltip: _weekView ? 'Previous week' : 'Previous month', onPressed: () => _weekView ? _select(Subscription.addDays(_selected, -7)) : setState(() => _month = DateTime(_month.year, _month.month - 1)), icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(child: Text('${monthName(_month.month)} ${_month.year}', textAlign: TextAlign.center, style: ts(15.5, w8))),
          IconButton(tooltip: _weekView ? 'Next week' : 'Next month', onPressed: () => _weekView ? _select(Subscription.addDays(_selected, 7)) : setState(() => _month = DateTime(_month.year, _month.month + 1)), icon: const Icon(Icons.chevron_right_rounded)),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final week in [false, true])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ChoiceChip(
                label: Text(week ? 'Week' : 'Month', style: ts(11.5, w8, _weekView == week ? Colors.white : C.muted)),
                selected: _weekView == week,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                selectedColor: C.green,
                backgroundColor: C.bg,
                side: BorderSide.none,
                onSelected: (_) => setState(() => _weekView = week),
              ),
            ),
          if (_selected != today) TextButton(onPressed: () {
            _subId = null;
            _select(today);
          }, child: Text('Today', style: ts(12, w8, C.green))),
        ]),
        const SizedBox(height: 6),
        Row(children: [for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S']) Expanded(child: Center(child: Text(d, style: ts(11, w8, C.muted))))]),
        const SizedBox(height: 4),
        GridView.count(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 7,
          children: [for (final date in cells) date == null ? const SizedBox.shrink() : _DayCell(sub: sub, date: date, selected: date == _selected, today: date == today, onTap: () => _open(date))],
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 6, alignment: WrapAlignment.center, children: [
          for (final e in const [(C.green, 'Done'), (Color(0xFFF2B233), 'Skipped'), (Color(0xFFE06A5F), 'Not marked'), (Color(0xFFD5E2DA), 'To come'), (Color(0xFF8FA3B0), 'Paused')])
            Row(mainAxisSize: MainAxisSize.min, children: [CircleAvatar(radius: 4.5, backgroundColor: e.$1), const SizedBox(width: 5), Text(e.$2, style: ts(11, w6, C.muted))]),
        ]),
        if (reachedDays > 0) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              const Icon(Icons.eco_rounded, size: 19, color: C.green),
              const SizedBox(width: 8),
              Expanded(child: Text('Full days in ${monthName(_month.month)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, w8))),
              Text('$fullDays of $reachedDays', style: ts(13, w8, C.green)),
            ]),
          ),
        ],
        const SizedBox(height: 8),
        Text('Tap a date to see that day’s cups. Swipe to change month.', style: ts(10.5, w5, C.muted)),
      ]),
    ));
  }

  Widget _empty(BuildContext context, AppState s) {
    final waiting = s.pendingSub;
    return ListView(padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 24), children: [
      Text(s.t('routine'), style: ts(24, w8)),
      const SizedBox(height: 16),
      AppCard(
        child: Column(children: [
          const JutePouch(width: 148),
          const SizedBox(height: 10),
          Text(waiting == null ? 'No routine yet' : 'Your box is on its way', style: ts(18, w8)),
          const SizedBox(height: 4),
          Text(waiting == null ? 'Order a box and activate it to see your day-by-day calendar here.' : 'Activate it when it arrives, and your calendar starts on the date you choose.', textAlign: TextAlign.center, style: ts(13, w5, C.muted, 1.45)),
          const SizedBox(height: 14),
          PrimaryButton(waiting == null ? 'See plans' : 'Track my box', onTap: () => push(context, waiting == null ? const PlansScreen() : TrackingScreen(sub: waiting))),
        ]),
      ),
      const SectionTitle('Your daily timings'),
      for (final c in s.slots)
        () {
          // the first suggestion for this cup, so every timing has its own photo
          final b = s.recommendedFor(c.meal).firstOrNull ?? s.optionsFor(c.meal).firstOrNull;
          return MealCard(
            meal: c.meal,
            image: b == null ? '' : s.blendImage(b),
            overline: '${c.timeText} · ${s.t(c.meal.periodKey)}',
            title: s.t(c.meal.key),
            detail: b == null ? 'Choose with a professional' : 'Try ${s.blendName(b)}',
            trailing: IconBox(Icons.edit_outlined, size: 40, color: Colors.white, iconColor: c.meal.ink, tooltip: 'Change cup timings', onTap: () => push(context, const CupsScreen(setup: false))),
          );
        }(),
    ]);
  }
}

/// What matters right now: today's cups so far and the next one.
class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.sub});
  final Subscription sub;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = DateTime.now();
    final today = Subscription.dateOnly(now);
    final idx = sub.dayIndex(now);
    final done = idx == null ? 0 : List.generate(sub.cups, (c) => s.checkIn(sub, idx, c)).where((r) => r?.status == CheckStatus.done).length;

    String title;
    String detail;
    int? nextCup;
    if (sub.state == SubState.completed) {
      title = 'This box is complete 🎉';
      detail = 'Look back at your days below.';
    } else if (today.isBefore(sub.startDate!)) {
      title = 'Starts ${fmtShort(sub.startDate!)}';
      detail = '${sub.cups} cups a day for ${sub.days} days.';
    } else if (idx == null) {
      title = 'Paused today';
      detail = 'Enjoy your break. Reminders are off.';
    } else {
      final minutes = now.hour * 60 + now.minute;
      final open = [for (var c = 0; c < sub.cups; c++) if (s.checkIn(sub, idx, c) == null) c];
      nextCup = open.where((c) => sub.slots[c].minutes + 120 >= minutes).firstOrNull ?? open.firstOrNull;
      if (nextCup == null) {
        title = done == sub.cups ? 'All cups done today 🌿' : 'Today is logged';
        detail = 'See you tomorrow.';
      } else {
        final slot = sub.slots[nextCup];
        final at = DateTime(today.year, today.month, today.day, slot.minutes ~/ 60, slot.minutes % 60);
        title = at.isAfter(now) ? 'Next cup ${relativeTime(at, now)}' : (minutes - slot.minutes <= 120 ? 'Your cup is due now' : 'A cup is waiting to be logged');
        final blend = s.blend(sub.blendFor(idx, nextCup));
        detail = '${blend == null ? '' : '${s.blendName(blend)} · '}${slot.timeText}';
      }
    }
    final cup = nextCup;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3F9E75), C.greenDark]),
        boxShadow: [BoxShadow(color: C.green.withValues(alpha: .4), blurRadius: 24, offset: const Offset(0, 12), spreadRadius: -12)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: FloatingLeaves(
          color: Colors.white,
          count: 5,
          opacity: .18,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                SizedBox(
                  width: 74,
                  height: 74,
                  child: Stack(fit: StackFit.expand, children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: sub.cups == 0 ? 0 : done / sub.cups),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => CircularProgressIndicator(value: v, strokeWidth: 8, strokeCap: StrokeCap.round, color: Colors.white, backgroundColor: Colors.white24),
                    ),
                    Center(child: Text('$done/${sub.cups}', textScaler: TextScaler.noScaling, style: ts(18, w8, Colors.white))),
                  ]),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(idx == null ? 'TODAY' : 'TODAY · DAY ${idx + 1} OF ${sub.days}', style: ts(10.5, w8, Colors.white70)),
                    const SizedBox(height: 2),
                    Text(title, style: ts(18, w8, Colors.white, 1.2)),
                    const SizedBox(height: 2),
                    Text(detail, style: ts(12, w5, Colors.white.withValues(alpha: .85), 1.35)),
                  ]),
                ),
              ]),
              if (cup != null && idx != null) ...[
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: PrimaryButton('Brew now', icon: Icons.local_cafe_rounded, height: 46, color: Colors.white, textColor: C.greenDark, onTap: () => push(context, BrewScreen(sub: sub, day: idx, slot: cup)))),
                  const SizedBox(width: 8),
                  Expanded(child: PrimaryButton('Mark done', icon: Icons.check_rounded, height: 46, color: const Color(0x33FFFFFF), onTap: () {
                    s.mark(sub, idx, cup, CheckStatus.done);
                    celebrate(context, message: 'Cup complete 🌿');
                  })),
                ]),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.icon, this.value, this.label, this.bg, this.ink);
  final IconData icon;
  final String value, label;
  final Color bg, ink;
  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 17, color: ink), const SizedBox(width: 4), Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: ts(19, w8))))]),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w7, ink)),
          ]),
        ),
      );
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.sub, required this.date, required this.selected, required this.today, required this.onTap});
  final Subscription sub;
  final DateTime date;
  final bool selected, today;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final idx = sub.dayIndex(date);
    final paused = sub.startDate != null && sub.isPaused(date) && !date.isBefore(sub.startDate!) && !date.isAfter(sub.endDate!);
    final past = date.isBefore(Subscription.dateOnly(DateTime.now()));
    final parts = idx == null
        ? const <Color>[]
        : [
            for (var c = 0; c < sub.cups; c++)
              switch (s.checkIn(sub, idx, c)?.status) {
                CheckStatus.done => C.green,
                CheckStatus.skipped => const Color(0xFFF2B233),
                null => past ? const Color(0xFFE06A5F) : const Color(0xFFD5E2DA),
              }
          ];
    final inPlan = idx != null || paused;
    return Semantics(
      button: true,
      selected: selected,
      label: '${fmtShort(date)}${idx == null ? (paused ? ', paused' : '') : ', routine day ${idx + 1}'}',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(1.5),
          child: CustomPaint(
            painter: _RingPainter(parts, paused),
            child: Center(
              child: Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                // a day with every cup done glows softly
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: selected ? const LinearGradient(colors: [C.greenDark, C.ink]) : (parts.isNotEmpty && parts.every((c) => c == C.green) ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE2F6D6), Color(0xFFC6EBCF)]) : null),
                  // no fill colour under a gradient: a transparent one would hide it
                  color: today && !selected && !(parts.isNotEmpty && parts.every((c) => c == C.green)) ? C.mint : null,
                ),
                child: Text('${date.day}', textScaler: TextScaler.noScaling, style: ts(12.5, selected || today ? w8 : w6, selected ? Colors.white : (inPlan ? C.ink : const Color(0xFFAAB6AF)))),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One arc per cup of the day.
class _RingPainter extends CustomPainter {
  _RingPainter(this.parts, this.paused);
  final List<Color> parts;
  final bool paused;
  @override
  void paint(Canvas canvas, Size size) {
    final r = min(size.width, size.height) / 2 - 2.5;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: r);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;
    if (paused) {
      for (var i = 0; i < 12; i++) {
        canvas.drawArc(rect, i * pi / 6, pi / 14, false, paint..color = const Color(0xFF8FA3B0));
      }
      return;
    }
    if (parts.isEmpty) return;
    final sweep = 2 * pi / parts.length;
    for (var i = 0; i < parts.length; i++) {
      canvas.drawArc(rect, -pi / 2 + i * sweep + .17, sweep - .34, false, paint..color = parts[i]);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.paused != paused || old.parts.join() != parts.join();
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({super.key, required this.sub, required this.date, this.onWeek});
  final Subscription sub;
  final DateTime date;
  final VoidCallback? onWeek;
  @override
  Widget build(BuildContext context) {
    final idx = sub.dayIndex(date);
    return SectionTitle('${fmtShort(date)}${idx == null ? '' : ' · Day ${idx + 1}'}', action: onWeek == null ? null : 'Week ${idx! ~/ 7 + 1} plan', onAction: onWeek);
  }
}

/// A cup on the day's timeline, from morning to night.
class _TimelineCup extends StatelessWidget {
  const _TimelineCup({required this.sub, required this.day, required this.slot, required this.date, required this.last});
  final Subscription sub;
  final int day, slot;
  final DateTime date;
  final bool last;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final c = sub.slots[slot];
    final rec = s.checkIn(sub, day, slot);
    final blend = s.blend(sub.blendFor(day, slot));
    final today = Subscription.dateOnly(DateTime.now());
    final future = date.isAfter(today);
    final dot = rec?.status == CheckStatus.done ? C.green : (rec?.status == CheckStatus.skipped ? const Color(0xFFF2B233) : (date.isBefore(today) ? const Color(0xFFE06A5F) : const Color(0xFFC6D5CC)));
    final status = switch (rec?.status) {
      CheckStatus.done => 'Done at ${clockText(rec!.at)}${rec.late ? ' · logged later' : ''}',
      CheckStatus.skipped => 'Skipped',
      null => future ? 'Scheduled' : (date.isBefore(today) ? 'Not marked' : 'To log'),
    };
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 24,
          child: Column(children: [
            const SizedBox(height: 26),
            Container(width: 18, height: 18, decoration: BoxDecoration(color: dot, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3), boxShadow: softShadow), child: rec?.status == CheckStatus.done ? const Icon(Icons.check_rounded, size: 11, color: Colors.white) : null),
            if (!last) Expanded(child: Container(width: 2.5, margin: const EdgeInsets.only(top: 3), color: C.line)),
          ]),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AppCard(
            margin: const EdgeInsets.only(bottom: 10),
            color: c.meal.tint,
            radius: 22,
            shadow: false,
            padding: const EdgeInsets.all(10),
            onTap: future ? null : () => showCupSheet(context, sub, day, slot),
            child: SizedBox(height: 82, child: Row(children: [
              Photo(blend == null ? '' : s.blendImage(blend), width: 58, height: 58, radius: 17, cacheWidth: 190),
              const SizedBox(width: 10),
              Expanded(
                child: MediaQuery.withNoTextScaling(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${c.timeText} · ${s.t(c.meal.periodKey)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w8, c.meal.ink)),
                  Text(blend == null ? 'Blend not assigned' : s.blendName(blend), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14, w8)),
                  Text(s.timingText(blend, c.meal), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, w5, C.muted)),
                  const SizedBox(height: 5),
                  Pill(status, color: Colors.white, size: 10.5, textColor: rec?.status == CheckStatus.done ? C.green : (status == 'Not marked' ? C.roseInk : C.muted)),
                ])),
              ),
              if (!future) const Icon(Icons.chevron_right_rounded, color: C.muted),
            ])),
          ),
        ),
      ]),
    );
  }
}

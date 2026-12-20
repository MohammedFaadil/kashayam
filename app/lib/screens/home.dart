import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/art.dart';
import '../core/jute.dart';
import '../core/motion.dart';
import '../core/progress.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/notifications.dart';
import '../services/speech.dart';
import 'activate.dart';
import 'brew.dart';
import 'herbs.dart';
import 'notification_screens.dart';
import 'profile.dart';
import 'progress_screen.dart';
import 'quick_actions.dart';
import 'routine.dart';
import 'sachet_reveal.dart';
import 'sachets.dart';
import 'shell.dart';
import 'shop.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = DateTime.now();
    final sub = s.activeSub;
    final today = sub?.dayIndex(now);
    final pending = s.pendingSub;
    final greet = now.hour < 12 ? 'morning_greet' : (now.hour < 17 ? 'afternoon_greet' : 'evening_greet');

    return ListView(padding: const EdgeInsets.fromLTRB(kPad, 10, kPad, 28), children: [
      Row(children: [
        InkWell(
          onTap: () => Shell.goTo(context, 3),
          borderRadius: BorderRadius.circular(16),
          child: Avatar(s.profile, size: 46),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s.t(greet), style: ts(12.5, w6, C.muted)), Text('${s.profile.name.trim().isEmpty ? 'Welcome' : s.profile.firstName} 👋', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(20, w8))])),
        IconBox(Icons.notifications_none_rounded, badge: s.unreadNotes > 0, tooltip: 'Notifications', onTap: () => push(context, const InboxScreen())),
      ]),
      const SizedBox(height: 16),
      if ([sub, pending].whereType<Subscription>().any(s.boxConflicts)) ...[
        const NoteCard('Your safety answers have changed since this box was planned. Do not take the affected cups until a qualified healthcare professional says it is safe. Reminders for them are off.', title: 'Check before your next cup', color: C.rose, ink: C.roseInk, icon: Icons.warning_amber_rounded),
        const SizedBox(height: 12),
      ],
      if (sub == null && pending == null && s.subs.any((x) => x.state == SubState.completed)) ...[
        FadeSlideIn(order: 1, child: _FinishedCard(s.subs.firstWhere((x) => x.state == SubState.completed))),
        const SizedBox(height: 14),
      ],
      if (sub != null) ..._activeSection(context, s, sub, today).map((w) => w is Padding || w is SectionTitle ? w : FadeSlideIn(order: 1, child: w)),
      if (pending != null) ...[if (sub != null) const SizedBox(height: 14), _PendingCard(pending)],
      if (sub == null && pending == null) const FadeSlideIn(order: 1, child: _StartCard()),

      SectionTitle(s.t('our_kashayam'), action: 'See all', onAction: () => push(context, const BlendListScreen())),
      SizedBox(
        height: kShelfCardHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          itemCount: s.rankedBlends.take(10).length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => SizedBox(width: kShelfCardWidth, child: BlendPhotoCard(s.rankedBlends[i], rank: i + 1)),
        ),
      ),

      const SectionTitle('Quick actions'),
      QuickActions(items: [
        (QuickArt.plans, 'Plans', () => push(context, const PlansScreen())),
        (QuickArt.orders, 'My orders', () => push(context, const OrdersScreen())),
        (QuickArt.progress, 'Progress', () => push(context, const InsightsScreen())),
        (QuickArt.help, 'Help', () => push(context, const HelpScreen())),
      ]),
      const SizedBox(height: 20),
      const FadeSlideIn(order: 4, child: OrganicStory()),
      if (s.herbs.isNotEmpty) ...[
        const SizedBox(height: 20),
        const FadeSlideIn(order: 5, child: _KnowYourHerbs()),
      ],
      const SizedBox(height: 14),
      Text('Kashayam is a food routine, not medicine or medical advice.', textAlign: TextAlign.center, style: ts(11.5, w5, C.muted)),
    ]);
  }

  List<Widget> _activeSection(BuildContext context, AppState s, Subscription sub, int? today) {
    final p = s.progress(sub);
    final started = !DateTime.now().isBefore(sub.startDate!);
    final paused = sub.isPaused(DateTime.now());
    if (!started) {
      return [
        AppCard(
          color: C.mint,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Your routine starts ${fmtShort(sub.startDate!)}', style: ts(18, w8)),
            const SizedBox(height: 4),
            Text('${sub.days} days · ${sub.cups} cups a day. Reminders begin on your start date.', style: ts(13, w5, C.muted)),
            const SizedBox(height: 12),
            SoftButton('Preview week 1', icon: Icons.calendar_month_outlined, onTap: () => push(context, WeekPlanScreen(sub: sub))),
          ]),
        )
      ];
    }
    final dayNumber = paused ? p.currentDay : (today ?? 0) + 1;
    final left = sub.days - dayNumber;
    return [
      _PlanCard(sub: sub, dayNumber: dayNumber, left: left < 0 ? 0 : left),
      if (paused)
        const Padding(padding: EdgeInsets.only(top: 14), child: NoteCard('Reminders are off today. Your end date has moved forward.', title: 'Routine paused', color: C.butter, ink: C.butterInk, icon: Icons.pause_circle_outline_rounded))
      else if (today != null) ...[
        SectionTitle(s.t('todays_cups'), action: '${List.generate(sub.cups, (c) => s.checkIn(sub, today, c)).where((r) => r?.status == CheckStatus.done).length} of ${sub.cups} ${s.t('done').toLowerCase()}'),
        for (var c = 0; c < sub.cups; c++) CupCard(sub: sub, day: today, slot: c),
        const SizedBox(height: 4),
        SoftButton('This week’s herbs · week ${today ~/ 7 + 1}', icon: Icons.autorenew_rounded, onTap: () => push(context, WeekPlanScreen(sub: sub, initialWeek: today ~/ 7))),
      ],
    ];
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.profile, {super.key, this.size = 46});
  final UserProfile profile;
  final double size;
  @override
  Widget build(BuildContext context) => profile.photo.isNotEmpty
      ? Photo(profile.photo, width: size, height: size, radius: size / 3)
      : Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(size / 3)),
          child: Text(profile.name.trim().isEmpty ? '🌿' : profile.name.trim()[0].toUpperCase(), style: ts(size * .4, w8, C.green)),
        );
}

/// A running plan at a glance: the dial of days, this week's herbs, servings and streak.
class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.sub, required this.dayNumber, required this.left});
  final Subscription sub;
  final int dayNumber, left;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = DateTime.now();
    final p = s.progress(sub);
    final days = dayLogs(s, sub, now);
    final todayAt = days.indexWhere((d) => d.today);
    final todayDone = todayAt < 0 ? 0 : days[todayAt].done;
    final week = (dayNumber - 1) ~/ 7;
    final weekBlends = week >= 0 && week < sub.weeks.length ? sub.weeks[week].blendIds.map(s.blend).whereType<Blend>().toList() : const <Blend>[];

    return Column(children: [
      AppCard(
        radius: 30,
        padding: const EdgeInsets.fromLTRB(12, 14, 14, 14),
        onTap: () => push(context, const InsightsScreen()),
        child: Row(children: [
          DayDial(
            ticks: dialTicks(days),
            today: todayAt < 0 ? null : todayAt,
            size: 138,
            child: Column(mainAxisSize: MainAxisSize.min, children: [Text(s.t('day').toUpperCase(), style: ts(10, w8, C.muted)), Text(dayNumber.toString().padLeft(2, '0'), style: ts(33, w8, C.ink, 1.02)), Text('of ${sub.days}', style: ts(11, w7, C.muted))]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MediaQuery.withNoTextScaling(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text('${sub.planName} plan', style: ts(18, w8))),
                const SizedBox(height: 2),
                Text('$left ${s.t('days')} left · till ${sub.endDate!.day} ${monthName(sub.endDate!.month).substring(0, 3)}', maxLines: 2, style: ts(11.5, w6, C.muted, 1.35)),
                const SizedBox(height: 10),
                Text('THIS WEEK’S HERBS', style: ts(9.5, w8, C.green)),
                const SizedBox(height: 5),
                SizedBox(
                  height: 38,
                  child: Stack(children: [
                    for (var i = 0; i < weekBlends.length; i++)
                      Positioned(
                        left: i * 28.0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x26000000), blurRadius: 6, offset: Offset(0, 2))]),
                          child: Photo(s.blendImage(weekBlends[i]), width: 34, height: 34, radius: 34, cacheWidth: 120),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 9),
                Row(mainAxisSize: MainAxisSize.min, children: [Text('See progress', style: ts(12, w8, C.green)), const Icon(Icons.chevron_right_rounded, size: 17, color: C.green)]),
              ]),
            ),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      Row(children: [
        _DashTile(
          color: C.mint,
          ink: C.green,
          icon: Icons.local_cafe_rounded,
          label: s.t('servings'),
          value: '${p.done}',
          unit: '/ ${p.total}',
          // one cup for each of today's cups, filled once it is done
          footer: Row(children: [
            for (var c = 0; c < sub.cups; c++)
              Container(width: 22, height: 22, margin: const EdgeInsets.only(right: 4), decoration: BoxDecoration(color: c < todayDone ? C.green : Colors.white, borderRadius: leafCorners(22)), child: Icon(Icons.local_cafe_rounded, size: 12, color: c < todayDone ? Colors.white : const Color(0xFF9BB8A8))),
            const SizedBox(width: 2),
            Expanded(child: Text('today', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w7, C.muted))),
          ]),
          onTap: () => push(context, const InsightsScreen()),
        ),
        const SizedBox(width: 10),
        _DashTile(
          color: C.peach,
          ink: C.peachInk,
          icon: Icons.local_fire_department_rounded,
          label: s.t('streak'),
          value: '${p.streak}',
          unit: s.t('days'),
          footer: RecentDays(days),
          onTap: () => push(context, const InsightsScreen()),
        ),
      ]),
    ]);
  }
}

class _DashTile extends StatelessWidget {
  const _DashTile({required this.color, required this.ink, required this.icon, required this.label, required this.value, required this.unit, required this.footer, required this.onTap});
  final Color color, ink;
  final IconData icon;
  final String label, value, unit;
  final Widget footer;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
        child: AppCard(
          color: color,
          radius: 26,
          shadow: false,
          padding: EdgeInsets.zero,
          onTap: onTap,
          child: SizedBox(
            height: 124,
            child: MediaQuery.withNoTextScaling(
              child: Stack(children: [
                Positioned(right: -14, top: -16, child: Icon(Icons.eco_rounded, size: 80, color: Colors.white.withValues(alpha: .55))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 11, 10, 11),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(width: 30, height: 30, decoration: BoxDecoration(color: Colors.white, borderRadius: leafCorners(30)), child: Icon(icon, size: 17, color: ink)),
                      const SizedBox(width: 7),
                      Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, w8, ink))),
                    ]),
                    const Spacer(),
                    Text.rich(TextSpan(children: [TextSpan(text: value, style: ts(29, w8, C.ink, 1.05)), TextSpan(text: ' $unit', style: ts(12.5, w7, C.muted))]), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 6),
                    SizedBox(height: 22, child: Align(alignment: Alignment.centerLeft, child: footer)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );
}

/// One scheduled cup. Tapping opens the quick check-in sheet.
class CupCard extends StatelessWidget {
  const CupCard({super.key, required this.sub, required this.day, required this.slot});
  final Subscription sub;
  final int day, slot;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final c = sub.slots[slot];
    final blend = s.blend(sub.blendFor(day, slot));
    final rec = s.checkIn(sub, day, slot);
    final now = DateTime.now();
    final minutes = now.hour * 60 + now.minute;
    final isToday = sub.dayIndex(now) == day;
    final due = isToday && rec == null && minutes >= c.minutes - 45 && minutes <= c.minutes + 120;
    final unmarked = rec == null && isToday && minutes > c.minutes + 120;

    final Widget trailing;
    if (rec?.status == CheckStatus.done) {
      trailing = const CircleAvatar(radius: 17, backgroundColor: C.green, child: Icon(Icons.check_rounded, color: Colors.white, size: 20));
    } else if (rec?.status == CheckStatus.skipped) {
      trailing = const Pill('Skipped', color: Colors.white, textColor: C.muted);
    } else if (due) {
      trailing = Material(
        color: C.ink,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => push(context, BrewScreen(sub: sub, day: day, slot: slot)),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11), child: Text(s.t('brew_now'), style: ts(12, w8, Colors.white))),
        ),
      );
    } else if (unmarked) {
      trailing = const Pill('Not marked', color: Colors.white, textColor: C.roseInk);
    } else {
      trailing = Container(width: 32, height: 32, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.meal.ink.withValues(alpha: .35), width: 2)));
    }

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      color: c.meal.tint,
      radius: 22,
      shadow: false,
      border: due ? C.green : null,
      padding: const EdgeInsets.all(9),
      onTap: () => showCupSheet(context, sub, day, slot),
      child: SizedBox(height: 74, child: Row(children: [
        Container(padding: const EdgeInsets.all(2), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)), child: Photo(blend == null ? '' : s.blendImage(blend), width: 62, height: 62, radius: 16, cacheWidth: 200)),
        const SizedBox(width: 12),
        Expanded(
          child: MediaQuery.withNoTextScaling(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(c.meal.icon, size: 13, color: c.meal.ink), const SizedBox(width: 4), Flexible(child: Text('${c.timeText} · ${s.t(c.meal.periodKey)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w8, c.meal.ink)))]),
            const SizedBox(height: 2),
            Text(blend == null ? 'Blend not assigned' : s.blendName(blend), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14, w8)),
            Text(s.timingText(blend, c.meal), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, w5, C.muted)),
          ])),
        ),
        const SizedBox(width: 6),
        trailing,
        const SizedBox(width: 4),
      ])),
    );
  }
}

void showCupSheet(BuildContext context, Subscription sub, int day, int slot) {
  final host = context;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (sheet) {
      final s = AppScope.of(sheet);
      final c = sub.slots[slot];
      final blend = s.blend(sub.blendFor(day, slot));
      final rec = s.checkIn(sub, day, slot);
      final isToday = sub.dayIndex(DateTime.now()) == day;
      void close(String msg) {
        Navigator.pop(sheet);
        if (host.mounted) toast(host, msg);
      }

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Photo(blend == null ? '' : s.blendImage(blend), width: 60, height: 60, radius: 18, cacheWidth: 200),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Day ${day + 1} · ${c.timeText}', style: ts(11.5, w8, c.meal.ink)), Text(blend == null ? 'Blend not assigned' : s.blendName(blend), style: ts(17, w8)), Text('1 powder sachet · ${s.timingText(blend, c.meal)}', style: ts(12, w5, C.muted))])),
            ]),
            const SizedBox(height: 16),
            if (rec == null && s.conflicts(blend)) ...[
              const NoteCard('Your safety answers have changed since this box was planned. Do not take the affected cups until a qualified healthcare professional says it is safe. Reminders for them are off.', title: 'Check before your next cup', color: C.rose, ink: C.roseInk, icon: Icons.warning_amber_rounded),
              const SizedBox(height: 12),
            ],
            if (rec != null) ...[
              NoteCard(
                rec.status == CheckStatus.done ? 'Marked done${rec.late ? ' (logged later)' : ''} at ${TimeOfDay.fromDateTime(rec.at).format(sheet)}.' : 'Marked as skipped.',
                color: rec.status == CheckStatus.done ? C.mint : C.butter,
                ink: rec.status == CheckStatus.done ? C.green : C.butterInk,
                icon: rec.status == CheckStatus.done ? Icons.check_circle_outline_rounded : Icons.do_not_disturb_on_outlined,
              ),
              const SizedBox(height: 10),
              SoftButton('Undo', icon: Icons.undo_rounded, onTap: () {
                s.unmark(sub, day, slot);
                close('Check-in removed');
              }),
            ] else ...[
              PrimaryButton(isToday ? s.t('mark_done') : 'I had this cup', icon: Icons.check_rounded, onTap: () async {
                if (isToday) {
                  s.mark(sub, day, slot, CheckStatus.done);
                  if (host.mounted) celebrate(host, message: 'Cup complete 🌿');
                  Navigator.pop(sheet);
                  return;
                }
                final t = await showTimePicker(context: sheet, initialTime: c.time, helpText: 'What time did you have it?');
                if (t == null || !sheet.mounted) return;
                final date = _dateForDay(sub, day);
                s.mark(sub, day, slot, CheckStatus.done, at: DateTime(date.year, date.month, date.day, t.hour, t.minute), late: true);
                close('Logged');
              }),
              const SizedBox(height: 10),
              if (isToday) ...[
                SoftButton('${s.t('remind_later')} (${s.snoozeMinutes} min)', icon: Icons.snooze_rounded, onTap: () {
                  Notifications.instance.snooze(s, ReminderTap(sub.id, day, slot, 'snooze'));
                  close(s.remindersOn ? 'We’ll remind you in ${s.snoozeMinutes} minutes' : 'Reminder set. Allow notifications if it does not appear.');
                }),
                const SizedBox(height: 10),
              ],
              SoftButton('No, I skipped it', icon: Icons.close_rounded, textColor: C.muted, onTap: () {
                s.mark(sub, day, slot, CheckStatus.skipped, late: !isToday);
                close('Recorded as skipped');
              }),
            ],
            const SizedBox(height: 10),
            SoftButton(s.t('how_to_prepare'), icon: Icons.timer_outlined, color: C.mint, textColor: C.green, onTap: () {
              Navigator.pop(sheet);
              if (host.mounted) push(host, BrewScreen(sub: sub, day: day, slot: slot));
            }),
          ]),
        ),
      );
    },
  );
}

DateTime _dateForDay(Subscription sub, int day) {
  var d = sub.startDate!;
  while (sub.dayIndex(d) != day) {
    d = Subscription.addDays(d, 1);
    if (d.difference(sub.startDate!).inDays > 800) break;
  }
  return d;
}

class _PendingCard extends StatelessWidget {
  const _PendingCard(this.sub);
  final Subscription sub;
  @override
  Widget build(BuildContext context) {
    final delivered = sub.stage >= kOrderStages.length - 1;
    return AppCard(
      color: delivered ? C.mint : C.card,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconBox(delivered ? Icons.inventory_2_outlined : Icons.local_shipping_outlined, color: delivered ? C.green : C.lavender, iconColor: delivered ? Colors.white : C.lavenderInk),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(delivered ? 'Your box has arrived' : 'Your box: ${kOrderStages[sub.stage]}', style: ts(15.5, w8)), Text('${sub.id} · ${sub.planName} · ${sub.totalServings} sachets', style: ts(12, w5, C.muted))])),
        ]),
        const SizedBox(height: 12),
        StepBar(step: sub.stage + 1, total: kOrderStages.length),
        const SizedBox(height: 12),
        delivered
            ? PrimaryButton('Activate box', icon: Icons.qr_code_scanner_rounded, onTap: () => push(context, const ScanScreen()))
            : SoftButton('Track shipment', icon: Icons.location_on_outlined, color: C.mint, textColor: C.green, onTap: () => push(context, TrackingScreen(sub: sub))),
      ]),
    );
  }
}

class _FinishedCard extends StatelessWidget {
  const _FinishedCard(this.sub);
  final Subscription sub;
  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).progress(sub);
    return AppCard(
      color: C.butter,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const JutePouch(width: 70),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Routine complete 🎉', style: ts(19, w8)), Text('You logged ${p.done} of ${p.total} cups in your ${sub.days}-day ${sub.planName} plan.', style: ts(12.5, w5, C.ink, 1.4))])),
        ]),
        const SizedBox(height: 12),
        PrimaryButton('Start my next box', icon: Icons.autorenew_rounded, onTap: () => push(context, const PlansScreen())),
        TextButton(onPressed: () => push(context, const FeedbackScreen()), child: Text('Share your feedback', style: ts(13.5, w8, C.green))),
      ]),
    );
  }
}

class _StartCard extends StatefulWidget {
  const _StartCard();
  @override
  State<_StartCard> createState() => _StartCardState();
}

class _StartCardState extends State<_StartCard> {
  int _deal = 0; // which combination the box is showing

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    void shuffle() => setState(() => _deal++);
    // a taste of the box: one safe Kashayam for each cup, suited to its before or after food timing,
    // with no herb twice. Each deal moves on to the next ones.
    final used = <String>{};
    final preview = <SachetData>[];
    for (final c in s.slots) {
      final first = s.recommendedFor(c.meal);
      final pool = [...first, ...s.optionsFor(c.meal).where((x) => !first.any((f) => f.id == x.id))];
      if (pool.isEmpty) continue;
      final b = [for (var k = 0; k < pool.length; k++) pool[(_deal + k) % pool.length]].where((x) => !x.herbIds.any(used.contains)).firstOrNull;
      if (b == null) continue;
      used.addAll(b.herbIds);
      // opening a sachet leaves the mix as it is; only the button below deals a new one
      preview.add(sachetFor(s, b, c.meal, onTap: () => showSachetReveal(context, b.id, c.meal)));
    }
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3F9E75), C.green, C.greenDark]),
        boxShadow: [BoxShadow(color: C.green.withValues(alpha: .45), blurRadius: 28, offset: const Offset(0, 14), spreadRadius: -12)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: FloatingLeaves(color: Colors.white, count: 8, opacity: .22, child: Stack(children: [
          Positioned(right: -70, top: -60, child: Container(width: 210, height: 210, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .07)))),
          Positioned(left: -50, top: 120, child: Container(width: 150, height: 150, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .05)))),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Start your herbal routine', textAlign: TextAlign.center, style: ts(19.5, w8, Colors.white)),
              const SizedBox(height: 2),
              Text('15 to 90 days · 2 or 3 cups · new herbs weekly', textAlign: TextAlign.center, style: ts(11.5, w6, Colors.white.withValues(alpha: .85))),
              if (preview.isNotEmpty) ...[
                // a compact box, so Our Kashayam shows below it
                Center(child: SizedBox(width: 258, child: KashayamBox(sachets: preview, title: 'Your Kashayam box', subtitle: '${s.slots.length} cups a day', deals: true))),
                const SizedBox(height: 4),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  TextButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      shuffle();
                    },
                    icon: const Icon(Icons.cached_rounded, size: 16, color: Colors.white),
                    label: Text('Show a new mix', style: ts(12, w8, Colors.white)),
                    style: TextButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .14), padding: const EdgeInsets.symmetric(horizontal: 12), minimumSize: const Size(0, 36), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: Text('Tap a sachet to open', maxLines: 2, style: ts(11, w6, Colors.white70, 1.25))),
                ]),
              ],
              const SizedBox(height: 10),
              PrimaryButton('Build my box', trailing: Icons.arrow_forward_rounded, color: Colors.white, textColor: C.greenDark, height: 46, onTap: () => push(context, const PlansScreen())),
            ]),
          ),
        ])),
      ),
    );
  }
}

/// The end of the "Discover more" row.
class _ViewAllCard extends StatelessWidget {
  const _ViewAllCard();
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppCard(
      color: C.mint,
      radius: 22,
      shadow: false,
      padding: EdgeInsets.zero,
      onTap: () => push(context, const AllHerbsScreen()),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: MediaQuery.withNoTextScaling(
          child: Stack(fit: StackFit.expand, children: [
            Positioned(right: -24, top: -24, child: Icon(Icons.eco_rounded, size: 112, color: Colors.white.withValues(alpha: .6))),
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(width: 56, height: 56, decoration: const BoxDecoration(color: C.green, shape: BoxShape.circle), child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 28)),
              const SizedBox(height: 12),
              Text('View all herbs', style: ts(14, w8, C.greenDark)),
              const SizedBox(height: 2),
              Text('${s.herbCountLabel} to explore', style: ts(11.5, w6, C.muted)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _KnowYourHerbs extends StatelessWidget {
  const _KnowYourHerbs();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    // never feature herbs that carry serious safety warnings
    final pictured = s.herbs.where((h) => h.photos.isNotEmpty && !h.highRisk && !h.planExcluded && !h.isEverydayFood).toList();
    if (pictured.isEmpty) return const SizedBox.shrink();
    final seed = DateTime.now().difference(DateTime(2026)).inDays.abs();
    final today = pictured[seed % pictured.length];
    final discover = [for (var i = 1; i <= 8 && i < pictured.length; i++) pictured[(seed + i * 13) % pictured.length]];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: softShadow),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
          child: ArtBanner(
            motif: 1,
            radius: 22,
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(children: [
              const LeafBadge(Icons.menu_book_rounded, size: 46),
              const SizedBox(width: 11),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s.t('herb_dictionary'), style: ts(18, w8)), Text('${s.herbCountLabel} herbs with real photos', style: ts(11.5, w6, C.muted))])),
              IconBox(Icons.arrow_forward_rounded, size: 40, color: C.green, iconColor: Colors.white, tooltip: 'Open herb library', onTap: () => push(context, const AllHerbsScreen())),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: CategoryTile.height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: kHerbGroups.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final g = kHerbGroups[i];
              return CategoryTile(image: s.herbImage(g.$3), label: g.$2, index: i, onTap: () => push(context, HerbGroupScreen(category: g.$1)));
            },
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: AppCard(
            padding: EdgeInsets.zero,
            radius: 24,
            shadow: false,
            onTap: () => push(context, HerbDetailScreen(herbId: today.id)),
            child: SizedBox(
              height: 230,
              child: Stack(fit: StackFit.expand, children: [
                Photo(today.hero, radius: 0, cacheWidth: 760),
                Positioned(top: 12, left: 12, child: Pill('HERB OF THE DAY', icon: Icons.auto_awesome_rounded, color: Colors.white.withValues(alpha: .95))),
                Positioned(top: 10, right: 10, child: SpeakButton(today.label(s.lang), s.lang, size: 42, color: Colors.white)),
                Positioned(left: 10, right: 10, bottom: 10, child: GlassLabel(title: today.label(s.lang), subtitle: today.traditional, italic: false, trailing: const Icon(Icons.chevron_right_rounded, color: C.green))),
              ]),
            ),
          ),
        ),
        // the whole heading row opens every herb
        InkWell(
          onTap: () => push(context, const AllHerbsScreen()),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
            child: Row(children: [
              Expanded(child: Text('Discover more', style: ts(15, w8))),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 7, 7, 7),
                decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(14)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [Text('View all', style: ts(12.5, w8, C.green)), const Icon(Icons.chevron_right_rounded, size: 18, color: C.green)]),
              ),
            ]),
          ),
        ),
        SizedBox(
          height: kShelfCardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: discover.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) => SizedBox(width: kShelfCardWidth, child: i < discover.length ? HerbPhotoCard(discover[i]) : const _ViewAllCard()),
          ),
        ),
      ]),
    );
  }
}


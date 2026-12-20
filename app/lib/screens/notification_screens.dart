import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/jute.dart';
import '../core/meal_card.dart';
import '../core/motion.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/notifications.dart';
import '../services/reminder_plan.dart';
import 'home.dart';
import 'shop.dart';

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});
  @override
  State<ReminderScreen> createState() => _ReminderState();
}

class _ReminderState extends State<ReminderScreen> with WidgetsBindingObserver {
  NotificationStatus _status = const NotificationStatus();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // the customer may have changed a permission in Android settings
    if (state == AppLifecycleState.resumed) _refresh(reschedule: true);
  }

  Future<void> _refresh({bool reschedule = false}) async {
    if (!mounted) return;
    if (reschedule) await AppScope.read(context).rescheduleReminders();
    final status = await Notifications.instance.status();
    if (mounted) setState(() => _status = status);
  }

  void _apply(VoidCallback change) {
    final s = AppScope.read(context);
    change();
    s.save();
    _refresh(reschedule: true);
  }

  Future<void> _toggle(bool v) async {
    final s = AppScope.read(context);
    if (v && !await Notifications.instance.requestPermission()) {
      if (mounted) toast(context, 'Allow notifications for Kashayam in your phone settings.');
      return;
    }
    _apply(() => s.remindersOn = v);
  }

  Future<void> _toggleExact(bool v) async {
    final s = AppScope.read(context);
    if (v && !await Notifications.instance.requestExact()) {
      if (mounted) toast(context, 'Turn on “Alarms & reminders” for Kashayam, then come back.');
    }
    _apply(() => s.exactReminders = v);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final sub = s.activeSub;
    final slots = sub?.slots ?? s.slots;
    final now = DateTime.now();
    final upcoming = planReminders(s, now).where((r) => r.kind != ReminderKind.followUp).take(6).toList();

    Widget line(IconData icon, Color bg, Color ink, String title, String detail, bool v, ValueChanged<bool> f) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            IconBox(icon, size: 40, color: bg, iconColor: ink),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: ts(13.5, w8)), Text(detail, style: ts(11.5, w5, C.muted, 1.35))])),
            Switch(value: v, onChanged: f),
          ]),
        );

    final next = upcoming.firstOrNull;
    final coming = upcoming.take(3).toList();
    return AppPage(title: s.t('reminders'), children: [
      // 1. what happens next, with the main switch
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: const LinearGradient(colors: [Color(0xFF3F9E75), C.greenDark], begin: Alignment.topLeft, end: Alignment.bottomRight), boxShadow: softShadow),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: FloatingLeaves(
            color: Colors.white,
            count: 5,
            opacity: .18,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Row(children: [
                  _RingingBell(on: s.remindersOn),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Cup reminders', style: ts(17, w8, Colors.white)),
                      Text(s.remindersOn ? 'On for your cup times' : 'Turn on so you never miss a cup', style: ts(12, w5, Colors.white.withValues(alpha: .85))),
                    ]),
                  ),
                  Switch(value: s.remindersOn, onChanged: _toggle, trackColor: WidgetStateProperty.resolveWith((st) => st.contains(WidgetState.selected) ? const Color(0xFF9BE3BF) : Colors.white24)),
                ]),
                if (s.remindersOn && next != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Row(children: [
                      next.blend != null ? Photo(s.blendImage(next.blend!), width: 52, height: 52, radius: 16, cacheWidth: 170) : const IconBox(Icons.inventory_2_outlined, size: 52, color: C.butter, iconColor: C.butterInk),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('NEXT · ${relativeTime(next.when, now).toUpperCase()}', style: ts(10.5, w8, C.green)),
                          Text(next.blend == null ? next.title : s.blendName(next.blend!), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14, w8)),
                          Text('${fmtShort(next.when)} · ${clockText(next.when)}', style: ts(11.5, w5, C.muted)),
                        ]),
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
      if (s.remindersOn && !_status.allowed)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: NoteCard('Your phone is blocking Kashayam notifications.', title: 'Permission needed', color: C.rose, ink: C.roseInk, icon: Icons.warning_amber_rounded, child: TextButton(onPressed: () async {
            await Notifications.instance.requestPermission();
            _refresh(reschedule: true);
          }, child: Text('Allow notifications', style: ts(13, w8, C.green)))),
        ),

      // 2. the times, which matter most
      SectionTitle(sub == null ? 'Your cup times' : 'Times for your current box'),
      for (var i = 0; i < slots.length; i++)
        () {
          final slot = slots[i];
          final day = sub?.dayIndex(now) ?? 0;
          final b = sub != null ? s.blend(sub.blendFor(day, i)) : s.recommendedFor(slot.meal).firstOrNull;
          return MealCard(
            meal: slot.meal,
            image: b == null ? '' : s.blendImage(b),
            overline: s.t(slot.meal.periodKey),
            title: s.t(slot.meal.key),
            detail: b == null ? '' : s.blendName(b),
            trailing: Switch(value: slot.enabled, onChanged: (v) => _apply(() => slot.enabled = v)),
            child: Row(children: [
              Icon(slot.enabled ? Icons.notifications_active_rounded : Icons.notifications_off_outlined, size: 18, color: slot.meal.ink),
              const SizedBox(width: 8),
              Expanded(child: Text(slot.enabled ? 'Reminds you at' : 'Reminder off', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, w7, C.muted))),
              Material(
                color: slot.meal.tint,
                borderRadius: BorderRadius.circular(13),
                child: InkWell(
                  borderRadius: BorderRadius.circular(13),
                  onTap: () async {
                    final t = await showTimePicker(context: context, initialTime: slot.time);
                    if (t == null) return;
                    _apply(() => slot.minutes = t.hour * 60 + t.minute);
                  },
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(mainAxisSize: MainAxisSize.min, children: [Text(slot.timeText, style: ts(13.5, w8, slot.meal.ink)), const SizedBox(width: 6), Icon(Icons.edit_outlined, size: 14, color: slot.meal.ink)])),
                ),
              ),
            ]),
          );
        }(),

      // 3. a short look ahead
      if (s.remindersOn && coming.length > 1) ...[
        const SectionTitle('Coming up'),
        AppCard(
          radius: 24,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
          child: Column(children: [
            for (var i = 0; i < coming.length; i++)
              SizedBox(
                height: 58,
                child: Row(children: [
                  SizedBox(
                    width: 14,
                    child: Column(children: [
                      Expanded(child: Container(width: 2, color: i == 0 ? Colors.transparent : C.line)),
                      Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: i == 0 ? C.green : Colors.white, border: Border.all(color: C.green, width: 2.5))),
                      Expanded(child: Container(width: 2, color: i == coming.length - 1 ? Colors.transparent : C.line)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  coming[i].blend != null ? Photo(s.blendImage(coming[i].blend!), width: 40, height: 40, radius: 13, cacheWidth: 140) : const IconBox(Icons.inventory_2_outlined, size: 40, color: C.butter, iconColor: C.butterInk),
                  const SizedBox(width: 10),
                  Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(coming[i].blend == null ? coming[i].title : s.blendName(coming[i].blend!), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(13, w8)), Text('${fmtShort(coming[i].when)} · ${clockText(coming[i].when)}', style: ts(11.5, w5, C.muted))])),
                ]),
              ),
          ]),
        ),
      ],

      // 4. helpful extras
      const SectionTitle('Gentle nudges'),
      AppCard(
        radius: 24,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(children: [
          line(Icons.replay_rounded, C.peach, C.peachInk, 'Follow up if not logged', 'One more reminder $kFollowUpMinutes minutes later', s.followUp, (v) => _apply(() => s.followUp = v)),
          const Divider(height: 1, color: C.line),
          line(Icons.inventory_2_outlined, C.lavender, C.lavenderInk, 'Box and order updates', 'Delivery, start date and “ends soon”', s.planAlerts, (v) => _apply(() => s.planAlerts = v)),
        ]),
      ),
      const SectionTitle('Sound and snooze'),
      AppCard(
        radius: 24,
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          line(Icons.volume_up_outlined, C.mint, C.green, 'Sound', 'Play a tone with each reminder', s.sound, (v) => _apply(() => s.sound = v)),
          const Divider(height: 1, color: C.line),
          line(Icons.vibration_rounded, C.sky, C.skyInk, 'Vibration', 'Buzz the phone gently', s.vibration, (v) => _apply(() => s.vibration = v)),
          const Divider(height: 1, color: C.line),
          Padding(padding: const EdgeInsets.fromLTRB(2, 12, 0, 8), child: Text('Snooze for', style: ts(13.5, w8))),
          Row(children: [
            for (final m in const [5, 10, 15, 30]) ...[
              if (m != 5) const SizedBox(width: 8),
              Expanded(
                child: Material(
                  color: s.snoozeMinutes == m ? C.green : C.bg,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(borderRadius: BorderRadius.circular(14), onTap: () => _apply(() => s.snoozeMinutes = m), child: Padding(padding: const EdgeInsets.symmetric(vertical: 11), child: Text('$m min', textAlign: TextAlign.center, style: ts(12.5, w8, s.snoozeMinutes == m ? Colors.white : C.muted)))),
                ),
              ),
            ]
          ]),
        ]),
      ),

      // 5. rarely needed, kept at the end
      const SizedBox(height: 14),
      AppCard(
        radius: 22,
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            leading: const Icon(Icons.settings_suggest_outlined, color: C.muted),
            title: Text('More options', style: ts(13.5, w8)),
            subtitle: Text('Exact timing and test reminders', style: ts(11.5, w5, C.muted)),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            children: [
              line(Icons.alarm_rounded, C.butter, C.butterInk, 'Exact-minute delivery', 'Without it, Android may deliver a few minutes late', s.exactReminders && _status.exactAllowed, _toggleExact),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: SoftButton('Test now', icon: Icons.send_outlined, color: C.mint, textColor: C.green, height: 46, onTap: () => _test(0))),
                const SizedBox(width: 8),
                Expanded(child: SoftButton('In 10 sec', icon: Icons.timer_outlined, color: C.mint, textColor: C.green, height: 46, onTap: () => _test(10))),
              ]),
              if (_status.waiting > 0) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${_status.waiting} reminders are set on this phone.', style: ts(11.5, w6, C.muted))),
            ],
          ),
        ),
      ),
    ]);
  }

  Future<void> _test(int seconds) async {
    final s = AppScope.read(context);
    if (!await Notifications.instance.requestPermission()) {
      if (mounted) toast(context, 'Notifications are blocked for Kashayam.');
      return;
    }
    await Notifications.instance.test(s, afterSeconds: seconds, image: s.herbImage('tulsi'));
    if (mounted) toast(context, seconds == 0 ? 'Sent' : 'Scheduled. You can lock your phone and wait.');
  }
}

/// Cups that are due now or earlier today and still need a check-in, followed by the message history.
class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxState();
}

class _InboxState extends State<InboxScreen> {
  String _filter = 'all';
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = DateTime.now();
    final sub = s.activeSub;
    final today = sub?.dayIndex(now);
    final due = [
      if (sub != null && today != null)
        for (var c = 0; c < sub.cups; c++)
          if (s.checkIn(sub, today, c) == null && now.hour * 60 + now.minute >= sub.slots[c].minutes) c
    ];
    final list = s.notes.where((n) => _filter == 'all' || n.type == _filter).toList();
    String group(DateTime d) {
      final days = Subscription.dateOnly(now).difference(Subscription.dateOnly(d)).inDays;
      return days <= 0 ? 'Today' : (days == 1 ? 'Yesterday' : 'Earlier');
    }

    String? last;
    return AppPage(
      title: 'Notifications',
      actions: [IconBox(Icons.tune_rounded, tooltip: 'Reminder settings', onTap: () => push(context, const ReminderScreen()))],
      children: [
        if (due.isNotEmpty) ...[
          const SectionTitle('Needs your check-in', padding: EdgeInsets.only(bottom: 10)),
          for (final c in due) CupCard(sub: sub!, day: today!, slot: c),
          const SizedBox(height: 6),
        ],
        Row(children: [
          Expanded(child: ChoiceChips<String>(options: const ['all', 'reminder', 'order'], selected: (f) => _filter == f, label: (f) => const {'all': 'All', 'reminder': 'Routine', 'order': 'Orders'}[f]!, onTap: (f) => setState(() => _filter = f))),
        ]),
        if (s.notes.isNotEmpty)
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(children: [
              if (s.unreadNotes > 0)
                TextButton(onPressed: () {
                  for (final n in s.notes) {
                    n.read = true;
                  }
                  s.save();
                }, child: Text('Mark all read', style: ts(12.5, w8, C.green))),
              TextButton(onPressed: () async {
                if (await confirm(context, 'Clear notifications?', 'This removes the message history. Your reminders stay on.', yes: 'Clear', danger: true)) {
                  s.notes = [];
                  s.save();
                }
              }, child: Text('Clear all', style: ts(12.5, w8, C.muted))),
            ]),
          ),
        const SizedBox(height: 6),
        if (list.isEmpty && due.isEmpty)
          AppCard(child: Column(children: [const JutePouch(width: 96), const SizedBox(height: 8), Text('You’re all caught up', style: ts(16, w8)), Text('Routine and order messages will show here.', textAlign: TextAlign.center, style: ts(12.5, w5, C.muted))])),
        for (final n in list) ...[
          if (group(n.at) != last) Padding(padding: const EdgeInsets.fromLTRB(4, 6, 0, 8), child: Text((last = group(n.at)).toUpperCase(), style: ts(11, w8, C.muted))),
          Dismissible(
            key: ObjectKey(n),
            direction: DismissDirection.endToStart,
            background: Container(margin: const EdgeInsets.only(bottom: 10), alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 22), decoration: BoxDecoration(color: C.rose, borderRadius: BorderRadius.circular(20)), child: const Icon(Icons.delete_outline_rounded, color: C.roseInk)),
            onDismissed: (_) {
              s.notes.remove(n);
              s.save();
            },
            child: AppCard(
              margin: const EdgeInsets.only(bottom: 10),
              radius: 20,
              color: n.read ? C.card : const Color(0xFFF1F9F4),
              onTap: () {
                n.read = true;
                s.save();
                if (n.type == 'order') push(context, const OrdersScreen());
              },
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                IconBox(n.type == 'order' ? Icons.local_shipping_outlined : Icons.eco_outlined, size: 38, color: n.type == 'order' ? C.lavender : C.mint, iconColor: n.type == 'order' ? C.lavenderInk : C.green),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(n.title, style: ts(13.5, w8)), Text(n.body, style: ts(12.5, w5, C.muted, 1.4)), const SizedBox(height: 4), Text('${fmtDate(n.at)} · ${clockText(n.at)}', style: ts(11, w6, C.muted))])),
                if (!n.read) const CircleAvatar(radius: 5, backgroundColor: C.orange),
              ]),
            ),
          ),
        ],
      ],
    );
  }
}

/// The bell gives a little ring every few seconds while reminders are on.
class _RingingBell extends StatefulWidget {
  const _RingingBell({required this.on});
  final bool on;
  @override
  State<_RingingBell> createState() => _RingingBellState();
}

class _RingingBellState extends State<_RingingBell> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));

  void _sync() {
    if (widget.on && !reduceMotion(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_RingingBell old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(18)),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) {
            final t = (_c.value / .35).clamp(0.0, 1.0);
            return Transform.rotate(angle: math.sin(t * math.pi * 6) * .28 * (1 - t), alignment: Alignment.topCenter, child: child);
          },
          child: Icon(widget.on ? Icons.notifications_active_rounded : Icons.notifications_off_outlined, color: Colors.white, size: 28),
        ),
      );
}

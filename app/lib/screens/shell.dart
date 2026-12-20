import 'dart:async';

import 'package:flutter/material.dart';

import '../core/motion.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/notifications.dart';
import 'brew.dart';
import 'herbs.dart';
import 'home.dart';
import 'profile.dart';
import 'routine_tab.dart';
import 'shop.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  static void goTo(BuildContext context, int tab) => context.findAncestorStateOfType<_ShellState>()?._select(tab);
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;
  StreamSubscription<ReminderTap>? _taps;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _taps = Notifications.instance.taps.stream.listen(_handle);
    final launch = Notifications.instance.launchTap;
    if (launch != null) {
      Notifications.instance.launchTap = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _handle(launch));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _taps?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The date or due cups may have changed while the app was in the background.
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
      AppScope.read(context).rescheduleReminders();
    }
  }

  void _handle(ReminderTap tap) {
    if (!mounted) return;
    final s = AppScope.read(context);
    final sub = s.subs.where((x) => x.id == tap.subId).firstOrNull;
    if (sub == null || tap.slot >= sub.cups || tap.day >= sub.days) return;
    if (tap.action == 'done') {
      s.mark(sub, tap.day, tap.slot, CheckStatus.done);
      celebrate(context, message: 'Cup complete 🌿');
    } else if (tap.action == 'snooze') {
      Notifications.instance.snooze(s, tap);
      toast(context, 'We’ll remind you again in ${s.snoozeMinutes} minutes.');
    } else {
      push(context, BrewScreen(sub: sub, day: tap.day, slot: tap.slot));
    }
  }

  void _select(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        extendBody: false,
        body: SafeArea(
          bottom: false,
          child: IndexedStack(index: _tab, children: [
            for (final (i, tab) in const [HomeTab(), RoutineTab(), HerbsTab(), ProfileTab()].indexed) TickerMode(enabled: i == _tab, child: tab),
          ]),
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(26)), boxShadow: [BoxShadow(color: Color(0x2217231D), blurRadius: 26, offset: Offset(0, -6), spreadRadius: -10)]),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 80,
              child: Row(children: [
                _item(0, Icons.home_outlined, Icons.home_rounded, s.t('home')),
                _item(1, Icons.calendar_today_outlined, Icons.calendar_month_rounded, s.t('routine')),
                Expanded(child: _centre(s)),
                _item(2, Icons.eco_outlined, Icons.eco_rounded, s.t('herbs')),
                _item(3, Icons.person_outline_rounded, Icons.person_rounded, s.t('profile')),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  /// The cup that matters now: the next unmarked one that is due or still to come, else an earlier unmarked one.
  int? _nextCup(AppState s, Subscription sub, int day) {
    final now = DateTime.now();
    final minutes = now.hour * 60 + now.minute;
    final open = [for (var c = 0; c < sub.cups; c++) if (s.checkIn(sub, day, c) == null) c];
    return open.where((c) => sub.slots[c].minutes + 120 >= minutes).firstOrNull ?? open.firstOrNull;
  }

  void _openCentre(AppState s) {
    final sub = s.activeSub;
    if (sub != null) {
      if (DateTime.now().isBefore(sub.startDate!)) {
        toast(context, 'Your routine starts on ${fmtShort(sub.startDate!)}.');
        _select(1);
        return;
      }
      final day = sub.dayIndex(DateTime.now());
      if (day == null) {
        toast(context, sub.isPaused(DateTime.now()) ? 'Your routine is paused today.' : 'No cups are scheduled today.');
        _select(1);
        return;
      }
      final cup = _nextCup(s, sub, day);
      if (cup == null) {
        toast(context, 'All of today’s cups are logged 🌿');
        _select(1);
      } else {
        showCupSheet(context, sub, day, cup);
      }
      return;
    }
    final waiting = s.pendingSub;
    push(context, waiting == null ? const PlansScreen() : TrackingScreen(sub: waiting));
  }

  /// Raised centre button. It is the everyday action: today's cup (or the box, before a routine starts).
  Widget _centre(AppState s) {
    final routine = s.activeSub != null;
    final label = s.t(routine ? 'my_cup' : 'my_box');
    // The whole button, label included, stays inside the bar so every part of it can be tapped.
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _openCentre(s),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 58,
            height: 48,
            decoration: BoxDecoration(color: C.green, borderRadius: BorderRadius.circular(19), boxShadow: [BoxShadow(color: C.green.withValues(alpha: .55), blurRadius: 16, offset: const Offset(0, 7), spreadRadius: -5)]),
            child: Icon(routine ? Icons.local_cafe_rounded : Icons.inventory_2_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 4),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textScaler: TextScaler.noScaling, style: ts(11, w8, C.green)),
        ]),
      ),
    );
  }

  Widget _item(int i, IconData icon, IconData on, String label) {
    final active = _tab == i;
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        child: InkResponse(
          onTap: () => _select(i),
          radius: 40,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            AnimatedScale(scale: active ? 1.12 : 1, duration: const Duration(milliseconds: 200), child: Icon(active ? on : icon, color: active ? C.green : C.muted, size: 25)),
            const SizedBox(height: 3),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textScaler: TextScaler.noScaling, style: ts(11, active ? w8 : w6, active ? C.green : C.muted)),
          ]),
        ),
      ),
    );
  }
}

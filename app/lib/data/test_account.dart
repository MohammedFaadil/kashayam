import 'package:flutter/material.dart' show DateTimeRange;

import '../models/models.dart';
import 'store.dart';

/// The team's test login. It exists only in the team build (SHOW_ADMIN), so testers can see
/// a running monthly routine with history on the calendar.
const kTestPhone = '9000012345';
const kTestOtp = '482916';
const kTestPhoto = 'assets/test/test_user.jpg';

/// Fills the current (empty) account with a monthly plan that is part-way through, plus an earlier box.
void seedTestAccount(AppState s, {DateTime? now}) {
  final clock = now ?? DateTime.now();
  final today = Subscription.dateOnly(clock);
  s
    ..onboarded = true
    ..safetyReviewed = true
    ..conditions = {}
    ..focus = {'digestive', 'immunity'}
    ..customBox = false
    ..picks = {}
    ..slots = [CupSlot(MealTime.beforeBreakfast), CupSlot(MealTime.afterLunch), CupSlot(MealTime.afterDinner)]
    ..profile = (UserProfile(name: 'Abu Bakkar', phone: kTestPhone, age: '32', gender: 'Male', diet: 'Vegetarian', pin: '560038')..photo = kTestPhoto)
    ..addresses = [Address(label: 'Home', name: 'Abu Bakkar', phone: kTestPhone, line: '14 Garden Road, Indiranagar', city: 'Bengaluru, Karnataka', pin: '560038')]
    ..subs = []
    ..checkins = {}
    ..notes = []
    ..tickets = []
    ..feedback = []
    ..family = []
    ..points = 0;

  List<WeekPlan> weeks(int days, int seed) => s.preview(days, seed: seed).weeks;
  List<CupSlot> copy() => s.slots.map((c) => CupSlot(c.meal, minutes: c.minutes)).toList();

  // the running monthly box: started 11 days ago, with one travel day in between
  final start = Subscription.addDays(today, -11);
  final pausedDay = Subscription.addDays(today, -6);
  final monthly = Subscription(
    id: 'KSH-248113', planId: 'monthly', planName: 'Monthly', days: 30, amount: 1500, code: 'TESTBX30', payment: 'UPI',
    slots: copy(), focus: s.focus.toList(), weeks: weeks(30, 11), address: s.addresses.first,
    orderedOn: Subscription.addDays(start, -5), stage: kOrderStages.length - 1, startDate: start,
    pauses: [DateTimeRange(start: pausedDay, end: pausedDay)],
  );

  // an earlier starter box that has finished
  final oldStart = Subscription.addDays(start, -24);
  final starter = Subscription(
    id: 'KSH-201407', planId: 'starter', planName: 'Starter', days: 15, amount: 850, code: 'TESTBX15', payment: 'Card',
    slots: copy(), focus: const ['general'], weeks: weeks(15, 5), address: s.addresses.first,
    orderedOn: Subscription.addDays(oldStart, -4), stage: kOrderStages.length - 1, startDate: oldStart,
  );
  s.subs = [monthly, starter];

  DateTime at(DateTime d, int minutes) => DateTime(d.year, d.month, d.day, minutes ~/ 60, minutes % 60);
  void done(Subscription sub, DateTime date, int day, int cup, {CheckStatus status = CheckStatus.done, bool late = false}) {
    s.checkins['${sub.id}|$day|$cup'] = CheckIn(status, at(date, sub.slots[cup].minutes + 6), late: late);
    if (status == CheckStatus.done) s.points += 5;
  }

  for (var offset = 0; offset < 15; offset++) {
    final date = Subscription.addDays(oldStart, offset);
    for (var c = 0; c < 3; c++) {
      if ((offset * 3 + c) % 11 != 4) done(starter, date, offset, c);
    }
  }

  // A realistic mix: full days, a partly logged day, a skipped cup, a late entry and an unlogged day.
  for (var date = start; !date.isAfter(today); date = Subscription.addDays(date, 1)) {
    final day = monthly.dayIndex(date);
    if (day == null) continue;
    if (date == today) {
      final minutes = clock.hour * 60 + clock.minute;
      if (minutes > monthly.slots.first.minutes) done(monthly, date, day, 0);
      continue;
    }
    final ago = today.difference(date).inDays;
    for (var c = 0; c < 3; c++) {
      if (ago == 8) continue; // nothing logged
      if (ago == 3 && c == 2) continue; // evening forgotten
      if (ago == 5 && c == 1) {
        done(monthly, date, day, c, status: CheckStatus.skipped);
        continue;
      }
      done(monthly, date, day, c, late: ago == 2 && c == 0);
    }
  }

  s.points += 300;
  s.notes = [
    Note('reminder', 'You are doing well 🌿', 'You have logged cups on most days of this box.', clock.subtract(const Duration(hours: 20))),
    Note('order', 'Box activated', 'Your 30-day routine started on ${fmtDate(start)}.', at(start, 7 * 60)),
    Note('order', 'Order ${monthly.id}: Delivered', 'Your box has arrived.', at(Subscription.addDays(start, -1), 16 * 60), read: true),
  ];
}

import 'package:kashayam/screens/activate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashayam/data/seed_blends.dart';
import 'package:kashayam/data/store.dart';
import 'package:kashayam/data/test_account.dart';
import 'package:kashayam/services/reminder_plan.dart';
import 'package:kashayam/models/models.dart';
import 'package:kashayam/services/schedule_engine.dart';

List<CupSlot> cups(int n) => n == 2
    ? [CupSlot(MealTime.beforeBreakfast), CupSlot(MealTime.afterDinner)]
    : [CupSlot(MealTime.beforeBreakfast), CupSlot(MealTime.afterLunch), CupSlot(MealTime.beforeDinner)];

PlanResult run({int days = 90, int n = 3, List<String> focus = const ['general'], Set<String> cond = const {}, List<Blend>? blends, int seed = 7}) =>
    ScheduleEngine.build(blends: blends ?? seedBlends(), slots: cups(n), days: days, focus: focus, conditions: cond, excludedHerbs: const {'pongam', 'neem'}, seed: seed);

void expectNoHerbRepeat(PlanResult r, List<Blend> blends, {int gap = 4}) {
  final byId = {for (final b in blends) b.id: b};
  final weeks = [for (final w in r.weeks) [for (final id in w.blendIds) if (id != null) ...byId[id]!.herbIds]];
  for (var w = 0; w < weeks.length; w++) {
    expect(weeks[w].toSet().length, weeks[w].length, reason: 'week $w uses a herb twice');
    for (var k = w + 1; k < weeks.length && k < w + gap; k++) {
      if (r.weeks[k].repeats) continue;
      expect(weeks[w].toSet().intersection(weeks[k].toSet()), isEmpty, reason: 'herb repeated between week $w and $k');
    }
  }
}

void main() {
  group('rotation', () {
    for (final days in [15, 30, 60, 90]) {
      for (final n in [2, 3]) {
        test('$days days, $n cups: full box and no herb repeats within 4 weeks', () {
          final r = run(days: days, n: n);
          expect(r.blocked, isNull);
          expect(r.weeks.length, (days / 7).ceil());
          expect(r.hasRepeats, isFalse);
          expectNoHerbRepeat(r, seedBlends());
          expect(ScheduleEngine.boxContents(r.weeks, days).values.fold(0, (a, b) => a + b), days * n);
        });
      }
    }

    test('blends change from one week to the next', () {
      final r = run();
      for (var w = 1; w < r.weeks.length; w++) {
        expect(r.weeks[w].blendIds, isNot(r.weeks[w - 1].blendIds));
      }
    });

    test('healthy routine is randomised by seed', () {
      final plans = {for (var s = 0; s < 8; s++) run(seed: s).weeks.first.blendIds.join(',')};
      expect(plans.length, greaterThan(1));
    });

    test('too few blends is flagged, never silently repeated', () {
      final few = seedBlends().take(4).toList();
      final r = run(days: 30, blends: few);
      expect(r.hasRepeats, isTrue);
    });
  });

  group('repeat limit', () {
    /// Weeks used by each Kashayam across all cups.
    Map<String, List<int>> uses(PlanResult r) {
      final out = <String, List<int>>{};
      for (var w = 0; w < r.weeks.length; w++) {
        for (final id in r.weeks[w].blendIds) {
          if (id != null) (out[id] ??= []).add(w);
        }
      }
      return out;
    }

    void expectWithinLimit(PlanResult r, int days, String reason) {
      final limit = {15: 1, 30: 2, 60: 4, 90: 6}[days]!;
      uses(r).forEach((id, weeks) {
        expect(weeks.toSet().length, weeks.length, reason: '$reason: $id twice in one week');
        expect(weeks.length, lessThanOrEqualTo(limit), reason: '$reason: $id used ${weeks.length} times');
        for (var i = 1; i < weeks.length; i++) {
          expect(weeks[i] - weeks[i - 1], greaterThan(1), reason: '$reason: $id back to back');
        }
        for (var i = 2; i < weeks.length; i++) {
          expect(weeks[i] - weeks[i - 2], greaterThanOrEqualTo(5), reason: '$reason: $id three times in a month');
        }
      });
    }

    test('plan limits are 1, 2, 4 and 6', () {
      expect([for (final w in [3, 5, 9, 13]) ScheduleEngine.planLimit(w)], [1, 2, 4, 6]);
    });

    test('recommended boxes keep the limit for every plan, with and without health concerns', () {
      for (final days in [15, 30, 60, 90]) {
        for (final focus in [['general'], ['digestive'], ['stress', 'immunity'], ['bpchol', 'heart']]) {
          for (var seed = 0; seed < 10; seed++) {
            expectWithinLimit(run(days: days, focus: focus, seed: seed), days, '$days $focus $seed');
          }
        }
      }
    });

    test('own box refuses back-to-back and over-limit choices, and fill keeps the limit', () async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: []);
      final m = s.slots.first.meal;
      final a = s.optionsFor(m).first.id;
      expect(s.addPick(m, a, 5, week: 0), isTrue);
      expect(s.addPick(m, a, 5, week: 1), isFalse);
      expect(s.pickIssue(m, a, 1, 5), contains('Not two weeks running'));
      expect(s.addPick(m, a, 5, week: 2), isTrue);
      expect(s.addPick(m, a, 5, week: 4), isFalse);
      expect(s.pickIssue(m, a, 4, 5), contains('Max 2 a month'));
      // without a week it takes the first one that may have it, here none
      expect(s.addPick(m, a, 5), isFalse);
      // switching to the 15-day plan: the second copy is now one too many
      expect(s.repeatProblem(3), (0, 2));
      expect(s.repeatProblem(5), isNull);

      for (final plan in s.plans) {
        for (final focus in [{'general'}, {'digestive'}]) {
          s.focus = focus;
          s.picks = {};
          s.fillRemaining(AppState.weeksIn(plan.days));
          expectWithinLimit(s.preview(plan.days), plan.days, 'fill ${plan.id} $focus');
          expect(s.repeatProblem(AppState.weeksIn(plan.days)), isNull);
        }
      }
    });

    test('every choice offered for a cup matches its before or after food timing', () async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: []);
      for (final focus in [{'general'}, {'digestive'}, {'bpchol'}, {'stress', 'women'}]) {
        s.focus = focus;
        for (final m in MealTime.values) {
          for (final b in [...s.optionsFor(m), ...s.recommendedFor(m)]) {
            expect(b.food, m.isBefore ? 'before' : 'after', reason: '${b.id} at $m');
          }
        }
      }
    });
  });

  group('food timing', () {
    final byId = {for (final b in seedBlends()) b.id: b};

    test('every before/after combination fills 90 days with matching blends and no repeats', () {
      for (var mask = 0; mask < 8; mask++) {
        final slots = [for (var p = 0; p < 3; p++) CupSlot(MealTimeX.of(p, mask & (1 << p) != 0))];
        for (var seed = 0; seed < 20; seed++) {
          final r = ScheduleEngine.build(blends: seedBlends(), slots: slots, days: 90, focus: ['general'], conditions: {}, excludedHerbs: {}, seed: seed);
          for (final w in r.weeks) {
            for (var c = 0; c < 3; c++) {
              expect(w.blendIds[c], isNotNull);
              expect(byId[w.blendIds[c]]!.fits(slots[c].meal), isTrue, reason: '${w.blendIds[c]} at ${slots[c].meal}');
            }
          }
          expect(r.hasRepeats, isFalse, reason: 'mask $mask seed $seed');
          expectNoHerbRepeat(r, seedBlends());
        }
      }
    });

    test('own box: week N gets the Nth choice, nothing is added, wrong or unsafe choices are ignored', () {
      final slots = [CupSlot(MealTime.beforeBreakfast), CupSlot(MealTime.afterDinner)];
      final picks = {MealTime.beforeBreakfast.index: ['k_tulsi', 'k_amla'], MealTime.afterDinner.index: ['k_fennel']};
      final r = ScheduleEngine.buildOwn(blends: seedBlends(), slots: slots, days: 30, focus: ['general'], conditions: {}, excludedHerbs: {}, picks: picks);
      expect([for (final w in r.weeks) w.blendIds[0]], ['k_tulsi', 'k_amla', null, null, null]);
      expect([for (final w in r.weeks) w.blendIds[1]], ['k_fennel', null, null, null, null]);
      expect(ScheduleEngine.boxContents(r.weeks, 30).values.fold(0, (a, b) => a + b), 21);

      final wrong = ScheduleEngine.buildOwn(blends: seedBlends(), slots: slots, days: 7, focus: ['general'], conditions: {'meds'}, excludedHerbs: {}, picks: {MealTime.beforeBreakfast.index: ['k_cumin', 'k_gingerlemon']});
      expect(wrong.weeks.first.blendIds[0], isNull);
    });

    test('every Kashayam is before or after food and recommended at exactly one timing', () {
      final all = seedBlends().where((b) => b.available).toList();
      expect(all.length, greaterThanOrEqualTo(70));
      for (final b in all) {
        expect(b.food, anyOf('before', 'after'), reason: b.id);
        expect(b.home, isNotNull, reason: b.id);
        expect(b.fits(b.home!), isTrue, reason: b.id);
      }
      for (final m in MealTime.values) {
        expect(all.where((b) => b.home == m).length, greaterThanOrEqualTo(11), reason: '$m');
      }
    });

    test('recommended lists for a day never repeat each other, with or without a health concern', () async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: []);
      for (final focus in [{'general'}, {'digestive'}, {'bpchol'}, {'heart', 'sugar'}, {'stress', 'immunity'}]) {
        s.focus = focus;
        for (var mask = 0; mask < 8; mask++) {
          s.slots = [for (var p = 0; p < 3; p++) CupSlot(MealTimeX.of(p, mask & (1 << p) != 0))];
          final lists = [for (final c in s.slots) s.recommendedFor(c.meal)];
          final flat = lists.expand((l) => l).map((b) => b.id).toList();
          expect(flat.toSet().length, flat.length, reason: '$focus $mask repeats');
          for (var c = 0; c < 3; c++) {
            expect(lists[c], isNotEmpty, reason: '$focus $mask cup $c');
            expect(lists[c].every((b) => b.fits(s.slots[c].meal)), isTrue);
          }
        }
      }
    });

    test('every health concern has matching choices both before and after food, after its safety filter', () async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: []);
      for (final f in kFocuses.where((f) => f.id != 'general')) {
        s.focus = {f.id};
        for (final m in [MealTime.beforeLunch, MealTime.afterLunch]) {
          expect(s.optionsFor(m).where((b) => b.focus.contains(f.id)), isNotEmpty, reason: '${f.id} $m');
        }
      }
    });

    test('own box can never hold more than the plan: limit, remove, replace, fill', () async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: []);
      s.focus = {'bpchol'};
      for (final plan in s.plans) {
        s.picks = {};
        s.planDraft = plan.id;
        final weeks = AppState.weeksIn(plan.days);
        final m = s.slots.first.meal;
        final options = s.optionsFor(m);
        var added = 0;
        for (var i = 0; i < weeks + 5; i++) {
          if (s.addPick(m, options[i % options.length].id, weeks)) added++;
        }
        expect(added, weeks);
        expect(s.chosen(m, weeks).length, weeks);
        s.removePickAt(m, 0);
        expect(s.chosen(m, weeks).length, weeks - 1);
        expect(s.addPick(m, options.last.id, weeks), isTrue);
        s.fillRemaining(weeks);
        final r = s.preview(plan.days);
        expect(ScheduleEngine.boxContents(r.weeks, plan.days).values.fold(0, (a, b) => a + b), plan.sachets(s.slots.length), reason: plan.id);
        for (final c in s.slots) {
          expect(s.chosen(c.meal, 1000).length, lessThanOrEqualTo(weeks));
        }
      }
    });

    test('choosing a concern also applies its safety filter', () async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: []);
      s.focus = {'sugar'};
      for (final m in MealTime.values) {
        expect(s.optionsFor(m).any((b) => b.cautions.contains('diabetes')), isFalse);
      }
    });

    test('saved data from an older catalogue is upgraded', () async {
      final store = MemoryStorage();
      store.data = '{"blends":[{"id":"k_tulsi","name":"Tulsi Kashayam","herbIds":["tulsi"],"food":"any","stock":42,"note":"Sample blend."},{"id":"k_mine","name":"My Own","herbIds":["mint"],"food":"after"}]}';
      final s = AppState(store);
      await s.load(herbsOverride: []);
      expect(s.blend('k_tulsi')!.food, 'before');
      expect(s.blend('k_tulsi')!.stock, 42);
      expect(s.blend('k_tulsi')!.note, isNot(contains('Sample')));
      expect(s.blend('k_mine'), isNotNull);
      expect(s.blends.length, greaterThan(80));
    });
  });

  group('safety', () {
    for (final c in kBlockingConditions) {
      test('"$c" blocks automatic planning', () => expect(run(cond: {c}).blocked, isNotNull));
    }

    test('cautioned blends are never scheduled', () {
      final r = run(days: 30, cond: {'meds', 'bp'});
      final byId = {for (final b in seedBlends()) b.id: b};
      for (final w in r.weeks) {
        for (final id in w.blendIds.whereType<String>()) {
          expect(byId[id]!.cautions.any({'meds', 'bp'}.contains), isFalse);
        }
      }
    });

    test('excluded herbs are never scheduled, even in a priority blend', () {
      final blends = [...seedBlends(), Blend(id: 'bad', name: 'Bad', herbIds: ['neem'], local: true, approved: true, priority: 0)];
      final r = run(blends: blends);
      expect(r.weeks.any((w) => w.blendIds.contains('bad')), isFalse);
    });

    test('a medical concern is matched and flagged for the doctor note', () {
      final r = run(focus: ['bpchol'], days: 15);
      expect(r.medical, ['bpchol']);
      final byId = {for (final x in seedBlends()) x.id: x};
      expect(r.weeks.first.blendIds.whereType<String>().any((id) => byId[id]!.focus.contains('bpchol')), isTrue);
    });
  });

  test('chosen focus is preferred', () {
    final r = run(days: 7, n: 2, focus: ['digestive']);
    final byId = {for (final b in seedBlends()) b.id: b};
    expect(r.weeks.first.blendIds.every((id) => byId[id]!.focus.contains('digestive')), isTrue);
  });

  group('app state', () {
    Future<AppState> fresh(MemoryStorage store) async {
      final s = AppState(store);
      await s.load(herbsOverride: []);
      return s;
    }

    Address address() => Address(label: 'Home', name: 'Priya', phone: '9876543210', line: '12 Garden Road', city: 'Bengaluru', pin: '560001');

    test('order, activate, check in, pause and reload', () async {
      final store = MemoryStorage();
      final s = await fresh(store);
      final plan = s.plans[1];
      final sub = s.placeOrder(plan, address(), 'UPI', s.preview(plan.days));
      expect(sub.totalServings, 90);
      expect(sub.amount, 1500);
      expect(sub.code.length, 8);

      final today = Subscription.dateOnly(DateTime.now());
      expect(s.activate(sub.code, today), contains('not marked as delivered'));
      s.setOrderStage(sub, kOrderStages.length - 1);
      expect(s.activate('WRONG123', today), contains('does not match'));
      expect(s.activate(sub.code, today), isNull);
      expect(s.activate(sub.code, today), contains('already been activated'));

      s.mark(sub, 0, 0, CheckStatus.done);
      s.mark(sub, 0, 1, CheckStatus.skipped);
      var p = s.progress(sub, now: DateTime(today.year, today.month, today.day, 23, 59));
      expect([p.done, p.skipped, p.notMarked], [1, 1, 1]);
      expect(p.done + p.skipped + p.notMarked + p.pending, 90);

      final end = sub.endDate!;
      final from = Subscription.addDays(today, 3);
      s.pause(sub, DateTimeRange(start: from, end: Subscription.addDays(from, 6)));
      expect(sub.endDate, Subscription.addDays(end, 7));
      expect(sub.dayIndex(from), isNull);
      expect(sub.dayIndex(Subscription.addDays(from, 7)), 3);

      await Future<void>.delayed(const Duration(milliseconds: 20));
      final again = await fresh(store);
      expect(again.subs.single.id, sub.id);
      expect(again.subs.single.weeks.length, sub.weeks.length);
      expect(again.checkIn(again.subs.single, 0, 0)!.status, CheckStatus.done);
      expect(again.subs.single.endDate, sub.endDate);
    });

    test('two cups gives a two-cup box and price; stock reduces', () async {
      final s = await fresh(MemoryStorage());
      s.slots = cups(2);
      final before = s.blends.fold(0, (a, b) => a + b.stock);
      final sub = s.placeOrder(s.plans[0], address(), 'Card', s.preview(15));
      expect(sub.totalServings, 30);
      expect(sub.amount, 600);
      expect(before - s.blends.fold(0, (a, b) => a + b.stock), 30);
    });

    test('safety answers changed after ordering are detected on the current box', () async {
      final s = await fresh(MemoryStorage());
      final sub = s.placeOrder(s.plans[1], address(), 'UPI', s.preview(30));
      expect(s.boxConflicts(sub), isFalse);
      s.conditions = {'pregnant'};
      expect(s.boxConflicts(sub), isTrue);
      expect(s.conflicts(s.blend(sub.weeks.first.blendIds.first)), isTrue);
      s.conditions = {};
      expect(s.boxConflicts(sub), isFalse);
    });

    test('each phone number keeps its own data across logout and login, even after a restart', () async {
      final store = MemoryStorage();
      final s = await fresh(store);
      expect(s.login('9111111111'), isFalse);
      s.profile.name = 'Meera';
      s.onboarded = true;
      s.placeOrder(s.plans[1], address(), 'UPI', s.preview(30));
      await s.logout();
      expect(s.loggedIn, isFalse);
      expect(s.subs, isEmpty);
      expect(s.profile.name, '');
      expect(s.login('9222222222'), isFalse);
      expect(s.subs, isEmpty, reason: 'another person must not see the first one’s box');
      await s.logout();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final again = await fresh(store);
      expect(again.loggedIn, isFalse);
      expect(again.login('9111111111'), isTrue);
      expect(again.profile.name, 'Meera');
      expect(again.subs.length, 1);
      expect(again.onboarded, isTrue);
    });

    test('data saved before accounts existed stays signed in', () async {
      final store = MemoryStorage()..data = '{"onboarded":true,"profile":{"name":"Old User","phone":"9333333333"}}';
      final s = await fresh(store);
      expect(s.account, '9333333333');
      expect(s.profile.name, 'Old User');
    });

    test('a saved test account is renamed, keeping its history', () async {
      final store = MemoryStorage()..data = '{"onboarded":true,"account":"9000012345","profile":{"name":"Arjun Kumar","phone":"9000012345"},"addresses":[{"label":"Home","name":"Arjun Kumar","phone":"9000012345","line":"14 Garden Road","city":"Bengaluru","pin":"560038"}],"points":99}';
      final s = await fresh(store);
      expect(s.profile.name, 'Abu Bakkar');
      expect(s.profile.firstName, 'Abu Bakkar');
      expect(s.addresses.single.name, 'Abu Bakkar');
      expect(s.points, 99);
      expect(UserProfile(name: 'Priya Raman').firstName, 'Priya');
    });

    test('the team test account has a monthly box in progress with a varied calendar', () async {
      final s = await fresh(MemoryStorage());
      s.login(kTestPhone);
      final now = DateTime.now();
      final noon = DateTime(now.year, now.month, now.day, 12);
      seedTestAccount(s, now: noon);
      final sub = s.activeSub!;
      expect([sub.planId, sub.days, sub.cups], ['monthly', 30, 3]);
      expect(sub.weeks.expand((w) => w.blendIds), isNot(contains(null)));
      final p = s.progress(sub, now: noon);
      expect(p.done, greaterThan(20));
      expect(p.skipped, greaterThan(0));
      expect(p.notMarked, greaterThan(0));
      expect(sub.pauses, isNotEmpty);
      expect(s.subs.where((x) => x.state == SubState.completed), isNotEmpty);
    });

    test('reminders: right times, follow-ups, none for logged or paused cups, and an ending alert', () async {
      final s = await fresh(MemoryStorage());
      final sub = s.placeOrder(s.plans[0], address(), 'UPI', s.preview(15));
      final today = Subscription.dateOnly(DateTime.now());
      sub.startDate = today;
      final dawn = DateTime(today.year, today.month, today.day, 5);
      expect(planReminders(s, dawn), isEmpty, reason: 'reminders are off');
      s.remindersOn = true;
      var plan = planReminders(s, dawn);
      final todays = plan.where((r) => r.sub == sub && r.day == 0 && r.kind == ReminderKind.cup).toList();
      expect(todays.map((r) => r.slot), [0, 1, 2]);
      expect(todays.first.when, DateTime(today.year, today.month, today.day, 7));
      final nudge = plan.firstWhere((r) => r.kind == ReminderKind.followUp);
      expect(nudge.when, DateTime(today.year, today.month, today.day, 7, kFollowUpMinutes));
      expect(plan.where((r) => r.kind == ReminderKind.ending), isNotEmpty);
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i].when.isBefore(plan[i - 1].when), isFalse);
      }
      s.mark(sub, 0, 0, CheckStatus.done);
      plan = planReminders(s, dawn);
      expect(plan.where((r) => r.isCup && r.day == 0 && r.slot == 0), isEmpty);
      s.followUp = false;
      sub.slots[1].enabled = false;
      plan = planReminders(s, dawn);
      expect(plan.where((r) => r.kind == ReminderKind.followUp), isEmpty);
      expect(plan.where((r) => r.isCup && r.slot == 1), isEmpty);
      sub.pauses = [DateTimeRange(start: today, end: today)];
      expect(planReminders(s, dawn).where((r) => r.isCup && r.when.day == today.day), isEmpty);
    });

    test('rupee formatting uses Indian grouping', () {
      expect(rupees(850), '₹850');
      expect(rupees(1500), '₹1,500');
      expect(rupees(123456), '₹1,23,456');
    });
  });

  test('the test account has its picture, also when it was saved without one', () async {
    final storage = MemoryStorage();
    final s = AppState(storage);
    await s.load(herbsOverride: []);
    s.login(kTestPhone);
    seedTestAccount(s);
    expect(s.profile.photo, kTestPhoto);
    s.profile.photo = '';
    s.save();
    await Future<void>.delayed(const Duration(milliseconds: 20)); // saving happens in the background
    final again = AppState(storage);
    await again.load(herbsOverride: []);
    expect(again.profile.photo, kTestPhoto);
    again.login('9876543210');
    expect(again.profile.photo, isEmpty);
    again.login(kTestPhone);
    expect(again.profile.photo, kTestPhoto);
  });

  group('box activation by QR code', () {
    test('reads a box label or a typed code and rejects other QR codes', () {
      expect(boxCodeFrom(boxQrData('AB23CD45')), 'AB23CD45');
      expect(boxCodeFrom(' ab23-cd45 '), 'AB23CD45');
      expect(boxCodeFrom('https://example.com'), isNull);
      expect(boxCodeFrom('KASHAYAM:123'), isNull);
    });

    test('only a delivered, unused box of this phone can be activated', () async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: []);
      expect(s.activationError('AB23CD45'), contains('does not match'));
      final sub = s.placeOrder(s.plans[0], Address(label: 'Home', name: 'A', phone: '9000000000', line: '1 Garden Road', city: 'Bengaluru', pin: '560038'), 'UPI', s.preview(15));
      expect(s.activationError(sub.code), contains('not marked as delivered'));
      while (sub.stage < kOrderStages.length - 1) {
        s.setOrderStage(sub, sub.stage + 1);
      }
      expect(s.activationError(sub.code), isNull);
      expect(s.activate(sub.code, DateTime.now()), isNull);
      expect(s.activationError(sub.code), contains('already been activated'));
    });
  });

}

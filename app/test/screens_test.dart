import 'package:kashayam/screens/settings_screens.dart';
import 'package:kashayam/screens/sachet_reveal.dart';
import 'package:kashayam/screens/sachets.dart';
// Renders every screen at a normal and a small phone size. Any layout overflow or build error fails the test.
// Pictures:  flutter test test/screens_test.dart --update-goldens --dart-define=SHOTS=true
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashayam/core/theme.dart';
import 'package:kashayam/data/store.dart';
import 'package:kashayam/data/test_account.dart';
import 'package:kashayam/models/models.dart';
import 'package:kashayam/screens/activate.dart';
import 'package:kashayam/screens/admin.dart';
import 'package:kashayam/screens/box_builder.dart';
import 'package:kashayam/screens/brew.dart';
import 'package:kashayam/screens/herbs.dart';
import 'package:kashayam/screens/notification_screens.dart';
import 'package:kashayam/screens/routine_tab.dart';
import 'package:kashayam/screens/onboarding.dart';
import 'package:kashayam/screens/profile.dart';
import 'package:kashayam/screens/routine.dart';
import 'package:kashayam/screens/progress_screen.dart';
import 'package:kashayam/screens/shell.dart';
import 'package:kashayam/screens/shop.dart';

const shots = bool.fromEnvironment('SHOTS');

Future<void> loadFonts() async {
  Future<void> load(String family, String path) async {
    final bytes = File(path).readAsBytesSync();
    await (FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  }

  await load('Jakarta', 'assets/fonts/PlusJakartaSans.ttf');
  final root = Platform.environment['FLUTTER_ROOT']!;
  await load('MaterialIcons', '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
}

void main() {
  ScanScreen.useCamera = false; // there is no camera in tests
  late List<Herb> herbs;
  setUpAll(() async {
    await loadFonts();
    herbs = (jsonDecode(File('assets/data/herbs.json').readAsStringSync()) as List).map((e) => Herb.fromJson(Map<String, dynamic>.from(e))).toList();
  });

  Future<AppState> makeState({bool active = true, String lang = 'en'}) async {
    final s = AppState(MemoryStorage());
    await s.load(herbsOverride: herbs);
    s
      ..account = '9876543210'
      ..onboarded = true
      ..safetyReviewed = true
      ..lang = lang
      ..profile = UserProfile(name: 'Priya Raman', phone: '9876543210', age: '28', pin: '560001', gender: 'Female');
    s.addresses = [Address(label: 'Home', name: 'Priya Raman', phone: '9876543210', line: '12 Garden Road, Indiranagar', city: 'Bengaluru, Karnataka', pin: '560038')];
    if (active) {
      final sub = s.placeOrder(s.plans[1], s.addresses.first, 'UPI', s.preview(30));
      sub.stage = kOrderStages.length - 1;
      sub.startDate = Subscription.addDays(Subscription.dateOnly(DateTime.now()), -4);
      for (var d = 0; d < 4; d++) {
        for (var c = 0; c < 3; c++) {
          if (!(d == 2 && c == 1)) s.checkins['${sub.id}|$d|$c'] = CheckIn(CheckStatus.done, DateTime.now());
        }
      }
      s.checkins['${sub.id}|4|0'] = CheckIn(CheckStatus.done, DateTime.now());
    }
    return s;
  }

  final screens = <String, (Widget Function(AppState), bool)>{
    '01_intro': ((s) => const IntroScreen(), true),
    '02_login': ((s) => const LoginScreen(), true),
    '03_otp': ((s) => const OtpScreen(phone: '9876543210'), true),
    '04_profile_setup': ((s) => const ProfileSetupScreen(), true),
    '05_focus': ((s) => const FocusScreen(setup: true), true),
    '06_cups': ((s) => const CupsScreen(setup: true), true),
    '07_reminders_allow': ((s) => const AllowRemindersScreen(), true),
    '08_home': ((s) => const Shell(), true),
    '09_home_new_user': ((s) => const Shell(), false),
    '10_plans': ((s) => const PlansScreen(), false),
    '11_box_preview': ((s) => const BoxPreviewScreen(planId: 'monthly'), false),
    '12_address': ((s) => const AddressScreen(planId: 'monthly'), false),
    '13_address_form': ((s) => const AddressForm(), false),
    '14_payment': ((s) => PaymentScreen(planId: 'monthly', address: s.addresses.first), false),
    '15_confirmation': ((s) => ConfirmationScreen(sub: s.subs.first), true),
    '16_tracking': ((s) => TrackingScreen(sub: s.subs.first), true),
    '17_issue': ((s) => ReportIssueScreen(orderId: s.subs.first.id), true),
    '18_orders': ((s) => const OrdersScreen(), true),
    '19_scan': ((s) => const ScanScreen(), false),
    '20_code': ((s) => const CodeEntryScreen(), true),
    '21_start_date': ((s) => StartDateScreen(code: s.subs.first.code), true),
    '22_brew': ((s) => BrewScreen(sub: s.subs.first, day: 4, slot: 1), true),
    '23_routine': ((s) => const Scaffold(body: SafeArea(child: RoutineTab())), true),
    '24_week_plan': ((s) => WeekPlanScreen(sub: s.subs.first), true),
    '25_insights': ((s) => const InsightsScreen(), true),
    '26_herbs_ours': ((s) => const Scaffold(body: SafeArea(child: HerbsTab())), true),
    '27_herb_detail': ((s) => const HerbDetailScreen(herbId: 'tulsi'), true),
    '28_blend_detail': ((s) => const BlendDetailScreen(blendId: 'k_tulsi'), true),
    '29_profile': ((s) => const Scaffold(body: SafeArea(child: ProfileTab())), true),
    '30_reminders': ((s) => const ReminderScreen(), true),
    '31_inbox': ((s) => const InboxScreen(), true),
    '32_pause': ((s) => const PauseScreen(), true),
    '33_rewards': ((s) => const RewardsScreen(), true),
    '35_help': ((s) => const HelpScreen(), true),
    '36_feedback': ((s) => const FeedbackScreen(), true),
    '38_settings': ((s) => const SettingsScreen(), true),
    '39_language': ((s) => const LanguageScreen(), true),
    '40_admin_gate': ((s) => const AdminGate(), true),
    '41_admin_home': ((s) => const AdminHome(), true),
    '42_admin_blends': ((s) => const AdminBlends(), true),
    '43_admin_blend_edit': ((s) => const BlendEditor(blendId: 'k_tulsi'), true),
    '44_admin_herbs': ((s) => const AdminHerbs(), true),
    '45_admin_herb_edit': ((s) => const HerbEditor(herbId: 'tulsi'), true),
    '46_admin_stock': ((s) => const AdminStock(), true),
    '47_admin_orders': ((s) => const AdminOrders(), true),
    '48_admin_plans': ((s) => const AdminPlans(), true),
    '49_admin_reports': ((s) => const AdminTickets(), true),
    '50_credits': ((s) => const CreditsScreen(), true),
    '51_splash_art': ((s) => const SplashScreen(), true),
  };

  Future<void> render(WidgetTester tester, AppState s, Widget screen, Size size) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppScope(state: s, child: MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(), home: screen)));
    await tester.pump(const Duration(milliseconds: 900));
    if (shots) {
      for (var round = 0; round < 2; round++) {
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate().toList()) {
            await precacheImage((e.widget as Image).image, e, onError: (_, _) {});
          }
        });
        await tester.pump(const Duration(milliseconds: 400));
      }
    }
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

  for (final entry in screens.entries) {
    testWidgets(entry.key, (tester) async {
      final s = await makeState(active: entry.value.$2 || entry.key == '15_confirmation');
      if (entry.key == '19_scan' || entry.key == '10_plans') s.addresses = s.addresses;
      await render(tester, s, entry.value.$1(s), const Size(392, 850));
      expect(tester.takeException(), isNull);
      if (shots) await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/${entry.key}.png'));
      await finish(tester);
    });

    if (!shots) {
      testWidgets('${entry.key} small phone, large text', (tester) async {
        final s = await makeState(active: entry.value.$2);
        tester.platformDispatcher.textScaleFactorTestValue = 1.15;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await render(tester, s, entry.value.$1(s), const Size(340, 640));
        expect(tester.takeException(), isNull);
        await finish(tester);
      });
    }
  }

  for (var page = 0; page < 4; page++) {
    testWidgets('intro slide ${page + 1}', (tester) async {
      final s = await makeState(active: false);
      for (final size in const [Size(392, 850), Size(340, 640)]) {
        await render(tester, s, IntroScreen(key: ValueKey(size)), size);
        for (var i = 0; i < page; i++) {
          await tester.tap(find.text('Next'));
          for (var k = 0; k < 4; k++) {
            await tester.pump(const Duration(milliseconds: 200));
          }
        }
        if (shots) {
          await tester.runAsync(() async {
            for (final e in find.byType(Image).evaluate().toList()) {
              await precacheImage((e.widget as Image).image, e, onError: (_, _) {});
            }
          });
          await tester.pump(const Duration(milliseconds: 400));
        }
        expect(tester.takeException(), isNull);
        if (shots && size.width > 350) await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/00_intro_$page.png'));
        await finish(tester);
      }
    });
  }

  testWidgets('own box: recommended first, read one, add it, remove it, fill to exactly the plan', (tester) async {
    final s = await makeState(active: false);
    for (final size in const [Size(392, 850), Size(340, 640)]) {
      s
        ..picks = {}
        ..customBox = true
        ..focus = {'bpchol'};
      await render(tester, s, BoxPreviewScreen(key: ValueKey(size), planId: 'monthly'), size);
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 250));
        }
      }

      Future<void> reach(Finder f) async {
        for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
          await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
          await settle();
        }
        await Scrollable.ensureVisible(tester.element(f.first), alignment: .45);
        await settle();
      }

      expect(find.textContaining('Add 90 more sachets'), findsOneWidget);
      final cup = s.slots.first.meal;
      final first = s.recommendedFor(cup).first;
      expect(first.focus, contains('bpchol'));
      await reach(find.text(s.blendName(first)));
      if (shots && size.width > 350) {
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate().toList()) {
            await precacheImage((e.widget as Image).image, e, onError: (_, _) {});
          }
        });
        await settle();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/52_box_custom.png'));
      }
      await tester.tap(find.text(s.blendName(first)).first);
      await settle();
      await tester.tap(find.text('Add to Week 1'));
      await settle();
      expect(s.chosen(cup, 5), [first.id]);
      expect(find.textContaining('Add 83 more sachets'), findsOneWidget);
      s.removePick(cup, first.id);
      await settle();
      expect(find.textContaining('Add 90 more sachets'), findsOneWidget);
      s.fillRemaining(5);
      await settle();
      expect(find.text('Continue to address'), findsOneWidget);
      expect(find.text('90 of 90 sachets · 30 days'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await finish(tester);
    }
  });

  testWidgets('test login opens a running monthly plan; wrong OTP is refused; logout returns to login', (tester) async {
    final s = AppState(MemoryStorage());
    await s.load(herbsOverride: herbs);
    await render(tester, s, const LoginScreen(), const Size(392, 850));
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    Future<void> tap(String text) async {
      final f = find.text(text).last;
      await tester.ensureVisible(f);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(f);
      await settle();
    }

    await tap('Use');
    await tap('Get OTP');
    await tester.enterText(find.byType(TextField).last, '111111');
    await tester.pump();
    await tap('Verify & continue');
    expect(s.loggedIn, isFalse);
    expect(find.textContaining('not right'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '482916');
    await tester.pump();
    await tap('Verify & continue');
    expect(s.account, '9000012345');
    expect(s.activeSub, isNotNull);
    expect(find.text('Abu Bakkar 👋'), findsOneWidget);
    await tap('Routine');
    expect(find.textContaining('DAY 11 OF 30'), findsOneWidget);
    if (shots) {
      await tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate().toList()) {
          await precacheImage((e.widget as Image).image, e, onError: (_, _) {});
        }
      });
      await settle();
    }
    expect(tester.takeException(), isNull);
    await tap('Profile');
    await tester.scrollUntilVisible(find.text('Log out'), 300, scrollable: find.byType(Scrollable).last);
    await tap('Log out');
    await tap('Log out');
    expect(s.loggedIn, isFalse);
    expect(find.text('Welcome to Kashayam'), findsOneWidget);
    await finish(tester);
  });

  if (shots) {
    testWidgets('tall routine, reminders and inbox pictures', (tester) async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: herbs);
      s.login('9000012345');
      seedTestAccount(s);
      s.remindersOn = true;
      for (final e in {
        '59_routine_tall': (const Scaffold(body: SafeArea(child: RoutineTab())) as Widget, 1500.0),
        '60_reminders_tall': (const ReminderScreen() as Widget, 1500.0),
        '61_inbox': (const InboxScreen() as Widget, 850.0),
        '62_profile': (const Scaffold(body: SafeArea(child: ProfileTab())) as Widget, 850.0),
      }.entries) {
        await render(tester, s, e.value.$1, Size(392, e.value.$2));
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/${e.key}.png'));
        await finish(tester);
      }
    });
  }

  testWidgets('every photo card in a row or grid is the same size, and everyday foods are listed last', (tester) async {
    final s = await makeState();
    await render(tester, s, const Scaffold(body: SafeArea(child: HerbsTab())), const Size(392, 1400));
    final sizes = find.byType(CardLabel).evaluate().map((e) => e.size!.height.round()).toSet();
    expect(sizes, {66});
    final order = s.herbs.map((h) => h.photos.isEmpty ? 2 : (h.isEverydayFood ? 1 : 0)).toList();
    expect(order, [...order]..sort());
    expect(s.herbs.indexWhere((h) => h.id == 'carrot'), greaterThan(s.herbs.indexWhere((h) => h.id == 'vetiver')));
    await finish(tester);
  });

  if (shots) {
    testWidgets('tall progress, reminders and home pictures', (tester) async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: herbs);
      s.login('9000012345');
      seedTestAccount(s);
      s.remindersOn = true;
      for (final e in {
        '63_progress_tall': (const InsightsScreen() as Widget, 2850.0),
        '64_reminders_tall': (const ReminderScreen() as Widget, 1550.0),
        '65_home_tall': (const Shell() as Widget, 2600.0),
        '66_routine_tall': (const Scaffold(body: SafeArea(child: RoutineTab())) as Widget, 1250.0),
        '68_cups_tall': (const CupsScreen(setup: true) as Widget, 1250.0),
        '69_focus_tall': (const FocusScreen(setup: true) as Widget, 1850.0),
        '70_all_herbs': (const AllHerbsScreen() as Widget, 850.0),
        '71_profile': (const Scaffold(body: SafeArea(child: ProfileTab())) as Widget, 1350.0),
        '72_orders': (const OrdersScreen() as Widget, 900.0),
        '73_tracking': (TrackingScreen(sub: s.subs.last) as Widget, 1150.0),
        '74_settings': (const SettingsScreen() as Widget, 1050.0),
        '75_about': (const AboutScreen() as Widget, 850.0),
        '76_doc': (DocScreen.privacy as Widget, 850.0),
        '77_herbs_know': (const Scaffold(body: SafeArea(child: HerbsTab())) as Widget, 1000.0),
        '78_herb_group': (const HerbGroupScreen(category: 'flowers') as Widget, 850.0),
        '67_choose_own_tall': (
          () {
            s
              ..customBox = true
              ..planDraft = 'monthly'
              ..picks = {};
            final cup = s.slots.first.meal;
            s.addPick(cup, s.recommendedFor(cup)[0].id, 5, week: 0);
            s.addPick(cup, s.recommendedFor(cup)[1].id, 5, week: 1);
            return const BoxPreviewScreen(planId: 'monthly') as Widget;
          }(),
          1900.0
        ),
      }.entries) {
        await render(tester, s, e.value.$1, Size(392, e.value.$2));
        await tester.pump(const Duration(milliseconds: 1200));
        if (e.key == '77_herbs_know') {
          await tester.tap(find.text('Know Your Herbs').first);
          for (var round = 0; round < 3; round++) {
            await tester.pump(const Duration(milliseconds: 500));
            await tester.runAsync(() async {
              for (final img in find.byType(Image).evaluate().toList()) {
                await precacheImage((img.widget as Image).image, img, onError: (_, _) {});
              }
            });
          }
          await tester.pump(const Duration(milliseconds: 600));
        }
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/${e.key}.png'));
        await finish(tester);
      }
    });
  }

  testWidgets('the safety page button stays bright and leads a new user to the tick box', (tester) async {
    final s = AppState(MemoryStorage());
    await s.load(herbsOverride: herbs);
    s.login('9876500000');
    await render(tester, s, const FocusScreen(setup: true), const Size(360, 700));
    final button = find.widgetWithText(PrimaryButton, 'Continue · 1 selected');
    expect(tester.widget<PrimaryButton>(button).onTap, isNotNull);
    expect(tester.getTopLeft(find.text('I understand')).dy, greaterThan(700)); // off screen to begin with
    await tester.tap(button);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Tick here'), findsOneWidget);
    expect(tester.getBottomLeft(find.text('I understand')).dy, lessThan(tester.getTopLeft(button).dy));
    expect(s.safetyReviewed, isFalse);
    await tester.tap(find.text('I understand'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(button);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(s.safetyReviewed, isTrue);
    await finish(tester);
  });

  testWidgets('tapping a calendar date scrolls down to that day', (tester) async {
    final s = AppState(MemoryStorage());
    await s.load(herbsOverride: herbs);
    s.login('9000012345');
    seedTestAccount(s);
    await render(tester, s, const Scaffold(body: SafeArea(child: RoutineTab())), const Size(392, 760));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(scroll.position.pixels, 0);
    final day = find.bySemanticsLabel(RegExp('routine day')).first;
    await tester.ensureVisible(day);
    await tester.pump();
    final before = scroll.position.pixels;
    await tester.tap(day);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(scroll.position.pixels, greaterThan(before + 100));
    await finish(tester);
  });

  testWidgets('a Kashayam goes into the week being chosen', (tester) async {
    final s = AppState(MemoryStorage());
    await s.load(herbsOverride: herbs);
    final m = s.slots.first.meal;
    final options = s.optionsFor(m);
    expect(s.addPick(m, options[0].id, 5, week: 2), isTrue);
    expect(s.weekPicks(m, 5), [null, null, options[0].id, null, null]);
    s.addPick(m, options[1].id, 5, week: 0);
    s.removePickAt(m, 0); // later weeks must not move up
    expect(s.weeksWith(m, options[0].id, 5), [3]);
    final r = s.preview(30);
    expect(r.weeks[2].blendIds.first, options[0].id);
    expect(r.weeks[0].blendIds.first, isNull);
    s.fillRemaining(5);
    expect(s.weekPicks(m, 5)[2], options[0].id);
    expect(s.weekPicks(m, 5), isNot(contains(null)));
  });

  testWidgets('only the new-mix button changes the home box; opening sachets or touching the box does not', (tester) async {
    final s = AppState(MemoryStorage());
    await s.load(herbsOverride: herbs);
    s.login('9876500001');
    await render(tester, s, const Shell(), const Size(392, 850));
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    String mix() => tester.widget<KashayamBox>(find.byType(KashayamBox)).sachets.map((e) => e.name).join(', ');
    await settle();
    final first = mix();
    final box = tester.getRect(find.byType(KashayamBox));
    await tester.tapAt(Offset(box.center.dx, box.bottom - box.height * .12)); // the front of the box
    await settle();
    expect(mix(), first);
    // open and close each of the three sachets
    for (var i = 0; i < 3; i++) {
      tester.widget<KashayamBox>(find.byType(KashayamBox)).sachets[i].onTap!();
      await settle();
      expect(find.byType(SachetReveal), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await settle();
      expect(mix(), first);
    }
    await tester.ensureVisible(find.text('Show a new mix'));
    await tester.pump();
    await tester.tap(find.text('Show a new mix'));
    await settle();
    expect(mix(), isNot(first));
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('the plans slide shows one sachet count per plan, following the cups switch', (tester) async {
    final s = await makeState(active: false);
    await render(tester, s, const IntroScreen(), const Size(392, 850));
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Next'));
      await settle();
    }
    for (final n in [45, 90, 180, 270]) {
      expect(find.text('$n sachets'), findsOneWidget);
    }
    await tester.tap(find.text('2 cups a day'));
    await settle();
    for (final n in [30, 60, 120, 180]) {
      expect(find.text('$n sachets'), findsOneWidget);
    }
    expect(find.text('270 sachets'), findsNothing);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('Discover more opens the full searchable herb list', (tester) async {
    final s = await makeState();
    await render(tester, s, const Shell(), const Size(392, 850));
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    await tester.scrollUntilVisible(find.text('View all'), 400, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('View all'));
    await settle();
    await tester.tap(find.text('View all'));
    await settle();
    expect(find.byType(AllHerbsScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Ocimum tenuiflorum');
    await settle();
    expect(find.text('Tulsi'), findsWidgets);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('customer screens carry no unfinished-product wording', (tester) async {
    final banned = RegExp(r'\b(demo|sample|prototype|pending|coming soon|awaiting|not yet|draft|placeholder|preview rules|under research|verification|verified|simulat\w*)\b', caseSensitive: false);
    final s = await makeState();
    for (final e in screens.entries.where((e) => !e.key.contains('admin'))) {
      await render(tester, s, e.value.$1(s), const Size(392, 2400));
      for (final w in find.byType(Text).evaluate()) {
        final text = (w.widget as Text).data ?? (w.widget as Text).textSpan?.toPlainText() ?? '';
        expect(banned.hasMatch(text), isFalse, reason: '${e.key}: "$text"');
      }
      await finish(tester);
    }
  });

  testWidgets('add to my box sheet explains which cups suit a Kashayam', (tester) async {
    final s = await makeState(active: false);
    await render(tester, s, const BlendDetailScreen(blendId: 'k_cumin'), const Size(340, 640));
    await tester.tap(find.text('Add to my box'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.textContaining('Not suited: this is an after-food Kashayam'), findsWidgets);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  if (!shots) {
    for (final lang in ['hi', 'ta', 'te', 'kn']) {
      testWidgets('home and herbs in $lang', (tester) async {
        final s = await makeState(lang: lang);
        await render(tester, s, const Shell(), const Size(360, 740));
        expect(tester.takeException(), isNull);
        await finish(tester);
      });
    }

    testWidgets('tapping through the bottom bar and herb search works', (tester) async {
      final s = await makeState();
      await render(tester, s, const Shell(), const Size(392, 850));
      await tester.tap(find.text('Herbs'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Know Your Herbs').last);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(find.byType(TextField).first, 'Ocimum tenuiflorum');
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Tulsi'), findsWidgets);
      await tester.tap(find.text('Routine'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Profile').last);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      await finish(tester);
    });

    testWidgets('every setup step can be skipped, but a box still needs the safety check', (tester) async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: herbs);
      await render(tester, s, const ProfileSetupScreen(), const Size(392, 850));
      Future<void> tap(String text) async {
        final f = find.text(text).last;
        await tester.ensureVisible(f);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(f);
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      await tap('Skip');
      await tap('Skip');
      await tap('Skip');
      await tap('Maybe later');
      expect(s.onboarded, isTrue);
      expect(s.safetyReviewed, isFalse);
      await tap('Build my box');
      await tap('See my box');
      expect(find.text('Answer safety questions'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await finish(tester);
    });

    testWidgets('full demo journey: sign up to first check-in', (tester) async {
      final s = AppState(MemoryStorage());
      await s.load(herbsOverride: herbs);
      await render(tester, s, const IntroScreen(), const Size(392, 850));
      Future<void> tap(String text) async {
        final f = find.text(text).last;
        await tester.ensureVisible(f);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(f);
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 300));
        }
      }

      await tap('Skip');
      await tester.enterText(find.byType(TextField).first, '9876543210');
      await tester.pump();
      await tap('Get OTP');
      await tester.enterText(find.byType(TextField).last, '123456');
      await tester.pump();
      await tap('Verify & continue');
      await tester.enterText(find.byType(TextField).at(0), 'Priya');
      await tester.enterText(find.byType(TextField).at(1), '28');
      await tester.pump();
      await tap('Continue');
      await tester.scrollUntilVisible(find.text('I understand'), 300, scrollable: find.byType(Scrollable).last);
      await tap('I understand');
      await tap('Continue · 1 selected');
      await tap('Continue');
      await tap('Maybe later');
      expect(s.onboarded, isTrue);
      await tap('Build my box');
      await tap('See my box');
      await tap('Continue to address');
      await tap('Add a new address');
      final fields = ['Priya', '9876543210', '12 Garden Road', 'Bengaluru', '560038'];
      for (var i = 0; i < fields.length; i++) {
        await tester.enterText(find.byType(TextField).at(i), fields[i]);
        await tester.pump();
      }
      await tap('Save address');
      await tap('Deliver here');
      await tap('Place order · ₹1,500');
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(seconds: 1));
      await tap('Track my order');
      while (s.subs.first.stage < kOrderStages.length - 1) {
        await tap('Staff: next shipment stage');
      }
      await tap('Activate this box');
      await tap('Staff: use this order’s code');
      await tap('Start today');
      await tap('Start my routine');
      expect(s.activeSub, isNotNull);
      s.mark(s.activeSub!, 0, 0, CheckStatus.done);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  }
}

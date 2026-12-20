import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../core/i18n.dart';
import '../core/art.dart';
import '../core/focus_card.dart';
import '../core/google_button.dart';
import '../core/meal_card.dart';
import '../core/motion.dart';
import '../core/progress.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../data/test_account.dart';
import '../models/models.dart';
import '../services/files.dart';
import '../services/notifications.dart';
import 'herbs.dart';
import 'profile.dart';
import 'sachets.dart';
import 'shell.dart';

/// A quiet opening: the cup and the name, small leaves falling, a gentle zoom, then the app.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashState();
}

class _SplashState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))..forward();
  // the leaves have their own clock, so they keep falling while the app fades in
  late final AnimationController _fall = AnimationController(vsync: this, duration: const Duration(seconds: 7));

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s != AnimationStatus.completed || !mounted) return;
      final state = AppScope.read(context);
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => state.loggedIn && state.onboarded ? const Shell() : (state.accounts.isNotEmpty && !state.loggedIn ? const LoginScreen() : const IntroScreen()),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeInOut), child: child),
      ));
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!reduceMotion(context) && !_fall.isAnimating) _fall.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    _fall.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.25), radius: 1.1, colors: [Color(0xFF3E9A72), C.green, C.greenDark])),
          child: Stack(fit: StackFit.expand, children: [
            AnimatedBuilder(animation: _fall, builder: (_, _) => CustomPaint(painter: _FallingLeaves(_fall.value))),
            Center(
              child: FadeTransition(
                opacity: CurvedAnimation(parent: _c, curve: const Interval(0, .35, curve: Curves.easeOut)),
                // the cup and name come a little closer all the way through
                child: ScaleTransition(
                  scale: still ? const AlwaysStoppedAnimation(1.0) : Tween(begin: .92, end: 1.1).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 116,
                      height: 116,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(36), boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 36, offset: Offset(0, 18), spreadRadius: -12)]),
                      alignment: Alignment.center,
                      child: const Logo(size: 78),
                    ),
                    const SizedBox(height: 22),
                    Text('Kashayam', style: ts(36, w8, Colors.white)),
                    const SizedBox(height: 6),
                    Text('Daily herbal rituals, made simple', style: ts(14, w5, Colors.white70)),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// A few small leaves drifting down, swaying and turning as they go.
class _FallingLeaves extends CustomPainter {
  _FallingLeaves(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    const colours = [Color(0xFFBDE8AE), Color(0xFF93D7AE), Color(0xFFE4F3CF)];
    final random = math.Random(5);
    for (var i = 0; i < 18; i++) {
      final lane = (i + .2 + random.nextDouble() * .6) / 18;
      final start = random.nextDouble();
      final speed = i % 3 == 0 ? 2 : 1; // whole numbers, so the loop never jumps
      final length = 11 + random.nextDouble() * 13;
      final phase = random.nextDouble() * math.pi * 2;
      final y = ((start + t * speed) % 1.0) * (size.height + 60) - 30;
      final x = lane * size.width + math.sin(t * math.pi * 2 * 3 + phase) * 18;
      paintLeaf(canvas, Offset(x, y), length, phase + math.sin(t * math.pi * 2 * 4 + phase) * .9, colours[i % 3].withValues(alpha: .22 + random.nextDouble() * .3));
    }
  }

  @override
  bool shouldRepaint(_FallingLeaves old) => old.t != t;
}

// ---------------------------------------------------------------- intro slides

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});
  @override
  State<IntroScreen> createState() => _IntroState();
}

class _IntroState extends State<IntroScreen> {
  final _page = PageController();
  int _i = 0;

  void _finish() => push(context, const LoginScreen());

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final slides = [
      (const _WelcomeArt(), 'Welcome to\nKashayam', 'We help you make traditional herbal Kashayam a simple daily habit, with ready-measured powder sachets and an app that guides every cup.'),
      (const _HerbMosaic(), 'Real herbs,\nfinely powdered', 'Explore ${s.herbCountLabel} herbs with photos. Our sachets are powders: add to hot water, stir and sip.'),
      (const _HowItWorks(), 'How it works', 'One box holds your sachets for the whole plan. The herbs change week by week.'),
      (const _PlansArt(), 'Our plans', 'Choose your days and cups. One sachet makes one cup.'),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad, 10, 10, 0),
            child: Row(children: [
              const Logo(size: 30),
              const SizedBox(width: 8),
              Text('Kashayam', style: ts(16, w8)),
              const Spacer(),
              TextButton(onPressed: () => _languageSheet(context), child: Row(children: [const Icon(Icons.language_rounded, size: 17, color: C.green), const SizedBox(width: 5), Text(kLanguages[s.lang]!, style: ts(13, w7, C.green))])),
              TextButton(onPressed: _finish, child: Text(s.t('skip'), style: ts(14, w7, C.muted))),
            ]),
          ),
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: slides.length,
              onPageChanged: (i) => setState(() => _i = i),
              itemBuilder: (_, i) => LayoutBuilder(
                builder: (_, c) => Column(children: [
                  Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 14), child: slides[i].$1)),
                  FadeSlideIn(
                    order: 2,
                    child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Column(children: [
                      Text(slides[i].$2, textAlign: TextAlign.center, style: ts(27, w8, C.ink, 1.18)),
                      const SizedBox(height: 10),
                      Text(slides[i].$3, textAlign: TextAlign.center, style: ts(14, w5, C.muted, 1.5)),
                    ]),
                  )),
                  const SizedBox(height: 14),
                ]),
              ),
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < slides.length; i++)
              AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.symmetric(horizontal: 3), width: i == _i ? 24 : 7, height: 7, decoration: BoxDecoration(color: i == _i ? C.green : const Color(0xFFCBD8CF), borderRadius: BorderRadius.circular(7))),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad, 20, kPad, 16),
            child: SizedBox(
              width: double.infinity,
              child: PrimaryButton(_i == slides.length - 1 ? 'Get started' : s.t('next'), trailing: Icons.chevron_right_rounded, onTap: () {
                if (_i == slides.length - 1) {
                  _finish();
                } else {
                  _page.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
                }
              }),
            ),
          ),
        ]),
      ),
    );
  }
}

void _languageSheet(BuildContext context) => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => const LanguageList());

class LanguageList extends StatelessWidget {
  const LanguageList({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, kPad),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(s.t('language'), style: ts(19, w8)),
          const SizedBox(height: 4),
          Text('Herb and Kashayam names and the main buttons change. Detailed information stays in English for now.', style: ts(12.5, w5, C.muted, 1.4)),
          const SizedBox(height: 12),
          for (final e in kLanguages.entries)
            AppCard(
              margin: const EdgeInsets.only(bottom: 8),
              radius: 18,
              border: s.lang == e.key ? C.green : null,
              onTap: () {
                s.lang = e.key;
                s.save(reschedule: true);
                Navigator.maybePop(context);
              },
              child: Row(children: [
                Expanded(child: Text(e.value, style: ts(16, w7))),
                Text(kLanguageEnglishNames[e.key]!, style: ts(12.5, w5, C.muted)),
                const SizedBox(width: 10),
                Icon(s.lang == e.key ? Icons.check_circle_rounded : Icons.circle_outlined, color: s.lang == e.key ? C.green : C.line),
              ]),
            ),
        ]),
      ),
    );
  }
}

/// A large photo with a frosted name label.
class _Shot extends StatelessWidget {
  const _Shot(this.id);
  final String id;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final herb = s.herb(id);
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Stack(fit: StackFit.expand, children: [
        Photo(herb?.hero ?? '', radius: 0, cacheWidth: 760),
        if (herb != null) Positioned(left: 8, right: 8, bottom: 8, child: GlassLabel(small: true, italic: false, title: herb.label(s.lang))),
      ]),
    );
  }
}

class _WelcomeArt extends StatelessWidget {
  const _WelcomeArt();
  @override
  Widget build(BuildContext context) {
    Widget feature(IconData icon, String label, Color tint, Color ink) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(16)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 19, color: ink),
              const SizedBox(height: 3),
              FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: ts(11, w8))),
            ]),
          ),
        );
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(32), boxShadow: softShadow),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Stack(fit: StackFit.expand, children: [
          Photo(AppScope.of(context).herb('tulsi')?.hero ?? '', radius: 0, cacheWidth: 900),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: MediaQuery.withNoTextScaling(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .94), borderRadius: BorderRadius.circular(24)),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    const Logo(size: 38),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Text('Who we are', style: ts(14.5, w8)), Text('Herbal routines: sachets plus a daily guide', style: ts(11.5, w5, C.muted))])),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    feature(Icons.inventory_2_rounded, 'Sachets', C.peach, C.peachInk),
                    const SizedBox(width: 7),
                    feature(Icons.notifications_active_rounded, 'Reminders', C.butter, C.butterInk),
                    const SizedBox(width: 7),
                    feature(Icons.insights_rounded, 'Progress', C.lavender, C.lavenderInk),
                  ]),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _HerbMosaic extends StatelessWidget {
  const _HerbMosaic();
  @override
  Widget build(BuildContext context) => const Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(flex: 6, child: _Shot('tulsi')), SizedBox(height: 10), Expanded(flex: 4, child: _Shot('turmeric'))])),
        SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(flex: 4, child: _Shot('moringa')), SizedBox(height: 10), Expanded(flex: 6, child: _Shot('hibiscus'))])),
      ]);
}

/// Scales a column of cards down on short screens instead of overflowing.
class _FitColumn extends StatelessWidget {
  const _FitColumn(this.children);
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, c) => Center(child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: c.maxWidth, child: Column(mainAxisSize: MainAxisSize.min, children: children)))),
      );
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    const steps = [
      ('ginger', 'Choose your plan', 'Pick the length and your daily cups', C.peach, Icons.event_note_rounded),
      ('coriander', 'Get your box', 'Powder sachets arranged week by week', C.butter, Icons.inventory_2_rounded),
      ('mint', 'Activate it', 'Scan the box and pick your start date', C.mint, Icons.qr_code_scanner_rounded),
      ('hibiscus', 'Follow your routine', 'Reminders, brew timer and progress', C.lavender, Icons.notifications_active_rounded),
    ];

    Widget card(int i) {
      final step = steps[i];
      final ink = inkFor(step.$4);
      final onLeft = i.isEven; // the photo swaps sides, so the eye zig-zags down the steps
      final photo = SizedBox(
        width: 102,
        height: 102,
        child: Stack(clipBehavior: Clip.none, children: [
          ShapedPhoto(s.herbImage(step.$1), index: i, size: 98),
          Positioned(
            right: onLeft ? -3 : null,
            left: onLeft ? null : -3,
            bottom: -2,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: ink, borderRadius: leafCorners(36), border: Border.all(color: Colors.white, width: 2.2)),
              child: Icon(step.$5, size: 18, color: Colors.white),
            ),
          ),
        ]),
      );
      final words = Expanded(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)), child: Text('STEP ${i + 1}', style: ts(10, w8, ink))),
          const SizedBox(height: 6),
          Text(step.$2, maxLines: 2, style: ts(16, w8, C.ink, 1.18)),
          const SizedBox(height: 3),
          Text(step.$3, maxLines: 2, style: ts(11.5, w6, C.muted, 1.35)),
        ]),
      );
      return ArtBanner(
        tint: step.$4,
        motif: const [3, 4, 1, 2][i],
        radius: 30,
        padding: const EdgeInsets.all(12),
        child: SizedBox(height: 108, child: MediaQuery.withNoTextScaling(child: Row(children: onLeft ? [photo, const SizedBox(width: 14), words] : [const SizedBox(width: 4), words, const SizedBox(width: 12), photo]))),
      );
    }

    return _FitColumn([
      for (var i = 0; i < steps.length; i++) ...[
        FadeSlideIn(order: i, child: card(i)),
        if (i < steps.length - 1)
          SizedBox(
            height: 16,
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (var d = 0; d < 3; d++) Container(width: 4.5, height: 4.5, decoration: BoxDecoration(color: inkFor(steps[i].$4).withValues(alpha: .35 + d * .2), shape: BoxShape.circle)),
            ]),
          ),
      ],
    ]);
  }
}

/// The four plans as open boxes. One switch picks 2 or 3 cups, so each card needs only one number.
class _PlansArt extends StatefulWidget {
  const _PlansArt();
  @override
  State<_PlansArt> createState() => _PlansArtState();
}

class _PlansArtState extends State<_PlansArt> {
  int _cups = 3;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    const tints = [C.peach, C.mint, C.butter, C.lavender];
    const inks = [C.peachInk, C.green, C.butterInk, C.lavenderInk];
    return _FitColumn([
      SegmentSwitch(labels: const ['2 cups a day', '3 cups a day'], selected: _cups - 2, onTap: (i) => setState(() => _cups = i + 2)),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (_, c) {
        final width = (c.maxWidth - 10) / 2;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < s.plans.length; i++)
            SizedBox(
              width: width,
              child: FadeSlideIn(
                order: i,
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(color: tints[i % 4], borderRadius: BorderRadius.circular(28)),
                  clipBehavior: Clip.antiAlias,
                  child: MediaQuery.withNoTextScaling(
                    child: Column(children: [
                      Padding(padding: const EdgeInsets.fromLTRB(8, 12, 8, 0), child: SizedBox(height: 100, width: double.infinity, child: PlanBox(count: (i + 2).clamp(2, 5), back: i >= 2))),
                      const SizedBox(height: 10),
                      Text('${s.plans[i].days} days', maxLines: 1, style: ts(23, w8, inks[i % 4], 1.1)),
                      const SizedBox(height: 5),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .85, end: 1.0).animate(a), child: child)),
                        child: Text('${s.plans[i].sachets(_cups)} sachets', key: ValueKey(_cups), maxLines: 1, style: ts(14.5, w7)),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
        ]);
      }),
    ]);
  }
}

// ---------------------------------------------------------------- login + OTP (visual only)

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginState();
}

class _LoginState extends State<LoginScreen> {
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _skip() {
    final s = AppScope.read(context);
    s.login('guest');
    s.onboarded = true;
    s.save();
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const Shell()), (_) => false);
  }

  void _continueSocial() {
    AppScope.read(context).login('guest');
    push(context, const ProfileSetupScreen());
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final valid = _phone.text.length == 10;
    Widget shot(String id, double angle, double w) => Transform.rotate(
          angle: angle,
          child: Container(width: w, height: w * 1.22, padding: const EdgeInsets.all(4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: softShadow), child: Photo(s.herbImage(id), radius: 20, cacheWidth: 360)),
        );
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center, colors: [C.mint, C.bg])),
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(kPad, 8, kPad, kPad), children: [
            if (Navigator.canPop(context)) Align(alignment: Alignment.centerLeft, child: IconBox(Icons.chevron_left_rounded, tooltip: 'Back', onTap: () => Navigator.maybePop(context))),
            SizedBox(
              height: 214,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(width: 350, height: 214, child: Stack(alignment: Alignment.center, children: [Positioned(left: 2, child: shot('peepal', -.13, 128)), Positioned(right: 2, child: shot('turmeric', .13, 126)), shot('tulsi', .03, 150)])),
              ),
            ),
            const SizedBox(height: 18),
            Text('Welcome to Kashayam', textAlign: TextAlign.center, style: ts(26, w8)),
            const SizedBox(height: 6),
            Text('Sign in or create an account with your mobile number', textAlign: TextAlign.center, style: ts(13.5, w5, C.muted, 1.45)),
            const SizedBox(height: 22),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
              style: ts(16, w7),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: '10-digit mobile number', prefixIcon: Padding(padding: const EdgeInsets.fromLTRB(16, 0, 10, 0), child: Row(mainAxisSize: MainAxisSize.min, children: [Text('🇮🇳  +91', style: ts(15, w7)), const SizedBox(width: 10), Container(width: 1.5, height: 22, color: C.line)]))),
            ),
            const SizedBox(height: 14),
            PrimaryButton('Get OTP', trailing: Icons.chevron_right_rounded, onTap: valid ? () => push(context, OtpScreen(phone: _phone.text)) : null),
            if (kShowAdmin)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: AppCard(
                  radius: 20,
                  color: C.butter,
                  shadow: false,
                  padding: const EdgeInsets.all(12),
                  onTap: () => setState(() => _phone.text = kTestPhone),
                  child: Row(children: [
                    const Icon(Icons.science_outlined, color: C.butterInk),
                    const SizedBox(width: 10),
                    Expanded(child: Text('Team test login · running monthly plan\nPhone $kTestPhone · OTP $kTestOtp', style: ts(12.5, w7, C.ink, 1.45))),
                    Text('Use', style: ts(13, w8, C.green)),
                  ]),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Row(children: [const Expanded(child: Divider(color: C.line)), Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('or continue with', style: ts(12, w6, C.muted))), const Expanded(child: Divider(color: C.line))]),
            ),
            GoogleButton(onTap: _continueSocial),
            const SizedBox(height: 8),
            TextButton(onPressed: _skip, child: Text('Skip for now, explore the app', style: ts(14, w8, C.green))),
            const SizedBox(height: 6),
            Text('Your details stay on this phone.', textAlign: TextAlign.center, style: ts(11.5, w5, C.muted)),
          ]),
        ),
      ),
    );
  }
}

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.phone});
  final String phone;
  @override
  State<OtpScreen> createState() => _OtpState();
}

class _OtpState extends State<OtpScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  int _left = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _left = 30;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left <= 0) {
        t.cancel();
      } else {
        setState(() => _left--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _isTest => kShowAdmin && widget.phone == kTestPhone;
  bool _wrong = false;

  void _verify() {
    final s = AppScope.read(context);
    if (_isTest && _code.text != kTestOtp) {
      setState(() => _wrong = true);
      return;
    }
    var returning = s.login(widget.phone);
    if (_isTest && s.activeSub == null) {
      seedTestAccount(s);
      s.remindersOn = true;
      s.save(reschedule: true);
      returning = true;
    }
    if (returning) {
      s.onboarded = true;
      s.save();
      if (_isTest) Notifications.instance.requestPermission().then((_) => s.rescheduleReminders());
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const Shell()), (_) => false);
    } else {
      push(context, const ProfileSetupScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = _code.text;
    return AppPage(
      title: '',
      bottom: PrimaryButton('Verify & continue', onTap: digits.length == 6 ? _verify : null),
      children: [
        Align(alignment: Alignment.centerLeft, child: Container(width: 60, height: 60, decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(20)), child: const Icon(Icons.verified_user_outlined, color: C.green, size: 30))),
        const SizedBox(height: 16),
        Text('Verify your number', style: ts(26, w8)),
        const SizedBox(height: 6),
        Text('Enter a 6-digit code for +91 ${widget.phone}', style: ts(13.5, w5, C.muted)),
        const SizedBox(height: 24),
        Stack(children: [
          Row(children: [
            for (var i = 0; i < 6; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: i == digits.length ? C.green : Colors.transparent, width: 1.8), boxShadow: softShadow),
                  child: Text(i < digits.length ? digits[i] : '', style: ts(24, w8)),
                ),
              ),
            ]
          ]),
          Positioned.fill(
            child: TextField(
              controller: _code,
              focusNode: _focus,
              autofocus: true,
              keyboardType: TextInputType.number,
              showCursor: false,
              enableInteractiveSelection: false,
              style: const TextStyle(color: Colors.transparent, fontSize: 1),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              decoration: const InputDecoration(filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none),
              onChanged: (_) => setState(() => _wrong = false),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Text('Didn’t get it?', style: ts(13, w5, C.muted)),
          const Spacer(),
          if (_left > 0) Text('Resend in 00:${_left.toString().padLeft(2, '0')}', style: ts(13, w7, C.muted)) else TextButton(onPressed: () => setState(_startTimer), child: Text('Resend code', style: ts(13, w8, C.green))),
        ]),
        const SizedBox(height: 14),
        if (_wrong) const Padding(padding: EdgeInsets.only(bottom: 10), child: NoteCard('That code is not right. Please check and try again.', color: C.rose, ink: C.roseInk, icon: Icons.error_outline_rounded)),
        NoteCard(_isTest ? 'Team test login. Your OTP is $kTestOtp.' : 'Enter any 6-digit code to continue.', color: C.butter, ink: C.butterInk),
      ],
    );
  }
}

// ---------------------------------------------------------------- setup steps

PreferredSizeWidget _setupBar(BuildContext context, int step, VoidCallback? skip) => PreferredSize(
      preferredSize: const Size.fromHeight(84),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(kPad, 8, kPad, 0),
          child: Column(children: [
            Row(children: [
              IconBox(Icons.chevron_left_rounded, tooltip: 'Back', onTap: () => Navigator.maybePop(context)),
              Expanded(child: Text('Step $step of 4', textAlign: TextAlign.center, style: ts(13, w8, C.green))),
              SizedBox(width: 64, child: skip == null ? null : TextButton(onPressed: skip, child: Text(AppScope.of(context).t('skip'), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(13.5, w8, C.muted)))),
            ]),
            const SizedBox(height: 12),
            StepBar(step: step, total: 4),
          ]),
        ),
      ),
    );

class _SetupPage extends StatelessWidget {
  const _SetupPage({required this.step, required this.title, required this.subtitle, required this.children, required this.bottom, this.skip});
  final int step;
  final String title, subtitle;
  final List<Widget> children;
  final Widget bottom;
  final VoidCallback? skip;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: _setupBar(context, step, skip),
        body: ListView(padding: const EdgeInsets.fromLTRB(kPad, 16, kPad, 20), children: [
          Text(title, style: ts(25, w8, C.ink, 1.18)),
          const SizedBox(height: 6),
          Text(subtitle, style: ts(13.5, w5, C.muted, 1.45)),
          const SizedBox(height: 14),
          ...children,
        ]),
        bottomNavigationBar: BottomBar(child: bottom),
      );
}

class ProfileSetupScreen extends StatelessWidget {
  const ProfileSetupScreen({super.key});
  @override
  Widget build(BuildContext context) => const ProfileForm(setup: true);
}

/// Used during sign-up and later from the profile screen.
class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key, required this.setup});
  final bool setup;
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final UserProfile _p = UserProfile.fromJson(AppScope.read(context).profile.toJson());
  late final _name = TextEditingController(text: _p.name);
  late final _age = TextEditingController(text: _p.age);
  late final _pin = TextEditingController(text: _p.pin);

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 80);
      if (x != null) {
        final saved = await keepImage(x.path, 'profile');
        if (mounted) setState(() => _p.photo = saved);
      }
    } catch (e) {
      if (mounted) toast(context, 'Could not open your photos.');
    }
  }

  void _save() {
    final s = AppScope.read(context);
    _p.name = _name.text.trim();
    _p.age = _age.text.trim();
    _p.pin = _pin.text.trim();
    s.profile = _p;
    final age = int.tryParse(_p.age);
    if (age != null && age < 18) {
      s.conditions.add('child');
    } else if (age != null) {
      s.conditions.remove('child');
    }
    s.save();
    if (widget.setup) {
      push(context, const FocusScreen(setup: true));
    } else {
      Navigator.pop(context);
      toast(context, 'Profile saved');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ok = _name.text.trim().length >= 2 && (int.tryParse(_age.text) ?? 0) > 0 && (_pin.text.isEmpty || _pin.text.length == 6);
    Widget label(String t) => Padding(padding: const EdgeInsets.fromLTRB(2, 14, 0, 7), child: Text(t, style: ts(12.5, w7, C.muted)));
    final fields = <Widget>[
      Row(children: [
        InkWell(
          onTap: _pickPhoto,
          borderRadius: BorderRadius.circular(26),
          child: Stack(clipBehavior: Clip.none, children: [
            _p.photo.isEmpty
                ? Container(width: 76, height: 76, alignment: Alignment.center, decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(26)), child: Text(_name.text.isEmpty ? '🌿' : _name.text[0].toUpperCase(), style: ts(30, w8, C.green)))
                : Photo(_p.photo, width: 76, height: 76, radius: 26),
            const Positioned(right: -6, bottom: -6, child: IconBox(Icons.photo_camera_outlined, size: 32, color: C.green, iconColor: Colors.white)),
          ]),
        ),
        const SizedBox(width: 18),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Add a photo', style: ts(14.5, w8)), Text('Optional', style: ts(12.5, w5, C.muted))]),
      ]),
      label('Full name'),
      TextField(controller: _name, textCapitalization: TextCapitalization.words, style: ts(15, w7), onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'Your name')),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 108, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [label('Age'), TextField(controller: _age, keyboardType: TextInputType.number, style: ts(15, w7), inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)], onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: 'Age'))])),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [label('PIN code (optional)'), TextField(controller: _pin, keyboardType: TextInputType.number, style: ts(15, w7), inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)], onChanged: (_) => setState(() {}), decoration: const InputDecoration(hintText: '6 digits'))])),
      ]),
      label('Gender'),
      ChoiceChips<String>(options: const ['Female', 'Male', 'Other', 'Prefer not to say'], selected: (o) => _p.gender == o, label: (o) => o, onTap: (o) => setState(() => _p.gender = o)),
      label('Diet'),
      ChoiceChips<String>(options: const ['Vegetarian', 'Vegan', 'No preference'], selected: (o) => _p.diet == o, label: (o) => o, onTap: (o) => setState(() => _p.diet = o)),
    ];
    final button = PrimaryButton(widget.setup ? AppScope.of(context).t('continue') : 'Save profile', trailing: widget.setup ? Icons.chevron_right_rounded : null, onTap: ok ? _save : null);
    if (!widget.setup) return AppPage(title: 'Edit profile', bottom: button, children: fields);
    return _SetupPage(step: 1, skip: () => push(context, const FocusScreen(setup: true)), title: 'Tell us about you', subtitle: 'This helps us set up your routine.', bottom: button, children: fields);
  }
}

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key, required this.setup});
  final bool setup;
  @override
  State<FocusScreen> createState() => _FocusState();
}

class _FocusState extends State<FocusScreen> {
  late final Set<String> _focus = {...AppScope.read(context).focus};
  late final Set<String> _cond = {...AppScope.read(context).conditions};
  late bool _agreed = !widget.setup && AppScope.read(context).safetyReviewed;
  final _agreeKey = GlobalKey();
  bool _nudge = false; // lights up the tick box after Continue is pressed without it

  Future<void> _showAgree() async {
    setState(() => _nudge = true);
    toast(context, 'Please tick “I understand” to continue');
    final target = _agreeKey.currentContext;
    if (target != null) await Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 600), curve: Curves.easeInOutCubic, alignment: .6);
  }

  void _toggle(String id) => setState(() {
        if (id == 'general') {
          _focus
            ..clear()
            ..add('general');
          return;
        }
        if (!_focus.remove(id)) _focus.add(id);
        _focus.remove('general');
        if (_focus.isEmpty) _focus.add('general');
      });

  void _save() {
    final s = AppScope.read(context);
    s.focus = _focus;
    s.conditions = _cond;
    s.safetyReviewed = true;
    s.save(reschedule: true);
    if (widget.setup) {
      push(context, const CupsScreen(setup: true));
    } else {
      Navigator.pop(context);
      toast(context, s.subs.any((x) => x.state != SubState.completed && s.boxConflicts(x)) ? 'Saved. Some cups in your current box are no longer suitable. See Home.' : 'Saved. This applies to your next box.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final medical = _focus.any((f) => focusById(f).medical);
    final body = <Widget>[
      LayoutBuilder(builder: (_, c) {
        final w = (c.maxWidth - 10) / 2;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < kFocuses.length; i++)
            SizedBox(width: w, child: FocusCard(focus: kFocuses[i], image: s.herbImage(kFocuses[i].herbId), index: i, selected: _focus.contains(kFocuses[i].id), onTap: () => _toggle(kFocuses[i].id))),
        ]);
      }),
      if (medical)
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: NoteCard('Kashayam is a food drink, not a treatment. Keep taking your prescribed medicines and check with your doctor. We also leave out anything unsuited to what you choose.', title: 'Please see your doctor', color: C.rose, ink: C.roseInk, icon: Icons.medical_services_outlined),
        ),
      const SectionTitle('Does any of this apply to you?'),
      for (final e in kConditions.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            radius: 16,
            shadow: false,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () => setState(() {
              if (!_cond.remove(e.key)) _cond.add(e.key);
            }),
            child: Row(children: [Expanded(child: Text(e.value, style: ts(13, w6))), const SizedBox(width: 8), Icon(_cond.contains(e.key) ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, color: _cond.contains(e.key) ? C.green : C.muted)]),
          ),
        ),
      const SizedBox(height: 6),
      NoteCard(
        'Herbs can cause side effects and interact with medicines. Check with a qualified healthcare professional before starting.',
        title: 'Safety first',
        child: widget.setup || !s.safetyReviewed
            ? Padding(
                key: _agreeKey,
                padding: const EdgeInsets.only(top: 12),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: _agreed ? C.green : (_nudge ? C.roseInk : C.line), width: _agreed || _nudge ? 2 : 1.2)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => setState(() {
                      _agreed = !_agreed;
                      _nudge = false;
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      child: Row(children: [
                        Icon(_agreed ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, color: _nudge && !_agreed ? C.roseInk : C.green, size: 26),
                        const SizedBox(width: 10),
                        Expanded(child: Text('I understand', style: ts(14.5, w8))),
                        if (_nudge && !_agreed) Text('Tick here', style: ts(12, w8, C.roseInk)),
                      ]),
                    ),
                  ),
                ),
              )
            : null,
      ),
    ];
    // always bright: pressing it before ticking takes you to the tick box
    final button = PrimaryButton(widget.setup ? '${s.t('continue')} · ${_focus.length} selected' : 'Save', onTap: _agreed ? _save : _showAgree);
    // one column, so the tick box exists even while it is still off screen
    final page = [Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: body)];
    if (!widget.setup) return AppPage(title: 'Wellness focus & safety', bottom: button, children: page);
    return _SetupPage(step: 2, skip: () => push(context, const CupsScreen(setup: true)), title: 'What’s your wellness focus?', subtitle: 'Pick a healthy routine, or choose what you would like to focus on.', bottom: button, children: page);
  }
}

/// Choose 2 or 3 cups a day. Each cup belongs to one meal and is taken before or after it.
class CupsPicker extends StatelessWidget {
  const CupsPicker({super.key, required this.slots, required this.onChanged});
  final List<CupSlot> slots;
  final ValueChanged<List<CupSlot>> onChanged;

  void _setMeals(List<int> periods) {
    onChanged([
      for (final p in periods)
        slots.where((c) => c.meal.period == p).firstOrNull ?? CupSlot(const [MealTime.beforeBreakfast, MealTime.afterLunch, MealTime.beforeDinner][p]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final periods = slots.map((c) => c.meal.period).toList()..sort();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        for (final n in [2, 3]) ...[
          if (n == 3) const SizedBox(width: 10),
          Expanded(
            child: AppCard(
              radius: 20,
              color: slots.length == n ? C.mint : C.card,
              border: slots.length == n ? C.green : Colors.transparent,
              onTap: () {
                if (slots.length != n) _setMeals(n == 3 ? const [0, 1, 2] : const [0, 2]);
              },
              child: Column(children: [Text('$n cups', style: ts(20, w8)), Text('a day', style: ts(11.5, w5, C.muted))]),
            ),
          ),
        ]
      ]),
      if (slots.length == 2) ...[
        const SectionTitle('Which two meals?', padding: EdgeInsets.only(top: 14, bottom: 8)),
        ChoiceChips<(int, int)>(
          options: const [(0, 2), (0, 1), (1, 2)],
          selected: (o) => periods.first == o.$1 && periods.last == o.$2,
          label: (o) => '${s.t(const ['breakfast', 'lunch', 'dinner'][o.$1])} + ${s.t(const ['breakfast', 'lunch', 'dinner'][o.$2])}',
          onTap: (o) => _setMeals([o.$1, o.$2]),
        ),
      ],
      const SizedBox(height: 14),
      const NoteCard('Some Kashayam are taken before food and some after. For each meal, choose which suits you. You will only be shown Kashayam that match.', color: C.mint, ink: C.green, icon: Icons.restaurant_outlined),
      const SizedBox(height: 12),
      for (var i = 0; i < slots.length; i++)
        () {
          final cup = slots[i];
          final meal = s.t(cup.meal.mealKey);
          final matches = s.recommendedFor(cup.meal, slots);
          return MealCard(
            meal: cup.meal,
            image: matches.isEmpty ? '' : s.blendImage(matches.first),
            margin: const EdgeInsets.only(bottom: 12),
            overline: s.t(cup.meal.periodKey),
            title: meal,
            detail: matches.isEmpty ? '' : 'Try ${s.blendName(matches.first)}',
            trailing: Switch(
              value: cup.enabled,
              onChanged: (v) {
                cup.enabled = v;
                onChanged([...slots]);
              },
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Icon(Icons.schedule_rounded, size: 17, color: cup.meal.ink),
                const SizedBox(width: 7),
                Expanded(child: Text('Remind me at', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, w7, C.muted))),
                Material(
                  color: cup.meal.tint,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final t = await showTimePicker(context: context, initialTime: cup.time, helpText: 'Remind me at');
                      if (t != null) {
                        cup.minutes = t.hour * 60 + t.minute;
                        onChanged([...slots]);
                      }
                    },
                    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(mainAxisSize: MainAxisSize.min, children: [Text(cup.timeText, style: ts(13.5, w8, cup.meal.ink)), const SizedBox(width: 6), Icon(Icons.edit_outlined, size: 14, color: cup.meal.ink)])),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                for (final before in [true, false]) ...[
                  if (!before) const SizedBox(width: 8),
                  Expanded(
                    child: Material(
                      color: cup.meal.isBefore == before ? C.green : C.bg,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          if (cup.meal.isBefore == before) return;
                          final next = MealTimeX.of(cup.meal.period, before);
                          cup
                            ..meal = next
                            ..minutes = next.defaultMinutes;
                          onChanged([...slots]);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                          child: Text(s.t(MealTimeX.of(cup.meal.period, before).key), textAlign: TextAlign.center, style: ts(12.5, w8, cup.meal.isBefore == before ? Colors.white : C.ink)),
                        ),
                      ),
                    ),
                  ),
                ]
              ]),
              const SizedBox(height: 8),
              Text(
                matches.isEmpty
                    ? 'No Kashayam suits this with your safety answers.'
                    : '${cup.meal.isBefore ? 'Have it about 30 min before eating.' : 'Have it about 30 min after eating.'} Recommended: ${matches.take(3).map((b) => s.blendName(b).replaceAll(' Kashayam', '')).join(' · ')}',
                style: ts(11.5, w6, C.ink, 1.4),
              ),
            ]),
          );
        }(),
    ]);
  }
}

class CupsScreen extends StatefulWidget {
  const CupsScreen({super.key, required this.setup});
  final bool setup;
  @override
  State<CupsScreen> createState() => _CupsState();
}

class _CupsState extends State<CupsScreen> {
  late List<CupSlot> _slots = AppScope.read(context).slots.map((s) => CupSlot(s.meal, minutes: s.minutes, enabled: s.enabled)).toList();

  @override
  Widget build(BuildContext context) {
    final body = [
      CupsPicker(slots: _slots, onChanged: (v) => setState(() => _slots = v)),
      const NoteCard('Use the switch to turn a cup’s reminder on or off. You can change your timings whenever you like.'),
    ];
    final button = PrimaryButton(widget.setup ? AppScope.of(context).t('continue') : 'Save for my next box', onTap: () {
      final s = AppScope.read(context);
      s.slots = _slots;
      s.save();
      if (widget.setup) {
        push(context, const AllowRemindersScreen());
      } else {
        Navigator.pop(context);
        toast(context, 'Saved. This applies to your next box.');
      }
    });
    if (!widget.setup) return AppPage(title: 'Cups per day', bottom: button, children: body);
    return _SetupPage(step: 3, skip: () => push(context, const AllowRemindersScreen()), title: 'How many cups a day?', subtitle: 'Your box has one powder sachet for each cup. Choose 2 or 3 and when you would like them. You can change this later.', bottom: button, children: body);
  }
}

class AllowRemindersScreen extends StatelessWidget {
  const AllowRemindersScreen({super.key});

  Future<void> _finish(BuildContext context, bool allow) async {
    final s = AppScope.read(context);
    var granted = false;
    if (allow) granted = await Notifications.instance.requestPermission();
    s.remindersOn = granted;
    s.onboarded = true;
    s.addNote('reminder', 'Welcome to Kashayam', 'Choose a plan to get your first box, or explore the herb library.');
    s.save(reschedule: true);
    if (!context.mounted) return;
    if (allow && !granted) toast(context, 'Notifications are off. You can turn them on later in Reminders.');
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const Shell()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final slot = s.slots.first;
    return _SetupPage(
      step: 4,
      title: 'Never miss a cup',
      subtitle: 'We’ll remind you at the times you picked. You can mark it done, snooze it or open the brew guide.',
      bottom: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PrimaryButton('Allow notifications', icon: Icons.notifications_active_outlined, onTap: () => _finish(context, true)),
        TextButton(onPressed: () => _finish(context, false), child: Text('Maybe later', style: ts(14, w7, C.muted))),
      ]),
      children: [
        for (final c in s.slots)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.meal.tint, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [Icon(c.meal.icon, color: c.meal.ink), const SizedBox(width: 12), Expanded(child: Text(s.t(c.meal.key), style: ts(14, w8))), Text(c.timeText, style: ts(14, w8, c.meal.ink))]),
          ),
        Padding(padding: const EdgeInsets.fromLTRB(4, 8, 0, 8), child: Text('PREVIEW', style: ts(11, w8, C.muted))),
        AppCard(
          radius: 20,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [const IconBox(Icons.eco_rounded, size: 24, color: C.green, iconColor: Colors.white), const SizedBox(width: 8), Text('Kashayam · now', style: ts(11.5, w6, C.muted))]),
            const SizedBox(height: 8),
            Text('Time for your ${slot.meal.periodKey} cup 🌿', style: ts(14, w8)),
            Text('Your scheduled Kashayam · ${s.t(slot.meal.key)}', style: ts(12.5, w5, C.muted)),
            const SizedBox(height: 10),
            Text('Mark done      Snooze ${s.snoozeMinutes} min      How to prepare', style: ts(12, w8, C.green)),
          ]),
        ),
      ],
    );
  }
}

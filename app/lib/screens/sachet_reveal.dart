import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/motion.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/speech.dart';
import 'herbs.dart';
import 'sachets.dart';

/// Opens one sachet from the box: it lifts, the top tears off, the powder puffs out and the herbs appear.
/// Completes when the opened sachet is closed again.
Future<void> showSachetReveal(BuildContext context, String blendId, MealTime meal) {
  HapticFeedback.selectionClick();
  return Navigator.of(context).push(PageRouteBuilder<void>(
    opaque: false,
    barrierColor: const Color(0xCC0F1F17),
    barrierDismissible: true,
    barrierLabel: 'Close',
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (_, _, _) => SachetReveal(blendId: blendId, meal: meal),
    transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
  ));
}

class SachetReveal extends StatefulWidget {
  const SachetReveal({super.key, required this.blendId, required this.meal});
  final String blendId;
  final MealTime meal;
  @override
  State<SachetReveal> createState() => _SachetRevealState();
}

class _SachetRevealState extends State<SachetReveal> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _part(double from, double to, [Curve curve = Curves.easeOutCubic]) => curve.transform(((_c.value - from) / (to - from)).clamp(0, 1));

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final b = s.blend(widget.blendId);
    if (b == null) return const SizedBox.shrink();
    final herbs = b.herbIds.map(s.herb).whereType<Herb>().toList();
    final cautions = herbs.expand((h) => h.safety).toList();
    final size = MediaQuery.sizeOf(context);
    final stageHeight = min(300.0, size.height * .38);
    final sachetWidth = stageHeight * .5;
    const tear = .22; // share of the sachet that tears away

    Widget sachet() => Sachet(name: s.blendName(b).replaceAll(' Kashayam', ''), image: s.blendImage(b), period: widget.meal.period, caption: s.t(widget.meal.key), width: sachetWidth);

    return SafeArea(
      child: Material(
        type: MaterialType.transparency,
        child: Column(children: [
          Align(alignment: Alignment.centerRight, child: Padding(padding: const EdgeInsets.only(right: 16, top: 6), child: IconBox(Icons.close_rounded, tooltip: 'Close', onTap: () => Navigator.pop(context)))),
          SizedBox(
            height: stageHeight,
            child: GestureDetector(
              onTap: () => _c.forward(from: 0),
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) {
                  final lift = _part(0, .32, Curves.easeOutBack);
                  final shake = sin(_part(.3, .46, Curves.linear) * pi * 6) * .045 * (1 - _part(.3, .46));
                  final rip = _part(.44, .66);
                  final h = sachetWidth * 1.5;
                  return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                    Positioned.fill(child: CustomPaint(painter: _PowderPuff(_part(.48, 1, Curves.linear), h))),
                    // herb photos bloom out of the opening
                    for (var i = 0; i < herbs.length; i++)
                      () {
                        final v = _part(.58 + i * .08, .88 + i * .06, Curves.easeOutBack);
                        final side = herbs.length == 1 ? 1.0 : (i.isEven ? -1.0 : 1.0);
                        return Transform.translate(
                          offset: Offset(side * (sachetWidth * .5 + 40) * v, -h * .24 + (i ~/ 2) * 80 * v),
                          child: Opacity(
                            opacity: v.clamp(0, 1),
                            child: Transform.scale(
                              scale: .3 + .7 * v,
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Container(width: 76, height: 76, padding: const EdgeInsets.all(3), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: Photo(herbs[i].image, radius: 80, cacheWidth: 240)),
                                const SizedBox(height: 4),
                                Pill(herbs[i].label(s.lang), color: Colors.white, size: 11),
                              ]),
                            ),
                          ),
                        );
                      }(),
                    Transform.rotate(
                      angle: shake,
                      child: Transform.scale(
                        scale: .55 + .45 * lift,
                        child: SizedBox(
                          width: sachetWidth,
                          height: h,
                          child: Stack(clipBehavior: Clip.none, children: [
                            Positioned.fill(child: ClipRect(clipper: _Band(tear, 1), child: sachet())),
                            Positioned.fill(
                              child: Transform.translate(
                                offset: Offset(sachetWidth * .55 * rip, -h * .3 * rip),
                                child: Transform.rotate(angle: .75 * rip, child: Opacity(opacity: 1 - _part(.62, .8), child: ClipRect(clipper: _Band(0, tear), child: sachet()))),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ]);
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, child) {
                final v = _part(.55, 1);
                return Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 80 * (1 - v)), child: child));
              },
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(color: C.bg, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
                child: ListView(padding: const EdgeInsets.fromLTRB(kPad, 18, kPad, 16), children: [
                  Row(children: [Expanded(child: Text(s.blendName(b), style: ts(21, w8))), SpeakButton(s.blendName(b), s.lang, size: 44)]),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: widget.meal.tint, borderRadius: BorderRadius.circular(18)),
                    child: Row(children: [Icon(Icons.schedule_rounded, color: widget.meal.ink), const SizedBox(width: 10), Expanded(child: Text(s.timingText(b, widget.meal), style: ts(13, w8)))]),
                  ),
                  const SectionTitle('Inside this sachet', padding: EdgeInsets.only(top: 14, bottom: 8)),
                  for (final h in herbs)
                    AppCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      radius: 18,
                      shadow: false,
                      padding: const EdgeInsets.all(10),
                      onTap: () => push(context, HerbDetailScreen(herbId: h.id)),
                      child: Row(children: [
                        Photo(h.image, width: 52, height: 52, radius: 14, cacheWidth: 170),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h.label(s.lang), style: ts(13.5, w8)), Text(h.traditional.isEmpty ? 'Tap to read more' : 'Traditional use: ${h.traditional}', style: ts(11.5, w5, C.muted, 1.4))])),
                        const Icon(Icons.chevron_right_rounded, color: C.muted),
                      ]),
                    ),
                  NoteCard(
                    cautions.isEmpty ? 'Ask a healthcare professional if you are pregnant, take medicines or have a health condition. Traditional use is not proof of a health benefit.' : '${cautions.take(2).map((c) => '• $c').join('\n')}\nTraditional use is not proof of a health benefit.',
                    title: 'Safety',
                    color: C.rose,
                    ink: C.roseInk,
                    icon: Icons.health_and_safety_outlined,
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton('Full details', trailing: Icons.chevron_right_rounded, onTap: () => push(context, BlendDetailScreen(blendId: b.id))),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Keeps the horizontal slice between two fractions of the height.
class _Band extends CustomClipper<Rect> {
  _Band(this.from, this.to);
  final double from, to;
  @override
  Rect getClip(Size s) => Rect.fromLTRB(-20, from == 0 ? -20 : s.height * from, s.width + 20, to == 1 ? s.height + 20 : s.height * to);
  @override
  bool shouldReclip(_Band old) => old.from != from || old.to != to;
}

class _PowderPuff extends CustomPainter {
  _PowderPuff(this.v, this.sachetHeight);
  final double v, sachetHeight;
  static const _colors = [Color(0xFFC9A45C), Color(0xFF8FB05A), Color(0xFFE2C98A), Color(0xFF6E8F4E), Color(0xFFD9B06B)];
  @override
  void paint(Canvas canvas, Size size) {
    if (v <= 0 || v >= 1) return;
    final mouth = Offset(size.width / 2, size.height / 2 - sachetHeight * .28);
    for (var i = 0; i < 90; i++) {
      final r = Random(i * 13 + 1);
      final a = -pi / 2 + (r.nextDouble() - .5) * 2.4;
      final speed = 40 + r.nextDouble() * 150;
      final at = mouth + Offset(cos(a), sin(a)) * speed * v + Offset(0, 190 * v * v);
      canvas.drawCircle(at, 1.2 + r.nextDouble() * 2.8, Paint()..color = _colors[i % _colors.length].withValues(alpha: (1 - v) * .95));
    }
    for (var i = 0; i < 7; i++) {
      final r = Random(i * 29 + 7);
      final a = -pi / 2 + (r.nextDouble() - .5) * 2.8;
      final at = mouth + Offset(cos(a), sin(a)) * (70 + r.nextDouble() * 120) * v + Offset(0, 150 * v * v);
      paintLeaf(canvas, at, 10 + r.nextDouble() * 10, a + v * 4, C.leafLight.withValues(alpha: 1 - v));
    }
  }

  @override
  bool shouldRepaint(_PowderPuff old) => old.v != v;
}

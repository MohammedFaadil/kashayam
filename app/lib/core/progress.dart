import 'dart:math';

import 'package:flutter/material.dart';

import 'motion.dart';
import 'theme.dart';

/// Progress shapes in the app's own style: solid mint green on a soft track, nothing else.
const kTrack = Color(0xFFE3EDE7);

class ThemeRing extends StatelessWidget {
  const ThemeRing({super.key, required this.value, required this.child, this.size = 118, this.stroke = 11, this.color = C.green, this.track = kTrack});
  final double value, size, stroke;
  final Color color, track;
  final Widget child;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
          duration: Duration(milliseconds: reduceMotion(context) ? 0 : 900),
          curve: Curves.easeOutCubic,
          builder: (_, v, c) => CustomPaint(painter: _RingPainter(v, stroke, color, track), child: c),
          child: size < 30 ? child : Center(child: Padding(padding: EdgeInsets.all(stroke + 3), child: FittedBox(fit: BoxFit.scaleDown, child: child))),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.stroke, this.color, this.track);
  final double value, stroke;
  final Color color, track;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawOval(rect, paint);
    if (value <= 0) return;
    canvas.drawArc(rect, -pi / 2, 2 * pi * value, false, paint
      ..color = color
      ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

/// Short rounded steps, the same look as the order steps at the top of checkout.
/// Each entry is how full that step is, from 0 to 1.
class SegmentBar extends StatelessWidget {
  const SegmentBar(this.parts, {super.key, this.height = 6, this.color = C.green, this.track = kTrack});
  final List<double> parts;
  final double height;
  final Color color, track;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0) SizedBox(width: parts.length > 9 ? 3 : 5),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(height),
              child: Container(
                height: height,
                color: track,
                alignment: Alignment.centerLeft,
                child: AnimatedFractionallySizedBox(
                  duration: Duration(milliseconds: reduceMotion(context) ? 0 : 450),
                  curve: Curves.easeOutCubic,
                  widthFactor: parts[i].clamp(0, 1).toDouble(),
                  heightFactor: 1,
                  child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height))),
                ),
              ),
            ),
          ),
        ],
      ]);
}

/// The tick-mark dial from the theme's brew timer: one tick for every day of the plan, around a white disc.
class DayDial extends StatelessWidget {
  const DayDial({super.key, required this.ticks, required this.child, this.today, this.size = 132});
  final List<Color> ticks;
  final int? today; // which tick is today
  final double size;
  final Widget child;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: reduceMotion(context) ? 0 : 1100),
          curve: Curves.easeOutCubic,
          builder: (_, t, c) => CustomPaint(painter: _DialPainter(ticks, today, t), child: c),
          child: Center(
            child: Container(
              width: size * .66,
              height: size * .66,
              // an even rim and soft glow, so the whole disc reads on a white card
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: C.mint, width: 2), boxShadow: const [BoxShadow(color: Color(0x1F1F5E43), blurRadius: 14, offset: Offset(0, 2))]),
              padding: EdgeInsets.all(size * .07),
              child: FittedBox(fit: BoxFit.scaleDown, child: child),
            ),
          ),
        ),
      );
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.ticks, this.today, this.t);
  final List<Color> ticks;
  final int? today;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final n = ticks.length;
    if (n == 0) return;
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final length = outer * .15;
    // thinner ticks for longer plans, so 90 days still read as separate marks
    final width = min(outer * .075, 2 * pi * (outer - length) / n * .55);
    for (var i = 0; i < n; i++) {
      if (i / n > t) break;
      final a = -pi / 2 + 2 * pi * i / n;
      final dir = Offset(cos(a), sin(a));
      final isToday = i == today;
      final paint = Paint()
        ..color = ticks[i]
        ..strokeCap = StrokeCap.round
        ..strokeWidth = isToday ? width * 1.5 : width;
      canvas.drawLine(c + dir * (outer - length - width - (isToday ? outer * .05 : 0)), c + dir * (outer - width), paint);
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.t != t || old.today != today || old.ticks.join() != ticks.join();
}

/// A shape with two soft and two tight corners, like a leaf. Used for badges and small illustrations.
BorderRadius leafCorners(double size) => BorderRadius.only(topLeft: Radius.circular(size * .5), bottomRight: Radius.circular(size * .5), topRight: Radius.circular(size * .18), bottomLeft: Radius.circular(size * .18));

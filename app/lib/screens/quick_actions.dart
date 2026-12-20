import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/motion.dart';
import '../core/progress.dart';
import '../core/theme.dart';

enum QuickArt { plans, orders, progress, help }

/// Four equal tiles, each with its own small moving illustration.
class QuickActions extends StatefulWidget {
  const QuickActions({super.key, required this.items});
  final List<(QuickArt, String, VoidCallback)> items;
  @override
  State<QuickActions> createState() => _QuickActionsState();
}

class _QuickActionsState extends State<QuickActions> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.value = .8;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < widget.items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: FadeSlideIn(order: i + 2, child: _Tile(widget.items[i].$1, widget.items[i].$2, widget.items[i].$3, _c, i * .17))),
        ]
      ]);
}

// the theme's four pastel tints
const _washes = {QuickArt.plans: C.mint, QuickArt.orders: C.peach, QuickArt.progress: C.butter, QuickArt.help: C.lavender};

class _Tile extends StatefulWidget {
  const _Tile(this.art, this.label, this.onTap, this.time, this.phase);
  final QuickArt art;
  final String label;
  final VoidCallback onTap;
  final Animation<double> time;
  final double phase;
  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedScale(
          scale: _down ? .93 : 1,
          duration: const Duration(milliseconds: 130),
          child: Container(
            height: 112,
            // a white card like the rest of the app, with the art on a leaf-shaped pastel patch
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: softShadow),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(color: _washes[widget.art], borderRadius: leafCorners(62)),
                child: AnimatedBuilder(
                  animation: widget.time,
                  builder: (_, _) => CustomPaint(painter: _ArtPainter(widget.art, (widget.time.value + widget.phase) % 1.0)),
                ),
              ),
              const SizedBox(height: 9),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: FittedBox(fit: BoxFit.scaleDown, child: Text(widget.label, maxLines: 1, style: ts(11.5, w8)))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Little drawings from the Kashayam world: the sachet box, the jute pouch, a growing plant and a cup to chat over.
class _ArtPainter extends CustomPainter {
  _ArtPainter(this.art, this.t);
  final QuickArt art;
  final double t;

  static const _card = Color(0xFFE3C796), _cardDark = Color(0xFFC9A46C), _jute = Color(0xFFD6B47C), _juteDark = Color(0xFFB08A52);
  static const _leaf = Color(0xFF63B488), _clay = Color(0xFFD9825B), _clayDark = Color(0xFFBC6541);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 56);
    Paint fill(Color c) => Paint()..color = c;
    Paint line(Color c, [double w = 1.6]) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    RRect box(double x, double y, double w, double h, double r) => RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));
    // a short eased pulse once per loop
    double pulse(double from, double to) => t < from || t > to ? 0 : sin((t - from) / (to - from) * pi);
    // a soft shadow the object stands on
    void ground(double w, [double lift = 0]) => canvas.drawOval(Rect.fromCenter(center: const Offset(28, 45.5), width: w - lift * 2, height: 4), fill(const Color(0x1F1F5E43)));

    switch (art) {
      case QuickArt.plans: // the Kashayam box: sachets lift out and the lid tips open
        final open = pulse(.1, .8);
        ground(30);
        // three sachets in the meal colours, standing in the box
        for (final (x, angle, color, delay) in const [(18.5, -.2, Color(0xFFFFC9A3), 0.0), (31.5, .2, Color(0xFFC9BDF5), .08), (25.0, 0.0, Color(0xFFFFE07A), .04)]) {
          final up = pulse(.1 + delay, .8 + delay) * 6;
          canvas
            ..save()
            ..translate(x + 3, 30 - up)
            ..rotate(angle)
            ..drawRRect(box(-4, -11, 9, 15, 1.8), fill(color))
            ..restore();
        }
        paintLeaf(canvas, Offset(27, 22 - open * 8), 7, -.9, C.green.withValues(alpha: open));
        canvas
          ..drawRRect(box(14, 28, 28, 17, 3.5), fill(_card))
          ..drawRRect(box(14, 28, 28, 4.5, 2), fill(_cardDark))
          ..drawRect(const Rect.fromLTWH(25.5, 28, 5, 17), fill(C.green))
          ..drawCircle(const Offset(28, 37.5), 4.6, fill(const Color(0xFFFFFAF0)));
        paintLeaf(canvas, const Offset(25.8, 39.2), 6.2, -.65, C.green);
      case QuickArt.orders: // the jute pouch on its way, leaving a dotted path
        final hop = sin(t * 2 * pi * 2).abs() * 2.4;
        for (var i = 0; i < 4; i++) {
          final k = (t * 2 + i / 4) % 1.0;
          canvas.drawCircle(Offset(21 - k * 13, 43), 1.5 * (1 - k) + .5, fill(C.peachInk.withValues(alpha: .65 * (1 - k))));
        }
        ground(24, hop);
        canvas
          ..save()
          ..translate(32, 31 - hop)
          ..rotate(sin(t * 2 * pi * 2) * .07);
        final pouch = Path()
          ..moveTo(-7.5, -9)
          ..quadraticBezierTo(-14.5, 1, -11.5, 10)
          ..quadraticBezierTo(-10, 13.5, 0, 13.5)
          ..quadraticBezierTo(10, 13.5, 11.5, 10)
          ..quadraticBezierTo(14.5, 1, 7.5, -9)
          ..close();
        canvas
          ..drawPath(pouch, fill(_jute))
          ..drawPath(Path()
            ..moveTo(-7.5, -9)
            ..lineTo(-10, -15.5)
            ..quadraticBezierTo(0, -11.5, 10, -15.5)
            ..lineTo(7.5, -9)
            ..close(), fill(_juteDark))
          ..drawLine(const Offset(-8.5, -9), const Offset(8.5, -9), line(C.greenDark, 2.4))
          ..drawCircle(const Offset(0, 2.5), 6.2, fill(const Color(0xFFFFFAF0)));
        paintLeaf(canvas, const Offset(-3.2, 4.8), 8.8, -.65, C.green);
        canvas.restore();
      case QuickArt.progress: // a plant in a clay pot that puts out leaf after leaf
        final grow = Curves.easeOutCubic.transform((t / .6).clamp(0, 1).toDouble());
        final g = t > .92 ? 1 - (t - .92) / .08 * .65 : .35 + .65 * grow;
        ground(24);
        final tip = Offset(28, 33 - 21 * g);
        canvas.drawPath(Path()
          ..moveTo(28, 34)
          ..quadraticBezierTo(25.5, 33 - 10 * g, tip.dx, tip.dy), line(C.greenDark, 2));
        double at(double from) => ((g - from) / .3).clamp(0, 1).toDouble();
        if (at(.3) > 0) paintLeaf(canvas, const Offset(27, 28), 13 * at(.3), -2.7, _leaf);
        if (at(.5) > 0) paintLeaf(canvas, const Offset(27.4, 23.5), 13 * at(.5), -.5, C.green);
        if (at(.68) > 0) {
          paintLeaf(canvas, tip, 10 * at(.68), -2.25, C.green);
          paintLeaf(canvas, tip, 10 * at(.68), -.85, _leaf);
        }
        canvas
          ..drawRRect(box(17.5, 33, 21, 4.5, 2), fill(_clayDark))
          ..drawPath(Path()
            ..moveTo(19.5, 37)
            ..lineTo(36.5, 37)
            ..lineTo(34, 45.5)
            ..lineTo(22, 45.5)
            ..close(), fill(_clay));
      case QuickArt.help: // a warm cup of Kashayam and a friendly speech bubble
        ground(28);
        for (var i = 0; i < 2; i++) {
          final k = (t * 1.5 + i * .5) % 1.0;
          final x = 17.0 + i * 7;
          canvas.drawPath(Path()
            ..moveTo(x, 27 - k * 7)
            ..quadraticBezierTo(x - 3, 23.5 - k * 7, x, 20 - k * 7), line(C.green.withValues(alpha: sin(k * pi) * .75), 1.7));
        }
        canvas
          ..drawArc(const Rect.fromLTWH(28, 31.5, 10, 9), -pi / 2, pi, false, line(C.greenDark, 2.4))
          ..drawPath(Path()
            ..moveTo(11, 29)
            ..lineTo(32, 29)
            ..quadraticBezierTo(31.5, 45, 21.5, 45)
            ..quadraticBezierTo(11.5, 45, 11, 29)
            ..close(), fill(C.green));
        paintLeaf(canvas, const Offset(18, 38.5), 8.5, -.65, Colors.white);
        // the bubble pops gently and its dots take turns
        final pop = 1 + pulse(.05, .35) * .1;
        canvas
          ..save()
          ..translate(39, 18)
          ..scale(pop);
        canvas
          ..drawRRect(box(-11.5, -8.5, 23, 15.5, 7.5), fill(Colors.white))
          ..drawPath(Path()
            ..moveTo(-6, 5.5)
            ..lineTo(-9, 11)
            ..lineTo(0, 6.5)
            ..close(), fill(Colors.white));
        for (var i = 0; i < 3; i++) {
          final lift = sin(((t * 2.4 - i * .16) % 1.0) * pi * 2).clamp(0, 1) * 2.4;
          canvas.drawCircle(Offset(-5.5 + i * 5.5, -.8 - lift), 1.8, fill(C.lavenderInk));
        }
        canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.t != t;
}

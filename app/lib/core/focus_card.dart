import 'dart:math';

import 'package:flutter/material.dart' hide Focus;

import '../models/models.dart';
import 'progress.dart';
import 'theme.dart';

/// The deep colour that goes with each of the theme's pastel tints.
Color inkFor(Color tint) => tint == C.peach
    ? C.peachInk
    : tint == C.butter
        ? C.butterInk
        : tint == C.lavender
            ? C.lavenderInk
            : tint == C.sky
                ? C.skyInk
                : tint == C.rose
                    ? C.roseInk
                    : C.green;

/// One wellness focus: a large herb photo in its own shape, over a botanical impression that differs card to card.
class FocusCard extends StatelessWidget {
  const FocusCard({super.key, required this.focus, required this.image, required this.index, required this.selected, required this.onTap});
  final Focus focus;
  final String image;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  static const height = 190.0;
  static const _photo = 104.0;

  /// Photo outlines take turns: a leaf, an arch, a circle and a leaf facing the other way.
  static BorderRadius shape(int i) {
    const round = Radius.circular(_photo / 2);
    const soft = Radius.circular(20);
    return switch (i % 4) {
      0 => leafCorners(_photo),
      1 => const BorderRadius.only(topLeft: round, topRight: round, bottomLeft: soft, bottomRight: soft),
      2 => const BorderRadius.all(round),
      _ => const BorderRadius.only(topRight: round, bottomLeft: round, topLeft: soft, bottomRight: soft),
    };
  }

  @override
  Widget build(BuildContext context) {
    final ink = inkFor(focus.tint);
    final outline = shape(index);
    return Semantics(
      selected: selected,
      child: AppCard(
        color: focus.tint,
        radius: 28,
        shadow: false,
        padding: EdgeInsets.zero,
        border: selected ? C.green : Colors.transparent,
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: MediaQuery.withNoTextScaling(
              child: Stack(children: [
                Positioned.fill(child: CustomPaint(painter: BotanicalPainter(index, ink))),
                Positioned(
                  left: 11,
                  top: 11,
                  child: Container(
                    width: _photo,
                    height: _photo,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: outline, boxShadow: [BoxShadow(color: ink.withValues(alpha: .28), blurRadius: 14, offset: const Offset(0, 7), spreadRadius: -4)]),
                    child: ClipRRect(borderRadius: outline.subtract(BorderRadius.circular(4)).resolve(TextDirection.ltr), child: Photo(image, width: _photo, height: _photo, radius: 0, cacheWidth: 330)),
                  ),
                ),
                Positioned(
                  right: 11,
                  top: 11,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? C.green : Colors.white.withValues(alpha: .85), border: Border.all(color: selected ? C.green : ink.withValues(alpha: .35), width: 1.8)),
                    child: AnimatedScale(duration: const Duration(milliseconds: 220), curve: Curves.easeOutBack, scale: selected ? 1 : 0, child: const Icon(Icons.check_rounded, size: 18, color: Colors.white)),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 10,
                  bottom: 12,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(focus.title, maxLines: 1, style: ts(15.5, w8))),
                    const SizedBox(height: 2),
                    // one line on every card, so all titles line up
                    SizedBox(height: 16, width: double.infinity, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(focus.subtitle, maxLines: 1, style: ts(11.5, w6, C.muted)))),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Eight pressed-plant impressions. Each is drawn in white with a faint touch of the card's own colour,
/// rising from the top right corner behind the content.
class BotanicalPainter extends CustomPainter {
  BotanicalPainter(this.kind, this.ink);
  final int kind;
  final Color ink;

  static const motifs = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = Colors.white.withValues(alpha: .62);
    final faint = Paint()..color = ink.withValues(alpha: .09);
    Paint line(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    final vein = line(ink.withValues(alpha: .2), 1.2);

    /// A pointed leaf from [at], [length] long, turned by [angle], with a midrib.
    void leaf(Offset at, double length, double angle, [double fat = .46, Paint? paint]) {
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(angle)
        ..drawPath(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(length * .45, -length * fat, length, 0)
              ..quadraticBezierTo(length * .55, length * fat, 0, 0)
              ..close(),
            paint ?? fill)
        ..drawLine(Offset.zero, Offset(length * .86, 0), vein)
        ..restore();
    }

    final w = size.width;
    switch (kind % motifs) {
      case 0: // one broad leaf with side veins
        canvas
          ..save()
          ..translate(w - 66, 104)
          ..rotate(-1.0);
        leaf(Offset.zero, 112, 0, .55);
        for (var i = 1; i < 6; i++) {
          final x = i * 15.0;
          final reach = 20.0 - (i - 2.5).abs() * 4;
          canvas
            ..drawLine(Offset(x, 0), Offset(x + 12, -reach), vein)
            ..drawLine(Offset(x, 0), Offset(x + 12, reach), vein);
        }
        canvas.restore();
      case 1: // a fern frond
        final stem = Path()
          ..moveTo(w - 62, 112)
          ..quadraticBezierTo(w - 34, 66, w - 4, 38);
        canvas.drawPath(stem, line(Colors.white.withValues(alpha: .75), 2.4));
        final metric = stem.computeMetrics().first;
        for (var i = 1; i <= 7; i++) {
          final t = metric.getTangentForOffset(metric.length * i / 8)!;
          final along = -t.angle;
          final length = 30.0 - i * 2.4;
          leaf(t.position, length, along - 1.05, .36);
          leaf(t.position, length, along + 1.05, .36);
        }
      case 2: // a five-petal blossom
        final c = Offset(w - 34, 76);
        for (var i = 0; i < 5; i++) {
          leaf(c, 44, i * 2 * pi / 5 - .5, .78);
        }
        canvas
          ..drawCircle(c, 9, faint)
          ..drawCircle(c, 4, line(ink.withValues(alpha: .25), 1.4));
        for (var i = 0; i < 7; i++) {
          canvas.drawCircle(c + Offset(cos(i * .9), sin(i * .9)) * 13, 1.7, Paint()..color = ink.withValues(alpha: .22));
        }
      case 3: // a sprig with paired leaves
        final base = Offset(w - 52, 116);
        canvas.drawLine(base, Offset(w - 20, 44), line(Colors.white.withValues(alpha: .8), 2.6));
        for (var i = 0; i < 3; i++) {
          final p = Offset.lerp(base, Offset(w - 20, 44), .22 + i * .27)!;
          leaf(p, 34 - i * 3, -2.35, .52);
          leaf(p, 34 - i * 3, -.1, .52);
        }
        leaf(Offset(w - 20, 44), 24, -1.15, .5);
      case 4: // an umbel of seeds, like coriander or fennel
        final root = Offset(w - 46, 118);
        for (var i = 0; i < 7; i++) {
          final tip = root + Offset(-30 + i * 12.5, -60 - sin(i / 6 * pi) * 22);
          canvas.drawPath(
              Path()
                ..moveTo(root.dx, root.dy)
                ..quadraticBezierTo(root.dx + (tip.dx - root.dx) * .35, root.dy - 34, tip.dx, tip.dy),
              line(Colors.white.withValues(alpha: .75), 1.8));
          for (var k = 0; k < 5; k++) {
            final a = k * 2 * pi / 5 + i;
            canvas.drawCircle(tip + Offset(cos(a), sin(a)) * 6.2, 3.6, fill);
          }
          canvas.drawCircle(tip, 3, faint);
        }
      case 5: // a fan-shaped leaf
        final root = Offset(w - 44, 108);
        for (var i = 0; i < 7; i++) {
          leaf(root, 70 - (i - 3).abs() * 6.0, -2.35 + i * .36, .2);
        }
        canvas.drawLine(root, root + const Offset(-10, 20), line(Colors.white.withValues(alpha: .8), 2.4));
      case 6: // pressed-leaf rings, like a fingerprint of a leaf
        canvas
          ..save()
          ..translate(w - 40, 66)
          ..rotate(-.75);
        for (var i = 0; i < 5; i++) {
          final r = 54.0 - i * 10;
          canvas.drawPath(
              Path()
                ..moveTo(-r, 0)
                ..quadraticBezierTo(0, -r * .86, r, 0)
                ..quadraticBezierTo(0, r * .86, -r, 0)
                ..close(),
              line(Colors.white.withValues(alpha: .85), 2.6));
        }
        canvas
          ..drawLine(const Offset(-62, 0), const Offset(40, 0), vein)
          ..restore();
      default: // a long compound leaf, like neem or moringa
        final a = Offset(w - 74, 108), b = Offset(w - 6, 34);
        canvas.drawLine(a, b, line(Colors.white.withValues(alpha: .8), 1.8));
        for (var i = 1; i <= 5; i++) {
          final p = Offset.lerp(a, b, i / 6)!;
          canvas
            ..drawOval(Rect.fromCenter(center: p + const Offset(-9, -9), width: 17, height: 17), fill)
            ..drawOval(Rect.fromCenter(center: p + const Offset(10, 9), width: 17, height: 17), fill)
            ..drawLine(p, p + const Offset(-9, -9), vein)
            ..drawLine(p, p + const Offset(10, 9), vein);
        }
        canvas.drawOval(Rect.fromCenter(center: b, width: 19, height: 19), fill);
    }
    // a few stray seeds at the right edge, above the words, placed differently for each card
    final r = Random(kind + 3);
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(Offset(w - 8 - r.nextDouble() * 28, 118 + r.nextDouble() * 20), 1.6 + r.nextDouble() * 2, i.isEven ? fill : faint);
    }
  }

  @override
  bool shouldRepaint(BotanicalPainter old) => old.kind != kind || old.ink != ink;
}

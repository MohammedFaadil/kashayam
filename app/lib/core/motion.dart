import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// All motion respects the phone's "remove animations" setting.
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// One-time gentle entrance: fades in while rising. [order] staggers neighbours without timers.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.order = 0});
  final Widget child;
  final int order;
  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    final delay = min(order, 8) * 80;
    final total = 460 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 22 * (1 - v)), child: c)),
      child: child,
    );
  }
}

Path leafPath(double w) => Path()
  ..moveTo(0, 0)
  ..quadraticBezierTo(w * .45, -w * .42, w, 0)
  ..quadraticBezierTo(w * .55, w * .42, 0, 0)
  ..close();

void paintLeaf(Canvas canvas, Offset at, double size, double angle, Color color) {
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(angle)
    ..drawPath(leafPath(size), Paint()..color = color)
    ..drawLine(Offset.zero, Offset(size * .82, 0), Paint()
      ..color = Colors.white.withValues(alpha: color.a * .45)
      ..strokeWidth = max(.7, size * .045))
    ..restore();
}

/// Slow drifting leaves behind or over a surface. Never blocks touches.
class FloatingLeaves extends StatefulWidget {
  const FloatingLeaves({super.key, required this.child, this.color = C.green, this.count = 7, this.opacity = .16});
  final Widget child;
  final Color color;
  final int count;
  final double opacity;
  @override
  State<FloatingLeaves> createState() => _FloatingLeavesState();
}

class _FloatingLeavesState extends State<FloatingLeaves> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 16));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _c.stop();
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
  Widget build(BuildContext context) => Stack(fit: StackFit.passthrough, children: [
        widget.child,
        Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: ClipRect(child: CustomPaint(painter: _DriftPainter(_c, widget.color, widget.count, widget.opacity)))))),
      ]);
}

class _DriftPainter extends CustomPainter {
  _DriftPainter(this.t, this.color, this.count, this.opacity) : super(repaint: t);
  final Animation<double> t;
  final Color color;
  final int count;
  final double opacity;
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < count; i++) {
      final r = Random(i * 97 + 5);
      final x0 = r.nextDouble(), y0 = r.nextDouble(), s = 10 + r.nextDouble() * 18, speed = 1 + r.nextInt(2);
      final p = (y0 + t.value * speed) % 1.0;
      final x = size.width * x0 + sin((t.value * 2 * pi * speed) + i) * 22;
      final y = size.height * 1.12 * p - size.height * .06;
      paintLeaf(canvas, Offset(x, y), s, sin(t.value * 2 * pi * speed + i * 1.7) * .8 + i, color.withValues(alpha: opacity * sin(p * pi).abs().clamp(.25, 1)));
    }
  }

  @override
  bool shouldRepaint(_DriftPainter old) => old.color != color;
}

/// Wisps of steam rising from a warm cup.
class Steam extends StatefulWidget {
  const Steam({super.key, this.width = 120, this.height = 60, this.active = true});
  final double width, height;
  final bool active;
  @override
  State<Steam> createState() => _SteamState();
}

class _SteamState extends State<Steam> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  void _sync() {
    if (widget.active && !reduceMotion(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Steam old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: AnimatedOpacity(opacity: widget.active ? 1 : 0, duration: const Duration(milliseconds: 400), child: CustomPaint(size: Size(widget.width, widget.height), painter: _SteamPainter(_c))));
}

class _SteamPainter extends CustomPainter {
  _SteamPainter(this.t) : super(repaint: t);
  final Animation<double> t;
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final p = (t.value + i / 3) % 1.0;
      final x = size.width * (.28 + i * .22);
      final base = size.height * (1 - p * .45);
      final path = Path()..moveTo(x, base);
      for (var k = 1; k <= 12; k++) {
        final f = k / 12;
        path.lineTo(x + sin(f * pi * 2.2 + p * pi * 2 + i) * 6 * f, base - f * size.height * .55);
      }
      canvas.drawPath(path, Paint()
        ..color = C.green.withValues(alpha: .35 * sin(p * pi))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2));
    }
  }

  @override
  bool shouldRepaint(_SteamPainter old) => false;
}

/// A short burst of leaves, used when a cup is completed or an order is placed.
void celebrate(BuildContext context, {String message = ''}) {
  if (reduceMotion(context)) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  HapticFeedback.mediumImpact();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: _Burst(
        message: message,
        onDone: () {
          if (entry.mounted) entry.remove();
        },
      ),
    ),
  );
  overlay.insert(entry);
}

class _Burst extends StatefulWidget {
  const _Burst({required this.onDone, required this.message});
  final VoidCallback onDone;
  final String message;
  @override
  State<_Burst> createState() => _BurstState();
}

class _BurstState extends State<_Burst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
    ..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final pop = Curves.elasticOut.transform((_c.value / .55).clamp(0, 1));
          final fade = (1 - ((_c.value - .75) / .25)).clamp(0.0, 1.0);
          return Material(
            type: MaterialType.transparency,
            child: Stack(fit: StackFit.expand, children: [
              CustomPaint(painter: _BurstPainter(_c.value)),
              Center(
                child: Opacity(
                  opacity: fade,
                  child: Transform.scale(
                    scale: pop,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(width: 96, height: 96, decoration: BoxDecoration(color: C.green, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 5), boxShadow: softShadow), child: const Icon(Icons.check_rounded, color: Colors.white, size: 52)),
                      if (widget.message.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: softShadow), child: Text(widget.message, style: ts(14, w8, C.greenDark))),
                      ],
                    ]),
                  ),
                ),
              ),
            ]),
          );
        },
      );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.v);
  final double v;
  static const _colors = [C.green, C.leafLight, Color(0xFF9CC95A), Color(0xFFF2B233), C.greenDark];
  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    for (var i = 0; i < 34; i++) {
      final r = Random(i * 31 + 3);
      final a = r.nextDouble() * 2 * pi;
      final reach = 90 + r.nextDouble() * size.width * .55;
      final out = Curves.easeOutCubic.transform(v.clamp(0, 1));
      final at = centre + Offset(cos(a), sin(a)) * reach * out + Offset(0, 170 * v * v);
      paintLeaf(canvas, at, 12 + r.nextDouble() * 14, a + v * 5, _colors[i % _colors.length].withValues(alpha: (1 - v).clamp(0, 1)));
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.v != v;
}

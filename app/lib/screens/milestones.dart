import 'dart:math';

import 'package:flutter/material.dart';

import '../core/motion.dart';
import '../core/theme.dart';

class Milestone {
  const Milestone(this.title, this.detail, this.icon, this.have, this.need);
  final String title, detail;
  final IconData icon;
  final int have, need;
  bool get earned => have >= need;
}

/// Milestones as a medal case: what you have won shines as rosettes on a deep green shelf,
/// and what is still locked waits below as plain dashed outlines with how far there is to go.
class MilestoneShelf extends StatelessWidget {
  const MilestoneShelf(this.items, {super.key});
  final List<Milestone> items;

  static const _medals = [
    [Color(0xFFFFE08A), Color(0xFFE0A106)], // gold
    [Color(0xFFFFC09A), Color(0xFFD9672B)], // copper
    [Color(0xFFB9EC9F), Color(0xFF4E9E3F)], // leaf
    [Color(0xFFCFC3FA), Color(0xFF6A50C4)], // violet
    [Color(0xFFA9DBF5), Color(0xFF2676AC)], // sky
    [Color(0xFFFFB9B2), Color(0xFFC4453A)], // rose
  ];

  @override
  Widget build(BuildContext context) {
    final won = [for (var i = 0; i < items.length; i++) if (items[i].earned) i];
    final waiting = [for (var i = 0; i < items.length; i++) if (!items[i].earned) i]..sort((a, b) => (items[b].have / items[b].need).compareTo(items[a].have / items[a].need));

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), gradient: const RadialGradient(center: Alignment(0, -.5), radius: 1.2, colors: [Color(0xFF2F7D5B), Color(0xFF123527)])),
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 16),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.emoji_events_rounded, size: 19, color: Color(0xFFFFD66B)),
            const SizedBox(width: 6),
            Flexible(child: Text('${won.length} of ${items.length} medals won', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, w8, Colors.white))),
          ]),
          const SizedBox(height: 14),
          if (won.isEmpty)
            Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text('Your first medal is one cup away.', textAlign: TextAlign.center, style: ts(12.5, w6, Colors.white70)))
          else
            LayoutBuilder(builder: (_, box) {
              // four sit two by two, so no medal is ever left on its own row
              final width = (box.maxWidth - 12) / (won.length == 4 ? 2 : 3);
              return Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 14, children: [
                for (final i in won) SizedBox(width: width, child: _Medal(items[i], _medals[i % _medals.length])),
              ]);
            }),
        ]),
      ),
      if (waiting.isNotEmpty) ...[
        const SizedBox(height: 14),
        Row(children: [
          const Icon(Icons.lock_rounded, size: 16, color: C.muted),
          const SizedBox(width: 6),
          Text('Still to unlock', style: ts(14, w8, C.muted)),
        ]),
        const SizedBox(height: 8),
        for (final i in waiting) _Locked(items[i]),
      ],
    ]);
  }
}

class _Medal extends StatelessWidget {
  const _Medal(this.m, this.colours);
  final Milestone m;
  final List<Color> colours;
  @override
  Widget build(BuildContext context) => Semantics(
        label: '${m.title}: earned',
        excludeSemantics: true,
        child: MediaQuery.withNoTextScaling(
          child: Column(children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: reduceMotion(context) ? 0 : 800),
              curve: Curves.easeOutBack,
              builder: (_, t, child) => Transform.scale(scale: .4 + .6 * t, child: child),
              child: SizedBox(
                width: 82,
                height: 96,
                child: Stack(alignment: Alignment.topCenter, children: [
                  Positioned.fill(child: CustomPaint(painter: _RosettePainter(colours))),
                  Positioned(top: 18, child: Icon(m.icon, size: 30, color: Colors.white, shadows: const [Shadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 2))])),
                ]),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(height: 17, child: FittedBox(fit: BoxFit.scaleDown, child: Text(m.title, maxLines: 1, style: ts(12, w8, Colors.white)))),
          ]),
        ),
      );
}

/// A scalloped medal with two ribbon tails.
class _RosettePainter extends CustomPainter {
  _RosettePainter(this.colours);
  final List<Color> colours;
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, 34);
    for (final side in const [-1.0, 1.0]) {
      final tail = Path()
        ..moveTo(c.dx + side * 3, c.dy + 18)
        ..lineTo(c.dx + side * 22, c.dy + 14)
        ..lineTo(c.dx + side * 29, c.dy + 56)
        ..lineTo(c.dx + side * 18, c.dy + 49)
        ..lineTo(c.dx + side * 9, c.dy + 59)
        ..close();
      canvas.drawPath(tail, Paint()..color = Color.lerp(colours[1], Colors.black, side < 0 ? .1 : .22)!);
    }
    final edge = Path();
    const points = 16;
    for (var i = 0; i <= points * 8; i++) {
      final a = i / (points * 8) * 2 * pi;
      final r = 33 + sin(a * points) * 2.4;
      final p = c + Offset(cos(a), sin(a)) * r;
      i == 0 ? edge.moveTo(p.dx, p.dy) : edge.lineTo(p.dx, p.dy);
    }
    edge.close();
    canvas
      ..drawPath(edge.shift(const Offset(0, 4)), Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5))
      ..drawPath(edge, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colours).createShader(Rect.fromCircle(center: c, radius: 35)))
      ..drawCircle(c, 25, Paint()..color = Color.lerp(colours[1], Colors.black, .06)!)
      ..drawCircle(c, 25, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: .75))
      ..drawArc(Rect.fromCircle(center: c, radius: 29.5), pi * 1.05, pi * .5, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: .7));
  }

  @override
  bool shouldRepaint(_RosettePainter old) => old.colours != colours;
}

class _Locked extends StatelessWidget {
  const _Locked(this.m);
  final Milestone m;
  @override
  Widget build(BuildContext context) {
    final share = m.need == 0 ? 0.0 : m.have / m.need;
    final left = m.need - m.have;
    return Semantics(
      label: '${m.title}: locked, ${m.have} of ${m.need}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: CustomPaint(
          foregroundPainter: _DashedOutline(),
          child: SizedBox(
            height: 74,
            child: MediaQuery.withNoTextScaling(
              child: Row(children: [
                const SizedBox(width: 12),
                SizedBox(
                  width: 50,
                  height: 50,
                  child: CustomPaint(
                    painter: _ProgressArc(share),
                    child: Icon(m.icon, size: 23, color: const Color(0xFF93A69B)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14, w8, const Color(0xFF55675D))),
                    Text(m.detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, w6, C.muted)),
                  ]),
                ),
                const SizedBox(width: 8),
                Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$left to go', style: ts(12.5, w8, C.green)),
                  Text('${m.have} of ${m.need}', style: ts(11, w6, C.muted)),
                ]),
                const SizedBox(width: 14),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressArc extends CustomPainter {
  _ProgressArc(this.share);
  final double share;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2.5);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFE1EAE5);
    canvas.drawOval(rect, paint);
    canvas.drawArc(rect, -pi / 2, 2 * pi * share.clamp(0, 1), false, paint..color = C.green);
  }

  @override
  bool shouldRepaint(_ProgressArc old) => old.share != share;
}

class _DashedOutline extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(.8), const Radius.circular(22)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFFBCCDC3);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 11) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

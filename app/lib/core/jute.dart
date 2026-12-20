import 'dart:math';

import 'package:flutter/material.dart';

import 'art.dart';
import 'focus_card.dart' show inkFor;
import 'motion.dart';
import 'progress.dart';
import 'theme.dart';

const kJutePouchAsset = 'assets/art/jute_pouch.webp';

/// A jute pouch of herbal powder: shaped from a photo of real hessian weave, with leaves at the mouth
/// that sway a little and a stitched paper label.
class JutePouch extends StatefulWidget {
  const JutePouch({super.key, this.width = 120, this.label = 'KASHAYAM', this.sub = 'herbal powder'});
  final double width;
  final String label, sub;
  @override
  State<JutePouch> createState() => _JutePouchState();
}

class _JutePouchState extends State<JutePouch> with SingleTickerProviderStateMixin {
  late final _sway = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _sway.value = .25;
    } else if (!_sway.isAnimating) {
      _sway.repeat();
    }
  }

  @override
  void dispose() {
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.width,
        height: widget.width * 1.22,
        child: FittedBox(
          child: SizedBox(
            width: 200,
            height: 244,
            child: Stack(children: [
              Positioned.fill(child: AnimatedBuilder(animation: _sway, builder: (_, _) => CustomPaint(painter: _SprigPainter(sin(_sway.value * 2 * pi))))),
              const Positioned.fill(child: Image(image: AssetImage(kJutePouchAsset), filterQuality: FilterQuality.medium)),
              Positioned(
                left: 46,
                right: 54,
                top: 130,
                height: 76,
                child: Transform.rotate(
                  angle: -.045,
                  child: MediaQuery.withNoTextScaling(
                    child: Container(
                      decoration: BoxDecoration(color: const Color(0xFFFBF5E6), borderRadius: BorderRadius.circular(9), boxShadow: const [BoxShadow(color: Color(0x77301C04), blurRadius: 9, offset: Offset(0, 4))]),
                      child: CustomPaint(
                        foregroundPainter: _StitchPainter(),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Logo(size: 28),
                          Text(widget.label, maxLines: 1, style: ts(12.5, w8, C.greenDark).copyWith(letterSpacing: 1.2)),
                          Text(widget.sub, maxLines: 1, style: ts(9, w7, const Color(0xFF8A6535))),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// Fresh leaves standing in the mouth of the pouch. [wind] runs from -1 to 1.
class _SprigPainter extends CustomPainter {
  _SprigPainter(this.wind);
  final double wind;
  @override
  void paint(Canvas canvas, Size size) {
    const leaves = [
      (94.0, 58.0, 60.0, -2.42, Color(0xFF3E8E5E)),
      (107.0, 57.0, 64.0, -.78, Color(0xFF2F7D5B)),
      (100.0, 56.0, 56.0, -1.66, Color(0xFF6DBB7F)),
      (88.0, 60.0, 44.0, -2.95, Color(0xFF8DC96A)),
      (112.0, 60.0, 46.0, -.2, Color(0xFF5FA85A)),
      (98.0, 56.0, 42.0, -2.05, Color(0xFF2F7D5B)),
    ];
    for (var i = 0; i < leaves.length; i++) {
      final (x, y, length, angle, color) = leaves[i];
      paintLeaf(canvas, Offset(x, y), length, angle + wind * (i.isEven ? .05 : -.035), color);
    }
  }

  @override
  bool shouldRepaint(_SprigPainter old) => old.wind != wind;
}

/// The dashed stitching round the paper label.
class _StitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(4), const Radius.circular(6)));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = const Color(0xFFB89260);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The powder-sachet journey, told on a kraft-paper card beside the jute pouch.
class OrganicStory extends StatelessWidget {
  const OrganicStory({super.key});
  static const _steps = [
    (Icons.eco_rounded, 'Select'),
    (Icons.water_drop_rounded, 'Clean'),
    (Icons.wb_sunny_rounded, 'Dry'),
    (Icons.grain_rounded, 'Powder'),
    (Icons.inventory_2_rounded, 'Pack'),
  ];
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), boxShadow: softShadow),
        child: ArtBanner(
          radius: 30,
          motif: 1,
          padding: EdgeInsets.zero,
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF6EBD3), Color(0xFFEBD9B6)]),
          child: FloatingLeaves(
            count: 5,
            opacity: .2,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('From leaf to cup', style: ts(20, w8, C.greenDark)),
                      const SizedBox(height: 4),
                      Text('How a Kashayam powder sachet is planned to be made.', style: ts(12.5, w6, const Color(0xFF6E5430), 1.4)),
                    ]),
                  ),
                  const JutePouch(width: 128),
                ]),
                const SizedBox(height: 10),
                Stack(children: [
                  // the stitched path from one step to the next
                  Positioned(left: 24, right: 24, top: 22, height: 3, child: CustomPaint(painter: _DashPainter())),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (var i = 0; i < _steps.length; i++)
                      Expanded(
                        child: FadeSlideIn(
                          order: i + 2,
                          child: Column(children: [
                            Container(
                              width: 47,
                              height: 47,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: leafCorners(47), boxShadow: const [BoxShadow(color: Color(0x33503510), blurRadius: 8, offset: Offset(0, 4), spreadRadius: -3)]),
                              child: Container(decoration: BoxDecoration(color: _tints[i], borderRadius: leafCorners(41)), child: Icon(_steps[i].$1, size: 21, color: inkFor(_tints[i]))),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(fit: BoxFit.scaleDown, child: Text(_steps[i].$2, style: ts(11, w8, const Color(0xFF5A4322)))),
                          ]),
                        ),
                      ),
                  ]),
                ]),
              ]),
            ),
          ),
        ),
      );

  static const _tints = [C.mint, C.sky, C.butter, C.peach, C.lavender];
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB89260)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var x = 0.0; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, size.height / 2), Offset(x + 4, size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

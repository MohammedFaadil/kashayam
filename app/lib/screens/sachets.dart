import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/motion.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';

/// Crimped (zig-zag sealed) top and bottom edges of a powder sachet.
class _CrimpClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const teeth = 14;
    const depth = 4.0;
    final w = size.width / teeth;
    final p = Path()..moveTo(0, depth);
    for (var i = 0; i < teeth; i++) {
      p
        ..lineTo(i * w + w / 2, 0)
        ..lineTo((i + 1) * w, depth);
    }
    p.lineTo(size.width, size.height - depth);
    for (var i = teeth - 1; i >= 0; i--) {
      p
        ..lineTo(i * w + w / 2, size.height)
        ..lineTo(i * w, size.height - depth);
    }
    return p..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

const _tints = [Color(0xFFFFDCC2), Color(0xFFFFEDA8), Color(0xFFDCD4F8)];
const _inks = [C.peachInk, C.butterInk, C.lavenderInk];

/// An illustrated powder sachet carrying a real herb photo. Drawn at a fixed design size and scaled,
/// so its layout can never overflow.
class Sachet extends StatelessWidget {
  const Sachet({super.key, required this.name, required this.image, this.period = 0, this.caption = '', this.width = 96, this.plain = false});
  final bool plain; // photo only, for tiny drawings where words could not be read
  final String name, image, caption;
  final int period;
  final double width;

  @override
  Widget build(BuildContext context) {
    final tint = _tints[period % 3];
    final ink = _inks[period % 3];
    Widget seal() => Container(height: 13, margin: const EdgeInsets.symmetric(horizontal: 6), decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: ink.withValues(alpha: .28), width: 1.2))));
    return SizedBox(
      width: width,
      height: width * 1.5,
      child: FittedBox(
        child: SizedBox(
          width: 110,
          height: 165,
          child: PhysicalShape(
            clipper: _CrimpClipper(),
            color: tint,
            elevation: 5,
            shadowColor: const Color(0x99000000),
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white.withValues(alpha: .65), tint, tint, Color.lerp(tint, Colors.black, .08)!], stops: const [0, .28, .76, 1])),
              child: MediaQuery.withNoTextScaling(
                child: Column(children: [
                  const SizedBox(height: 7),
                  seal(),
                  if (plain) ...[
                    Expanded(
                      child: Center(
                        child: Container(width: 78, height: 78, padding: const EdgeInsets.all(3), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: Photo(image, radius: 80, cacheWidth: 200)),
                      ),
                    ),
                  ] else ...[
                  const SizedBox(height: 5),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Logo(size: 13), const SizedBox(width: 3), Text('KASHAYAM', style: ts(8.5, w8, C.greenDark).copyWith(letterSpacing: 1))]),
                  const SizedBox(height: 5),
                  Container(
                    width: 58,
                    height: 58,
                    padding: const EdgeInsets.all(2.5),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Photo(image, radius: 60, cacheWidth: 200),
                  ),
                  const SizedBox(height: 3),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(name, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(10.5, w8, C.ink, 1.1)),
                        Text(caption.isEmpty ? 'Powder · 1 cup' : caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(7.5, w7, ink)),
                      ]),
                    ),
                  ),
                  ],
                  seal(),
                  const SizedBox(height: 7),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SachetData {
  const SachetData({required this.name, required this.image, this.period = 0, this.caption = '', this.count, this.onTap});
  final String name, image, caption;
  final int period;
  final int? count;
  final VoidCallback? onTap;
}

SachetData sachetFor(AppState s, Blend b, MealTime meal, {int? count, VoidCallback? onTap}) => SachetData(
      name: s.blendName(b).replaceAll(' Kashayam', ''),
      image: s.blendImage(b),
      period: meal.period,
      caption: s.t(meal.key),
      count: count,
      onTap: onTap,
    );

/// An open cardboard box with sachets standing in it. The sachets rise into place whenever its contents change.
class KashayamBox extends StatefulWidget {
  const KashayamBox({super.key, required this.sachets, required this.title, this.subtitle = '', this.deals = false});
  /// For a box that deals new mixes: sachets flip over when they change, and touching the box itself does nothing.
  final bool deals;
  final List<SachetData> sachets;
  final String title, subtitle;

  @override
  State<KashayamBox> createState() => _KashayamBoxState();
}

class _KashayamBoxState extends State<KashayamBox> with TickerProviderStateMixin {
  late final _flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 850), value: 1);
  List<SachetData> _old = const [];
  static const _w = 340.0, _h = 262.0;
  late final _open = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _open.value = 1;
    } else {
      _open.forward();
    }
  }

  String _names(List<SachetData> l) => l.map((e) => '${e.name}${e.period}').join('|');

  @override
  void didUpdateWidget(KashayamBox old) {
    super.didUpdateWidget(old);
    // new contents (another week, a new pick): the sachets rise again, the box stays open
    if (_names(old.sachets) == _names(widget.sachets) || reduceMotion(context)) return;
    if (widget.deals && _open.isCompleted) {
      _old = old.sachets;
      _flip.forward(from: 0);
    } else {
      _open.forward(from: .38);
    }
  }

  @override
  void dispose() {
    _open.dispose();
    _flip.dispose();
    super.dispose();
  }

  double _part(double from, double to, [Curve curve = Curves.easeOutCubic]) => curve.transform(((_open.value - from) / (to - from)).clamp(0, 1));

  @override
  Widget build(BuildContext context) {
    final sachets = widget.sachets;
    final title = widget.title;
    final subtitle = widget.subtitle;
    final shown = sachets.take(3).toList();
    final n = shown.length;
    final size = n <= 2 ? 108.0 : 100.0;
    final gap = n <= 1 ? 0.0 : (n == 2 ? 124.0 : 98.0);
    return Semantics(
      label: '$title. ${shown.map((e) => e.name).join(', ')}',
      child: AspectRatio(
        aspectRatio: _w / _h,
        child: FittedBox(
          child: SizedBox(
            width: _w,
            height: _h,
            child: Stack(clipBehavior: Clip.none, children: [
              // open lid and inside back wall
              Positioned(left: 28, right: 28, top: 18, height: 96, child: Transform(alignment: Alignment.bottomCenter, transform: Matrix4.identity()..setEntry(3, 2, .0016)..rotateX(-.32), child: Container(decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE7CFA4), Color(0xFFD3B27F)]), borderRadius: BorderRadius.circular(12))))),
              Positioned(left: 20, right: 20, top: 100, height: 112, child: DecoratedBox(decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8A6535), Color(0xFFA9804A)]), borderRadius: BorderRadius.circular(8)))),
              for (var i = 0; i < n; i++)
                Positioned(
                  left: _w / 2 - size / 2 + (i - (n - 1) / 2) * gap,
                  top: 26 + ((i - (n - 1) / 2).abs()) * 10,
                  child: AnimatedBuilder(
                    animation: _open,
                    builder: (_, child) {
                      final v = _part(.36 + i * .12, .76 + i * .12, Curves.easeOutBack);
                      return Transform.translate(offset: Offset(0, 96 * (1 - v)), child: Opacity(opacity: v.clamp(0, 1), child: child));
                    },
                    child: Transform.rotate(
                      angle: (i - (n - 1) / 2) * .085,
                      child: AnimatedBuilder(
                        animation: _flip,
                        builder: (_, _) {
                          // each sachet turns a little after the one before; halfway round it swaps faces
                          final t = Curves.easeInOutCubic.transform(((_flip.value - i * .14) / .72).clamp(0, 1).toDouble());
                          final back = t < .5 && i < _old.length;
                          final face = back ? _old[i] : shown[i];
                          final angle = t >= 1 ? 0.0 : (t < .5 ? t * math.pi : (t - 1) * math.pi);
                          return Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()..setEntry(3, 2, .0018)..rotateY(angle),
                            child: GestureDetector(
                        onTap: face.onTap,
                        child: Stack(clipBehavior: Clip.none, children: [
                          // a second sachet peeking out behind suggests the rest of the week's supply
                          Positioned(left: 7, top: -9, child: Transform.rotate(angle: .06, child: Container(width: size - 8, height: size * 1.4, decoration: BoxDecoration(color: Color.lerp(_tints[face.period % 3], Colors.black, .12), borderRadius: BorderRadius.circular(5))))),
                          Sachet(name: face.name, image: face.image, period: face.period, caption: face.caption, width: size),
                          if (face.count != null)
                            Positioned(right: -7, top: -7, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3), decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.white, width: 1.5)), child: Text('×${face.count}', textScaler: TextScaler.noScaling, style: ts(11, w8, Colors.white)))),
                        ]),
                      ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              // front wall with side flaps
              const Positioned(left: 0, top: 150, child: _Flap(left: true)),
              const Positioned(right: 0, top: 150, child: _Flap(left: false)),
              Positioned(
                left: 14,
                right: 14,
                top: 176,
                bottom: 6,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFE9D2A8), Color(0xFFD2AE76)]),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6), bottom: Radius.circular(18)),
                    border: Border.all(color: const Color(0xFFC49F68)),
                    boxShadow: const [BoxShadow(color: Color(0x55503510), blurRadius: 20, offset: Offset(0, 12), spreadRadius: -8)],
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: MediaQuery.withNoTextScaling(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(color: const Color(0xFFFFFAF0), borderRadius: BorderRadius.circular(14)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Logo(size: 30),
                        const SizedBox(width: 9),
                        Flexible(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14, w8, C.greenDark)), if (subtitle.isNotEmpty) Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(10.5, w6, const Color(0xFF7A5A2E)))])),
                      ]),
                    ),
                  ),
                ),
              ),
              // the closed lid lifts off and swings back
              Positioned(
                left: 12,
                right: 12,
                top: 112,
                height: 66,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _open,
                    builder: (_, child) {
                      final v = _part(.06, .48, Curves.easeInOutCubic);
                      if (v >= 1) return const SizedBox.shrink();
                      return Opacity(
                        opacity: (1 - _part(.34, .48)).clamp(0, 1),
                        child: Transform.translate(
                          offset: Offset(0, -96 * v),
                          child: Transform(alignment: Alignment.topCenter, transform: Matrix4.identity()..setEntry(3, 2, .002)..rotateX(1.15 * v), child: child),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFF0DCB4), Color(0xFFD8B77F)]), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFC49F68)), boxShadow: const [BoxShadow(color: Color(0x44503510), blurRadius: 10, offset: Offset(0, 5))]),
                      child: Stack(alignment: Alignment.center, children: [
                        Container(width: 30, color: C.green.withValues(alpha: .85)),
                        Container(width: 46, height: 46, decoration: const BoxDecoration(color: Color(0xFFFFFAF0), shape: BoxShape.circle), alignment: Alignment.center, child: const Logo(size: 32)),
                      ]),
                    ),
                  ),
                ),
              ),
              if (!widget.deals) Positioned(left: 14, right: 14, top: 176, bottom: 6, child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: () => _open.forward(from: 0))),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Flap extends StatelessWidget {
  const _Flap({required this.left});
  final bool left;
  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: left ? -.34 : .34,
        child: Container(width: 44, height: 36, decoration: BoxDecoration(color: const Color(0xFFDDBF8C), borderRadius: BorderRadius.circular(7))),
      );
}

/// All sachets of the plan laid out with how many of each are inside.
class SachetShelf extends StatelessWidget {
  const SachetShelf(this.items, {super.key});
  final List<SachetData> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
        final columns = c.maxWidth > 520 ? 5 : 3;
        final w = (c.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(spacing: 12, runSpacing: 14, children: [
          for (final e in items)
            GestureDetector(
              onTap: e.onTap,
              child: SizedBox(
                width: w,
                child: Column(children: [
                  Sachet(name: e.name, image: e.image, period: e.period, caption: e.caption, width: w - 6),
                  const SizedBox(height: 5),
                  Pill('× ${e.count ?? 1}', size: 11.5),
                ]),
              ),
            ),
        ]);
      });
}

/// A small open cardboard box with real-photo sachets standing in it.
class PlanBox extends StatelessWidget {
  const PlanBox({super.key, required this.count, this.back = false, this.images = const []});
  final List<String> images; // photos of the sachets inside; a few favourite herbs when empty
  final int count;
  final bool back; // a second box behind, for the long plans
  static const _herbs = ['tulsi', 'cumin', 'hibiscus', 'ginger', 'mint'];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final spread = count <= 3 ? 33.0 : (count == 4 ? 27.0 : 23.0);
    Widget wall(List<Color> colors) => DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors), borderRadius: BorderRadius.circular(8)));
    return FittedBox(
      child: SizedBox(
        width: 150,
        height: 118,
        child: Stack(clipBehavior: Clip.none, children: [
          if (back) Positioned(left: 30, right: 30, top: 2, height: 40, child: wall(const [Color(0xFFE7CFA4), Color(0xFFD3B27F)])),
          // inside of the box
          Positioned(left: 14, right: 14, top: 46, height: 52, child: wall(const [Color(0xFF8A6535), Color(0xFFA9804A)])),
          for (var i = 0; i < count; i++)
            Positioned(
              left: 75 - 22 + (i - (count - 1) / 2) * spread,
              top: 12 + (i - (count - 1) / 2).abs() * 5,
              child: Transform.rotate(angle: (i - (count - 1) / 2) * .11, child: Sachet(name: '', image: images.isEmpty ? s.herbImage(_herbs[i]) : images[i % images.length], period: i, width: 44, plain: true)),
            ),
          // front wall with its green band and the leaf seal
          Positioned(
            left: 8,
            right: 8,
            bottom: 2,
            height: 46,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFEBD5AB), Color(0xFFD2AE76)]),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(5), bottom: Radius.circular(13)),
                border: Border.all(color: const Color(0xFFC49F68)),
                boxShadow: const [BoxShadow(color: Color(0x55503510), blurRadius: 12, offset: Offset(0, 7), spreadRadius: -5)],
              ),
              child: Stack(alignment: Alignment.center, children: [
                Container(width: 18, color: C.green),
                Container(width: 30, height: 30, alignment: Alignment.center, decoration: const BoxDecoration(color: Color(0xFFFFFAF0), shape: BoxShape.circle), child: const Logo(size: 21)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

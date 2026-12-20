import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'progress.dart';

/// Theme 6 "Pudina Plus" design tokens.
class C {
  static const bg = Color(0xFFF4F7F3);
  static const card = Colors.white;
  static const green = Color(0xFF2F7D5B);
  static const greenDark = Color(0xFF1F5E43);
  static const mint = Color(0xFFDDF0E4);
  static const leafLight = Color(0xFF7ED3A6);
  static const peach = Color(0xFFFFE7D6);
  static const butter = Color(0xFFFFF3C7);
  static const lavender = Color(0xFFE9E4FB);
  static const sky = Color(0xFFE3F1FB);
  static const rose = Color(0xFFFDE3E1);
  static const peachInk = Color(0xFFB8561F);
  static const butterInk = Color(0xFF8C6A00);
  static const lavenderInk = Color(0xFF5B45BD);
  static const skyInk = Color(0xFF1F6A9E);
  static const roseInk = Color(0xFFB4322B);
  static const orange = Color(0xFFF27B4B);
  static const ink = Color(0xFF17231D);
  static const muted = Color(0xFF68766E);
  static const line = Color(0xFFE2E9E4);
}

const double kPad = 20;

TextStyle ts(double size, [FontWeight w = FontWeight.w500, Color color = C.ink, double? height]) => TextStyle(
      fontFamily: 'Jakarta',
      fontSize: size,
      fontWeight: w,
      fontVariations: [FontVariation('wght', w.value.toDouble())],
      color: color,
      height: height,
      letterSpacing: size >= 22 ? -0.5 : 0,
    );

const w5 = FontWeight.w500;
const w6 = FontWeight.w600;
const w7 = FontWeight.w700;
const w8 = FontWeight.w800;

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Jakarta',
    colorScheme: ColorScheme.fromSeed(seedColor: C.green, primary: C.green, surface: C.bg),
    scaffoldBackgroundColor: C.bg,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink, fontFamily: 'Jakarta'),
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()}),
    appBarTheme: const AppBarTheme(systemOverlayStyle: SystemUiOverlayStyle.dark),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.ink,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: ts(13, w6, Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.bg,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: C.bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.green : const Color(0xFFC9D4CD)),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: ts(14, w5, C.muted),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.green, width: 1.6)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.roseInk)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.roseInk, width: 1.6)),
    ),
  );
}

List<BoxShadow> get softShadow => const [BoxShadow(color: Color(0x1A17231D), blurRadius: 24, offset: Offset(0, 10), spreadRadius: -10)];

// ---------------------------------------------------------------- widgets

class AppCard extends StatefulWidget {
  const AppCard({super.key, required this.child, this.color = C.card, this.padding = const EdgeInsets.all(16), this.radius = 24, this.onTap, this.border, this.shadow = true, this.margin});
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final VoidCallback? onTap;
  final Color? border;
  final bool shadow;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(widget.radius);
    return AnimatedScale(
      // cards dip slightly under the finger
      scale: _down ? .972 : 1,
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOut,
      child: Container(
        margin: widget.margin,
        decoration: BoxDecoration(borderRadius: r, boxShadow: widget.shadow ? softShadow : null),
        child: Material(
          color: widget.color,
          shape: RoundedRectangleBorder(borderRadius: r, side: widget.border == null ? BorderSide.none : BorderSide(color: widget.border!, width: 2)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: widget.onTap == null ? null : (v) => setState(() => _down = v),
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, this.onTap, this.icon, this.trailing, this.color = C.green, this.textColor = Colors.white, this.height = 54});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final IconData? trailing;
  final Color color;
  final Color textColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : .45,
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(18),
          elevation: enabled && color == C.green ? 6 : 0,
          shadowColor: C.green.withValues(alpha: .5),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onTap!();
                  },
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: height),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: label.isEmpty ? 6 : 18, vertical: 8),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
                  if (icon != null) Icon(icon, size: label.isEmpty ? 22 : 19, color: textColor),
                  if (icon != null && label.isNotEmpty) const SizedBox(width: 8),
                  // always one line: a long label shrinks a little instead of wrapping
                  if (label.isNotEmpty) Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, softWrap: false, textAlign: TextAlign.center, style: ts(15, w7, textColor)))),
                  if (trailing != null) ...[const SizedBox(width: 6), Icon(trailing, size: 19, color: textColor)],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SoftButton extends StatelessWidget {
  const SoftButton(this.label, {super.key, this.onTap, this.icon, this.color = C.card, this.textColor = C.ink, this.height = 50});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final Color textColor;
  final double height;
  @override
  Widget build(BuildContext context) => PrimaryButton(label, onTap: onTap, icon: icon, color: color, textColor: textColor, height: height);
}

class IconBox extends StatelessWidget {
  const IconBox(this.icon, {super.key, this.onTap, this.color = C.card, this.iconColor = C.ink, this.size = 44, this.badge = false, this.tooltip});
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;
  final Color iconColor;
  final double size;
  final bool badge;
  final String? tooltip;
  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        label: tooltip,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(size / 3), boxShadow: color == C.card ? softShadow : null),
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(size / 3),
            child: InkWell(
              borderRadius: BorderRadius.circular(size / 3),
              onTap: onTap,
              child: Stack(alignment: Alignment.center, children: [
                Icon(icon, size: size * .48, color: iconColor),
                if (badge) Positioned(top: 10, right: 11, child: Container(width: 9, height: 9, decoration: BoxDecoration(color: C.orange, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)))),
              ]),
            ),
          ),
        ),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.color = C.mint, this.textColor = C.green, this.icon, this.size = 11});
  final String label;
  final Color color;
  final Color textColor;
  final IconData? icon;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: size + 2, color: textColor), const SizedBox(width: 4)],
          Flexible(child: Text(label, style: ts(size, w7, textColor))),
        ]),
      );
}

class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({super.key, required this.options, required this.selected, required this.onTap, required this.label, this.scroll = false});
  final List<T> options;
  final bool Function(T) selected;
  final ValueChanged<T> onTap;
  final String Function(T) label;
  final bool scroll;
  @override
  Widget build(BuildContext context) {
    final chips = [
      for (final o in options)
        Material(
          color: selected(o) ? C.green : C.card,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onTap(o),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10), child: Text(label(o), style: ts(13, w6, selected(o) ? Colors.white : C.muted))),
          ),
        )
    ];
    if (scroll) {
      return SizedBox(
        height: 42,
        child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: kPad), itemCount: chips.length, separatorBuilder: (_, _) => const SizedBox(width: 8), itemBuilder: (_, i) => chips[i]),
      );
    }
    return Wrap(spacing: 8, runSpacing: 8, children: chips);
  }
}

class StepBar extends StatelessWidget {
  const StepBar({super.key, required this.step, required this.total, this.labels});
  final int step;
  final int total;
  final List<String>? labels;
  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < total; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AnimatedContainer(duration: const Duration(milliseconds: 300), height: 5, decoration: BoxDecoration(color: i < step ? C.green : const Color(0xFFDCE5DF), borderRadius: BorderRadius.circular(5))),
              if (labels != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(labels![i], style: ts(11, w6, i < step ? C.green : C.muted))),
            ]),
          ),
        ]
      ]);
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction, this.padding = const EdgeInsets.only(top: 20, bottom: 10)});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(children: [
          Expanded(child: Text(title, style: ts(16, w8))),
          if (action != null) InkWell(onTap: onAction, child: Padding(padding: const EdgeInsets.all(4), child: Text(action!, style: ts(12.5, w7, onAction == null ? C.muted : C.green)))),
        ]),
      );
}

class NoteCard extends StatelessWidget {
  const NoteCard(this.text, {super.key, this.title, this.color = C.sky, this.ink = C.skyInk, this.icon = Icons.info_outline_rounded, this.child});
  final String text;
  final String? title;
  final Color color;
  final Color ink;
  final IconData icon;
  final Widget? child;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 19, color: ink),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (title != null) Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(title!, style: ts(13, w8, C.ink))),
              Text(text, style: ts(12, w5, C.ink, 1.45)),
              if (child != null) child!,
            ]),
          ),
        ]),
      );
}

/// Standard pushed-page scaffold: rounded back button, centred title, optional pinned bottom bar.
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.title, required this.children, this.bottom, this.actions = const [], this.padding = const EdgeInsets.fromLTRB(kPad, 6, kPad, 24), this.fab});
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget> actions;
  final EdgeInsets padding;
  final Widget? fab;
  @override
  Widget build(BuildContext context) => Scaffold(
        floatingActionButton: fab,
        body: SafeArea(
          bottom: bottom == null,
          child: Column(children: [
            Header(title: title, actions: actions),
            Expanded(child: ListView(padding: padding, children: children)),
          ]),
        ),
        bottomNavigationBar: bottom == null ? null : BottomBar(child: bottom!),
      );
}

class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          // keeps the button above the keyboard
          padding: EdgeInsets.fromLTRB(kPad, 8, kPad, 14 + MediaQuery.viewInsetsOf(context).bottom),
          child: child,
        ),
      );
}

class Header extends StatelessWidget {
  const Header({super.key, required this.title, this.actions = const [], this.back = true});
  final String title;
  final List<Widget> actions;
  final bool back;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(kPad, 10, kPad, 10),
        child: Row(children: [
          if (back && Navigator.canPop(context)) ...[IconBox(Icons.chevron_left_rounded, tooltip: 'Back', onTap: () => Navigator.maybePop(context)), const SizedBox(width: 12)],
          Expanded(child: Text(title, style: ts(19, w8), maxLines: 2, overflow: TextOverflow.ellipsis)),
          for (final a in actions) ...[const SizedBox(width: 8), a],
        ]),
      );
}

/// Shows a bundled asset or a photo the admin picked on the phone, with a clear placeholder when there is none.
class Photo extends StatelessWidget {
  const Photo(this.path, {super.key, this.width, this.height, this.radius = 18, this.fit = BoxFit.cover, this.cacheWidth});
  final String path;
  final double? width;
  final double? height;
  final double radius;
  final BoxFit fit;
  final int? cacheWidth;

  static ImageProvider? provider(String path) {
    if (path.isEmpty) return null;
    if (path.startsWith('assets/')) return AssetImage(path);
    final f = File(path);
    return f.existsSync() ? FileImage(f) : null;
  }

  @override
  Widget build(BuildContext context) {
    final p = provider(path);
    final fallback = Container(
      width: width,
      height: height,
      color: C.mint,
      alignment: Alignment.center,
      child: LayoutBuilder(builder: (_, c) {
        final small = c.maxHeight < 90;
        return Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.eco_outlined, color: C.green, size: small ? 22 : 34),
        ]);
      }),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: p == null
          ? fallback
          : Image(image: cacheWidth == null ? p : ResizeImage(p, width: cacheWidth), width: width, height: height, fit: fit, errorBuilder: (_, _, _) => fallback),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key, this.size = 48});
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: LogoPainter());
}

class LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    final cup = Path()
      ..moveTo(13, 31)
      ..lineTo(45, 31)
      ..lineTo(45, 38)
      ..arcToPoint(const Offset(30, 53), radius: const Radius.circular(15))
      ..lineTo(28, 53)
      ..arcToPoint(const Offset(13, 38), radius: const Radius.circular(15))
      ..close();
    canvas.drawPath(cup, Paint()..color = C.green);
    final handle = Path()
      ..moveTo(45, 34)
      ..lineTo(48.5, 34)
      ..arcToPoint(const Offset(48.5, 47), radius: const Radius.circular(6.5))
      ..lineTo(43, 47);
    canvas.drawPath(handle, Paint()
      ..color = C.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round);
    final leaf = Path()
      ..moveTo(29, 27)
      ..cubicTo(22, 24, 19, 16, 23, 8)
      ..cubicTo(31, 10, 35, 18, 31, 26)
      ..close();
    canvas.drawPath(leaf, Paint()..color = C.leafLight);
    final leaf2 = Path()
      ..moveTo(31, 27)
      ..cubicTo(34, 21, 40, 18, 46, 19)
      ..cubicTo(45, 26, 39, 29, 32, 28)
      ..close();
    canvas.drawPath(leaf2, Paint()..color = C.green.withValues(alpha: .6));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, required this.child, this.size = 118, this.stroke = 11});
  final double value;
  final double size;
  final double stroke;
  final Widget child;
  @override
  Widget build(BuildContext context) => ThemeRing(value: value, size: size, stroke: stroke, child: child);
}

void toast(BuildContext context, String msg) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(msg)));

Future<T?> push<T>(BuildContext context, Widget page) => Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

Future<bool> confirm(BuildContext context, String title, String message, {String yes = 'Yes', bool danger = false}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title, style: ts(18, w8)),
        content: Text(message, style: ts(13.5, w5, C.muted, 1.45)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Cancel', style: ts(14, w7, C.muted))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(yes, style: ts(14, w8, danger ? C.roseInk : C.green))),
        ],
      ),
    ) ??
    false;

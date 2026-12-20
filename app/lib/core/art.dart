import 'package:flutter/material.dart' hide Focus;

import 'focus_card.dart';
import 'progress.dart';
import 'theme.dart';

/// The shared decorative pieces: botanical impressions on pastel, leaf-shaped badges and shaped herb photos.

/// A pastel surface with one of the botanical impressions pressed into it.
class ArtBanner extends StatelessWidget {
  const ArtBanner({super.key, required this.child, this.tint = C.mint, this.motif = 0, this.radius = 28, this.padding = const EdgeInsets.all(16), this.gradient, this.margin = EdgeInsets.zero});
  final Widget child;
  final Color tint;
  final int motif;
  final double radius;
  final EdgeInsets padding, margin;
  final Gradient? gradient;
  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        decoration: BoxDecoration(color: gradient == null ? tint : null, gradient: gradient, borderRadius: BorderRadius.circular(radius)),
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(painter: BotanicalPainter(motif, gradient == null ? inkFor(tint) : C.greenDark), child: Padding(padding: padding, child: child)),
      );
}

/// An icon on a white leaf-shaped badge.
class LeafBadge extends StatelessWidget {
  const LeafBadge(this.icon, {super.key, this.size = 46, this.color = Colors.white, this.ink = C.green});
  final IconData icon;
  final double size;
  final Color color, ink;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, borderRadius: leafCorners(size)),
        child: Icon(icon, size: size * .52, color: ink),
      );
}

/// A herb photo in one of the four outlines used by the wellness cards, with a white rim.
class ShapedPhoto extends StatelessWidget {
  const ShapedPhoto(this.image, {super.key, this.index = 0, this.size = 80});
  final String image;
  final int index;
  final double size;

  static BorderRadius shape(int i, double size) {
    final round = Radius.circular(size / 2);
    final soft = Radius.circular(size * .19);
    return switch (i % 4) {
      0 => leafCorners(size),
      1 => BorderRadius.only(topLeft: round, topRight: round, bottomLeft: soft, bottomRight: soft),
      2 => BorderRadius.all(round),
      _ => BorderRadius.only(topRight: round, bottomLeft: round, topLeft: soft, bottomRight: soft),
    };
  }

  @override
  Widget build(BuildContext context) {
    final outline = shape(index, size);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: Colors.white, borderRadius: outline, boxShadow: const [BoxShadow(color: Color(0x2A1F5E43), blurRadius: 12, offset: Offset(0, 6), spreadRadius: -4)]),
      child: ClipRRect(borderRadius: outline, child: Photo(image, width: size, height: size, radius: 0, cacheWidth: (size * 3).round())),
    );
  }
}

/// A pastel menu tile: a big leaf badge over a botanical impression, a title and one line. All one height.
class ArtTile extends StatelessWidget {
  const ArtTile({super.key, required this.motif, required this.tint, required this.icon, required this.title, required this.onTap, this.subtitle = '', this.badge = ''});
  final int motif;
  final Color tint;
  final IconData icon;
  final String title, subtitle, badge;
  final VoidCallback onTap;

  static const height = 132.0;

  @override
  Widget build(BuildContext context) {
    final ink = inkFor(tint);
    return AppCard(
      color: tint,
      radius: 26,
      shadow: false,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: MediaQuery.withNoTextScaling(
            child: CustomPaint(
              painter: BotanicalPainter(motif, ink),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 10, 11),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    LeafBadge(icon, size: 48, ink: ink),
                    const Spacer(),
                    if (badge.isNotEmpty) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(10)), child: Text(badge, style: ts(10.5, w8, Colors.white))),
                  ]),
                  const Spacer(),
                  SizedBox(height: 19, width: double.infinity, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(title, maxLines: 1, style: ts(14.5, w8)))),
                  const SizedBox(height: 1),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, w6, C.muted)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two equal tiles to a row.
class TileGrid extends StatelessWidget {
  const TileGrid(this.tiles, {super.key});
  final List<Widget> tiles;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
        final columns = c.maxWidth > 520 ? 3 : 2;
        final width = (c.maxWidth - (columns - 1) * 10) / columns;
        return Wrap(spacing: 10, runSpacing: 10, children: [for (final t in tiles) SizedBox(width: width, child: t)]);
      });
}

/// One line of a [MenuCard].
class MenuItem {
  const MenuItem(this.icon, this.title, this.onTap, {this.subtitle = '', this.tint = C.mint, this.danger = false});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final Color tint;
  final bool danger;
}

/// A white card holding a short list of choices, each with its own leaf badge.
class MenuCard extends StatelessWidget {
  const MenuCard(this.items, {super.key});
  final List<MenuItem> items;
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: softShadow),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: Column(children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 70, endIndent: 16, color: C.line),
              InkWell(
                onTap: items[i].onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    LeafBadge(items[i].icon, size: 44, color: items[i].danger ? C.rose : items[i].tint, ink: items[i].danger ? C.roseInk : inkFor(items[i].tint)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(items[i].title, style: ts(14.5, w8, items[i].danger ? C.roseInk : C.ink)),
                        if (items[i].subtitle.isNotEmpty) Text(items[i].subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, w5, C.muted)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: C.muted),
                  ]),
                ),
              ),
            ],
          ]),
        ),
      );
}

/// A rounded switch between two or three choices, the same everywhere.
class SegmentSwitch extends StatelessWidget {
  const SegmentSwitch({super.key, required this.labels, required this.selected, required this.onTap});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: softShadow),
        child: Row(children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: i == selected ? C.green : Colors.transparent, borderRadius: BorderRadius.circular(16)),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Text(labels[i], maxLines: 1, style: ts(13.5, w8, i == selected ? Colors.white : C.muted))),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// A herb group: a shaped photo over a botanical impression, with its name underneath.
class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.image, required this.label, required this.index, required this.onTap, this.selected = false});
  final String image, label;
  final int index;
  final bool selected;
  final VoidCallback onTap;

  static const width = 104.0;
  static const height = 132.0;
  static const tints = [C.mint, C.peach, C.butter, C.lavender, C.sky, C.rose];

  @override
  Widget build(BuildContext context) {
    final tint = tints[index % tints.length];
    return SizedBox(
      width: width,
      height: height,
      child: AppCard(
        color: tint,
        radius: 26,
        shadow: false,
        padding: EdgeInsets.zero,
        border: selected ? C.green : Colors.transparent,
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: CustomPaint(
            painter: BotanicalPainter(index, inkFor(tint)),
            child: MediaQuery.withNoTextScaling(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                ShapedPhoto(image, index: index, size: 76),
                const SizedBox(height: 9),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: SizedBox(height: 17, child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: ts(12.5, w8))))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// The herb groups shown on Home and in the library, each with a herb that stands for it.
const kHerbGroups = [
  ('greens', 'Greens', 'moringa'),
  ('flowers', 'Flowers', 'hibiscus'),
  ('roots', 'Roots', 'turmeric'),
  ('seeds', 'Spices', 'cardamom'),
  ('fruits', 'Fruits', 'amla'),
  ('culinary', 'Kitchen', 'curryleaf'),
  ('digestive', 'Digestion', 'cumin'),
  ('immunity', 'Immunity', 'tulsi'),
  ('respiratory', 'Breathing', 'ginger'),
  ('skin', 'Skin & hair', 'rose'),
];


import 'package:flutter/material.dart';

import '../models/models.dart';
import 'progress.dart';
import 'theme.dart';

/// The one look for a cup time everywhere: its meal colour, a soft leaf in the corner,
/// the Kashayam photo in a white ring and, below, an optional white panel.
class MealCard extends StatelessWidget {
  const MealCard({super.key, required this.meal, required this.image, required this.title, this.overline = '', this.detail = '', this.trailing, this.child, this.margin = const EdgeInsets.only(bottom: 10)});
  final MealTime meal;
  final String image, overline, title, detail;
  final Widget? trailing, child;
  final EdgeInsets margin;
  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        decoration: BoxDecoration(color: meal.tint, borderRadius: BorderRadius.circular(26)),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          Positioned(right: -20, top: -22, child: Icon(Icons.eco_rounded, size: 96, color: Colors.white.withValues(alpha: .45))),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                height: 68,
                child: Row(children: [
                  MealMedallion(meal: meal, image: image),
                  const SizedBox(width: 11),
                  Expanded(
                    child: MediaQuery.withNoTextScaling(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (overline.isNotEmpty) Text(overline, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w8, meal.ink)),
                        const SizedBox(height: 1),
                        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15.5, w8)),
                        if (detail.isNotEmpty) Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, w6, C.muted)),
                      ]),
                    ),
                  ),
                  if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                ]),
              ),
              if (child != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .88), borderRadius: BorderRadius.circular(18)),
                  child: child,
                ),
              ],
            ]),
          ),
        ]),
      );
}

/// A round Kashayam photo with the meal's sign on a little leaf badge.
class MealMedallion extends StatelessWidget {
  const MealMedallion({super.key, required this.meal, required this.image, this.size = 64});
  final MealTime meal;
  final String image;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size + 4,
        height: size + 4,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x1F000000), blurRadius: 8, offset: Offset(0, 3))]),
            child: Photo(image, width: size - 6, height: size - 6, radius: size, cacheWidth: 200),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(color: meal.ink, borderRadius: leafCorners(27), border: Border.all(color: Colors.white, width: 2)),
              child: Icon(meal.icon, size: 14, color: Colors.white),
            ),
          ),
        ]),
      );
}

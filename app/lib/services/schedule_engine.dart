import 'dart:math';

import '../models/models.dart';

/// Why a Kashayam cannot go into a week.
enum RepeatKind { sameWeek, limit, nextWeek }

class RepeatBlock {
  const RepeatBlock(this.kind, this.weeks);
  final RepeatKind kind;
  final List<int> weeks; // week numbers (from 1) already using it
}

class PlanResult {
  PlanResult(this.weeks, {this.blocked, this.medical = const [], this.eligible = 0});
  final List<WeekPlan> weeks;
  final String? blocked; // reason why no routine may be made
  final List<String> medical; // chosen concerns that call for a doctor's advice
  final int eligible;
  bool get hasRepeats => weeks.any((w) => w.repeats);
}

/// Builds the week-by-week routine.
///
/// Rules:
///  1. Every Kashayam is a before-food or after-food cup and only fills a cup of the same kind.
///  Repeat limit ([repeatBlock]): one cup per week for a Kashayam, never two weeks in a row, at most 2 weeks in a
///  month (so 4 in 60 days and 6 in 90), and only once in a 15-day box.
///  2. A herb used in a week is not used again for the next [gapWeeks]-1 weeks, and two cups on the same day never share one.
///  3. Safety answers remove Kashayam first. Choosing a health concern also removes anything cautioned for it.
///  4. Preference: matches the chosen concern, then recommended for that meal timing, then locally available.
///  5. If there is not enough variety to obey rule 2, the week is flagged.
/// With the customer's own choices ([buildOwn]) nothing is added for them: week N gets their Nth choice.
class ScheduleEngine {
  static const monthWeeks = 5; // a 30-day month touches five week slots
  static const perMonth = 2;

  /// How many weeks of a whole box one Kashayam may fill: 15 days 1, 30 days 2, 60 days 4, 90 days 6.
  static int planLimit(int weekCount) => weekCount <= 3 ? 1 : max(perMonth, (weekCount * 7 / 30).round() * perMonth);

  /// Checks putting [id] into [week] of [cup]. [lists] holds each cup's choice for every week;
  /// whatever is in that one place now is ignored. Null means it is fine.
  static RepeatBlock? repeatBlock(List<List<String?>> lists, int cup, int week, String id, int weekCount) {
    final used = <int>{
      for (var c = 0; c < lists.length; c++)
        for (var w = 0; w < lists[c].length && w < weekCount; w++)
          if (lists[c][w] == id && !(c == cup && w == week)) w
    };
    if (used.isEmpty) return null;
    final shown = (used.toList()..sort()).map((w) => w + 1).toList();
    if (used.contains(week)) return RepeatBlock(RepeatKind.sameWeek, [week + 1]);
    var tooOften = used.length >= planLimit(weekCount);
    // no stretch of five weeks may hold it more than twice
    for (var start = week - monthWeeks + 1; start <= week && !tooOften; start++) {
      tooOften = used.where((w) => w >= start && w < start + monthWeeks).length >= perMonth;
    }
    if (tooOften) return RepeatBlock(RepeatKind.limit, shown);
    if (used.contains(week - 1) || used.contains(week + 1)) return RepeatBlock(RepeatKind.nextWeek, [for (final w in shown) if ((w - 1 - week).abs() == 1) w]);
    return null;
  }

  /// Choosing one of these concerns also applies the matching safety filter.
  static const impliedCautions = {'bpchol': 'bp', 'sugar': 'diabetes', 'heart': 'organ', 'kidney': 'organ', 'liver': 'organ'};

  static Set<String> cautionsFor(Set<String> conditions, Iterable<String> focus) => {...conditions, for (final f in focus) if (impliedCautions[f] != null) impliedCautions[f]!};

  /// Blends that may be offered at all.
  static List<Blend> safeBlends(List<Blend> blends, Set<String> conditions, Set<String> excludedHerbs, [Iterable<String> focus = const []]) {
    if (conditions.intersection(kBlockingConditions).isNotEmpty) return const [];
    final cautions = cautionsFor(conditions, focus);
    return blends.where((b) => b.active && b.available && b.herbIds.isNotEmpty && !b.herbIds.any(excludedHerbs.contains) && !b.cautions.any(cautions.contains)).toList();
  }

  static String? _blockReason(Set<String> conditions) {
    final block = conditions.intersection(kBlockingConditions);
    return block.isEmpty ? null : block.map((c) => kConditions[c]!).join(', ');
  }

  static List<String> _medical(Iterable<String> focus) => focus.where((f) => focusById(f).medical).toList();

  static PlanResult build({
    required List<Blend> blends,
    required List<CupSlot> slots,
    required int days,
    required List<String> focus,
    required Set<String> conditions,
    required Set<String> excludedHerbs,
    int gapWeeks = 4,
    int seed = 1,
  }) {
    final blocked = _blockReason(conditions);
    if (blocked != null) return PlanResult(const [], blocked: blocked);

    final safe = safeBlends(blends, conditions, excludedHerbs, focus);
    final wanted = focus.where((f) => f != 'general').toSet();
    final random = Random(seed);
    final weekCount = (days / 7).ceil();
    final weeks = <WeekPlan>[];
    final history = <Set<String>>[]; // herbs used per week
    final lastUsed = <String, int>{}; // blend id -> last week index
    final focusUse = <String, int>{};

    final lists = [for (var c = 0; c < slots.length; c++) List<String?>.filled(weekCount, null)];

    for (var w = 0; w < weekCount; w++) {
      final recent = <String>{for (var k = max(0, w - gapWeeks + 1); k < w; k++) ...history[k]};
      final thisWeek = <String>{};
      final ids = <String?>[];
      var repeated = false;

      for (var c = 0; c < slots.length; c++) {
        final slot = slots[c];
        final fits = safe.where((b) => b.fits(slot.meal) && !b.herbIds.any(thisWeek.contains)).toList();
        final allowed = fits.where((b) => repeatBlock(lists, c, w, b.id, weekCount) == null).toList();
        var pool = allowed.where((b) => !b.herbIds.any(recent.contains)).toList();
        if (pool.isEmpty && fits.isNotEmpty) {
          // Not enough variety: first keep the repeat limit, then at least avoid two weeks in a row.
          repeated = true;
          var spare = allowed;
          if (spare.isEmpty) spare = fits.where((b) => w == 0 || !lists.any((l) => l[w - 1] == b.id)).toList();
          if (spare.isEmpty) spare = fits;
          final oldest = spare.map((b) => lastUsed[b.id] ?? -99).reduce(min);
          pool = spare.where((b) => (lastUsed[b.id] ?? -99) == oldest).toList();
        }
        if (pool.isEmpty) {
          ids.add(null);
          repeated = true;
          continue;
        }

        double score(Blend b) {
          var s = 0.0;
          final hits = b.focus.where(wanted.contains).toList();
          if (hits.isNotEmpty) s += 10000 - hits.map((h) => focusUse[h] ?? 0).reduce(min) * 10; // share cups between concerns
          if (b.home == slot.meal) s += 3000; // recommended for this timing
          if ((lastUsed[b.id] ?? -99) < 0) s += 600; // something new first
          if (b.stock > 0) s += 500;
          if (b.local) s += 150;
          s += random.nextDouble() * 400;
          return s;
        }

        final scored = {for (final b in pool) b.id: score(b)};
        pool.sort((a, b) => scored[b.id]!.compareTo(scored[a.id]!));
        final chosen = pool.first;
        ids.add(chosen.id);
        lists[c][w] = chosen.id;
        thisWeek.addAll(chosen.herbIds);
        lastUsed[chosen.id] = w;
        for (final f in chosen.focus) {
          if (wanted.contains(f)) focusUse[f] = (focusUse[f] ?? 0) + 1;
        }
      }
      history.add(thisWeek);
      weeks.add(WeekPlan(ids, repeats: repeated));
    }
    return PlanResult(weeks, medical: _medical(focus), eligible: safe.length);
  }

  /// The customer's own box: exactly what they chose, one choice per week for each cup. Empty weeks stay empty.
  static PlanResult buildOwn({
    required List<Blend> blends,
    required List<CupSlot> slots,
    required int days,
    required List<String> focus,
    required Set<String> conditions,
    required Set<String> excludedHerbs,
    required Map<int, List<String>> picks,
    int gapWeeks = 4,
  }) {
    final blocked = _blockReason(conditions);
    if (blocked != null) return PlanResult(const [], blocked: blocked);
    final safe = safeBlends(blends, conditions, excludedHerbs, focus);
    final byId = {for (final b in safe) b.id: b};
    // a position in the list is a week; an empty or no longer suitable choice leaves that week empty
    final lists = [
      for (final s in slots) [for (final id in picks[s.meal.index] ?? const <String>[]) (byId[id]?.fits(s.meal) ?? false) ? id : null]
    ];
    final weekCount = (days / 7).ceil();
    final weeks = <WeekPlan>[];
    final table = [for (final l in lists) [for (var w = 0; w < weekCount; w++) w < l.length ? l[w] : null]];
    for (var w = 0; w < weekCount; w++) {
      final ids = [for (final l in table) l[w]];
      final herbs = [for (final id in ids) if (id != null) ...byId[id]!.herbIds];
      var broken = herbs.length != herbs.toSet().length;
      for (var c = 0; c < ids.length && !broken; c++) {
        broken = ids[c] != null && repeatBlock(table, c, w, ids[c]!, weekCount) != null;
      }
      weeks.add(WeekPlan(ids, repeats: broken));
    }
    return PlanResult(weeks, medical: _medical(focus), eligible: safe.length);
  }

  /// Sachets needed per blend for a box.
  static Map<String, int> boxContents(List<WeekPlan> weeks, int days) {
    final out = <String, int>{};
    for (var d = 0; d < days; d++) {
      final w = d ~/ 7;
      if (w >= weeks.length) break;
      for (final id in weeks[w].blendIds) {
        if (id != null) out[id] = (out[id] ?? 0) + 1;
      }
    }
    return out;
  }
}

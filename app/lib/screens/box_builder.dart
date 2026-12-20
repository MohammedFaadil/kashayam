import 'package:flutter/material.dart';

import '../core/progress.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/schedule_engine.dart';
import '../services/speech.dart';
import 'herbs.dart';
import 'onboarding.dart';
import 'sachet_reveal.dart';
import 'sachets.dart';
import 'shop.dart';

const kDoctorNote = 'Kashayam is a food drink, not a treatment. Keep taking your prescribed medicines and check with your doctor before starting.';

/// Step 2 of ordering: take our recommended box, or fill it yourself, one Kashayam per cup per week.
class BoxPreviewScreen extends StatefulWidget {
  const BoxPreviewScreen({super.key, required this.planId});
  final String planId;
  @override
  State<BoxPreviewScreen> createState() => _BoxPreviewState();
}

class _BoxPreviewState extends State<BoxPreviewScreen> {
  int _cup = 0;
  int _week = 0;
  bool _more = false;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final plan = s.plans.firstWhere((p) => p.id == widget.planId);
    if (!s.safetyReviewed) {
      return AppPage(
        title: 'One quick safety check',
        bottom: PrimaryButton('Answer safety questions', icon: Icons.health_and_safety_outlined, onTap: () => push(context, const FocusScreen(setup: false))),
        children: const [
          NoteCard('Before we put herbs in your box, please tell us if anything such as pregnancy, medicines or a health condition applies to you. It takes under a minute.', title: 'Needed before your first box', color: C.rose, ink: C.roseInk, icon: Icons.health_and_safety_outlined),
        ],
      );
    }
    final result = s.preview(plan.days);
    if (result.blocked != null || result.eligible == 0) {
      return AppPage(
        title: 'Your box',
        bottom: SoftButton('Update my safety answers', onTap: () => push(context, const FocusScreen(setup: false))),
        children: [
          NoteCard(
            result.blocked != null
                ? 'Because you selected “${result.blocked}”, we don’t build a herbal routine. Please speak to a qualified healthcare professional. You can still explore the herb library.'
                : 'No Kashayam suits your safety answers. Please speak to a qualified healthcare professional.',
            title: 'A professional should plan this with you',
            color: C.rose,
            ink: C.roseInk,
            icon: Icons.medical_services_outlined,
          ),
        ],
      );
    }

    if (_cup >= s.slots.length) _cup = 0;
    if (_week >= result.weeks.length) _week = 0;
    final weekDays = (plan.days - _week * 7).clamp(0, 7);
    final inBox = <SachetData>[
      for (var c = 0; c < s.slots.length; c++)
        if (s.blend(result.weeks[_week].blendIds[c]) case final b?) sachetFor(s, b, s.slots[c].meal, count: weekDays, onTap: () => showSachetReveal(context, b.id, s.slots[c].meal)),
    ];
    final contents = ScheduleEngine.boxContents(result.weeks, plan.days);
    final total = contents.values.fold(0, (a, b) => a + b);
    final needed = plan.sachets(s.slots.length);
    final complete = total == needed;
    final problem = s.customBox && complete ? s.repeatProblem(result.weeks.length) : null;

    return AppPage(
      title: 'Build your box',
      bottom: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('$total of $needed sachets · ${plan.days} days', textAlign: TextAlign.center, style: ts(12, w8, complete ? C.green : C.roseInk)),
        const SizedBox(height: 7),
        SegmentBar([
          for (var w = 0; w < result.weeks.length; w++) s.slots.isEmpty ? 0 : result.weeks[w].blendIds.whereType<String>().length / s.slots.length,
        ]),
        const SizedBox(height: 9),
        if (problem != null)
          PrimaryButton('Change a repeated week', icon: Icons.swap_horiz_rounded, onTap: () {
            setState(() {
              _cup = problem.$1;
              _week = problem.$2;
            });
            toast(context, 'Cup ${problem.$1 + 1}, Week ${problem.$2 + 1} repeats too often. Pick a different Kashayam.');
          })
        else
          PrimaryButton(complete ? 'Continue to address' : 'Add ${needed - total} more sachets', trailing: complete ? Icons.chevron_right_rounded : null, onTap: complete ? () => push(context, AddressScreen(planId: widget.planId)) : null),
      ]),
      children: [
        const StepBar(step: 2, total: 4, labels: ['Plan', 'Box', 'Address', 'Payment']),
        const SizedBox(height: 14),
        Row(children: [
          _Mode(title: 'Recommended', detail: 'We pick for you', icon: Icons.auto_awesome_rounded, selected: !s.customBox, onTap: () => s.setCustomBox(false)),
          const SizedBox(width: 10),
          _Mode(title: 'Choose my own', detail: 'Add and remove', icon: Icons.tune_rounded, selected: s.customBox, onTap: () => s.setCustomBox(true)),
        ]),
        const SizedBox(height: 14),
        // the box itself: updates live as the customer changes weeks or their own choices
        Container(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
          decoration: BoxDecoration(gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [C.mint, Color(0xFFEFF7F1)]), borderRadius: BorderRadius.circular(28)),
          child: Column(children: [
            Text(s.customBox ? 'Your box' : 'Peek inside your box', style: ts(16, w8)),
            Text(inBox.isEmpty ? 'Add Kashayam below to fill this week' : 'Tap a sachet to tear it open', style: ts(11.5, w5, C.muted)),
            KashayamBox(sachets: inBox, title: 'Week ${_week + 1} of ${result.weeks.length}', subtitle: '${inBox.length * weekDays} powder sachets'),
            const SizedBox(height: 8),
            _WeekPicker(weeks: result.weeks, cups: s.slots.length, selected: _week, onTap: (w) => setState(() => _week = w)),
          ]),
        ),
        if (result.medical.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: NoteCard(kDoctorNote, title: 'You chose ${result.medical.map((f) => focusById(f).title).join(', ')}', color: C.rose, ink: C.roseInk, icon: Icons.medical_services_outlined),
          ),
        if (s.customBox) ..._own(context, s, plan, result) else ..._recommended(context, s, plan, result, contents),
      ],
    );
  }

  List<Widget> _recommended(BuildContext context, AppState s, PlanOption plan, PlanResult result, Map<String, int> contents) => [
        if (result.weeks.any((w) => w.blendIds.contains(null)))
          const Padding(padding: EdgeInsets.only(top: 12), child: NoteCard('Nothing suits one of your cup timings with your answers. Change that cup to before or after food.', color: C.rose, ink: C.roseInk, icon: Icons.error_outline_rounded)),
        if (result.hasRepeats)
          Padding(padding: const EdgeInsets.only(top: 12), child: NoteCard('Some herbs return sooner than ${s.gapWeeks} weeks, because fewer Kashayam suit your answers.', title: 'Less variety', color: C.butter, ink: C.butterInk, icon: Icons.autorenew_rounded)),
        const SizedBox(height: 12),
        SoftButton('Edit this box myself', icon: Icons.edit_rounded, color: C.mint, textColor: C.green, onTap: () => s.startFromRecommended(plan.days)),
        const SectionTitle('Your box, week by week'),
        for (var w = 0; w < result.weeks.length; w++) WeekCard(index: w, week: result.weeks[w], slots: s.slots, days: (plan.days - w * 7).clamp(0, 7)),
        const SectionTitle('All sachets in your plan'),
        _shelf(context, s, result, contents),
      ];

  Widget _shelf(BuildContext context, AppState s, PlanResult result, Map<String, int> contents) => SachetShelf([
        for (final e in contents.entries)
          if (s.blend(e.key) case final blend?)
            () {
              final w = result.weeks.firstWhere((w) => w.blendIds.contains(e.key));
              final meal = s.slots[w.blendIds.indexOf(e.key)].meal;
              return sachetFor(s, blend, meal, count: e.value, onTap: () => showSachetReveal(context, e.key, meal));
            }(),
      ]);

  /// The first empty week of a cup at or after [from], wrapping round; null when all are filled.
  int? _emptyWeek(AppState s, MealTime m, int weeks, [int from = 0]) {
    final list = s.weekPicks(m, weeks);
    for (var k = 0; k < weeks; k++) {
      final w = (from + k) % weeks;
      if (list[w] == null) return w;
    }
    return null;
  }

  List<Widget> _own(BuildContext context, AppState s, PlanOption plan, PlanResult result) {
    final weeks = result.weeks.length;
    final slot = s.slots[_cup];
    final picked = s.weekPicks(slot.meal, weeks);
    final week = _week;
    final suggested = s.recommendedFor(slot.meal);
    final others = s.optionsFor(slot.meal).where((b) => !suggested.any((x) => x.id == b.id)).toList();
    final q = _query.trim().toLowerCase();
    final matches = q.isEmpty
        ? const <Blend>[]
        : s.optionsFor(slot.meal).where((b) => b.name.toLowerCase().contains(q) || s.blendName(b).toLowerCase().contains(q) || b.herbIds.any((i) => s.herb(i)?.matches(q) ?? false)).toList();
    final anyEmpty = s.slots.any((c) => s.chosen(c.meal, weeks).length < weeks);

    // + always fills the week being chosen, then moves on to the next empty one
    void add(Blend b) {
      final issue = s.pickIssue(slot.meal, b.id, week, weeks);
      if (issue != null) {
        toast(context, '$issue. Choose another for Week ${week + 1}.');
        return;
      }
      final replaced = picked[week] != null;
      s.addPick(slot.meal, b.id, weeks, week: week);
      final next = replaced ? null : _emptyWeek(s, slot.meal, weeks, week + 1);
      if (next != null) setState(() => _week = next);
      toast(context, replaced ? 'Week ${week + 1} changed to ${s.blendName(b)}' : '${s.blendName(b)} added to Week ${week + 1}${next != null ? '. Now choose Week ${next + 1}' : ''}');
    }

    Widget row(Blend b) => BlendPickRow(
          blend: b,
          meal: slot.meal,
          inWeeks: s.weeksWith(slot.meal, b.id, weeks),
          week: week,
          weeks: weeks,
          blocked: s.weekPicks(slot.meal, weeks)[week] == b.id ? null : s.pickIssue(slot.meal, b.id, week, weeks),
          onAdd: () => add(b),
          onRemove: () => s.removePickAt(slot.meal, week),
        );

    return [
      const SizedBox(height: 14),
      NoteCard(
        weeks <= 3
            ? 'In a 15-day box each Kashayam can be chosen once, so every week and every cup is different.'
            : 'The same Kashayam can fill 2 weeks in a month, on alternate weeks, never back to back, and only one cup in a week.',
        title: 'Choose a cup and a week, then tap +',
        color: C.mint,
        ink: C.green,
        icon: Icons.event_repeat_rounded,
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(flex: 6, child: SoftButton('Fill empty weeks', icon: Icons.auto_awesome_rounded, color: C.mint, textColor: C.green, height: 46, onTap: anyEmpty ? () => s.fillRemaining(weeks) : null)),
        const SizedBox(width: 8),
        Expanded(flex: 5, child: SoftButton('Health focus', icon: Icons.favorite_border_rounded, height: 46, onTap: () => push(context, const FocusScreen(setup: false)))),
      ]),
      const SectionTitle('1. Choose a cup'),
      for (var i = 0; i < s.slots.length; i++)
        () {
          final c = s.slots[i];
          final n = s.chosen(c.meal, weeks).length;
          return AppCard(
            margin: const EdgeInsets.only(bottom: 8),
            radius: 18,
            shadow: false,
            color: c.meal.tint,
            border: i == _cup ? C.green : Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            onTap: () => setState(() {
              _cup = i;
              _week = _emptyWeek(s, c.meal, weeks) ?? _week;
              _more = false;
              _query = '';
            }),
            child: Row(children: [
              Icon(c.meal.icon, size: 20, color: c.meal.ink),
              const SizedBox(width: 10),
              Expanded(child: Text('Cup ${i + 1} · ${s.t(c.meal.key)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(13.5, w8))),
              const SizedBox(width: 6),
              Pill('$n of $weeks weeks', color: Colors.white, textColor: n == weeks ? C.green : C.muted, icon: n == weeks ? Icons.check_circle_rounded : null),
            ]),
          );
        }(),

      SectionTitle('2. Choose a week', action: picked.every((id) => id == null) ? null : 'Clear', onAction: () {
        s.clearCup(slot.meal);
        setState(() => _week = 0);
      }),
      for (var w = 0; w < weeks; w++)
        () {
          final b = s.blend(picked[w]);
          final n = (plan.days - w * 7).clamp(0, 7);
          final active = w == week;
          return Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Material(
              color: active ? C.mint : (b == null ? Colors.transparent : Colors.white),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: active ? C.green : (b == null ? const Color(0xFFC5D6CB) : Colors.transparent), width: active ? 2 : 1.4)),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => setState(() => _week = w),
                child: SizedBox(
                  height: 60,
                  child: Row(children: [
                    const SizedBox(width: 9),
                    if (b != null)
                      Photo(s.blendImage(b), width: 42, height: 42, radius: 13, cacheWidth: 130)
                    else
                      Container(width: 42, height: 42, decoration: BoxDecoration(color: active ? Colors.white : C.mint, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.add_rounded, color: C.green)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MediaQuery.withNoTextScaling(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('WEEK ${w + 1} · $n sachets${active ? ' · CHOOSING' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(10, w8, active ? C.green : C.muted)),
                          Text(b == null ? (active ? 'Tap + below to fill' : 'Empty') : s.blendName(b), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(13, w8, b == null ? C.muted : C.ink)),
                        ]),
                      ),
                    ),
                    if (b != null) IconButton(tooltip: 'Remove from week ${w + 1}', icon: const Icon(Icons.close_rounded, size: 19, color: C.roseInk), onPressed: () {
                      s.removePickAt(slot.meal, w);
                      setState(() => _week = w);
                    }),
                    const SizedBox(width: 4),
                  ]),
                ),
              ),
            ),
          );
        }(),
      if (result.hasRepeats && picked.whereType<String>().length > 1)
        Padding(padding: const EdgeInsets.only(top: 6), child: const NoteCard('A week in your box repeats a herb across cups, or repeats more than usual. Swap it for more variety if you can.', color: C.butter, ink: C.butterInk, icon: Icons.autorenew_rounded)),

      SectionTitle('3. Add to Week ${week + 1}'),
      TextField(
        key: ValueKey('search${slot.meal.index}'),
        onChanged: (v) => setState(() => _query = v),
        decoration: InputDecoration(hintText: 'Search ${slot.meal.isBefore ? 'before-food' : 'after-food'} Kashayam', prefixIcon: const Icon(Icons.search_rounded)),
      ),
      if (q.isNotEmpty) ...[
        const SizedBox(height: 10),
        if (matches.isEmpty) Text('No match for “$_query”.', style: ts(13, w6, C.muted)),
        for (final b in matches) row(b),
      ] else ...[
        SectionTitle('Recommended ${s.t(slot.meal.key).toLowerCase()}'),
        if (suggested.isEmpty) const NoteCard('Nothing suits this timing with your safety answers.', color: C.rose, ink: C.roseInk),
        for (final b in suggested) row(b),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 4),
          SoftButton(_more ? 'Hide other choices' : 'More choices (${others.length})', icon: _more ? Icons.expand_less_rounded : Icons.expand_more_rounded, onTap: () => setState(() => _more = !_more)),
          if (_more) ...[const SizedBox(height: 10), for (final b in others) row(b)],
        ],
      ],
      if (result.weeks.any((w) => w.blendIds.any((id) => id != null))) ...[
        const SectionTitle('Sachets you chose'),
        _shelf(context, s, result, ScheduleEngine.boxContents(result.weeks, plan.days)),
      ],
    ];
  }
}

/// Every week of the plan, all visible. The dots show how many of its cups are filled.
class _WeekPicker extends StatelessWidget {
  const _WeekPicker({required this.weeks, required this.cups, required this.selected, required this.onTap});
  final List<WeekPlan> weeks;
  final int cups, selected;
  final ValueChanged<int> onTap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, box) {
        // up to five in a row; longer plans continue on the next row
        final columns = weeks.length < 5 ? weeks.length : 5;
        final width = ((box.maxWidth - (columns - 1) * 6) / columns).floorToDouble();
        return Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [
          for (var w = 0; w < weeks.length; w++)
            () {
              final on = w == selected;
              final filled = weeks[w].blendIds.whereType<String>().length;
              return Semantics(
                button: true,
                selected: on,
                label: 'Week ${w + 1}, $filled of $cups cups chosen',
                excludeSemantics: true,
                child: Material(
                  color: on ? C.green : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onTap(w),
                    child: SizedBox(
                      width: width,
                      height: 48,
                      child: MediaQuery.withNoTextScaling(
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          FittedBox(fit: BoxFit.scaleDown, child: Text('Week ${w + 1}', style: ts(11.5, w8, on ? Colors.white : C.ink))),
                          const SizedBox(height: 5),
                          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            for (var c = 0; c < cups; c++)
                              Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 1.5), decoration: BoxDecoration(shape: BoxShape.circle, color: c < filled ? (on ? Colors.white : C.green) : (on ? Colors.white30 : kTrack))),
                          ]),
                        ]),
                      ),
                    ),
                  ),
                ),
              );
            }(),
        ]);
      });
}

class _Mode extends StatelessWidget {
  const _Mode({required this.title, required this.detail, required this.icon, required this.selected, required this.onTap});
  final String title, detail;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Expanded(
        child: AppCard(
          radius: 20,
          padding: const EdgeInsets.all(12),
          color: selected ? C.mint : C.card,
          border: selected ? C.green : Colors.transparent,
          onTap: onTap,
          child: Column(children: [
            Icon(icon, color: C.green),
            const SizedBox(height: 4),
            Text(title, textAlign: TextAlign.center, style: ts(14, w8)),
            Text(detail, textAlign: TextAlign.center, style: ts(11.5, w5, C.muted)),
          ]),
        ),
      );
}

/// "Week 2" or "Weeks 1, 3".
String weekList(List<int> weeks) => '${weeks.length == 1 ? 'Week' : 'Weeks'} ${weeks.join(', ')}';

class BlendPickRow extends StatelessWidget {
  const BlendPickRow({super.key, required this.blend, required this.meal, required this.inWeeks, required this.week, required this.weeks, required this.onAdd, required this.onRemove, this.blocked});
  final String? blocked; // why it cannot go into the week being chosen
  final Blend blend;
  final MealTime meal;
  final List<int> inWeeks; // week numbers, starting at 1
  final int week, weeks; // the week being chosen (0-based) and how many the plan has
  final VoidCallback onAdd, onRemove;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final reason = s.recommendReason(blend);
    final uses = s.chosenFor(blend);
    final added = inWeeks.isNotEmpty;
    final here = inWeeks.contains(week + 1);
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      radius: 22,
      padding: const EdgeInsets.all(10),
      border: here ? C.green : null,
      onTap: () => showBlendSheet(context, blend.id, meal, weeks: weeks, week: week),
      child: SizedBox(height: 96, child: Row(children: [
        Photo(s.blendImage(blend), width: 78, height: 96, radius: 18, cacheWidth: 260),
        const SizedBox(width: 12),
        Expanded(
          child: MediaQuery.withNoTextScaling(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.blendName(blend), maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(13.5, w8, C.ink, 1.15)),
              const SizedBox(height: 2),
              Text(s.timingText(blend, meal), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, w7, meal.ink)),
              // one line either way: why it is suggested, or what people choose it for
              Text(reason ?? (uses.isEmpty ? 'A gentle daily cup' : uses), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11, reason == null ? w5 : w8, reason == null ? C.muted : C.butterInk)),
              const SizedBox(height: 4),
              if (blocked != null)
                Row(children: [
                  const Icon(Icons.event_busy_rounded, size: 13, color: C.roseInk),
                  const SizedBox(width: 4),
                  Expanded(child: Text(blocked!, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(10.5, w8, C.roseInk))),
                ])
              else if (added)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(8)),
                  child: Text('In ${weekList(inWeeks)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(10.5, w8, C.green)),
                )
              else
                Text('Tap to read more', maxLines: 1, style: ts(10.5, w8, C.green)),
            ]),
          ),
        ),
        const SizedBox(width: 6),
        blocked != null
            ? IconBox(Icons.block_rounded, size: 40, color: C.bg, iconColor: C.muted, tooltip: 'Not for week ${week + 1}', onTap: onAdd)
            : here
            ? IconBox(Icons.check_rounded, size: 40, color: C.green, iconColor: Colors.white, tooltip: 'Remove from week ${week + 1}', onTap: onRemove)
            : IconBox(Icons.add_rounded, size: 40, color: C.mint, iconColor: C.green, tooltip: 'Add to week ${week + 1}', onTap: onAdd),
      ])),
    );
  }
}

/// What a Kashayam is, when to take it, why people choose it and what to watch out for.
void showBlendSheet(BuildContext context, String blendId, MealTime meal, {required int weeks, required int week}) {
  final host = context;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (sheet) {
      final s = AppScope.of(sheet);
      final b = s.blend(blendId);
      if (b == null) return const SizedBox(height: 80);
      final here = s.weekPicks(meal, weeks)[week] == b.id;
      final issue = here ? null : s.pickIssue(meal, b.id, week, weeks);
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .82),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Flexible(
              child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 8), children: [
                Photo(s.blendImage(b), height: 170, width: double.infinity, radius: 24, cacheWidth: 900),
                const SizedBox(height: 12),
                Row(children: [Expanded(child: Text(s.blendName(b), style: ts(21, w8))), SpeakButton(s.blendName(b), s.lang, size: 44)]),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: meal.tint, borderRadius: BorderRadius.circular(18)),
                  child: Row(children: [Icon(Icons.schedule_rounded, color: meal.ink), const SizedBox(width: 10), Expanded(child: Text(s.timingText(b, meal), style: ts(12.5, w7, C.ink, 1.45)))]),
                ),
                ...BlendUses.build(sheet, s, b),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(kPad, 6, kPad, 14),
              child: PrimaryButton(
                here ? 'Remove from Week ${week + 1}' : (issue ?? 'Add to Week ${week + 1}'),
                icon: here ? Icons.remove_rounded : (issue == null ? Icons.add_rounded : Icons.event_busy_rounded),
                color: here ? C.ink : C.green,
                onTap: issue != null ? null : () {
                  if (here) {
                    s.removePickAt(meal, week);
                  } else {
                    s.addPick(meal, b.id, weeks, week: week);
                  }
                  Navigator.pop(sheet);
                  if (host.mounted) toast(host, here ? 'Removed from Week ${week + 1}' : 'Added to Week ${week + 1}');
                },
              ),
            ),
          ]),
        ),
      );
    },
  );
}

/// Shared "why people choose it" block.
class BlendUses {
  static List<Widget> build(BuildContext context, AppState s, Blend b) {
    final herbs = b.herbIds.map(s.herb).whereType<Herb>().toList();
    final uses = s.chosenFor(b);
    final cautions = herbs.expand((h) => h.safety).toList();
    return [
      if (uses.isNotEmpty) ...[
        const SectionTitle('Often chosen for', padding: EdgeInsets.only(top: 16, bottom: 8)),
        Wrap(spacing: 6, runSpacing: 6, children: [for (final u in uses.split(', ')) Pill(u, size: 12)]),
      ],
      const SectionTitle('What it is used for', padding: EdgeInsets.only(top: 16, bottom: 8)),
      for (final h in herbs)
        AppCard(
          margin: const EdgeInsets.only(bottom: 8),
          radius: 18,
          shadow: false,
          padding: const EdgeInsets.all(10),
          onTap: () => push(context, HerbDetailScreen(herbId: h.id)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Photo(h.image, width: 54, height: 54, radius: 14, cacheWidth: 180),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(h.label(s.lang), style: ts(13.5, w8)), Text(h.traditional, style: ts(12, w5, C.ink, 1.45)), const SizedBox(height: 4), Text('View herb details ›', style: ts(12, w8, C.green))])),
          ]),
        ),
      Text('Traditional uses and common reasons for choosing it are not proof of a health benefit.', style: ts(11.5, w5, C.muted, 1.4)),
      const SizedBox(height: 10),
      NoteCard(cautions.isEmpty ? 'Ask a healthcare professional if you are pregnant, take medicines or have a health condition.' : cautions.take(4).map((c) => '• $c').join('\n'), title: 'Safety', color: C.rose, ink: C.roseInk, icon: Icons.health_and_safety_outlined),
    ];
  }
}

/// "Add to my box" from any Kashayam page: shows which of the customer's cups it suits and the room left in each.
void showAddToBoxSheet(BuildContext context, String blendId) {
  final host = context;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (sheet) {
      final s = AppScope.of(sheet);
      final b = s.blend(blendId);
      if (b == null) return const SizedBox(height: 80);
      final plan = s.draftPlan;
      final weeks = AppState.weeksIn(plan.days);
      final safe = s.isSafe(b);
      final anyFits = s.slots.any((c) => b.fits(c.meal));
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Add to my box', style: ts(20, w8)),
            const SizedBox(height: 4),
            Text('${s.blendName(b)} · ${b.foodLabel.toLowerCase()} · ${plan.name} plan, $weeks weeks', style: ts(13, w6, C.muted)),
            const SizedBox(height: 12),
            if (!safe)
              NoteCard(b.available ? 'This one is not offered to you because of your safety answers or health focus. Please ask a healthcare professional.' : 'This Kashayam is currently unavailable.', color: C.rose, ink: C.roseInk, icon: Icons.block_rounded)
            else
              for (var i = 0; i < s.slots.length; i++)
                () {
                  final c = s.slots[i];
                  final fits = b.fits(c.meal);
                  final chosen = s.chosen(c.meal, weeks);
                  final on = chosen.contains(b.id);
                  final full = chosen.length >= weeks;
                  // a free week that may take it without repeating too often
                  final free = s.weekPicks(c.meal, weeks);
                  final open = [for (var w = 0; w < weeks; w++) if (free[w] == null && s.pickIssue(c.meal, b.id, w, weeks) == null) w];
                  final limited = !on && !full && open.isEmpty;
                  return Opacity(
                    opacity: fits ? 1 : .5,
                    child: AppCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      radius: 18,
                      shadow: false,
                      color: c.meal.tint,
                      border: on ? C.green : Colors.transparent,
                      onTap: !fits || (!on && (full || limited)) ? null : () => on ? s.removePick(c.meal, b.id) : s.addPick(c.meal, b.id, weeks),
                      child: Row(children: [
                        Icon(c.meal.icon, color: c.meal.ink),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Cup ${i + 1} · ${s.t(c.meal.key)}', style: ts(13.5, w8)),
                            Text(!fits ? 'Not suited: this is ${b.food == 'before' ? 'a before-food' : 'an after-food'} Kashayam${b.meals.isNotEmpty ? ' for dinner only' : ''}' : on ? 'In ${weekList(s.weeksWith(c.meal, b.id, weeks))} · tap to remove' : (limited ? 'Already used as often as allowed' : '${chosen.length} of $weeks weeks filled${full ? ' · change a week on the box screen' : ''}'), style: ts(11.5, w5, C.muted)),
                          ]),
                        ),
                        if (fits) Icon(on ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded, color: (full || limited) && !on ? C.muted : C.green),
                      ]),
                    ),
                  );
                }(),
            if (safe && !anyFits)
              SoftButton('Change my cup timings', icon: Icons.schedule_rounded, onTap: () {
                Navigator.pop(sheet);
                if (host.mounted) push(host, const CupsScreen(setup: false));
              }),
            const SizedBox(height: 6),
            PrimaryButton('Done', onTap: () => Navigator.pop(sheet)),
            if (safe && anyFits)
              TextButton(
                onPressed: () {
                  Navigator.pop(sheet);
                  if (host.mounted) push(host, const PlansScreen());
                },
                child: Text('Go to plans and see my box', style: ts(13.5, w8, C.green)),
              ),
          ]),
        ),
      );
    },
  );
}

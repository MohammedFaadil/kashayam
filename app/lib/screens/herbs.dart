import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/speech.dart';
import 'box_builder.dart';
import 'brew.dart';
import '../core/art.dart';
import '../core/focus_card.dart' show inkFor;

const kNoDose = 'No established safe general dosage or duration is available. Consult a qualified healthcare professional.';

Future<void> openLink(BuildContext context, String url) async {
  try {
    if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  if (context.mounted) toast(context, 'Could not open the link.');
}

/// Frosted white label over a photo, so leaves stay bright.
class GlassLabel extends StatelessWidget {
  const GlassLabel({super.key, required this.title, this.subtitle = '', this.trailing, this.small = false, this.italic = true});
  final String title, subtitle;
  final Widget? trailing;
  final bool small, italic;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(small ? 13 : 16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            color: Colors.white.withValues(alpha: .86),
            padding: EdgeInsets.symmetric(horizontal: small ? 10 : 13, vertical: small ? 7 : 9),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title, maxLines: small ? 2 : 1, overflow: TextOverflow.ellipsis, style: ts(small ? 13.5 : 16, w8, C.ink, 1.2)),
                  if (subtitle.isNotEmpty) Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(small ? 10.5 : 11.5, w5, C.muted).copyWith(fontStyle: italic ? FontStyle.italic : FontStyle.normal)),
                ]),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ]),
          ),
        ),
      );
}

/// Sizes shared by every row of photo cards, so rows never look uneven.
const double kShelfCardWidth = 148;
const double kShelfCardHeight = 186;
const double kGridCardRatio = .82;

/// The label under every photo card: always the same height, up to two lines of name and one line of detail.
class CardLabel extends StatelessWidget {
  const CardLabel({super.key, required this.title, required this.subtitle, this.italic = false});
  final String title, subtitle;
  final bool italic;
  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
        child: Container(
          height: 66,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .93), borderRadius: BorderRadius.circular(15)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(12.5, w8, C.ink, 1.18)),
            const SizedBox(height: 2),
            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(10, w6, C.muted).copyWith(fontStyle: italic ? FontStyle.italic : FontStyle.normal)),
          ]),
        ),
      );
}

class HerbPhotoCard extends StatelessWidget {
  const HerbPhotoCard(this.herb, {super.key});
  final Herb herb;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      radius: 22,
      onTap: () => push(context, HerbDetailScreen(herbId: herb.id)),
      child: Stack(fit: StackFit.expand, children: [
        Photo(herb.image, radius: 0, cacheWidth: 420),
        if (herb.highRisk) const Positioned(top: 8, right: 8, child: CircleAvatar(radius: 13, backgroundColor: Colors.white, child: Icon(Icons.warning_amber_rounded, size: 16, color: C.roseInk))),
        Positioned(left: 7, right: 7, bottom: 7, child: CardLabel(title: herb.label(s.lang), subtitle: herb.botanical, italic: true)),
      ]),
    );
  }
}

class BlendPhotoCard extends StatelessWidget {
  const BlendPhotoCard(this.blend, {super.key, this.rank});
  final Blend blend;
  final int? rank;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      radius: 22,
      onTap: () => push(context, BlendDetailScreen(blendId: blend.id)),
      child: Stack(fit: StackFit.expand, children: [
        Photo(s.blendImage(blend), radius: 0, cacheWidth: 420),
        if (!blend.available) Positioned(top: 9, right: 9, child: Pill('Unavailable', color: C.ink.withValues(alpha: .82), textColor: Colors.white, size: 10)),
        if (rank != null && blend.available) Positioned(top: 9, left: 9, child: Pill(blend.local ? '#$rank · Local' : '#$rank', color: Colors.white.withValues(alpha: .94), size: 10.5)),
        Positioned(left: 7, right: 7, bottom: 7, child: CardLabel(title: s.blendName(blend), subtitle: blend.available ? blend.foodLabel : 'Currently unavailable')),
      ]),
    );
  }
}

// ---------------------------------------------------------------- herbs tab

class HerbsTab extends StatefulWidget {
  const HerbsTab({super.key});
  @override
  State<HerbsTab> createState() => _HerbsTabState();
}

class _HerbsTabState extends State<HerbsTab> {
  final _search = TextEditingController();
  int _section = 0; // 0 our kashayam, 1 dictionary, 2 research
  String _category = '';
  String _part = '';
  String _use = ''; // '', 'traditional', 'studied'
  String _food = ''; // Kashayam filter: '', 'before', 'after'

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Herb> _filtered(AppState s) => s.herbs.where((h) {
        if (_section == 2 && !h.research) return false;
        if (!h.matches(_search.text)) return false;
        if (_category.isNotEmpty && !h.categories.contains(_category)) return false;
        if (_part.isNotEmpty && !h.parts.contains(_part)) return false;
        if (_use == 'traditional' && h.traditional.isEmpty) return false;
        if (_use == 'studied' && h.studied.isEmpty && !h.refs.any((r) => r.title.startsWith('NCCIH'))) return false;
        if (_use == 'saved' && !s.favourites.contains(h.id)) return false;
        return true;
      }).toList();

  void _filters() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => StatefulBuilder(builder: (sheet, set) {
          void apply(VoidCallback f) {
            setState(f);
            set(() {});
          }

          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .8),
              child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 16), children: [
                Text('Filters', style: ts(19, w8)),
                const SectionTitle('Wellness category'),
                ChoiceChips<String>(options: ['', ...kCategories.keys], selected: (c) => _category == c, label: (c) => c.isEmpty ? 'All' : kCategories[c]!, onTap: (c) => apply(() => _category = c)),
                const SectionTitle('Plant part'),
                ChoiceChips<String>(options: ['', ...kParts.keys], selected: (c) => _part == c, label: (c) => c.isEmpty ? 'All' : kParts[c]!, onTap: (c) => apply(() => _part = c)),
                const SectionTitle('Show'),
                ChoiceChips<String>(options: const ['', 'studied', 'saved'], selected: (c) => _use == c, label: (c) => const {'': 'All', 'studied': 'Has a research fact sheet', 'saved': 'My saved herbs'}[c]!, onTap: (c) => apply(() => _use = c)),
                const SizedBox(height: 18),
                PrimaryButton(_filtered(AppScope.read(sheet)).isEmpty ? 'No matches, close' : 'Show herbs', onTap: () => Navigator.pop(sheet)),
                TextButton(onPressed: () => apply(() => _category = _part = _use = ''), child: Text('Clear filters', style: ts(13.5, w7, C.muted))),
              ]),
            ),
          );
        }),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final herbs = _section == 0 ? const <Herb>[] : _filtered(s);
    final q = _search.text.trim().toLowerCase();
    final blends = s.rankedBlends.where((b) => _food.isEmpty || b.food == _food || b.food == 'any').where((b) => q.isEmpty || b.name.toLowerCase().contains(q) || s.blendName(b).toLowerCase().contains(q) || b.herbIds.any((i) => s.herb(i)?.matches(q) ?? false)).toList();
    final filterCount = [_category, _part, _use].where((e) => e.isNotEmpty).length;
    final featured = _section == 1 && q.isEmpty && filterCount == 0 ? s.herb('peepal') : null;
    final width = MediaQuery.sizeOf(context).width;
    final columns = width > 600 ? 4 : 2;

    return CustomScrollView(slivers: [
      SliverToBoxAdapter(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // a banner with a herb of the section peeking in
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 12),
            child: ArtBanner(
              tint: _section == 0 ? C.mint : C.butter,
              motif: _section == 0 ? 3 : 1,
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_section == 0 ? 'Priority list first' : '${s.herbCountLabel} herbs to discover', style: ts(12, w7, _section == 0 ? C.green : C.butterInk)),
                    const SizedBox(height: 2),
                    Text(s.t(const ['our_kashayam', 'herb_dictionary', 'research'][_section]), style: ts(23, w8, C.ink, 1.15)),
                    if (_section != 0) ...[
                      const SizedBox(height: 8),
                      Material(
                        color: filterCount > 0 ? C.green : Colors.white,
                        borderRadius: BorderRadius.circular(13),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: _filters,
                          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.tune_rounded, size: 15, color: filterCount > 0 ? Colors.white : C.ink), const SizedBox(width: 6), Text(filterCount > 0 ? 'Filters · $filterCount' : 'Filters', style: ts(12, w8, filterCount > 0 ? Colors.white : C.ink))])),
                        ),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(width: 10),
                ShapedPhoto(s.herbImage(_section == 0 ? 'tulsi' : 'hibiscus'), index: _section == 0 ? 0 : 3, size: 92),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPad),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: s.t('search_herbs'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.text.isEmpty ? null : IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(_search.clear)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPad),
            child: SegmentSwitch(labels: [s.t('our_kashayam'), s.t('herb_dictionary')], selected: _section, onTap: (i) => setState(() => _section = i)),
          ),
          if (_section == 0) ...[
            const SizedBox(height: 10),
            ChoiceChips<String>(
              scroll: true,
              options: const ['', 'before', 'after'],
              selected: (c) => _food == c,
              label: (c) => c.isEmpty ? 'All' : s.t(c == 'before' ? 'before_food' : 'after_food'),
              onTap: (c) => setState(() => _food = c),
            ),
          ],
          if (_section == 1) ...[
            const SectionTitle('Browse by type and wellness', padding: EdgeInsets.fromLTRB(kPad, 16, kPad, 10)),
            SizedBox(
              height: CategoryTile.height,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: kPad),
                itemCount: kHerbGroups.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) {
                  final g = kHerbGroups[i];
                  // tapping the chosen group again shows every herb
                  return CategoryTile(image: s.herbImage(g.$3), label: g.$2, index: i, selected: _category == g.$1, onTap: () => setState(() => _category = _category == g.$1 ? '' : g.$1));
                },
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad, 12, kPad, 0),
            child: _section == 0
                ? const NoteCard('Our Kashayam list. Locally sourced favourites come first.', color: C.mint, ink: C.green, icon: Icons.star_outline_rounded)
                : _section == 1
                    ? const NoteCard('An educational library. A herb listed here is not a recommendation to eat or drink it, and many are not used in our products.')
                    : const NoteCard('Ingredients being evaluated for possible products. Being listed does not mean a herb is approved for consumption.', color: C.butter, ink: C.butterInk, icon: Icons.science_outlined),
          ),
          if (featured != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(kPad, 14, kPad, 0),
              child: AppCard(
                padding: EdgeInsets.zero,
                onTap: () => push(context, HerbDetailScreen(herbId: featured.id)),
                child: SizedBox(
                  height: 184,
                  child: Stack(fit: StackFit.expand, children: [
                    Photo(featured.hero, radius: 0, cacheWidth: 760),
                    const Positioned(top: 12, left: 12, child: Pill('FEATURED', color: Colors.white)),
                    Positioned(left: 10, right: 10, bottom: 10, child: GlassLabel(title: featured.label(s.lang), subtitle: featured.botanical, trailing: SpeakButton(featured.label(s.lang), s.lang))),
                  ]),
                ),
              ),
            ),
        ]),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(kPad, 14, kPad, 28),
        sliver: _section == 2
            ? SliverList.separated(itemCount: herbs.length, separatorBuilder: (_, _) => const SizedBox(height: 10), itemBuilder: (_, i) => _ResearchRow(herbs[i]))
            : SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: columns, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: kGridCardRatio),
                itemCount: _section == 0 ? blends.length : herbs.length,
                itemBuilder: (_, i) => _section == 0 ? BlendPhotoCard(blends[i], rank: s.rankedBlends.indexOf(blends[i]) + 1) : HerbPhotoCard(herbs[i]),
              ),
      ),
      if ((_section == 0 && blends.isEmpty) || (_section != 0 && herbs.isEmpty))
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(30), child: Text('Nothing matches your search.', textAlign: TextAlign.center, style: ts(14, w6, C.muted)))),
    ]);
  }
}

Color statusColor(String st) => st == 'approved' ? C.mint : (st == 'notSuitable' ? C.rose : (st == 'safetyReview' ? C.peach : C.butter));
Color statusInk(String st) => st == 'approved' ? C.green : (st == 'notSuitable' ? C.roseInk : (st == 'safetyReview' ? C.peachInk : C.butterInk));

class _ResearchRow extends StatelessWidget {
  const _ResearchRow(this.herb);
  final Herb herb;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final st = herb.status.isEmpty ? 'research' : herb.status;
    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(10),
      onTap: () => push(context, HerbDetailScreen(herbId: herb.id)),
      child: Row(children: [
        Photo(herb.image, width: 70, height: 70, radius: 16, cacheWidth: 220),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(herb.label(s.lang), style: ts(15, w8)),
            Text(herb.botanical, style: ts(11.5, w5, C.muted).copyWith(fontStyle: FontStyle.italic)),
            const SizedBox(height: 6),
            Pill(kResearchStatus[st] ?? st, color: statusColor(st), textColor: statusInk(st), size: 10.5),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: C.muted),
      ]),
    );
  }
}

/// One group of herbs, opened from the home screen circles.
class HerbGroupScreen extends StatelessWidget {
  const HerbGroupScreen({super.key, required this.category});
  final String category;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = s.herbs.where((h) => h.categories.contains(category)).toList(); // already ordered: herbs, everyday foods, no photo
    final at = kHerbGroups.indexWhere((g) => g.$1 == category);
    final tint = CategoryTile.tints[(at < 0 ? 0 : at) % CategoryTile.tints.length];
    return AppPage(title: kCategories[category] ?? 'Herbs', children: [
      ArtBanner(
        tint: tint,
        motif: at < 0 ? 0 : at,
        margin: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          ShapedPhoto(s.herbImage(at < 0 ? 'tulsi' : kHerbGroups[at].$3), index: at < 0 ? 0 : at, size: 98),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(at < 0 ? 'Herbs' : kHerbGroups[at].$2, style: ts(21, w8)), Text('Real photos and plain facts', style: ts(12.5, w7, C.muted))])),
        ]),
      ),
      const NoteCard('For learning. A herb listed here is not a recommendation to eat or drink it.'),
      const SizedBox(height: 12),
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 4 : 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: kGridCardRatio,
        children: [for (final h in list) HerbPhotoCard(h)],
      ),
    ]);
  }
}

/// Every herb in one searchable grid.
class AllHerbsScreen extends StatefulWidget {
  const AllHerbsScreen({super.key});
  @override
  State<AllHerbsScreen> createState() => _AllHerbsState();
}

class _AllHerbsState extends State<AllHerbsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = s.herbs.where((h) => h.matches(_query)).toList(); // already ordered: herbs, everyday foods, no photo
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const Header(title: 'All herbs'),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 10),
            child: TextField(onChanged: (v) => setState(() => _query = v.trim()), decoration: InputDecoration(hintText: 'Search ${s.herbCountLabel} herbs', prefixIcon: const Icon(Icons.search_rounded))),
          ),
          Expanded(
            child: CustomScrollView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, slivers: [
              const SliverPadding(padding: EdgeInsets.fromLTRB(kPad, 0, kPad, 12), sliver: SliverToBoxAdapter(child: NoteCard('For learning. A herb listed here is not a recommendation to eat or drink it.'))),
              if (list.isEmpty)
                SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(kPad), child: Text('No herb matches “$_query”.', textAlign: TextAlign.center, style: ts(13.5, w6, C.muted))))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(kPad, 0, kPad, 24),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 4 : 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: kGridCardRatio),
                    itemCount: list.length,
                    itemBuilder: (_, i) => HerbPhotoCard(list[i]),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// A herb inside a Kashayam: the key facts on the spot, and an obvious button for everything else.
class HerbSummaryCard extends StatelessWidget {
  const HerbSummaryCard(this.herb, {super.key});
  final Herb herb;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    void open() => push(context, HerbDetailScreen(herbId: herb.id));
    Widget fact(IconData icon, String title, String text) => text.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 17, color: C.green),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: ts(12, w8)), Text(text, maxLines: 4, overflow: TextOverflow.ellipsis, style: ts(12, w5, C.muted, 1.45))])),
            ]),
          );
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      radius: 22,
      padding: const EdgeInsets.all(12),
      onTap: open,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Photo(herb.image, width: 66, height: 66, radius: 18, cacheWidth: 220),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(herb.label(s.lang), style: ts(16, w8)), Text(herb.botanical, style: ts(12, w5, C.muted).copyWith(fontStyle: FontStyle.italic))])),
          SpeakButton(herb.label(s.lang), s.lang, size: 42),
        ]),
        fact(Icons.history_edu_outlined, 'Traditional use', herb.traditional),
        fact(Icons.science_outlined, 'What research says', herb.studied),
        fact(Icons.restaurant_outlined, 'Nutrition', herb.nutrition),
        const SizedBox(height: 12),
        PrimaryButton('View herb details', trailing: Icons.arrow_forward_rounded, color: C.mint, textColor: C.greenDark, height: 46, onTap: open),
      ]),
    );
  }
}

class BlendListScreen extends StatefulWidget {
  const BlendListScreen({super.key});
  @override
  State<BlendListScreen> createState() => _BlendListState();
}

class _BlendListState extends State<BlendListScreen> {
  String _food = '';
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final ranked = s.rankedBlends;
    final list = ranked.where((b) => _food.isEmpty || b.food == _food || b.food == 'any').toList();
    return AppPage(title: s.t('our_kashayam'), children: [
      SegmentSwitch(labels: ['All', s.t('before_food'), s.t('after_food')], selected: const ['', 'before', 'after'].indexOf(_food), onTap: (i) => setState(() => _food = const ['', 'before', 'after'][i])),
      const SizedBox(height: 12),
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: kGridCardRatio,
        children: [for (final b in list) BlendPhotoCard(b, rank: ranked.indexOf(b) + 1)],
      ),
    ]);
  }
}

class BlendDetailScreen extends StatelessWidget {
  const BlendDetailScreen({super.key, required this.blendId});
  final String blendId;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final b = s.blend(blendId);
    if (b == null) return const AppPage(title: 'Kashayam', children: [NoteCard('This blend was removed.')]);
    final herbs = b.herbIds.map(s.herb).whereType<Herb>().toList();
    return AppPage(
      title: s.blendName(b),
      actions: [SpeakButton(s.blendName(b), s.lang, size: 44)],
      bottom: Row(children: [
        SizedBox(width: 56, child: Tooltip(message: s.t('how_to_prepare'), child: SoftButton('', icon: Icons.timer_outlined, color: C.mint, textColor: C.green, height: 54, onTap: () => push(context, BrewScreen(blendId: b.id))))),
        const SizedBox(width: 10),
        Expanded(child: PrimaryButton(b.available ? 'Add to my box' : 'Currently unavailable', icon: b.available ? Icons.add_rounded : Icons.hourglass_top_rounded, onTap: b.available ? () => showAddToBoxSheet(context, b.id) : null)),
      ]),
      children: [
        Photo(s.blendImage(b), height: 230, width: double.infinity, radius: 26, cacheWidth: 900),
        const SizedBox(height: 14),
        Wrap(spacing: 6, runSpacing: 6, children: [
          if (b.local) const Pill('Locally available', icon: Icons.place_outlined),
          if (!b.available) const Pill('Currently unavailable', color: C.rose, textColor: C.roseInk, icon: Icons.hourglass_top_rounded),
          const Pill('Powder sachet', color: C.lavender, textColor: C.lavenderInk),
          Pill(b.foodLabel, icon: Icons.restaurant_outlined, color: C.peach, textColor: C.peachInk),
        ]),
        if (b.note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text(b.note, style: ts(13.5, w5, C.muted, 1.5))),
        if (s.chosenFor(b).isNotEmpty) ...[
          const SectionTitle('Often chosen for'),
          Wrap(spacing: 6, runSpacing: 6, children: [for (final u in s.chosenFor(b).split(', ')) Pill(u, size: 12)]),
          const SizedBox(height: 6),
          Text('A common reason for choosing it, not a proven health benefit.', style: ts(11.5, w5, C.muted)),
        ],
        const SectionTitle('Herbs in this sachet'),
        for (final h in herbs) HerbSummaryCard(h),
        const SectionTitle('Preparation'),
        AppCard(child: Column(children: [
          _kv('Water', '${b.waterMl} ml, hot'),
          _kv('Rest time', '${b.restMinutes} minutes'),
          if (b.grams.isNotEmpty) _kv('Powder per sachet', b.grams),
          _kv('When to take', '${b.foodLabel}, about ${b.gap} min gap'),
          if (b.home != null) _kv('Recommended', s.t(b.home!.key)),
          if (b.meals.isNotEmpty) _kv('Only at', b.meals.map((m) => s.t(m.key)).join(', ')),
        ])),
        const SizedBox(height: 12),
        NoteCard(
          [
            ...herbs.expand((h) => h.safety),
            if (b.cautions.isNotEmpty) 'Left out of automatic plans for: ${b.cautions.map((c) => kConditions[c]!.toLowerCase()).join('; ')}.',
            if (herbs.every((h) => h.safety.isEmpty)) 'Ask a healthcare professional if you are unsure whether this suits you.',
          ].map((e) => '• $e').join('\n'),
          title: 'Safety first',
          color: C.rose,
          ink: C.roseInk,
          icon: Icons.health_and_safety_outlined,
        ),
      ],
    );
  }
}

Widget _kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 4, child: Text(k, style: ts(12.5, w5, C.muted))),
        Expanded(flex: 6, child: Text(v, textAlign: TextAlign.right, style: ts(13, w7))),
      ]),
    );

// ---------------------------------------------------------------- herb detail

class HerbDetailScreen extends StatefulWidget {
  const HerbDetailScreen({super.key, required this.herbId});
  final String herbId;
  @override
  State<HerbDetailScreen> createState() => _HerbDetailState();
}

class _HerbDetailState extends State<HerbDetailScreen> {
  int _photo = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final h = s.herb(widget.herbId);
    if (h == null) return const AppPage(title: 'Herb', children: [NoteCard('This herb was removed.')]);
    final name = h.label(s.lang);
    final index = _photo < h.photos.length ? _photo : 0;
    final shot = h.photos.isEmpty ? null : h.photos[index];
    final fav = s.favourites.contains(h.id);
    final inBlends = s.rankedBlends.where((b) => b.herbIds.contains(h.id)).toList();
    final related = (s.herbs.where((o) => o.id != h.id && o.photos.isNotEmpty).map((o) => (o, o.categories.where(h.categories.contains).length)).where((e) => e.$2 > 0).toList()
          ..sort((a, b) => a.$1.isEverydayFood != b.$1.isEverydayFood ? (a.$1.isEverydayFood ? 1 : -1) : b.$2.compareTo(a.$2)))
        .take(8)
        .map((e) => e.$1)
        .toList();

    Widget section(String title, String body, {IconData? icon, bool open = false, String? tag, Color tagColor = C.mint, Color tagInk = C.green}) => _Section(title: title, body: body, icon: icon, open: open, tag: tag, tagColor: tagColor, tagInk: tagInk);

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: SizedBox(
            height: 340,
            child: Stack(fit: StackFit.expand, children: [
              if (h.photos.isEmpty)
                Photo(h.image, radius: 0)
              else
                PageView.builder(
                  itemCount: h.photos.length,
                  onPageChanged: (i) => setState(() => _photo = i),
                  itemBuilder: (_, i) => GestureDetector(onTap: () => push(context, PhotoViewer(photos: h.photos, initial: i, title: name)), child: Photo(h.photos[i].file, radius: 0, cacheWidth: 900)),
                ),
              Positioned(
                top: MediaQuery.paddingOf(context).top + 10,
                left: kPad,
                right: kPad,
                child: Row(children: [
                  IconBox(Icons.chevron_left_rounded, tooltip: 'Back', onTap: () => Navigator.pop(context)),
                  const Spacer(),
                  IconBox(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, iconColor: fav ? C.roseInk : C.ink, tooltip: 'Save herb', onTap: () => s.toggleFavourite(h.id)),
                ]),
              ),
              if (shot != null) Positioned(left: 14, bottom: 12, child: Pill('${shot.label} · ${index + 1}/${h.photos.length}', color: Colors.white.withValues(alpha: .92), icon: Icons.photo_outlined)),
            ]),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(kPad, 12, kPad, 30 + MediaQuery.paddingOf(context).bottom),
          sliver: SliverList.list(children: [
            if (shot != null)
              InkWell(
                onTap: shot.source.isEmpty ? null : () => openLink(context, shot.source),
                child: Text('Photo: ${shot.credit}${shot.licence.isEmpty ? '' : ' · ${shot.licence}'}${shot.provider.isEmpty ? '' : ' · ${shot.provider}'}', style: ts(10.5, w5, C.muted, 1.35)),
              ),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: ts(27, w8, C.ink, 1.15)), if (s.lang != 'en' && name != h.name) Text(h.name, style: ts(14, w7, C.muted)), Text(h.botanical, style: ts(13.5, w5, C.muted).copyWith(fontStyle: FontStyle.italic))])),
              const SizedBox(width: 10),
              Column(children: [SpeakButton(name, s.lang, size: 50), const SizedBox(height: 3), Text(s.t('pronounce'), style: ts(10.5, w7, C.green))]),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              if (h.family.isNotEmpty) Pill(h.family, color: C.lavender, textColor: C.lavenderInk),
              for (final p in h.parts) Pill(kParts[p] ?? p),
            ]),
            const SizedBox(height: 14),

            // Safety always comes before any consumption information.
            NoteCard(
              h.safety.isEmpty
                  ? 'No general safety level is established for this herb. Do not assume it is safe for daily use. Ask a qualified healthcare professional, especially if pregnant, breastfeeding, on medicines, or giving it to a child.'
                  : h.safety.map((e) => '• $e').join('\n'),
              title: h.highRisk ? 'Important safety warnings' : 'Safety first',
              color: C.rose,
              ink: C.roseInk,
              icon: h.highRisk ? Icons.warning_amber_rounded : Icons.health_and_safety_outlined,
            ),
            const SizedBox(height: 12),

            section('About this plant', h.description, icon: Icons.eco_outlined, open: true),
            section('Traditional uses', h.traditional, icon: Icons.history_edu_outlined, open: true, tag: 'Tradition, not proof', tagColor: C.butter, tagInk: C.butterInk),
            section('What research says', h.studied, icon: Icons.science_outlined, open: true, tag: 'General information', tagColor: C.sky, tagInk: C.skyInk),
            section('Nutrition', h.nutrition, icon: Icons.restaurant_outlined, open: true),
            section('How it is made into powder', h.preparation, icon: Icons.settings_suggest_outlined, open: true),
            section('How to prepare and how much', h.dosage.isNotEmpty ? h.dosage : kNoDose, icon: Icons.local_cafe_outlined, open: true),
            section('When and how long', [
              'When: ${h.timing.isNotEmpty ? h.timing : 'there is no proven best time.'}',
              'How long: ${h.duration.isNotEmpty ? h.duration : 'no established safe duration.'}',
            ].join('\n\n'), icon: Icons.schedule_outlined, open: true),
            section('Pregnancy, children and medicines', 'Treat safety as unknown unless a qualified professional confirms it. Tell your doctor about every herb you take, particularly before surgery or with blood-thinning, diabetes, blood pressure, heart, thyroid or immune medicines.${h.safety.isEmpty ? '' : '\n\nSee the warnings at the top of this page.'}', icon: Icons.medication_outlined),
            section('In our Kashayam', inBlends.isNotEmpty ? 'Used in: ${inBlends.where((b) => b.available).map(s.blendName).join(', ')}.' : 'Listed for learning. It is not in our Kashayam range.', icon: Icons.inventory_2_outlined),

            if (h.categories.isNotEmpty) ...[
              const SectionTitle('Listed under'),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final c in h.categories) Pill(kCategories[c] ?? c, color: Colors.white, textColor: C.ink)]),
              const SizedBox(height: 6),
              Text('A category shows why people look the herb up. It is not a claim that it works.', style: ts(11.5, w5, C.muted)),
            ],
            const SectionTitle('References'),
            for (final r in h.refs)
              AppCard(
                margin: const EdgeInsets.only(bottom: 8),
                radius: 16,
                shadow: false,
                padding: const EdgeInsets.all(13),
                onTap: () => openLink(context, r.url),
                child: Row(children: [Expanded(child: Text(r.title, style: ts(12.5, w7))), const Icon(Icons.open_in_new_rounded, size: 17, color: C.green)]),
              ),
            if (h.refs.isEmpty) Text('No references added yet.', style: ts(12.5, w5, C.muted)),
            if (h.description.isNotEmpty && h.refs.any((r) => r.title.startsWith('Wikipedia'))) Text('Plant description is from Wikipedia (CC BY-SA 4.0).', style: ts(11, w5, C.muted)),
            if (related.isNotEmpty) ...[
              const SectionTitle('Related herbs'),
              SizedBox(height: kShelfCardHeight, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: related.length, separatorBuilder: (_, _) => const SizedBox(width: 10), itemBuilder: (_, i) => SizedBox(width: kShelfCardWidth, child: HerbPhotoCard(related[i])))),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body, this.icon, this.open = false, this.tag, required this.tagColor, required this.tagInk});
  final String title, body;
  final IconData? icon;
  final bool open;
  final String? tag;
  final Color tagColor, tagInk;
  @override
  Widget build(BuildContext context) => AppCard(
        margin: const EdgeInsets.only(bottom: 10),
        radius: 24,
        padding: EdgeInsets.zero,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: open,
            leading: icon == null ? null : LeafBadge(icon!, size: 38, color: CategoryTile.tints[title.length % CategoryTile.tints.length], ink: inkFor(CategoryTile.tints[title.length % CategoryTile.tints.length])),
            title: Text(title, style: ts(14, w8)),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            expandedAlignment: Alignment.centerLeft,
            children: [
              if (tag != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Pill(tag!, color: tagColor, textColor: tagInk, size: 10.5)),
              Text(body, style: ts(13, w5, C.ink, 1.55)),
            ],
          ),
        ),
      );
}

class PhotoViewer extends StatefulWidget {
  const PhotoViewer({super.key, required this.photos, required this.initial, required this.title});
  final List<HerbPhoto> photos;
  final int initial;
  final String title;
  @override
  State<PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<PhotoViewer> {
  late int _i = widget.initial;
  late final _page = PageController(initialPage: widget.initial);

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.photos[_i];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white, title: Text(widget.title, style: ts(16, w8, Colors.white))),
      body: PageView.builder(
        controller: _page,
        itemCount: widget.photos.length,
        onPageChanged: (i) => setState(() => _i = i),
        itemBuilder: (_, i) => InteractiveViewer(maxScale: 5, child: Center(child: Photo(widget.photos[i].file, radius: 0, fit: BoxFit.contain))),
      ),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: Text('${p.label}\n${p.credit} · ${p.licence} · ${p.provider}', textAlign: TextAlign.center, style: ts(12, w5, Colors.white70, 1.5)))),
    );
  }
}

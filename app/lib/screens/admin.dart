import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../core/i18n.dart';
import '../core/theme.dart';
import '../data/store.dart';
import '../models/models.dart';
import '../services/files.dart';
import '../services/schedule_engine.dart';
import 'herbs.dart';

/// A PIN keeps testers out by accident. It is NOT security: remove the admin panel from public builds
/// (--dart-define=SHOW_ADMIN=false) until there is a server with real staff logins.
class AdminGate extends StatefulWidget {
  const AdminGate({super.key});
  @override
  State<AdminGate> createState() => _AdminGateState();
}

class _AdminGateState extends State<AdminGate> {
  final _pin = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  void _go() {
    final s = AppScope.read(context);
    if (s.adminPin.isEmpty) {
      s.adminPin = _pin.text;
      s.save();
    } else if (s.adminPin != _pin.text) {
      setState(() => _error = 'Wrong PIN');
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminHome()));
  }

  @override
  Widget build(BuildContext context) {
    final first = AppScope.of(context).adminPin.isEmpty;
    return AppPage(
      title: 'Admin panel',
      bottom: PrimaryButton(first ? 'Create PIN' : 'Unlock', icon: Icons.lock_open_rounded, onTap: _pin.text.length == 4 ? _go : null),
      children: [
        const SizedBox(height: 20),
        const Icon(Icons.admin_panel_settings_outlined, size: 64, color: C.green),
        const SizedBox(height: 12),
        Text(first ? 'Create a 4-digit admin PIN' : 'Enter your admin PIN', textAlign: TextAlign.center, style: ts(18, w8)),
        const SizedBox(height: 16),
        TextField(
          controller: _pin,
          autofocus: true,
          obscureText: true,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
          style: ts(28, w8).copyWith(letterSpacing: 12),
          decoration: InputDecoration(errorText: _error),
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: 14),
        const NoteCard('Changes you make here are saved on this phone.', color: C.butter, ink: C.butterInk),
      ],
    );
  }
}

class AdminHome extends StatelessWidget {
  const AdminHome({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final revenue = s.subs.fold(0, (a, b) => a + b.amount);
    final low = s.blends.where((b) => b.active && b.available && b.stock < 30).length;
    final openTickets = s.tickets.where((t) => !t.resolved).length;
    final stars = [for (final f in s.feedback) if ((f['stars'] as Map)['Overall'] != null) (f['stars'] as Map)['Overall'] as num];

    Widget stat(String v, String l, Color bg) => Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [FittedBox(child: Text(v, style: ts(24, w8))), Text(l, maxLines: 2, style: ts(11.5, w7, C.muted))]));
    Widget row(IconData i, String t, String d, Widget page) => AppCard(
          margin: const EdgeInsets.only(bottom: 10),
          radius: 20,
          onTap: () => push(context, page),
          child: Row(children: [IconBox(i, color: C.mint, iconColor: C.green), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: ts(14.5, w8)), Text(d, style: ts(12, w5, C.muted))])), const Icon(Icons.chevron_right_rounded, color: C.muted)]),
        );

    return AppPage(title: 'Admin dashboard', children: [
      GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: .86, children: [
        stat('${s.subs.length}', 'Orders', C.mint),
        stat(rupees(revenue), 'Order value', C.butter),
        stat('${s.subs.where((x) => x.state == SubState.active).length}', 'Active routines', C.lavender),
        stat('$low', 'Low-stock Kashayam', low > 0 ? C.rose : C.mint),
        stat('$openTickets', 'Open reports', C.peach),
        stat(stars.isEmpty ? '—' : (stars.reduce((a, b) => a + b) / stars.length).toStringAsFixed(1), 'Avg rating', C.sky),
      ]),
      const SizedBox(height: 16),
      row(Icons.star_outline_rounded, 'Kashayam & priority list', '${s.blends.length} blends · add, edit, rank', const AdminBlends()),
      row(Icons.eco_outlined, 'Herbs', '${s.herbs.length} herbs · add, edit, photos', const AdminHerbs()),
      row(Icons.inventory_2_outlined, 'Stock & requirements', 'Sachet stock and what orders need', const AdminStock()),
      row(Icons.local_shipping_outlined, 'Orders & dispatch', 'Update shipment status', const AdminOrders()),
      row(Icons.sell_outlined, 'Plans, prices & rotation', 'Edit prices and the repeat gap', const AdminPlans()),
      row(Icons.report_gmailerrorred_rounded, 'Reports & feedback', '${s.tickets.length} reports · ${s.feedback.length} reviews', const AdminTickets()),
      row(Icons.people_outline_rounded, 'Customers', 'This phone’s customer', const AdminCustomers()),
    ]);
  }
}

// ---------------------------------------------------------------- blends

class AdminBlends extends StatelessWidget {
  const AdminBlends({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = [...s.blends]..sort((a, b) => a.local != b.local ? (a.local ? -1 : 1) : a.priority.compareTo(b.priority));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          const Header(title: 'Kashayam priority list'),
          const Padding(padding: EdgeInsets.fromLTRB(kPad, 0, kPad, 8), child: NoteCard('Drag the handle to rank. Locally available blends always stay above the others. Higher rank is chosen first, but never over safety or the weekly rotation.', color: C.mint, ink: C.green)),
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(kPad, 4, kPad, 12),
              buildDefaultDragHandles: false,
              itemCount: list.length,
              onReorderItem: (from, to) {
                final next = [...list];
                next.insert(to, next.removeAt(from));
                s.reorderBlends(next);
              },
              itemBuilder: (_, i) {
                final b = list[i];
                return Padding(
                  key: ValueKey(b.id),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    radius: 18,
                    shadow: false,
                    padding: const EdgeInsets.all(9),
                    onTap: () => push(context, BlendEditor(blendId: b.id)),
                    child: Row(children: [
                      Photo(s.blendImage(b), width: 52, height: 52, radius: 14, cacheWidth: 170),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${i + 1}. ${b.name}', style: ts(13.5, w8)),
                          const SizedBox(height: 4),
                          Wrap(spacing: 4, runSpacing: 4, children: [
                            if (b.local) const Pill('Local', size: 10),
                            Pill(b.approved ? 'Approved' : 'Sample', size: 10, color: b.approved ? C.mint : C.butter, textColor: b.approved ? C.green : C.butterInk),
                            Pill('Stock ${b.stock}', size: 10, color: b.stock < 30 ? C.rose : C.sky, textColor: b.stock < 30 ? C.roseInk : C.skyInk),
                            if (!b.available) const Pill('Unavailable', size: 10, color: C.peach, textColor: C.peachInk),
                            if (!b.active) const Pill('Off', size: 10, color: C.rose, textColor: C.roseInk),
                          ]),
                        ]),
                      ),
                      ReorderableDragStartListener(index: i, child: const Padding(padding: EdgeInsets.all(10), child: Icon(Icons.drag_indicator_rounded, color: C.muted))),
                    ]),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
      bottomNavigationBar: BottomBar(child: PrimaryButton('Add new Kashayam', icon: Icons.add_rounded, onTap: () => push(context, const BlendEditor()))),
    );
  }
}

Widget _label(String t) => Padding(padding: const EdgeInsets.fromLTRB(2, 16, 0, 8), child: Text(t, style: ts(13, w8)));

Widget _toggle(String title, String detail, bool v, ValueChanged<bool> f) => AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      radius: 18,
      shadow: false,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: ts(13.5, w8)), Text(detail, style: ts(11.5, w5, C.muted))])), Switch(value: v, onChanged: f)]),
    );

class BlendEditor extends StatefulWidget {
  const BlendEditor({super.key, this.blendId});
  final String? blendId;
  @override
  State<BlendEditor> createState() => _BlendEditorState();
}

class _BlendEditorState extends State<BlendEditor> {
  late final AppState _s = AppScope.read(context);
  late final Blend? _old = _s.blend(widget.blendId);
  late final Blend _b = _old == null
      ? Blend(id: 'k_${DateTime.now().millisecondsSinceEpoch}', name: '', herbIds: [], priority: _s.blends.length + 1, stock: 0, food: 'before')
      : Blend.fromJson(_old.toJson());
  late final _name = TextEditingController(text: _b.name);
  late final _note = TextEditingController(text: _b.note);
  late final _grams = TextEditingController(text: _b.grams);
  late final _stock = TextEditingController(text: '${_b.stock}');
  late final _water = TextEditingController(text: '${_b.waterMl}');
  late final _rest = TextEditingController(text: '${_b.restMinutes}');
  late final _gap = TextEditingController(text: '${_b.gap}');

  @override
  void dispose() {
    for (final c in [_name, _note, _grams, _stock, _water, _rest, _gap]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickHerbs() async {
    final result = await push<List<String>>(context, HerbPicker(initial: _b.herbIds));
    if (result != null) setState(() => _b.herbIds = result);
  }

  @override
  Widget build(BuildContext context) {
    final ok = _name.text.trim().isNotEmpty && _b.herbIds.isNotEmpty;
    final blocked = _b.herbIds.map(_s.herb).whereType<Herb>().where((h) => _s.excludedHerbs.contains(h.id)).toList();
    final number = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)];

    Widget chips<T>(Iterable<T> options, List<T> chosen, String Function(T) label) => ChoiceChips<T>(
          options: options.toList(),
          selected: chosen.contains,
          label: label,
          onTap: (o) => setState(() {
            if (!chosen.remove(o)) chosen.add(o);
          }),
        );

    return AppPage(
      title: _old == null ? 'New Kashayam' : 'Edit Kashayam',
      actions: [
        if (_old != null)
          IconBox(Icons.delete_outline_rounded, iconColor: C.roseInk, tooltip: 'Delete blend', onTap: () async {
            if (await confirm(context, 'Delete this Kashayam?', 'Boxes already ordered will show this cup as unassigned. Turning it off is usually safer.', yes: 'Delete', danger: true) && context.mounted) {
              _s.deleteBlend(_b.id);
              Navigator.pop(context);
            }
          }),
      ],
      bottom: PrimaryButton('Save Kashayam', onTap: ok
          ? () {
              _b
                ..name = _name.text.trim()
                ..note = _note.text.trim()
                ..grams = _grams.text.trim()
                ..stock = int.tryParse(_stock.text) ?? _b.stock
                ..waterMl = (int.tryParse(_water.text) ?? 150).clamp(50, 500)
                ..restMinutes = (int.tryParse(_rest.text) ?? 3).clamp(1, 30)
                ..gap = (int.tryParse(_gap.text) ?? 30).clamp(0, 180);
              _s.saveBlend(_b);
              Navigator.pop(context);
              toast(context, 'Saved');
            }
          : null),
      children: [
        TextField(controller: _name, onChanged: (_) => setState(() {}), textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Kashayam name (English)')),
        _label('Herbs in the sachet'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final id in _b.herbIds) InputChip(avatar: CircleAvatar(backgroundImage: Photo.provider(_s.herbImage(id))), label: Text(_s.herb(id)?.name ?? id, style: ts(12.5, w7)), onDeleted: () => setState(() => _b.herbIds.remove(id))),
          ActionChip(avatar: const Icon(Icons.add_rounded, size: 17), label: Text('Choose herbs', style: ts(12.5, w8, C.green)), onPressed: _pickHerbs),
        ]),
        if (blocked.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: NoteCard('${blocked.map((h) => h.name).join(', ')} ${blocked.length == 1 ? 'is' : 'are'} excluded from automatic plans for safety, so this blend will not be scheduled. Change it only on expert advice, in the herb editor.', color: C.rose, ink: C.roseInk, icon: Icons.block_rounded)),
        _label('Names in other languages (optional)'),
        for (final l in kLanguages.keys.where((l) => l != 'en'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextFormField(initialValue: _b.names[l] ?? '', onChanged: (v) => _b.names = {..._b.names, l: v.trim()}, decoration: InputDecoration(labelText: kLanguageEnglishNames[l])),
          ),
        _label('Suitable for'),
        chips<String>(kFocuses.map((f) => f.id), _b.focus, (f) => focusById(f).title),
        _label('Food timing'),
        ChoiceChips<String>(options: const ['before', 'after'], selected: (f) => _b.food == f, label: (f) => f == 'before' ? 'Before food' : 'After food', onTap: (f) => setState(() {
          _b.food = f;
          if (_b.home != null && _b.home!.isBefore != (f == 'before')) _b.home = MealTimeX.of(_b.home!.period, f == 'before');
        })),
        _label('Recommended at (one timing)'),
        ChoiceChips<MealTime>(options: MealTime.values.where((m) => _b.food == 'any' || m.isBefore == (_b.food == 'before')).toList(), selected: (m) => _b.home == m, label: (m) => trFor('en', m.key), onTap: (m) => setState(() => _b.home = _b.home == m ? null : m)),
        const SizedBox(height: 10),
        TextField(controller: _gap, keyboardType: TextInputType.number, inputFormatters: number, decoration: const InputDecoration(labelText: 'Minutes between the cup and the meal')),
        _label('Only for these meals (none selected = any meal)'),
        ChoiceChips<int>(
          options: const [0, 1, 2],
          selected: (p) => _b.meals.any((m) => m.period == p),
          label: (p) => const ['Breakfast', 'Lunch', 'Dinner'][p],
          onTap: (p) => setState(() {
            _b.meals = _b.meals.any((m) => m.period == p)
                ? _b.meals.where((m) => m.period != p).toList()
                : [..._b.meals, MealTimeX.of(p, true), MealTimeX.of(p, false)];
          }),
        ),
        _label('Never include for customers who answered'),
        chips<String>(kConditions.keys, _b.cautions, (c) => kConditions[c]!),
        _label('Availability'),
        _toggle('Locally available', 'Shown in the top priority list', _b.local, (v) => setState(() => _b.local = v)),
        _toggle('Available now', 'Off shows it as unavailable and it cannot be added to a box', _b.available, (v) async {
          if (v && blocked.isNotEmpty && !await confirm(context, 'Safety block', '${blocked.map((h) => h.name).join(', ')} is excluded from plans for safety. Making this available will not schedule it until an expert clears that herb in the herb editor.', yes: 'I understand')) return;
          setState(() => _b.available = v);
        }),
        _toggle('In use', 'Off hides it from customers completely', _b.active, (v) => setState(() => _b.active = v)),
        _toggle('Expert approved', 'Only after a qualified expert reviews herbs, quantity, timing and cautions', _b.approved, (v) async {
          if (v && !await confirm(context, 'Confirm expert approval', 'Turn this on only if a qualified practitioner has reviewed and approved this exact blend, its quantity, timing, cautions and the concerns ticked above. Approved blends can be matched to medical concerns.', yes: 'It was approved')) return;
          setState(() => _b.approved = v);
        }),
        Row(children: [
          Expanded(child: TextField(controller: _stock, keyboardType: TextInputType.number, inputFormatters: number, decoration: const InputDecoration(labelText: 'Sachets in stock'))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: _grams, decoration: const InputDecoration(labelText: 'Powder per sachet'))),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: _water, keyboardType: TextInputType.number, inputFormatters: number, decoration: const InputDecoration(labelText: 'Water (ml)'))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: _rest, keyboardType: TextInputType.number, inputFormatters: number, decoration: const InputDecoration(labelText: 'Rest (minutes)'))),
        ]),
        const SizedBox(height: 10),
        TextField(controller: _note, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Description')),
      ],
    );
  }
}

class HerbPicker extends StatefulWidget {
  const HerbPicker({super.key, required this.initial});
  final List<String> initial;
  @override
  State<HerbPicker> createState() => _HerbPickerState();
}

class _HerbPickerState extends State<HerbPicker> {
  late final List<String> _chosen = [...widget.initial];
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = s.herbs.where((h) => h.matches(_q)).toList();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          const Header(title: 'Choose herbs'),
          Padding(padding: const EdgeInsets.symmetric(horizontal: kPad), child: TextField(onChanged: (v) => setState(() => _q = v), decoration: const InputDecoration(hintText: 'Search herbs', prefixIcon: Icon(Icons.search_rounded)))),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) {
                final h = list[i];
                final on = _chosen.contains(h.id);
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: kPad),
                  leading: Photo(h.image, width: 46, height: 46, radius: 12, cacheWidth: 150),
                  title: Text(h.name, style: ts(14, w8)),
                  subtitle: Text(s.excludedHerbs.contains(h.id) ? 'Excluded from plans for safety' : h.botanical, style: ts(11.5, w5, s.excludedHerbs.contains(h.id) ? C.roseInk : C.muted)),
                  trailing: Icon(on ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded, color: on ? C.green : C.muted),
                  onTap: () => setState(() => on ? _chosen.remove(h.id) : _chosen.add(h.id)),
                );
              },
            ),
          ),
        ]),
      ),
      bottomNavigationBar: BottomBar(child: PrimaryButton('Use ${_chosen.length} herbs', onTap: () => Navigator.pop(context, _chosen))),
    );
  }
}

// ---------------------------------------------------------------- herbs

class AdminHerbs extends StatefulWidget {
  const AdminHerbs({super.key});
  @override
  State<AdminHerbs> createState() => _AdminHerbsState();
}

class _AdminHerbsState extends State<AdminHerbs> {
  String _q = '';
  bool _noPhoto = false;
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = s.herbs.where((h) => h.matches(_q) && (!_noPhoto || h.photos.isEmpty)).toList();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          const Header(title: 'Herbs'),
          Padding(padding: const EdgeInsets.symmetric(horizontal: kPad), child: TextField(onChanged: (v) => setState(() => _q = v), decoration: const InputDecoration(hintText: 'Search herbs', prefixIcon: Icon(Icons.search_rounded)))),
          Padding(
            padding: const EdgeInsets.fromLTRB(kPad, 8, kPad, 4),
            child: Row(children: [FilterChip(label: Text('Missing photo (${s.herbs.where((h) => h.photos.isEmpty).length})', style: ts(12, w7)), selected: _noPhoto, onSelected: (v) => setState(() => _noPhoto = v)), const Spacer(), Text('${list.length} shown', style: ts(12, w6, C.muted))]),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) {
                final h = list[i];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: kPad),
                  leading: Photo(h.image, width: 50, height: 50, radius: 12, cacheWidth: 160),
                  title: Text(h.name, style: ts(14, w8)),
                  subtitle: Text('${h.botanical} · ${h.photos.length} photos${h.custom ? ' · added by you' : ''}', style: ts(11.5, w5, C.muted)),
                  trailing: const Icon(Icons.edit_outlined, size: 19),
                  onTap: () => push(context, HerbEditor(herbId: h.id)),
                );
              },
            ),
          ),
        ]),
      ),
      bottomNavigationBar: BottomBar(child: PrimaryButton('Add new herb', icon: Icons.add_rounded, onTap: () => push(context, const HerbEditor()))),
    );
  }
}

class HerbEditor extends StatefulWidget {
  const HerbEditor({super.key, this.herbId});
  final String? herbId;
  @override
  State<HerbEditor> createState() => _HerbEditorState();
}

class _HerbEditorState extends State<HerbEditor> {
  late final AppState _s = AppScope.read(context);
  late final Herb? _old = widget.herbId == null ? null : _s.herb(widget.herbId!);
  late final Herb _h = _old == null ? Herb(id: 'h_${DateTime.now().millisecondsSinceEpoch}', name: '', custom: true, parts: [], categories: [], photos: []) : Herb.fromJson(_old.toJson());
  final Map<String, TextEditingController> _f = {};

  TextEditingController _c(String key, String initial) => _f.putIfAbsent(key, () => TextEditingController(text: initial));

  @override
  void dispose() {
    for (final c in _f.values) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _field(String key, String label, String initial, {int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(controller: _c(key, initial), minLines: lines, maxLines: lines == 1 ? 1 : lines + 4, onChanged: (_) => setState(() {}), decoration: InputDecoration(labelText: label, alignLabelWithHint: true)),
      );

  Future<void> _addPhoto(ImageSource src) async {
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 1400, imageQuality: 80);
      if (x == null) return;
      final saved = await keepImage(x.path, 'herb');
      if (!mounted) return;
      setState(() {
        _h.photos = [..._h.photos, HerbPhoto(file: saved, label: 'Added by admin', credit: 'Your photo', provider: 'This phone')];
        if (_h.photos.length == 1) _h.thumb = saved;
      });
    } catch (_) {
      if (mounted) toast(context, 'Could not add the photo.');
    }
  }

  String _v(String key, String fallback) => _f[key]?.text.trim() ?? fallback;

  void _save() {
    _h
      ..name = _v('name', _h.name)
      ..botanical = _v('botanical', _h.botanical)
      ..family = _v('family', _h.family)
      ..aka = _v('aka', _h.aka)
      ..description = _v('description', _h.description)
      ..traditional = _v('traditional', _h.traditional)
      ..studied = _v('studied', _h.studied)
      ..nutrition = _v('nutrition', _h.nutrition)
      ..preparation = _v('preparation', _h.preparation)
      ..dosage = _v('dosage', _h.dosage)
      ..timing = _v('timing', _h.timing)
      ..duration = _v('duration', _h.duration)
      ..safety = _v('safety', _h.safety.join('\n')).split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    _h.names = {
      for (final l in kLanguages.keys.where((l) => l != 'en'))
        if (_v('name_$l', _h.names[l] ?? '').isNotEmpty) l: _v('name_$l', _h.names[l] ?? '')
    };
    _s.saveHerb(_h);
    Navigator.pop(context);
    toast(context, 'Herb saved on this phone');
  }

  @override
  Widget build(BuildContext context) {
    final name = _v('name', _h.name);
    void flip(List<String> list, String v) => setState(() {
          if (!list.remove(v)) list.add(v);
        });
    return AppPage(
      title: _old == null ? 'New herb' : 'Edit herb',
      actions: [
        if (_old != null)
          IconBox(Icons.delete_outline_rounded, iconColor: C.roseInk, tooltip: 'Delete herb', onTap: () async {
            if (await confirm(context, 'Delete ${_old.name}?', 'Kashayam using this herb will be switched off.', yes: 'Delete', danger: true) && context.mounted) {
              _s.deleteHerb(_old.id);
              Navigator.pop(context);
            }
          }),
      ],
      bottom: PrimaryButton('Save herb', onTap: name.isNotEmpty ? _save : null),
      children: [
        _label('Photos (first photo is the cover)'),
        SizedBox(
          height: 96,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (var i = 0; i < _h.photos.length; i++)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Stack(children: [
                  GestureDetector(
                    onTap: () => setState(() {
                      final p = _h.photos.removeAt(i);
                      _h.photos.insert(0, p);
                      _h.thumb = p.file;
                    }),
                    child: Photo(_h.photos[i].file, width: 96, height: 96, cacheWidth: 300),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _h.photos.removeAt(i);
                        _h.thumb = _h.photos.isEmpty ? '' : _h.photos.first.file;
                      }),
                      child: const CircleAvatar(radius: 12, backgroundColor: Colors.white, child: Icon(Icons.close_rounded, size: 15, color: C.roseInk)),
                    ),
                  ),
                  if (i == 0) const Positioned(left: 4, bottom: 4, child: Pill('Cover', color: Colors.white, size: 9.5)),
                ]),
              ),
            IconBox(Icons.photo_camera_outlined, size: 96, tooltip: 'Take photo', onTap: () => _addPhoto(ImageSource.camera)),
            const SizedBox(width: 10),
            IconBox(Icons.photo_library_outlined, size: 96, tooltip: 'From gallery', onTap: () => _addPhoto(ImageSource.gallery)),
          ]),
        ),
        const SizedBox(height: 6),
        Text('Tap a photo to make it the cover. Use only photos you took or have permission to use.', style: ts(11.5, w5, C.muted)),
        _label('Names'),
        _field('name', 'English name *', _h.name),
        _field('botanical', 'Botanical name', _h.botanical),
        _field('family', 'Botanical family', _h.family),
        _field('aka', 'Other names (used for search)', _h.aka),
        for (final l in kLanguages.keys.where((l) => l != 'en')) _field('name_$l', '${kLanguageEnglishNames[l]} name', _h.names[l] ?? ''),
        _label('Parts used'),
        ChoiceChips<String>(options: kParts.keys.toList(), selected: _h.parts.contains, label: (p) => kParts[p]!, onTap: (p) => flip(_h.parts, p)),
        _label('Categories'),
        ChoiceChips<String>(options: kCategories.keys.toList(), selected: _h.categories.contains, label: (c) => kCategories[c]!, onTap: (c) => flip(_h.categories, c)),
        _label('Information'),
        _field('description', 'About this plant', _h.description, lines: 3),
        _field('traditional', 'Traditional uses', _h.traditional, lines: 2),
        _field('studied', 'Research evidence (say human, animal or lab)', _h.studied, lines: 2),
        _field('nutrition', 'Nutrition', _h.nutrition, lines: 2),
        _field('preparation', 'Preparation', _h.preparation, lines: 2),
        const NoteCard('Enter an amount, timing or duration only if an authoritative source supports it for this exact plant part and preparation. Leave blank to show “No established safe general dosage or duration is available”.', color: C.butter, ink: C.butterInk),
        const SizedBox(height: 10),
        _field('dosage', 'Amount', _h.dosage),
        _field('timing', 'Best time (e.g. morning, evening)', _h.timing),
        _field('duration', 'Duration', _h.duration),
        _field('safety', 'Safety warnings (one per line)', _h.safety.join('\n'), lines: 3),
        _label('Product research'),
        _toggle('Show in research catalogue', 'Ingredient being evaluated for a product', _h.research, (v) => setState(() => _h.research = v)),
        if (_h.research)
          ChoiceChips<String>(options: kResearchStatus.keys.toList(), selected: (k) => (_h.status.isEmpty ? 'research' : _h.status) == k, label: (k) => kResearchStatus[k]!, onTap: (k) => setState(() => _h.status = k)),
        const SizedBox(height: 10),
        _toggle('Used in a Kashayam product', 'Shown on the herb page', _h.usedInProduct, (v) => setState(() => _h.usedInProduct = v)),
        _toggle('Show warning badge', 'Highlights important safety risks', _h.highRisk, (v) => setState(() => _h.highRisk = v)),
        _toggle('Exclude from automatic plans', 'Blends containing it are never scheduled', _h.planExcluded, (v) async {
          if (!v && !await confirm(context, 'Allow in plans?', 'Only do this if a qualified expert has confirmed it is suitable to drink in your blend.', yes: 'Expert confirmed')) return;
          setState(() => _h.planExcluded = v);
        }),
        const SizedBox(height: 8),
        if (_old != null) SoftButton('Preview herb page', icon: Icons.visibility_outlined, onTap: () => push(context, HerbDetailScreen(herbId: _old.id))),
      ],
    );
  }
}

// ---------------------------------------------------------------- stock, orders, plans, reports

class AdminStock extends StatelessWidget {
  const AdminStock({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final waiting = s.subs.where((x) => x.stage < 3).toList();
    final need = <String, int>{};
    for (final sub in waiting) {
      ScheduleEngine.boxContents(sub.weeks, sub.days).forEach((k, v) => need[k] = (need[k] ?? 0) + v);
    }
    final list = [...s.blends]..sort((a, b) => a.stock.compareTo(b.stock));
    return AppPage(title: 'Stock & requirements', children: [
      NoteCard('Stock is reduced automatically when an order is placed. ${waiting.length} order(s) are waiting to be dispatched. Below 30 sachets counts as low.', color: C.mint, ink: C.green),
      const SizedBox(height: 12),
      for (final b in list)
        AppCard(
          margin: const EdgeInsets.only(bottom: 8),
          radius: 18,
          shadow: false,
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            Photo(s.blendImage(b), width: 48, height: 48, radius: 12, cacheWidth: 150),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b.name, style: ts(13, w8)), Text('To pack: ${need[b.id] ?? 0}${b.stock < 0 ? ' · short by ${-b.stock}' : ''}', style: ts(11.5, w5, b.stock < 0 ? C.roseInk : C.muted))])),
            Pill('${b.stock}', size: 13, color: b.stock < 30 ? C.rose : C.mint, textColor: b.stock < 30 ? C.roseInk : C.green),
            const SizedBox(width: 6),
            IconBox(Icons.add_rounded, size: 38, color: C.mint, iconColor: C.green, tooltip: 'Add 100 sachets', onTap: () {
              b.stock += 100;
              s.save();
            }),
          ]),
        ),
      Text('+ adds 100 sachets. Edit a blend to set an exact number.', style: ts(11.5, w5, C.muted)),
    ]);
  }
}

class AdminOrders extends StatelessWidget {
  const AdminOrders({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(title: 'Orders & dispatch', children: [
      if (s.subs.isEmpty) const NoteCard('No orders yet.', color: C.mint, ink: C.green),
      for (final sub in s.subs)
        AppCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${sub.id} · ${sub.address.name}', style: ts(14.5, w8)),
            Text('${sub.planName} · ${sub.totalServings} sachets · ${rupees(sub.amount)}\n${sub.address.full}\nActivation code ${sub.code} · ${sub.startDate == null ? 'not activated' : 'starts ${fmtDate(sub.startDate!)}'}', style: ts(12, w5, C.muted, 1.5)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(14)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: sub.stage,
                  items: [for (var i = 0; i < kOrderStages.length; i++) DropdownMenuItem(value: i, child: Text(kOrderStages[i], style: ts(13.5, w7)))],
                  onChanged: sub.startDate != null ? null : (v) => s.setOrderStage(sub, v!),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text('Pack list: ${ScheduleEngine.boxContents(sub.weeks, sub.days).entries.map((e) => '${s.blend(e.key)?.name ?? e.key} × ${e.value}').join(', ')}', style: ts(12, w6, C.ink, 1.5)),
          ]),
        ),
    ]);
  }
}

class AdminPlans extends StatelessWidget {
  const AdminPlans({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(title: 'Plans, prices & rotation', children: [
      for (final p in s.plans)
        AppCard(
          margin: const EdgeInsets.only(bottom: 10),
          radius: 20,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${p.name} · ${p.days} days', style: ts(14.5, w8)),
            const SizedBox(height: 10),
            Row(children: [
              for (final cups in [2, 3]) ...[
                if (cups == 3) const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    initialValue: '${p.price(cups)}',
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                    decoration: InputDecoration(labelText: '$cups cups (₹)'),
                    onChanged: (v) {
                      final n = int.tryParse(v);
                      if (n == null || n <= 0) return;
                      if (cups == 2) {
                        p.price2 = n;
                      } else {
                        p.price3 = n;
                      }
                      s.save();
                    },
                  ),
                ),
              ]
            ]),
          ]),
        ),
      const SectionTitle('Rotation rule: weeks before a herb may return'),
      ChoiceChips<int>(
        options: const [2, 3, 4, 6],
        selected: (g) => s.gapWeeks == g,
        label: (g) => '$g weeks',
        onTap: (g) {
          s.gapWeeks = g;
          s.save();
        },
      ),
      const SizedBox(height: 10),
      const NoteCard('This is a variety rule you control. Longer gaps need more blends. It applies to new orders.'),
    ]);
  }
}

class AdminTickets extends StatelessWidget {
  const AdminTickets({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return AppPage(title: 'Reports & feedback', children: [
      const SectionTitle('Box and safety reports', padding: EdgeInsets.only(bottom: 10)),
      if (s.tickets.isEmpty) Text('No reports.', style: ts(13, w5, C.muted)),
      for (final t in s.tickets)
        AppCard(
          margin: const EdgeInsets.only(bottom: 10),
          radius: 20,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Text('${t.id} · ${t.category}', style: ts(13.5, w8))), Switch(value: t.resolved, onChanged: (v) {
              t.resolved = v;
              s.save();
            })]),
            Text('Order ${t.orderId} · ${fmtDate(t.at)}${t.detail.isEmpty ? '' : '\n${t.detail}'}', style: ts(12.5, w5, C.muted, 1.5)),
            if (t.photo.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Photo(t.photo, width: 120, height: 120)),
          ]),
        ),
      const SectionTitle('Customer feedback'),
      if (s.feedback.isEmpty) Text('No feedback yet.', style: ts(13, w5, C.muted)),
      for (final f in s.feedback.reversed)
        AppCard(margin: const EdgeInsets.only(bottom: 10), radius: 20, child: Text('${(f['stars'] as Map).entries.map((e) => '${e.key} ${e.value}★').join(' · ')}${(f['text'] ?? '') == '' ? '' : '\n“${f['text']}”'}', style: ts(12.5, w6, C.ink, 1.6))),
    ]);
  }
}

class AdminCustomers extends StatelessWidget {
  const AdminCustomers({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.profile;
    return AppPage(title: 'Customers', children: [
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.name.isEmpty ? 'No profile yet' : p.name, style: ts(17, w8)),
          const SizedBox(height: 6),
          Text('Phone: ${p.phone.isEmpty ? '—' : '+91 ${p.phone}'}\nAge: ${p.age.isEmpty ? '—' : p.age} · ${p.gender.isEmpty ? '—' : p.gender} · ${p.diet.isEmpty ? '—' : p.diet}\nFocus: ${s.focus.map((f) => focusById(f).title).join(', ')}\nSafety answers: ${s.conditions.isEmpty ? 'none ticked' : s.conditions.map((c) => kConditions[c]).join('; ')}\nOrders: ${s.subs.length} · Activated: ${s.subs.where((x) => x.startDate != null).length}', style: ts(13, w5, C.ink, 1.7)),
        ]),
      ),
      const SizedBox(height: 12),
      const NoteCard('A list of all customers needs the server and database. Health answers are sensitive personal data and must be protected there.'),
    ]);
  }
}

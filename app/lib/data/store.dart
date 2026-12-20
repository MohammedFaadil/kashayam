import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/i18n.dart';
import '../models/models.dart';
import '../services/notifications.dart';
import '../services/schedule_engine.dart';
import 'seed_blends.dart';
import 'test_account.dart' show kTestPhone, kTestPhoto;

/// Where app data is kept. A server-backed implementation can replace the on-phone one.
abstract class Storage {
  Future<String?> read();
  Future<void> write(String data);
  Future<void> clear();
}

class PhoneStorage implements Storage {
  static const _key = 'kashayam_data_v1';
  @override
  Future<String?> read() async => (await SharedPreferences.getInstance()).getString(_key);
  @override
  Future<void> write(String data) async => (await SharedPreferences.getInstance()).setString(_key, data);
  @override
  Future<void> clear() async => (await SharedPreferences.getInstance()).remove(_key);
}

class MemoryStorage implements Storage {
  String? data;
  @override
  Future<String?> read() async => data;
  @override
  Future<void> write(String d) async => data = d;
  @override
  Future<void> clear() async => data = null;
}

/// Raise when the built-in Kashayam catalogue changes, so phones with saved data pick it up.
const kCatalogueVersion = 3;

class AppState extends ChangeNotifier {
  AppState(this.storage);
  final Storage storage;

  List<Herb> _bundled = [];
  Map<String, Herb> herbEdits = {}; // admin edits and admin-created herbs
  Set<String> deletedHerbs = {};
  List<Herb> herbs = [];
  Map<String, Herb> _byId = {};

  List<Blend> blends = seedBlends();
  Set<String> deletedBlends = {};
  List<PlanOption> plans = defaultPlans();
  int gapWeeks = 4;
  String adminPin = '';

  String lang = 'en';
  bool onboarded = false;
  bool safetyReviewed = false; // a box is only planned after the safety questions are answered

  /// Rounded count such as "120+", so screens never show an exact herb number.
  String get herbCountLabel => herbs.length > 10 ? '${((herbs.length - 1) ~/ 10) * 10}+' : 'many';
  UserProfile profile = UserProfile();
  Set<String> focus = {'general'};
  Set<String> conditions = {};
  List<CupSlot> slots = [CupSlot(MealTime.beforeBreakfast), CupSlot(MealTime.afterLunch), CupSlot(MealTime.beforeDinner)];
  bool customBox = false;
  String planDraft = 'monthly'; // the plan being built, which decides how many weeks a box has
  Map<int, List<String>> picks = {}; // chosen blend ids by MealTime index
  bool remindersOn = false;
  int snoozeMinutes = 15;
  bool sound = true, vibration = true;
  bool exactReminders = false, followUp = true, planAlerts = true;

  /// Who is signed in on this phone: their mobile number, 'guest', or '' when logged out.
  String account = '';
  Map<String, Json> accounts = {}; // saved data of everyone who is not signed in right now
  bool get loggedIn => account.isNotEmpty;

  List<Address> addresses = [];
  List<Subscription> subs = [];
  Map<String, CheckIn> checkins = {}; // "subId|dayIndex|slot"
  List<Note> notes = [];
  List<Ticket> tickets = [];
  List<Json> feedback = [];
  List<String> family = [];
  int points = 0;
  Set<String> favourites = {};

  String t(String key) => trFor(lang, key);

  // ------------------------------------------------------------ load / save

  Future<void> load({List<Herb>? herbsOverride}) async {
    _bundled = herbsOverride ?? await _loadBundledHerbs();
    final raw = await storage.read();
    if (raw != null) {
      try {
        _restore(jsonDecode(raw) as Json);
      } catch (e) {
        debugPrint('Saved data could not be read: $e');
      }
    }
    _rebuildHerbs();
  }

  Future<List<Herb>> _loadBundledHerbs() async {
    try {
      final s = await rootBundle.loadString('assets/data/herbs.json');
      return (jsonDecode(s) as List).map((e) => Herb.fromJson(Map<String, dynamic>.from(e))).toList();
    } catch (e) {
      debugPrint('Herb catalogue missing: $e');
      return [];
    }
  }

  void _rebuildHerbs() {
    final map = {for (final h in _bundled) h.id: h};
    for (final edit in herbEdits.values) {
      final base = map[edit.id];
      if (base != null) {
        if (edit.studied.isEmpty) edit.studied = base.studied;
        if (edit.nutrition.isEmpty) edit.nutrition = base.nutrition;
        if (edit.preparation.isEmpty) edit.preparation = base.preparation;
        if (edit.dosage.isEmpty) edit.dosage = base.dosage;
        if (edit.timing.isEmpty) edit.timing = base.timing;
        if (edit.duration.isEmpty) edit.duration = base.duration;
      }
      map[edit.id] = edit;
    }
    deletedHerbs.forEach(map.remove);
    // herbs with photos first, everyday foods after them, and anything without a photo at the very end
    int tier(Herb h) => h.photos.isEmpty ? 2 : (h.isEverydayFood ? 1 : 0);
    herbs = map.values.toList()..sort((a, b) => tier(a) != tier(b) ? tier(a) - tier(b) : a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _byId = map;
  }

  void _restore(Json j) {
    accounts = ((j['accounts'] ?? {}) as Map).map((k, v) => MapEntry('$k', Map<String, dynamic>.from(v)));
    List<T> list<T>(String k, T Function(Json) f) => ((j[k] ?? []) as List).map((e) => f(Map<String, dynamic>.from(e))).toList();
    herbEdits = {for (final h in list('herbEdits', Herb.fromJson)) h.id: h};
    deletedHerbs = {...((j['deletedHerbs'] ?? []) as List).cast<String>()};
    deletedBlends = {...((j['deletedBlends'] ?? []) as List).cast<String>()};
    if (j['blends'] != null) {
      blends = list('blends', Blend.fromJson);
      if ((j['catalogue'] ?? 1) < kCatalogueVersion) _upgradeCatalogue();
    }
    customBox = j['customBox'] ?? false;
    planDraft = j['planDraft'] ?? 'monthly';
    picks = ((j['picks'] ?? {}) as Map).map((k, v) => MapEntry(int.parse('$k'), (v as List).cast<String>().toList()));
    if (j['plans'] != null) plans = list('plans', PlanOption.fromJson);
    gapWeeks = j['gapWeeks'] ?? 4;
    adminPin = j['adminPin'] ?? '';
    _restorePersonal(j);
    account = j['account'] ?? (onboarded ? (profile.phone.isEmpty ? 'guest' : profile.phone) : '');
  }

  /// Renames the team test account on phones that saved it under its earlier name.
  void _renameTestAccount() {
    if (profile.phone != '9000012345' || profile.name != 'Arjun Kumar') return;
    profile.name = 'Abu Bakkar';
    for (final a in [...addresses, ...subs.map((x) => x.address)]) {
      if (a.name == 'Arjun Kumar') a.name = 'Abu Bakkar';
    }
  }

  /// Everything that belongs to one person. Missing keys give a fresh account.
  void _restorePersonal(Json j) {
    List<T> list<T>(String k, T Function(Json) f) => ((j[k] ?? []) as List).map((e) => f(Map<String, dynamic>.from(e))).toList();
    safetyReviewed = false;
    profile = UserProfile();
    slots = _defaultSlots();
    lang = j['lang'] ?? 'en';
    onboarded = j['onboarded'] ?? false;
    safetyReviewed = j['safetyReviewed'] ?? false;
    if (j['profile'] != null) profile = UserProfile.fromJson(Map<String, dynamic>.from(j['profile']));
    focus = {...((j['focus'] ?? ['general']) as List).cast<String>()};
    conditions = {...((j['conditions'] ?? []) as List).cast<String>()};
    if (j['slots'] != null) slots = list('slots', CupSlot.fromJson);
    // one cup per meal: older saved choices with two cups at one meal are reset
    if (slots.map((c) => c.meal.period).toSet().length != slots.length) {
      slots = [CupSlot(MealTime.beforeBreakfast), CupSlot(MealTime.afterLunch), CupSlot(MealTime.beforeDinner)];
    }
    remindersOn = j['remindersOn'] ?? false;
    snoozeMinutes = j['snooze'] ?? 15;
    sound = j['sound'] ?? true;
    vibration = j['vibration'] ?? true;
    exactReminders = j['exact'] ?? false;
    followUp = j['followUp'] ?? true;
    planAlerts = j['planAlerts'] ?? true;
    addresses = list('addresses', Address.fromJson);
    subs = list('subs', Subscription.fromJson);
    checkins = ((j['checkins'] ?? {}) as Map).map((k, v) => MapEntry('$k', CheckIn.fromJson(Map<String, dynamic>.from(v))));
    notes = list('notes', Note.fromJson);
    tickets = list('tickets', Ticket.fromJson);
    feedback = list('feedback', (m) => m);
    family = ((j['family'] ?? []) as List).cast<String>();
    points = j['points'] ?? 0;
    favourites = {...((j['favourites'] ?? []) as List).cast<String>()};
    _renameTestAccount();
    // a test account saved before it had a picture gets one too
    if (profile.phone == kTestPhone && profile.photo.isEmpty) profile.photo = kTestPhoto;
  }

  Json _snapshot() => {
        'herbEdits': herbEdits.values.map((h) => h.toJson()).toList(),
        'deletedHerbs': deletedHerbs.toList(),
        'catalogue': kCatalogueVersion,
        'blends': blends.map((b) => b.toJson()).toList(),
        'deletedBlends': deletedBlends.toList(),
        'plans': plans.map((p) => p.toJson()).toList(),
        'gapWeeks': gapWeeks, 'adminPin': adminPin, 'lang': lang, 'onboarded': onboarded, 'safetyReviewed': safetyReviewed, 'customBox': customBox, 'planDraft': planDraft, 'picks': picks.map((k, v) => MapEntry('$k', v)),
        'profile': profile.toJson(), 'focus': focus.toList(), 'conditions': conditions.toList(),
        'slots': slots.map((s) => s.toJson()).toList(),
        'remindersOn': remindersOn, 'snooze': snoozeMinutes, 'sound': sound, 'vibration': vibration,
        'exact': exactReminders, 'followUp': followUp, 'planAlerts': planAlerts,
        'account': account, 'accounts': accounts,
        'addresses': addresses.map((a) => a.toJson()).toList(),
        'subs': subs.map((s) => s.toJson()).toList(),
        'checkins': checkins.map((k, v) => MapEntry(k, v.toJson())),
        'notes': notes.map((n) => n.toJson()).toList(),
        'tickets': tickets.map((t) => t.toJson()).toList(),
        'feedback': feedback, 'family': family, 'points': points, 'favourites': favourites.toList(),
      };

  Future<void> _writes = Future.value();

  void save({bool reschedule = false}) {
    notifyListeners();
    final data = jsonEncode(_snapshot());
    _writes = _writes.then((_) => storage.write(data)).catchError((Object e) => debugPrint('Save failed: $e'));
    if (reschedule) rescheduleReminders();
  }

  Future<void> resetAll() async {
    await _writes;
    await storage.clear();
    await Notifications.instance.cancelAll();
    account = '';
    accounts = {};
    exactReminders = false;
    followUp = true;
    planAlerts = true;
    herbEdits = {};
    deletedHerbs = {};
    blends = seedBlends();
    deletedBlends = {};
    plans = defaultPlans();
    gapWeeks = 4;
    adminPin = '';
    lang = 'en';
    onboarded = false;
    safetyReviewed = false;
    customBox = false;
    planDraft = 'monthly';
    picks = {};
    profile = UserProfile();
    focus = {'general'};
    conditions = {};
    slots = [CupSlot(MealTime.beforeBreakfast), CupSlot(MealTime.afterLunch), CupSlot(MealTime.beforeDinner)];
    remindersOn = false;
    addresses = [];
    subs = [];
    checkins = {};
    notes = [];
    tickets = [];
    feedback = [];
    family = [];
    points = 0;
    favourites = {};
    _rebuildHerbs();
    notifyListeners();
  }

  /// Built-in Kashayam take their new definition but keep stock, availability and on/off switches.
  /// Kashayam the admin created stay as they are.
  void _upgradeCatalogue() {
    final saved = {for (final b in blends) b.id: b};
    final seeds = seedBlends();
    final seedIds = seeds.map((b) => b.id).toSet();
    for (final fresh in seeds) {
      final old = saved[fresh.id];
      if (old != null) {
        fresh
          ..stock = old.stock
          ..active = old.active
          ..available = old.available && fresh.available;
      }
    }
    blends = [
      ...seeds.where((b) => !deletedBlends.contains(b.id)),
      ...saved.values.where((b) => !seedIds.contains(b.id)),
    ];
  }

  // ------------------------------------------------------------ accounts

  static List<CupSlot> _defaultSlots() => [CupSlot(MealTime.beforeBreakfast), CupSlot(MealTime.afterLunch), CupSlot(MealTime.beforeDinner)];

  static const _personalKeys = [
    'lang', 'onboarded', 'safetyReviewed', 'customBox', 'planDraft', 'picks', 'profile', 'focus', 'conditions', 'slots', 'remindersOn', 'snooze', 'sound', 'vibration',
    'exact', 'followUp', 'planAlerts', 'addresses', 'subs', 'checkins', 'notes', 'tickets', 'feedback', 'family', 'points', 'favourites',
  ];

  Json _personalSnapshot() {
    final all = _snapshot();
    return {for (final k in _personalKeys) k: all[k]};
  }

  /// Signs in with a phone number. Returns true when this person has used the app on this phone before.
  bool login(String phone) {
    final keepLang = lang;
    if (account.isNotEmpty && account != phone) accounts[account] = jsonDecode(jsonEncode(_personalSnapshot())) as Json;
    if (account != phone) {
      final saved = accounts.remove(phone);
      _restorePersonal(saved ?? <String, dynamic>{'lang': keepLang});
      account = phone;
    }
    if (phone != 'guest') profile.phone = phone;
    final returning = profile.name.trim().isNotEmpty || subs.isNotEmpty;
    save(reschedule: true);
    return returning;
  }

  /// Signs the current person out. Their data stays on this phone, private to their number.
  Future<void> logout() async {
    if (account.isEmpty) return;
    final keepLang = lang;
    accounts[account] = jsonDecode(jsonEncode(_personalSnapshot())) as Json;
    account = '';
    _restorePersonal(<String, dynamic>{'lang': keepLang});
    save();
    await Notifications.instance.cancelAll();
  }

  // ------------------------------------------------------------ herbs and blends

  Herb? herb(String id) => _byId[id];
  Blend? blend(String? id) {
    for (final b in blends) {
      if (b.id == id) return b;
    }
    return null;
  }

  String herbName(String id) => herb(id)?.label(lang) ?? id;

  /// Blend name in the chosen language. English keeps the stored name.
  String blendName(Blend b) {
    if (lang == 'en') return b.name;
    final custom = b.names[lang];
    if (custom != null && custom.isNotEmpty) return custom;
    final parts = b.herbIds.map(herbName).join(' + ');
    final word = const {'hi': 'काढ़ा', 'ta': 'கஷாயம்', 'te': 'కషాయం', 'kn': 'ಕಷಾಯ'}[lang] ?? 'Kashayam';
    return '$parts $word';
  }

  String blendImage(Blend b) => b.herbIds.map((i) => herb(i)?.image ?? '').firstWhere((s) => s.isNotEmpty, orElse: () => '');
  String herbImage(String id) => herb(id)?.image ?? '';

  /// Priority list: locally available blends first, then admin rank.
  List<Blend> get rankedBlends => blends.where((b) => b.active).toList()
    ..sort((a, b) => a.available != b.available ? (a.available ? -1 : 1) : (a.local != b.local ? (a.local ? -1 : 1) : a.priority.compareTo(b.priority)));

  Set<String> get excludedHerbs => herbs.where((h) => h.planExcluded || h.status == 'notSuitable').map((h) => h.id).toSet();

  void saveHerb(Herb h) {
    herbEdits[h.id] = h;
    deletedHerbs.remove(h.id);
    _rebuildHerbs();
    save();
  }

  void deleteHerb(String id) {
    herbEdits.remove(id);
    deletedHerbs.add(id);
    for (final b in blends) {
      if (b.herbIds.contains(id)) b.active = false;
    }
    _rebuildHerbs();
    save();
  }

  void toggleFavourite(String id) {
    if (!favourites.remove(id)) favourites.add(id);
    save();
  }

  void saveBlend(Blend b) {
    final i = blends.indexWhere((x) => x.id == b.id);
    if (i < 0) {
      blends.add(b);
    } else {
      blends[i] = b;
    }
    save();
  }

  void deleteBlend(String id) {
    blends.removeWhere((b) => b.id == id);
    deletedBlends.add(id);
    save();
  }

  /// Saves a new priority order, highest first.
  void reorderBlends(List<Blend> ordered) {
    for (var i = 0; i < ordered.length; i++) {
      ordered[i].priority = i + 1;
    }
    save();
  }

  // ------------------------------------------------------------ choosing your own box

  static int weeksIn(int days) => (days / 7).ceil();
  PlanOption get draftPlan => plans.firstWhere((p) => p.id == planDraft, orElse: () => plans[plans.length > 1 ? 1 : 0]);

  List<Blend> _safe() => ScheduleEngine.safeBlends(rankedBlends, conditions, excludedHerbs, focus);
  bool isSafe(Blend b) => ScheduleEngine.safeBlends([b], conditions, excludedHerbs, focus).isNotEmpty;

  /// True when the safety answers (possibly changed after ordering) now rule this blend out.
  bool conflicts(Blend? b) {
    if (conditions.intersection(kBlockingConditions).isNotEmpty) return true;
    return b != null && b.cautions.any(ScheduleEngine.cautionsFor(conditions, focus).contains);
  }

  /// Whether any cup from today onward in a box clashes with the current safety answers.
  bool boxConflicts(Subscription sub) {
    final from = sub.startDate == null ? 0 : ((sub.dayIndex(DateTime.now()) ?? 0) ~/ 7);
    return sub.weeks.skip(from).any((w) => w.blendIds.whereType<String>().any((id) => conflicts(blend(id))));
  }

  String chosenFor(Blend b) => b.focus.where((f) => f != 'general').map((f) => focusById(f).title).join(', ');

  String? recommendReason(Blend b) {
    final hits = b.focus.where((f) => f != 'general' && focus.contains(f)).map((f) => focusById(f).title).toList();
    return hits.isEmpty ? null : 'For ${hits.take(2).join(' & ')}';
  }

  /// Every safe Kashayam suited to a cup timing: concern matches first, then the ones recommended for this timing.
  List<Blend> optionsFor(MealTime m) {
    final list = _safe().where((b) => b.fits(m)).toList();
    int rank(Blend b) => recommendReason(b) != null ? 0 : (b.home == m ? 1 : 2);
    final order = {for (var i = 0; i < list.length; i++) list[i].id: i};
    list.sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : order[a.id]! - order[b.id]!);
    return list;
  }

  /// The recommended list for one of the customer's cups. A Kashayam is recommended for one cup only,
  /// so the morning, afternoon and night lists never repeat each other.
  List<Blend> recommendedFor(MealTime m, [List<CupSlot>? cups]) {
    final meals = [for (final c in cups ?? slots) c.meal];
    if (!meals.contains(m)) meals.add(m);
    final safe = _safe();
    final lists = {for (final t in meals) t: <Blend>[]};
    final used = <String>{};
    // 1. matches for the chosen concerns, each given to its own timing, otherwise shared out between suitable cups
    for (final b in safe.where((b) => recommendReason(b) != null)) {
      final suited = meals.where(b.fits).toList();
      if (suited.isEmpty) continue;
      final target = suited.contains(b.home) ? b.home! : (suited..sort((a, c) => lists[a]!.length.compareTo(lists[c]!.length))).first;
      lists[target]!.add(b);
      used.add(b.id);
    }
    // 2. then the ones recommended for this very timing
    for (final b in safe.where((b) => b.home == m && b.fits(m) && !used.contains(b.id))) {
      lists[m]!.add(b);
    }
    return lists[m]!;
  }

  /// Plain instruction such as "About 30 min before breakfast".
  String timingText(Blend? b, MealTime m) {
    if (b == null) return t(m.key);
    if (lang != 'en') return '${t(m.key)} · ${b.gap} min';
    return 'About ${b.gap} min ${m.isBefore ? 'before' : 'after'} ${t(m.mealKey).toLowerCase()}';
  }

  /// The customer's choice for each week of one cup. Null means that week is still empty.
  List<String?> weekPicks(MealTime m, int weeks) {
    final ok = {for (final b in _safe()) if (b.fits(m)) b.id};
    final list = picks[m.index] ?? const <String>[];
    return [for (var w = 0; w < weeks; w++) w < list.length && ok.contains(list[w]) ? list[w] : null];
  }

  /// The filled weeks only, in week order.
  List<String> chosen(MealTime m, int weeks) => weekPicks(m, weeks).whereType<String>().toList();

  /// Week numbers (starting at 1) in which this Kashayam is chosen for the cup.
  List<int> weeksWith(MealTime m, String blendId, int weeks) {
    final list = weekPicks(m, weeks);
    return [for (var w = 0; w < list.length; w++) if (list[w] == blendId) w + 1];
  }

  /// Positions are weeks, so an empty week is stored as ''.
  void _setPicks(MealTime m, List<String?> list) {
    final out = [for (final id in list) id ?? ''];
    while (out.isNotEmpty && out.last.isEmpty) {
      out.removeLast();
    }
    picks = {...picks, m.index: out};
    save();
  }

  List<String?> _stored(MealTime m) => [for (final id in picks[m.index] ?? const <String>[]) id.isEmpty ? null : id];

  List<List<String?>> _table(int weeks) => [for (final c in slots) weekPicks(c.meal, weeks)];

  RepeatBlock? _block(List<List<String?>> table, int cup, int week, String id, int weeks) => cup < 0 ? null : ScheduleEngine.repeatBlock(table, cup, week, id, weeks);

  /// True when nothing at all would keep the repeat limit here (very few suitable Kashayam), so the limit is relaxed.
  bool _noneAllowed(List<List<String?>> table, int cup, int week, MealTime m, int weeks) => optionsFor(m).every((b) => _block(table, cup, week, b.id, weeks) != null);

  /// Why this Kashayam may not go into [week] (0-based) of the cup, in plain words; null when it may.
  String? pickIssue(MealTime m, String blendId, int week, int weeks) {
    final table = _table(weeks);
    final cup = slots.indexWhere((c) => c.meal == m);
    final why = _block(table, cup, week, blendId, weeks);
    if (why == null || _noneAllowed(table, cup, week, m, weeks)) return null;
    final where = '${why.weeks.length == 1 ? 'Week' : 'Weeks'} ${why.weeks.join(', ')}';
    return switch (why.kind) {
      RepeatKind.sameWeek => 'Already in another cup in $where',
      RepeatKind.nextWeek => 'In $where. Not two weeks running',
      RepeatKind.limit => weeks <= 3 ? 'In $where. Once per 15 days' : 'In $where. Max 2 a month',
    };
  }

  /// The first week (0-based) where the customer's box repeats more than allowed, as (cup, week).
  /// Happens, for example, after switching from a longer plan to a shorter one.
  (int, int)? repeatProblem(int weeks) {
    final table = _table(weeks);
    final kept = [for (final l in table) List<String?>.filled(l.length, null)];
    // read in calendar order, so the later copy is the one reported
    for (var w = 0; w < weeks; w++) {
      for (var c = 0; c < table.length; c++) {
        final id = table[c][w];
        if (id == null) continue;
        if (_block(kept, c, w, id, weeks) != null && !_noneAllowed(kept, c, w, slots[c].meal, weeks)) return (c, w);
        kept[c][w] = id;
      }
    }
    return null;
  }

  /// Puts a Kashayam into [week] (0-based), replacing what was there. Without [week] it takes the first empty week
  /// that may have it. Returns false when there is none.
  bool addPick(MealTime m, String blendId, int weeks, {int? week}) {
    final list = weekPicks(m, weeks);
    var target = week ?? -1;
    if (week == null) {
      for (var w = 0; w < weeks && target < 0; w++) {
        if (list[w] == null && pickIssue(m, blendId, w, weeks) == null) target = w;
      }
    }
    if (target < 0 || target >= weeks || pickIssue(m, blendId, target, weeks) != null) return false;
    list[target] = blendId;
    customBox = true;
    // keep any weeks chosen for a longer plan
    final later = _stored(m).skip(weeks);
    _setPicks(m, [...list, ...later]);
    return true;
  }

  /// Takes this Kashayam out of every week of the cup.
  void removePick(MealTime m, String blendId) => _setPicks(m, [for (final id in _stored(m)) id == blendId ? null : id]);

  /// Empties one week (0-based). The other weeks stay where they are.
  void removePickAt(MealTime m, int week) {
    final list = _stored(m);
    if (week < 0 || week >= list.length) return;
    list[week] = null;
    _setPicks(m, list);
  }

  void clearCup(MealTime m) => _setPicks(m, []);

  /// Turns the recommended box into the customer's own, ready to edit.
  void startFromRecommended(int days) {
    final weeks = ScheduleEngine.build(blends: blends, slots: slots, days: days, focus: focus.toList(), conditions: conditions, excludedHerbs: excludedHerbs, gapWeeks: gapWeeks, seed: _seed(days)).weeks;
    picks = {
      ...picks,
      for (var c = 0; c < slots.length; c++) slots[c].meal.index: [for (final w in weeks) w.blendIds[c] ?? ''],
    };
    customBox = true;
    save();
  }

  /// Fills only the empty weeks, keeping everything the customer chose, within the repeat limit.
  void fillRemaining(int weeks) {
    final lists = _table(weeks);
    for (var w = 0; w < weeks; w++) {
      for (var c = 0; c < slots.length; c++) {
        if (lists[c][w] != null) continue;
        final recommended = recommendedFor(slots[c].meal);
        final candidates = [...recommended, ...optionsFor(slots[c].meal).where((b) => !recommended.any((x) => x.id == b.id))];
        if (candidates.isEmpty) continue;
        Set<String> herbsIn(int week) => {for (final l in lists) if (l[week] != null) ...blend(l[week]!)!.herbIds};
        final today = herbsIn(w);
        final nearby = <String>{for (var i = 0; i < weeks; i++) if ((i - w).abs() < gapWeeks) ...herbsIn(i)};
        final allowed = candidates.where((b) => _block(lists, c, w, b.id, weeks) == null).toList();
        // best first: rested herbs, then different from the day's other cups, then anything within the limit
        final fresh = allowed.where((b) => !b.herbIds.any(nearby.contains)).firstOrNull;
        final balanced = allowed.where((b) => !b.herbIds.any(today.contains)).firstOrNull;
        lists[c][w] = (fresh ?? balanced ?? allowed.firstOrNull ?? candidates[w % candidates.length]).id;
      }
    }
    picks = {...picks, for (var c = 0; c < slots.length; c++) slots[c].meal.index: [for (final id in lists[c]) id ?? '']};
    customBox = true;
    save();
  }

  void setCustomBox(bool v) {
    customBox = v;
    save();
  }

  // ------------------------------------------------------------ plans and subscriptions

  int _seed(int days) => Object.hash(profile.phone, subs.length, days) & 0x7fffffff;

  PlanResult preview(int days, {List<CupSlot>? withSlots, int? seed}) => customBox
      ? ScheduleEngine.buildOwn(blends: blends, slots: withSlots ?? slots, days: days, focus: focus.toList(), conditions: conditions, excludedHerbs: excludedHerbs, picks: picks, gapWeeks: gapWeeks)
      : ScheduleEngine.build(blends: blends, slots: withSlots ?? slots, days: days, focus: focus.toList(), conditions: conditions, excludedHerbs: excludedHerbs, gapWeeks: gapWeeks, seed: seed ?? _seed(days));

  Subscription placeOrder(PlanOption plan, Address address, String payment, PlanResult result, {int discount = 0}) {
    final now = DateTime.now();
    final serial = (now.millisecondsSinceEpoch ~/ 1000) % 1000000;
    final id = 'KSH-${serial.toString().padLeft(6, '0')}';
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    var n = now.microsecondsSinceEpoch;
    final code = List.generate(8, (_) {
      final c = alphabet[n % alphabet.length];
      n = n ~/ 7 + 13;
      return c;
    }).join();
    final sub = Subscription(
      id: id, planId: plan.id, planName: plan.name, days: plan.days, amount: plan.price(slots.length) - discount,
      slots: slots.map((s) => CupSlot(s.meal, minutes: s.minutes, enabled: s.enabled)).toList(),
      focus: focus.toList(), weeks: result.weeks, address: address, orderedOn: now, code: code, payment: payment,
    );
    ScheduleEngine.boxContents(sub.weeks, sub.days).forEach((bid, count) {
      final b = blend(bid);
      if (b != null) b.stock = b.stock - count;
    });
    subs.insert(0, sub);
    if (discount > 0) points = (points - discount * 3).clamp(0, 1000000);
    points += 50;
    addNote('order', 'Order $id placed', '${plan.name} box, ${sub.totalServings} sachets. No payment was collected.');
    save();
    return sub;
  }

  void setOrderStage(Subscription s, int stage) {
    final clamped = stage.clamp(0, kOrderStages.length - 1);
    if (clamped == s.stage) return;
    s.stage = clamped;
    final body = clamped == kOrderStages.length - 1 ? 'Your box has arrived. Activate it when you are ready to start.' : 'Shipment status updated.';
    addNote('order', 'Order ${s.id}: ${kOrderStages[clamped]}', body);
    Notifications.instance.showNow(this, 'Your box: ${kOrderStages[clamped]} 📦', body);
    save();
  }

  /// Subscription waiting to be activated (newest first).
  Subscription? get pendingSub => subs.where((s) => s.state == SubState.ordered).firstOrNull;

  /// The routine currently running, or the next one scheduled to start.
  Subscription? get activeSub => subs.where((s) => s.state == SubState.active).lastOrNull;

  static String _cleanCode(String code) => code.replaceAll(RegExp('[^A-Za-z0-9]'), '').toUpperCase();

  /// Why this box code cannot be activated now, or null when it can.
  String? activationError(String code) {
    final match = subs.where((s) => s.code == _cleanCode(code)).firstOrNull;
    if (match == null) return 'That code does not match any of your boxes.';
    if (match.startDate != null) return 'This box has already been activated.';
    if (match.stage < kOrderStages.length - 1) return 'This box is not marked as delivered yet.';
    if (activeSub != null) return 'Finish your current routine first. You can activate this box after it ends.';
    return null;
  }

  String? activate(String code, DateTime start) {
    final error = activationError(code);
    if (error != null) return error;
    final match = subs.firstWhere((s) => s.code == _cleanCode(code));
    match.startDate = Subscription.dateOnly(start);
    addNote('order', 'Box activated', 'Your ${match.days}-day routine starts on ${fmtDate(start)}.');
    points += 100;
    save(reschedule: true);
    return null;
  }

  void pause(Subscription s, DateTimeRange range) {
    s.pauses = [...s.pauses, range];
    addNote('reminder', 'Routine paused', '${fmtDate(range.start)} to ${fmtDate(range.end)}. Your end date moved to ${fmtDate(s.endDate!)}.');
    save(reschedule: true);
  }

  void removePause(Subscription s, DateTimeRange range) {
    s.pauses = s.pauses.where((p) => p != range).toList();
    save(reschedule: true);
  }

  // ------------------------------------------------------------ check-ins and progress

  String _key(Subscription s, int day, int slot) => '${s.id}|$day|$slot';
  CheckIn? checkIn(Subscription s, int day, int slot) => checkins[_key(s, day, slot)];

  void mark(Subscription s, int day, int slot, CheckStatus status, {DateTime? at, bool late = false}) {
    final wasDone = checkIn(s, day, slot)?.status == CheckStatus.done;
    checkins[_key(s, day, slot)] = CheckIn(status, at ?? DateTime.now(), late: late);
    if (status == CheckStatus.done && !wasDone) points += 5;
    if (status == CheckStatus.skipped && wasDone) points = (points - 5).clamp(0, 1000000);
    save(reschedule: true);
  }

  void unmark(Subscription s, int day, int slot) {
    if (checkins.remove(_key(s, day, slot))?.status == CheckStatus.done) points = (points - 5).clamp(0, 1000000);
    save(reschedule: true);
  }

  Progress progress(Subscription s, {DateTime? now}) {
    final clock = now ?? DateTime.now();
    final out = Progress(total: s.totalServings, cups: s.cups);
    if (s.startDate == null) return out;
    final today = Subscription.dateOnly(clock);
    var idx = 0;
    var streak = 0;
    for (var d = s.startDate!; !d.isAfter(today) && idx < s.days; d = Subscription.addDays(d, 1)) {
      if (s.isPaused(d)) continue;
      var all = true;
      var any = false;
      for (var c = 0; c < s.cups; c++) {
        final rec = checkIn(s, idx, c);
        final due = d.isBefore(today) || clock.hour * 60 + clock.minute > s.slots[c].minutes + 120;
        if (rec?.status == CheckStatus.done) {
          out.done++;
          any = true;
          out.slotDone[c]++;
          out.slotDue[c]++;
        } else {
          all = false;
          if (rec?.status == CheckStatus.skipped) {
            out.skipped++;
            out.slotDue[c]++;
          } else if (due) {
            out.notMarked++;
            out.slotDue[c]++;
          }
        }
      }
      if (all) {
        streak++;
      } else if (d.isBefore(today)) {
        streak = 0;
      }
      if (any) out.activeDays++;
      idx++;
    }
    out.streak = streak;
    out.currentDay = idx;
    return out;
  }

  // ------------------------------------------------------------ misc

  void addNote(String type, String title, String body) {
    notes.insert(0, Note(type, title, body, DateTime.now()));
    if (notes.length > 100) notes.removeLast();
  }

  int get unreadNotes => notes.where((n) => !n.read).length;

  Future<void> rescheduleReminders() => Notifications.instance.reschedule(this);
}

class Progress {
  Progress({required this.total, required int cups})
      : slotDone = List.filled(cups, 0),
        slotDue = List.filled(cups, 0);
  final int total;
  int done = 0, skipped = 0, notMarked = 0, streak = 0, currentDay = 0, activeDays = 0;
  final List<int> slotDone, slotDue;
  int get pending => total - done - skipped - notMarked;
  double get fraction => total == 0 ? 0 : done / total;
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
String fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
String fmtShort(DateTime d) => '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';
String weekdayShort(DateTime d) => _weekdays[d.weekday - 1];
String monthName(int m) => const ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][m - 1];
String rupees(int v) {
  final s = v.toString();
  if (s.length <= 3) return '₹$s';
  final head = s.substring(0, s.length - 3), tail = s.substring(s.length - 3);
  return '₹${head.replaceAllMapped(RegExp(r'\B(?=(\d{2})+(?!\d))'), (m) => ',')},$tail';
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

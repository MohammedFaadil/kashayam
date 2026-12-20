import 'package:flutter/material.dart';

import '../core/theme.dart';

typedef Json = Map<String, dynamic>;

List<String> _strings(dynamic v) => (v as List? ?? const []).map((e) => '$e').toList();

// ---------------------------------------------------------------- herbs

class HerbPhoto {
  HerbPhoto({required this.file, this.label = '', this.credit = '', this.licence = '', this.source = '', this.provider = ''});
  final String file, label, credit, licence, source, provider;
  factory HerbPhoto.fromJson(Json j) => HerbPhoto(file: j['file'] ?? '', label: j['label'] ?? '', credit: j['credit'] ?? '', licence: j['licence'] ?? '', source: j['source'] ?? '', provider: j['provider'] ?? '');
  Json toJson() => {'file': file, 'label': label, 'credit': credit, 'licence': licence, 'source': source, 'provider': provider};
}

class HerbRef {
  HerbRef(this.title, this.url);
  final String title, url;
}

const kResearchStatus = {
  'research': 'Under research',
  'safetyReview': 'Awaiting safety review',
  'regulatory': 'Awaiting regulatory verification',
  'approved': 'Approved for intended formulation',
  'notSuitable': 'Not suitable for formulation',
};

const kCategories = {
  'general': 'General Wellness',
  'immunity': 'Immunity & Traditional Wellness',
  'digestive': 'Digestive Wellness',
  'heart': 'Heart & Cardiovascular Research',
  'bpchol': 'Blood Pressure & Cholesterol Research',
  'stress': 'Stress & Relaxation',
  'sleep': 'Sleep & Cognitive Wellness',
  'joint': 'Joint & Bone Wellness',
  'respiratory': 'Respiratory Wellness',
  'skin': 'Skin & Hair Wellness',
  'women': 'Women’s Wellness',
  'men': 'Men’s Wellness',
  'kidney': 'Kidney & Urinary Wellness',
  'eye': 'Eye Nutrition & Vision',
  'sugar': 'Blood Sugar & Metabolic Wellness',
  'liver': 'Liver & Nutritional Wellness',
  'greens': 'Edible Greens',
  'flowers': 'Flowers',
  'roots': 'Roots & Rhizomes',
  'seeds': 'Seeds & Spices',
  'fruits': 'Fruits',
  'culinary': 'Culinary Herbs',
};

const kParts = {'leaf': 'Leaf', 'flower': 'Flower', 'root': 'Root / rhizome', 'seed': 'Seed', 'stem': 'Stem', 'fruit': 'Fruit', 'bark': 'Bark'};

/// Everyday kitchen vegetables, fruits and staples. They stay in the library but are listed after the herbs.
const kEverydayFoods = {
  'carrot', 'spinach', 'dates', 'raisins', 'lemon', 'mustard', 'sesame', 'chia', 'flaxseed', 'pomegranate', 'bittergourd', 'papaya', 'guava', 'garlic', 'celery',
  'parsley', 'poppyseed', 'indianfig', 'baobab', 'jamun', 'sirukeerai', 'araikeerai', 'mulaikeerai', 'pasalai',
};

class Herb {
  Herb({
    required this.id,
    required this.name,
    this.botanical = '',
    this.family = '',
    this.names = const {},
    this.aka = '',
    this.parts = const [],
    this.categories = const [],
    this.traditional = '',
    this.description = '',
    this.safety = const [],
    this.highRisk = false,
    this.research = false,
    this.status = '',
    this.planExcluded = false,
    this.photos = const [],
    this.thumb = '',
    this.refs = const [],
    this.nutrition = '',
    this.studied = '',
    this.preparation = '',
    this.dosage = '',
    this.duration = '',
    this.timing = '',
    this.usedInProduct = false,
    this.custom = false,
  });

  final String id;
  String name, botanical, family, aka, traditional, description, status, thumb;
  String nutrition, studied, preparation, dosage, duration, timing;
  Map<String, String> names;
  List<String> parts, categories, safety;
  bool highRisk, research, planExcluded, usedInProduct, custom;
  List<HerbPhoto> photos;
  List<HerbRef> refs;

  bool get isEverydayFood => kEverydayFoods.contains(id);

  String label(String lang) => lang == 'en' ? name : (names[lang]?.isNotEmpty == true ? names[lang]! : name);
  String get image => thumb.isNotEmpty ? thumb : (photos.isNotEmpty ? photos.first.file : '');
  String get hero => photos.isNotEmpty ? photos.first.file : thumb;

  /// Search covers every name (including hidden regional ones) and the botanical name.
  bool matches(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return true;
    return name.toLowerCase().contains(s) || botanical.toLowerCase().contains(s) || aka.toLowerCase().contains(s) || names.values.any((v) => v.toLowerCase().contains(s));
  }

  factory Herb.fromJson(Json j) => Herb(
        id: j['id'],
        name: j['name'] ?? '',
        botanical: j['botanical'] ?? '',
        family: j['family'] ?? '',
        names: ((j['names'] ?? {}) as Map).map((k, v) => MapEntry('$k', '$v')),
        aka: j['aka'] ?? '',
        parts: _strings(j['parts']),
        categories: _strings(j['categories']),
        traditional: j['traditional'] ?? '',
        description: j['description'] ?? '',
        safety: _strings(j['safety']),
        highRisk: j['highRisk'] ?? false,
        research: j['research'] ?? false,
        status: j['status'] ?? '',
        planExcluded: j['planExcluded'] ?? false,
        photos: ((j['photos'] ?? []) as List).map((p) => HerbPhoto.fromJson(Map<String, dynamic>.from(p))).toList(),
        thumb: j['thumb'] ?? '',
        refs: ((j['refs'] ?? []) as List).map((r) => HerbRef(r['title'], r['url'])).toList(),
        nutrition: j['nutrition'] ?? '',
        studied: j['studied'] ?? '',
        preparation: j['preparation'] ?? '',
        dosage: j['dosage'] ?? '',
        duration: j['duration'] ?? '',
        timing: j['timing'] ?? '',
        usedInProduct: j['usedInProduct'] ?? false,
        custom: j['custom'] ?? false,
      );

  Json toJson() => {
        'id': id, 'name': name, 'botanical': botanical, 'family': family, 'names': names, 'aka': aka, 'parts': parts,
        'categories': categories, 'traditional': traditional, 'description': description, 'safety': safety, 'highRisk': highRisk,
        'research': research, 'status': status, 'planExcluded': planExcluded, 'photos': photos.map((p) => p.toJson()).toList(),
        'thumb': thumb, 'refs': refs.map((r) => {'title': r.title, 'url': r.url}).toList(), 'nutrition': nutrition, 'studied': studied,
        'preparation': preparation, 'dosage': dosage, 'duration': duration, 'timing': timing, 'usedInProduct': usedInProduct, 'custom': custom,
      };
}

// ---------------------------------------------------------------- timings

enum MealTime { beforeBreakfast, afterBreakfast, beforeLunch, afterLunch, beforeDinner, afterDinner }

extension MealTimeX on MealTime {
  String get key => const ['before_breakfast', 'after_breakfast', 'before_lunch', 'after_lunch', 'before_dinner', 'after_dinner'][index];

  /// 0 morning, 1 afternoon, 2 night
  int get period => index ~/ 2;
  bool get isBefore => index.isEven;
  String get mealKey => const ['breakfast', 'lunch', 'dinner'][period];
  static MealTime of(int period, bool before) => MealTime.values[period * 2 + (before ? 0 : 1)];
  String get periodKey => const ['morning', 'afternoon', 'night'][period];
  int get defaultMinutes => const [7 * 60, 9 * 60, 12 * 60 + 30, 14 * 60, 18 * 60 + 30, 21 * 60][index];
  Color get tint => const [C.peach, C.butter, C.lavender][period];
  Color get ink => const [C.peachInk, C.butterInk, C.lavenderInk][period];
  IconData get icon => const [Icons.wb_twilight_rounded, Icons.wb_sunny_outlined, Icons.nightlight_outlined][period];
}

class CupSlot {
  CupSlot(this.meal, {int? minutes, this.enabled = true}) : minutes = minutes ?? meal.defaultMinutes;
  MealTime meal;
  int minutes;
  bool enabled; // reminder on/off
  TimeOfDay get time => TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  String get timeText {
    final h = minutes ~/ 60, m = minutes % 60;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${m.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
  }

  factory CupSlot.fromJson(Json j) => CupSlot(MealTime.values[j['meal']], minutes: j['minutes'], enabled: j['enabled'] ?? true);
  Json toJson() => {'meal': meal.index, 'minutes': minutes, 'enabled': enabled};
}

// ---------------------------------------------------------------- kashayam blends

/// Health focus a customer can pick. `medical` ones always show the doctor note and apply extra safety filters.
class Focus {
  const Focus(this.id, this.title, this.subtitle, this.herbId, this.tint, {this.medical = false});
  final String id, title, subtitle, herbId;
  final Color tint;
  final bool medical;
}

const kFocuses = [
  Focus('general', 'Healthy routine', 'No specific problem', 'tulsi', C.mint),
  Focus('digestive', 'Digestion', 'After-meal comfort', 'cumin', C.peach),
  Focus('immunity', 'Immunity', 'Everyday wellness', 'amla', C.butter),
  Focus('stress', 'Stress & sleep', 'Calm and unwind', 'lavender', C.lavender),
  Focus('respiratory', 'Seasonal care', 'Throat & breathing comfort', 'ginger', C.sky),
  Focus('joint', 'Joints & bones', 'Movement comfort', 'turmeric', C.peach),
  Focus('skin', 'Skin & hair', 'Nourishment routine', 'hibiscus', C.rose),
  Focus('women', 'Women’s wellness', 'Daily nourishment', 'moringa', C.lavender),
  Focus('men', 'Men’s wellness', 'Daily nourishment', 'moringa', C.sky),
  Focus('bpchol', 'BP & cholesterol', 'With doctor’s advice', 'coriander', C.rose, medical: true),
  Focus('sugar', 'Blood sugar', 'With doctor’s advice', 'curryleaf', C.butter, medical: true),
  Focus('heart', 'Heart-friendly', 'With doctor’s advice', 'cardamom', C.rose, medical: true),
  Focus('kidney', 'Kidney & urinary', 'With doctor’s advice', 'coriander', C.sky, medical: true),
  Focus('liver', 'Liver care', 'With doctor’s advice', 'mint', C.mint, medical: true),
  Focus('eye', 'Eye nutrition', 'With doctor’s advice', 'amla', C.butter, medical: true),
];

Focus focusById(String id) => kFocuses.firstWhere((f) => f.id == id, orElse: () => kFocuses.first);

/// Safety questions. A blend carrying a matching caution is never put into that person's plan.
const kConditions = {
  'pregnant': 'Pregnant, breastfeeding or trying to conceive',
  'child': 'Under 18 years old',
  'meds': 'Taking regular prescription medicines',
  'bp': 'High or low blood pressure',
  'diabetes': 'Diabetes or low blood sugar',
  'organ': 'Kidney, liver or heart disease',
  'allergy': 'Known plant or spice allergies',
};

/// These stop automatic planning altogether until a doctor has advised.
const kBlockingConditions = {'pregnant', 'child', 'organ'};

class Blend {
  Blend({
    required this.id,
    required this.name,
    required this.herbIds,
    this.names = const {},
    this.focus = const ['general'],
    this.meals = const [],
    this.food = 'any',
    this.gap = 30,
    this.available = true,
    this.home,
    this.note = '',
    this.priority = 100,
    this.local = false,
    this.approved = false,
    this.active = true,
    this.stock = 0,
    this.waterMl = 150,
    this.restMinutes = 3,
    this.grams = '',
    this.cautions = const [],
  });
  final String id;
  String name, note, grams;
  Map<String, String> names;
  List<String> herbIds, focus, cautions;
  List<MealTime> meals; // empty = any meal
  String food; // 'before', 'after' or 'any'
  int gap; // minutes between the cup and the meal
  bool available; // false = listed as currently unavailable, never added to a box
  MealTime? home; // the one meal timing this Kashayam is recommended for

  /// Whether this blend may be offered for a cup taken at [m].
  bool fits(MealTime m) => (meals.isEmpty || meals.contains(m)) && (food == 'any' || food == (m.isBefore ? 'before' : 'after'));
  String get foodLabel => food == 'before' ? 'Before food' : (food == 'after' ? 'After food' : 'Before or after food');
  int priority, stock, waterMl, restMinutes;
  bool local, approved, active;

  factory Blend.fromJson(Json j) => Blend(
        id: j['id'], name: j['name'], herbIds: _strings(j['herbIds']), focus: _strings(j['focus']), cautions: _strings(j['cautions']),
        names: ((j['names'] ?? {}) as Map).map((k, v) => MapEntry('$k', '$v')),
        meals: ((j['meals'] ?? []) as List).map((i) => MealTime.values[i]).toList(),
        food: j['food'] ?? 'any', gap: j['gap'] ?? 30, available: j['available'] ?? true, home: j['home'] == null ? null : MealTime.values[j['home']],
        note: j['note'] ?? '', priority: j['priority'] ?? 100, local: j['local'] ?? false, approved: j['approved'] ?? false,
        active: j['active'] ?? true, stock: j['stock'] ?? 0, waterMl: j['waterMl'] ?? 150, restMinutes: j['restMinutes'] ?? 3, grams: j['grams'] ?? '',
      );
  Json toJson() => {
        'id': id, 'name': name, 'herbIds': herbIds, 'names': names, 'focus': focus, 'cautions': cautions, 'meals': meals.map((m) => m.index).toList(), 'food': food, 'gap': gap, 'available': available, 'home': home?.index,
        'note': note, 'priority': priority, 'local': local, 'approved': approved, 'active': active, 'stock': stock,
        'waterMl': waterMl, 'restMinutes': restMinutes, 'grams': grams,
      };
}

// ---------------------------------------------------------------- shop

class PlanOption {
  PlanOption(this.id, this.name, this.days, this.price3, this.price2);
  final String id, name;
  final int days;
  int price3, price2;
  int price(int cups) => cups >= 3 ? price3 : price2;
  int sachets(int cups) => days * cups;
  factory PlanOption.fromJson(Json j) => PlanOption(j['id'], j['name'], j['days'], j['price3'], j['price2']);
  Json toJson() => {'id': id, 'name': name, 'days': days, 'price3': price3, 'price2': price2};
}

/// Plan prices. Admin can edit all of them.
List<PlanOption> defaultPlans() => [
      PlanOption('starter', 'Starter', 15, 850, 600),
      PlanOption('monthly', 'Monthly', 30, 1500, 1050),
      PlanOption('extended', 'Extended', 60, 2850, 2000),
      PlanOption('complete', 'Complete', 90, 4050, 2850),
    ];

class Address {
  Address({required this.label, required this.name, required this.phone, required this.line, required this.city, required this.pin});
  String label, name, phone, line, city, pin;
  String get full => '$line, $city - $pin';
  factory Address.fromJson(Json j) => Address(label: j['label'], name: j['name'], phone: j['phone'], line: j['line'], city: j['city'], pin: j['pin']);
  Json toJson() => {'label': label, 'name': name, 'phone': phone, 'line': line, 'city': city, 'pin': pin};
}

const kOrderStages = ['Order placed', 'Confirmed', 'Packed', 'Dispatched', 'In transit', 'Out for delivery', 'Delivered'];

/// One week of the generated routine: a blend for each of the customer's cup slots.
class WeekPlan {
  WeekPlan(this.blendIds, {this.repeats = false});
  List<String?> blendIds;
  bool repeats; // true when there were not enough blends to avoid a repeat
  factory WeekPlan.fromJson(Json j) => WeekPlan((j['b'] as List).map((e) => e as String?).toList(), repeats: j['r'] ?? false);
  Json toJson() => {'b': blendIds, 'r': repeats};
}

enum SubState { ordered, active, completed }

class Subscription {
  Subscription({
    required this.id,
    required this.planId,
    required this.planName,
    required this.days,
    required this.slots,
    required this.focus,
    required this.weeks,
    required this.amount,
    required this.address,
    required this.orderedOn,
    required this.code,
    this.stage = 1,
    this.startDate,
    this.pauses = const [],
    this.payment = 'UPI',
  });
  final String id, planId, planName, code, payment;
  final int days, amount;
  final DateTime orderedOn;
  final Address address;
  List<CupSlot> slots;
  List<String> focus;
  List<WeekPlan> weeks;
  int stage;
  DateTime? startDate;
  List<DateTimeRange> pauses;

  int get cups => slots.length;
  int get totalServings => days * cups;

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

  bool isPaused(DateTime date) {
    final d = dateOnly(date);
    return pauses.any((p) => !d.isBefore(dateOnly(p.start)) && !d.isAfter(dateOnly(p.end)));
  }

  /// Routine day (0-based) for a calendar date, skipping paused days. Null when outside the routine.
  int? dayIndex(DateTime date) {
    if (startDate == null) return null;
    final target = dateOnly(date);
    if (target.isBefore(dateOnly(startDate!)) || isPaused(target)) return null;
    var idx = -1;
    for (var d = dateOnly(startDate!); !d.isAfter(target); d = addDays(d, 1)) {
      if (!isPaused(d)) idx++;
      if (idx >= days) return null;
    }
    return idx;
  }

  DateTime? get endDate {
    if (startDate == null) return null;
    var count = 0;
    var d = dateOnly(startDate!);
    while (true) {
      if (!isPaused(d)) count++;
      if (count >= days) return d;
      d = addDays(d, 1);
    }
  }

  SubState get state {
    if (startDate == null) return SubState.ordered;
    final end = endDate!;
    return dateOnly(DateTime.now()).isAfter(end) ? SubState.completed : SubState.active;
  }

  String? blendFor(int dayIdx, int slot) {
    final w = dayIdx ~/ 7;
    if (w >= weeks.length || slot >= weeks[w].blendIds.length) return null;
    return weeks[w].blendIds[slot];
  }

  factory Subscription.fromJson(Json j) => Subscription(
        id: j['id'], planId: j['planId'], planName: j['planName'], days: j['days'], amount: j['amount'], code: j['code'], payment: j['payment'] ?? 'UPI',
        slots: (j['slots'] as List).map((e) => CupSlot.fromJson(Map<String, dynamic>.from(e))).toList(),
        focus: _strings(j['focus']),
        weeks: (j['weeks'] as List).map((e) => WeekPlan.fromJson(Map<String, dynamic>.from(e))).toList(),
        address: Address.fromJson(Map<String, dynamic>.from(j['address'])),
        orderedOn: DateTime.parse(j['orderedOn']),
        stage: j['stage'] ?? 1,
        startDate: j['startDate'] == null ? null : DateTime.parse(j['startDate']),
        pauses: ((j['pauses'] ?? []) as List).map((p) => DateTimeRange(start: DateTime.parse(p[0]), end: DateTime.parse(p[1]))).toList(),
      );
  Json toJson() => {
        'id': id, 'planId': planId, 'planName': planName, 'days': days, 'amount': amount, 'code': code, 'payment': payment,
        'slots': slots.map((s) => s.toJson()).toList(), 'focus': focus, 'weeks': weeks.map((w) => w.toJson()).toList(),
        'address': address.toJson(), 'orderedOn': orderedOn.toIso8601String(), 'stage': stage, 'startDate': startDate?.toIso8601String(),
        'pauses': pauses.map((p) => [p.start.toIso8601String(), p.end.toIso8601String()]).toList(),
      };
}

/// A check-in. No record means "not marked", which is different from "skipped".
enum CheckStatus { done, skipped }

class CheckIn {
  CheckIn(this.status, this.at, {this.late = false});
  final CheckStatus status;
  final DateTime at;
  final bool late;
  factory CheckIn.fromJson(Json j) => CheckIn(CheckStatus.values[j['s']], DateTime.parse(j['at']), late: j['late'] ?? false);
  Json toJson() => {'s': status.index, 'at': at.toIso8601String(), 'late': late};
}

class UserProfile {
  UserProfile({this.name = '', this.phone = '', this.age = '', this.gender = '', this.diet = '', this.pin = '', this.photo = ''});
  String name, phone, age, gender, diet, pin, photo;
  String get firstName {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.first.isEmpty) return 'there';
    // "Abu" and "Abdul" are only the first half of a name
    return words.length > 1 && const {'abu', 'abdul'}.contains(words.first.toLowerCase()) ? '${words[0]} ${words[1]}' : words.first;
  }
  factory UserProfile.fromJson(Json j) => UserProfile(name: j['name'] ?? '', phone: j['phone'] ?? '', age: j['age'] ?? '', gender: j['gender'] ?? '', diet: j['diet'] ?? '', pin: j['pin'] ?? '', photo: j['photo'] ?? '');
  Json toJson() => {'name': name, 'phone': phone, 'age': age, 'gender': gender, 'diet': diet, 'pin': pin, 'photo': photo};
}

class Note {
  Note(this.type, this.title, this.body, this.at, {this.read = false});
  final String type, title, body;
  final DateTime at;
  bool read;
  factory Note.fromJson(Json j) => Note(j['type'], j['title'], j['body'], DateTime.parse(j['at']), read: j['read'] ?? false);
  Json toJson() => {'type': type, 'title': title, 'body': body, 'at': at.toIso8601String(), 'read': read};
}

class Ticket {
  Ticket(this.id, this.orderId, this.category, this.detail, this.at, {this.photo = '', this.resolved = false});
  final String id, orderId, category, detail, photo;
  final DateTime at;
  bool resolved;
  factory Ticket.fromJson(Json j) => Ticket(j['id'], j['orderId'], j['category'], j['detail'], DateTime.parse(j['at']), photo: j['photo'] ?? '', resolved: j['resolved'] ?? false);
  Json toJson() => {'id': id, 'orderId': orderId, 'category': category, 'detail': detail, 'at': at.toIso8601String(), 'photo': photo, 'resolved': resolved};
}

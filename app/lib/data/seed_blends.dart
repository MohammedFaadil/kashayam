import '../models/models.dart';

/// The starting Kashayam catalogue. Every Kashayam is either a before-food or an after-food cup, and is
/// recommended at exactly one of the six meal timings ([Blend.home]). Admin can edit, add or switch off any of them.
/// Unavailable entries are listed but can never be added to a box.
List<Blend> seedBlends() {
  var p = 0;
  final out = <Blend>[];
  void slot(MealTime home, List<(String, String, List<String>, List<String>, List<String>, double)> rows) {
    for (final (id, name, herbs, focus, cautions, grams) in rows) {
      out.add(Blend(
        id: id,
        name: '$name Kashayam',
        herbIds: herbs,
        focus: ['general', ...focus],
        cautions: cautions,
        home: home,
        food: home.isBefore ? 'before' : 'after',
        meals: id == 'k_chamomile' || id == 'k_lavender' ? const [MealTime.beforeDinner, MealTime.afterDinner] : const [],
        grams: 'About ${grams == grams.roundToDouble() ? grams.round() : grams} g',
        note: 'A ${herbs.length > 1 ? 'blended' : 'single-herb'} powder sachet to mix with hot water.',
        local: _local.contains(id),
        priority: ++p,
        stock: 200,
      ));
    }
  }

  const preg = ['pregnant'];

  // ------------------------------------------------------------ before breakfast: light and fresh to begin the day
  slot(MealTime.beforeBreakfast, [
    ('k_tulsi', 'Tulsi', ['tulsi'], ['immunity', 'respiratory', 'stress', 'heart'], preg, 2),
    ('k_amla', 'Amla', ['amla'], ['immunity', 'skin', 'women', 'men', 'eye'], ['diabetes'], 2),
    ('k_curry', 'Curry Leaf', ['curryleaf'], ['digestive', 'skin', 'eye', 'sugar', 'bpchol'], [], 2),
    ('k_lemon', 'Lemon Peel', ['lemon'], ['immunity', 'digestive', 'bpchol', 'heart', 'liver'], [], 1),
    ('k_moringa', 'Moringa Leaf', ['moringa'], ['women', 'men', 'joint', 'skin', 'eye'], ['pregnant', 'diabetes', 'bp'], 2),
    ('k_rosehip', 'Rosehip', ['rosehip'], ['immunity', 'joint'], ['meds'], 2.5),
    ('k_gingerlemon', 'Ginger Lemon', ['ginger', 'lemon'], ['digestive', 'immunity'], ['pregnant', 'meds'], 2),
    ('k_morcurry', 'Moringa Curry Leaf', ['moringa', 'curryleaf'], ['women', 'men', 'skin'], ['pregnant', 'diabetes', 'bp'], 2),
    ('k_tulsilemon', 'Tulsi Lemon', ['tulsi', 'lemon'], ['immunity', 'respiratory'], preg, 2),
    ('k_amlacurry', 'Amla Curry Leaf', ['amla', 'curryleaf'], ['skin', 'eye'], ['diabetes'], 2),
    ('k_corlemon', 'Coriander Lemon', ['coriander', 'lemon'], ['heart', 'bpchol', 'liver'], [], 2),
    ('k_mintlemon', 'Mint Lemon', ['mint', 'lemon'], ['digestive', 'stress'], [], 2),
  ]);

  // ------------------------------------------------------------ after breakfast: aromatic cups
  slot(MealTime.afterBreakfast, [
    ('k_gingertulsi', 'Ginger Tulsi', ['ginger', 'tulsi'], ['respiratory', 'immunity'], ['pregnant', 'meds'], 2),
    ('k_elaichi', 'Cardamom', ['cardamom'], ['digestive', 'heart', 'bpchol'], [], 1),
    ('k_basil', 'Sweet Basil', ['basil'], ['immunity', 'respiratory'], preg, 1),
    ('k_thyme', 'Thyme', ['thyme'], ['respiratory'], ['pregnant', 'allergy'], 1),
    ('k_tulsipepper', 'Tulsi Pepper', ['tulsi', 'blackpepper'], ['respiratory', 'immunity'], ['pregnant', 'meds'], 1.5),
    ('k_borage', 'Indian Borage', ['borage'], ['respiratory', 'digestive'], preg, 1),
    ('k_hibiscus', 'Hibiscus', ['hibiscus'], ['skin', 'women'], ['pregnant', 'bp', 'meds'], 1),
    ('k_roselle', 'Roselle', ['roselle'], ['immunity', 'skin'], ['pregnant', 'bp', 'meds'], 1.5),
    ('k_rosecard', 'Rose Cardamom', ['rose', 'cardamom'], ['stress', 'eye', 'women'], [], 1),
    ('k_nigella', 'Nigella Seed', ['nigella'], ['immunity'], ['pregnant', 'meds', 'diabetes', 'bp'], 1),
    ('k_mintcard', 'Mint Cardamom', ['mint', 'cardamom'], ['digestive', 'stress', 'heart'], [], 1.5),
    ('k_corcard', 'Coriander Cardamom', ['coriander', 'cardamom'], ['heart', 'bpchol', 'women'], [], 2),
  ]);

  // ------------------------------------------------------------ before lunch: traditionally taken to prepare for the meal
  slot(MealTime.beforeLunch, [
    ('k_ginger', 'Dry Ginger', ['ginger'], ['digestive', 'respiratory', 'joint'], ['pregnant', 'meds'], 1),
    ('k_coriander', 'Coriander Seed', ['coriander'], ['digestive', 'women', 'men', 'kidney', 'liver', 'bpchol', 'sugar', 'heart', 'eye'], [], 2),
    ('k_nannari', 'Indian Sarsaparilla', ['nannari'], ['skin', 'men', 'kidney'], preg, 1),
    ('k_vetiver', 'Vetiver', ['vetiver'], ['stress', 'skin', 'kidney', 'liver'], preg, 1),
    ('k_kokum', 'Kokum', ['kokum'], ['digestive', 'bpchol'], preg, 2),
    ('k_bael', 'Bael Fruit', ['bael'], ['digestive'], ['pregnant', 'diabetes'], 2),
    ('k_galangal', 'Galangal', ['galangal'], ['digestive', 'respiratory'], ['pregnant', 'meds'], 1),
    ('k_chicory', 'Chicory Root', ['chicory'], ['digestive'], ['pregnant', 'allergy'], 2),
    ('k_fenugreek', 'Fenugreek', ['fenugreek'], ['digestive', 'women'], ['pregnant', 'diabetes', 'meds', 'allergy'], 2),
    ('k_amlaginger', 'Amla Ginger', ['amla', 'ginger'], ['immunity', 'digestive'], ['pregnant', 'meds', 'diabetes'], 2),
    ('k_cormint', 'Coriander Mint', ['coriander', 'mint'], ['digestive', 'liver', 'sugar'], [], 2),
    ('k_parsley', 'Parsley', ['parsley'], ['digestive'], ['pregnant', 'organ', 'meds'], 1),
  ]);

  // ------------------------------------------------------------ after lunch: digestive spices
  slot(MealTime.afterLunch, [
    ('k_cumin', 'Cumin', ['cumin'], ['digestive', 'sugar', 'kidney', 'bpchol'], [], 2),
    ('k_ccf', 'Cumin, Coriander & Fennel', ['cumin', 'coriander', 'fennel'], ['digestive', 'women'], preg, 2),
    ('k_mint', 'Mint', ['mint'], ['digestive', 'stress', 'liver', 'sugar'], [], 2),
    ('k_ajwain', 'Carom Seed', ['ajwain'], ['digestive', 'respiratory'], preg, 1),
    ('k_mintfennel', 'Mint Fennel', ['mint', 'fennel'], ['digestive'], preg, 2),
    ('k_corcumin', 'Coriander Cumin', ['coriander', 'cumin'], ['digestive', 'kidney', 'sugar', 'bpchol', 'heart', 'eye', 'men'], [], 2),
    ('k_peppermint', 'Peppermint', ['peppermint'], ['digestive'], ['allergy'], 1.5),
    ('k_oregano', 'Oregano', ['oregano'], ['digestive', 'respiratory'], ['pregnant', 'allergy'], 1),
    ('k_guava', 'Guava Leaf', ['guava'], ['digestive'], ['pregnant', 'diabetes'], 2),
    ('k_pepper', 'Black Pepper', ['blackpepper'], ['respiratory', 'digestive'], ['meds', 'pregnant'], 0.5),
    ('k_cuminmint', 'Cumin Mint', ['cumin', 'mint'], ['digestive', 'sugar'], [], 2),
    ('k_cumincard', 'Cumin Cardamom', ['cumin', 'cardamom'], ['digestive', 'bpchol', 'heart'], [], 1.5),
  ]);

  // ------------------------------------------------------------ before dinner: calm, mild cups
  slot(MealTime.beforeDinner, [
    ('k_lemongrass', 'Lemongrass', ['lemongrass'], ['stress', 'digestive'], preg, 2),
    ('k_bluepea', 'Butterfly Pea', ['butterflypea'], ['stress', 'skin'], ['pregnant', 'meds'], 1),
    ('k_jasmine', 'Jasmine', ['jasmine'], ['stress'], ['allergy', 'pregnant'], 1),
    ('k_lotus', 'Lotus Petal', ['lotus'], ['stress', 'skin'], preg, 1),
    ('k_lemongingr', 'Lemongrass Ginger', ['lemongrass', 'ginger'], ['stress', 'respiratory', 'joint'], ['pregnant', 'meds'], 2),
    ('k_tulsimint', 'Tulsi Mint', ['tulsi', 'mint'], ['stress', 'immunity'], preg, 2),
    ('k_vetirose', 'Vetiver Rose', ['vetiver', 'rose'], ['stress', 'skin', 'women'], preg, 1),
    ('k_corlemgrass', 'Coriander Lemongrass', ['coriander', 'lemongrass'], ['stress', 'bpchol', 'kidney'], preg, 2),
    ('k_curcor', 'Curry Leaf Coriander', ['curryleaf', 'coriander'], ['digestive', 'sugar', 'eye', 'bpchol'], [], 2),
    ('k_cortulsi', 'Coriander Tulsi', ['coriander', 'tulsi'], ['immunity', 'heart', 'stress'], preg, 2),
    ('k_bluelemon', 'Butterfly Pea Lemon', ['butterflypea', 'lemon'], ['skin', 'stress'], ['pregnant', 'meds'], 1.5),
    ('k_vetimint', 'Vetiver Mint', ['vetiver', 'mint'], ['stress', 'digestive', 'liver', 'kidney'], preg, 1.5),
  ]);

  // ------------------------------------------------------------ after dinner: soothing cups to end the day
  slot(MealTime.afterDinner, [
    ('k_fennel', 'Fennel', ['fennel'], ['digestive', 'stress', 'women'], preg, 2),
    ('k_chamomile', 'Chamomile', ['chamomile'], ['stress'], ['pregnant', 'meds', 'allergy'], 2),
    ('k_lavender', 'Lavender', ['lavender'], ['stress'], ['pregnant', 'meds', 'allergy'], 1),
    ('k_rose', 'Rose Petal', ['rose'], ['stress', 'skin', 'women', 'eye'], [], 1),
    ('k_dill', 'Dill Seed', ['dill'], ['digestive', 'women'], preg, 1),
    ('k_turmeric', 'Turmeric & Pepper', ['turmeric', 'blackpepper'], ['immunity', 'joint', 'respiratory'], ['pregnant', 'meds', 'organ'], 1),
    ('k_cardamom', 'Cardamom & Clove', ['cardamom', 'clove'], ['digestive', 'respiratory'], ['meds'], 1),
    ('k_clove', 'Clove', ['clove'], ['digestive', 'respiratory'], ['pregnant', 'meds'], 0.5),
    ('k_cinnamon', 'Cinnamon', ['cinnamon'], ['digestive'], ['pregnant', 'diabetes', 'meds', 'organ'], 1),
    ('k_cardcinn', 'Cardamom Cinnamon', ['cardamom', 'cinnamon'], ['digestive'], ['pregnant', 'diabetes', 'meds', 'organ'], 1),
    ('k_betel', 'Betel Leaf', ['betel'], ['digestive', 'respiratory'], ['pregnant', 'meds'], 1),
    ('k_rosemary', 'Rosemary', ['rosemary'], ['digestive'], ['pregnant', 'bp', 'meds'], 1),
    ('k_rosemint', 'Rose Mint', ['rose', 'mint'], ['stress', 'digestive', 'liver'], [], 1.5),
  ]);

  // ------------------------------------------------------------ listed but currently unavailable
  for (final (id, name, herb) in const [
    ('k_ashwagandha', 'Ashwagandha', 'ashwagandha'), ('k_giloy', 'Giloy', 'giloy'), ('k_neem', 'Neem', 'neem'), ('k_licorice', 'Licorice', 'licorice'),
    ('k_brahmi', 'Brahmi', 'brahmi'), ('k_gotukola', 'Gotu Kola', 'gotukola'), ('k_shatavari', 'Shatavari', 'shatavari'), ('k_arjuna', 'Arjuna', 'arjuna'),
    ('k_vasaka', 'Vasaka', 'vasaka'), ('k_thoothuvalai', 'Climbing Brinjal', 'thoothuvalai'), ('k_avarampoo', 'Tanner’s Cassia', 'avarampoo'),
    ('k_haritaki', 'Haritaki', 'haritaki'), ('k_gokshura', 'Gokshura', 'gokshura'), ('k_punarnava', 'Punarnava', 'punarnava'),
    ('k_keelanelli', 'Stonebreaker', 'keelanelli'), ('k_mudakkathan', 'Balloon Vine', 'mudakkathan'),
  ]) {
    out.add(Blend(id: id, name: '$name Kashayam', herbIds: [herb], focus: const [], cautions: const ['pregnant', 'child', 'meds', 'organ'], available: false, food: 'after', note: 'Currently unavailable.', priority: ++p));
  }
  return out;
}

/// Kashayam made from ingredients that are easy to source locally; shown at the top of the priority list.
const _local = {
  'k_tulsi', 'k_amla', 'k_curry', 'k_moringa', 'k_ginger', 'k_coriander', 'k_cumin', 'k_mint', 'k_fennel', 'k_turmeric', 'k_nannari', 'k_vetiver',
};

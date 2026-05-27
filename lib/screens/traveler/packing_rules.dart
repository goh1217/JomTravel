/// packing_rules.dart
/// Task 1 & 2: Rule-based packing list logic
/// Maps destination state + month + duration → checklist items
/// Includes monsoon states + months → rain gear items

// ── Task 2: Monsoon lookup table ─────────────────────────────────────────────

/// East Coast monsoon: Nov–Mar
/// West Coast / SW monsoon: May–Sep (lighter)
/// States most affected by NE monsoon (heavy rain season)
const Map<String, List<int>> kMonsoonMonths = {
  'kelantan':    [11, 12, 1, 2, 3],
  'terengganu':  [11, 12, 1, 2, 3],
  'pahang':      [11, 12, 1, 2, 3],
  'johor':       [11, 12, 1, 2],
  'sabah':       [5, 6, 7, 8, 9],
  'sarawak':     [11, 12, 1, 2, 3],
  'perlis':      [5, 6, 7, 8, 9],
  'kedah':       [5, 6, 7, 8, 9],
  'penang':      [9, 10, 11],
  // These have year-round rain but peak seasons:
  'selangor':    [3, 4, 5, 10, 11],
  'kl':          [3, 4, 5, 10, 11],
  'melaka':      [10, 11, 12],
  'ns':          [10, 11, 12],
  'perak':       [10, 11, 12],
};

const List<String> kRainGearItems = [
  'Compact foldable umbrella',
  'Lightweight waterproof jacket / poncho',
  'Waterproof bag cover or dry bag',
  'Quick-dry microfibre towel',
  'Waterproof phone pouch',
];

// ── Task 1: Rule-based packing categories ────────────────────────────────────

class PackingCategory {
  final String category;
  final List<String> items;
  const PackingCategory({required this.category, required this.items});
}

/// Returns a full packing list based on:
/// [stateId]    – e.g. 'kelantan', 'sabah', 'kl'
/// [month]      – 1–12
/// [durationDays] – number of days
/// [dietary]    – e.g. ['Vegetarian', 'Halal']
List<PackingCategory> generatePackingList({
  required String stateId,
  required int month,
  required int durationDays,
  List<String> dietary = const [],
}) {
  final state = stateId.toLowerCase();
  final isMonsoon = (kMonsoonMonths[state] ?? []).contains(month);
  final isLongTrip = durationDays >= 5;
  final isEastMalaysia = state == 'sabah' || state == 'sarawak';
  final isCoolClimate = state == 'pahang'; // Cameron Highlands

  final List<PackingCategory> result = [];

  // ── Clothing ──
  final clothing = <String>[
    if (isCoolClimate) ...[
      'Warm jacket or hoodie',
      'Long-sleeve shirts',
      'Jeans or long trousers',
      'Comfortable walking shoes',
    ] else ...[
      'Lightweight cotton t-shirts (${durationDays + 1} sets)',
      'Breathable shorts or trousers',
      'Comfortable walking shoes',
      'Sandals or flip flops',
    ],
    'Modest attire for mosque / temple visits (long sleeves + pants/skirt)',
    if (isLongTrip) 'Extra underwear and socks',
    if (isEastMalaysia) 'Light swimwear for beach / snorkelling',
  ];
  result.add(PackingCategory(category: 'Clothing', items: clothing));

  // ── Rain Gear (monsoon rule) ──
  if (isMonsoon) {
    result.add(PackingCategory(category: '🌧 Rain Gear (Monsoon Season!)', items: kRainGearItems));
  }

  // ── Documents & Finance ──
  final docs = <String>[
    'MyKad (Malaysian IC) or Passport',
    if (isEastMalaysia) 'Passport or MyKad (required even for Malaysians in Sabah/Sarawak)',
    "Touch 'n Go card (topped up)",
    'Cash (RM) for hawker stalls and markets',
    'Emergency contact list (printed)',
    if (isLongTrip) 'Travel insurance documents',
  ];
  result.add(PackingCategory(category: 'Documents & Finance', items: docs));

  // ── Health & Toiletries ──
  final health = <String>[
    'Sunscreen SPF50+ (tropical sun is strong)',
    'Insect repellent (DEET-based for outdoor areas)',
    'Hand sanitiser',
    'Basic first aid kit (plasters, paracetamol)',
    if (state == 'sabah' || state == 'kelantan') 'Anti-malaria precaution (consult doctor)',
    'Personal prescription medications',
    if (isCoolClimate) 'Lip balm and moisturiser (dry cool air)',
  ];
  result.add(PackingCategory(category: 'Health & Toiletries', items: health));

  // ── Tech & Gadgets ──
  final tech = <String>[
    'Power bank (minimum 10,000 mAh)',
    'Malaysia uses Type G plug (3-pin UK) — no adapter needed for Malaysian travellers',
    'Earphones / headphones',
    if (durationDays >= 3) 'Portable charger cable (USB-C / Lightning)',
    'Camera or extra phone storage',
  ];
  result.add(PackingCategory(category: 'Tech & Gadgets', items: tech));

  // ── Food & Dietary ──
  if (dietary.isNotEmpty) {
    final foodItems = <String>[
      if (dietary.any((d) => d.toLowerCase().contains('vegetarian')))
        'List of vegetarian-friendly restaurants at destination',
      if (dietary.any((d) => d.toLowerCase().contains('vegan')))
        'Vegan snacks as backup (hard to find in some areas)',
      if (dietary.any((d) => d.toLowerCase().contains('halal')))
        'Look for JAKIM Halal-certified eateries',
      'Reusable water bottle (stay hydrated in heat)',
      'Light snacks for long travel days',
    ];
    if (foodItems.isNotEmpty) {
      result.add(PackingCategory(category: 'Food & Dietary', items: foodItems));
    }
  }

  return result;
}
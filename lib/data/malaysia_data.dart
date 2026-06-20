import 'package:flutter/material.dart';

// ── Colours ──────────────────────────────────────────────────────────────────
const kBlue50 = Color(0xFFEFF6FF);
const kBlue100 = Color(0xFFDBEAFE);
const kBlue200 = Color(0xFFBFDBFE);
const kBlue600 = Color(0xFF2563EB);
const kBlue700 = Color(0xFF1D4ED8);
const kBlue800 = Color(0xFF1E40AF);
const kIndigo600 = Color(0xFF4F46E5);
const kIndigo800 = Color(0xFF3730A3);
const kSlate50 = Color(0xFFF8FAFC);
const kSlate100 = Color(0xFFF1F5F9);
const kSlate200 = Color(0xFFE2E8F0);
const kSlate300 = Color(0xFFCBD5E1);
const kSlate400 = Color(0xFF94A3B8);
const kSlate500 = Color(0xFF64748B);
const kSlate600 = Color(0xFF475569);
const kSlate700 = Color(0xFF334155);
const kSlate800 = Color(0xFF1E293B);
const kGreen50 = Color(0xFFF0FDF4);
const kGreen100 = Color(0xFFDCFCE7);
const kGreen200 = Color(0xFFBBF7D0);
const kGreen500 = Color(0xFF22C55E);
const kGreen600 = Color(0xFF16A34A);
const kGreen700 = Color(0xFF15803D);
const kRed50 = Color(0xFFFEF2F2);
const kRed200 = Color(0xFFFECACA);
const kRed500 = Color(0xFFEF4444);
const kRed600 = Color(0xFFDC2626);
const kRed700 = Color(0xFFB91C1C);
const kAmber50 = Color(0xFFFFFBEB);
const kAmber200 = Color(0xFFFDE68A);
const kAmber500 = Color(0xFFF59E0B);
const kAmber700 = Color(0xFFB45309);
const kAmber800 = Color(0xFF92400E);
const kAmber900 = Color(0xFF78350F);
const kPink500 = Color(0xFFEC4899);
const kPurple500 = Color(0xFFA855F7);
const kPurple700 = Color(0xFF7E22CE);
const kOrange100 = Color(0xFFFFEDD5);
const kOrange700 = Color(0xFFC2410C);

// ── Data classes ──────────────────────────────────────────────────────────────

class MalaysiaState {
  final String id;
  final String name;
  final String emoji;
  final String region;
  final String highlight;
  const MalaysiaState(
    this.id,
    this.name,
    this.emoji,
    this.region,
    this.highlight,
  );
}

class TransportOption {
  final String icon;
  final String label;
  final String detail;
  final Color bgColor;
  final Color textColor;
  final Color borderColor;

  /// Numeric cost range in RM used for budget comparison and sorting.
  /// `unit` describes the basis (per ride / per trip / per day).
  final double minCost;
  final double maxCost;
  final String unit;
  final String reason;

  const TransportOption({
    required this.icon,
    required this.label,
    required this.detail,
    required this.bgColor,
    required this.textColor,
    required this.borderColor,
    this.minCost = 0,
    this.maxCost = 0,
    this.unit = '',
    this.reason = '',
  });

  double get avgCost => (minCost + maxCost) / 2;
}

class Activity {
  final String time;
  final String title;
  final String location;
  final String duration;
  final String type;
  final String image;
  final String description;
  final String openingHours;
  final List<String> dietary;
  final List<String> photos;
  final double? lat;
  final double? lng;

  /// The city used to resolve the Place ID at runtime (e.g. "Kuala Lumpur").
  final String? city;

  /// Explicit Place ID if already known (e.g., from Nearby Search).
  final String? placeId;

  /// Whether the activity happens primarily outdoors, indoors, or a mix.
  /// Used for weather-aware rescheduling. Values: 'outdoor' | 'indoor' | 'mixed'.
  final String activityType;

  /// When set, this activity is a published business listing — its details
  /// (address, photos) are authoritative and must NOT be overridden by a
  /// Google Places lookup.
  final String? businessId;

  /// The owner's own description for a business listing, shown as an extra
  /// "From the owner" section alongside the AI-generated about.
  final String? ownerNote;

  /// Listing business type (e.g. 'Restaurant', 'Cafe') — preserved so an
  /// edit→re-generate keeps dining intent.
  final String? businessType;

  const Activity({
    required this.time,
    required this.title,
    required this.location,
    required this.duration,
    required this.type,
    required this.image,
    required this.description,
    this.openingHours = '9:00 AM – 6:00 PM',
    this.dietary = const ['Halal-friendly'],
    this.photos = const [],
    this.lat,
    this.lng,
    this.city,
    this.placeId,
    this.activityType = 'mixed',
    this.businessId,
    this.ownerNote,
    this.businessType,
  });

  /// Returns a list of photo URLs to show in detail screens (falls back to
  /// the primary `image` when no extra photos are supplied).
  List<String> get gallery => photos.isEmpty ? [image] : [image, ...photos];

  Activity copyWith({
    String? time,
    String? title,
    String? location,
    String? duration,
    String? type,
    String? image,
    String? description,
    String? city,
    String? placeId,
    String? activityType,
    double? lat,
    double? lng,
    String? businessId,
    String? ownerNote,
    String? businessType,
  }) {
    return Activity(
      time: time ?? this.time,
      title: title ?? this.title,
      location: location ?? this.location,
      duration: duration ?? this.duration,
      type: type ?? this.type,
      image: image ?? this.image,
      description: description ?? this.description,
      openingHours: openingHours,
      dietary: dietary,
      photos: photos,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      city: city ?? this.city,
      placeId: placeId ?? this.placeId,
      activityType: activityType ?? this.activityType,
      businessId: businessId ?? this.businessId,
      ownerNote: ownerNote ?? this.ownerNote,
      businessType: businessType ?? this.businessType,
    );
  }
}

/// Heuristic classifier that infers whether an activity is outdoor / indoor /
/// mixed when the Firestore document or AI response did not supply the field.
///
/// Inputs:
///   [type]       The high-level category (food, culture, nature, ...).
///   [title]      The attraction name — keywords like "Park", "Mall" help.
///   [description] Optional descriptive text.
///
/// Always returns one of: 'outdoor', 'indoor', 'mixed'.
String classifyActivityType({
  required String type,
  required String title,
  String description = '',
}) {
  final t = type.toLowerCase();
  final blob = '${title.toLowerCase()} ${description.toLowerCase()}';

  // Strong indoor signals (keywords win over category).
  const indoorKw = [
    'mall', 'museum', 'gallery', 'aquarium', 'spa', 'cinema', 'theatre',
    'theater', 'restaurant', 'cafe', 'bistro', 'food court', 'bazaar',
    'shopping centre', 'shopping center', 'arcade', 'planetarium',
    'observatory deck', 'sky bar', 'sky bridge', 'tower', 'hawker centre',
    'klcc', 'pavilion', 'central market', 'petaling street',
  ];
  for (final kw in indoorKw) {
    if (blob.contains(kw)) return 'indoor';
  }

  // Strong outdoor signals.
  const outdoorKw = [
    'park', 'beach', 'island', 'hike', 'hiking', 'trail', 'waterfall',
    'lake', 'river', 'mountain', 'mount ', 'summit', 'forest', 'jungle',
    'garden', 'botanical', 'cave', 'reef', 'diving', 'snorkel', 'kayak',
    'farm', 'tea plantation', 'paddy', 'plantation', 'safari', 'zoo',
    'hill', 'outdoor', 'tour', 'lookout', 'viewpoint', 'cliff',
  ];
  for (final kw in outdoorKw) {
    if (blob.contains(kw)) return 'outdoor';
  }

  // Fall back to category.
  switch (t) {
    case 'nature':
      return 'outdoor';
    case 'food':
    case 'shopping':
    case 'relaxation':
      return 'indoor';
    case 'culture':
    case 'sightseeing':
    default:
      return 'mixed';
  }
}

class DayPlan {
  final int day;
  final String date;
  final List<Activity> activities;

  /// Encoded polyline from Directions API — reserved for future route drawing.
  final String? routePolyline;
  const DayPlan({
    required this.day,
    required this.date,
    required this.activities,
    this.routePolyline,
  });
}

class TripDocument {
  final String name;
  final bool verified;
  const TripDocument({required this.name, required this.verified});
}

class TripItinerary {
  final String? id;
  final String destination;
  final String stateId;
  final String coverImage;
  final String weatherTemp;
  final String weatherCondition;
  final int weatherRain;
  final List<DayPlan> days;
  final List<TripDocument> documents;
  final List<String> clothingPacking;
  final List<String> essentialsPacking;
  const TripItinerary({
    this.id,
    required this.destination,
    required this.stateId,
    required this.coverImage,
    required this.weatherTemp,
    required this.weatherCondition,
    required this.weatherRain,
    required this.days,
    required this.documents,
    required this.clothingPacking,
    required this.essentialsPacking,
  });
}

class MockTrip {
  final String id;
  final String destination;
  final String state;
  final String dates;
  final int daysUntil;
  final String image;
  final bool optimizedRoute;
  final String transport;
  const MockTrip({
    required this.id,
    required this.destination,
    required this.state,
    required this.dates,
    required this.daysUntil,
    required this.image,
    required this.optimizedRoute,
    required this.transport,
  });
}

class TrendingDestination {
  final String name;
  final String state;
  final String trending;
  final String image;
  const TrendingDestination({
    required this.name,
    required this.state,
    required this.trending,
    required this.image,
  });
}

class CommunityItinerary {
  final int id;
  final String destination;
  final String state;
  final String author;
  final String duration;
  final double rating;
  final int reviews;
  final int likes;
  final String image;
  final List<String> tags;
  final String description;
  final String transport;
  const CommunityItinerary({
    required this.id,
    required this.destination,
    required this.state,
    required this.author,
    required this.duration,
    required this.rating,
    required this.reviews,
    required this.likes,
    required this.image,
    required this.tags,
    required this.description,
    required this.transport,
  });
}

// ── States ────────────────────────────────────────────────────────────────────

const kMalaysiaStates = <MalaysiaState>[
  MalaysiaState(
    'kuala-lumpur',
    'Kuala Lumpur',
    '🏙️',
    'Federal Territory',
    'Twin Towers, Batu Caves',
  ),
  MalaysiaState(
    'selangor',
    'Selangor',
    '🌆',
    'Central',
    'Shah Alam, Sunway Lagoon',
  ),
  MalaysiaState('penang', 'Penang', '🎨', 'North', 'George Town, Penang Hill'),
  MalaysiaState('perak', 'Perak', '☕', 'North', 'Ipoh, Gua Tempurung'),
  MalaysiaState('johor', 'Johor', '🦁', 'South', 'Johor Bahru, Desaru'),
  MalaysiaState(
    'pahang',
    'Pahang',
    '🌿',
    'East Coast',
    'Cameron Highlands, Genting',
  ),
  MalaysiaState(
    'terengganu',
    'Terengganu',
    '🏝️',
    'East Coast',
    'Redang, Perhentian',
  ),
  MalaysiaState(
    'kelantan',
    'Kelantan',
    '🎭',
    'East Coast',
    'Kota Bharu, Craft Village',
  ),
  MalaysiaState(
    'kedah',
    'Kedah / Langkawi',
    '⛵',
    'North',
    'Langkawi, Alor Setar',
  ),
  MalaysiaState('melaka', 'Melaka', '🏛️', 'South', 'Jonker Street, A Famosa'),
  MalaysiaState(
    'negeri-sembilan',
    'Negeri Sembilan',
    '🏡',
    'Central',
    'Seremban, Port Dickson',
  ),
  MalaysiaState(
    'sabah',
    'Sabah',
    '🏔️',
    'East Malaysia',
    'Mt Kinabalu, Sipadan',
  ),
  MalaysiaState(
    'sarawak',
    'Sarawak',
    '🦧',
    'East Malaysia',
    'Kuching, Mulu Caves',
  ),
  MalaysiaState('perlis', 'Perlis', '🌾', 'North', 'Kangar, Wang Kelian'),
  MalaysiaState(
    'putrajaya',
    'Putrajaya',
    '🕌',
    'Federal Territory',
    'Pink Mosque, Gardens',
  ),
];

// ── Transport options ─────────────────────────────────────────────────────────

List<TransportOption> getTransportOptions(String budget, String stateId) {
  final hasLRT = ['kuala-lumpur', 'selangor'].contains(stateId);
  final hasBRT = ['kuala-lumpur', 'selangor', 'penang'].contains(stateId);

  if (budget == 'budget') {
    return [
      const TransportOption(
        icon: '🚌',
        label: 'RapidKL Bus',
        detail: 'RM 1.00–2.50 / ride',
        bgColor: kGreen50,
        textColor: kGreen700,
        borderColor: kGreen200,
      ),
      if (hasLRT)
        const TransportOption(
          icon: '🚇',
          label: 'LRT / MRT',
          detail: 'RM 1.20–5.00 / trip',
          bgColor: kBlue50,
          textColor: kBlue700,
          borderColor: kBlue200,
        ),
      if (!hasLRT && hasBRT)
        const TransportOption(
          icon: '🚌',
          label: 'Rapid Penang',
          detail: 'RM 1.40–2.50 / ride',
          bgColor: Color(0xFFF0FDFA),
          textColor: Color(0xFF0F766E),
          borderColor: Color(0xFF99F6E4),
        ),
      if (!hasLRT && !hasBRT)
        const TransportOption(
          icon: '🚌',
          label: 'Express Bus',
          detail: 'RM 3–8 / trip',
          bgColor: kAmber50,
          textColor: kAmber700,
          borderColor: kAmber200,
        ),
    ];
  }
  if (budget == 'moderate') {
    return [
      const TransportOption(
        icon: '🚗',
        label: 'Grab',
        detail: 'RM 8–25 / ride',
        bgColor: kGreen50,
        textColor: kGreen700,
        borderColor: kGreen200,
      ),
      if (hasLRT)
        const TransportOption(
          icon: '🚇',
          label: 'LRT / MRT',
          detail: 'RM 1.20–5.00 / trip',
          bgColor: kBlue50,
          textColor: kBlue700,
          borderColor: kBlue200,
        )
      else
        const TransportOption(
          icon: '🚌',
          label: 'Local Bus',
          detail: 'RM 1–3 / ride',
          bgColor: kSlate100,
          textColor: kSlate600,
          borderColor: kSlate200,
        ),
    ];
  }
  // luxury
  return const [
    TransportOption(
      icon: '🚙',
      label: 'Rent-a-Car',
      detail: 'RM 80–200 / day',
      bgColor: Color(0xFFFAF5FF),
      textColor: kPurple700,
      borderColor: Color(0xFFE9D5FF),
    ),
    TransportOption(
      icon: '⭐',
      label: 'Grab Premium',
      detail: 'RM 25–60 / ride',
      bgColor: kAmber50,
      textColor: kAmber700,
      borderColor: kAmber200,
    ),
  ];
}

/// Flat list of every transport mode available in [stateId] with numeric
/// cost ranges. Used by the budget-aware transport comparison UI so options
/// can be sorted, badged and color-coded against the user's RM budget.
List<TransportOption> getAllTransportOptions(String stateId) {
  final hasLRT = ['kuala-lumpur', 'selangor'].contains(stateId);
  final hasBRT = ['kuala-lumpur', 'selangor', 'penang'].contains(stateId);
  final isPenang = stateId == 'penang';

  return [
    const TransportOption(
      icon: '🚌',
      label: 'RapidKL Bus',
      detail: 'RM 1.00–2.50 / ride',
      bgColor: kGreen50,
      textColor: kGreen700,
      borderColor: kGreen200,
      minCost: 1.0,
      maxCost: 2.5,
      unit: 'per ride',
      reason: 'Cheapest urban option · Touch \'n Go accepted',
    ),
    if (isPenang)
      const TransportOption(
        icon: '🚌',
        label: 'Rapid Penang',
        detail: 'RM 1.40–2.50 / ride',
        bgColor: Color(0xFFF0FDFA),
        textColor: Color(0xFF0F766E),
        borderColor: Color(0xFF99F6E4),
        minCost: 1.4,
        maxCost: 2.5,
        unit: 'per ride',
        reason: 'Island-wide coverage at budget fares',
      ),
    if (hasLRT)
      const TransportOption(
        icon: '🚇',
        label: 'LRT / MRT',
        detail: 'RM 1.20–5.00 / trip',
        bgColor: kBlue50,
        textColor: kBlue700,
        borderColor: kBlue200,
        minCost: 1.2,
        maxCost: 5.0,
        unit: 'per trip',
        reason: 'Fastest way to skip city traffic',
      ),
    if (!hasLRT && !hasBRT)
      const TransportOption(
        icon: '🚌',
        label: 'Express Bus',
        detail: 'RM 3–8 / trip',
        bgColor: kAmber50,
        textColor: kAmber700,
        borderColor: kAmber200,
        minCost: 3.0,
        maxCost: 8.0,
        unit: 'per trip',
        reason: 'Reaches towns LRT doesn\'t serve',
      ),
    const TransportOption(
      icon: '🚗',
      label: 'Grab',
      detail: 'RM 8–25 / ride',
      bgColor: kAmber50,
      textColor: kAmber700,
      borderColor: kAmber200,
      minCost: 8.0,
      maxCost: 25.0,
      unit: 'per ride',
      reason: 'Door-to-door, no transfers',
    ),
    const TransportOption(
      icon: '⭐',
      label: 'Grab Premium',
      detail: 'RM 25–60 / ride',
      bgColor: Color(0xFFFFF7ED),
      textColor: kOrange700,
      borderColor: Color(0xFFFED7AA),
      minCost: 25.0,
      maxCost: 60.0,
      unit: 'per ride',
      reason: 'Larger / nicer cars for groups & luggage',
    ),
    const TransportOption(
      icon: '🚙',
      label: 'Rent-a-Car',
      detail: 'RM 80–200 / day',
      bgColor: Color(0xFFFAF5FF),
      textColor: kPurple700,
      borderColor: Color(0xFFE9D5FF),
      minCost: 80.0,
      maxCost: 200.0,
      unit: 'per day',
      reason: 'Best for highlands, islands, East Malaysia',
    ),
  ];
}

String getActivityTransport(String budget, String stateId, int idx) {
  final hasLRT = ['kuala-lumpur', 'selangor'].contains(stateId);
  if (budget == 'budget') {
    if (hasLRT) return idx % 2 == 0 ? '🚇 LRT (RM1.80)' : '🚌 Bus (RM1.50)';
    return '🚌 Express Bus (RM3)';
  }
  if (budget == 'moderate') {
    if (hasLRT) return idx % 2 == 0 ? '🚗 Grab (RM12)' : '🚇 LRT (RM2.50)';
    return '🚗 Grab (RM15)';
  }
  return idx % 2 == 0 ? '🚙 Rent-a-Car' : '⭐ Grab Premium';
}

// ── Mock itineraries ──────────────────────────────────────────────────────────

const _kDefaultDocs = <TripDocument>[
  TripDocument(name: 'MyKad / Passport', verified: true),
  TripDocument(name: 'Hotel Booking', verified: true),
  TripDocument(name: 'Travel Insurance', verified: false),
];

const kKLItinerary = TripItinerary(
  destination: 'Kuala Lumpur, Malaysia',
  stateId: 'kuala-lumpur',
  coverImage:
      'https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600',
  weatherTemp: '32°C',
  weatherCondition: 'Partly Cloudy',
  weatherRain: 40,
  documents: _kDefaultDocs,
  clothingPacking: [
    'Light breathable shirt (humid weather)',
    'Comfortable walking shoes',
    'Modest attire for temples & mosques',
    'Light rain jacket',
  ],
  essentialsPacking: [
    "Touch 'n Go card (for LRT/bus)",
    'Portable charger',
    'Sun cream SPF50+',
    'Insect repellent',
  ],
  days: [
    DayPlan(
      day: 1,
      date: 'Apr 15',
      activities: [
        Activity(
          time: '09:00',
          title: 'Petronas Twin Towers & KLCC',
          location: 'KLCC, KL',
          duration: '2h',
          type: 'sightseeing',
          image:
              'https://images.unsplash.com/photo-1736249296811-409726108046?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
          description: 'Visit the iconic 88-floor towers and KLCC park.',
          lat: 3.1579,
          lng: 101.7118,
          city: 'Kuala Lumpur',
        ),
        Activity(
          time: '12:00',
          title: 'Lunch at Jalan Alor Food Street',
          location: 'Bukit Bintang, KL',
          duration: '1.5h',
          type: 'food',
          image:
              'https://images.unsplash.com/photo-1689198920518-39a33be29d2b?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
          description: 'Hawker food heaven — satay, char kuey teow, durian.',
          lat: 3.1455,
          lng: 101.7086,
          city: 'Kuala Lumpur',
        ),
        Activity(
          time: '14:30',
          title: 'KL Tower Observation Deck',
          location: 'Bukit Nanas, KL',
          duration: '1.5h',
          type: 'sightseeing',
          image:
              'https://images.unsplash.com/photo-1740447160347-150f1f29be92?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
          description: '421m tower with panoramic views over KL city.',
          lat: 3.1529,
          lng: 101.7038,
          city: 'Kuala Lumpur',
        ),
        Activity(
          time: '17:30',
          title: 'Bukit Bintang Shopping Strip',
          location: 'Bukit Bintang, KL',
          duration: '2h',
          type: 'shopping',
          image:
              'https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
          description: 'Pavilion KL, Starhill Gallery & street vendors.',
          lat: 3.1487,
          lng: 101.7117,
          city: 'Kuala Lumpur',
        ),
      ],
    ),
    DayPlan(
      day: 2,
      date: 'Apr 16',
      activities: [
        Activity(
          time: '08:00',
          title: 'Batu Caves Temple Complex',
          location: 'Gombak, KL',
          duration: '2h',
          type: 'culture',
          image:
              'https://images.unsplash.com/photo-1651607770337-2b3c011c4322?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
          description: 'Iconic Hindu temple — 272 steps to limestone caves.',
          lat: 3.2374,
          lng: 101.6840,
          city: 'Kuala Lumpur',
        ),
        Activity(
          time: '11:00',
          title: 'Merdeka Square & Masjid Jamek',
          location: 'City Centre, KL',
          duration: '1.5h',
          type: 'culture',
          image:
              'https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
          description:
              'Historic square where Malaysian independence was declared.',
          lat: 3.1478,
          lng: 101.6930,
          city: 'Kuala Lumpur',
        ),
        Activity(
          time: '13:00',
          title: 'Petaling Street Chinatown',
          location: 'Chinatown, KL',
          duration: '2h',
          type: 'shopping',
          image:
              'https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
          description: 'Vibrant street market with local souvenirs and food.',
          lat: 3.1446,
          lng: 101.6985,
          city: 'Kuala Lumpur',
        ),
      ],
    ),
  ],
);

const kPenangItinerary = TripItinerary(
  destination: 'Penang, Malaysia',
  stateId: 'penang',
  coverImage:
      'https://images.unsplash.com/photo-1579962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600',
  weatherTemp: '30°C',
  weatherCondition: 'Sunny',
  weatherRain: 20,
  documents: _kDefaultDocs,
  clothingPacking: [
    'Light summer clothing',
    'Comfortable walking shoes',
    'Modest attire for temples',
    'Hat & sunglasses',
  ],
  essentialsPacking: [
    'Rapid Penang bus card',
    'Portable charger',
    'Sun cream SPF50+',
    'Camera / phone',
  ],
  days: [
    DayPlan(
      day: 1,
      date: 'May 10',
      activities: [
        Activity(
          time: '09:00',
          title: 'George Town Street Art Walk',
          location: 'George Town, Penang',
          duration: '2.5h',
          type: 'culture',
          image:
              'https://images.unsplash.com/photo-1579962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
          description:
              'Famous iron rod caricatures & murals by Ernest Zacharevic.',
          lat: 5.4141,
          lng: 100.3294,
          city: 'George Town, Penang',
        ),
        Activity(
          time: '12:00',
          title: 'Gurney Drive Hawker Centre',
          location: 'Gurney Drive, Penang',
          duration: '1.5h',
          type: 'food',
          image:
              'https://images.unsplash.com/photo-1750574500723-41b37958116b?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
          description:
              "Penang's most loved Char Koay Teow, Assam Laksa & Cendol.",
          lat: 5.4367,
          lng: 100.3135,
          city: 'George Town, Penang',
        ),
        Activity(
          time: '14:30',
          title: 'Kek Lok Si Temple',
          location: 'Air Itam, Penang',
          duration: '2h',
          type: 'culture',
          image:
              'https://images.unsplash.com/photo-1678782915569-c10468c7ff7a?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
          description: "Southeast Asia's largest Buddhist temple on a hilltop.",
          lat: 5.3964,
          lng: 100.2730,
          city: 'George Town, Penang',
        ),
      ],
    ),
  ],
);

TripItinerary getItineraryForState(String stateId, String startDate) {
  switch (stateId) {
    case 'penang':
      return kPenangItinerary;
    case 'kedah':
      return TripItinerary(
        destination: 'Langkawi, Kedah',
        stateId: 'kedah',
        coverImage:
            'https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600',
        weatherTemp: '31°C',
        weatherCondition: 'Sunny',
        weatherRain: 15,
        documents: _kDefaultDocs,
        clothingPacking: [
          'Light summer clothing',
          'Beach wear',
          'Comfortable sandals',
          'Hat & sunglasses',
        ],
        essentialsPacking: [
          "Touch 'n Go card",
          'Portable charger',
          'Sun cream SPF50+',
          'Insect repellent',
        ],
        days: [
          DayPlan(
            day: 1,
            date: startDate,
            activities: [
              Activity(
                time: '09:00',
                title: 'Langkawi Sky Bridge',
                location: 'Gunung Mat Cincang',
                duration: '3h',
                type: 'nature',
                image:
                    'https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description:
                    '125m curved suspension bridge over jungle canopy.',
              ),
              Activity(
                time: '13:00',
                title: 'Cenang Beach & Seafood',
                location: 'Pantai Cenang',
                duration: '2h',
                type: 'food',
                image:
                    'https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: 'Fresh seafood by the beach.',
              ),
              Activity(
                time: '16:00',
                title: 'Kilim Karst Geoforest',
                location: 'Kilim River',
                duration: '2h',
                type: 'nature',
                image:
                    'https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: 'Mangrove boat tour with eagles & bats.',
              ),
            ],
          ),
        ],
      );
    case 'melaka':
      return TripItinerary(
        destination: 'Melaka, Malaysia',
        stateId: 'melaka',
        coverImage:
            'https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600',
        weatherTemp: '30°C',
        weatherCondition: 'Partly Cloudy',
        weatherRain: 25,
        documents: _kDefaultDocs,
        clothingPacking: [
          'Light clothing',
          'Comfortable walking shoes',
          'Modest attire',
          'Umbrella',
        ],
        essentialsPacking: [
          "Touch 'n Go card",
          'Portable charger',
          'Sun cream SPF50+',
          'Camera',
        ],
        days: [
          DayPlan(
            day: 1,
            date: startDate,
            activities: [
              Activity(
                time: '09:00',
                title: "A Famosa & St Paul's Hill",
                location: 'Heritage Zone, Melaka',
                duration: '2h',
                type: 'culture',
                image:
                    'https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: '16th-century Portuguese fortress ruins.',
              ),
              Activity(
                time: '12:00',
                title: 'Jonker Street Food Tour',
                location: 'Jonker Walk, Melaka',
                duration: '2h',
                type: 'food',
                image:
                    'https://images.unsplash.com/photo-1689198920518-39a33be29d2b?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: 'Cendol, Nyonya Laksa & Chicken Rice Balls.',
              ),
              Activity(
                time: '15:00',
                title: 'Baba Nyonya Heritage Museum',
                location: 'Heeren Street, Melaka',
                duration: '1.5h',
                type: 'culture',
                image:
                    'https://images.unsplash.com/photo-1651607770337-2b3c011c4322?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: 'Peranakan Chinese culture & antiques.',
              ),
            ],
          ),
        ],
      );
    case 'pahang':
      return TripItinerary(
        destination: 'Cameron Highlands, Pahang',
        stateId: 'pahang',
        coverImage:
            'https://images.unsplash.com/photo-1651608100799-6fcf6af041ec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600',
        weatherTemp: '19°C',
        weatherCondition: 'Cool & Misty',
        weatherRain: 55,
        documents: _kDefaultDocs,
        clothingPacking: [
          'Warm jacket',
          'Long trousers',
          'Walking boots',
          'Rain jacket',
        ],
        essentialsPacking: [
          "Touch 'n Go card",
          'Portable charger',
          'Insect repellent',
          'Camera',
        ],
        days: [
          DayPlan(
            day: 1,
            date: startDate,
            activities: [
              Activity(
                time: '09:00',
                title: 'BOH Tea Plantation Tour',
                location: 'Sungai Palas, Cameron',
                duration: '2.5h',
                type: 'nature',
                image:
                    'https://images.unsplash.com/photo-1651608100799-6fcf6af041ec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: 'Walk through endless green tea terraces.',
              ),
              Activity(
                time: '12:30',
                title: 'Strawberry Picking Farm',
                location: 'Tringkap, Cameron',
                duration: '1.5h',
                type: 'nature',
                image:
                    'https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: 'Pick fresh strawberries and try local preserves.',
              ),
              Activity(
                time: '15:00',
                title: 'Mossy Forest Hike',
                location: 'Gunung Brinchang',
                duration: '2h',
                type: 'nature',
                image:
                    'https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: 'Cloud forest trek at 2000m altitude.',
              ),
            ],
          ),
        ],
      );
    case 'sabah':
      return TripItinerary(
        destination: 'Kota Kinabalu, Sabah',
        stateId: 'sabah',
        coverImage:
            'https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600',
        weatherTemp: '28°C',
        weatherCondition: 'Sunny',
        weatherRain: 20,
        documents: _kDefaultDocs,
        clothingPacking: [
          'Hiking gear',
          'Light summer clothing',
          'Swimwear',
          'Comfortable sandals',
        ],
        essentialsPacking: [
          'Passport (East Malaysia requires it)',
          'Portable charger',
          'Sun cream SPF50+',
          'Insect repellent',
        ],
        days: [
          DayPlan(
            day: 1,
            date: startDate,
            activities: [
              Activity(
                time: '06:00',
                title: 'Mount Kinabalu Base Trek',
                location: 'Kundasang, Sabah',
                duration: '4h',
                type: 'nature',
                image:
                    'https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: "Southeast Asia's highest peak at 4095m.",
              ),
              Activity(
                time: '12:00',
                title: 'KK Waterfront Seafood',
                location: 'KK Waterfront',
                duration: '1.5h',
                type: 'food',
                image:
                    'https://images.unsplash.com/photo-1689198920518-39a33be29d2b?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: 'Fresh seafood overlooking the South China Sea.',
              ),
              Activity(
                time: '15:00',
                title: 'Tunku Abdul Rahman Marine Park',
                location: 'KK Islands, Sabah',
                duration: '3h',
                type: 'nature',
                image:
                    'https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
                description: 'Snorkelling & diving around 5 pristine islands.',
              ),
            ],
          ),
        ],
      );
    default:
      return kKLItinerary;
  }
}

// ── Mock dashboard trips ───────────────────────────────────────────────────────

const kMockTrips = <MockTrip>[
  MockTrip(
    id: '1',
    destination: 'Kuala Lumpur, Malaysia',
    state: 'Federal Territory',
    dates: 'Apr 15 – Apr 17, 2026',
    daysUntil: 9,
    image:
        'https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600',
    optimizedRoute: true,
    transport: '🚇 LRT + Grab',
  ),
  MockTrip(
    id: '2',
    destination: 'Penang, Malaysia',
    state: 'Pulau Pinang',
    dates: 'May 10 – May 13, 2026',
    daysUntil: 34,
    image:
        'https://images.unsplash.com/photo-1579962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=600',
    optimizedRoute: false,
    transport: '🚗 Grab + Bus',
  ),
];

// ── Trending destinations ─────────────────────────────────────────────────────

const kTrendingDestinations = <TrendingDestination>[
  TrendingDestination(
    name: 'Langkawi',
    state: 'Kedah',
    trending: '+41%',
    image:
        'https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=300',
  ),
  TrendingDestination(
    name: 'Cameron Highlands',
    state: 'Pahang',
    trending: '+29%',
    image:
        'https://images.unsplash.com/photo-1651608100799-6fcf6af041ec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=300',
  ),
  TrendingDestination(
    name: 'Melaka',
    state: 'Heritage City',
    trending: '+23%',
    image:
        'https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=300',
  ),
  TrendingDestination(
    name: 'Kota Kinabalu',
    state: 'Sabah',
    trending: '+19%',
    image:
        'https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=300',
  ),
];

// ── Community itineraries ─────────────────────────────────────────────────────

const kCommunityItineraries = <CommunityItinerary>[
  CommunityItinerary(
    id: 1,
    destination: 'Kuala Lumpur City Break',
    state: 'Federal Territory',
    author: 'Ahmad Farid',
    duration: '3 days',
    rating: 4.9,
    reviews: 214,
    likes: 1204,
    image:
        'https://images.unsplash.com/photo-1678360764243-573edfdb5bec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
    tags: ['City', 'Food', 'Sightseeing'],
    description:
        'KLCC, Batu Caves, Bukit Bintang & the best Nasi Lemak spots in KL.',
    transport: '🚇 LRT + Grab',
  ),
  CommunityItinerary(
    id: 2,
    destination: 'Penang Heritage & Hawker Trail',
    state: 'Pulau Pinang',
    author: 'Mei Ling Tan',
    duration: '4 days',
    rating: 5.0,
    reviews: 389,
    likes: 2876,
    image:
        'https://images.unsplash.com/photo-1579962739266-68f945f7d3a7?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
    tags: ['Heritage', 'Food', 'Culture'],
    description:
        'George Town murals, Kek Lok Si, Penang Hill & the ultimate hawker food crawl.',
    transport: '🚗 Grab + Bus',
  ),
  CommunityItinerary(
    id: 3,
    destination: 'Langkawi Island Escape',
    state: 'Kedah',
    author: 'Nurul Hana',
    duration: '5 days',
    rating: 4.8,
    reviews: 176,
    likes: 987,
    image:
        'https://images.unsplash.com/photo-1689610162034-aba692353a12?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
    tags: ['Beach', 'Nature', 'Relaxation'],
    description:
        'Sky Bridge, Kilim Mangroves, Cenang beach & duty-free shopping.',
    transport: '🚙 Rent-a-Car',
  ),
  CommunityItinerary(
    id: 4,
    destination: 'Cameron Highlands Cool Escape',
    state: 'Pahang',
    author: 'David Lim',
    duration: '3 days',
    rating: 4.7,
    reviews: 142,
    likes: 734,
    image:
        'https://images.unsplash.com/photo-1651608100799-6fcf6af041ec?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
    tags: ['Nature', 'Tea', 'Relaxation'],
    description:
        'BOH Tea Plantation, strawberry farms & misty mossy forest hikes.',
    transport: '🚙 Rent-a-Car',
  ),
  CommunityItinerary(
    id: 5,
    destination: 'Melaka Historical Walk',
    state: 'Melaka',
    author: 'Siti Rahayu',
    duration: '2 days',
    rating: 4.9,
    reviews: 298,
    likes: 1567,
    image:
        'https://images.unsplash.com/photo-1703667863795-5f7ec034e05f?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
    tags: ['Heritage', 'Food', 'History'],
    description:
        'A Famosa, Jonker Street night market & authentic Nyonya cuisine.',
    transport: '🚗 Grab + Walk',
  ),
  CommunityItinerary(
    id: 6,
    destination: 'Sabah Wild Adventure',
    state: 'Sabah',
    author: 'James Ongkili',
    duration: '7 days',
    rating: 5.0,
    reviews: 89,
    likes: 643,
    image:
        'https://images.unsplash.com/photo-1697212187378-31138d145e51?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&q=80&w=400',
    tags: ['Adventure', 'Nature', 'Diving'],
    description:
        'Mt Kinabalu base trek, Sipadan diving & Kota Kinabalu waterfront.',
    transport: '🚙 Rent-a-Car + Boat',
  ),
];

// ── Type color helpers ────────────────────────────────────────────────────────

Color activityTypeBg(String type) {
  switch (type) {
    case 'food':
      return kOrange100;
    case 'culture':
      return const Color(0xFFF5F3FF);
    case 'shopping':
      return const Color(0xFFFDF2F8);
    case 'nature':
      return kGreen100;
    default:
      return kBlue100;
  }
}

Color activityTypeText(String type) {
  switch (type) {
    case 'food':
      return kOrange700;
    case 'culture':
      return kPurple700;
    case 'shopping':
      return kPink500;
    case 'nature':
      return kGreen700;
    default:
      return kBlue700;
  }
}

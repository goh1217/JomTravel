import '../data/malaysia_data.dart' show classifyActivityType;

/// Represents a single attraction candidate in the pre-selection screen.
///
/// AI-suggested attractions are created with [isCustom] = false and
/// [isSelected] = true by default. User-added ones have [isCustom] = true.
class AttractionCandidate {
  final String name;
  final String location;
  final double estimatedCost; // entry fee per pax (MYR)
  final String duration; // e.g. "2h", "Half Day"
  final bool isCustom;
  final String category; // e.g. "culture", "food", "nature"
  final String description;
  String? image;
  bool isSelected;

  /// 'outdoor' | 'indoor' | 'mixed' — drives the indoor-only filter.
  final String activityType;

  // ── Business-listing identity ──────────────────────────────────────────────
  // Populated when this candidate came from a saved business listing, so the
  // owner's authoritative data survives the AI round-trip (no Google lookup).
  final double? lat;
  final double? lng;
  final String? placeId;
  final String? businessId;
  final List<String> photoUrls;

  /// Listing business type (e.g. 'Restaurant', 'Cafe') + opening hours, so the
  /// AI can slot dining spots as meals/snacks at sensible, open times.
  final String? businessType;
  final String? operatingHours;

  AttractionCandidate({
    required this.name,
    required this.location,
    required this.estimatedCost,
    required this.duration,
    required this.isCustom,
    this.category = 'sightseeing',
    this.description = '',
    this.image,
    this.isSelected = true,
    this.activityType = 'mixed',
    this.lat,
    this.lng,
    this.placeId,
    this.businessId,
    this.photoUrls = const [],
    this.businessType,
    this.operatingHours,
  });

  /// True when this is a dining/food business (drives meal scheduling).
  bool get isDining {
    final t = (businessType ?? '').toLowerCase();
    return t == 'restaurant' || t == 'cafe' || category.toLowerCase() == 'food';
  }

  /// Constructs from a Gemini JSON map. Falls back to the heuristic when the
  /// AI omitted `activityType`.
  factory AttractionCandidate.fromJson(Map<String, dynamic> json) {
    final name = json['name']?.toString() ?? '';
    final category = json['category']?.toString() ?? 'sightseeing';
    final description = json['description']?.toString() ?? '';
    final rawType = (json['activityType']?.toString() ?? '').toLowerCase();
    final activityType = (rawType == 'outdoor' ||
            rawType == 'indoor' ||
            rawType == 'mixed')
        ? rawType
        : classifyActivityType(
            type: category, title: name, description: description);

    return AttractionCandidate(
      name: name,
      location: json['location']?.toString() ?? '',
      estimatedCost: (json['estimatedCost'] as num?)?.toDouble() ?? 0,
      duration: json['duration']?.toString() ?? '1h',
      isCustom: false,
      category: category,
      description: description,
      activityType: activityType,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'location': location,
        'estimatedCost': estimatedCost,
        'duration': duration,
        'isCustom': isCustom,
        'category': category,
        'description': description,
        'activityType': activityType,
      };
}

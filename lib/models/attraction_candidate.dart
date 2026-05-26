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
  });

  /// Constructs from a Gemini JSON map.
  factory AttractionCandidate.fromJson(Map<String, dynamic> json) {
    return AttractionCandidate(
      name: json['name']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      estimatedCost: (json['estimatedCost'] as num?)?.toDouble() ?? 0,
      duration: json['duration']?.toString() ?? '1h',
      isCustom: false,
      category: json['category']?.toString() ?? 'sightseeing',
      description: json['description']?.toString() ?? '',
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
      };
}

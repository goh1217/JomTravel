import 'package:cloud_firestore/cloud_firestore.dart';

/// A business owner's tourist-attraction listing, stored as a document in the
/// `businesses` collection.
///
/// The registration flow ([AuthService.registerBusiness]) seeds a skeletal doc
/// (ownerId / businessName / businessType / state / status). The create-listing
/// form enriches it (or creates additional listing docs) with the fields below.
class BusinessListing {
  final String id;
  final String ownerId;
  final String name;
  final String businessType;
  final String category;
  final String description;
  final String state;
  final String address;
  final double? lat;
  final double? lng;
  final String? placeId;
  /// Human-readable hours string for display (built from [hoursData]).
  final String operatingHours;

  /// Structured per-day hours used to prefill the editor:
  /// { 'Monday': {'closed':bool,'h24':bool,'open':'HH:mm','close':'HH:mm'}, ... }
  final Map<String, dynamic> hoursData;

  /// Any of 'Halal', 'Vegetarian', 'Vegan', 'Gluten-Free'. Empty for non-food.
  final List<String> dietaryOptions;
  final List<String> photoUrls;

  /// Entry fee per pax (MYR). Feeds the traveler budget calculation.
  final double estimatedCost;
  final String status; // 'pending' | 'approved' | 'rejected'
  final String? rejectionReason;
  final int viewCount;
  final int saveCount;
  final Map<String, int> monthlyViews;
  final Map<String, int> monthlySaves;

  const BusinessListing({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.businessType,
    required this.category,
    required this.description,
    required this.state,
    required this.address,
    this.lat,
    this.lng,
    this.placeId,
    required this.operatingHours,
    required this.hoursData,
    required this.dietaryOptions,
    required this.photoUrls,
    required this.estimatedCost,
    required this.status,
    this.rejectionReason,
    required this.viewCount,
    required this.saveCount,
    required this.monthlyViews,
    required this.monthlySaves,
  });

  /// Firestore month bucket key for [date], e.g. "2026-06".
  static String monthKey([DateTime? date]) {
    final d = date ?? DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}';
  }

  int get viewsThisMonth => monthlyViews[monthKey()] ?? 0;
  int get savesThisMonth => monthlySaves[monthKey()] ?? 0;

  /// True when the listing still needs the owner to fill in its details
  /// (the auto-created registration doc has no [name]/[category]/[address]).
  bool get isIncomplete =>
      name.trim().isEmpty || category.trim().isEmpty || address.trim().isEmpty;

  String? get coverPhoto => photoUrls.isNotEmpty ? photoUrls.first : null;

  factory BusinessListing.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final loc = data['location'] as Map<String, dynamic>?;

    return BusinessListing(
      id: doc.id,
      ownerId: data['ownerId'] as String? ?? '',
      // Fall back to the registration's businessName when no explicit name yet.
      name: (data['name'] as String?) ?? (data['businessName'] as String?) ?? '',
      businessType: data['businessType'] as String? ?? '',
      category: data['category'] as String? ?? '',
      description: data['description'] as String? ?? '',
      state: data['state'] as String? ?? '',
      address: (loc?['address'] as String?) ?? '',
      lat: (loc?['lat'] as num?)?.toDouble(),
      lng: (loc?['lng'] as num?)?.toDouble(),
      placeId: loc?['placeId'] as String?,
      operatingHours: data['operatingHours'] as String? ?? '',
      hoursData: (data['hoursData'] as Map<String, dynamic>?) ?? const {},
      dietaryOptions:
          (data['dietaryOptions'] as List<dynamic>?)?.cast<String>() ?? const [],
      photoUrls:
          (data['photoUrls'] as List<dynamic>?)?.cast<String>() ?? const [],
      estimatedCost: (data['estimatedCost'] as num?)?.toDouble() ?? 0,
      status: data['status'] as String? ?? 'pending',
      rejectionReason: data['rejectionReason'] as String?,
      viewCount: (data['viewCount'] as num?)?.toInt() ?? 0,
      saveCount: (data['saveCount'] as num?)?.toInt() ?? 0,
      monthlyViews: _intMap(data['monthlyViews']),
      monthlySaves: _intMap(data['monthlySaves']),
    );
  }

  static Map<String, int> _intMap(dynamic raw) {
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k.toString(), (v as num).toInt()));
    }
    return {};
  }

  /// The detail fields written by the create/edit-listing form. Counters and
  /// `status` are managed separately so editing never resets them.
  Map<String, dynamic> toDetailMap() => {
        'name': name,
        'businessType': businessType,
        'category': category,
        'description': description,
        'state': state,
        'location': {
          'address': address,
          'lat': lat,
          'lng': lng,
          'placeId': placeId,
        },
        'operatingHours': operatingHours,
        'hoursData': hoursData,
        'dietaryOptions': dietaryOptions,
        'photoUrls': photoUrls,
        'estimatedCost': estimatedCost,
      };
}

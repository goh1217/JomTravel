import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/malaysia_data.dart';
import '../data/my_state_holidays.dart';
import '../services/places_service.dart';

/// Rebuilds a [TripItinerary] from a raw Firestore document map.
///
/// This function is shared by [MyTripsScreen], [TravelerHomeScreen], and
/// [ProfileScreen] so that Firestore → UI reconstruction logic lives in one place.
///
/// [fetchPhotos] controls whether to hit the Places API for images (slower but
/// shows real photos). Pass `false` for list-view cards where speed matters.
Future<TripItinerary> rebuildItineraryFromFirestore(
  Map<String, dynamic> doc, {
  bool fetchPhotos = true,
}) async {
  final generatedPlan = doc['generatedPlan'] as Map<String, dynamic>? ?? {};
  final destination = doc['destination'] as String? ?? 'Malaysia';
  final tripSummary =
      generatedPlan['tripSummary'] as Map<String, dynamic>? ?? {};
  final dailyItinerary =
      generatedPlan['dailyItinerary'] as List<dynamic>? ?? [];
  final requiredDocs =
      generatedPlan['requiredDocuments'] as List<dynamic>? ?? [];
  final packingList = generatedPlan['packingList'] as List<dynamic>? ?? [];

  // ── Cover image ──────────────────────────────────────────────────────────────
  String coverImage =
      doc['coverImageUrl'] as String? ??
      'https://images.unsplash.com/photo-1596422846543-74c6ca7ca3d2?auto=format&fit=crop&q=80&w=800';

  if (fetchPhotos &&
      (doc['coverImageUrl'] == null ||
          (doc['coverImageUrl'] as String).isEmpty)) {
    try {
      final placesSvc = PlacesService();
      final placeInfo = await placesSvc.getPlaceInfo(destination, '');
      if (placeInfo != null && placeInfo.photoNames.isNotEmpty) {
        coverImage = placesSvc.photoUrl(
          placeInfo.photoNames.first,
          maxWidth: 800,
        );
      }
    } catch (_) {}
  }

  // ── Packing ──────────────────────────────────────────────────────────────────
  final clothing = <String>[];
  final essentials = <String>[];
  for (final p in packingList) {
    final cat = (p['category'] as String?)?.toLowerCase() ?? '';
    final items = List<String>.from(p['items'] ?? []);
    if (cat.contains('cloth')) {
      clothing.addAll(items);
    } else {
      essentials.addAll(items);
    }
  }

  // ── Daily itinerary ──────────────────────────────────────────────────────────
  final parsedDays = <DayPlan>[];
  final placesSvc = PlacesService();

  for (final d in dailyItinerary) {
    final dayNum = d['day'] as int? ?? 1;
    final activities = d['activities'] as List<dynamic>? ?? [];
    final parsedActs = <Activity>[];

    for (final a in activities) {
      final name = a['name']?.toString() ?? '';
      String actImage =
          'https://images.unsplash.com/photo-1596422846543-74c6ca7ca3d2?auto=format&fit=crop&q=80&w=400';
      double? lat = (a['lat'] as num?)?.toDouble();
      double? lng = (a['lng'] as num?)?.toDouble();
      String? placeId = a['placeId']?.toString();

      // Business-listing activity: the owner's data is authoritative. Use the
      // stored photos/coords and DO NOT hit Google (which resolves the wrong
      // place by name).
      final businessId = a['businessId']?.toString();
      final ownerPhotos =
          (a['photoUrls'] as List<dynamic>?)?.cast<String>() ?? const [];

      if (businessId != null && businessId.isNotEmpty) {
        if (ownerPhotos.isNotEmpty) actImage = ownerPhotos.first;
      } else if (fetchPhotos) {
        try {
          final placeInfo = await placesSvc.getPlaceInfo(name, destination);
          if (placeInfo != null) {
            if (placeInfo.photoNames.isNotEmpty) {
              actImage = placesSvc.photoUrl(
                placeInfo.photoNames.first,
                maxWidth: 400,
              );
            }
            lat = placeInfo.lat;
            lng = placeInfo.lng;
            placeId = placesSvc.getCachedPlaceId(name, destination);
          }
        } catch (_) {}
      }

      final rawType = a['category']?.toString() ?? 'sightseeing';
      final rawDesc = a['description']?.toString() ?? '';
      final rawActivityType = (a['activityType']?.toString() ?? '').toLowerCase();
      // Prefer the AI-supplied value; otherwise infer from category + name.
      final activityType = (rawActivityType == 'outdoor' ||
              rawActivityType == 'indoor' ||
              rawActivityType == 'mixed')
          ? rawActivityType
          : classifyActivityType(
              type: rawType,
              title: name,
              description: rawDesc,
            );

      final ownerHours = a['operatingHours']?.toString();
      parsedActs.add(Activity(
        time: a['time']?.toString() ?? '',
        title: name,
        location: a['location']?.toString() ?? '',
        duration: a['duration']?.toString() ?? '1h – 2h',
        type: rawType,
        image: actImage,
        description: rawDesc,
        // Owner's structured hours take precedence for listing activities.
        openingHours: (ownerHours != null && ownerHours.trim().isNotEmpty)
            ? ownerHours
            : '9:00 AM – 6:00 PM',
        photos: ownerPhotos.length > 1 ? ownerPhotos.sublist(1) : const [],
        lat: lat,
        lng: lng,
        placeId: placeId,
        city: destination,
        activityType: activityType,
        businessId: businessId,
        ownerNote: a['ownerNote']?.toString(),
        businessType: a['businessType']?.toString(),
      ));
    }

    parsedDays.add(
      DayPlan(
        day: dayNum,
        date: d['date']?.toString() ?? '',
        activities: parsedActs,
      ),
    );
  }

  // ── Documents ────────────────────────────────────────────────────────────────
  final parsedDocs = requiredDocs
      .map(
        (doc) =>
            TripDocument(name: doc['name']?.toString() ?? '', verified: false),
      )
      .toList();

  return TripItinerary(
    id: doc['id'] as String?,
    destination: tripSummary['destination']?.toString() ?? destination,
    // Derive the state from the destination text so state-specific public
    // holidays resolve. Falls back to 'custom' (federal-only) when unknown.
    stateId: resolveStateId(
      tripSummary['destination']?.toString() ?? destination,
    ),
    coverImage: coverImage,
    weatherTemp: '30°C',
    weatherCondition: 'Tropical',
    weatherRain: 20,
    days: parsedDays,
    documents: parsedDocs,
    clothingPacking: clothing,
    essentialsPacking: essentials,
  );
}

/// Lightweight summary model used for trip list cards (no Places API calls).
class TripCardInfo {
  final String id;
  final String destination;
  final String startDate;
  final String endDate;
  final String budget;
  final int travelers;
  final int durationDays;
  final String coverImageUrl;
  final DateTime createdAt;
  final Map<String, dynamic> rawDoc;

  const TripCardInfo({
    required this.id,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.budget,
    required this.travelers,
    required this.durationDays,
    required this.coverImageUrl,
    required this.createdAt,
    required this.rawDoc,
  });

  factory TripCardInfo.fromFirestore(String docId, Map<String, dynamic> data) {
    final plan = data['generatedPlan'] as Map<String, dynamic>? ?? {};
    final summary = plan['tripSummary'] as Map<String, dynamic>? ?? {};

    DateTime createdAt = DateTime.now();
    if (data['createdAt'] is Timestamp) {
      createdAt = (data['createdAt'] as Timestamp).toDate();
    }

    final startRaw = data['startDate'] as String? ?? '';
    final endRaw = data['endDate'] as String? ?? '';

    String fmtDate(String iso) {
      if (iso.isEmpty) return '';
      try {
        final d = DateTime.parse(iso);
        const months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        return '${d.day} ${months[d.month - 1]}';
      } catch (_) {
        return iso;
      }
    }

    final rawDoc = Map<String, dynamic>.from(data);
    rawDoc['id'] = docId;

    return TripCardInfo(
      id: docId,
      destination: data['destination'] as String? ?? 'Unknown',
      startDate: fmtDate(startRaw),
      endDate: fmtDate(endRaw),
      budget: data['budget'] as String? ?? 'moderate',
      travelers: (data['travelers'] as num?)?.toInt() ?? 1,
      durationDays: (summary['durationDays'] as num?)?.toInt() ?? 1,
      coverImageUrl:
          data['coverImageUrl'] as String? ??
          'https://images.unsplash.com/photo-1596422846543-74c6ca7ca3d2?auto=format&fit=crop&q=80&w=600',
      createdAt: createdAt,
      rawDoc: rawDoc,
    );
  }
}

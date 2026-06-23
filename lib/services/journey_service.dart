import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/published_journey.dart';

/// Publishing a trip to the Community feed, and cloning a published journey
/// back into a traveler's own `trips`.
class JourneyService {
  final _fs = FirebaseFirestore.instance;

  /// Publishes [tripData] (a trip's raw Firestore map, e.g. `TripCardInfo.rawDoc`)
  /// as a [PublishedJourney]. Returns the new journey document id.
  Future<String> publishTrip({
    required Map<String, dynamic> tripData,
    required String authorId,
    required String authorName,
    String? title,
    String description = '',
  }) async {
    final plan = tripData['generatedPlan'] as Map<String, dynamic>? ?? {};
    final summary = plan['tripSummary'] as Map<String, dynamic>? ?? {};
    final destination = tripData['destination'] as String? ?? 'Malaysia';
    final durationDays = (summary['durationDays'] as num?)?.toInt() ?? 1;

    // Strip identity/ownership fields from the cloneable payload.
    final cloneable = Map<String, dynamic>.from(tripData)
      ..remove('id')
      ..remove('userId')
      ..remove('createdAt');

    final cleanTitle = (title ?? '').trim();
    final doc = await _fs.collection('publishedJourneys').add({
      'authorId': authorId,
      'authorName': authorName,
      'title': cleanTitle.isEmpty ? '$durationDays-Day $destination Trip' : cleanTitle,
      'description': description.trim(),
      'destination': destination,
      'startDate': tripData['startDate'] as String? ?? '',
      'endDate': tripData['endDate'] as String? ?? '',
      'budget': tripData['budget'] as String? ?? 'moderate',
      'travelers': (tripData['travelers'] as num?)?.toInt() ?? 1,
      'durationDays': durationDays,
      'stopCount': _countStops(plan),
      'coverImageUrl': tripData['coverImageUrl'] as String? ?? '',
      'tags': _deriveTags(plan, destination),
      'likeCount': 0,
      'cloneCount': 0,
      'tripData': cloneable,
      'sourceTripId': tripData['id'],
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Total number of activities across all days.
  int _countStops(Map<String, dynamic> plan) {
    var n = 0;
    for (final d in (plan['dailyItinerary'] as List<dynamic>? ?? [])) {
      n += ((d as Map)['activities'] as List<dynamic>? ?? []).length;
    }
    return n;
  }

  /// Clones [journey] into a new `trips` document owned by [uid] and bumps the
  /// journey's clone counter. Returns the new trip id.
  Future<String> cloneJourney({
    required PublishedJourney journey,
    required String uid,
  }) async {
    final trip = Map<String, dynamic>.from(journey.tripData)
      ..['userId'] = uid
      ..['destination'] = journey.destination
      ..['coverImageUrl'] = journey.coverImageUrl
      ..['clonedFrom'] = journey.id
      ..['createdAt'] = FieldValue.serverTimestamp();

    final ref = await _fs.collection('trips').add(trip);

    await _fs.collection('publishedJourneys').doc(journey.id).update({
      'cloneCount': FieldValue.increment(1),
    });
    return ref.id;
  }

  /// Distinct activity categories in the plan plus the destination, used as
  /// filter chips in the Community feed.
  List<String> _deriveTags(Map<String, dynamic> plan, String destination) {
    final tags = <String>{};
    final days = plan['dailyItinerary'] as List<dynamic>? ?? [];
    for (final d in days) {
      final acts = (d as Map)['activities'] as List<dynamic>? ?? [];
      for (final a in acts) {
        final cat = (a as Map)['category']?.toString();
        if (cat != null && cat.isNotEmpty) tags.add(cat);
      }
    }
    // First word of the destination (e.g. "Johor Bahru" -> "Johor").
    final firstWord = destination.split(RegExp(r'[ ,]')).firstWhere(
          (w) => w.isNotEmpty,
          orElse: () => '',
        );
    if (firstWord.isNotEmpty) tags.add(firstWord);
    return tags.toList();
  }
}

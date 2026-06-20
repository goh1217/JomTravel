import 'package:cloud_firestore/cloud_firestore.dart';

/// A trip itinerary a traveler has published to the Community feed for others
/// to browse, like and clone. Stored in the `publishedJourneys` collection as a
/// self-contained snapshot (it carries the full `generatedPlan` + trip params so
/// a clone can recreate the trip without touching the author's private trip).
class PublishedJourney {
  final String id;
  final String authorId;
  final String authorName;

  /// Author-supplied title + blurb so same-destination journeys are
  /// distinguishable in the feed.
  final String title;
  final String description;
  final String destination;
  final String startDate;
  final String endDate;
  final String budget;
  final int travelers;
  final int durationDays;
  final int stopCount;
  final String coverImageUrl;
  final List<String> tags;
  final int likeCount;
  final int cloneCount;
  final DateTime createdAt;

  /// Full trip payload (generatedPlan + params) used to clone into `trips`.
  final Map<String, dynamic> tripData;

  const PublishedJourney({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.title,
    required this.description,
    required this.destination,
    required this.startDate,
    required this.endDate,
    required this.budget,
    required this.travelers,
    required this.durationDays,
    required this.stopCount,
    required this.coverImageUrl,
    required this.tags,
    required this.likeCount,
    required this.cloneCount,
    required this.createdAt,
    required this.tripData,
  });

  factory PublishedJourney.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    final destination = data['destination'] as String? ?? 'Malaysia';
    return PublishedJourney(
      id: doc.id,
      authorId: data['authorId'] as String? ?? '',
      authorName: data['authorName'] as String? ?? 'Traveler',
      title: (data['title'] as String?)?.trim().isNotEmpty == true
          ? data['title'] as String
          : destination,
      description: data['description'] as String? ?? '',
      destination: destination,
      startDate: data['startDate'] as String? ?? '',
      endDate: data['endDate'] as String? ?? '',
      budget: data['budget'] as String? ?? 'moderate',
      travelers: (data['travelers'] as num?)?.toInt() ?? 1,
      durationDays: (data['durationDays'] as num?)?.toInt() ?? 1,
      stopCount: (data['stopCount'] as num?)?.toInt() ?? 0,
      coverImageUrl: data['coverImageUrl'] as String? ?? '',
      tags: (data['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
      likeCount: (data['likeCount'] as num?)?.toInt() ?? 0,
      cloneCount: (data['cloneCount'] as num?)?.toInt() ?? 0,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      tripData: (data['tripData'] as Map<String, dynamic>?) ?? const {},
    );
  }

  /// Raw doc shape expected by [rebuildItineraryFromFirestore].
  Map<String, dynamic> toRawDoc() => {
        ...tripData,
        'id': id,
        'destination': destination,
        'coverImageUrl': coverImageUrl,
      };
}

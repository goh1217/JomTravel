/// Parsed response from Places API (New).
///
/// See: https://developers.google.com/maps/documentation/places/web-service/place-details
class PlaceReview {
  final String authorName;
  final String authorPhotoUri;
  final double rating;
  final String text;
  final String relativePublishTimeDescription;

  const PlaceReview({
    required this.authorName,
    required this.authorPhotoUri,
    required this.rating,
    required this.text,
    required this.relativePublishTimeDescription,
  });

  factory PlaceReview.fromJson(Map<String, dynamic> json) {
    return PlaceReview(
      authorName:
          json['authorAttribution']?['displayName'] as String? ?? 'Anonymous',
      authorPhotoUri: json['authorAttribution']?['photoUri'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      text: json['text']?['text'] as String? ?? '',
      relativePublishTimeDescription:
          json['relativePublishTimeDescription'] as String? ?? '',
    );
  }
}

class PlaceDetails {
  final String displayName;
  final String formattedAddress;
  final double? rating;
  final int? userRatingCount;
  final bool? isOpenNow;

  /// Today's opening hours string, e.g. "Monday: 9:00 AM – 10:00 PM"
  final String? todayHours;
  final List<String> weekdayDescriptions;

  /// Photo resource names, e.g. "places/{id}/photos/{ref}"
  /// Build the URL via [PlacesService.photoUrl].
  final List<String> photoNames;
  final double? lat;
  final double? lng;

  final String? editorialSummary;
  final String? websiteUri;
  final String? nationalPhoneNumber;
  final List<PlaceReview> reviews;

  const PlaceDetails({
    required this.displayName,
    required this.formattedAddress,
    this.rating,
    this.userRatingCount,
    this.isOpenNow,
    this.todayHours,
    this.weekdayDescriptions = const [],
    this.photoNames = const [],
    this.lat,
    this.lng,
    this.editorialSummary,
    this.websiteUri,
    this.nationalPhoneNumber,
    this.reviews = const [],
  });

  factory PlaceDetails.fromJson(Map<String, dynamic> json) {
    final displayName =
        (json['displayName'] as Map<String, dynamic>?)?['text'] as String? ??
        '';
    final formattedAddress = json['formattedAddress'] as String? ?? '';
    final rating = (json['rating'] as num?)?.toDouble();
    final userRatingCount = json['userRatingCount'] as int?;

    final openingHours =
        json['currentOpeningHours'] as Map<String, dynamic>? ??
        json['regularOpeningHours'] as Map<String, dynamic>?;
    final isOpenNow = openingHours?['openNow'] as bool?;

    String? todayHours;
    List<String> weekdayDescsList = [];
    if (openingHours != null) {
      final weekdayDescs =
          (openingHours['weekdayDescriptions'] as List<dynamic>?)
              ?.cast<String>();
      if (weekdayDescs != null && weekdayDescs.isNotEmpty) {
        weekdayDescsList = weekdayDescs;
        // weekdayDescriptions[0] = Monday … [6] = Sunday
        final dayOfWeek = DateTime.now().weekday; // 1=Mon, 7=Sun
        final idx = dayOfWeek == 7 ? 6 : dayOfWeek - 1;
        if (idx < weekdayDescs.length) {
          todayHours = weekdayDescs[idx];
        }
      }
    }

    final photoNames =
        (json['photos'] as List<dynamic>?)
            ?.map((p) => (p as Map<String, dynamic>)['name'] as String? ?? '')
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];

    final loc = json['location'] as Map<String, dynamic>?;
    final lat = loc?['latitude'] as double?;
    final lng = loc?['longitude'] as double?;

    final editorialSummary =
        (json['editorialSummary'] as Map<String, dynamic>?)?['text'] as String?;
    final websiteUri = json['websiteUri'] as String?;
    final nationalPhoneNumber = json['nationalPhoneNumber'] as String?;

    final reviews =
        (json['reviews'] as List<dynamic>?)
            ?.map((r) => PlaceReview.fromJson(r as Map<String, dynamic>))
            .toList() ??
        [];

    return PlaceDetails(
      displayName: displayName,
      formattedAddress: formattedAddress,
      rating: rating,
      userRatingCount: userRatingCount,
      isOpenNow: isOpenNow,
      todayHours: todayHours,
      weekdayDescriptions: weekdayDescsList,
      photoNames: photoNames,
      lat: lat,
      lng: lng,
      editorialSummary: editorialSummary,
      websiteUri: websiteUri,
      nationalPhoneNumber: nationalPhoneNumber,
      reviews: reviews,
    );
  }
}

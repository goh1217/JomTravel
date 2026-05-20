/// Parsed response from Places API (New).
///
/// See: https://developers.google.com/maps/documentation/places/web-service/place-details
class PlaceDetails {
  final String displayName;
  final String formattedAddress;
  final double? rating;
  final int? userRatingCount;
  final bool? isOpenNow;
  /// Today's opening hours string, e.g. "Monday: 9:00 AM – 10:00 PM"
  final String? todayHours;
  /// Photo resource names, e.g. "places/{id}/photos/{ref}"
  /// Build the URL via [PlacesService.photoUrl].
  final List<String> photoNames;
  final double? lat;
  final double? lng;

  const PlaceDetails({
    required this.displayName,
    required this.formattedAddress,
    this.rating,
    this.userRatingCount,
    this.isOpenNow,
    this.todayHours,
    this.photoNames = const [],
    this.lat,
    this.lng,
  });

  factory PlaceDetails.fromJson(Map<String, dynamic> json) {
    final displayName =
        (json['displayName'] as Map<String, dynamic>?)?['text'] as String? ??
            '';
    final formattedAddress = json['formattedAddress'] as String? ?? '';
    final rating = (json['rating'] as num?)?.toDouble();
    final userRatingCount = json['userRatingCount'] as int?;

    final openingHours =
        json['currentOpeningHours'] as Map<String, dynamic>?;
    final isOpenNow = openingHours?['openNow'] as bool?;

    String? todayHours;
    if (openingHours != null) {
      final weekdayDescs =
          (openingHours['weekdayDescriptions'] as List<dynamic>?)
              ?.cast<String>();
      if (weekdayDescs != null && weekdayDescs.isNotEmpty) {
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
            ?.map((p) =>
                (p as Map<String, dynamic>)['name'] as String? ?? '')
            .where((s) => s.isNotEmpty)
            .toList() ??
        [];

    final loc = json['location'] as Map<String, dynamic>?;
    final lat = loc?['latitude'] as double?;
    final lng = loc?['longitude'] as double?;

    return PlaceDetails(
      displayName: displayName,
      formattedAddress: formattedAddress,
      rating: rating,
      userRatingCount: userRatingCount,
      isOpenNow: isOpenNow,
      todayHours: todayHours,
      photoNames: photoNames,
      lat: lat,
      lng: lng,
    );
  }
}

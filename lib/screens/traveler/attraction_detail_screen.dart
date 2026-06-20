import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../data/malaysia_data.dart';
import '../../models/place_details.dart';
import '../../services/places_service.dart';

/// Read-only attraction detail screen — shows the activity's photos,
/// opening hours, dietary compatibility, description and location.
class AttractionDetailScreen extends StatefulWidget {
  final Activity activity;
  final VoidCallback? onRemove;

  const AttractionDetailScreen({
    super.key,
    required this.activity,
    this.onRemove,
  });

  @override
  State<AttractionDetailScreen> createState() => _AttractionDetailScreenState();
}

class _AttractionDetailScreenState extends State<AttractionDetailScreen> {
  int _photoIdx = 0;
  PlaceDetails? _placeDetails;
  bool _isLoading = true;

  /// Owner's description fetched live from the listing (always current).
  String? _ownerDesc;

  Activity get _a => widget.activity;

  @override
  void initState() {
    super.initState();
    _fetchPlaceDetails();
  }

  Future<void> _fetchPlaceDetails() async {
    // Business-listing activity: owner data (address + Firestore photos) is
    // authoritative — never override it with a Google Places lookup. Pull the
    // owner's current description live so it shows even on older plans.
    if (_a.businessId != null && _a.businessId!.isNotEmpty) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('businesses')
            .doc(_a.businessId!)
            .get();
        final desc = doc.data()?['description'] as String?;
        if (desc != null && desc.trim().isNotEmpty) _ownerDesc = desc;
      } catch (_) {}
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final service = PlacesService();
    PlaceDetails? details;
    if (_a.placeId != null && _a.placeId!.isNotEmpty) {
      details = await service.fetchPlaceDetails(_a.placeId!);
    } else {
      // No exact Place ID (e.g. a custom-entered place). Search using the saved
      // address as the locality so we resolve the *correct* branch rather than
      // an arbitrary first match for the bare name.
      final locality = (_a.city != null && _a.city!.isNotEmpty)
          ? _a.city!
          : _a.location;
      details = await service.getPlaceInfo(_a.title, locality);
    }
    if (mounted) {
      setState(() {
        _placeDetails = details;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // If Places API gave us photos, we use those, otherwise fallback to local gallery
    final List<String> gallery =
        _placeDetails != null && _placeDetails!.photoNames.isNotEmpty
        ? _placeDetails!.photoNames
              .map((name) => PlacesService().photoUrl(name))
              .toList()
        : _a.gallery;

    // When we have an exact Place ID we trust Google's name/address. Otherwise
    // (custom-entered place) we honor exactly what the user saved, so the detail
    // always matches the address they typed.
    final bool hasExactPlace = _a.placeId != null && _a.placeId!.isNotEmpty;
    final String displayTitle =
        hasExactPlace ? (_placeDetails?.displayName ?? _a.title) : _a.title;
    final String displayAddress = hasExactPlace
        ? (_placeDetails?.formattedAddress.isNotEmpty == true
            ? _placeDetails!.formattedAddress
            : _a.location)
        : (_a.location.isNotEmpty
            ? _a.location
            : (_placeDetails?.formattedAddress ?? ''));
    final String displayAbout =
        _placeDetails?.editorialSummary ?? _a.description;

    // Fallback logic for opening hours
    String displayHours = _a.openingHours;
    if (_placeDetails?.todayHours != null) {
      displayHours = _placeDetails!.todayHours!;
    } else if (_placeDetails?.weekdayDescriptions.isNotEmpty == true) {
      displayHours = _placeDetails!.weekdayDescriptions.first;
    }

    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: Column(
          children: [
            // Hero photo carousel
            SizedBox(
              height: 240,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: gallery.isEmpty ? 1 : gallery.length,
                    onPageChanged: (i) => setState(() => _photoIdx = i),
                    itemBuilder: (_, i) {
                      if (gallery.isEmpty) {
                        return Container(
                          color: kSlate200,
                          child: const Icon(Icons.image, color: kSlate400),
                        );
                      }
                      return Image.network(
                        gallery[i],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: kSlate200,
                          child: const Icon(Icons.image, color: kSlate400),
                        ),
                      );
                    },
                  ),
                  IgnorePointer(
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x66000000), Colors.transparent],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  if (gallery.length > 1)
                    Positioned(
                      bottom: 12,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(gallery.length, (i) {
                          final active = i == _photoIdx;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: active ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: active
                                  ? Colors.white
                                  : Colors.white.withAlpha(120),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          );
                        }),
                      ),
                    ),
                ],
              ),
            ),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  displayTitle,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: kSlate800,
                                  ),
                                ),
                              ),
                              if (_placeDetails?.rating != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: kAmber50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: kAmber200),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        size: 14,
                                        color: kAmber500,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${_placeDetails!.rating}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: kAmber800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 14,
                                color: kSlate500,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  displayAddress,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: kSlate600,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          if (_placeDetails?.nationalPhoneNumber != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.phone,
                                  size: 14,
                                  color: kSlate500,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _placeDetails!.nationalPhoneNumber!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: kSlate600,
                                  ),
                                ),
                              ],
                            ),
                          ],

                          if (_placeDetails?.websiteUri != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.language,
                                  size: 14,
                                  color: kSlate500,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    _placeDetails!.websiteUri!,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: kBlue600,
                                      decoration: TextDecoration.underline,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 16),

                          // Type pill + duration
                          Wrap(
                            spacing: 8,
                            children: [
                              _chip(
                                _a.type.toUpperCase(),
                                activityTypeBg(_a.type),
                                activityTypeText(_a.type),
                              ),
                              _chip('⏱ ${_a.duration}', kSlate100, kSlate700),
                              _chip('🕒 ${_a.time}', kBlue50, kBlue700),
                            ],
                          ),
                          const SizedBox(height: 20),

                          _sectionTitle('About'),
                          Text(
                            displayAbout,
                            style: const TextStyle(
                              fontSize: 13,
                              color: kSlate700,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 20),

                          if (((_ownerDesc?.trim().isNotEmpty ?? false)
                              ? _ownerDesc
                              : _a.ownerNote)?.trim().isNotEmpty ??
                              false) ...[
                            _sectionTitle('From the owner'),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: kBlue50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.verified,
                                      size: 16, color: kBlue700),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      (_ownerDesc?.trim().isNotEmpty ?? false)
                                          ? _ownerDesc!
                                          : _a.ownerNote!,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: kSlate700,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],

                          _sectionTitle('Opening Hours'),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.access_time,
                                size: 16,
                                color: kBlue600,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child:
                                    _placeDetails
                                            ?.weekdayDescriptions
                                            .isNotEmpty ==
                                        true
                                    ? Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: _placeDetails!
                                            .weekdayDescriptions
                                            .map((desc) {
                                              final isToday =
                                                  desc == displayHours;
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 4.0,
                                                ),
                                                child: Text(
                                                  desc,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: isToday
                                                        ? kSlate800
                                                        : kSlate600,
                                                    fontWeight: isToday
                                                        ? FontWeight.bold
                                                        : FontWeight.normal,
                                                  ),
                                                ),
                                              );
                                            })
                                            .toList(),
                                      )
                                    : Text(
                                        displayHours,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: kSlate700,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),


                          if (_placeDetails?.reviews != null &&
                              _placeDetails!.reviews.isNotEmpty) ...[
                            Theme(
                              data: Theme.of(
                                context,
                              ).copyWith(dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                tilePadding: EdgeInsets.zero,
                                childrenPadding: EdgeInsets.zero,
                                title: Row(
                                  children: [
                                    const Text(
                                      'Reviews',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: kSlate800,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${_placeDetails!.userRatingCount ?? 0} reviews',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: kSlate500,
                                      ),
                                    ),
                                  ],
                                ),
                                children: _placeDetails!.reviews
                                    .take(5)
                                    .map((r) => _buildReviewCard(r))
                                    .toList(),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],

                          if (widget.onRemove != null)
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Remove from itinerary'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(color: Colors.red),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                                onPressed: () {
                                  widget.onRemove!();
                                  Navigator.pop(context);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewCard(PlaceReview review) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kSlate200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: kSlate200,
                backgroundImage: review.authorPhotoUri.isNotEmpty
                    ? NetworkImage(review.authorPhotoUri)
                    : null,
                child: review.authorPhotoUri.isEmpty
                    ? const Icon(Icons.person, size: 16, color: kSlate400)
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.authorName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: kSlate800,
                      ),
                    ),
                    Text(
                      review.relativePublishTimeDescription,
                      style: const TextStyle(fontSize: 11, color: kSlate500),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.star, size: 12, color: kAmber500),
                  const SizedBox(width: 2),
                  Text(
                    '${review.rating}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: kSlate700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (review.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.text,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: kSlate600,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: kSlate800,
      ),
    ),
  );

  Widget _chip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

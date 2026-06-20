import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/malaysia_data.dart';
import '../models/place_details.dart';
import '../services/places_service.dart';

/// Bottom sheet shown when a map marker is tapped.
///
/// Shows a photo hero, place name, rating, opening hours, and a
/// "View in Google Maps" deep-link button. Falls back gracefully when
/// the Places API key is unconfigured or the request fails.
class PlaceDetailSheet extends StatefulWidget {
  final Activity activity;
  final PlaceDetails? details;
  final bool isLoading;
  final String? error;

  const PlaceDetailSheet({
    super.key,
    required this.activity,
    this.details,
    this.isLoading = false,
    this.error,
  });

  @override
  State<PlaceDetailSheet> createState() => _PlaceDetailSheetState();
}

class _PlaceDetailSheetState extends State<PlaceDetailSheet> {
  final PageController _pageCtrl = PageController();
  int _photoIndex = 0;

  /// Owner's current description for a business listing (fetched live).
  String? _ownerDesc;

  @override
  void initState() {
    super.initState();
    final bid = widget.activity.businessId;
    if (bid != null && bid.isNotEmpty) _loadOwnerDesc(bid);
  }

  Future<void> _loadOwnerDesc(String businessId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('businesses')
          .doc(businessId)
          .get();
      final desc = doc.data()?['description'] as String?;
      if (mounted && desc != null && desc.trim().isNotEmpty) {
        setState(() => _ownerDesc = desc);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: kSlate200,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (widget.activity.businessId != null &&
              widget.activity.businessId!.isNotEmpty)
            _buildListingContent()
          else if (widget.isLoading)
            _buildLoading()
          else if (widget.details != null)
            _buildContent(widget.details!)
          else
            _buildFallback(),
        ],
      ),
    );
  }

  // ── Loading ───────────────────────────────────────────────────────────────

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(height: 14),
          Text(
            'Loading ${widget.activity.title}…',
            style: const TextStyle(fontSize: 13, color: kSlate500),
          ),
        ],
      ),
    );
  }

  // ── Rich content from Places API ─────────────────────────────────────────

  Widget _buildContent(PlaceDetails d) {
    final photos = d.photoNames;
    final svc = PlacesService();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Photo carousel ──
        if (photos.isNotEmpty)
          Stack(
            children: [
              SizedBox(
                height: 200,
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: photos.length.clamp(1, 5),
                  onPageChanged: (i) => setState(() => _photoIndex = i),
                  itemBuilder: (_, i) => CachedNetworkImage(
                    imageUrl: svc.photoUrl(photos[i]),
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: kSlate100),
                    errorWidget: (_, __, ___) => _photoFallback(),
                  ),
                ),
              ),
              // Page indicator dots
              if (photos.length > 1)
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      photos.length.clamp(1, 5),
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: _photoIndex == i ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _photoIndex == i
                              ? Colors.white
                              : Colors.white54,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          )
        else
          _photoFallback(),

        // ── Details body ──
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Name + open badge
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      d.displayName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: kSlate800,
                      ),
                    ),
                  ),
                  if (d.isOpenNow != null) ...[
                    const SizedBox(width: 8),
                    _openBadge(d.isOpenNow!),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              // Address
              Row(
                children: [
                  const Icon(Icons.location_on, size: 13, color: kSlate400),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      d.formattedAddress,
                      style: const TextStyle(fontSize: 12, color: kSlate500),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Rating row
              if (d.rating != null)
                Row(
                  children: [
                    ...List.generate(5, (i) {
                      final filled = i < d.rating!.floor();
                      final half = !filled && i < d.rating!;
                      return Icon(
                        half ? Icons.star_half : Icons.star,
                        size: 16,
                        color: filled || half
                            ? const Color(0xFFF59E0B)
                            : kSlate200,
                      );
                    }),
                    const SizedBox(width: 6),
                    Text(
                      d.rating!.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: kSlate700,
                      ),
                    ),
                    if (d.userRatingCount != null) ...[
                      const SizedBox(width: 4),
                      Text(
                        '(${_formatCount(d.userRatingCount!)} reviews)',
                        style: const TextStyle(fontSize: 12, color: kSlate400),
                      ),
                    ],
                  ],
                ),
              // Today's hours
              if (d.todayHours != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 13, color: kSlate400),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        d.todayHours!,
                        style: const TextStyle(fontSize: 12, color: kSlate500),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              // View in Google Maps button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _openInMaps(widget.activity),
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('View in Google Maps'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kBlue600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }

  // ── Business listing (owner data: Firestore photos + saved address) ────────

  /// Live owner description if loaded, else the value carried on the activity.
  String _ownerNote(Activity a) {
    if (_ownerDesc != null && _ownerDesc!.trim().isNotEmpty) return _ownerDesc!;
    return a.ownerNote?.trim() ?? '';
  }

  Widget _buildListingContent() {
    final a = widget.activity;
    // Owner photos only — drop the generic placeholder fallback image.
    final photos = a.gallery
        .where((u) => u.isNotEmpty && !u.contains('photo-1596422846543'))
        .toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (photos.isNotEmpty)
          Stack(
            children: [
              SizedBox(
                height: 200,
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: photos.length,
                  onPageChanged: (i) => setState(() => _photoIndex = i),
                  itemBuilder: (_, i) => CachedNetworkImage(
                    imageUrl: photos[i],
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(color: kSlate100),
                    errorWidget: (_, __, ___) => _photoFallback(),
                  ),
                ),
              ),
              if (photos.length > 1)
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      photos.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: _photoIndex == i ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _photoIndex == i ? Colors.white : Colors.white54,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          )
        else
          _photoFallback(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                a.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: kSlate800,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 13, color: kSlate400),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      a.location,
                      style: const TextStyle(fontSize: 12, color: kSlate500),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (a.description.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  a.description,
                  style: const TextStyle(
                      fontSize: 12.5, color: kSlate600, height: 1.4),
                ),
              ],
              if (_ownerNote(a).isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: kBlue50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.verified, size: 14, color: kBlue700),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _ownerNote(a),
                          style: const TextStyle(
                              fontSize: 12, color: kSlate700, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 13, color: kSlate400),
                  const SizedBox(width: 4),
                  Text(
                    a.openingHours,
                    style: const TextStyle(fontSize: 12, color: kSlate500),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _openInMaps(a),
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('View in Google Maps'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kBlue600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ],
    );
  }

  // ── Fallback when Places API unavailable ─────────────────────────────────

  Widget _buildFallback() {
    final a = widget.activity;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            a.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: kSlate800,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.location_on, size: 13, color: kSlate400),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  a.location,
                  style: const TextStyle(fontSize: 12, color: kSlate500),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.access_time, size: 13, color: kSlate400),
              const SizedBox(width: 4),
              Text(
                a.openingHours,
                style: const TextStyle(fontSize: 12, color: kSlate500),
              ),
            ],
          ),
          if (widget.error != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.info_outline, size: 13, color: kAmber500),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    widget.error!,
                    style: const TextStyle(fontSize: 11, color: kAmber700),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openInMaps(a),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: const Text('View in Google Maps'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kBlue600,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _photoFallback() {
    return Container(
      height: 160,
      color: kSlate100,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.image_not_supported_outlined,
              color: kSlate300,
              size: 36,
            ),
            const SizedBox(height: 6),
            Text(
              widget.activity.title,
              style: const TextStyle(fontSize: 12, color: kSlate400),
            ),
          ],
        ),
      ),
    );
  }

  Widget _openBadge(bool isOpen) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isOpen ? kGreen50 : const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isOpen ? kGreen200 : const Color(0xFFFFCDD2)),
      ),
      child: Text(
        isOpen ? 'Open now' : 'Closed',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isOpen ? kGreen700 : const Color(0xFFE53935),
        ),
      ),
    );
  }

  String _formatCount(int n) {
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return n.toString();
  }

  Future<void> _openInMaps(Activity a) async {
    String? placeId;
    if (a.city != null && a.city!.isNotEmpty) {
      placeId = PlacesService().getCachedPlaceId(a.title, a.city!);
    }

    Uri uri;
    if (placeId != null && placeId.isNotEmpty) {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1'
        '&query=${Uri.encodeComponent(a.title)}'
        '&query_place_id=$placeId',
      );
    } else if (a.lat != null && a.lng != null) {
      uri = Uri.parse(
        'geo:${a.lat},${a.lng}?q=${a.lat},${a.lng}(${Uri.encodeComponent(a.title)})',
      );
    } else {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1'
        '&query=${Uri.encodeComponent(a.title)}',
      );
    }
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      debugPrint('[PlaceDetailSheet] Could not launch $uri');
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/malaysia_data.dart';
import '../../models/business_listing.dart';
import '../../widgets/dietary_badge.dart';

/// Traveler-facing read-only detail for an approved business listing.
///
/// On open it increments the listing's `viewCount` + this-month bucket. A
/// Save/bookmark toggle writes to `users/{uid}/savedAttractions/{listingId}`
/// and adjusts `saveCount` + this-month bucket (guarded against double-count).
class BusinessListingDetailScreen extends StatefulWidget {
  final BusinessListing listing;
  const BusinessListingDetailScreen({super.key, required this.listing});

  @override
  State<BusinessListingDetailScreen> createState() =>
      _BusinessListingDetailScreenState();
}

class _BusinessListingDetailScreenState
    extends State<BusinessListingDetailScreen> {
  int _photoIdx = 0;
  bool _saved = false;
  bool _savingBusy = false;

  BusinessListing get _l => widget.listing;
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  DocumentReference<Map<String, dynamic>> get _listingRef =>
      FirebaseFirestore.instance.collection('businesses').doc(_l.id);

  DocumentReference<Map<String, dynamic>>? get _savedRef {
    final uid = _uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('savedAttractions')
        .doc(_l.id);
  }

  @override
  void initState() {
    super.initState();
    _registerView();
    _loadSavedState();
  }

  Future<void> _registerView() async {
    try {
      await _listingRef.update({
        'viewCount': FieldValue.increment(1),
        'monthlyViews.${BusinessListing.monthKey()}': FieldValue.increment(1),
      });
    } catch (_) {
      // View counting is best-effort; never block the screen on it.
    }
  }

  Future<void> _loadSavedState() async {
    final ref = _savedRef;
    if (ref == null) return;
    try {
      final snap = await ref.get();
      if (mounted) setState(() => _saved = snap.exists);
    } catch (_) {}
  }

  Future<void> _toggleSave() async {
    final ref = _savedRef;
    if (ref == null || _savingBusy) return;

    setState(() => _savingBusy = true);
    final monthField = 'monthlySaves.${BusinessListing.monthKey()}';
    try {
      if (_saved) {
        await ref.delete();
        await _listingRef.update({
          'saveCount': FieldValue.increment(-1),
          monthField: FieldValue.increment(-1),
        });
        if (mounted) setState(() => _saved = false);
      } else {
        await ref.set({
          'listingId': _l.id,
          'name': _l.name,
          'address': _l.address,
          'lat': _l.lat,
          'lng': _l.lng,
          'placeId': _l.placeId,
          'category': _l.category,
          'businessType': _l.businessType,
          'state': _l.state,
          'operatingHours': _l.operatingHours,
          'estimatedCost': _l.estimatedCost,
          'description': _l.description,
          'photoUrl': _l.coverPhoto,
          'photoUrls': _l.photoUrls,
          'savedAt': FieldValue.serverTimestamp(),
        });
        await _listingRef.update({
          'saveCount': FieldValue.increment(1),
          monthField: FieldValue.increment(1),
        });
        if (mounted) setState(() => _saved = true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not update save: $e')));
      }
    } finally {
      if (mounted) setState(() => _savingBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photos = _l.photoUrls;
    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: Column(
          children: [
            _buildHero(photos),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _l.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: kSlate800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.location_on,
                            size: 14, color: kSlate500),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _l.address.isEmpty ? _l.state : _l.address,
                            style: const TextStyle(
                                fontSize: 13, color: kSlate600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (_l.category.isNotEmpty)
                          _chip(_l.category.toUpperCase(), kBlue50, kBlue700),
                        if (_l.businessType.isNotEmpty)
                          _chip(_l.businessType, kSlate100, kSlate700),
                        _chip(
                          _l.estimatedCost == 0
                              ? '🎟️ Free'
                              : '🎟️ MYR ${_l.estimatedCost.toStringAsFixed(0)}/pax',
                          kGreen50,
                          kGreen700,
                        ),
                      ],
                    ),
                    if (_l.dietaryOptions.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _l.dietaryOptions
                            .map((d) => DietaryBadge(dietary: d, compact: true))
                            .toList(),
                      ),
                    ],
                    if (_l.description.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _sectionTitle('About'),
                      Text(
                        _l.description,
                        style: const TextStyle(
                            fontSize: 13, color: kSlate700, height: 1.5),
                      ),
                    ],
                    if (_l.operatingHours.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _sectionTitle('Operating Hours'),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.access_time,
                              size: 16, color: kBlue600),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _l.operatingHours,
                              style: const TextStyle(
                                  fontSize: 13, color: kSlate700, height: 1.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            _buildSaveBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHero(List<String> photos) {
    return SizedBox(
      height: 230,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            itemCount: photos.isEmpty ? 1 : photos.length,
            onPageChanged: (i) => setState(() => _photoIdx = i),
            itemBuilder: (_, i) {
              if (photos.isEmpty) {
                return Container(
                  color: kSlate200,
                  child: const Icon(Icons.storefront,
                      color: kSlate400, size: 48),
                );
              }
              return Image.network(
                photos[i],
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: kSlate200,
                  child: const Icon(Icons.image, color: kSlate400),
                ),
              );
            },
          ),
          const IgnorePointer(
            child: DecoratedBox(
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
          if (photos.length > 1)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(photos.length, (i) {
                  final active = i == _photoIdx;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: active ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSaveBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kSlate100)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: FilledButton.icon(
          onPressed: _savingBusy ? null : _toggleSave,
          style: FilledButton.styleFrom(
            backgroundColor: _saved ? kGreen600 : kBlue600,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: _savingBusy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : Icon(_saved ? Icons.bookmark : Icons.bookmark_border),
          label: Text(_saved ? 'Saved' : 'Save Attraction'),
        ),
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

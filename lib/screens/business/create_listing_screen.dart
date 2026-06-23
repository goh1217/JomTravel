import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/malaysia_data.dart';
import '../../models/business_listing.dart';
import '../../services/cloudinary_service.dart';
import '../../services/places_service.dart';
import '../../widgets/dietary_badge.dart';
import '../../widgets/places_autocomplete_field.dart';
import 'listing_submitted_screen.dart';

/// Multi-step form for a business owner to create or edit a tourist-attraction
/// listing. Saves to the `businesses` collection with `status: 'pending'`.
class CreateListingScreen extends StatefulWidget {
  /// When provided, the form edits this listing's document instead of creating
  /// a new one (used to complete the skeletal registration doc or tweak an
  /// existing listing). View/save counters are never touched here.
  final BusinessListing? existing;

  const CreateListingScreen({super.key, this.existing});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  static const _businessTypes = [
    'Restaurant',
    'Hotel',
    'Homestay',
    'Tourist Attraction',
    'Cafe',
    'Others',
  ];
  static const _categories = [
    'sightseeing',
    'food',
    'culture',
    'nature',
    'shopping',
    'relaxation',
  ];
  static const _dietaryChoices = ['Halal', 'Vegetarian', 'Vegan', 'Gluten-Free'];
  static const _dayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _states = [
    'Johor',
    'Kedah',
    'Kelantan',
    'Kuala Lumpur',
    'Labuan',
    'Malacca',
    'Negeri Sembilan',
    'Pahang',
    'Penang',
    'Perak',
    'Perlis',
    'Putrajaya',
    'Sabah',
    'Sarawak',
    'Selangor',
    'Terengganu',
  ];

  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _costCtrl = TextEditingController();

  // Structured per-weekday opening hours.
  final Map<String, _DayHours> _hours = {
    for (final d in _dayNames) d: _DayHours.defaultOpen(),
  };

  /// Dietary preference only matters for food businesses.
  bool get _isFood =>
      _businessType == 'Restaurant' ||
      _businessType == 'Cafe' ||
      _category == 'food';

  String _businessType = 'Tourist Attraction';
  String _category = 'sightseeing';
  String _state = 'Selangor';
  String _address = '';
  double? _lat;
  double? _lng;
  String? _placeId;
  final Set<String> _dietary = {};
  final List<String> _photoUrls = [];

  int _step = 0;
  bool _resolvingPlace = false;
  bool _uploadingPhoto = false;
  bool _saving = false;
  String? _error;

  final _picker = ImagePicker();
  final _cloudinary = CloudinaryService();
  final _places = PlacesService();

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameCtrl.text = e.name;
      _descCtrl.text = e.description;
      if (e.hoursData.isNotEmpty) {
        for (final d in _dayNames) {
          final m = e.hoursData[d];
          if (m is Map) {
            _hours[d] = _DayHours.fromMap(Map<String, dynamic>.from(m));
          }
        }
      }
      if (e.estimatedCost > 0) _costCtrl.text = e.estimatedCost.toStringAsFixed(0);
      if (e.businessType.isNotEmpty) _businessType = e.businessType;
      if (e.category.isNotEmpty) _category = e.category;
      if (e.state.isNotEmpty) _state = e.state;
      _address = e.address;
      _lat = e.lat;
      _lng = e.lng;
      _placeId = e.placeId;
      _dietary.addAll(e.dietaryOptions);
      _photoUrls.addAll(e.photoUrls);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _costCtrl.dispose();
    super.dispose();
  }

  // ── Place resolution ───────────────────────────────────────────────────────

  Future<void> _resolvePlace(String placeId) async {
    setState(() => _resolvingPlace = true);
    try {
      final details = await _places.getPlaceDetails(placeId);
      if (!mounted) return;
      setState(() {
        _placeId = placeId;
        if (details != null) {
          _lat = details.lat;
          _lng = details.lng;
          if (details.formattedAddress.isNotEmpty) {
            _address = details.formattedAddress;
            // Auto-detect the Malaysian state from the address and fill the
            // dropdown.
            final st = _stateFromAddress(details.formattedAddress);
            if (st != null) _state = st;
          }
        }
      });
    } finally {
      if (mounted) setState(() => _resolvingPlace = false);
    }
  }

  /// Detects which of the 16 states an address belongs to, mapped to the exact
  /// dropdown label. Returns null when none matches.
  String? _stateFromAddress(String address) {
    final l = address.toLowerCase();
    const map = {
      'kuala lumpur': 'Kuala Lumpur',
      'putrajaya': 'Putrajaya',
      'labuan': 'Labuan',
      'langkawi': 'Kedah',
      'kedah': 'Kedah',
      'pulau pinang': 'Penang',
      'penang': 'Penang',
      'melaka': 'Malacca',
      'malacca': 'Malacca',
      'johor': 'Johor',
      'kota kinabalu': 'Sabah',
      'sabah': 'Sabah',
      'kuching': 'Sarawak',
      'sarawak': 'Sarawak',
      'cameron': 'Pahang',
      'pahang': 'Pahang',
      'ipoh': 'Perak',
      'perak': 'Perak',
      'selangor': 'Selangor',
      'negeri sembilan': 'Negeri Sembilan',
      'terengganu': 'Terengganu',
      'kelantan': 'Kelantan',
      'perlis': 'Perlis',
    };
    for (final e in map.entries) {
      if (l.contains(e.key) && _states.contains(e.value)) return e.value;
    }
    return null;
  }

  // ── Photos ─────────────────────────────────────────────────────────────────

  Future<void> _pickPhotos() async {
    if (!CloudinaryService.isConfigured) {
      _showError('Photo upload is not configured (Cloudinary keys missing).');
      return;
    }
    // Resize + compress at pick time so we upload ~200–500 KB instead of a
    // multi-MB original — uploads are far faster and rarely time out.
    final List<XFile> picked = await _picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 75,
    );
    if (picked.isEmpty) return;

    setState(() => _uploadingPhoto = true);
    try {
      for (final file in picked) {
        final url = await _cloudinary.uploadImage(file);
        if (url != null) {
          _photoUrls.add(url);
        } else {
          _showError('One photo failed to upload.');
        }
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  // ── Step navigation + validation ─────────────────────────────────────────────

  bool _validateStep(int step) {
    switch (step) {
      case 0:
        if (_nameCtrl.text.trim().isEmpty) {
          _showError('Enter a listing name.');
          return false;
        }
        return true;
      case 1:
        if (_address.trim().isEmpty) {
          _showError('Select a location / address.');
          return false;
        }
        if (_lat == null || _lng == null) {
          _showError(
            'Pick the address from the dropdown suggestions so we can map it '
            '(needed for trip routing).',
          );
          return false;
        }
        return true;
      default:
        return true;
    }
  }

  void _next() {
    if (!_validateStep(_step)) return;
    setState(() {
      _error = null;
      if (_step < 3) _step++;
    });
  }

  void _back() {
    if (_step == 0) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _error = null;
      _step--;
    });
  }

  void _showError(String msg) => setState(() => _error = msg);

  // ── Submit ───────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (!_validateStep(0) || !_validateStep(1)) {
      setState(() => _step = _nameCtrl.text.trim().isEmpty ? 0 : 1);
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _showError('You must be signed in.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final name = _nameCtrl.text.trim();
    final detail = {
      'ownerId': uid,
      'name': name,
      // Keep businessName in sync so the admin review card still renders it.
      'businessName': name,
      'businessType': _businessType,
      'category': _category,
      'description': _descCtrl.text.trim(),
      'state': _state,
      'location': {
        'address': _address.trim(),
        'lat': _lat,
        'lng': _lng,
        'placeId': _placeId,
      },
      'operatingHours': _formatHours(),
      'hoursData': {for (final d in _dayNames) d: _hours[d]!.toMap()},
      'dietaryOptions': _isFood ? _dietary.toList() : <String>[],
      'photoUrls': _photoUrls,
      'estimatedCost': double.tryParse(_costCtrl.text.trim()) ?? 0,
    };

    try {
      final col = FirebaseFirestore.instance.collection('businesses');
      if (_isEdit) {
        // Preserve approval if already approved; otherwise (re)enter the queue.
        final keepApproved = widget.existing!.status == 'approved';
        await col.doc(widget.existing!.id).update({
          ...detail,
          'status': keepApproved ? 'approved' : 'pending',
          'reviewedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await col.add({
          ...detail,
          'status': 'pending',
          'viewCount': 0,
          'saveCount': 0,
          'monthlyViews': <String, int>{},
          'monthlySaves': <String, int>{},
          'createdAt': FieldValue.serverTimestamp(),
        });
        // Log new registration to the admin activity feed.
        await FirebaseFirestore.instance.collection('activity').add({
          'type': 'registered',
          'businessName': name,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ListingSubmittedScreen(isEdit: _isEdit),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Failed to save: $e';
        });
      }
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: kSlate800,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _saving ? null : _back,
        ),
        title: Text(_isEdit ? 'Edit Listing' : 'Create Listing'),
      ),
      body: Column(
        children: [
          _buildStepIndicator(),
          if (_error != null) _buildError(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: switch (_step) {
                0 => _buildBasicsStep(),
                1 => _buildLocationStep(),
                2 => _buildDietaryCostStep(),
                _ => _buildPhotosStep(),
              },
            ),
          ),
          _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    const labels = ['Basics', 'Location', 'Details', 'Photos'];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = i == _step;
          final done = i < _step;
          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: active || done ? kBlue600 : kSlate100,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: done
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: active ? Colors.white : kSlate400,
                          ),
                        ),
                ),
                if (i < labels.length - 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: done ? kBlue600 : kSlate100,
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kRed50,
        border: Border.all(color: kRed200),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: kRed500, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _error!,
              style: const TextStyle(color: kRed700, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // Step 0 — basics
  Widget _buildBasicsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Listing Name *'),
        const SizedBox(height: 6),
        _textField(_nameCtrl, 'e.g. Sunrise Hill Cafe', Icons.storefront),
        const SizedBox(height: 16),
        _label('Business Type'),
        const SizedBox(height: 6),
        _dropdown(_businessType, _businessTypes, (v) {
          setState(() {
            _businessType = v;
            // Smart default: a restaurant/café is food by default (still
            // editable below for themed/scenic places).
            if (v == 'Restaurant' || v == 'Cafe') _category = 'food';
          });
        }),
        const SizedBox(height: 16),
        _label('Category'),
        const SizedBox(height: 8),
        _chipsWrap(
          _categories,
          (c) => _category == c,
          (c) => setState(() => _category = c),
        ),
        const SizedBox(height: 16),
        _label('Description'),
        const SizedBox(height: 6),
        _textField(
          _descCtrl,
          'What makes this place worth visiting?',
          Icons.notes,
          maxLines: 4,
        ),
      ],
    );
  }

  // Step 1 — location + hours
  Widget _buildLocationStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PlacesAutocompleteField(
          label: 'Location / Address *',
          hint: 'Search your business address',
          icon: Icons.location_on,
          onSelected: (val) => setState(() => _address = val),
          onSelectedPlaceId: _resolvePlace,
        ),
        if (_resolvingPlace) ...[
          const SizedBox(height: 8),
          Row(
            children: const [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 8),
              Text('Resolving location…',
                  style: TextStyle(fontSize: 12, color: kSlate500)),
            ],
          ),
        ],
        if (_address.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kBlue50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.place, size: 16, color: kBlue700),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _address,
                    style: const TextStyle(fontSize: 12, color: kSlate700),
                  ),
                ),
                if (_lat != null && _lng != null)
                  const Icon(Icons.check_circle, size: 16, color: kGreen600),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        _label('State'),
        const SizedBox(height: 6),
        _dropdown(_state, _states, (v) => setState(() => _state = v)),
        const SizedBox(height: 16),
        Row(
          children: [
            _label('Operating Hours'),
            const Spacer(),
            GestureDetector(
              onTap: _copyMondayToAll,
              child: const Text(
                'Copy Mon → all',
                style: TextStyle(
                  fontSize: 11,
                  color: kBlue600,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ..._dayNames.map(_buildDayHoursRow),
      ],
    );
  }

  // ── Structured hours editor ────────────────────────────────────────────────

  void _copyMondayToAll() {
    final mon = _hours['Monday']!;
    setState(() {
      for (final d in _dayNames) {
        if (d == 'Monday') continue;
        _hours[d] = _DayHours(
          closed: mon.closed,
          h24: mon.h24,
          open: mon.open,
          close: mon.close,
        );
      }
    });
  }

  Future<void> _pickTime(TimeOfDay initial, ValueChanged<TimeOfDay> onPicked) async {
    final t = await showTimePicker(context: context, initialTime: initial);
    if (t != null) onPicked(t);
  }

  String _fmtTod(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final ap = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $ap';
  }

  String _formatHours() {
    return _dayNames.map((d) {
      final h = _hours[d]!;
      final v = h.closed
          ? 'Closed'
          : h.h24
              ? 'Open 24 hours'
              : '${_fmtTod(h.open)} – ${_fmtTod(h.close)}';
      return '$d: $v';
    }).join('\n');
  }

  Widget _buildDayHoursRow(String day) {
    final h = _hours[day]!;
    Widget timeChip(TimeOfDay t, ValueChanged<TimeOfDay> onPick) {
      return GestureDetector(
        onTap: () => _pickTime(t, onPick),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: kSlate50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: kSlate200),
          ),
          child: Text(_fmtTod(t),
              style: const TextStyle(fontSize: 12, color: kSlate800)),
        ),
      );
    }

    Widget toggle(IconData icon, String tip, bool active, VoidCallback onTap) {
      return Tooltip(
        message: tip,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(left: 6),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: active ? kBlue600 : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: active ? kBlue600 : kSlate200),
            ),
            child: Icon(icon,
                size: 15, color: active ? Colors.white : kSlate500),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 78,
            child: Text(day,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: kSlate700)),
          ),
          Expanded(
            child: h.closed
                ? const Text('Closed',
                    style: TextStyle(fontSize: 12, color: kRed500))
                : h.h24
                    ? const Text('Open 24 hours',
                        style: TextStyle(fontSize: 12, color: kGreen700))
                    : Row(
                        children: [
                          timeChip(h.open, (t) => setState(() => h.open = t)),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Text('–', style: TextStyle(color: kSlate400)),
                          ),
                          timeChip(h.close, (t) => setState(() => h.close = t)),
                        ],
                      ),
          ),
          toggle(Icons.block, 'Closed', h.closed,
              () => setState(() => h.closed = !h.closed)),
          toggle(Icons.all_inclusive, 'Open 24 hours', h.h24, () {
            setState(() {
              h.h24 = !h.h24;
              if (h.h24) h.closed = false;
            });
          }),
        ],
      ),
    );
  }

  // Step 2 — dietary + cost
  Widget _buildDietaryCostStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isFood) ...[
        _label('Dietary Preference'),
        const SizedBox(height: 4),
        const Text(
          'Select all that apply.',
          style: TextStyle(fontSize: 11, color: kSlate400),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _dietaryChoices.map((d) {
            final sel = _dietary.contains(d);
            return GestureDetector(
              onTap: () => setState(() {
                if (sel) {
                  _dietary.remove(d);
                } else {
                  _dietary.add(d);
                }
              }),
              child: Opacity(
                opacity: sel ? 1 : 0.55,
                child: Stack(
                  alignment: Alignment.topRight,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4, right: 4),
                      child: DietaryBadge(dietary: d),
                    ),
                    if (sel)
                      Container(
                        decoration: const BoxDecoration(
                          color: kGreen600,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check,
                            size: 12, color: Colors.white),
                      ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        ],
        _label('Cost per pax (MYR)'),
        const SizedBox(height: 6),
        TextField(
          controller: _costCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
          ],
          decoration: _inputDecoration('0 (free)', Icons.confirmation_number)
              .copyWith(prefixText: 'MYR '),
          style: const TextStyle(fontSize: 13, color: kSlate800),
        ),
        const SizedBox(height: 6),
        Text(
          _isFood
              ? 'Typical spend per person (e.g. a meal). Feeds travelers\' budget.'
              : 'Entry fee per person. Feeds travelers\' budget.',
          style: const TextStyle(fontSize: 11, color: kSlate400),
        ),
      ],
    );
  }

  // Step 3 — photos
  Widget _buildPhotosStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Photos'),
        const SizedBox(height: 8),
        if (!CloudinaryService.isConfigured)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kAmber50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kAmber200),
            ),
            child: const Text(
              'Photo upload disabled — Cloudinary keys are not set in .env. '
              'You can still publish without photos.',
              style: TextStyle(fontSize: 12, color: kAmber800),
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ..._photoUrls.map(_photoThumb),
            _addPhotoTile(),
          ],
        ),
        const SizedBox(height: 24),
        _buildReviewCard(),
      ],
    );
  }

  Widget _photoThumb(String url) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            url,
            width: 96,
            height: 96,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: 96,
              height: 96,
              color: kSlate200,
              child: const Icon(Icons.broken_image, color: kSlate400),
            ),
          ),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: GestureDetector(
            onTap: () => setState(() => _photoUrls.remove(url)),
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(2),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _addPhotoTile() {
    return GestureDetector(
      onTap: _uploadingPhoto ? null : _pickPhotos,
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kSlate200, style: BorderStyle.solid),
        ),
        child: _uploadingPhoto
            ? const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_outlined, color: kBlue600, size: 22),
                  SizedBox(height: 4),
                  Text('Add', style: TextStyle(fontSize: 11, color: kSlate500)),
                ],
              ),
      ),
    );
  }

  Widget _buildReviewCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kSlate100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Review',
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: kSlate800)),
          const SizedBox(height: 8),
          _reviewRow('Name', _nameCtrl.text.trim()),
          _reviewRow('Category', _category),
          _reviewRow('Type', _businessType),
          _reviewRow('Address', _address),
          _reviewRow('Hours', _formatHours()),
          if (_isFood)
            _reviewRow(
              'Dietary',
              _dietary.isEmpty ? '—' : _dietary.join(', '),
            ),
          _reviewRow(
            'Entry',
            (double.tryParse(_costCtrl.text.trim()) ?? 0) == 0
                ? 'Free'
                : 'MYR ${_costCtrl.text.trim()}/pax',
          ),
          _reviewRow('Photos', '${_photoUrls.length}'),
        ],
      ),
    );
  }

  Widget _reviewRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Text(k,
                style: const TextStyle(fontSize: 12, color: kSlate400)),
          ),
          Expanded(
            child: Text(
              v.isEmpty ? '—' : v,
              style: const TextStyle(fontSize: 12, color: kSlate700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    final isLast = _step == 3;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: kSlate100)),
      ),
      child: Row(
        children: [
          if (_step > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: _saving ? null : _back,
                style: OutlinedButton.styleFrom(
                  foregroundColor: kSlate600,
                  side: const BorderSide(color: kSlate200),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Back'),
              ),
            ),
          if (_step > 0) const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FilledButton(
              onPressed: _saving ? null : (isLast ? _submit : _next),
              style: FilledButton.styleFrom(
                backgroundColor: kBlue600,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(isLast
                      ? (_isEdit ? 'Save Changes' : 'Submit for Review')
                      : 'Next'),
            ),
          ),
        ],
      ),
    );
  }

  // ── Small UI helpers ─────────────────────────────────────────────────────────

  Widget _label(String t) => Text(
        t.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: kSlate500,
          letterSpacing: 0.8,
        ),
      );

  InputDecoration _inputDecoration(String hint, IconData icon) =>
      InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 13, color: kSlate400),
        prefixIcon: Icon(icon, size: 18, color: kSlate400),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kSlate200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kSlate200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kBlue600, width: 2),
        ),
      );

  Widget _textField(
    TextEditingController ctrl,
    String hint,
    IconData icon, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      decoration: _inputDecoration(hint, icon),
      style: const TextStyle(fontSize: 13, color: kSlate800),
    );
  }

  Widget _dropdown(
    String value,
    List<String> items,
    ValueChanged<String> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: items.contains(value) ? value : items.first,
      isExpanded: true,
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
      items: items
          .map((i) => DropdownMenuItem(value: i, child: Text(i)))
          .toList(),
      decoration: _inputDecoration('', Icons.tune),
      style: const TextStyle(fontSize: 13, color: kSlate800),
    );
  }

  Widget _chipsWrap(
    List<String> items,
    bool Function(String) selected,
    ValueChanged<String> onTap,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((c) {
        final sel = selected(c);
        return GestureDetector(
          onTap: () => onTap(c),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: sel ? kBlue600 : Colors.white,
              border: Border.all(color: sel ? kBlue600 : kSlate200),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              c,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: sel ? Colors.white : kSlate600,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Mutable per-day opening hours used by the structured editor.
class _DayHours {
  bool closed;
  bool h24;
  TimeOfDay open;
  TimeOfDay close;

  _DayHours({
    required this.closed,
    required this.h24,
    required this.open,
    required this.close,
  });

  factory _DayHours.defaultOpen() => _DayHours(
        closed: false,
        h24: false,
        open: const TimeOfDay(hour: 9, minute: 0),
        close: const TimeOfDay(hour: 18, minute: 0),
      );

  factory _DayHours.fromMap(Map<String, dynamic> m) {
    TimeOfDay parse(String? s, TimeOfDay def) {
      if (s == null) return def;
      final p = s.split(':');
      return TimeOfDay(
        hour: int.tryParse(p.first) ?? def.hour,
        minute: p.length > 1 ? (int.tryParse(p[1]) ?? 0) : 0,
      );
    }

    return _DayHours(
      closed: m['closed'] == true,
      h24: m['h24'] == true,
      open: parse(m['open'] as String?, const TimeOfDay(hour: 9, minute: 0)),
      close: parse(m['close'] as String?, const TimeOfDay(hour: 18, minute: 0)),
    );
  }

  Map<String, dynamic> toMap() => {
        'closed': closed,
        'h24': h24,
        'open':
            '${open.hour.toString().padLeft(2, '0')}:${open.minute.toString().padLeft(2, '0')}',
        'close':
            '${close.hour.toString().padLeft(2, '0')}:${close.minute.toString().padLeft(2, '0')}',
      };
}

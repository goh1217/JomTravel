/// packing_list_screen.dart
/// Tasks 3, 4, 5: Packing list UI + Firestore save + Preparation checklist
///
/// Usage: Navigator.push to this screen from ItineraryScreen or MyTripsScreen,
/// passing the Firestore trip document ID and trip metadata.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../data/malaysia_data.dart';
import 'packing_rules.dart';

class PackingListScreen extends StatefulWidget {
  /// Firestore document ID under the 'trips' collection
  final String tripId;

  /// Used to derive rule-based packing list
  final String stateId;
  final String destination;
  final DateTime startDate;
  final int durationDays;
  final List<String> dietary;

  /// AI-generated packing list from generatedPlan.packingList
  /// Each item: { 'category': String, 'items': List<String> }
  final List<Map<String, dynamic>> aiPackingList;

  /// When true, the widget is embedded inside ItineraryScreen's Packing tab.
  /// Hides the AppBar and uses a plain scaffold-less layout.
  final bool embeddedMode;

  const PackingListScreen({
    super.key,
    required this.tripId,
    required this.stateId,
    required this.destination,
    required this.startDate,
    required this.durationDays,
    required this.dietary,
    required this.aiPackingList,
    this.embeddedMode = false,
  });

  @override
  State<PackingListScreen> createState() => _PackingListScreenState();
}

class _PackingListScreenState extends State<PackingListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  /// packing: { 'Category Name': { 'Item name': bool } }
  Map<String, Map<String, bool>> _packingState = {};

  /// preparation checklist state: { 'task label': bool }
  Map<String, bool> _prepState = {};

  bool _loading = true;
  bool _saving = false;

  // ── Task 5: Preparation checklist items ──────────────────────────────────
  static const List<Map<String, dynamic>> _prepItems = [
    {'icon': '🏨', 'label': 'Book hotel / accommodation'},
    {'icon': '🛫', 'label': 'Book transport (bus / flight / train)'},
    {'icon': '🪪', 'label': 'Check passport validity (6 months)'},
    {'icon': '💳', "label": "Top up Touch 'n Go card"},
    {'icon': '📱', 'label': 'Download Grab app'},
    {'icon': '💱', 'label': 'Prepare cash (RM)'},
    {'icon': '🏥', 'label': 'Check travel insurance'},
    {'icon': '💊', 'label': 'Pack medications / prescriptions'},
    {'icon': '🗺️', 'label': 'Download offline maps (Google Maps)'},
    {'icon': '📞', 'label': 'Share itinerary with family/friend'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadFromFirestore();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ── Build merged packing list (AI + rule-based) ───────────────────────────

  Map<String, Map<String, bool>> _buildDefaultPackingState() {
    final Map<String, Map<String, bool>> result = {};

    // Rule-based categories (Tasks 1 & 2)
    final ruleCategories = generatePackingList(
      stateId: widget.stateId,
      month: widget.startDate.month,
      durationDays: widget.durationDays,
      dietary: widget.dietary,
    );

    for (final cat in ruleCategories) {
      result[cat.category] = {for (final item in cat.items) item: false};
    }

    // Merge AI-generated packing list (deduplicate by category name)
    for (final aiCat in widget.aiPackingList) {
      final catName = (aiCat['category'] as String?) ?? 'Other';
      final aiItems = (aiCat['items'] as List<dynamic>?)?.cast<String>() ?? [];

      // Find matching rule category (case-insensitive)
      final existingKey = result.keys.firstWhere(
        (k) =>
            k.toLowerCase().contains(catName.toLowerCase()) ||
            catName.toLowerCase().contains(k.toLowerCase()),
        orElse: () => '',
      );

      if (existingKey.isNotEmpty) {
        // Merge AI items into existing category
        for (final item in aiItems) {
          result[existingKey]!.putIfAbsent(item, () => false);
        }
      } else {
        // New category from AI
        result[catName] = {for (final item in aiItems) item: false};
      }
    }

    return result;
  }

  Map<String, bool> _buildDefaultPrepState() {
    return {for (final item in _prepItems) item['label'] as String: false};
  }

  // ── Firestore: Load saved state ───────────────────────────────────────────

  Future<void> _loadFromFirestore() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('trips')
          .doc(widget.tripId)
          .get();

      final data = doc.data();

      // Build default state first
      final defaultPacking = _buildDefaultPackingState();
      final defaultPrep = _buildDefaultPrepState();

      if (data != null) {
        // Restore saved packing check state
        final savedPacking = data['packingChecked'] as Map<String, dynamic>?;
        if (savedPacking != null) {
          for (final cat in defaultPacking.keys) {
            final savedCat = savedPacking[cat] as Map<String, dynamic>?;
            if (savedCat != null) {
              for (final item in defaultPacking[cat]!.keys) {
                defaultPacking[cat]![item] = (savedCat[item] as bool?) ?? false;
              }
            }
          }
        }

        // Restore saved preparation check state
        final savedPrep = data['preparationChecked'] as Map<String, dynamic>?;
        if (savedPrep != null) {
          for (final key in defaultPrep.keys) {
            defaultPrep[key] = (savedPrep[key] as bool?) ?? false;
          }
        }
      }

      if (mounted) {
        setState(() {
          _packingState = defaultPacking;
          _prepState = defaultPrep;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _packingState = _buildDefaultPackingState();
          _prepState = _buildDefaultPrepState();
          _loading = false;
        });
      }
    }
  }

  // ── Task 4: Save checked/unchecked state to Firestore ────────────────────

  Future<void> _saveToFirestore() async {
    setState(() => _saving = true);
    try {
      // Convert nested Map to Firestore-compatible format
      final packingMap = <String, dynamic>{};
      for (final cat in _packingState.keys) {
        packingMap[cat] = Map<String, dynamic>.from(_packingState[cat]!);
      }

      await FirebaseFirestore.instance
          .collection('trips')
          .doc(widget.tripId)
          .update({
            'packingChecked': packingMap,
            'preparationChecked': Map<String, dynamic>.from(_prepState),
            'packingLastSaved': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Checklist saved!'),
            backgroundColor: kGreen600,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving: $e'), backgroundColor: kRed600),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ── Progress helpers ──────────────────────────────────────────────────────

  int get _packingTotal =>
      _packingState.values.fold(0, (sum, cat) => sum + cat.length);

  int get _packingChecked => _packingState.values.fold(
    0,
    (sum, cat) => sum + cat.values.where((v) => v).length,
  );

  int get _prepChecked => _prepState.values.where((v) => v).length;

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (widget.embeddedMode) {
      // Embedded inside ItineraryScreen — no Scaffold/AppBar
      return _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Tab bar
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  decoration: BoxDecoration(
                    color: kSlate100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _tabController.animateTo(0),
                          child: AnimatedBuilder(
                            animation: _tabController,
                            builder: (_, __) => _embeddedTab(
                              '🧳 Packing $_packingChecked/$_packingTotal',
                              _tabController.index == 0,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _tabController.animateTo(1),
                          child: AnimatedBuilder(
                            animation: _tabController,
                            builder: (_, __) => _embeddedTab(
                              '✅ Prep $_prepChecked/${_prepItems.length}',
                              _tabController.index == 1,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [_buildPackingTab(), _buildPreparationTab()],
                  ),
                ),
                // Save button at bottom
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _saveToFirestore,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kBlue600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save, size: 18),
                      label: Text(_saving ? 'Saving...' : 'Save Checklist'),
                    ),
                  ),
                ),
              ],
            );
    }

    // Standalone screen with full Scaffold
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        title: const Text('Packing & Prep'),
        centerTitle: true,
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.save_outlined),
              tooltip: 'Save checklist',
              onPressed: _saveToFirestore,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🧳 Packing'),
                  const SizedBox(width: 6),
                  _progressBadge(_packingChecked, _packingTotal),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('✅ Preparation'),
                  const SizedBox(width: 6),
                  _progressBadge(_prepChecked, _prepItems.length),
                ],
              ),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [_buildPackingTab(), _buildPreparationTab()],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving ? null : _saveToFirestore,
        backgroundColor: kBlue600,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.save),
        label: const Text('Save'),
      ),
    );
  }

  Widget _embeddedTab(String label, bool active) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        boxShadow: active
            ? const [BoxShadow(color: Color(0x15000000), blurRadius: 4)]
            : null,
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: active ? kSlate800 : kSlate500,
        ),
      ),
    );
  }

  Widget _progressBadge(int checked, int total) {
    final done = total > 0 && checked == total;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: done ? kGreen500 : kBlue600,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$checked/$total',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ── Task 3: Packing tab ───────────────────────────────────────────────────

  Widget _buildPackingTab() {
    final isMonsoon = (kMonsoonMonths[widget.stateId.toLowerCase()] ?? [])
        .contains(widget.startDate.month);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Destination info header
        _infoCard(
          child: Row(
            children: [
              const Text('📍', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.destination,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kSlate800,
                      ),
                    ),
                    Text(
                      '${widget.durationDays} days · ${widget.startDate.month}/${widget.startDate.year}',
                      style: const TextStyle(fontSize: 12, color: kSlate500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Monsoon warning banner
        if (isMonsoon) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              border: Border.all(color: kBlue200),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Text('🌧', style: TextStyle(fontSize: 18)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Monsoon season detected! Rain gear items have been added to your list.',
                    style: TextStyle(fontSize: 12, color: kBlue700),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 12),

        // Progress bar
        _progressBar(_packingChecked, _packingTotal, kBlue600),
        const SizedBox(height: 16),

        // Packing categories
        ..._packingState.entries.map((entry) {
          final category = entry.key;
          final items = entry.value;
          final checkedCount = items.values.where((v) => v).length;
          return _packingCategoryCard(
            category: category,
            items: items,
            checkedCount: checkedCount,
          );
        }),

        const SizedBox(height: 80), // FAB clearance
      ],
    );
  }

  Widget _packingCategoryCard({
    required String category,
    required Map<String, bool> items,
    required int checkedCount,
  }) {
    final allDone = checkedCount == items.length;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: allDone ? kGreen200 : kSlate100),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    category,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: allDone ? kGreen700 : kSlate800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: allDone ? kGreen100 : kSlate100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$checkedCount/${items.length}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: allDone ? kGreen700 : kSlate500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: kSlate100),

          // Items
          ...items.entries.map((e) {
            final item = e.key;
            final checked = e.value;
            return GestureDetector(
              onTap: () => setState(() {
                _packingState[category]![item] = !checked;
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: checked ? kBlue600 : Colors.white,
                        border: Border.all(
                          color: checked ? kBlue600 : kSlate300,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: checked
                          ? const Icon(
                              Icons.check,
                              size: 14,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          fontSize: 13,
                          color: checked ? kSlate400 : kSlate700,
                          decoration: checked
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  // ── Task 5: Preparation checklist tab ────────────────────────────────────

  Widget _buildPreparationTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _infoCard(
          child: const Row(
            children: [
              Text('✅', style: TextStyle(fontSize: 20)),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Before You Leave',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: kSlate800,
                      ),
                    ),
                    Text(
                      'Complete these tasks before your trip',
                      style: TextStyle(fontSize: 12, color: kSlate500),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _progressBar(_prepChecked, _prepItems.length, kGreen500),
        const SizedBox(height: 16),

        // Preparation items
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kSlate100),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: _prepItems.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              final label = item['label'] as String;
              final icon = item['icon'] as String;
              final checked = _prepState[label] ?? false;
              final isLast = i == _prepItems.length - 1;

              return Column(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _prepState[label] = !checked),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Text(icon, style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 14,
                                color: checked ? kSlate400 : kSlate700,
                                decoration: checked
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: checked ? kGreen500 : Colors.white,
                              border: Border.all(
                                color: checked ? kGreen500 : kSlate300,
                                width: 1.5,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: checked
                                ? const Icon(
                                    Icons.check,
                                    size: 14,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isLast)
                    const Divider(height: 1, indent: 16, color: kSlate100),
                ],
              );
            }).toList(),
          ),
        ),

        // All done celebration
        if (_prepChecked == _prepItems.length) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kGreen50,
              border: Border.all(color: kGreen200),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Text('🎉', style: TextStyle(fontSize: 24)),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "You're all set!",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: kGreen700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'All preparation tasks completed. Have a great trip! 🇲🇾',
                        style: TextStyle(fontSize: 12, color: kGreen600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 80),
      ],
    );
  }

  // ── Shared widgets ────────────────────────────────────────────────────────

  Widget _progressBar(int checked, int total, Color color) {
    final pct = total == 0 ? 0.0 : checked / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '$checked of $total items',
              style: const TextStyle(fontSize: 13, color: kSlate600),
            ),
            Text(
              '${(pct * 100).round()}%',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: pct,
            backgroundColor: kSlate200,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  Widget _infoCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kSlate100),
      ),
      child: child,
    );
  }
}

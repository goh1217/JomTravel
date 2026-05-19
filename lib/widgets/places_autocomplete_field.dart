import 'package:flutter/material.dart';
import '../services/places_service.dart';

class PlacesAutocompleteField extends StatefulWidget {
  final String label;
  final String hint;
  final IconData icon;
  final ValueChanged<String> onSelected;

  const PlacesAutocompleteField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onSelected,
  });

  @override
  State<PlacesAutocompleteField> createState() => _PlacesAutocompleteFieldState();
}

class _PlacesAutocompleteFieldState extends State<PlacesAutocompleteField> {
  final _placesService = PlacesService();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label.toUpperCase(),
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Color(0xFF475569), // kSlate600
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 6),
        Autocomplete<Map<String, String>>(
          optionsBuilder: (TextEditingValue textEditingValue) async {
            if (textEditingValue.text.isEmpty) {
              return const Iterable<Map<String, String>>.empty();
            }
            return await _placesService.autocomplete(textEditingValue.text);
          },
          displayStringForOption: (option) => option['description'] ?? '',
          onSelected: (option) {
            widget.onSelected(option['description'] ?? '');
          },
          fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
            return TextFormField(
              controller: controller,
              focusNode: focusNode,
              style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
              decoration: InputDecoration(
                hintText: widget.hint,
                hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                prefixIcon: Icon(widget.icon, size: 18, color: const Color(0xFF64748B)),
                filled: true,
                fillColor: const Color(0xFFF8FAFC), // kSlate50
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)), // kSlate200
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF2563EB), width: 2), // kBlue600
                ),
              ),
              onChanged: (val) {
                // To allow raw text inputs as well, even if not selected from the list
                widget.onSelected(val);
              },
            );
          },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
                child: SizedBox(
                  width: MediaQuery.of(context).size.width - 72, // Adjust width based on padding
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shrinkWrap: true,
                    itemCount: options.length,
                    separatorBuilder: (context, i) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    itemBuilder: (context, i) {
                      final option = options.elementAt(i);
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.location_on, size: 16, color: Color(0xFF64748B)),
                        title: Text(
                          option['description'] ?? '',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)),
                        ),
                        onTap: () {
                          onSelected(option);
                        },
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import '../../data/malaysia_data.dart';

/// Confirmation shown after a listing is submitted for review.
class ListingSubmittedScreen extends StatelessWidget {
  final bool isEdit;
  const ListingSubmittedScreen({super.key, this.isEdit = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: const BoxDecoration(
                  color: kGreen50,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_outline,
                  size: 56,
                  color: kGreen600,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                isEdit ? 'Listing updated' : 'Listing submitted',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: kSlate800,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Awaiting admin approval. Once approved, travelers will be able '
                'to discover and save your listing.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, height: 1.5, color: kSlate500),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kBlue600,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  // Pop back to the dashboard (this screen + the form screen).
                  onPressed: () => Navigator.of(context)
                      .popUntil((route) => route.isFirst),
                  child: const Text('Back to Dashboard'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

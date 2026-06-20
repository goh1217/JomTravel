import 'package:flutter/material.dart';

/// Result of the publish dialog.
typedef PublishDetails = ({String title, String description});

/// Prompts the author for a title + optional description before publishing a
/// trip to the Community feed. Returns null if cancelled.
Future<PublishDetails?> showPublishJourneyDialog(
  BuildContext context, {
  required String defaultTitle,
}) {
  final titleCtrl = TextEditingController(text: defaultTitle);
  final descCtrl = TextEditingController();

  InputDecoration deco(String hint) => InputDecoration(
        hintText: hint,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      );

  return showDialog<PublishDetails>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Publish to Community'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('TITLE',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.8)),
            const SizedBox(height: 6),
            TextField(
              controller: titleCtrl,
              decoration: deco('e.g. Foodie weekend in Johor'),
              maxLength: 80,
            ),
            const SizedBox(height: 6),
            const Text('DESCRIPTION (OPTIONAL)',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                    letterSpacing: 0.8)),
            const SizedBox(height: 6),
            TextField(
              controller: descCtrl,
              decoration: deco('What makes this trip special?'),
              maxLines: 3,
              maxLength: 200,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final title = titleCtrl.text.trim();
            if (title.isEmpty) return;
            Navigator.pop(
              ctx,
              (title: title, description: descCtrl.text.trim()),
            );
          },
          child: const Text('Publish'),
        ),
      ],
    ),
  );
}

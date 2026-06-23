// Widget tests for JomTravel.
//
// The app's root (`MyApp`) boots Firebase and listens to auth state, so it
// can't be pumped in a plain unit-test environment. Instead we test a real,
// dependency-free presentational widget — the dietary badge shown across the
// traveler UI — to guard its rendering and its colour/emoji mapping.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jomtravel/widgets/dietary_badge.dart';

Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  group('DietaryBadge.emojiFor', () {
    test('maps known diets to their emoji', () {
      expect(DietaryBadge.emojiFor('halal'), '🕌');
      expect(DietaryBadge.emojiFor('vegetarian'), '🥗');
      expect(DietaryBadge.emojiFor('vegan'), '🌱');
      expect(DietaryBadge.emojiFor('gluten-free'), '🌾');
    });

    test('is case-insensitive', () {
      expect(DietaryBadge.emojiFor('HALAL'), '🕌');
    });

    test('falls back to a generic emoji for unknown diets', () {
      expect(DietaryBadge.emojiFor('None'), '🍽️');
      expect(DietaryBadge.emojiFor('anything-else'), '🍽️');
    });
  });

  group('DietaryBadge widget', () {
    testWidgets('renders the diet label and its emoji', (tester) async {
      await tester.pumpWidget(_wrap(const DietaryBadge(dietary: 'Halal')));

      expect(find.text('Halal'), findsOneWidget);
      expect(find.text('🕌'), findsOneWidget);
    });

    testWidgets('renders in compact and onDark variants without error',
        (tester) async {
      await tester.pumpWidget(
        _wrap(const DietaryBadge(dietary: 'Vegan', compact: true, onDark: true)),
      );

      expect(find.text('Vegan'), findsOneWidget);
      expect(find.text('🌱'), findsOneWidget);
    });
  });
}

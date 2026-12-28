// Widget tests for ClayCard

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smarttracking_app/widgets/clay_card.dart';

void main() {
  group('ClayCard Widget Tests', () {
    testWidgets('should display child widget', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ClayCard(
              child: Text('Test Content'),
            ),
          ),
        ),
      );

      expect(find.text('Test Content'), findsOneWidget);
    });

    testWidgets('should call onTap when tapped', (WidgetTester tester) async {
      var tapped = false;
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ClayCard(
              onTap: () {
                tapped = true;
              },
              child: const Text('Test Content'),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(ClayCard));
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('should use custom color when provided', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ClayCard(
              color: Colors.blue,
              child: Text('Test Content'),
            ),
          ),
        ),
      );

      final material = tester.widget<Material>(
        find.descendant(of: find.byType(ClayCard), matching: find.byType(Material)).first,
      );
      expect(material.color, Colors.blue);
    });

    testWidgets('should use custom padding when provided', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ClayCard(
              padding: EdgeInsets.all(20),
              child: Text('Test Content'),
            ),
          ),
        ),
      );

      final padding = tester.widget<Padding>(
        find.ancestor(of: find.text('Test Content'), matching: find.byType(Padding)).first,
      );
      expect(padding.padding, const EdgeInsets.all(20));
    });

    testWidgets('should not be tappable when onTap is null', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ClayCard(
              child: Text('Test Content'),
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(tester.getCenter(find.byType(ClayCard)));
      await gesture.up();
      await tester.pump();

      // Should not throw any errors
      expect(find.byType(ClayCard), findsOneWidget);
    });
  });
}

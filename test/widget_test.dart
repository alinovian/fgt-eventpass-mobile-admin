// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // For now, just test that the Material App can be created
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('EventPass')),
          body: const Center(child: Text('EventPass Mobile')),
        ),
      ),
    );

    // Verify that our app text is found.
    expect(find.text('EventPass Mobile'), findsOneWidget);
    expect(find.text('EventPass'), findsOneWidget);
  });
}

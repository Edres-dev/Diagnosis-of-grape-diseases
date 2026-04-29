import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_55555/main.dart';
import 'package:flutter_application_55555/features/app/presentation/screens/main_navigation_screen.dart';

void main() {
  testWidgets('Bottom navigation bar is visible in MainNavigationScreen', (WidgetTester tester) async {
    // Directly render the navigation screen (bypassing auth logic).
    await tester.pumpWidget(const MaterialApp(home: MainNavigationScreen()));

    // Icons should be present regardless of authentication state.
    expect(find.byIcon(Icons.home), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
  });
}

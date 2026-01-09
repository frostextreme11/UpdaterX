// UpdaterX Widget Tests

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:updaterx/config/theme_config.dart';
import 'package:updaterx/providers/theme_provider.dart';
import 'package:updaterx/screens/homepage_screen.dart';

void main() {
  testWidgets('Homepage displays app name', (WidgetTester tester) async {
    // Build homepage with required providers
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const HomepageScreen(),
        ),
      ),
    );

    // Allow animations to settle
    await tester.pumpAndSettle();

    // Verify UpdaterX title is displayed
    expect(find.text('UpdaterX'), findsOneWidget);
  });
}

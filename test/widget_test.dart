// Smoke tests for the Nemo experience.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nemo_ai/main.dart';
import 'package:nemo_ai/screens/auth_screen.dart';
import 'package:nemo_ai/screens/dashboard_screen.dart';
import 'package:nemo_ai/screens/onboarding_screen.dart';
import 'package:nemo_ai/screens/splash_screen.dart';

void main() {
  testWidgets('Nemo splash introduces the brand', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: SplashScreen(onContinue: () {})));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Money made\nfeel simple.'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);

    // Let the auto-advance timer fire so no timers are left pending.
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('full journey: create account → onboarding → dashboard', (WidgetTester tester) async {
    // Use a tall phone-sized surface so every control is on-screen.
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // A brand-new user: nothing persisted yet.
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const NemoApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // 1. Splash is the first screen.
    expect(find.byType(SplashScreen), findsOneWidget);

    // 2. Tap through to auth (this also flushes the splash auto-advance timer).
    await tester.tap(find.text('Get started'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(AuthScreen), findsOneWidget);

    // 3. Create an account (name, email, password).
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(3));
    await tester.enterText(fields.at(0), 'Aarav Sharma');
    await tester.enterText(fields.at(1), 'aarav@example.com');
    await tester.enterText(fields.at(2), 'password123');
    await tester.pump();

    await tester.tap(find.text('Create account'));
    await tester.pump(); // loading spinner
    await tester.pump(const Duration(milliseconds: 700)); // 600ms simulated wait
    await tester.pump(const Duration(milliseconds: 200));

    // 4. Sign-up moves the user into financial onboarding.
    expect(find.byType(OnboardingScreen), findsOneWidget);

    // 5. Walk every step, then finish the setup.
    for (var i = 0; i < 7; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('Finish setup'), findsOneWidget);
    await tester.tap(find.text('Finish setup'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // 6. The user lands in their personal financial workspace.
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Hey Aarav 👋'), findsOneWidget);
  });
}

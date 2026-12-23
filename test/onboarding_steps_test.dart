import 'package:dayflow/app/l10n/strings.dart';
import 'package:dayflow/features/onboarding/onboarding_screen.dart';
import 'package:dayflow/core/state/app_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_visual_test.dart' as visual;

/// Renders the two onboarding steps added in 1.2: the profile step and the
/// "what is in your day" step, so both can be inspected before shipping.
void main() {
  setUpAll(() async {
    await visual.loadFontsForTests();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1236, 2745);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(visual.wrap(const OnboardingScreen(), visual.buildState()));
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> next(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.text('Continue').first);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));
    }
  }

  testWidgets('onboarding profile step', (tester) async {
    await open(tester);
    await next(tester, 1);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/onboarding_profile.png'));
  });

  testWidgets('onboarding modules step', (tester) async {
    await open(tester);
    await next(tester, 6);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/onboarding_modules.png'));
  });
}

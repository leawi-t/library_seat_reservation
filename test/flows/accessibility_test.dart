// AI-assisted draft; reviewed and verified by Latera Tilahun.
// Automated checks only. They do not replace a TalkBack pass.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/seats/data/in_memory_seat_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

void main() {
  for (final tab in ['Seats', 'Mine']) {
    Future<void> open(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await pumpApp(
        tester,
        prefs: await SharedPreferences.getInstance(),
        seats: InMemorySeatRepository(),
      );
      await openTab(tester, tab);
    }

    testWidgets('$tab: tap targets, labels and contrast', (tester) async {
      final semantics = tester.ensureSemantics();

      try {
        await open(tester);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('$tab: no overflow at 200% text on a small phone', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester);
      tester.view.physicalSize = const Size(360, 800);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }
}

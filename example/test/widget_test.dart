import 'package:example/demo/settings_panel.dart';
import 'package:example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> visitEveryTab(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const DemoApp());
    await tester.pumpAndSettle();

    for (final tab in DemoTab.values) {
      final icon = find.byIcon(tab.icon);
      await tester.tap(icon.evaluate().isEmpty ? find.byIcon(tab.selectedIcon).first : icon.first);
      await tester.pumpAndSettle();
      expect(find.text('CalendarDayView.${tab.factory}()'), findsOneWidget, reason: tab.label);
      expect(tester.takeException(), isNull, reason: tab.label);
    }
  }

  testWidgets('every view renders on a wide screen with the settings panel', (tester) async {
    await visitEveryTab(tester, const Size(1400, 900));
    expect(find.text('Customize'), findsOneWidget);
  });

  testWidgets('every view renders on a phone', (tester) async {
    await visitEveryTab(tester, const Size(400, 860));
    await tester.tap(find.byTooltip('Customize'));
    await tester.pumpAndSettle();
    expect(find.text('Customize'), findsOneWidget);
  });
}

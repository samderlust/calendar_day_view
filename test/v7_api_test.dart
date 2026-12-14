// ignore_for_file: deprecated_member_use_from_same_package
import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:calendar_day_view/src/utils/events_utils.dart';
import 'package:calendar_day_view/src/utils/multi_column_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 1, 1, 9);
  final end = DateTime(2026, 1, 1, 10);

  test('equal DayEvents share a hashCode', () {
    final a = DayEvent<String>(value: 'a', start: start, end: end, name: 'n');
    final b = DayEvent<String>(value: 'a', start: start, end: end, name: 'n');
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect({a, b}, hasLength(1));
  });

  test('DayEvent and CategorizedDayEvent stay unequal both ways', () {
    final plain = DayEvent<String>(value: 'a', start: start, end: end);
    final categorized = CategorizedDayEvent<String>(value: 'a', start: start, end: end, categoryId: 'c');
    expect(plain == categorized, isFalse);
    expect(categorized == plain, isFalse);
  });

  test('CategorizedDayEvent hash includes categoryId', () {
    final a = CategorizedDayEvent<String>(value: 'a', start: start, end: end, categoryId: 'c1');
    final b = CategorizedDayEvent<String>(value: 'a', start: start, end: end, categoryId: 'c1');
    expect(a.hashCode, b.hashCode);
    expect({a, b}, hasLength(1));
  });

  test('deprecated Dav config names still resolve to the renamed classes', () {
    final CategoryDavViewConfig config = CategoryDavViewConfig(currentDate: start);
    expect(config, isA<CategoryDayViewConfig>());
    expect(config, isA<DavViewConfig>());
  });

  group('defaultEventDuration', () {
    test('processOverflowEvents uses it for open-ended events', () {
      final rows = processOverflowEvents<String>(
        [DayEvent(value: 'a', start: start)],
        startOfDay: DateTime(2026, 1, 1, 7),
        endOfDay: DateTime(2026, 1, 1, 19),
        defaultEventDuration: const Duration(minutes: 90),
      );
      expect(rows.single.end, start.add(const Duration(minutes: 90)));
    });

    test('assignColumns treats open-ended events as overlapping for the configured duration', () {
      final events = [DayEvent<String>(value: 'a', start: start), DayEvent<String>(value: 'b', start: start.add(const Duration(minutes: 45)))];
      expect(assignColumns(events).map((e) => e.totalColumns), [1, 1]);
      expect(assignColumns(events, defaultEventDuration: const Duration(minutes: 60)).map((e) => e.totalColumns), [2, 2]);
    });

    testWidgets('multiColumn tile height follows the config', (tester) async {
      BoxConstraints? seen;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CalendarDayView.multiColumn<String>(
            events: [DayEvent(value: 'a', start: start)],
            config: MultiColumnDayViewConfig<String>(currentDate: start, heightPerMin: 1, showCurrentTimeLine: false, defaultEventDuration: const Duration(minutes: 75)),
            itemBuilder: (context, constraints, event, column, total) {
              seen = constraints;
              return const SizedBox();
            },
          ),
        ),
      ));
      expect(seen?.maxHeight, 75);
    });
  });

  test('overflow and eventOnly factories require an itemBuilder', () {
    expect(() => CalendarDayView.overflow<String>(events: const [], config: OverFlowDayViewConfig(currentDate: start)), throwsArgumentError);
    expect(() => CalendarDayView.eventOnly<String>(events: const [], config: EventDayViewConfig(currentDate: start)), throwsArgumentError);
  });
}

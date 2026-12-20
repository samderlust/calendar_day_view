// ignore_for_file: deprecated_member_use_from_same_package
import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:calendar_day_view/src/utils/events_utils.dart';
import 'package:calendar_day_view/src/utils/multi_column_utils.dart';
import 'package:calendar_day_view/src/widgets/time_row_parts.dart';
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

  group('category spanEventsAcrossRows (#20)', () {
    DateTime at(int h, [int m = 0]) => DateTime(2026, 1, 1, h, m);
    final categories = [const EventCategory(id: 'a', name: 'A'), const EventCategory(id: 'b', name: 'B')];

    Future<Map<String, double>> heights(WidgetTester tester, List<CategorizedDayEvent<String>> events, {bool span = true}) async {
      final seen = <String, double>{};
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CalendarDayView.category<String>(
            events: events,
            categories: categories,
            config: CategoryDayViewConfig(currentDate: at(0), heightPerMin: 1, showCurrentTimeLine: false, spanEventsAcrossRows: span),
            itemBuilder: (context, constraints, category, time, event) {
              seen[event.value] = constraints.maxHeight;
              return Text(event.value);
            },
          ),
        ),
      ));
      return seen;
    }

    testWidgets('event spans every row it lasts into', (tester) async {
      final seen = await heights(tester, [CategorizedDayEvent(categoryId: 'a', value: 'long', start: at(9), end: at(11, 30))]);
      expect(seen['long'], 180);
    });

    testWidgets('span stops before the next event in the same category only', (tester) async {
      final seen = await heights(tester, [
        CategorizedDayEvent(categoryId: 'a', value: 'long', start: at(9), end: at(12)),
        CategorizedDayEvent(categoryId: 'a', value: 'next', start: at(10, 15), end: at(10, 45)),
        CategorizedDayEvent(categoryId: 'b', value: 'other', start: at(9, 30), end: at(11)),
      ]);
      expect(seen['long'], 60);
      expect(seen['next'], 60);
      expect(seen['other'], 120);
    });

    testWidgets('off by default keeps one row per event', (tester) async {
      final seen = await heights(tester, [CategorizedDayEvent(categoryId: 'a', value: 'long', start: at(9), end: at(11))], span: false);
      expect(seen['long'], 60);
    });

    testWidgets('open-ended events use defaultEventDuration', (tester) async {
      final seen = await heights(tester, [CategorizedDayEvent(categoryId: 'a', value: 'open', start: at(9))]);
      expect(seen['open'], 60);
    });
  });

  group('time labels and text direction', () {
    final day = DateTime(2026, 1, 1);

    Widget overflow({bool? time12, bool use24 = false, TextDirection dir = TextDirection.ltr}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: const Size(400, 800), alwaysUse24HourFormat: use24),
            child: Directionality(
              textDirection: dir,
              child: Scaffold(
                body: CalendarDayView.overflow<String>(
                  events: const [],
                  itemBuilder: (context, constraints, index, event) => const SizedBox(),
                  config: OverFlowDayViewConfig(currentDate: day, time12: time12, showCurrentTimeLine: false),
                ),
              ),
            ),
          ),
        );

    testWidgets('default labels follow the locale', (tester) async {
      await tester.pumpWidget(overflow());
      expect(find.text('7:00 AM'), findsOneWidget);
    });

    testWidgets('default labels follow the 24-hour setting', (tester) async {
      await tester.pumpWidget(overflow(use24: true));
      expect(find.text('07:00'), findsOneWidget);
    });

    testWidgets('explicit time12 keeps the fixed format', (tester) async {
      await tester.pumpWidget(overflow(time12: true));
      expect(find.text('07:00 AM'), findsOneWidget);
      await tester.pumpWidget(overflow(time12: false));
      expect(find.text('07:00'), findsOneWidget);
    });

    testWidgets('start position puts the time column on the right in RTL', (tester) async {
      await tester.pumpWidget(overflow(time12: false));
      final ltrX = tester.getCenter(find.text('07:00')).dx;
      await tester.pumpWidget(overflow(time12: false, dir: TextDirection.rtl));
      final rtlX = tester.getCenter(find.text('07:00')).dx;
      expect(ltrX, lessThan(200));
      expect(rtlX, greaterThan(200));
    });

    test('resolveTimeColumnPosition maps start/end to physical sides', () {
      const start = DayViewDecoration();
      const end = DayViewDecoration(timeColumnPosition: TimeColumnPosition.end);
      expect(start.resolveTimeColumnPosition(TextDirection.ltr), TimeColumnPosition.left);
      expect(start.resolveTimeColumnPosition(TextDirection.rtl), TimeColumnPosition.right);
      expect(end.resolveTimeColumnPosition(TextDirection.rtl), TimeColumnPosition.left);
      expect(const DayViewDecoration(timeColumnPosition: TimeColumnPosition.left).resolveTimeColumnPosition(TextDirection.rtl), TimeColumnPosition.left);
    });
  });

  group('events that start before the visible range', () {
    final day = DateTime(2026, 1, 2);
    final overnight = DayEvent<String>(value: 'night', start: DateTime(2026, 1, 1, 23), end: DateTime(2026, 1, 2, 8));

    test('processOverflowEvents starts the row at startOfDay', () {
      final rows = processOverflowEvents<String>([overnight], startOfDay: DateTime(2026, 1, 2, 7), endOfDay: DateTime(2026, 1, 2, 19));
      expect(rows.single.start, DateTime(2026, 1, 2, 7));
    });

    test('events that end before the range are still skipped', () {
      final early = DayEvent<String>(value: 'early', start: DateTime(2026, 1, 2, 5), end: DateTime(2026, 1, 2, 7));
      expect(assignColumns([early], startOfDay: DateTime(2026, 1, 2, 7), endOfDay: DateTime(2026, 1, 2, 19)), isEmpty);
    });

    testWidgets('multiColumn draws the visible part from the top', (tester) async {
      BoxConstraints? seen;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CalendarDayView.multiColumn<String>(
            events: [overnight, DayEvent<String>(value: 'seven', start: DateTime(2026, 1, 2, 7), end: DateTime(2026, 1, 2, 7, 30))],
            config: MultiColumnDayViewConfig<String>(currentDate: day, heightPerMin: 1, showCurrentTimeLine: false),
            itemBuilder: (context, constraints, event, column, total) {
              if (event.value == 'night') seen = constraints;
              return Text(event.value);
            },
          ),
        ),
      ));
      expect(seen?.maxHeight, 60);
      expect(tester.getTopLeft(find.text('night')).dy, tester.getTopLeft(find.text('seven')).dy);
    });

    testWidgets('overflow draws the visible part from the top', (tester) async {
      BoxConstraints? seen;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CalendarDayView.overflow<String>(
            events: [overnight],
            config: OverFlowDayViewConfig(currentDate: day, heightPerMin: 1, showCurrentTimeLine: false),
            itemBuilder: (context, constraints, index, event) {
              seen = constraints;
              return const SizedBox();
            },
          ),
        ),
      ));
      expect(seen?.maxHeight, 60);
    });

    testWidgets('category shows it in the first row', (tester) async {
      BoxConstraints? seen;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CalendarDayView.category<String>(
            events: [CategorizedDayEvent(categoryId: 'a', value: 'night', start: DateTime(2026, 1, 1, 23), end: DateTime(2026, 1, 2, 8, 30))],
            categories: [const EventCategory(id: 'a', name: 'A')],
            config: CategoryDayViewConfig(currentDate: day, heightPerMin: 1, showCurrentTimeLine: false, spanEventsAcrossRows: true),
            itemBuilder: (context, constraints, category, time, event) {
              seen = constraints;
              return const SizedBox();
            },
          ),
        ),
      ));
      expect(seen?.maxHeight, 120);
    });
  });

  group('semantics', () {
    final day = DateTime(2026, 1, 1);

    void tapSemantics(WidgetTester tester, String label) => tester.semantics.tap(find.semantics.byLabel(label));

    testWidgets('time rows are buttons that report their start time', (tester) async {
      final handle = tester.ensureSemantics();
      DateTime? tapped;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CalendarDayView.overflow<String>(
            events: const [],
            onTimeTap: (time) => tapped = time,
            itemBuilder: (context, constraints, index, event) => const SizedBox(),
            config: OverFlowDayViewConfig(currentDate: day, time12: false, showCurrentTimeLine: false),
          ),
        ),
      ));
      final row = find.bySemanticsLabel('08:00');
      expect(tester.getSemantics(row), isSemantics(isButton: true, hasTapAction: true));
      tapSemantics(tester, '08:00');
      expect(tapped, DateTime(2026, 1, 1, 8));
      handle.dispose();
    });

    testWidgets('empty category cells are labelled buttons', (tester) async {
      final handle = tester.ensureSemantics();
      (EventCategory, DateTime)? tapped;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CalendarDayView.category<String>(
            events: const [],
            categories: [const EventCategory(id: 'a', name: 'Room A')],
            onTimeTap: (category, time) => tapped = (category, time),
            itemBuilder: (context, constraints, category, time, event) => const SizedBox(),
            config: CategoryDayViewConfig(currentDate: day, time12: false, showCurrentTimeLine: false),
          ),
        ),
      ));
      final cell = find.bySemanticsLabel('Room A, 08:00');
      expect(tester.getSemantics(cell), isSemantics(isButton: true, hasTapAction: true));
      tapSemantics(tester, 'Room A, 08:00');
      expect(tapped?.$2, DateTime(2026, 1, 1, 8));
      handle.dispose();
    });
  });

  group('review fixes', () {
    final day = DateTime(2026, 1, 1);

    testWidgets('default dividers stay off the time column in RTL', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CalendarDayView.overflow<String>(
            events: const [],
            itemBuilder: (context, constraints, index, event) => const SizedBox(),
            config: OverFlowDayViewConfig(currentDate: day, showCurrentTimeLine: false, decoration: const DayViewDecoration(timeColumnPosition: TimeColumnPosition.left)),
          ),
        ),
      ));
      final divider = tester.getRect(find.byType(Divider).first);
      expect(divider.left, 70 + 3);
      expect(divider.right, 800);
    });

    testWidgets('time labels follow the 24-hour setting without MaterialLocalizations', (tester) async {
      late String label;
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(alwaysUse24HourFormat: true),
        child: Builder(builder: (context) {
          label = formatTimeLabel(context, DateTime(2026, 1, 1, 13), null);
          return const SizedBox();
        }),
      ));
      expect(label, '13:00');
    });

    testWidgets('in-row event tiles keep their own semantics inside a tappable row', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CalendarDayView.inRow<String>(
            events: [DayEvent(value: 'Standup', start: DateTime(2026, 1, 1, 9), end: DateTime(2026, 1, 1, 9, 30))],
            onTimeTap: (_) {},
            itemBuilder: (context, constraints, index, event) => TextButton(onPressed: () {}, child: Text(event.value)),
            config: InRowDayViewConfig(currentDate: day, time12: false, showCurrentTimeLine: false, startOfDay: const TimeOfDay(hour: 8, minute: 0)),
          ),
        ),
      ));
      expect(tester.getSemantics(find.bySemanticsLabel('Standup')), isSemantics(label: 'Standup', isButton: true, hasTapAction: true));
      final rowNodes = find.semantics.byLabel('09:00').evaluate();
      expect(rowNodes.any((node) => isSemantics(isButton: true, hasTapAction: true).matches(node, {})), isTrue, reason: 'the row stays a tappable button');
      expect(rowNodes.any((node) => node.label.contains('Standup')), isFalse, reason: 'the tile is not merged into the row');
      handle.dispose();
    });

    testWidgets('a custom overlapStrategy sees concrete ends and the view keeps the original events', (tester) async {
      final seen = <DayEvent<String>>[];
      final built = <DayEvent<String>>[];
      final openEnded = DayEvent<String>(value: 'open', start: DateTime(2026, 1, 1, 9));
      List<ColumnEvent<String>> strategy(List<DayEvent<String>> events, {DateTime? startOfDay, DateTime? endOfDay}) {
        seen.addAll(events);
        return [for (final e in events) ColumnEvent(event: e, column: 0, totalColumns: 1)];
      }

      await tester.pumpWidget(MaterialApp(
        home: CalendarDayView.multiColumn<String>(
          events: [openEnded],
          itemBuilder: (context, constraints, event, column, total) {
            built.add(event);
            return const SizedBox();
          },
          config: MultiColumnDayViewConfig<String>(currentDate: day, showCurrentTimeLine: false, defaultEventDuration: const Duration(minutes: 45), overlapStrategy: strategy),
        ),
      ));
      expect(seen.single.end, DateTime(2026, 1, 1, 9, 45));
      expect(identical(built.single, openEnded), isTrue);
    });

    testWidgets('duplicate category ids fail an assert', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: CalendarDayView.category<String>(
          events: const [],
          categories: const [EventCategory(id: 'a', name: 'A'), EventCategory(id: 'a', name: 'Also A')],
          itemBuilder: (context, constraints, category, time, event) => const SizedBox(),
          config: CategoryDayViewConfig(currentDate: day, showCurrentTimeLine: false),
        ),
      ));
      expect(tester.takeException(), isA<AssertionError>());
    });
  });
}

import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final day = DateTime(2026, 3, 2);

MultiColumnDayViewConfig<String> _config({OverlapStrategy<String>? strategy, ScrollController? controller}) => MultiColumnDayViewConfig<String>(
      currentDate: day,
      startOfDay: const TimeOfDay(hour: 8, minute: 0),
      endOfDay: const TimeOfDay(hour: 18, minute: 0),
      timeGap: 60,
      heightPerMin: 1,
      showCurrentTimeLine: false,
      overlapStrategy: strategy,
      controller: controller,
    );

Widget _tile(BuildContext context, BoxConstraints constraints, DayEvent<String> event, int column, int total) => Container(
      key: ValueKey('tile-${event.value}'),
      width: constraints.maxWidth,
      height: constraints.maxHeight,
      color: Colors.blue,
      child: Text(event.value),
    );

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

/// Global position [minutes] below the grid's first row, [dx] pixels from
/// the grid's left edge.
Offset _gridPoint(WidgetTester tester, double dx, double minutes) => tester.getTopLeft(find.byType(SingleChildScrollView)) + Offset(dx, 10 + minutes);

Future<void> _longPressDrag(WidgetTester tester, Offset from, Offset by) async {
  final gesture = await tester.startGesture(from);
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
  await gesture.moveBy(by);
  await tester.pump();
  await gesture.up();
  await tester.pump();
}

void main() {
  group('drag to move and resize', () {
    late List<(DayEvent<String>, DateTime, DateTime)> changes;
    final event = DayEvent<String>(value: 'Standup', start: DateTime(2026, 3, 2, 9), end: DateTime(2026, 3, 2, 10));

    Future<void> pump(WidgetTester tester) async {
      changes = [];
      await tester.pumpWidget(_app(CalendarDayView.multiColumn<String>(
        events: [event],
        itemBuilder: _tile,
        config: _config(),
        onEventChanged: (event, start, end) => changes.add((event, start, end)),
      )));
    }

    testWidgets('long-press drag moves the event in snapped steps', (tester) async {
      await pump(tester);
      await _longPressDrag(tester, tester.getCenter(find.text('Standup')), const Offset(0, 37));
      expect(changes, hasLength(1));
      expect(changes.single.$2, DateTime(2026, 3, 2, 9, 30));
      expect(changes.single.$3, DateTime(2026, 3, 2, 10, 30));
    });

    testWidgets('dragging the bottom edge resizes the event', (tester) async {
      await pump(tester);
      final tile = tester.getRect(find.byKey(const ValueKey('tile-Standup')));
      await tester.dragFrom(tile.bottomCenter - const Offset(0, 4), const Offset(0, 45));
      await tester.pump();
      expect(changes, hasLength(1));
      expect(changes.single.$2, event.start);
      expect(changes.single.$3, DateTime(2026, 3, 2, 10, 45));
    });

    testWidgets('a drag that ends where it started reports nothing', (tester) async {
      await pump(tester);
      await _longPressDrag(tester, tester.getCenter(find.text('Standup')), const Offset(0, 3));
      expect(changes, isEmpty);
    });
  });

  testWidgets('long-press drag on empty space selects a snapped range', (tester) async {
    (DateTime, DateTime)? range;
    await tester.pumpWidget(_app(CalendarDayView.multiColumn<String>(
      events: const [],
      itemBuilder: _tile,
      config: _config(),
      onRangeSelected: (start, end) => range = (start, end),
    )));
    await _longPressDrag(tester, _gridPoint(tester, 300, 7 * 60 + 5), const Offset(0, 58));
    expect(range, (DateTime(2026, 3, 2, 15), DateTime(2026, 3, 2, 16)));
  });

  group('multiDay', () {
    const dayWidth = (800 - 70) / 3;

    testWidgets('shows a column per day with headers and per-day events', (tester) async {
      await tester.pumpWidget(_app(CalendarDayView.multiDay<String>(
        numberOfDays: 3,
        events: [
          DayEvent(value: 'Mon', start: DateTime(2026, 3, 2, 9), end: DateTime(2026, 3, 2, 10)),
          DayEvent(value: 'Wed', start: DateTime(2026, 3, 4, 9), end: DateTime(2026, 3, 4, 10)),
          DayEvent(value: 'Next week', start: DateTime(2026, 3, 9, 9), end: DateTime(2026, 3, 9, 10)),
        ],
        itemBuilder: _tile,
        config: _config(),
      )));
      expect(find.text('2'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Next week'), findsNothing);
      expect(tester.getTopLeft(find.text('Wed')).dx - tester.getTopLeft(find.text('Mon')).dx, moreOrLessEquals(dayWidth * 2));
    });

    testWidgets('dragging sideways moves the event to another day', (tester) async {
      final changes = <(DateTime, DateTime)>[];
      await tester.pumpWidget(_app(CalendarDayView.multiDay<String>(
        numberOfDays: 3,
        events: [DayEvent(value: 'Mon', start: DateTime(2026, 3, 2, 9), end: DateTime(2026, 3, 2, 10))],
        itemBuilder: _tile,
        config: _config(),
        onEventChanged: (event, start, end) => changes.add((start, end)),
      )));
      await _longPressDrag(tester, tester.getCenter(find.text('Mon')), const Offset(dayWidth, 0));
      expect(changes, [(DateTime(2026, 3, 3, 9), DateTime(2026, 3, 3, 10))]);
    });

    testWidgets('tapping a day column reports that day and time', (tester) async {
      DateTime? tapped;
      await tester.pumpWidget(_app(CalendarDayView.multiDay<String>(
        numberOfDays: 3,
        events: const [],
        itemBuilder: _tile,
        config: _config(),
        onTimeTap: (time) => tapped = time,
      )));
      await tester.tapAt(_gridPoint(tester, 70 + dayWidth * 1.5, 120));
      expect(tapped, DateTime(2026, 3, 3, 10));
    });

    testWidgets('a custom current time line is placed in today\'s column', (tester) async {
      final yesterday = DateUtils.addDaysToDate(DateUtils.dateOnly(DateTime.now()), -1);
      await tester.pumpWidget(_app(CalendarDayView.multiDay<String>(
        numberOfDays: 3,
        events: const [],
        itemBuilder: _tile,
        config: MultiColumnDayViewConfig<String>(
          currentDate: yesterday,
          startOfDay: const TimeOfDay(hour: 0, minute: 0),
          endOfDay: const TimeOfDay(hour: 23, minute: 59),
          heightPerMin: 1,
          decoration: DayViewDecoration(
            currentTimeLine: (top, width) => Positioned(top: top, left: 0, width: width, child: const SizedBox(key: ValueKey('now'), height: 2)),
          ),
        ),
      )));
      final line = tester.getRect(find.byKey(const ValueKey('now')));
      expect(line.left, moreOrLessEquals(70 + dayWidth));
      expect(line.width, moreOrLessEquals(dayWidth));
    });

    testWidgets('all-day bars span the days they cover', (tester) async {
      await tester.pumpWidget(_app(CalendarDayView.multiDay<String>(
        numberOfDays: 3,
        events: const [],
        allDayEvents: [
          // Ends at midnight: covers Mon and Tue only.
          DayEvent(value: 'Offsite', start: DateTime(2026, 3, 2), end: DateTime(2026, 3, 4)),
          DayEvent(value: 'Holiday', start: DateTime(2026, 3, 4)),
          DayEvent(value: 'Started last week', start: DateTime(2026, 2, 20), end: DateTime(2026, 3, 2, 12)),
        ],
        allDayItemBuilder: (context, constraints, event) => SizedBox(key: ValueKey(event.value), width: constraints.maxWidth, height: constraints.maxHeight, child: Text(event.value)),
        itemBuilder: _tile,
        config: _config(),
      )));
      expect(tester.getSize(find.byKey(const ValueKey('Offsite'))).width, moreOrLessEquals(dayWidth * 2));
      expect(tester.getSize(find.byKey(const ValueKey('Holiday'))).width, moreOrLessEquals(dayWidth));
      expect(tester.getTopLeft(find.byKey(const ValueKey('Holiday'))).dx, moreOrLessEquals(70 + dayWidth * 2));
      // Offsite and Holiday share a lane; the bar clipped to Monday needs another.
      expect(tester.getTopLeft(find.text('Holiday')).dy, tester.getTopLeft(find.text('Offsite')).dy);
      expect(tester.getTopLeft(find.text('Started last week')).dy, greaterThan(tester.getTopLeft(find.text('Offsite')).dy));
    });
  });

  group('DayPageController', () {
    testWidgets('pages between days by controller and by swipe', (tester) async {
      final controller = DayPageController(initialDate: DateTime(2026, 3, 8, 15));
      final changed = <DateTime>[];
      await tester.pumpWidget(MaterialApp(
        home: DayPageView(
          controller: controller,
          onDateChanged: changed.add,
          dayBuilder: (context, date) => Center(child: Text('${date.month}/${date.day}')),
        ),
      ));
      expect(controller.date, DateTime(2026, 3, 8));
      expect(find.text('3/8'), findsOneWidget);

      controller.nextDay();
      await tester.pumpAndSettle();
      expect(find.text('3/9'), findsOneWidget);
      expect(controller.date, DateTime(2026, 3, 9));

      await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
      await tester.pumpAndSettle();
      expect(controller.date, DateTime(2026, 3, 8));
      expect(changed.last, DateTime(2026, 3, 8));

      // A far jump, across the March DST change in many time zones.
      controller.jumpToDate(DateTime(2026, 4, 30));
      await tester.pumpAndSettle();
      expect(find.text('4/30'), findsOneWidget);
      expect(controller.date, DateTime(2026, 4, 30));
      controller.dispose();
    });

    test('moves without an attached pager', () {
      final controller = DayPageController(initialDate: DateTime(2026, 3, 8));
      var notified = 0;
      controller.addListener(() => notified++);
      controller.jumpToDate(DateTime(2026, 3, 10, 9));
      expect(controller.date, DateTime(2026, 3, 10));
      expect(notified, 1);
      controller.dispose();
    });
  });

  group('scroll to time', () {
    test('offsetForTime accounts for start of day, padding and leading space', () {
      final config = _config();
      expect(ScrollController().offsetForTime(config, const TimeOfDay(hour: 12, minute: 0)), 10 + 240 - 50);
      expect(ScrollController().offsetForTime(config, const TimeOfDay(hour: 12, minute: 0), leading: 0, topPadding: 0), 240);
    });

    testWidgets('jumpToTime scrolls the view', (tester) async {
      final controller = ScrollController();
      await tester.pumpWidget(_app(SizedBox(height: 300, child: CalendarDayView.multiColumn<String>(events: const [], itemBuilder: _tile, config: _config(controller: controller)))));
      controller.jumpToTime(_config(), const TimeOfDay(hour: 10, minute: 0));
      expect(controller.offset, 10 + 120 - 50);
      controller.jumpToTime(_config(), const TimeOfDay(hour: 17, minute: 59));
      expect(controller.offset, controller.position.maxScrollExtent);
      controller.dispose();
    });
  });

  group('layout memoization', () {
    testWidgets('multiColumn lays out again only when events change', (tester) async {
      var layouts = 0;
      List<ColumnEvent<String>> strategy(List<DayEvent<String>> events, {DateTime? startOfDay, DateTime? endOfDay}) {
        layouts++;
        return [for (final e in events) ColumnEvent(event: e, column: 0, totalColumns: 1)];
      }

      List<DayEvent<String>> events() => [DayEvent(value: 'A', start: DateTime(2026, 3, 2, 9), end: DateTime(2026, 3, 2, 10))];
      Widget build(List<DayEvent<String>> list) => _app(CalendarDayView.multiColumn<String>(events: list, itemBuilder: _tile, config: _config(strategy: strategy)));

      await tester.pumpWidget(build(events()));
      expect(layouts, 1);
      await tester.pumpWidget(build(events()));
      expect(layouts, 1, reason: 'equal events in a new list reuse the layout');

      final mutated = events();
      await tester.pumpWidget(build(mutated));
      mutated.add(DayEvent(value: 'B', start: DateTime(2026, 3, 2, 11), end: DateTime(2026, 3, 2, 12)));
      await tester.pumpWidget(build(mutated));
      expect(layouts, 2, reason: 'a list changed in place is laid out again');
      expect(find.text('B'), findsOneWidget);
    });

    testWidgets('500 events lay out and build quickly', (tester) async {
      DateTime startOf(int i) => DateTime(2026, 3, 2, 8).add(Duration(minutes: (i * 7) % 600));
      final events = [for (var i = 0; i < 500; i++) DayEvent<String>(value: 'E$i', start: startOf(i), end: startOf(i).add(Duration(minutes: 15 + i % 90)))];
      final categories = [for (var c = 0; c < 10; c++) EventCategory(id: '$c', name: 'Room $c')];
      final categorized = [for (final (i, e) in events.indexed) CategorizedDayEvent<String>(categoryId: '${i % 10}', value: e.value, start: e.start, end: e.end)];

      final watch = Stopwatch()..start();
      await tester.pumpWidget(_app(CalendarDayView.multiColumn<String>(events: events, itemBuilder: _tile, config: _config())));
      final multiColumnMs = watch.elapsedMilliseconds;

      watch.reset();
      await tester.pumpWidget(_app(CalendarDayView.category<String>(
        events: categorized,
        categories: categories,
        itemBuilder: (context, constraints, category, time, event) => const SizedBox.expand(),
        config: CategoryDayViewConfig(currentDate: day, showCurrentTimeLine: false, spanEventsAcrossRows: true),
      )));
      final categoryMs = watch.elapsedMilliseconds;

      // Generous bounds: this guards against quadratic blow-ups, not small slowdowns.
      expect(multiColumnMs, lessThan(3000));
      expect(categoryMs, lessThan(3000));
      // ignore: avoid_print
      print('500 events: multiColumn ${multiColumnMs}ms, category ${categoryMs}ms');
    });
  });
}

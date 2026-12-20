import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:calendar_day_view/src/day_views/category/category_2d_day_view.dart';
import 'package:calendar_day_view/src/day_views/in_row_calendar_day_view.dart';
import 'package:calendar_day_view/src/extensions/date_time_extension.dart';
import 'package:calendar_day_view/src/utils/events_utils.dart';
import 'package:calendar_day_view/src/widgets/current_time_line_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final d = DateTime(2024, 1, 1);
DateTime at(int h, [int m = 0]) => DateTime(2024, 1, 1, h, m);

void main() {
  test('timeList keeps the partial last row (18:00 for endOfDay 18:59)', () {
    final c = OverFlowDayViewConfig(currentDate: d);
    expect(c.timeList.last, at(18));
  });

  testWidgets('in-row groups by start in [row, row + gap) without duplicates', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: CalendarDayView.inRow<String>(
        config: InRowDayViewConfig(currentDate: d, timeGap: 15, startOfDay: const TimeOfDay(hour: 10, minute: 0), endOfDay: const TimeOfDay(hour: 11, minute: 0)),
        events: [
          DayEvent(value: 'A', start: at(10, 0), end: at(10, 10)),
          DayEvent(value: 'B', start: at(10, 5), end: at(10, 10)),
        ],
        timeRowBuilder: (context, constraints, events) => Text(events.map((e) => e.value).join(',')),
      ),
    ));
    expect(find.text('A,B'), findsOneWidget);
    expect(find.text('A'), findsNothing);
  });

  testWidgets('category overflow offsets events from their row start and honors showAllEventsInCell', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CalendarDayView.categoryOverflow<String>(
          config: CategoryDayViewConfig(currentDate: d, timeGap: 30, heightPerMin: 1, showAllEventsInCell: true, startOfDay: const TimeOfDay(hour: 7, minute: 0)),
          categories: [const EventCategory(id: 'c', name: 'C')],
          events: [
            CategorizedDayEvent(categoryId: 'c', value: 'E1', start: at(10, 45), end: at(11, 0)),
            CategorizedDayEvent(categoryId: 'c', value: 'E2', start: at(10, 50), end: at(11, 0)),
          ],
          itemBuilder: (context, constraints, category, time, event) => Text(event.value),
        ),
      ),
    ));
    final tableTop = tester.getTopLeft(find.byType(CategoryOverflowDayView<String>)).dy;
    expect(tester.getTopLeft(find.text('E1')).dy - tableTop, 30 + 7 * 30 + 15);
    expect(find.text('E2'), findsOneWidget);
  });

  test('processOverflowEvents skips the first event when it is before startOfDay', () {
    final rows = processOverflowEvents<String>(
      [DayEvent(value: 'early', start: at(5), end: at(6)), DayEvent(value: 'ok', start: at(9), end: at(10))],
      startOfDay: at(7),
      endOfDay: at(18, 59),
    );
    expect(rows.expand((r) => r.events).map((e) => e.value), ['ok']);
  });

  test('processOverflowEvents crops new rows when cropBottomEvents is on', () {
    final rows = processOverflowEvents<String>(
      [DayEvent(value: 'a', start: at(9), end: at(10)), DayEvent(value: 'late', start: at(18), end: at(20))],
      startOfDay: at(7),
      endOfDay: at(18, 59),
      cropBottomEvents: true,
    );
    expect(rows.last.end, at(18, 59));
  });

  testWidgets('overflow view uses config.moreOnRowButton', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: CalendarDayView.overflow<String>(
        config: OverFlowDayViewConfig(currentDate: d, renderRowAsListView: true, showMoreOnRowButton: true, moreOnRowButton: const Text('MORE')),
        events: [DayEvent(value: 'a', start: at(9), end: at(10))],
        itemBuilder: (c, cons, i, e) => SizedBox(width: 50, child: Text(e.value)),
      ),
    ));
    expect(find.text('MORE'), findsOneWidget);
  });

  test('inTheGap works when the gap crosses an hour', () {
    expect(at(11, 10).inTheGap(at(10, 30), 60), isTrue);
  });

  testWidgets('in-row current time line is not drawn on other dates', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: CalendarDayView.inRow<String>(
        config: InRowDayViewConfig(
          currentDate: DateTime(2000, 1, 1),
          startOfDay: const TimeOfDay(hour: 0, minute: 0),
          endOfDay: const TimeOfDay(hour: 23, minute: 59),
          heightPerMin: 0.1,
        ),
        events: const [],
        itemBuilder: (c, cons, i, e) => const SizedBox(),
      ),
    ));
    expect(find.byType(CurrentTimeLineWidget, skipOffstage: false), findsNothing);
  });

  testWidgets('category view fits all categories when horizontal scroll is off', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CalendarDayView.category<String>(
          config: CategoryDayViewConfig(currentDate: d),
          categories: [for (var i = 1; i <= 5; i++) EventCategory(id: '$i', name: 'Cat $i')],
          events: const [],
          itemBuilder: (context, constraints, category, time, event) => const SizedBox(),
        ),
      ),
    ));
    expect(tester.getTopRight(find.text('Cat 5')).dx, lessThanOrEqualTo(800));
  });

  testWidgets('category emptyTileBuilder cells still fire onTimeTap', (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CalendarDayView.category<String>(
          config: CategoryDayViewConfig(currentDate: d),
          categories: [const EventCategory(id: '1', name: 'Cat 1')],
          events: const [],
          onTimeTap: (c, t) => tapped = true,
          emptyTileBuilder: (constraints, category, time) => const Text('free'),
          itemBuilder: (context, constraints, category, time, event) => const SizedBox(),
        ),
      ),
    ));
    await tester.tap(find.text('free').first);
    expect(tapped, isTrue);
  });

  testWidgets('multi-column sizes from its parent, not the screen', (tester) async {
    double? w;
    await tester.pumpWidget(MaterialApp(
      home: Row(children: [
        SizedBox(
          width: 400,
          child: CalendarDayView.multiColumn<String>(
            config: MultiColumnDayViewConfig<String>(currentDate: d),
            events: [DayEvent(value: 'a', start: at(9), end: at(10))],
            itemBuilder: (c, cons, e, col, total) {
              w = cons.maxWidth;
              return const SizedBox();
            },
          ),
        ),
        const Expanded(child: SizedBox()),
      ]),
    ));
    expect(w, 400 - 70);
  });

  test('DayEvent.compare returns 0 for equal starts', () {
    expect(DayEvent(value: 'a', start: at(9)).compare(DayEvent(value: 'b', start: at(9))), 0);
  });

  test('CategorizedDayEvent.copyWith keeps its type and categoryId', () {
    final e = CategorizedDayEvent(categoryId: 'x', value: 'a', start: at(9));
    final copy = e.copyWith(value: 'b');
    expect(copy, isA<CategorizedDayEvent<String>>());
    expect(copy.categoryId, 'x');
  });

  test('DayEvent equality is symmetric with CategorizedDayEvent', () {
    final a = DayEvent<String>(value: 'a', start: at(9));
    final b = CategorizedDayEvent<String>(categoryId: 'x', value: 'a', start: at(9));
    expect(a == b, b == a);
  });

  test('CategoryDayViewController leaves user scroll controllers alive', () {
    final h = ScrollController();
    CategoryDayViewController(horizontalScrollController: h).dispose();
    expect(() => h.addListener(() {}), returnsNormally);
  });

  test('timeList with 30 min gap and exact end', () {
    final c = OverFlowDayViewConfig(currentDate: d, timeGap: 30, endOfDay: const TimeOfDay(hour: 9, minute: 0));
    expect(c.timeList, [at(7), at(7, 30), at(8), at(8, 30)]);
  });

  test('inTheGap respects the date', () {
    expect(DateTime(2024, 1, 2, 10, 5).inTheGap(at(10), 15), isFalse);
  });

  testWidgets('in-row onTimeTap reports the tapped time rounded to 5 minutes', (tester) async {
    DateTime? tapped;
    await tester.pumpWidget(MaterialApp(
      home: CalendarDayView.inRow<String>(
        config: InRowDayViewConfig(currentDate: d, timeGap: 60, heightPerMin: 2, startOfDay: const TimeOfDay(hour: 9, minute: 0), endOfDay: const TimeOfDay(hour: 12, minute: 0)),
        events: const [],
        onTimeTap: (t) => tapped = t,
        itemBuilder: (c, cons, i, e) => const SizedBox(),
      ),
    ));
    final rowTop = tester.getTopLeft(find.byType(InRowEventRowWidget<String>).first);
    // 31 px at 2 px/min ≈ 15.5 min → 15
    await tester.tapAt(rowTop + const Offset(200, 31));
    expect(tapped, at(9, 15));
  });

  testWidgets('event-only view does not merge events from different days', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: CalendarDayView.eventOnly<String>(
        config: EventDayViewConfig(currentDate: d),
        events: [
          DayEvent(value: 'today', start: at(9)),
          DayEvent(value: 'tomorrow', start: DateTime(2024, 1, 2, 9)),
        ],
        itemBuilder: (c, i, e) => Text(e.value),
      ),
    ));
    final y1 = tester.getTopLeft(find.text('today')).dy;
    final y2 = tester.getTopLeft(find.text('tomorrow')).dy;
    expect(y2, greaterThan(y1 + 20)); // separate slots, not stacked in one list
  });

  testWidgets('current time line starts at the event column for a right time column', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Stack(children: [CurrentTimeLineWidget(top: 10, left: 0, width: 300)]),
    ));
    final line = tester.getRect(find.byType(Divider));
    expect(line.left, 0);
    expect(line.width, 300);
  });
}

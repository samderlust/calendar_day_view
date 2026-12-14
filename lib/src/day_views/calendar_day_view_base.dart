import 'package:flutter/material.dart';

import '../../calendar_day_view.dart';
import 'category/category_2d_day_view.dart';
import 'event_calendar_day_view.dart';
import 'in_row_calendar_day_view.dart';
import 'multi_column/multi_column_calendar_day_view.dart';
import 'overflow/overflow_calendar_day_view.dart';

/// Abstract base class and factory for all calendar day view widgets.
///
/// Do not extend this class directly. Use the named static constructors to
/// create a specific view type:
///
/// - [CalendarDayView.overflow] — events span across time slots
/// - [CalendarDayView.multiColumn] — overlapping events laid out side-by-side
/// - [CalendarDayView.multiDay] — several days side by side (3-day, week)
/// - [CalendarDayView.category] — fixed grid of category columns
/// - [CalendarDayView.categoryOverflow] — category columns with overflow events
/// - [CalendarDayView.inRow] — events in the same time gap grouped in one row
/// - [CalendarDayView.eventOnly] — chronological list of events (no time grid)
abstract class CalendarDayView<T extends Object> extends Widget {
  /// Const constructor for subclasses.
  const CalendarDayView({super.key});

  /// Creates an [OverFlowCalendarDayView] — a time-grid view where events
  /// visually overflow across multiple time rows based on their duration.
  ///
  /// Events with overlapping time ranges are grouped into rows that render
  /// either as fixed-width columns or as horizontally scrollable lists
  /// (see [OverFlowDayViewConfig.renderRowAsListView]).
  ///
  /// [itemBuilder] is called for each event tile and must be provided
  /// (or the deprecated [overflowItemBuilder]). [onTimeTap] is optional and
  /// fires when the user taps an empty area of the time grid.
  static CalendarDayView<T> overflow<T extends Object>({
    required List<DayEvent<T>> events,
    DayViewItemBuilder<T>? itemBuilder,
    @Deprecated('Renamed to itemBuilder. Will be removed in 8.0.0.') DayViewItemBuilder<T>? overflowItemBuilder,
    OnTimeTap? onTimeTap,
    required OverFlowDayViewConfig config,
  }) {
    final builder = itemBuilder ?? overflowItemBuilder;
    if (builder == null) throw ArgumentError.notNull('itemBuilder');
    return OverFlowCalendarDayView<T>(
      events: events,
      overflowItemBuilder: builder,
      onTimeTap: onTimeTap,
      config: config,
    );
  }

  /// Creates a [CategoryDayView] — a 2D grid where each column represents
  /// an [EventCategory] and each row is a fixed time slot.
  ///
  /// Events are placed into the cell matching their category and time slot.
  /// Only events whose [CategorizedDayEvent.categoryId] matches one of
  /// [categories] are rendered.
  ///
  /// Use [CategoryDayViewConfig.showAllEventsInCell] to render multiple
  /// events per cell side-by-side, and [emptyTileBuilder] to customize
  /// empty cells.
  static CalendarDayView<T> category<T extends Object>({
    required CategoryDayViewConfig config,
    required List<CategorizedDayEvent<T>> events,
    required List<EventCategory> categories,
    required CategoryDayViewEventBuilder<T> itemBuilder,
    CategoryDayViewController? controller,
    CategoryDayViewTileTap? onTimeTap,
    CategoryEmptyTileBuilder? emptyTileBuilder,
  }) =>
      CategoryDayView(
        config: config,
        events: events,
        categories: categories,
        eventBuilder: itemBuilder,
        onTimeTap: onTimeTap,
        emptyTileBuilder: emptyTileBuilder,
        controller: controller,
      );

  /// Creates a [CategoryOverflowDayView] — like [category], but events may
  /// visually overflow into adjacent time slots within the same category
  /// column.
  ///
  /// Useful when events have longer durations than a single time slot.
  static CalendarDayView<T> categoryOverflow<T extends Object>({
    CategoryDayViewController? controller,
    required List<CategorizedDayEvent<T>> events,
    required List<EventCategory> categories,
    required CategoryDayViewEventBuilder<T> itemBuilder,
    CategoryDayViewTileTap? onTimeTap,
    CategoryEmptyTileBuilder? emptyTileBuilder,
    required CategoryDayViewConfig config,
  }) =>
      CategoryOverflowDayView(
        controller: controller,
        config: config,
        events: events,
        categories: categories,
        eventBuilder: itemBuilder,
        onTimeTap: onTimeTap,
        emptyTileBuilder: emptyTileBuilder,
      );

  /// Creates an [InRowCalendarDayView] — a time-grid view where all events
  /// whose start falls within the same time gap are grouped into a single
  /// horizontal row.
  ///
  /// Provide either [itemBuilder] (one event at a time) or [timeRowBuilder]
  /// (all events in the row at once) — not both.
  static CalendarDayView<T> inRow<T extends Object>({
    required List<DayEvent<T>> events,
    DayViewItemBuilder<T>? itemBuilder,
    DayViewTimeRowBuilder<T>? timeRowBuilder,
    OnTimeTap? onTimeTap,
    required InRowDayViewConfig config,
  }) =>
      InRowCalendarDayView(
        events: events,
        itemBuilder: itemBuilder,
        timeRowBuilder: timeRowBuilder,
        onTimeTap: onTimeTap,
        config: config,
      );

  /// Creates an [EventCalendarDayView] — a chronological list of events
  /// without a fixed time grid.
  ///
  /// Only time slots that contain at least one event are rendered, sorted
  /// by start time. Set [EventDayViewConfig.showHourly] to group by hour.
  static CalendarDayView<T> eventOnly<T extends Object>({
    required List<DayEvent<T>> events,
    EventDayViewItemBuilder<T>? itemBuilder,
    @Deprecated('Renamed to itemBuilder. Will be removed in 8.0.0.') EventDayViewItemBuilder<T>? eventDayViewItemBuilder,
    IndexedWidgetBuilder? itemSeparatorBuilder,
    required EventDayViewConfig config,
  }) {
    final builder = itemBuilder ?? eventDayViewItemBuilder;
    if (builder == null) throw ArgumentError.notNull('itemBuilder');
    return EventCalendarDayView(
      itemSeparatorBuilder: itemSeparatorBuilder,
      events: events,
      eventDayViewItemBuilder: builder,
      config: config,
    );
  }

  /// Creates a [MultiColumnCalendarDayView] — a Google Calendar-style
  /// layout where overlapping events are placed side-by-side in columns.
  ///
  /// The number of columns is automatically determined per overlap cluster
  /// by the default greedy interval graph coloring algorithm. Provide
  /// [MultiColumnDayViewConfig.overlapStrategy] to supply a custom layout
  /// algorithm.
  ///
  /// Optional: [onEventChanged] enables long-press drag to move and a bottom
  /// handle to resize events; [onRangeSelected] enables long-press drag on
  /// empty space to select a range; [allDayEvents] with [allDayItemBuilder]
  /// adds an all-day strip above the grid.
  static CalendarDayView<T> multiColumn<T extends Object>({
    required List<DayEvent<T>> events,
    required MultiColumnItemBuilder<T> itemBuilder,
    OnTimeTap? onTimeTap,
    required MultiColumnDayViewConfig<T> config,
    OnEventChanged<T>? onEventChanged,
    OnRangeSelected? onRangeSelected,
    List<DayEvent<T>>? allDayEvents,
    AllDayItemBuilder<T>? allDayItemBuilder,
    DayHeaderBuilder? dayHeaderBuilder,
  }) =>
      MultiColumnCalendarDayView<T>(
        events: events,
        itemBuilder: itemBuilder,
        onTimeTap: onTimeTap,
        config: config,
        onEventChanged: onEventChanged,
        onRangeSelected: onRangeSelected,
        allDayEvents: allDayEvents,
        allDayItemBuilder: allDayItemBuilder,
        dayHeaderBuilder: dayHeaderBuilder,
      );

  /// Creates a multi-day view: [numberOfDays] consecutive days side by side,
  /// starting at [DayViewConfig.currentDate], sharing one time column (a
  /// 3-day or week view). Each day lays out overlapping events like
  /// [multiColumn]; events crossing midnight show in both days.
  ///
  /// With [onEventChanged], events can also be dragged to another day.
  static CalendarDayView<T> multiDay<T extends Object>({
    required List<DayEvent<T>> events,
    required MultiColumnItemBuilder<T> itemBuilder,
    required MultiColumnDayViewConfig<T> config,
    int numberOfDays = 3,
    OnTimeTap? onTimeTap,
    OnEventChanged<T>? onEventChanged,
    OnRangeSelected? onRangeSelected,
    List<DayEvent<T>>? allDayEvents,
    AllDayItemBuilder<T>? allDayItemBuilder,
    DayHeaderBuilder? dayHeaderBuilder,
  }) =>
      MultiColumnCalendarDayView<T>(
        events: events,
        itemBuilder: itemBuilder,
        onTimeTap: onTimeTap,
        config: config,
        numberOfDays: numberOfDays,
        onEventChanged: onEventChanged,
        onRangeSelected: onRangeSelected,
        allDayEvents: allDayEvents,
        allDayItemBuilder: allDayItemBuilder,
        dayHeaderBuilder: dayHeaderBuilder,
      );
}

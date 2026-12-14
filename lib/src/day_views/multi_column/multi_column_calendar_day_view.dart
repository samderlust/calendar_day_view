import 'package:flutter/material.dart';

import '../../../calendar_day_view.dart';
import '../../extensions/date_time_extension.dart';
import '../../extensions/day_event_layout_extension.dart';
import '../../utils/multi_column_utils.dart';
import '../../widgets/background_ignore_pointer.dart';
import '../../widgets/current_time_line_widget.dart';
import '../../widgets/time_row_parts.dart';
import '../current_time_mixin.dart';

/// A day view that lays out overlapping events side-by-side in columns,
/// similar to Google Calendar or Outlook.
///
/// When events overlap in time, they are automatically placed in separate
/// columns that share the available horizontal space. Events that do not
/// directly overlap reclaim column slots — for example, if event A ends
/// before event C starts, C can reuse A's column even when both transitively
/// overlap through event B.
///
/// The default layout algorithm is a greedy interval graph coloring with
/// cluster-based total-column assignment (see [assignColumns]). To implement
/// a custom layout, provide [MultiColumnDayViewConfig.overlapStrategy].
///
/// Prefer using the factory [CalendarDayView.multiColumn] rather than
/// constructing this widget directly.
///
/// Example:
/// ```dart
/// CalendarDayView.multiColumn<String>(
///   config: MultiColumnDayViewConfig<String>(
///     currentDate: DateTime.now(),
///     timeGap: 60,
///     heightPerMin: 2,
///     scrollToCurrentTime: true,
///   ),
///   events: events,
///   onTimeTap: (time) => handleTap(time),
///   itemBuilder: (context, constraints, event, column, totalColumns) {
///     return MyEventTile(event: event);
///   },
/// );
/// ```
class MultiColumnCalendarDayView<T extends Object> extends StatefulWidget implements CalendarDayView<T> {
  /// Creates a multi-column calendar day view.
  ///
  /// [events], [itemBuilder] and [config] are required. [onTimeTap] is
  /// optional — when provided, tapping empty space in the time grid fires
  /// the callback with the tapped time (rounded to the nearest 5 minutes).
  const MultiColumnCalendarDayView({
    super.key,
    required this.events,
    required this.itemBuilder,
    this.onTimeTap,
    required this.config,
  });

  /// Behavior and visual configuration for this view.
  ///
  /// Use [MultiColumnDayViewConfig.overlapStrategy] to supply a custom
  /// layout algorithm for overlapping events.
  final MultiColumnDayViewConfig<T> config;

  /// The events to display in the day view.
  ///
  /// Events with a null `end` default to a 30-minute duration.
  final List<DayEvent<T>> events;

  /// Builder invoked for each event tile.
  ///
  /// The builder receives the constrained size of the tile, the event, and
  /// its assigned `columnIndex` and `totalColumns` within its overlap cluster
  /// — useful for styling events differently based on column position.
  final MultiColumnItemBuilder<T> itemBuilder;

  /// Called when the user taps an empty time slot.
  ///
  /// The reported [DateTime] is rounded to the nearest 5 minutes. When null,
  /// taps pass through to underlying events.
  final OnTimeTap? onTimeTap;

  @override
  State<MultiColumnCalendarDayView> createState() => _MultiColumnCalendarDayViewState<T>();
}

class _MultiColumnCalendarDayViewState<T extends Object> extends State<MultiColumnCalendarDayView<T>> with CurrentTimeMixin<MultiColumnCalendarDayView<T>> {
  List<ColumnEvent<T>> _columnEvents = [];

  @override
  DayViewConfig get dayViewConfig => widget.config;

  @override
  void initState() {
    super.initState();
    _processEvents();
    initCurrentTime();
  }

  void _processEvents() {
    final config = widget.config;
    final strategy = config.overlapStrategy;
    _columnEvents = strategy != null
        ? strategy(widget.events, startOfDay: config.timeStart, endOfDay: config.timeEnd)
        : assignColumns<T>(widget.events, startOfDay: config.timeStart, endOfDay: config.timeEnd, defaultEventDuration: config.defaultEventDuration);
  }

  @override
  void didUpdateWidget(covariant MultiColumnCalendarDayView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _processEvents();
    updateCurrentTime(oldWidget.config);
  }

  @override
  void dispose() {
    disposeCurrentTime();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final decoration = widget.config.decoration;
    final timeList = widget.config.timeList;
    final totalHeight = timeList.length * widget.config.rowHeight;

    return SafeArea(
      child: Column(
        children: [
          if (decoration.header != null) decoration.header!(context),
          Expanded(
            child: LayoutBuilder(builder: (context, constraints) {
              final viewWidth = constraints.maxWidth;
              final effectiveTimeColumnWidth = decoration.effectiveTimeColumnWidth;
              final eventColumnWidth = viewWidth - effectiveTimeColumnWidth;
              final eventColumnLeft = decoration.resolveTimeColumnPosition(Directionality.of(context)) == TimeColumnPosition.left ? effectiveTimeColumnWidth : 0.0;

              return SingleChildScrollView(
                primary: widget.config.primary,
                controller: effectiveScrollController,
                physics: widget.config.physics ?? const ClampingScrollPhysics(),
                padding: const EdgeInsets.only(top: 10, bottom: 10),
                child: SizedBox(
                  height: totalHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Column(
                        children: [
                          for (final time in timeList)
                            TimeGridRow(
                              key: ValueKey(time),
                              time: time,
                              viewWidth: viewWidth,
                              config: widget.config,
                              onTimeTap: widget.onTimeTap,
                            ),
                        ],
                      ),
                      BackgroundIgnorePointer(
                        ignored: widget.onTimeTap == null,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: _buildEventWidgets(context, eventColumnWidth, eventColumnLeft),
                        ),
                      ),
                      if (isCurrentTimeLineVisible)
                        decoration.currentTimeLine?.call(currentTimeTop, viewWidth) ??
                            CurrentTimeLineWidget(
                              top: currentTimeTop,
                              left: eventColumnLeft,
                              width: eventColumnWidth,
                              color: decoration.currentTimeLineColor,
                            ),
                    ],
                  ),
                ),
              );
            }),
          ),
          if (decoration.footer != null) decoration.footer!(context),
        ],
      ),
    );
  }

  List<Widget> _buildEventWidgets(BuildContext context, double eventColumnWidth, double eventColumnLeft) {
    return _columnEvents.map((ce) {
      final event = ce.event;
      final visibleStart = event.startFrom(widget.config.timeStart);
      final top = visibleStart.minuteFrom(widget.config.timeStart) * widget.config.heightPerMin;

      final columnWidth = eventColumnWidth / ce.totalColumns;
      final left = eventColumnLeft + ce.column * columnWidth;

      var height = event.visibleMinsFrom(widget.config.timeStart, widget.config.defaultEventDuration) * widget.config.heightPerMin;
      if (widget.config.cropBottomEvents) {
        final eventEnd = event.endOr(widget.config.defaultEventDuration);
        if (eventEnd.isAfter(widget.config.timeEnd)) {
          final maxMinutes = widget.config.timeEnd.difference(visibleStart).inMinutes;
          height = maxMinutes * widget.config.heightPerMin;
        }
      }

      final constraints = BoxConstraints(
        maxHeight: height,
        minHeight: height,
        maxWidth: columnWidth,
        minWidth: columnWidth,
      );

      return Positioned(
        top: top,
        left: left,
        child: widget.itemBuilder(context, constraints, event, ce.column, ce.totalColumns),
      );
    }).toList();
  }
}

import 'package:flutter/material.dart';

import '../../calendar_day_view.dart';
import '../extensions/date_time_extension.dart';
import '../widgets/time_row_parts.dart';

/// Day View that only show time slot with Events
///
/// this day view doesn't display with a fixed time gap
/// it listed and sorted by the time that the events start
///
/// [DayViewConfig.startOfDay], [DayViewConfig.endOfDay],
/// [DayViewConfig.showCurrentTimeLine] and [DayViewConfig.scrollToCurrentTime]
/// have no effect on this view.
class EventCalendarDayView<T extends Object> extends StatefulWidget implements CalendarDayView<T> {
  const EventCalendarDayView({
    super.key,
    required this.events,
    required this.eventDayViewItemBuilder,
    this.itemSeparatorBuilder,
    required this.config,
  });

  final EventDayViewConfig config;

  /// List of events to be display in the day view
  final List<DayEvent<T>> events;

  /// builder for each item
  final EventDayViewItemBuilder<T> eventDayViewItemBuilder;

  /// build separator between each item
  final IndexedWidgetBuilder? itemSeparatorBuilder;

  @override
  State<EventCalendarDayView> createState() => _EventCalendarDayViewState<T>();
}

class _EventCalendarDayViewState<T extends Object> extends State<EventCalendarDayView<T>> {
  List<DateTime> _timesInDay = [];

  @override
  void initState() {
    super.initState();
    _timesInDay = getTimeList();
  }

  DateTime _slotOf(DayEvent<T> event) => widget.config.showHourly ? event.start.hourOnly() : event.start.cleanSec();

  /// Distinct time slots that contain events, in chronological order
  /// (full date and time, so events on different days never merge).
  List<DateTime> getTimeList() => widget.events.map(_slotOf).toSet().toList()..sort();

  @override
  void didUpdateWidget(covariant EventCalendarDayView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _timesInDay = getTimeList();
  }

  @override
  Widget build(BuildContext context) {
    final decoration = widget.config.decoration;
    return LayoutBuilder(
      builder: (context, constraints) {
        final listView = ListView.builder(
          shrinkWrap: true,
          primary: widget.config.primary,
          controller: widget.config.controller,
          physics: widget.config.physics ?? const ClampingScrollPhysics(),
          padding: const EdgeInsets.only(top: 20, bottom: 20),
          itemCount: _timesInDay.length,
          itemBuilder: (context, index) {
            final time = _timesInDay.elementAt(index);
            final events = widget.events.where((event) => _slotOf(event) == time).toList();
            return Padding(
              padding: widget.config.timeSlotPadding ?? const EdgeInsets.symmetric(vertical: 5),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  buildTimeRowDivider(context, widget.config, time, thickness: 1),
                  Row(
                    textDirection: TextDirection.ltr,
                    mainAxisSize: MainAxisSize.max,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _buildRowChildren(context, time, events),
                  ),
                ],
              ),
            );
          },
        );

        return SafeArea(
          child: Column(
            children: [
              if (decoration.header != null) decoration.header!(context),
              Expanded(child: listView),
              if (decoration.footer != null) decoration.footer!(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTimeLabel(BuildContext context, DateTime time) {
    return Transform(
      transform: Matrix4.translationValues(0, -20, 0),
      child: SizedBox(
        height: 40,
        width: widget.config.decoration.timeColumnWidth,
        child: buildTimeLabelContent(context, widget.config, time),
      ),
    );
  }

  Widget _buildEventsArea(Iterable<DayEvent<T>> events) {
    return Expanded(
      child: Padding(
        padding: widget.config.rowPadding ?? const EdgeInsets.all(0),
        child: ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: events.length,
          separatorBuilder: widget.itemSeparatorBuilder ?? (context, index) => const SizedBox(height: 5),
          itemBuilder: (context, index) {
            return widget.eventDayViewItemBuilder(
              context,
              index,
              events.elementAt(index),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildRowChildren(BuildContext context, DateTime time, Iterable<DayEvent<T>> events) {
    final eventsArea = _buildEventsArea(events);
    // Children are in physical order; the Row is laid out left to right.
    return switch (widget.config.decoration.resolveTimeColumnPosition(Directionality.of(context))) {
      TimeColumnPosition.left => [_buildTimeLabel(context, time), eventsArea],
      TimeColumnPosition.right => [eventsArea, _buildTimeLabel(context, time)],
      _ => [eventsArea],
    };
  }
}

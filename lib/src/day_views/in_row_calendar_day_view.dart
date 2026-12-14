import 'package:flutter/material.dart';

import '../../calendar_day_view.dart';
import '../extensions/date_time_extension.dart';
import '../widgets/current_time_line_widget.dart';
import '../widgets/time_row_parts.dart';
import 'current_time_mixin.dart';

/// Show events in a time gap window in a single row
///
/// ex: if `timeGap` is 15, the events that have start time from `10:00` up to
/// (but not including) `10:15` will be displayed in the same row.
class InRowCalendarDayView<T extends Object> extends StatefulWidget implements CalendarDayView<T> {
  const InRowCalendarDayView({
    super.key,
    required this.events,
    this.itemBuilder,
    this.timeRowBuilder,
    this.onTimeTap,
    required this.config,
  })  : assert(timeRowBuilder != null || itemBuilder != null),
        assert(timeRowBuilder == null || itemBuilder == null);

  final InRowDayViewConfig config;

  /// List of events to be display in the day view
  final List<DayEvent<T>> events;

  /// builder for single item in a time row
  final DayViewItemBuilder<T>? itemBuilder;

  /// builder for single time row (this and [itemBuilder] can not exist at the same time)
  final DayViewTimeRowBuilder<T>? timeRowBuilder;

  /// Called when the user taps a row, with the tapped time rounded to the
  /// nearest 5 minutes.
  final OnTimeTap? onTimeTap;

  @override
  State<InRowCalendarDayView> createState() => _InRowCalendarDayViewState<T>();
}

class _InRowCalendarDayViewState<T extends Object> extends State<InRowCalendarDayView<T>> with CurrentTimeMixin<InRowCalendarDayView<T>> {
  @override
  DayViewConfig get dayViewConfig => widget.config;

  @override
  void initState() {
    super.initState();
    initCurrentTime();
  }

  @override
  void didUpdateWidget(covariant InRowCalendarDayView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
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
    return SafeArea(
      child: Column(
        children: [
          if (decoration.header != null) decoration.header!(context),
          Expanded(
            child: LayoutBuilder(builder: (context, constraints) {
              final viewWidth = constraints.maxWidth;
              return ListView.builder(
                primary: widget.config.primary,
                controller: effectiveScrollController,
                physics: widget.config.physics ?? const ClampingScrollPhysics(),
                padding: const EdgeInsets.only(top: 20, bottom: 20),
                itemCount: timeList.length,
                itemBuilder: (context, index) {
                  final time = timeList[index];
                  final rowEvents = widget.events.where((event) => event.startInThisGap(time, widget.config.timeGap));

                  if (rowEvents.isEmpty && widget.config.showWithEventOnly) {
                    return const SizedBox.shrink();
                  }

                  return InRowEventRowWidget(
                    viewWidth: viewWidth,
                    time: time,
                    rowEvents: rowEvents,
                    onTimeTap: widget.onTimeTap,
                    itemBuilder: widget.itemBuilder,
                    timeRowBuilder: widget.timeRowBuilder,
                    config: widget.config,
                    currentTime: currentTime,
                  );
                },
              );
            }),
          ),
          if (decoration.footer != null) decoration.footer!(context),
        ],
      ),
    );
  }
}

class InRowEventRowWidget<T extends Object> extends StatelessWidget {
  const InRowEventRowWidget({
    super.key,
    required this.viewWidth,
    required this.time,
    required this.rowEvents,
    required this.onTimeTap,
    required this.itemBuilder,
    required this.timeRowBuilder,
    required this.config,
    required this.currentTime,
  });

  final double viewWidth;
  final DateTime time;
  final Iterable<DayEvent<T>> rowEvents;

  final DateTime currentTime;
  final void Function(DateTime)? onTimeTap;
  final DayViewItemBuilder<T>? itemBuilder;
  final DayViewTimeRowBuilder<T>? timeRowBuilder;
  final InRowDayViewConfig config;

  @override
  Widget build(BuildContext context) {
    final background = buildRowBackground(context, config, time, viewWidth);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: config.rowHeight,
        maxHeight: config.rowHeight,
        maxWidth: viewWidth,
        minWidth: 0,
      ),
      child: Stack(
        children: [
          if (background != null) background,
          buildTimeRowDivider(context, config, time),
          Row(
            textDirection: TextDirection.ltr,
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _buildRowChildren(context),
          ),
          if (config.showCurrentTimeLine && currentTime.inTheGap(time, config.timeGap)) _buildCurrentTimeLine(context),
        ],
      ),
    );
  }

  Widget _buildCurrentTimeLine(BuildContext context) {
    final top = currentTime.minuteFrom(time) * config.heightPerMin;
    final decoration = config.decoration;
    if (decoration.currentTimeLine != null) {
      return decoration.currentTimeLine!(top, viewWidth);
    }
    final timeColumnWidth = decoration.effectiveTimeColumnWidth;
    return CurrentTimeLineWidget(
      top: top,
      left: decoration.resolveTimeColumnPosition(Directionality.of(context)) == TimeColumnPosition.left ? timeColumnWidth : 0,
      width: viewWidth - timeColumnWidth,
      color: decoration.currentTimeLineColor,
    );
  }

  Widget _buildTimeLabel(BuildContext context) {
    return Transform(
      transform: Matrix4.translationValues(0, -20, 0),
      child: SizedBox(
        height: 40,
        width: config.decoration.timeColumnWidth,
        child: buildTimeLabelContent(context, config, time),
      ),
    );
  }

  Widget _buildEventsArea(BuildContext context) {
    final events = rowEvents.toList();
    return Expanded(
      // Own node with explicit children, so event tiles keep their own
      // semantics instead of merging into the row's button label.
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        button: onTimeTap != null,
        onTap: onTimeTap == null ? null : () => onTimeTap!(time),
        label: onTimeTap == null ? null : formatTimeLabel(context, time, config.time12),
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTapUp: onTimeTap == null ? null : (details) => onTimeTap!(roundedTapTime(time, details.localPosition.dy, config)),
          child: LayoutBuilder(
            builder: (context, constrains) {
              return SizedBox(
                height: config.rowHeight,
                child: Builder(
                  builder: (context) {
                    if (timeRowBuilder != null) {
                      return timeRowBuilder!(context, constrains, events);
                    }
                    if (events.isEmpty) return const SizedBox.shrink();
                    final tileConstraints = BoxConstraints(
                      maxHeight: config.rowHeight,
                      maxWidth: constrains.maxWidth / events.length,
                    );
                    return Row(
                      children: [
                        for (var i = 0; i < events.length; i++) itemBuilder!(context, tileConstraints, i, events[i]),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRowChildren(BuildContext context) {
    final eventsArea = _buildEventsArea(context);
    // Children are in physical order; the Row is laid out left to right.
    return switch (config.decoration.resolveTimeColumnPosition(Directionality.of(context))) {
      TimeColumnPosition.left => [_buildTimeLabel(context), eventsArea],
      TimeColumnPosition.right => [eventsArea, _buildTimeLabel(context)],
      _ => [eventsArea],
    };
  }
}

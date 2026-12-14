import 'package:flutter/material.dart';

import '../../../calendar_day_view.dart';
import '../../models/overflow_event.dart';
import '../../utils/events_utils.dart';
import '../../widgets/background_ignore_pointer.dart';
import '../../widgets/current_time_line_widget.dart';
import '../../widgets/time_row_parts.dart';
import '../current_time_mixin.dart';
import 'widgets/overflow_fixed_width_events_widget.dart';
import 'widgets/overflow_list_view_row.dart';

/// A time-grid day view where events visually overflow across multiple time
/// rows based on their duration.
///
/// Prefer using the factory [CalendarDayView.overflow].
class OverFlowCalendarDayView<T extends Object> extends StatefulWidget implements CalendarDayView<T> {
  const OverFlowCalendarDayView({
    super.key,
    required this.events,
    this.overflowItemBuilder,
    this.onTimeTap,
    required this.config,
  }) : assert(overflowItemBuilder != null, 'overflowItemBuilder is required to render events');

  final OverFlowDayViewConfig config;

  /// List of events to be display in the day view
  final List<DayEvent<T>> events;

  /// builder for single event. Required in practice.
  final DayViewItemBuilder<T>? overflowItemBuilder;

  /// allow user to tap on Day view
  final OnTimeTap? onTimeTap;

  @override
  State<OverFlowCalendarDayView> createState() => _OverFlowCalendarDayViewState<T>();
}

class _OverFlowCalendarDayViewState<T extends Object> extends State<OverFlowCalendarDayView<T>> with CurrentTimeMixin<OverFlowCalendarDayView<T>> {
  List<OverflowEventsRow<T>> _overflowEvents = [];

  @override
  DavViewConfig get dayViewConfig => widget.config;

  @override
  void initState() {
    super.initState();
    _processEvents();
    initCurrentTime();
  }

  void _processEvents() {
    _overflowEvents = processOverflowEvents(
      [...widget.events]..sort((a, b) => a.compare(b)),
      startOfDay: widget.config.timeStart,
      endOfDay: widget.config.timeEnd,
      cropBottomEvents: widget.config.cropBottomEvents,
    );
  }

  @override
  void didUpdateWidget(covariant OverFlowCalendarDayView<T> oldWidget) {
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
              final eventColumnLeft = decoration.timeColumnPosition == TimeColumnPosition.left ? effectiveTimeColumnWidth : 0.0;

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
                        child: widget.config.renderRowAsListView
                            ? OverFlowListViewRowView(
                                overflowEvents: _overflowEvents,
                                overflowItemBuilder: widget.overflowItemBuilder!,
                                heightUnit: widget.config.heightPerMin,
                                eventColumnWith: eventColumnWidth,
                                showMoreOnRowButton: widget.config.showMoreOnRowButton,
                                moreOnRowButton: widget.config.moreOnRowButton,
                                cropBottomEvents: widget.config.cropBottomEvents,
                                timeStart: widget.config.timeStart,
                                totalHeight: totalHeight,
                                timeTitleColumnWidth: eventColumnLeft,
                              )
                            : OverflowFixedWidthEventsWidget(
                                heightUnit: widget.config.heightPerMin,
                                eventColumnWidth: eventColumnWidth,
                                timeTitleColumnWidth: eventColumnLeft,
                                timeStart: widget.config.timeStart,
                                overflowEvents: _overflowEvents,
                                overflowItemBuilder: widget.overflowItemBuilder!,
                                cropBottomEvents: widget.config.cropBottomEvents,
                                timeEnd: widget.config.timeEnd,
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
}

/// Background time row of [OverFlowCalendarDayView].
@Deprecated('Internal widget. Will be removed in 7.0.0. Use DayViewDecoration to customize rows.')
class OverflowTimeRowWidget extends StatelessWidget {
  @Deprecated('Internal widget. Will be removed in 7.0.0. Use DayViewDecoration to customize rows.')
  const OverflowTimeRowWidget({
    super.key,
    required this.time,
    required this.viewWidth,
    required this.config,
    required this.onTimeTap,
    this.timeLabelBuilder,
  });

  final DateTime time;
  final double viewWidth;
  final OverFlowDayViewConfig config;
  final OnTimeTap? onTimeTap;

  /// Ignored — use [DayViewDecoration.timeLabel].
  final TimeLabelBuilder? timeLabelBuilder;

  @override
  Widget build(BuildContext context) => TimeGridRow(time: time, viewWidth: viewWidth, config: config, onTimeTap: onTimeTap);
}

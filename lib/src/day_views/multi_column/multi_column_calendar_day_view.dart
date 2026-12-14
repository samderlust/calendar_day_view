import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../calendar_day_view.dart';
import '../../extensions/date_time_extension.dart';
import '../../extensions/day_event_layout_extension.dart';
import '../../utils/multi_column_utils.dart';
import '../../widgets/background_ignore_pointer.dart';
import '../../widgets/current_time_line_widget.dart';
import '../../widgets/time_row_parts.dart';
import '../current_time_mixin.dart';

/// A time-grid view that lays out overlapping events side-by-side in
/// columns, similar to Google Calendar or Outlook. Shows one day
/// ([CalendarDayView.multiColumn]) or several days next to each other
/// ([CalendarDayView.multiDay]).
///
/// When events overlap in time, they are placed in separate columns that
/// share the day's width. Events that do not directly overlap reclaim column
/// slots — for example, if event A ends before event C starts, C can reuse
/// A's column even when both transitively overlap through event B.
///
/// The default layout algorithm is a greedy interval graph coloring with
/// cluster-based total-column assignment (see [assignColumns]). To implement
/// a custom layout, provide [MultiColumnDayViewConfig.overlapStrategy].
///
/// Optional interactions:
/// - [onEventChanged]: long-press an event and drag to move it (across days
///   in the multi-day view), or drag its bottom edge to resize it
/// - [onRangeSelected]: long-press empty space and drag to select a range
/// - [allDayEvents] with [allDayItemBuilder]: a strip of all-day bars above
///   the grid, spanning the days each event covers
///
/// Prefer the factories [CalendarDayView.multiColumn] and
/// [CalendarDayView.multiDay] over constructing this widget directly.
class MultiColumnCalendarDayView<T extends Object> extends StatefulWidget implements CalendarDayView<T> {
  /// Creates a multi-column calendar day view.
  const MultiColumnCalendarDayView({
    super.key,
    required this.events,
    required this.itemBuilder,
    this.onTimeTap,
    required this.config,
    this.numberOfDays = 1,
    this.allDayEvents,
    this.allDayItemBuilder,
    this.dayHeaderBuilder,
    this.onEventChanged,
    this.onRangeSelected,
  })  : assert(numberOfDays > 0, 'numberOfDays must be at least 1'),
        assert(allDayEvents == null || allDayItemBuilder != null, 'allDayEvents need an allDayItemBuilder');

  /// Behavior and visual configuration for this view. The first day shown
  /// is [DayViewConfig.currentDate].
  final MultiColumnDayViewConfig<T> config;

  /// The timed events to display. Events with a null `end` last
  /// [DayViewConfig.defaultEventDuration].
  final List<DayEvent<T>> events;

  /// Builder invoked for each event tile, with the event's assigned
  /// `columnIndex` and `totalColumns` within its overlap cluster.
  final MultiColumnItemBuilder<T> itemBuilder;

  /// Called when the user taps an empty time slot, with the tapped time
  /// rounded to the nearest 5 minutes.
  final OnTimeTap? onTimeTap;

  /// How many consecutive days to show, starting at
  /// [DayViewConfig.currentDate]. Defaults to 1.
  final int numberOfDays;

  /// Events shown in the all-day strip above the grid instead of in it. An
  /// event covers every day from its start date to its end date; an end at
  /// exactly midnight is exclusive.
  final List<DayEvent<T>>? allDayEvents;

  /// Builder for one all-day bar. Required when [allDayEvents] is given.
  final AllDayItemBuilder<T>? allDayItemBuilder;

  /// Builder for the day headers. Headers are shown when [numberOfDays] is
  /// more than 1 or this builder is given.
  final DayHeaderBuilder? dayHeaderBuilder;

  /// Enables moving and resizing events. Called with the new times when a
  /// drag ends; update your event list to apply it.
  final OnEventChanged<T>? onEventChanged;

  /// Enables selecting a time range by long-pressing empty space and
  /// dragging. Called when the drag ends.
  final OnRangeSelected? onRangeSelected;

  @override
  State<MultiColumnCalendarDayView<T>> createState() => _MultiColumnCalendarDayViewState<T>();
}

class _AllDayBar<T extends Object> {
  _AllDayBar(this.event, this.first, this.last);

  final DayEvent<T> event;
  final int first;
  final int last;
  int lane = 0;
}

class _Drag<T extends Object> {
  _Drag(this.event, {required this.resize});

  final DayEvent<T> event;
  final bool resize;
  Offset offset = Offset.zero;
}

class _Create {
  _Create(this.day, this.anchor) : current = anchor;

  final int day;
  final int anchor;
  int current;
}

class _MultiColumnCalendarDayViewState<T extends Object> extends State<MultiColumnCalendarDayView<T>> with CurrentTimeMixin<MultiColumnCalendarDayView<T>> {
  List<List<ColumnEvent<T>>> _dayColumns = const [];
  List<_AllDayBar<T>> _allDayBars = const [];
  int _allDayLanes = 0;

  Object? _layoutKey;
  List<DayEvent<T>>? _eventsSnapshot;
  List<DayEvent<T>>? _allDaySnapshot;

  _Drag<T>? _drag;
  _Create? _create;

  // Geometry of the last build, used by gesture handlers.
  double _dayWidth = 0;
  double _eventsLeft = 0;
  bool _rtl = false;
  final List<Rect> _eventRects = [];

  MultiColumnDayViewConfig<T> get config => widget.config;

  int get _days => widget.numberOfDays;

  @override
  DayViewConfig get dayViewConfig => widget.config;

  List<DateTime> get _dates {
    final first = DateUtils.dateOnly(config.currentDate);
    return [for (var i = 0; i < _days; i++) DateUtils.addDaysToDate(first, i)];
  }

  DateTime _dayStart(DateTime day) => day.copyTimeAndMinClean(config.startOfDay);

  DateTime _dayEnd(DateTime day) => day.copyTimeAndMinClean(config.endOfDay);

  @override
  void initState() {
    super.initState();
    _layoutIfNeeded(force: true);
    initCurrentTime();
  }

  @override
  void didUpdateWidget(covariant MultiColumnCalendarDayView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _layoutIfNeeded();
    updateCurrentTime(oldWidget.config);
  }

  @override
  void dispose() {
    disposeCurrentTime();
    super.dispose();
  }

  /// Recomputes the column layout only when the events or the settings that
  /// affect it changed. Events are compared by value, so lists mutated in
  /// place are still picked up.
  void _layoutIfNeeded({bool force = false}) {
    final key = (config.timeStart, config.timeEnd, _days, config.defaultEventDuration, config.overlapStrategy);
    final allDay = widget.allDayEvents ?? <DayEvent<T>>[];
    if (!force && key == _layoutKey && listEquals(widget.events, _eventsSnapshot) && listEquals(allDay, _allDaySnapshot)) return;
    _layoutKey = key;
    _eventsSnapshot = List.of(widget.events);
    _allDaySnapshot = List.of(allDay);

    final dates = _dates;
    _dayColumns = [for (final day in dates) _layoutDay(_dayStart(day), _dayEnd(day))];
    _layoutAllDay(dates, allDay);
  }

  List<ColumnEvent<T>> _layoutDay(DateTime start, DateTime end) {
    final strategy = config.overlapStrategy;
    if (strategy == null) return assignColumns<T>(widget.events, startOfDay: start, endOfDay: end, defaultEventDuration: config.defaultEventDuration);

    // Custom strategies see concrete ends: events without one get
    // defaultEventDuration, then the results are mapped back to the
    // caller's events.
    final originals = Map<DayEvent<T>, DayEvent<T>>.identity();
    final input = <DayEvent<T>>[];
    for (final event in widget.events) {
      if (event.end != null) {
        input.add(event);
        continue;
      }
      final withEnd = event.copyWith(end: event.endOr(config.defaultEventDuration));
      originals[withEnd] = event;
      input.add(withEnd);
    }
    return [
      for (final ce in strategy(input, startOfDay: start, endOfDay: end))
        originals.containsKey(ce.event) ? ColumnEvent(event: originals[ce.event]!, column: ce.column, totalColumns: ce.totalColumns) : ce,
    ];
  }

  void _layoutAllDay(List<DateTime> dates, List<DayEvent<T>> allDay) {
    final first = dates.first;
    int dayIndex(DateTime date) => (DateUtils.dateOnly(date).difference(first).inHours / 24).round();

    final bars = <_AllDayBar<T>>[];
    for (final event in allDay) {
      final end = event.end;
      var lastDay = DateUtils.dateOnly(end ?? event.start);
      // An end at exactly midnight does not include that day.
      if (end != null && end.isAfter(event.start) && end == DateUtils.dateOnly(end)) lastDay = DateUtils.addDaysToDate(lastDay, -1);
      final from = math.max(0, dayIndex(event.start));
      final to = math.min(_days - 1, dayIndex(lastDay));
      if (to < 0 || from > _days - 1 || to < from) continue;
      bars.add(_AllDayBar(event, from, to));
    }
    bars.sort((a, b) => a.first != b.first ? a.first.compareTo(b.first) : (b.last - b.first).compareTo(a.last - a.first));

    final laneEnds = <int>[];
    for (final bar in bars) {
      var lane = laneEnds.indexWhere((end) => end < bar.first);
      if (lane == -1) {
        lane = laneEnds.length;
        laneEnds.add(bar.last);
      } else {
        laneEnds[lane] = bar.last;
      }
      bar.lane = lane;
    }
    _allDayBars = bars;
    _allDayLanes = laneEnds.length;
  }

  int _physicalDay(int day) => _rtl ? _days - 1 - day : day;

  double _dayLeft(int day) => _eventsLeft + _physicalDay(day) * _dayWidth;

  /// Top offset and height of [event] in the column of the day starting at
  /// [dayStart].
  (double, double) _geometry(DayEvent<T> event, DateTime dayStart, DateTime dayEnd) {
    final h = config.heightPerMin;
    final visibleStart = event.startFrom(dayStart);
    final top = visibleStart.minuteFrom(dayStart) * h;
    var height = event.visibleMinsFrom(dayStart, config.defaultEventDuration) * h;
    if (config.cropBottomEvents && event.endOr(config.defaultEventDuration).isAfter(dayEnd)) {
      height = dayEnd.difference(visibleStart).inMinutes * h;
    }
    return (top, math.max(0, height));
  }

  @override
  void scrollToCurrentTime() {
    if (_days == 1) return super.scrollToCurrentTime();
    if (!mounted) return;
    final now = DateTime.now();
    final today = _dates.where((d) => DateUtils.isSameDay(d, now)).firstOrNull;
    final ctrl = effectiveScrollController;
    if (today == null || ctrl == null || !ctrl.hasClients) return;
    if (now.isBefore(_dayStart(today)) || !now.isBefore(_dayEnd(today))) return;
    final offset = now.minuteFrom(_dayStart(today)) * config.heightPerMin - 50;
    ctrl.animateTo(offset.clamp(0.0, ctrl.position.maxScrollExtent), duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final decoration = config.decoration;
    final dates = _dates;
    final showDayHeader = _days > 1 || widget.dayHeaderBuilder != null;
    final showAllDay = _allDayLanes > 0 && widget.allDayItemBuilder != null;
    _rtl = Directionality.of(context) == TextDirection.rtl;

    return SafeArea(
      child: LayoutBuilder(builder: (context, constraints) {
        final viewWidth = constraints.maxWidth;
        final timeWidth = decoration.effectiveTimeColumnWidth;
        final side = decoration.resolveTimeColumnPosition(Directionality.of(context));
        _eventsLeft = side == TimeColumnPosition.left ? timeWidth : 0.0;
        final eventsWidth = viewWidth - timeWidth;
        _dayWidth = eventsWidth / _days;

        return Column(
          children: [
            if (decoration.header != null) decoration.header!(context),
            if (showDayHeader) _buildDayHeaders(context, dates, side, timeWidth),
            if (showAllDay) _buildAllDayStrip(context, viewWidth),
            Expanded(child: _buildGrid(context, dates, viewWidth, eventsWidth)),
            if (decoration.footer != null) decoration.footer!(context),
          ],
        );
      }),
    );
  }

  Widget _buildDayHeaders(BuildContext context, List<DateTime> dates, TimeColumnPosition side, double timeWidth) {
    final cells = [
      for (final date in dates)
        Expanded(
          child: widget.dayHeaderBuilder?.call(context, date, DateUtils.isSameDay(date, currentTime)) ?? _DefaultDayHeader(date: date, isToday: DateUtils.isSameDay(date, currentTime)),
        ),
    ];
    return Row(
      textDirection: TextDirection.ltr,
      children: [
        if (side == TimeColumnPosition.left) SizedBox(width: timeWidth),
        ...(_rtl ? cells.reversed : cells),
        if (side == TimeColumnPosition.right) SizedBox(width: timeWidth),
      ],
    );
  }

  Widget _buildAllDayStrip(BuildContext context, double viewWidth) {
    final laneHeight = config.allDayRowHeight;
    return SizedBox(
      width: viewWidth,
      height: _allDayLanes * laneHeight + 4,
      child: Stack(
        children: [
          for (final bar in _allDayBars)
            Positioned(
              top: 2 + bar.lane * laneHeight,
              left: _dayLeft(_rtl ? bar.last : bar.first),
              width: (bar.last - bar.first + 1) * _dayWidth,
              height: laneHeight,
              child: widget.allDayItemBuilder!(
                context,
                BoxConstraints.tightFor(width: (bar.last - bar.first + 1) * _dayWidth, height: laneHeight),
                bar.event,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGrid(BuildContext context, List<DateTime> dates, double viewWidth, double eventsWidth) {
    final decoration = config.decoration;
    final timeList = config.timeList;
    final totalHeight = timeList.length * config.rowHeight;
    final canCreate = widget.onRangeSelected != null;
    final gridTap = _days > 1 && widget.onTimeTap != null;

    Widget rows = Column(
      children: [
        for (final time in timeList)
          TimeGridRow(
            key: ValueKey(time),
            time: time,
            viewWidth: viewWidth,
            config: config,
            onTimeTap: _days == 1 ? widget.onTimeTap : null,
          ),
      ],
    );
    if (canCreate || gridTap) {
      rows = GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapUp: gridTap ? (details) => _onGridTap(details.localPosition, dates) : null,
        onLongPressStart: canCreate ? (details) => _startCreate(details.localPosition) : null,
        onLongPressMoveUpdate: canCreate ? (details) => _updateCreate(details.localPosition) : null,
        onLongPressEnd: canCreate ? (_) => _endCreate(dates) : null,
        child: rows,
      );
    }

    final todayIndex = dates.indexWhere((d) => DateUtils.isSameDay(d, currentTime));
    final showNow = config.showCurrentTimeLine && todayIndex >= 0 && !currentTime.isBefore(_dayStart(dates[todayIndex])) && currentTime.isBefore(_dayEnd(dates[todayIndex]));
    final nowTop = showNow ? currentTime.minuteFrom(_dayStart(dates[todayIndex])) * config.heightPerMin : 0.0;

    _eventRects.clear();
    final eventWidgets = _buildEventWidgets(context, dates);
    final dragPreview = _buildDragPreview(context, dates);

    return SingleChildScrollView(
      primary: config.primary,
      controller: effectiveScrollController,
      physics: config.physics ?? const ClampingScrollPhysics(),
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: SizedBox(
        height: totalHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            rows,
            for (var p = 1; p < _days; p++)
              Positioned(
                left: _eventsLeft + p * _dayWidth,
                top: 0,
                bottom: 0,
                width: 1,
                child: IgnorePointer(child: ColoredBox(color: decoration.dividerColor ?? Colors.grey.withValues(alpha: .3))),
              ),
            BackgroundIgnorePointer(
              ignored: widget.onTimeTap == null && !canCreate,
              child: Stack(clipBehavior: Clip.none, children: eventWidgets),
            ),
            if (_create != null) _buildCreatePreview(context, dates),
            if (dragPreview != null) dragPreview,
            if (showNow && decoration.currentTimeLine != null && _days > 1)
              // Multi-day: the custom line is laid out inside today's column only.
              Positioned(
                left: _dayLeft(todayIndex),
                width: _dayWidth,
                top: 0,
                bottom: 0,
                child: IgnorePointer(child: Stack(clipBehavior: Clip.none, children: [decoration.currentTimeLine!(nowTop, _dayWidth)])),
              )
            else if (showNow)
              decoration.currentTimeLine?.call(nowTop, viewWidth) ??
                  CurrentTimeLineWidget(
                    top: nowTop,
                    left: _days == 1 ? _eventsLeft : _dayLeft(todayIndex),
                    width: _days == 1 ? eventsWidth : _dayWidth,
                    color: decoration.currentTimeLineColor,
                  ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildEventWidgets(BuildContext context, List<DateTime> dates) {
    final widgets = <Widget>[];
    for (var day = 0; day < _days; day++) {
      final dayStart = _dayStart(dates[day]);
      final dayEnd = _dayEnd(dates[day]);
      for (final ce in _dayColumns[day]) {
        final (top, height) = _geometry(ce.event, dayStart, dayEnd);
        final columnWidth = _dayWidth / ce.totalColumns;
        final left = _dayLeft(day) + ce.column * columnWidth;
        _eventRects.add(Rect.fromLTWH(left, top, columnWidth, height));

        Widget child = widget.itemBuilder(
          context,
          BoxConstraints(minWidth: columnWidth, maxWidth: columnWidth, minHeight: height, maxHeight: height),
          ce.event,
          ce.column,
          ce.totalColumns,
        );
        if (widget.onEventChanged != null) {
          // Keep the tree shape stable while dragging so the gesture survives rebuilds.
          child = Opacity(opacity: identical(_drag?.event, ce.event) ? .35 : 1, child: _draggable(ce.event, height, child));
        }
        widgets.add(Positioned(top: top, left: left, child: child));
      }
    }
    return widgets;
  }

  Widget _draggable(DayEvent<T> event, double height, Widget child) {
    return GestureDetector(
      onLongPressStart: (_) => setState(() => _drag = _Drag(event, resize: false)),
      onLongPressMoveUpdate: (details) => setState(() => _drag?.offset = details.offsetFromOrigin),
      onLongPressEnd: (_) => _commitDrag(),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: math.min(12, height / 3),
            child: MouseRegion(
              cursor: SystemMouseCursors.resizeUpDown,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onVerticalDragStart: (_) => setState(() => _drag = _Drag(event, resize: true)),
                onVerticalDragUpdate: (details) => setState(() => _drag?.offset += Offset(0, details.delta.dy)),
                onVerticalDragEnd: (_) => _commitDrag(),
                onVerticalDragCancel: () => setState(() => _drag = null),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// New start and end for the event being dragged, moved in steps of
  /// [MultiColumnDayViewConfig.dragSnapMinutes] (and whole days
  /// horizontally in the multi-day view).
  (DateTime, DateTime) _previewTimes(_Drag<T> drag) {
    final snap = config.dragSnapMinutes;
    final minutes = (drag.offset.dy / config.heightPerMin / snap).round() * snap;
    final start = drag.event.start;
    final end = drag.event.endOr(config.defaultEventDuration);
    if (drag.resize) {
      final newEnd = end.add(Duration(minutes: minutes));
      final minEnd = start.add(Duration(minutes: snap));
      return (start, newEnd.isBefore(minEnd) ? minEnd : newEnd);
    }
    var days = _days > 1 && _dayWidth > 0 ? (drag.offset.dx / _dayWidth).round() : 0;
    if (_rtl) days = -days;
    DateTime shift(DateTime t) => DateTime(t.year, t.month, t.day + days, t.hour, t.minute + minutes, t.second);
    return (shift(start), shift(end));
  }

  void _commitDrag() {
    final drag = _drag;
    if (drag == null) return;
    final (start, end) = _previewTimes(drag);
    setState(() => _drag = null);
    if (start != drag.event.start || end != drag.event.endOr(config.defaultEventDuration)) {
      widget.onEventChanged?.call(drag.event, start, end);
    }
  }

  Widget? _buildDragPreview(BuildContext context, List<DateTime> dates) {
    final drag = _drag;
    if (drag == null) return null;
    final (start, end) = _previewTimes(drag);
    final day = dates.indexWhere((d) => !start.isAfter(_dayEnd(d)) && end.isAfter(_dayStart(d)));
    if (day == -1) return null;
    final preview = drag.event.copyWith(start: start, end: end);
    final (top, height) = _geometry(preview, _dayStart(dates[day]), _dayEnd(dates[day]));
    final label = '${formatTimeLabel(context, start, config.time12)} – ${formatTimeLabel(context, end, config.time12)}';
    return Positioned(
      left: _dayLeft(day),
      top: top,
      width: _dayWidth,
      height: height,
      child: IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))],
                ),
                child: widget.itemBuilder(context, BoxConstraints.tightFor(width: _dayWidth, height: height), preview, 0, 1),
              ),
            ),
            Positioned(top: -22, left: 4, child: _TimeBadge(text: label)),
          ],
        ),
      ),
    );
  }

  /// The day index and the minute offset from that day's start for a point
  /// in the grid, or null outside the event columns.
  (int, double)? _locate(Offset position) {
    if (_dayWidth <= 0) return null;
    final physical = ((position.dx - _eventsLeft) / _dayWidth).floor();
    if (physical < 0 || physical >= _days) return null;
    final day = _rtl ? _days - 1 - physical : physical;
    final maxMinutes = config.timeList.length * config.timeGap.toDouble();
    return (day, (position.dy / config.heightPerMin).clamp(0.0, maxMinutes));
  }

  void _onGridTap(Offset position, List<DateTime> dates) {
    final hit = _locate(position);
    if (hit == null) return;
    final minutes = (hit.$2 / 5).round() * 5;
    widget.onTimeTap?.call(_dayStart(dates[hit.$1]).add(Duration(minutes: minutes)));
  }

  void _startCreate(Offset position) {
    if (_eventRects.any((rect) => rect.contains(position))) return;
    final hit = _locate(position);
    if (hit == null) return;
    final snap = config.dragSnapMinutes;
    setState(() => _create = _Create(hit.$1, (hit.$2 / snap).floor() * snap));
  }

  void _updateCreate(Offset position) {
    final create = _create;
    if (create == null) return;
    final snap = config.dragSnapMinutes;
    final maxMinutes = config.timeList.length * config.timeGap;
    final minutes = ((position.dy / config.heightPerMin) / snap).round() * snap;
    setState(() => create.current = minutes.clamp(0, maxMinutes));
  }

  (int, int) _createRange(_Create create) {
    final snap = config.dragSnapMinutes;
    final from = math.min(create.anchor, create.current);
    var to = math.max(create.anchor, create.current);
    if (to - from < snap) to = from + snap;
    return (from, to);
  }

  void _endCreate(List<DateTime> dates) {
    final create = _create;
    if (create == null) return;
    setState(() => _create = null);
    final (from, to) = _createRange(create);
    final dayStart = _dayStart(dates[create.day]);
    widget.onRangeSelected?.call(dayStart.add(Duration(minutes: from)), dayStart.add(Duration(minutes: to)));
  }

  Widget _buildCreatePreview(BuildContext context, List<DateTime> dates) {
    final create = _create!;
    final (from, to) = _createRange(create);
    final dayStart = _dayStart(dates[create.day]);
    final color = Theme.of(context).colorScheme.primary;
    final label = '${formatTimeLabel(context, dayStart.add(Duration(minutes: from)), config.time12)} – '
        '${formatTimeLabel(context, dayStart.add(Duration(minutes: to)), config.time12)}';
    return Positioned(
      left: _dayLeft(create.day) + 2,
      width: _dayWidth - 4,
      top: from * config.heightPerMin,
      height: (to - from) * config.heightPerMin,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.all(6),
          alignment: AlignmentDirectional.topStart,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .16),
            border: Border.all(color: color, width: 1.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

class _TimeBadge extends StatelessWidget {
  const _TimeBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: scheme.inverseSurface, borderRadius: BorderRadius.circular(12)),
      child: Text(text, style: TextStyle(color: scheme.onInverseSurface, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class _DefaultDayHeader extends StatelessWidget {
  const _DefaultDayHeader({required this.date, required this.isToday});

  final DateTime date;
  final bool isToday;

  static const _fallbackWeekdays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = Localizations.of<MaterialLocalizations>(context, MaterialLocalizations);
    final weekday = (localizations?.narrowWeekdays ?? _fallbackWeekdays)[date.weekday % 7];
    final color = isToday ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(weekday, style: theme.textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: isToday ? BoxDecoration(color: theme.colorScheme.primary, shape: BoxShape.circle) : null,
            child: Text(
              '${date.day}',
              style: theme.textTheme.titleSmall?.copyWith(color: isToday ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

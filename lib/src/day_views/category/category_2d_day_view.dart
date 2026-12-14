import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';

import '../../../calendar_day_view.dart';
import '../../extensions/date_time_extension.dart';
import '../../extensions/day_event_layout_extension.dart';
import '../../widgets/current_time_line_widget.dart';
import '../../widgets/time_row_parts.dart';
import '../current_time_mixin.dart';

class CategoryDayView<T extends Object> extends StatelessWidget implements CalendarDayView<T> {
  const CategoryDayView({
    super.key,
    this.controller,
    required this.eventBuilder,
    this.onTimeTap,
    this.emptyTileBuilder,
    required this.events,
    required this.config,
    required this.categories,
  });

  final CategoryDayViewController? controller;
  final CategoryDayViewEventBuilder<T> eventBuilder;
  final CategoryDayViewTileTap? onTimeTap;
  final CategoryEmptyTileBuilder? emptyTileBuilder;
  final List<CategorizedDayEvent<T>> events;
  final CategoryDayViewConfig config;
  final List<EventCategory> categories;

  @override
  Widget build(BuildContext context) {
    return _CategoryTableView<T>(
      controller: controller,
      config: config,
      categories: categories,
      events: events,
      eventBuilder: eventBuilder,
      onTimeTap: onTimeTap,
      emptyTileBuilder: emptyTileBuilder,
      overflow: false,
    );
  }
}

class CategoryOverflowDayView<T extends Object> extends StatelessWidget implements CalendarDayView<T> {
  const CategoryOverflowDayView({
    super.key,
    this.controller,
    required this.eventBuilder,
    this.onTimeTap,
    this.emptyTileBuilder,
    required this.events,
    required this.config,
    required this.categories,
  });

  final CategoryDayViewController? controller;
  final CategoryDayViewEventBuilder<T> eventBuilder;
  final CategoryDayViewTileTap? onTimeTap;
  final CategoryEmptyTileBuilder? emptyTileBuilder;
  final List<CategorizedDayEvent<T>> events;
  final CategoryDayViewConfig config;
  final List<EventCategory> categories;

  @override
  Widget build(BuildContext context) {
    return _CategoryTableView<T>(
      controller: controller,
      config: config,
      categories: categories,
      events: events,
      eventBuilder: eventBuilder,
      onTimeTap: onTimeTap,
      emptyTileBuilder: emptyTileBuilder,
      overflow: true,
    );
  }
}

class _CategoryTableView<T extends Object> extends StatefulWidget {
  const _CategoryTableView({
    super.key,
    this.controller,
    required this.config,
    required this.categories,
    required this.events,
    required this.eventBuilder,
    this.onTimeTap,
    this.emptyTileBuilder,
    required this.overflow,
  });

  final CategoryDayViewController? controller;
  final CategoryDayViewConfig config;
  final List<EventCategory> categories;
  final List<CategorizedDayEvent<T>> events;
  final CategoryDayViewEventBuilder<T> eventBuilder;
  final CategoryDayViewTileTap? onTimeTap;
  final CategoryEmptyTileBuilder? emptyTileBuilder;
  final bool overflow;

  @override
  State<_CategoryTableView<T>> createState() => _CategoryTableViewState<T>();
}

class _CategoryTableViewState<T extends Object> extends State<_CategoryTableView<T>> with CurrentTimeMixin<_CategoryTableView<T>> {
  CategoryDayViewConfig get config => widget.config;

  @override
  DayViewConfig get dayViewConfig => widget.config;

  @override
  ScrollController? get userScrollController => widget.controller?.verticalScrollController;

  bool get _headerPinned => widget.overflow || config.freezeCategoryTitleRow;

  @override
  double get scrollLeadingOffset => _headerPinned ? 0 : config.rowHeight;

  @override
  void initState() {
    super.initState();
    initCurrentTime();
  }

  @override
  void didUpdateWidget(covariant _CategoryTableView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    updateCurrentTime(oldWidget.config);
  }

  @override
  void dispose() {
    disposeCurrentTime();
    super.dispose();
  }

  BorderSide get _columnBorder => BorderSide(
        color: config.verticalDivider?.color ?? config.decoration.dividerColor ?? Colors.grey,
        width: config.verticalDivider?.thickness ?? 1,
      );

  BorderSide get _rowBorder => BorderSide(
        color: config.horizontalDivider?.color ?? config.decoration.dividerColor ?? Colors.grey,
        width: config.horizontalDivider?.thickness ?? 1,
      );

  SpanDecoration _spanDecoration(BorderSide side, bool isFirst, {Color? color}) => SpanDecoration(
        color: color,
        border: SpanBorder(trailing: side, leading: isFirst ? side : BorderSide.none),
      );

  Color? _rowColor(int rowIndex) {
    if (rowIndex == 0) return null;
    return (rowIndex - 1).isEven ? config.evenRowColor : config.oddRowColor;
  }

  late _CellLayout<T> _rowSpans;
  Object? _layoutKey;
  List<CategorizedDayEvent<T>>? _eventsSnapshot;
  List<EventCategory>? _categoriesSnapshot;

  /// Recomputes the cell layout only when the events, categories or the
  /// settings it depends on changed. Lists are compared by value, so lists
  /// mutated in place are still picked up.
  void _layoutIfNeeded(List<DateTime> timeList) {
    final spanRows = config.spanEventsAcrossRows && !widget.overflow;
    final key = (config.timeStart, config.timeEnd, config.timeGap, spanRows, config.showAllEventsInCell, config.defaultEventDuration);
    if (key == _layoutKey && listEquals(widget.events, _eventsSnapshot) && listEquals(widget.categories, _categoriesSnapshot)) return;
    _layoutKey = key;
    _eventsSnapshot = List.of(widget.events);
    _categoriesSnapshot = List.of(widget.categories);
    _rowSpans = _CellLayout<T>.compute(
      events: widget.events,
      categories: widget.categories,
      timeList: timeList,
      timeGap: config.timeGap,
      spanRows: spanRows,
      showAllEventsInCell: config.showAllEventsInCell,
      defaultEventDuration: config.defaultEventDuration,
    );
  }

  @override
  Widget build(BuildContext context) {
    final decoration = config.decoration;
    final timeList = config.timeList;
    _layoutIfNeeded(timeList);
    final physics = config.physics ?? const ClampingScrollPhysics();

    final tableView = LayoutBuilder(builder: (context, constraints) {
      final eventPartLength = constraints.maxWidth - decoration.timeColumnWidth;
      final visibleColumns = config.allowHorizontalScroll ? config.columnsPerPage : widget.categories.length;
      final columnWidth = eventPartLength / (visibleColumns < 1 ? 1 : visibleColumns);

      widget.controller?.calibrate(columnWidth, config.columnsPerPage);

      return TableView.builder(
        columnCount: widget.categories.length + 1,
        rowCount: timeList.length + 1,
        pinnedColumnCount: 1,
        pinnedRowCount: _headerPinned ? 1 : 0,
        verticalDetails: ScrollableDetails(
          direction: AxisDirection.down,
          physics: physics,
          controller: effectiveScrollController,
        ),
        horizontalDetails: ScrollableDetails(
          direction: AxisDirection.right,
          physics: physics,
          controller: widget.controller?.horizontalScrollController,
        ),
        columnBuilder: (int index) {
          final spanDecoration = _spanDecoration(_columnBorder, index == 0);
          return TableSpan(
            foregroundDecoration: widget.overflow ? null : spanDecoration,
            backgroundDecoration: widget.overflow ? spanDecoration : null,
            extent: FixedTableSpanExtent(index == 0 ? decoration.timeColumnWidth : columnWidth),
          );
        },
        rowBuilder: (rowIndex) {
          final rowColor = _rowColor(rowIndex);
          final border = _spanDecoration(_rowBorder, rowIndex == 0);
          return TableSpan(
            foregroundDecoration: widget.overflow ? null : border,
            backgroundDecoration: widget.overflow ? _spanDecoration(_rowBorder, rowIndex == 0, color: rowColor) : (rowColor == null ? null : SpanDecoration(color: rowColor)),
            extent: FixedTableSpanExtent(config.rowHeight),
          );
        },
        cellBuilder: (BuildContext context, TableVicinity vicinity) {
          final rowIndex = vicinity.yIndex;
          final columnIndex = vicinity.xIndex;

          if (rowIndex == 0 && columnIndex == 0) return _buildLogo(context);
          if (rowIndex == 0) return _buildCategoryTitle(context, widget.categories[columnIndex - 1]);
          if (columnIndex == 0) return _buildTimeLabelColumn(context, rowIndex);

          // A row covered by a merged cell must return the same cell as the
          // row where the merge starts.
          final startRow = _rowSpans.coveredBy[(columnIndex, rowIndex)] ?? rowIndex;
          return _buildEventCell(
            context: context,
            rowIndex: startRow,
            columnIndex: columnIndex,
            tileWidth: columnWidth,
          );
        },
      );
    });

    if (decoration.header == null && decoration.footer == null) {
      return tableView;
    }
    return Column(
      children: [
        if (decoration.header != null) decoration.header!(context),
        Expanded(child: tableView),
        if (decoration.footer != null) decoration.footer!(context),
      ],
    );
  }

  TableViewCell _buildTimeLabelColumn(BuildContext context, int rowIndex) {
    final time = config.timeList[rowIndex - 1];
    final timeLabel = Padding(
      padding: const EdgeInsets.all(5),
      child: config.decoration.timeLabel?.call(context, time) ??
          FittedBox(
            fit: BoxFit.fitWidth,
            child: Text(
              formatTimeLabel(context, time, config.time12),
              style: config.decoration.effectiveTimeTextStyle,
              maxLines: 1,
            ),
          ),
    );

    return TableViewCell(child: timeLabel);
  }

  TableViewCell _buildLogo(BuildContext context) {
    return TableViewCell(
      child: config.logo ?? Container(decoration: config.headerDecoration),
    );
  }

  TableViewCell _buildCategoryTitle(BuildContext context, EventCategory category) {
    return TableViewCell(
      child: Container(
        decoration: config.headerDecoration,
        alignment: Alignment.center,
        child: Text(
          category.name,
          style: config.categoryTitleTextStyle ?? const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  TableViewCell _buildEventCell({
    required BuildContext context,
    required int rowIndex,
    required int columnIndex,
    required double tileWidth,
  }) {
    final time = config.timeList[rowIndex - 1];
    final category = widget.categories[columnIndex - 1];
    final cellEvents = _rowSpans.eventsAt(columnIndex, rowIndex);
    final span = _rowSpans.spanAt(columnIndex, rowIndex);
    final cellHeight = config.rowHeight * span;

    final Widget child;
    if (cellEvents.isEmpty) {
      child = _buildEmptyCell(context, category, time, tileWidth);
    } else if (widget.overflow) {
      child = _buildOverflowEventCell(cellEvents, category, time, tileWidth);
    } else if (config.showAllEventsInCell && cellEvents.length > 1) {
      child = _buildMultiEventCell(context, cellEvents, category, time, tileWidth, cellHeight);
    } else {
      child = Container(
        constraints: BoxConstraints(
          minWidth: tileWidth,
          maxWidth: tileWidth,
          minHeight: cellHeight,
          maxHeight: cellHeight,
        ),
        child: widget.eventBuilder(
          context,
          BoxConstraints(maxWidth: tileWidth, maxHeight: cellHeight),
          category,
          time,
          cellEvents.first,
        ),
      );
    }

    final merge = span > 1 ? (rowIndex, span) : null;
    if (!isCurrentTimeLineVisible || !currentTime.inTheGap(time, config.timeGap * span)) {
      return TableViewCell(rowMergeStart: merge?.$1, rowMergeSpan: merge?.$2, child: child);
    }

    final top = currentTime.minuteFrom(time) * config.heightPerMin;
    return TableViewCell(
      rowMergeStart: merge?.$1,
      rowMergeSpan: merge?.$2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: child),
          config.decoration.currentTimeLine?.call(top, tileWidth) ??
              CurrentTimeLineWidget(
                top: top,
                width: tileWidth,
                color: config.decoration.currentTimeLineColor,
                showDot: columnIndex == 1,
              ),
        ],
      ),
    );
  }

  Widget _buildEmptyCell(BuildContext context, EventCategory category, DateTime time, double tileWidth) {
    final cellConstraints = BoxConstraints(maxWidth: tileWidth, maxHeight: config.rowHeight);
    final onTap = widget.onTimeTap == null ? null : () => widget.onTimeTap!(category, time);
    return Semantics(
      button: onTap != null,
      label: onTap == null ? null : '${category.name}, ${formatTimeLabel(context, time, config.time12)}',
      onTap: onTap,
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.translucent,
        onTap: onTap,
        child: widget.emptyTileBuilder?.call(cellConstraints, category, time) ??
            SizedBox(
              width: tileWidth,
              height: config.rowHeight,
            ),
      ),
    );
  }

  Widget _buildOverflowEventCell(List<CategorizedDayEvent<T>> cellEvents, EventCategory category, DateTime time, double tileWidth) {
    final shown = config.showAllEventsInCell ? cellEvents : [cellEvents.first];
    final width = tileWidth / shown.length;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (var i = 0; i < shown.length; i++)
          Builder(builder: (context) {
            final event = shown[i];
            final constraints = BoxConstraints(
              maxHeight: event.visibleMinsFrom(time, config.defaultEventDuration) * config.heightPerMin,
              maxWidth: width,
            );
            return Positioned(
              top: event.startFrom(time).minuteFrom(time) * config.heightPerMin,
              left: i * width,
              child: Container(
                constraints: constraints,
                child: widget.eventBuilder(context, constraints, category, time, event),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildMultiEventCell(BuildContext context, List<CategorizedDayEvent<T>> cellEvents, EventCategory category, DateTime time, double tileWidth, double cellHeight) {
    final perEventWidth = tileWidth / cellEvents.length;
    return Row(
      children: cellEvents.map((event) {
        final constraints = BoxConstraints(
          maxWidth: perEventWidth,
          maxHeight: cellHeight,
        );
        return SizedBox(
          width: perEventWidth,
          height: cellHeight,
          child: widget.eventBuilder(context, constraints, category, time, event),
        );
      }).toList(),
    );
  }
}

/// Events per category cell, plus the row merges used when
/// [CategoryDayViewConfig.spanEventsAcrossRows] is on.
///
/// Keys are `(columnIndex, rowIndex)` in table coordinates (both 1-based,
/// row 0 and column 0 are the header and time label).
class _CellLayout<T extends Object> {
  _CellLayout._(this._events, this._spans, this.coveredBy);

  final Map<(int, int), List<CategorizedDayEvent<T>>> _events;
  final Map<(int, int), int> _spans;

  /// Rows hidden under a merged cell, mapped to the row the merge starts at.
  final Map<(int, int), int> coveredBy;

  List<CategorizedDayEvent<T>> eventsAt(int column, int row) => _events[(column, row)] ?? const [];

  int spanAt(int column, int row) => _spans[(column, row)] ?? 1;

  factory _CellLayout.compute({
    required List<CategorizedDayEvent<T>> events,
    required List<EventCategory> categories,
    required List<DateTime> timeList,
    required int timeGap,
    required bool spanRows,
    required bool showAllEventsInCell,
    required Duration defaultEventDuration,
  }) {
    final columnOf = {for (var i = 0; i < categories.length; i++) categories[i].id: i + 1};
    assert(columnOf.length == categories.length, 'EventCategory ids must be unique: events are placed in a column by categoryId.');
    final cells = <(int, int), List<CategorizedDayEvent<T>>>{};
    for (final event in events) {
      final column = columnOf[event.categoryId];
      if (column == null) continue;
      var rowIdx = timeList.indexWhere((time) => event.startInThisGap(time, timeGap));
      // An event that started before the first row (e.g. crossing midnight) shows in the first row.
      if (rowIdx == -1 && timeList.isNotEmpty && event.overlapsRange(timeList.first, timeList.first, defaultEventDuration)) rowIdx = 0;
      if (rowIdx == -1) continue;
      (cells[(column, rowIdx + 1)] ??= []).add(event);
    }

    final spans = <(int, int), int>{};
    final coveredBy = <(int, int), int>{};
    if (spanRows) {
      final starts = cells.keys.toList()..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
      for (final (column, row) in starts) {
        if (coveredBy.containsKey((column, row))) continue;
        final cellEvents = cells[(column, row)]!;
        final shown = showAllEventsInCell ? cellEvents : [cellEvents.first];
        final end = shown.map((e) => e.endOr(defaultEventDuration)).reduce((a, b) => a.isAfter(b) ? a : b);

        var last = row;
        // Grow while the next row starts before the event ends and has no events of its own.
        while (last < timeList.length && timeList[last].isBefore(end) && !cells.containsKey((column, last + 1))) {
          last++;
        }
        if (last == row) continue;
        spans[(column, row)] = last - row + 1;
        for (var r = row + 1; r <= last; r++) {
          coveredBy[(column, r)] = row;
        }
      }
    }
    return _CellLayout._(cells, spans, coveredBy);
  }
}

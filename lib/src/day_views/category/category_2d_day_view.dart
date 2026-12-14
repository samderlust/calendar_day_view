import 'package:flutter/material.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';

import '../../../calendar_day_view.dart';
import '../../extensions/date_time_extension.dart';
import '../../widgets/current_time_line_widget.dart';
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

  @override
  Widget build(BuildContext context) {
    final decoration = config.decoration;
    final timeList = config.timeList;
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

          return _buildEventCell(
            context: context,
            rowIndex: rowIndex,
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
              config.time12 ? time.hourDisplay12 : time.hourDisplay24,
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
    final cellEvents = widget.events.where((event) => event.startInThisGap(time, config.timeGap) && event.categoryId == category.id).toList();

    final Widget child;
    if (cellEvents.isEmpty) {
      child = _buildEmptyCell(context, category, time, tileWidth);
    } else if (widget.overflow) {
      child = _buildOverflowEventCell(cellEvents, category, time, tileWidth);
    } else if (config.showAllEventsInCell && cellEvents.length > 1) {
      child = _buildMultiEventCell(context, cellEvents, category, time, tileWidth);
    } else {
      child = Container(
        constraints: BoxConstraints(
          minWidth: tileWidth,
          maxWidth: tileWidth,
          minHeight: config.rowHeight,
          maxHeight: config.rowHeight,
        ),
        child: widget.eventBuilder(
          context,
          BoxConstraints(maxWidth: tileWidth, maxHeight: config.rowHeight),
          category,
          time,
          cellEvents.first,
        ),
      );
    }

    if (!isCurrentTimeLineVisible || !currentTime.inTheGap(time, config.timeGap)) {
      return TableViewCell(child: child);
    }

    final top = currentTime.minuteFrom(time) * config.heightPerMin;
    return TableViewCell(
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
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: widget.onTimeTap == null ? null : () => widget.onTimeTap!(category, time),
      child: widget.emptyTileBuilder?.call(cellConstraints, category, time) ??
          SizedBox(
            width: tileWidth,
            height: config.rowHeight,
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
              maxHeight: event.durationInMinsOr(config.defaultEventDuration) * config.heightPerMin,
              maxWidth: width,
            );
            return Positioned(
              top: event.start.minuteFrom(time) * config.heightPerMin,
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

  Widget _buildMultiEventCell(BuildContext context, List<CategorizedDayEvent<T>> cellEvents, EventCategory category, DateTime time, double tileWidth) {
    final perEventWidth = tileWidth / cellEvents.length;
    return Row(
      children: cellEvents.map((event) {
        final constraints = BoxConstraints(
          maxWidth: perEventWidth,
          maxHeight: config.rowHeight,
        );
        return SizedBox(
          width: perEventWidth,
          height: config.rowHeight,
          child: widget.eventBuilder(context, constraints, category, time, event),
        );
      }).toList(),
    );
  }
}

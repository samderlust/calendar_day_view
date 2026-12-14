import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'models.dart';

enum TimeFormat { auto, h12, h24 }

enum DividerStyle { subtle, solid, hourOnly }

enum OverlapMode { smart, stack, halfWidth }

/// Every option the demo exposes. Shared options apply to all views;
/// view-specific ones only to the view that uses them.
class DemoSettings extends ChangeNotifier {
  // Appearance
  bool dark = false;
  bool rtl = false;

  // Grid
  RangeValues hours = const RangeValues(6, 22);
  int timeGap = 60;
  double heightPerMin = 1.4;

  // Time labels
  TimeFormat timeFormat = TimeFormat.auto;
  TimeColumnPosition position = TimeColumnPosition.start;
  double timeColumnWidth = 64;

  // Decoration
  bool shadeLunch = true;
  bool shadeOffHours = true;
  DividerStyle dividerStyle = DividerStyle.subtle;
  bool customNowLine = true;
  bool showHeader = true;

  // Behavior
  bool showCurrentTimeLine = true;
  bool scrollToCurrentTime = true;
  bool cropBottomEvents = true;
  int defaultDurationMins = 45;

  // Overflow
  bool rowAsList = false;
  bool showMoreButton = true;

  // Category
  bool spanRows = true;
  bool showAllInCell = true;
  bool horizontalScroll = true;
  int columnsPerPage = 3;
  bool freezeHeader = true;
  bool zebra = true;
  bool emptyTileHint = true;

  // In-row
  bool showWithEventOnly = false;
  bool rowBuilderMode = false;

  // Event list
  bool showHourly = true;

  // Multi-column / week
  OverlapMode overlap = OverlapMode.smart;
  int dragSnap = 15;
  int weekDays = 5;
  bool showAllDay = true;

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  void reset() {
    final fresh = DemoSettings();
    dark = fresh.dark;
    rtl = fresh.rtl;
    hours = fresh.hours;
    timeGap = fresh.timeGap;
    heightPerMin = fresh.heightPerMin;
    timeFormat = fresh.timeFormat;
    position = fresh.position;
    timeColumnWidth = fresh.timeColumnWidth;
    shadeLunch = fresh.shadeLunch;
    shadeOffHours = fresh.shadeOffHours;
    dividerStyle = fresh.dividerStyle;
    customNowLine = fresh.customNowLine;
    showHeader = fresh.showHeader;
    showCurrentTimeLine = fresh.showCurrentTimeLine;
    scrollToCurrentTime = fresh.scrollToCurrentTime;
    cropBottomEvents = fresh.cropBottomEvents;
    defaultDurationMins = fresh.defaultDurationMins;
    rowAsList = fresh.rowAsList;
    showMoreButton = fresh.showMoreButton;
    spanRows = fresh.spanRows;
    showAllInCell = fresh.showAllInCell;
    horizontalScroll = fresh.horizontalScroll;
    columnsPerPage = fresh.columnsPerPage;
    freezeHeader = fresh.freezeHeader;
    zebra = fresh.zebra;
    emptyTileHint = fresh.emptyTileHint;
    showWithEventOnly = fresh.showWithEventOnly;
    rowBuilderMode = fresh.rowBuilderMode;
    showHourly = fresh.showHourly;
    overlap = fresh.overlap;
    dragSnap = fresh.dragSnap;
    weekDays = fresh.weekDays;
    showAllDay = fresh.showAllDay;
    fresh.dispose();
    notifyListeners();
  }

  // ---- Values handed to the package ----

  TimeOfDay get startOfDay => TimeOfDay(hour: hours.start.round(), minute: 0);

  /// Inclusive end: the last minute of the hour before [hours.end].
  TimeOfDay get endOfDay => TimeOfDay(hour: hours.end.round() - 1, minute: 59);

  /// `null` lets the package follow the locale and the device 24-hour setting.
  bool? get time12 => switch (timeFormat) {
        TimeFormat.auto => null,
        TimeFormat.h12 => true,
        TimeFormat.h24 => false,
      };

  Duration get defaultEventDuration => Duration(minutes: defaultDurationMins);

  TextDirection get textDirection => rtl ? TextDirection.rtl : TextDirection.ltr;

  /// Builds the shared [DayViewDecoration]. One decoration styles every view.
  ///
  /// [gridNowLine] is false for the category views, which draw the current
  /// time line per cell, so the full-width pill would repeat in each column.
  /// [columnNowLine] draws the custom line without the time-column pill, for
  /// the multi-day view, which places it in today's column.
  DayViewDecoration decoration(BuildContext context, {bool gridNowLine = true, bool columnNowLine = false, DayViewSectionBuilder? header}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final physicalSide = DayViewDecoration(timeColumnPosition: position).resolveTimeColumnPosition(textDirection);

    return DayViewDecoration(
      timeColumnWidth: timeColumnWidth,
      timeColumnPosition: position,
      timeTextStyle: theme.textTheme.labelSmall?.copyWith(
        color: scheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
        letterSpacing: .2,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      dividerColor: scheme.outlineVariant.withValues(alpha: .6),
      currentTimeLineColor: scheme.error,
      rowBackground: (shadeLunch || shadeOffHours) ? (context, time, constraints) => _rowBackground(context, time) : null,
      divider: (context, time) => _divider(scheme, time, physicalSide),
      currentTimeLine:
          customNowLine && gridNowLine ? (top, width) => _NowLine(top: top, width: width, side: columnNowLine ? TimeColumnPosition.none : physicalSide, columnWidth: timeColumnWidth) : null,
      header: showHeader ? header : null,
    );
  }

  Widget? _rowBackground(BuildContext context, DateTime time) {
    final scheme = Theme.of(context).colorScheme;
    if (shadeLunch && time.hour == 12) {
      return DecoratedBox(
        decoration: BoxDecoration(color: MeetingKind.social.color.withValues(alpha: .07)),
        child: Align(
          alignment: AlignmentDirectional.topEnd,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Text('Lunch', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: MeetingKind.social.color.withValues(alpha: .8))),
          ),
        ),
      );
    }
    if (shadeOffHours && (time.hour < 9 || time.hour >= 18)) {
      return ColoredBox(color: scheme.onSurface.withValues(alpha: .025));
    }
    return null;
  }

  Widget? _divider(ColorScheme scheme, DateTime time, TimeColumnPosition side) {
    final onHour = time.minute == 0;
    if (dividerStyle == DividerStyle.hourOnly && !onHour) return null;
    final color = switch (dividerStyle) {
      DividerStyle.solid => scheme.outlineVariant,
      _ => scheme.outlineVariant.withValues(alpha: onHour ? .7 : .35),
    };
    final inset = side == TimeColumnPosition.none ? 0.0 : timeColumnWidth;
    return Padding(
      // Physical padding: the time column side is resolved from the text direction.
      padding: EdgeInsets.only(left: side == TimeColumnPosition.left ? inset : 0, right: side == TimeColumnPosition.right ? inset : 0),
      child: Divider(height: 0, thickness: dividerStyle == DividerStyle.solid ? 1 : (onHour ? 1 : .5), color: color),
    );
  }
}

/// Custom current time line: a pill with the time over the time column and a
/// line across the events.
class _NowLine extends StatelessWidget {
  const _NowLine({required this.top, required this.width, required this.side, required this.columnWidth});

  final double top;
  final double width;
  final TimeColumnPosition side;
  final double columnWidth;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    final hasColumn = side != TimeColumnPosition.none;
    final pill = Container(
      width: columnWidth - 8,
      padding: const EdgeInsets.symmetric(vertical: 2),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Text(
        DateFormat.Hm().format(DateTime.now()),
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
      ),
    );
    final line = Expanded(child: Container(height: 2, color: color));
    return Positioned(
      top: top - 9,
      left: 0,
      width: width,
      height: 18,
      child: IgnorePointer(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              if (hasColumn && side == TimeColumnPosition.left) ...[const SizedBox(width: 4), pill, const SizedBox(width: 4)],
              if (!hasColumn) Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              line,
              if (!hasColumn)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    DateFormat.Hm().format(DateTime.now()),
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
                  ),
                ),
              if (hasColumn && side == TimeColumnPosition.right) ...[const SizedBox(width: 4), pill, const SizedBox(width: 4)],
            ],
          ),
        ),
      ),
    );
  }
}

/// Makes [DemoSettings] available to the widget tree and rebuilds dependents
/// whenever an option changes.
class SettingsScope extends InheritedNotifier<DemoSettings> {
  const SettingsScope({super.key, required DemoSettings settings, required super.child}) : super(notifier: settings);

  static DemoSettings of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SettingsScope>()!.notifier!;
}

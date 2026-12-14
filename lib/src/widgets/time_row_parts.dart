import 'package:flutter/material.dart';

import '../day_views/day_view_config.dart';
import '../extensions/date_time_extension.dart';
import '../models/typedef.dart';

/// Time for a tap at [dy] pixels into the row starting at [rowTime],
/// rounded to the nearest 5 minutes.
DateTime roundedTapTime(DateTime rowTime, double dy, DavViewConfig config) {
  final minuteFraction = (dy / config.rowHeight) * config.timeGap;
  final roundedMinute = ((minuteFraction / 5).round() * 5).clamp(0, config.timeGap).toInt();
  return rowTime.add(Duration(minutes: roundedMinute));
}

/// The user's [DayViewDecoration.timeLabel] or the default text label.
Widget buildTimeLabelContent(BuildContext context, DavViewConfig config, DateTime time) {
  final decoration = config.decoration;
  return decoration.timeLabel?.call(context, time) ??
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          config.time12 ? time.hourDisplay12 : time.hourDisplay24,
          style: decoration.effectiveTimeTextStyle,
          maxLines: 1,
        ),
      );
}

/// The user's [DayViewDecoration.divider] or the default divider, indented
/// away from the time column.
Widget buildTimeRowDivider(BuildContext context, DavViewConfig config, DateTime time, {double? thickness}) {
  final decoration = config.decoration;
  if (decoration.divider != null) {
    return decoration.divider!(context, time) ?? const SizedBox.shrink();
  }
  final indent = decoration.effectiveTimeColumnWidth + 3;
  return Divider(
    color: decoration.dividerColor ?? Colors.amber,
    height: 0,
    thickness: thickness ?? (time.minute == 0 ? 1 : .5),
    indent: decoration.timeColumnPosition == TimeColumnPosition.left ? indent : 0,
    endIndent: decoration.timeColumnPosition == TimeColumnPosition.right ? indent : 0,
  );
}

/// The user's [DayViewDecoration.rowBackground], filling the row.
Widget? buildRowBackground(BuildContext context, DavViewConfig config, DateTime time, double width) {
  final builder = config.decoration.rowBackground;
  if (builder == null) return null;
  return Positioned.fill(
    child: builder(context, time, BoxConstraints.tightFor(width: width, height: config.rowHeight)) ?? const SizedBox.shrink(),
  );
}

/// One background row of a time grid: row background, divider, time label,
/// and tap handling. Used by the overflow and multi-column views.
class TimeGridRow extends StatelessWidget {
  const TimeGridRow({
    super.key,
    required this.time,
    required this.viewWidth,
    required this.config,
    required this.onTimeTap,
  });

  final DateTime time;
  final double viewWidth;
  final DavViewConfig config;
  final OnTimeTap? onTimeTap;

  @override
  Widget build(BuildContext context) {
    final decoration = config.decoration;
    final background = buildRowBackground(context, config, time, viewWidth);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: onTimeTap == null ? null : (details) => onTimeTap!(roundedTapTime(time, details.localPosition.dy, config)),
      child: SizedBox(
        height: config.rowHeight,
        width: viewWidth,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (background != null) background,
            buildTimeRowDivider(context, config, time),
            if (decoration.timeColumnPosition != TimeColumnPosition.none)
              Positioned(
                top: -20,
                left: decoration.timeColumnPosition == TimeColumnPosition.left ? 0 : null,
                right: decoration.timeColumnPosition == TimeColumnPosition.right ? 0 : null,
                child: SizedBox(
                  height: 40,
                  width: decoration.timeColumnWidth,
                  child: Center(child: buildTimeLabelContent(context, config, time)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

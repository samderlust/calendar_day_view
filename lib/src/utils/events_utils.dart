import '../../calendar_day_view.dart';
import '../extensions/date_time_extension.dart';
import '../extensions/day_event_layout_extension.dart';
import '../models/overflow_event.dart';

/// From List of DayEvent process them into multiple OverflowEventRow
///
/// where each row contains multiple DayEvent that happen overlap each other
/// in the time range of a row.
///
/// Events that do not overlap `[startOfDay, endOfDay]` are skipped; events
/// that start before [startOfDay] (e.g. crossing midnight) begin their row at
/// [startOfDay]. When
/// [cropBottomEvents] is true, row ends are clamped to [endOfDay].
List<OverflowEventsRow<T>> processOverflowEvents<T extends Object>(
  List<DayEvent<T>> sortedEvents, {
  required DateTime startOfDay,
  required DateTime endOfDay,
  bool cropBottomEvents = false,
  Duration defaultEventDuration = kDefaultEventDuration,
}) {
  final inRange = sortedEvents.where((e) => e.overlapsRange(startOfDay, endOfDay, defaultEventDuration)).toList();
  if (inRange.isEmpty) return [];

  DateTime resolveEnd(DayEvent<T> event) {
    final end = event.endOr(defaultEventDuration);
    return cropBottomEvents && end.isAfter(endOfDay) ? endOfDay : end;
  }

  final List<OverflowEventsRow<T>> rows = [];
  var currentRow = OverflowEventsRow<T>(
    events: [inRange.first],
    start: inRange.first.startFrom(startOfDay).cleanSec(),
    end: resolveEnd(inRange.first),
  );

  for (var i = 1; i < inRange.length; i++) {
    final event = inRange[i];
    final eventEnd = resolveEnd(event);

    if (event.start.isBefore(currentRow.end)) {
      currentRow = currentRow.copyWith(
        events: [...currentRow.events, event],
        end: eventEnd.isAfter(currentRow.end) ? eventEnd : currentRow.end,
      );
    } else {
      rows.add(currentRow);
      currentRow = OverflowEventsRow(
        events: [event],
        start: event.startFrom(startOfDay).cleanSec(),
        end: eventEnd,
      );
    }
  }

  rows.add(currentRow);
  return rows;
}

import '../../calendar_day_view.dart';
import '../extensions/date_time_extension.dart';
import '../models/overflow_event.dart';

/// Default duration in minutes for events without an end time
const _defaultDurationMinutes = 30;

/// From List of DayEvent process them into multiple OverflowEventRow
///
/// where each row contains multiple DayEvent that happen overlap each other
/// in the time range of a row.
///
/// Events whose start is outside `[startOfDay, endOfDay]` are skipped. When
/// [cropBottomEvents] is true, row ends are clamped to [endOfDay].
List<OverflowEventsRow<T>> processOverflowEvents<T extends Object>(
  List<DayEvent<T>> sortedEvents, {
  required DateTime startOfDay,
  required DateTime endOfDay,
  bool cropBottomEvents = false,
}) {
  final inRange = sortedEvents.where((e) => !e.start.isBefore(startOfDay) && !e.start.isAfter(endOfDay)).toList();
  if (inRange.isEmpty) return [];

  DateTime resolveEnd(DayEvent<T> event) {
    final end = event.end ?? event.start.add(const Duration(minutes: _defaultDurationMinutes));
    return cropBottomEvents && end.isAfter(endOfDay) ? endOfDay : end;
  }

  final List<OverflowEventsRow<T>> rows = [];
  var currentRow = OverflowEventsRow<T>(
    events: [inRange.first],
    start: inRange.first.start.cleanSec(),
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
        start: event.start.cleanSec(),
        end: eventEnd,
      );
    }
  }

  rows.add(currentRow);
  return rows;
}

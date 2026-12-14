import '../models/day_event.dart';

/// Layout helpers for events that start before the visible range, such as
/// an event that crosses midnight into [DayViewConfig.currentDate].
extension DayEventLayoutExtension on DayEvent {
  /// [DayEvent.start], or [from] when the event starts earlier.
  DateTime startFrom(DateTime from) => start.isBefore(from) ? from : start;

  /// Minutes the event lasts after [from]; the whole duration when it starts
  /// at or after [from].
  int visibleMinsFrom(DateTime from, Duration fallback) => endOr(fallback).difference(startFrom(from)).inMinutes;

  /// Whether any part of the event falls in `[from, to]`.
  bool overlapsRange(DateTime from, DateTime to, Duration fallback) => endOr(fallback).isAfter(from) && !start.isAfter(to);
}

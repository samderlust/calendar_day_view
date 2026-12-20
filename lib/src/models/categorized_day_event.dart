import 'package:calendar_day_view/calendar_day_view.dart';

/// A [DayEvent] that belongs to a specific [EventCategory].
///
/// Used by [CategoryDayView] and [CategoryOverflowDayView] to place events
/// into category columns. The [categoryId] must match an
/// [EventCategory.id] in the list of categories passed to the view.
///
/// Example:
/// ```dart
/// final event = CategorizedDayEvent<String>(
///   categoryId: 'room-1',
///   value: 'Design review',
///   start: DateTime(2024, 1, 1, 14, 0),
///   end: DateTime(2024, 1, 1, 15, 0),
/// );
/// ```
class CategorizedDayEvent<T extends Object> extends DayEvent<T> {
  /// The id of the [EventCategory] this event belongs to.
  final String categoryId;

  /// Creates a categorized day event.
  CategorizedDayEvent({
    required this.categoryId,
    required super.value,
    required super.start,
    super.end,
    super.name,
  });

  /// Returns a copy of this event with the given fields replaced.
  ///
  /// Unlike [DayEvent.copyWith], the result keeps its [categoryId] (or uses
  /// the new one when given).
  @override
  CategorizedDayEvent<T> copyWith({
    T? value,
    DateTime? start,
    DateTime? end,
    String? name,
    String? categoryId,
  }) {
    return CategorizedDayEvent<T>(
      categoryId: categoryId ?? this.categoryId,
      value: value ?? this.value,
      start: start ?? this.start,
      end: end ?? this.end,
      name: name ?? this.name,
    );
  }

  @override
  String toString() => 'CategorizedDayEvent(categoryId: $categoryId, value: $value, start: $start, end: $end, name: $name)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other.runtimeType == runtimeType &&
        other is CategorizedDayEvent<T> &&
        other.categoryId == categoryId &&
        other.value == value &&
        other.start == start &&
        other.end == end &&
        other.name == name;
  }

  @override
  int get hashCode => Object.hash(super.hashCode, categoryId);
}

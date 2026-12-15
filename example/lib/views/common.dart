import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:flutter/material.dart';

import '../demo/event_tile.dart';
import '../demo/models.dart';
import '../demo/settings.dart';
import '../demo/store.dart';

/// Shows "Moved Standup to Tue 10:30" with an Undo action.
void showMovedSnack(BuildContext context, DayEvent<Meeting> event, DateTime start, VoidCallback undo) {
  final local = MaterialLocalizations.of(context);
  final sameDay = DateUtils.isSameDay(event.start, start);
  final when = '${sameDay ? '' : '${local.formatShortMonthDay(start)} '}${local.formatTimeOfDay(TimeOfDay.fromDateTime(start))}';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('Moved “${event.value.title}” to $when'),
      action: SnackBarAction(label: 'Undo', onPressed: undo),
    ));
}

/// Applies a drag or resize from a view to the store, with an undo snack.
void applyMove(BuildContext context, DayEvent<Meeting> event, DateTime start, DateTime end) {
  final undo = StoreScope.of(context).move(event, start, end);
  showMovedSnack(context, event, start, undo);
}

/// Asks for a new event between [start] and [end] and adds it.
Future<void> createEvent(BuildContext context, DateTime start, DateTime end) async {
  final store = StoreScope.of(context);
  final meeting = await askNewEvent(context, start, end);
  if (meeting != null) store.add(DayEvent(value: meeting, start: start, end: end));
}

/// Event details with a delete action.
void openEvent(BuildContext context, DayEvent<Meeting> event) {
  final store = StoreScope.of(context);
  showEventDetails(context, event, onDelete: () => store.remove(event));
}

/// The demo's overlap strategies for the multi-column views.
OverlapStrategy<Meeting>? overlapStrategy(OverlapMode mode) => switch (mode) {
      OverlapMode.smart => null,
      OverlapMode.stack => _stack,
      OverlapMode.halfWidth => _twoLanes,
    };

DateTime _endOf(DayEvent<Meeting> e) => e.end ?? e.start.add(const Duration(minutes: 30));

List<DayEvent<Meeting>> _visible(List<DayEvent<Meeting>> events, DateTime? from, DateTime? to) => [
      for (final e in events)
        if ((from == null || _endOf(e).isAfter(from)) && (to == null || !e.start.isAfter(to))) e,
    ]..sort((a, b) => a.start.compareTo(b.start));

/// Every event full width, later ones on top.
List<ColumnEvent<Meeting>> _stack(List<DayEvent<Meeting>> events, {DateTime? startOfDay, DateTime? endOfDay}) =>
    [for (final e in _visible(events, startOfDay, endOfDay)) ColumnEvent(event: e, column: 0, totalColumns: 1)];

/// Overlapping events alternate between two half-width lanes.
List<ColumnEvent<Meeting>> _twoLanes(List<DayEvent<Meeting>> events, {DateTime? startOfDay, DateTime? endOfDay}) {
  final sorted = _visible(events, startOfDay, endOfDay);
  bool overlapsAny(DayEvent<Meeting> e) => sorted.any((o) => !identical(o, e) && o.start.isBefore(_endOf(e)) && _endOf(o).isAfter(e.start));
  var lane = 0;
  return [
    for (final e in sorted)
      if (overlapsAny(e)) ColumnEvent(event: e, column: lane++ % 2, totalColumns: 2) else ColumnEvent(event: e, column: 0, totalColumns: 1),
  ];
}

/// A bar in the all-day strip.
class AllDayBar extends StatelessWidget {
  const AllDayBar({super.key, required this.event, required this.constraints});

  final DayEvent<Meeting> event;
  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final kind = event.value.kind;
    return SizedBox(
      width: constraints.maxWidth,
      height: constraints.maxHeight,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: kind.color.withValues(alpha: brightness == Brightness.dark ? .45 : .85),
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => showEventDetails(context, event),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  Icon(kind.icon, size: 13, color: Colors.white),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      event.value.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A caption that tells the user which gestures a view supports.
class GestureHint extends StatelessWidget {
  const GestureHint({super.key, required this.text, this.icon = Icons.touch_app_outlined, this.trailing});

  final String text;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: .5)))),
      child: Row(
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

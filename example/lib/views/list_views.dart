import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:flutter/material.dart';

import '../demo/event_tile.dart';
import '../demo/models.dart';
import '../demo/settings.dart';
import '../demo/store.dart';
import 'common.dart';

/// `CalendarDayView.overflow`: events span the rows they cover, side by
/// side in a row; or as a horizontal list per row.
class OverflowView extends StatelessWidget {
  const OverflowView({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final s = SettingsScope.of(context);
    final events = StoreScope.of(context).eventsFor(date);
    final scheme = Theme.of(context).colorScheme;

    return CalendarDayView.overflow<Meeting>(
      config: OverFlowDayViewConfig(
        currentDate: date,
        startOfDay: s.startOfDay,
        endOfDay: s.endOfDay,
        timeGap: s.timeGap,
        time12: s.time12,
        heightPerMin: s.heightPerMin,
        showCurrentTimeLine: s.showCurrentTimeLine,
        scrollToCurrentTime: s.scrollToCurrentTime,
        cropBottomEvents: s.cropBottomEvents,
        defaultEventDuration: s.defaultEventDuration,
        renderRowAsListView: s.rowAsList,
        showMoreOnRowButton: s.showMoreButton,
        moreOnRowButton: Container(
          margin: const EdgeInsets.all(4),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(8)),
          child: Icon(Icons.more_horiz_rounded, size: 18, color: scheme.onSecondaryContainer),
        ),
        decoration: s.decoration(context, header: (context) => KindLegend(count: events.length)),
      ),
      events: events,
      onTimeTap: (time) => createEvent(context, time, time.add(const Duration(hours: 1))),
      itemBuilder: (context, constraints, index, event) => EventTile(
        event: event,
        // In list mode a row is a horizontal list, so tiles pick their own width.
        constraints: s.rowAsList ? constraints.copyWith(maxWidth: 150) : constraints,
        onTap: () => openEvent(context, event),
      ),
    );
  }
}

/// `CalendarDayView.category` and `categoryOverflow`: one column per room,
/// paged horizontally with a `CategoryDayViewController`.
class RoomsView extends StatefulWidget {
  const RoomsView({super.key, required this.date});

  final DateTime date;

  @override
  State<RoomsView> createState() => _RoomsViewState();
}

class _RoomsViewState extends State<RoomsView> {
  final _controller = CategoryDayViewController();
  bool _overflow = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _book(EventCategory room, DateTime time) async {
    final store = StoreScope.of(context);
    final meeting = await askNewEvent(context, time, time.add(const Duration(hours: 1)), subtitle: room.name);
    if (meeting != null) store.book(room, time, meeting);
  }

  @override
  Widget build(BuildContext context) {
    final s = SettingsScope.of(context);
    final store = StoreScope.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final categories = store.categories;
    final bookings = store.bookingsFor(widget.date);

    final config = CategoryDayViewConfig(
      currentDate: widget.date,
      startOfDay: s.startOfDay,
      endOfDay: s.endOfDay,
      timeGap: s.timeGap,
      time12: s.time12,
      heightPerMin: s.heightPerMin,
      showCurrentTimeLine: s.showCurrentTimeLine,
      scrollToCurrentTime: s.scrollToCurrentTime,
      defaultEventDuration: s.defaultEventDuration,
      spanEventsAcrossRows: s.spanRows,
      showAllEventsInCell: s.showAllInCell,
      allowHorizontalScroll: s.horizontalScroll,
      columnsPerPage: s.columnsPerPage,
      freezeCategoryTitleRow: s.freezeHeader,
      evenRowColor: s.zebra ? scheme.surfaceContainerLowest : null,
      oddRowColor: s.zebra ? scheme.surfaceContainerLow : null,
      verticalDivider: VerticalDivider(color: scheme.outlineVariant.withValues(alpha: .6), thickness: 1),
      horizontalDivider: Divider(color: scheme.outlineVariant.withValues(alpha: .4), thickness: 1),
      headerDecoration: BoxDecoration(color: scheme.surfaceContainer),
      categoryTitleTextStyle: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      logo: Icon(Icons.meeting_room_outlined, color: scheme.primary),
      decoration: s.decoration(context, gridNowLine: false),
    );

    Widget itemBuilder(BuildContext context, BoxConstraints constraints, EventCategory category, DateTime time, CategorizedDayEvent<Meeting> event) => EventTile(
          event: event,
          constraints: constraints,
          dense: s.showAllInCell && !s.spanRows,
          onTap: () => showEventDetails(context, event, category: category.name, onDelete: () => store.cancelBooking(event)),
        );

    Widget emptyTile(BoxConstraints constraints, EventCategory category, DateTime time) =>
        s.emptyTileHint ? Center(child: Icon(Icons.add_rounded, size: 16, color: scheme.outlineVariant)) : const SizedBox.shrink();

    final view = _overflow
        ? CalendarDayView.categoryOverflow<Meeting>(
            controller: _controller,
            config: config,
            categories: categories,
            events: bookings,
            itemBuilder: itemBuilder,
            emptyTileBuilder: emptyTile,
            onTimeTap: _book,
          )
        : CalendarDayView.category<Meeting>(
            controller: _controller,
            config: config,
            categories: categories,
            events: bookings,
            itemBuilder: itemBuilder,
            emptyTileBuilder: emptyTile,
            onTimeTap: _book,
          );

    return Column(
      children: [
        LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < 560;
          return Padding(
            padding: EdgeInsets.fromLTRB(compact ? 8 : 12, 8, 4, 8),
            child: Row(
              children: [
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(visualDensity: VisualDensity.compact),
                  segments: [
                    ButtonSegment(value: false, tooltip: 'Cells', label: compact ? null : const Text('Cells'), icon: const Icon(Icons.grid_on_rounded, size: 16)),
                    ButtonSegment(value: true, tooltip: 'Overflow', label: compact ? null : const Text('Overflow'), icon: const Icon(Icons.view_week_rounded, size: 16)),
                  ],
                  selected: {_overflow},
                  onSelectionChanged: (value) => setState(() => _overflow = value.single),
                ),
                const Spacer(),
                if (!compact) Text('${categories.length} rooms', style: theme.textTheme.labelMedium),
                IconButton(tooltip: 'Remove room', onPressed: categories.length > 1 ? store.removeRoom : null, icon: const Icon(Icons.remove_circle_outline_rounded)),
                IconButton(tooltip: 'Add room', onPressed: store.addRoom, icon: const Icon(Icons.add_circle_outline_rounded)),
                if (s.horizontalScroll) ...[
                  IconButton(tooltip: 'Previous rooms', onPressed: _controller.goToPreviousTab, icon: const Icon(Icons.chevron_left_rounded)),
                  IconButton(tooltip: 'Next rooms', onPressed: _controller.goToNextTab, icon: const Icon(Icons.chevron_right_rounded)),
                ],
              ],
            ),
          );
        }),
        Expanded(child: KeyedSubtree(key: ValueKey(_overflow), child: view)),
      ],
    );
  }
}

/// `CalendarDayView.inRow`: events in the same time slot share a row.
class InRowView extends StatelessWidget {
  const InRowView({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final s = SettingsScope.of(context);
    final events = StoreScope.of(context).eventsFor(date);
    final config = InRowDayViewConfig(
      currentDate: date,
      startOfDay: s.startOfDay,
      endOfDay: s.endOfDay,
      timeGap: s.timeGap,
      time12: s.time12,
      heightPerMin: s.heightPerMin,
      showCurrentTimeLine: s.showCurrentTimeLine,
      scrollToCurrentTime: s.scrollToCurrentTime,
      showWithEventOnly: s.showWithEventOnly,
      decoration: s.decoration(context, header: (context) => KindLegend(count: events.length)),
    );
    void onTimeTap(DateTime time) => createEvent(context, time, time.add(const Duration(hours: 1)));

    if (s.rowBuilderMode) {
      return CalendarDayView.inRow<Meeting>(
        config: config,
        events: events,
        onTimeTap: onTimeTap,
        timeRowBuilder: (context, constraints, rowEvents) => _RowSummary(events: rowEvents, constraints: constraints),
      );
    }
    return CalendarDayView.inRow<Meeting>(
      config: config,
      events: events,
      onTimeTap: onTimeTap,
      itemBuilder: (context, constraints, index, event) => EventTile(
        event: event,
        constraints: constraints.copyWith(maxWidth: constraints.maxWidth.isFinite ? constraints.maxWidth : 160),
        dense: true,
        onTap: () => openEvent(context, event),
      ),
    );
  }
}

/// A whole row drawn by `timeRowBuilder`: one summary chip per row.
class _RowSummary extends StatelessWidget {
  const _RowSummary({required this.events, required this.constraints});

  final List<DayEvent<Meeting>> events;
  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(10)),
        child: Row(
          children: [
            for (final e in events.take(4))
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: CircleAvatar(radius: 11, backgroundColor: e.value.kind.fill(brightness), child: Icon(e.value.kind.icon, size: 13, color: e.value.kind.ink(brightness))),
              ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                events.map((e) => e.value.title).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Text('${events.length}', style: theme.textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}

/// `CalendarDayView.eventOnly`: a chronological agenda.
class AgendaView extends StatelessWidget {
  const AgendaView({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final s = SettingsScope.of(context);
    final events = StoreScope.of(context).eventsFor(date)..sort((a, b) => a.start.compareTo(b.start));
    final theme = Theme.of(context);
    final brightness = theme.brightness;

    return CalendarDayView.eventOnly<Meeting>(
      config: EventDayViewConfig(
        currentDate: date,
        startOfDay: s.startOfDay,
        endOfDay: s.endOfDay,
        timeGap: s.timeGap,
        time12: s.time12,
        showCurrentTimeLine: s.showCurrentTimeLine,
        scrollToCurrentTime: s.scrollToCurrentTime,
        showHourly: s.showHourly,
        rowPadding: const EdgeInsets.symmetric(vertical: 4),
        decoration: s.decoration(context, header: (context) => KindLegend(count: events.length, label: 'on the agenda')),
      ),
      events: events,
      itemSeparatorBuilder: (context, index) => const SizedBox(height: 2),
      itemBuilder: (context, index, event) {
        final kind = event.value.kind;
        return Card.outlined(
          margin: const EdgeInsetsDirectional.only(end: 12, top: 2, bottom: 2),
          child: ListTile(
            onTap: () => openEvent(context, event),
            leading: CircleAvatar(backgroundColor: kind.fill(brightness), child: Icon(kind.icon, color: kind.ink(brightness), size: 20)),
            title: Text(event.value.title, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text([formatRange(event), if (event.value.location != null) event.value.location!].join(' · ')),
            trailing: Text(kind.label, style: theme.textTheme.labelSmall?.copyWith(color: kind.color, fontWeight: FontWeight.w700)),
          ),
        );
      },
    );
  }
}

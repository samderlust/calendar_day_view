import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:flutter/material.dart';

import '../demo/event_tile.dart';
import '../demo/models.dart';
import '../demo/settings.dart';
import '../demo/store.dart';
import 'common.dart';

/// Config shared by the week and day views.
MultiColumnDayViewConfig<Meeting> _multiConfig(BuildContext context, DemoSettings s, DateTime date, {ScrollController? controller, DayViewSectionBuilder? header, bool columnNowLine = false}) =>
    MultiColumnDayViewConfig<Meeting>(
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
      overlapStrategy: overlapStrategy(s.overlap),
      dragSnapMinutes: s.dragSnap,
      allDayRowHeight: 26,
      controller: controller,
      decoration: s.decoration(context, header: header, columnNowLine: columnNowLine),
    );

Widget _tile(BuildContext context, BoxConstraints constraints, DayEvent<Meeting> event, int column, int total) => EventTile(
      event: event,
      constraints: constraints,
      dense: constraints.maxWidth < 70,
      badge: total > 1 ? '${column + 1}/$total' : null,
      onTap: () => openEvent(context, event),
    );

/// Days the week view shows: at most 3 on phones.
int weekDaysFor(BuildContext context, DemoSettings s) => MediaQuery.sizeOf(context).width < 600 && s.weekDays > 3 ? 3 : s.weekDays;

/// First day shown by the week view: Monday for 5 and 7 days, the selected
/// day otherwise.
DateTime weekStart(DateTime date, int days) => days >= 5 ? DateUtils.addDaysToDate(DateUtils.dateOnly(date), 1 - date.weekday) : DateUtils.dateOnly(date);

/// `CalendarDayView.multiDay`: several days side by side, an all-day strip,
/// drag to move (across days), resize, and draw to create.
class WeekView extends StatelessWidget {
  const WeekView({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final s = SettingsScope.of(context);
    final store = StoreScope.of(context);
    final days = weekDaysFor(context, s);
    final start = weekStart(date, days);
    final events = store.eventsFor(start, days: days);

    // A new key per page of days, so each page scrolls to now and lays out fresh.
    return KeyedSubtree(
        key: ValueKey((start, days)),
        child: CalendarDayView.multiDay<Meeting>(
          numberOfDays: days,
          config: _multiConfig(
            context,
            s,
            start,
            // The view places a custom line in today's column, so skip the time-column pill.
            columnNowLine: true,
            header: (context) => const GestureHint(text: 'Long-press an event to move it, even to another day · drag its bottom edge to resize · long-press empty space to draw a new one'),
          ),
          events: events,
          allDayEvents: s.showAllDay ? store.allDayFor(start, days: days) : null,
          allDayItemBuilder: (context, constraints, event) => AllDayBar(event: event, constraints: constraints),
          itemBuilder: _tile,
          onEventChanged: (event, start, end) => applyMove(context, event, start, end),
          onRangeSelected: (start, end) => createEvent(context, start, end),
          onTimeTap: (time) => createEvent(context, time, time.add(const Duration(hours: 1))),
          dayHeaderBuilder: (context, day, isToday) => _DayHeader(date: day, isToday: isToday),
        ));
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.date, required this.isToday});

  final DateTime date;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final weekday = MaterialLocalizations.of(context).narrowWeekdays[date.weekday % 7];
    final weekend = date.weekday >= DateTime.saturday;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: isToday ? scheme.primaryContainer : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            weekday,
            style: theme.textTheme.labelSmall?.copyWith(
              color: isToday ? scheme.onPrimaryContainer : (weekend ? scheme.tertiary : scheme.onSurfaceVariant),
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '${date.day}',
            style: theme.textTheme.titleMedium?.copyWith(
              color: isToday ? scheme.onPrimaryContainer : scheme.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// `CalendarDayView.multiColumn` inside a `DayPageView`: swipe between days,
/// jump to a time with `ScrollController.animateToTime`, drag and draw.
class DayView extends StatefulWidget {
  const DayView({super.key, required this.date, required this.onDateChanged});

  final DateTime date;
  final ValueChanged<DateTime> onDateChanged;

  @override
  State<DayView> createState() => _DayViewState();
}

class _DayViewState extends State<DayView> {
  late final DayPageController _pages = DayPageController(initialDate: widget.date);

  @override
  void didUpdateWidget(covariant DayView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!DateUtils.isSameDay(widget.date, _pages.date)) _pages.animateToDate(widget.date);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DayPageView(
      controller: _pages,
      onDateChanged: widget.onDateChanged,
      dayBuilder: (context, date) => _DayPage(key: ValueKey(date), date: date),
    );
  }
}

class _DayPage extends StatefulWidget {
  const _DayPage({super.key, required this.date});

  final DateTime date;

  @override
  State<_DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<_DayPage> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = SettingsScope.of(context);
    final store = StoreScope.of(context);
    final events = store.eventsFor(widget.date);
    late final MultiColumnDayViewConfig<Meeting> config;
    config = _multiConfig(
      context,
      s,
      widget.date,
      controller: _scroll,
      header: (context) => Column(
        children: [
          KindLegend(count: events.length),
          _JumpBar(onJump: (time) => _scroll.animateToTime(config, time, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic)),
        ],
      ),
    );

    return CalendarDayView.multiColumn<Meeting>(
      config: config,
      events: events,
      allDayEvents: s.showAllDay ? store.allDayFor(widget.date) : null,
      allDayItemBuilder: (context, constraints, event) => AllDayBar(event: event, constraints: constraints),
      itemBuilder: _tile,
      onEventChanged: (event, start, end) => applyMove(context, event, start, end),
      onRangeSelected: (start, end) => createEvent(context, start, end),
      onTimeTap: (time) => createEvent(context, time, time.add(const Duration(hours: 1))),
    );
  }
}

class _JumpBar extends StatelessWidget {
  const _JumpBar({required this.onJump});

  final ValueChanged<TimeOfDay> onJump;

  @override
  Widget build(BuildContext context) {
    const stops = [('Morning', TimeOfDay(hour: 8, minute: 0)), ('Lunch', TimeOfDay(hour: 12, minute: 0)), ('Afternoon', TimeOfDay(hour: 15, minute: 0)), ('Evening', TimeOfDay(hour: 19, minute: 0))];
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        children: [
          for (final (label, time) in stops)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: ActionChip(
                visualDensity: VisualDensity.compact,
                avatar: const Icon(Icons.schedule_rounded, size: 16),
                label: Text(label),
                onPressed: () => onJump(time),
              ),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4),
            child: Center(child: Text('Swipe sideways to change day', style: Theme.of(context).textTheme.labelSmall)),
          ),
        ],
      ),
    );
  }
}

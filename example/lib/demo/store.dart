import 'dart:math';

import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:flutter/material.dart';

import 'models.dart';
import 'sample_data.dart';

/// All events of the demo, for every day, plus room bookings. Views read
/// from it and write drag, resize and create results back.
class DemoStore extends ChangeNotifier {
  DemoStore() {
    final today = DateUtils.dateOnly(DateTime.now());
    final random = Random(7);
    for (var offset = -14; offset <= 28; offset++) {
      final date = DateUtils.addDaysToDate(today, offset);
      _events.addAll(offset == 0 ? curatedDay(date) : randomDay(date, random).where((_) => random.nextInt(3) > 0));
    }
    _allDay.addAll([
      DayEvent(value: const Meeting('Team offsite', MeetingKind.travel, location: 'Lisbon'), start: today, end: DateUtils.addDaysToDate(today, 3)),
      DayEvent(value: const Meeting('Sam’s birthday', MeetingKind.personal), start: today),
      DayEvent(value: const Meeting('Design week', MeetingKind.focus), start: DateUtils.addDaysToDate(today, -2), end: DateUtils.addDaysToDate(today, 2)),
      DayEvent(value: const Meeting('Public holiday', MeetingKind.social), start: DateUtils.addDaysToDate(today, 4)),
      DayEvent(value: const Meeting('Quarter planning', MeetingKind.meeting), start: DateUtils.addDaysToDate(today, 6), end: DateUtils.addDaysToDate(today, 8)),
    ]);
  }

  final List<DayEvent<Meeting>> _events = [];
  final List<DayEvent<Meeting>> _allDay = [];
  final Map<DateTime, List<CategorizedDayEvent<Meeting>>> _bookings = {};
  List<EventCategory> _rooms = List.of(rooms);
  final _random = Random();

  List<EventCategory> get categories => List.unmodifiable(_rooms);

  /// Room bookings on [date]: the curated set for today, random elsewhere.
  List<CategorizedDayEvent<Meeting>> bookingsFor(DateTime date) => List.unmodifiable(_bookingsOn(date));

  List<CategorizedDayEvent<Meeting>> _bookingsOn(DateTime date) {
    final day = DateUtils.dateOnly(date);
    return _bookings.putIfAbsent(day, () => DateUtils.isSameDay(day, DateTime.now()) ? curatedBookings(day) : randomBookings(day, _rooms, Random(day.day)));
  }

  /// Timed events that overlap [days] days starting at [date].
  List<DayEvent<Meeting>> eventsFor(DateTime date, {int days = 1}) {
    final from = DateUtils.dateOnly(date);
    final to = DateUtils.addDaysToDate(from, days);
    return [
      for (final e in _events)
        if (e.start.isBefore(to) && (e.end ?? e.start.add(const Duration(minutes: 30))).isAfter(from)) e,
    ];
  }

  /// All-day events that overlap [days] days starting at [date].
  List<DayEvent<Meeting>> allDayFor(DateTime date, {int days = 1}) {
    final from = DateUtils.dateOnly(date);
    final to = DateUtils.addDaysToDate(from, days);
    return [
      for (final e in _allDay)
        if (e.start.isBefore(to) && (e.end ?? DateUtils.addDaysToDate(e.start, 1)).isAfter(from)) e,
    ];
  }

  void add(DayEvent<Meeting> event) {
    _events.add(event);
    notifyListeners();
  }

  void remove(DayEvent<Meeting> event) {
    _events.remove(event);
    notifyListeners();
  }

  /// Applies a drag or resize; returns an undo callback.
  VoidCallback move(DayEvent<Meeting> event, DateTime start, DateTime end) {
    final index = _events.indexOf(event);
    if (index == -1) return () {};
    final moved = event.copyWith(start: start, end: end);
    _events[index] = moved;
    notifyListeners();
    return () {
      final i = _events.indexOf(moved);
      if (i != -1) _events[i] = event;
      notifyListeners();
    };
  }

  void shuffleDay(DateTime date) {
    final day = DateUtils.dateOnly(date);
    _events.removeWhere((e) => DateUtils.isSameDay(e.start, day));
    _events.addAll(randomDay(day, _random));
    notifyListeners();
  }

  void shuffleBookings(DateTime date) {
    _bookingsOn(date)
      ..clear()
      ..addAll(randomBookings(DateUtils.dateOnly(date), _rooms, _random));
    notifyListeners();
  }

  void resetBookings(DateTime date) {
    _rooms = List.of(rooms);
    _bookings.clear();
    _bookingsOn(date);
    notifyListeners();
  }

  void addRoom() {
    final name = extraRoomNames.firstWhere((n) => !_rooms.any((r) => r.name == n), orElse: () => 'Room ${_rooms.length + 1}');
    _rooms = [..._rooms, EventCategory(id: name.toLowerCase(), name: name)];
    notifyListeners();
  }

  void removeRoom() {
    if (_rooms.length <= 1) return;
    final removed = _rooms.last;
    _rooms = _rooms.sublist(0, _rooms.length - 1);
    for (final list in _bookings.values) {
      list.removeWhere((b) => b.categoryId == removed.id);
    }
    notifyListeners();
  }

  void book(EventCategory room, DateTime start, Meeting meeting, {Duration length = const Duration(hours: 1)}) {
    _bookingsOn(start).add(CategorizedDayEvent(categoryId: room.id, value: Meeting(meeting.title, meeting.kind, location: room.name), start: start, end: start.add(length)));
    notifyListeners();
  }

  void cancelBooking(CategorizedDayEvent<Meeting> booking) {
    for (final list in _bookings.values) {
      list.remove(booking);
    }
    notifyListeners();
  }
}

class StoreScope extends InheritedNotifier<DemoStore> {
  const StoreScope({super.key, required DemoStore store, required super.child}) : super(notifier: store);

  static DemoStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

/// Asks for a title and kind for a new event from [start] to [end].
Future<Meeting?> askNewEvent(BuildContext context, DateTime start, DateTime end, {String? subtitle}) {
  return showModalBottomSheet<Meeting>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _NewEventSheet(start: start, end: end, subtitle: subtitle),
  );
}

class _NewEventSheet extends StatefulWidget {
  const _NewEventSheet({required this.start, required this.end, this.subtitle});

  final DateTime start;
  final DateTime end;
  final String? subtitle;

  @override
  State<_NewEventSheet> createState() => _NewEventSheetState();
}

class _NewEventSheetState extends State<_NewEventSheet> {
  final _title = TextEditingController();
  MeetingKind _kind = MeetingKind.meeting;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, Meeting(_title.text.trim().isEmpty ? 'New ${_kind.label.toLowerCase()}' : _title.text.trim(), _kind));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final local = MaterialLocalizations.of(context);
    String time(DateTime t) => local.formatTimeOfDay(TimeOfDay.fromDateTime(t));
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('New event', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            '${local.formatMediumDate(widget.start)} · ${time(widget.start)} – ${time(widget.end)}${widget.subtitle == null ? '' : ' · ${widget.subtitle}'}',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final kind in MeetingKind.values)
                ChoiceChip(
                  avatar: Icon(kind.icon, size: 16, color: kind.color),
                  label: Text(kind.label),
                  selected: _kind == kind,
                  onSelected: (_) => setState(() => _kind = kind),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              const SizedBox(width: 8),
              FilledButton(onPressed: _save, child: const Text('Add')),
            ],
          ),
        ],
      ),
    );
  }
}

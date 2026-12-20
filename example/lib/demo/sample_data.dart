import 'dart:math';

import 'package:calendar_day_view/calendar_day_view.dart';

import 'models.dart';

DateTime _at(DateTime day, int hour, [int minute = 0]) => DateTime(day.year, day.month, day.day, hour, minute);

DayEvent<Meeting> _event(DateTime day, String title, MeetingKind kind, (int, int) start, (int, int)? end, {String? location}) => DayEvent(
      value: Meeting(title, kind, location: location),
      start: _at(day, start.$1, start.$2),
      end: end == null ? null : _at(day, end.$1, end.$2),
    );

/// A realistic day that touches every layout case the package handles:
/// overlaps, back-to-back events, open-ended events (no `end`, drawn with
/// `defaultEventDuration`) and an overnight flight that started yesterday
/// (clipped to the top of the grid).
List<DayEvent<Meeting>> curatedDay(DateTime day) => [
      DayEvent(
        value: const Meeting('Red-eye flight SFO → JFK', MeetingKind.travel, location: 'UA 1781'),
        start: _at(day.subtract(const Duration(days: 1)), 22, 30),
        end: _at(day, 7, 45),
      ),
      _event(day, 'Team standup', MeetingKind.meeting, (8, 30), (8, 45), location: 'Zoom'),
      _event(day, 'Deep work · API design', MeetingKind.focus, (9, 0), (11, 0)),
      _event(day, '1:1 with Priya', MeetingKind.meeting, (9, 30), (10, 15), location: 'Atlas'),
      _event(day, 'Quick sync (open-ended)', MeetingKind.meeting, (10, 0), null),
      _event(day, 'Design review', MeetingKind.meeting, (11, 0), (12, 0), location: 'Borealis'),
      _event(day, 'Product demo', MeetingKind.social, (11, 30), (12, 15), location: 'Town hall'),
      _event(day, 'Lunch with the team', MeetingKind.social, (12, 15), (13, 15), location: 'Noodle Bar'),
      _event(day, 'Sprint planning', MeetingKind.meeting, (13, 30), (15, 0), location: 'Cove'),
      _event(day, 'Dentist', MeetingKind.personal, (14, 0), (14, 30)),
      _event(day, 'Code review block', MeetingKind.focus, (14, 15), (15, 45)),
      _event(day, 'Coffee chat', MeetingKind.social, (15, 0), (15, 30)),
      _event(day, 'Accessibility workshop', MeetingKind.meeting, (16, 0), (17, 30), location: 'Ember'),
      _event(day, 'Call mom (open-ended)', MeetingKind.personal, (16, 30), null),
      _event(day, 'Gym · legs', MeetingKind.personal, (17, 45), (19, 0)),
      _event(day, "Dinner — Lina's birthday", MeetingKind.social, (19, 30), (21, 0), location: 'Osteria'),
    ];

const _titles = {
  MeetingKind.focus: ['Deep work', 'Write RFC', 'Bug bash', 'Prototype', 'Inbox zero'],
  MeetingKind.meeting: ['Standup', 'Roadmap sync', 'Hiring panel', 'Retro', 'Customer call', 'Design crit'],
  MeetingKind.social: ['Coffee', 'Team lunch', 'Game night', 'Book club'],
  MeetingKind.travel: ['Train to office', 'Airport run', 'Commute'],
  MeetingKind.personal: ['Yoga', 'Groceries', 'Pick up kids', 'Doctor'],
};

/// A random but plausible day, for the shuffle button.
List<DayEvent<Meeting>> randomDay(DateTime day, Random random) {
  final count = 10 + random.nextInt(10);
  return List.generate(count, (_) {
    final kind = MeetingKind.values[random.nextInt(MeetingKind.values.length)];
    final titles = _titles[kind]!;
    final start = _at(day, 7 + random.nextInt(13), [0, 15, 30, 45][random.nextInt(4)]);
    final openEnded = random.nextInt(8) == 0;
    return DayEvent(
      value: Meeting(titles[random.nextInt(titles.length)], kind),
      start: start,
      end: openEnded ? null : start.add(Duration(minutes: [30, 45, 60, 90, 120][random.nextInt(5)])),
    );
  });
}

/// Meeting rooms used as columns by the category views.
const rooms = [
  EventCategory(id: 'atlas', name: 'Atlas'),
  EventCategory(id: 'borealis', name: 'Borealis'),
  EventCategory(id: 'cove', name: 'Cove'),
  EventCategory(id: 'dune', name: 'Dune'),
  EventCategory(id: 'ember', name: 'Ember'),
];

const extraRoomNames = ['Fjord', 'Grove', 'Harbor', 'Isle', 'Juniper', 'Kestrel'];

CategorizedDayEvent<Meeting> _booking(DateTime day, String room, String title, MeetingKind kind, (int, int) start, (int, int)? end) => CategorizedDayEvent(
      categoryId: room,
      value: Meeting(title, kind, location: room),
      start: _at(day, start.$1, start.$2),
      end: end == null ? null : _at(day, end.$1, end.$2),
    );

/// Room bookings: long sessions that span several rows, two bookings sharing
/// one slot (try "Show all events in cell"), and an overnight hackathon that
/// started yesterday.
List<CategorizedDayEvent<Meeting>> curatedBookings(DateTime day) => [
      CategorizedDayEvent(
        categoryId: 'dune',
        value: const Meeting('Overnight hackathon', MeetingKind.focus, location: 'dune'),
        start: _at(day.subtract(const Duration(days: 1)), 20),
        end: _at(day, 9, 30),
      ),
      _booking(day, 'atlas', 'Leadership offsite', MeetingKind.meeting, (8, 0), (11, 0)),
      _booking(day, 'atlas', 'Interview · backend', MeetingKind.meeting, (13, 0), (14, 0)),
      _booking(day, 'atlas', 'Board prep', MeetingKind.focus, (15, 0), (17, 0)),
      _booking(day, 'borealis', 'Design review', MeetingKind.meeting, (9, 0), (10, 0)),
      _booking(day, 'borealis', 'Brand workshop', MeetingKind.social, (10, 0), (12, 30)),
      _booking(day, 'borealis', 'Usability test', MeetingKind.focus, (14, 0), (15, 30)),
      _booking(day, 'cove', 'Sprint planning', MeetingKind.meeting, (9, 0), (10, 30)),
      _booking(day, 'cove', 'Pairing', MeetingKind.focus, (9, 15), (10, 0)),
      _booking(day, 'cove', 'Lunch & learn', MeetingKind.social, (12, 0), (13, 0)),
      _booking(day, 'cove', 'Vendor call', MeetingKind.meeting, (16, 0), null),
      _booking(day, 'dune', 'Quarterly review', MeetingKind.meeting, (11, 0), (13, 0)),
      _booking(day, 'dune', 'Yoga break', MeetingKind.personal, (17, 0), (18, 0)),
      _booking(day, 'ember', 'Accessibility workshop', MeetingKind.meeting, (10, 0), (13, 0)),
      _booking(day, 'ember', 'All hands', MeetingKind.social, (15, 0), (16, 0)),
      _booking(day, 'ember', 'Office hours', MeetingKind.meeting, (15, 15), (16, 0)),
    ];

/// Random bookings across [categories], for the shuffle button.
List<CategorizedDayEvent<Meeting>> randomBookings(DateTime day, List<EventCategory> categories, Random random) {
  final count = categories.length * 3;
  return List.generate(count, (_) {
    final room = categories[random.nextInt(categories.length)];
    final kind = MeetingKind.values[random.nextInt(MeetingKind.values.length)];
    final titles = _titles[kind]!;
    final start = _at(day, 8 + random.nextInt(10), [0, 30][random.nextInt(2)]);
    return CategorizedDayEvent(
      categoryId: room.id,
      value: Meeting(titles[random.nextInt(titles.length)], kind, location: room.name),
      start: start,
      end: start.add(Duration(minutes: [60, 90, 120, 180][random.nextInt(4)])),
    );
  });
}

import 'package:flutter/material.dart';

/// What kind of entry an event is. Drives its color and icon.
enum MeetingKind {
  focus('Focus', Icons.bolt_rounded, Color(0xFF5B7BD5)),
  meeting('Meeting', Icons.groups_rounded, Color(0xFF2E9A8B)),
  social('Social', Icons.local_cafe_rounded, Color(0xFFDD8148)),
  travel('Travel', Icons.flight_takeoff_rounded, Color(0xFF8C6BC6)),
  personal('Personal', Icons.favorite_rounded, Color(0xFFCF9F27));

  const MeetingKind(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  /// Tile fill: a soft tint of [color] that works on light and dark surfaces.
  Color fill(Brightness brightness) => color.withValues(alpha: brightness == Brightness.dark ? .24 : .14);

  /// Text/icon color on top of [fill].
  Color ink(Brightness brightness) => brightness == Brightness.dark ? Color.lerp(color, Colors.white, .55)! : Color.lerp(color, Colors.black, .45)!;
}

/// The payload of every demo event: `DayEvent<Meeting>`.
///
/// The package is generic over the event value, so any domain model works.
@immutable
class Meeting {
  const Meeting(this.title, this.kind, {this.location});

  final String title;
  final MeetingKind kind;
  final String? location;

  @override
  bool operator ==(Object other) => other is Meeting && other.title == title && other.kind == kind && other.location == location;

  @override
  int get hashCode => Object.hash(title, kind, location);
}

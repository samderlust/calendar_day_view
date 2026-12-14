/// Returns the start time of every row between [start] and [end], spaced
/// [timeGap] minutes apart.
///
/// A row is included when it starts before [end], so a partial last row is
/// kept: `07:00 → 18:59` with a 60 minute gap yields `07:00 … 18:00`.
List<DateTime> getTimeList(DateTime start, DateTime end, int timeGap) {
  assert(timeGap > 0, 'timeGap must be greater than 0');
  final List<DateTime> list = [];
  var tempTime = start;
  while (tempTime.isBefore(end)) {
    list.add(tempTime);
    tempTime = tempTime.add(Duration(minutes: timeGap));
  }
  return list;
}

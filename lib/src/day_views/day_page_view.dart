import 'package:flutter/material.dart';

import '../extensions/date_time_extension.dart';
import 'day_view_config.dart';

/// Whole days from [from] to [to], ignoring time of day and DST shifts.
int _daysBetween(DateTime from, DateTime to) => DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// Controls a [DayPageView]: which date it shows, and moving between dates.
///
/// ```dart
/// final pages = DayPageController(initialDate: DateTime.now());
/// ...
/// pages.nextDay();
/// pages.animateToDate(DateTime(2026, 12, 25));
/// ```
///
/// Listen to it (it is a [ChangeNotifier]) to update a title or a date
/// picker when the user swipes to another day.
class DayPageController extends ChangeNotifier {
  /// Creates a controller that starts on [initialDate] (time of day is
  /// ignored).
  DayPageController({required DateTime initialDate})
      : _anchor = DateUtils.dateOnly(initialDate),
        _date = DateUtils.dateOnly(initialDate);

  static const int _anchorPage = 100000;

  final DateTime _anchor;
  DateTime _date;
  PageController? _pageController;

  /// The date currently shown, at midnight.
  DateTime get date => _date;

  PageController _attach() => _pageController ??= PageController(initialPage: _pageFor(_date));

  int _pageFor(DateTime date) => _anchorPage + _daysBetween(_anchor, date);

  DateTime _dateFor(int page) => DateUtils.addDaysToDate(_anchor, page - _anchorPage);

  void _onPage(int page) {
    final date = _dateFor(page);
    if (date == _date) return;
    _date = date;
    notifyListeners();
  }

  /// Shows [date] immediately.
  void jumpToDate(DateTime date) {
    final ctrl = _pageController;
    if (ctrl != null && ctrl.hasClients) {
      ctrl.jumpToPage(_pageFor(date));
    } else {
      _setDetached(date);
    }
  }

  /// Animates to [date]. Far jumps skip ahead and animate the last page only.
  Future<void> animateToDate(DateTime date, {Duration duration = const Duration(milliseconds: 300), Curve curve = Curves.easeOutCubic}) async {
    final ctrl = _pageController;
    if (ctrl == null || !ctrl.hasClients) return _setDetached(date);
    final target = _pageFor(date);
    final current = ctrl.page?.round() ?? target;
    if ((target - current).abs() > 3) ctrl.jumpToPage(target - (target > current ? 1 : -1));
    await ctrl.animateToPage(target, duration: duration, curve: curve);
  }

  /// Animates to the next day.
  Future<void> nextDay() => animateToDate(DateUtils.addDaysToDate(_date, 1));

  /// Animates to the previous day.
  Future<void> previousDay() => animateToDate(DateUtils.addDaysToDate(_date, -1));

  /// Animates to today.
  Future<void> today() => animateToDate(DateTime.now());

  // No pager attached yet: the next attach starts at the new date.
  void _setDetached(DateTime date) {
    final day = DateUtils.dateOnly(date);
    _pageController?.dispose();
    _pageController = null;
    if (day == _date) return;
    _date = day;
    notifyListeners();
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }
}

/// Builds the view for one date of a [DayPageView].
typedef DayPageBuilder = Widget Function(BuildContext context, DateTime date);

/// Swipe between days. Each page is built by [dayBuilder] for its date,
/// usually a `CalendarDayView` whose config uses that date as `currentDate`.
///
/// ```dart
/// DayPageView(
///   controller: pages,
///   dayBuilder: (context, date) => CalendarDayView.multiColumn(
///     config: MultiColumnDayViewConfig(currentDate: date),
///     events: eventsOn(date),
///     itemBuilder: ...,
///   ),
/// )
/// ```
class DayPageView extends StatefulWidget {
  /// Creates a day pager.
  const DayPageView({super.key, required this.controller, required this.dayBuilder, this.onDateChanged, this.physics});

  /// Holds the shown date; use it to move between dates.
  final DayPageController controller;

  /// Builds the page for one date.
  final DayPageBuilder dayBuilder;

  /// Called when the user swipes to another date.
  final ValueChanged<DateTime>? onDateChanged;

  /// Scroll physics of the pager.
  final ScrollPhysics? physics;

  @override
  State<DayPageView> createState() => _DayPageViewState();
}

class _DayPageViewState extends State<DayPageView> {
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return PageView.builder(
      controller: controller._attach(),
      physics: widget.physics,
      onPageChanged: (page) {
        controller._onPage(page);
        widget.onDateChanged?.call(controller.date);
      },
      itemBuilder: (context, page) => widget.dayBuilder(context, controller._dateFor(page)),
    );
  }
}

/// Scrolls a day view's [ScrollController] (the one passed as
/// [DayViewConfig.controller]) to a time of day.
extension DayViewScrollControllerExtension on ScrollController {
  /// Offset that puts [time] [leading] pixels below the top of the view.
  /// [topPadding] is the view's padding above the first row: 10 for the
  /// overflow and multi-column views, 0 for the others.
  double offsetForTime(DayViewConfig config, TimeOfDay time, {double leading = 50, double topPadding = 10}) {
    final target = config.currentDate.copyTimeAndMinClean(time);
    final raw = topPadding + target.minuteFrom(config.timeStart) * config.heightPerMin - leading;
    return hasClients ? raw.clamp(position.minScrollExtent, position.maxScrollExtent) : raw;
  }

  /// Animates so [time] shows near the top of the view.
  Future<void> animateToTime(
    DayViewConfig config,
    TimeOfDay time, {
    double leading = 50,
    double topPadding = 10,
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeOut,
  }) async {
    if (!hasClients) return;
    await animateTo(offsetForTime(config, time, leading: leading, topPadding: topPadding), duration: duration, curve: curve);
  }

  /// Jumps so [time] shows near the top of the view.
  void jumpToTime(DayViewConfig config, TimeOfDay time, {double leading = 50, double topPadding = 10}) {
    if (!hasClients) return;
    jumpTo(offsetForTime(config, time, leading: leading, topPadding: topPadding));
  }
}

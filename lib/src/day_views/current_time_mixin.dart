import 'dart:async';

import 'package:flutter/widgets.dart';

import '../extensions/date_time_extension.dart';
import 'day_view_config.dart';

/// Shared current-time handling for the time-grid views.
///
/// Keeps [currentTime] fresh (ticking on each minute boundary while
/// [DayViewConfig.showCurrentTimeLine] is on), and implements
/// [DayViewConfig.scrollToCurrentTime]. Call [initCurrentTime] from
/// `initState`, [updateCurrentTime] from `didUpdateWidget` and
/// [disposeCurrentTime] from `dispose`.
mixin CurrentTimeMixin<W extends StatefulWidget> on State<W> {
  /// Config of the hosting view.
  DayViewConfig get dayViewConfig;

  /// Scroll controller supplied by the user for this view, if any.
  ScrollController? get userScrollController => dayViewConfig.controller;

  /// Extra scroll offset added before the first time row (e.g. a header row
  /// that scrolls with the content).
  double get scrollLeadingOffset => 0;

  /// The latest known time, refreshed every minute.
  DateTime currentTime = DateTime.now();

  Timer? _timer;
  ScrollController? _internalScrollController;

  /// The scroll controller the view should use: the user's one, or an
  /// internal one created when [DayViewConfig.scrollToCurrentTime] needs it.
  ScrollController? get effectiveScrollController => userScrollController ?? (dayViewConfig.scrollToCurrentTime ? _internalScrollController : null);

  /// Whether the current time line should be drawn right now.
  bool get isCurrentTimeLineVisible => dayViewConfig.showCurrentTimeLine && !currentTime.isBefore(dayViewConfig.timeStart) && currentTime.isBefore(dayViewConfig.timeEnd);

  /// Vertical offset of [currentTime] from the first time row.
  double get currentTimeTop => currentTime.minuteFrom(dayViewConfig.timeStart) * dayViewConfig.heightPerMin;

  void initCurrentTime() {
    _syncTimer();
    _syncScrollController();
    if (dayViewConfig.scrollToCurrentTime) {
      WidgetsBinding.instance.addPostFrameCallback((_) => scrollToCurrentTime());
    }
  }

  void updateCurrentTime(DayViewConfig oldConfig) {
    if (oldConfig.showCurrentTimeLine != dayViewConfig.showCurrentTimeLine) {
      currentTime = DateTime.now();
      _syncTimer();
    }
    _syncScrollController();
  }

  void disposeCurrentTime() {
    _timer?.cancel();
    _timer = null;
    _internalScrollController?.dispose();
  }

  /// Animates the scroll view so the current time sits near the top.
  void scrollToCurrentTime() {
    if (!mounted) return;
    final now = DateTime.now();
    if (now.isBefore(dayViewConfig.timeStart) || !now.isBefore(dayViewConfig.timeEnd)) return;
    final ctrl = effectiveScrollController;
    if (ctrl == null || !ctrl.hasClients) return;
    final offset = scrollLeadingOffset + now.minuteFrom(dayViewConfig.timeStart) * dayViewConfig.heightPerMin - 50;
    ctrl.animateTo(
      offset.clamp(0.0, ctrl.position.maxScrollExtent),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  void _syncScrollController() {
    if (dayViewConfig.scrollToCurrentTime && userScrollController == null) {
      _internalScrollController ??= ScrollController();
    }
  }

  void _syncTimer() {
    if (!dayViewConfig.showCurrentTimeLine) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    if (_timer != null) return;
    final now = DateTime.now();
    final untilNextMinute = Duration(seconds: 60 - now.second) - Duration(milliseconds: now.millisecond);
    _timer = Timer(untilNextMinute, () {
      _tick();
      _timer = Timer.periodic(const Duration(minutes: 1), (_) => _tick());
    });
  }

  void _tick() {
    if (!mounted) return;
    setState(() => currentTime = DateTime.now());
  }
}

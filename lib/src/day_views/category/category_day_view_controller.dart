import 'package:flutter/material.dart';

/// Controller for [CategoryDayView] and [CategoryOverflowDayView].
///
/// Exposes the underlying horizontal and vertical [ScrollController]s and
/// provides convenience methods to paginate through category tabs.
///
/// A "tab" is a group of [CategoryDayViewConfig.columnsPerPage] columns
/// (only relevant when [CategoryDayViewConfig.allowHorizontalScroll] is
/// true). Use [goToPreviousTab] / [goToNextTab] to navigate one tab at a
/// time, or [goToColumn] to jump to a specific category column by index.
///
/// The controller automatically [calibrate]s its internal column width
/// when the view builds, so [goToPreviousTab] / [goToNextTab] /
/// [goToColumn] can be called at any time after the first frame.
class CategoryDayViewController {
  /// Creates a controller. Optional existing [ScrollController]s can be
  /// passed to integrate with external scroll state; otherwise fresh
  /// controllers are created.
  ///
  /// Controllers you pass in stay yours: [dispose] only disposes the ones
  /// this controller created.
  CategoryDayViewController({
    ScrollController? horizontalScrollController,
    ScrollController? verticalScrollController,
  })  : _ownsHorizontal = horizontalScrollController == null,
        _ownsVertical = verticalScrollController == null,
        horizontalScrollController = horizontalScrollController ?? ScrollController(),
        verticalScrollController = verticalScrollController ?? ScrollController();

  /// Underlying horizontal scroll controller.
  final ScrollController horizontalScrollController;

  /// Underlying vertical scroll controller.
  final ScrollController verticalScrollController;

  final bool _ownsHorizontal;
  final bool _ownsVertical;

  double _tabLength = 0;
  double _columnWidth = 0;

  /// Disposes the scroll controllers created by this controller. Call this
  /// from your widget's `dispose` method.
  void dispose() {
    if (_ownsHorizontal) horizontalScrollController.dispose();
    if (_ownsVertical) verticalScrollController.dispose();
  }

  /// Called by the view on every build to record the current column width
  /// and page length.
  ///
  /// Users typically don't need to call this directly.
  void calibrate(double columnLength, int columnsPerPage) {
    _columnWidth = columnLength;
    _tabLength = columnLength * columnsPerPage;
  }

  /// Animates the horizontal scroll back by one tab (one page of columns).
  void goToPreviousTab() => _animateTo(horizontalScrollController.offset - _tabLength);

  /// Animates the horizontal scroll forward by one tab (one page of columns).
  void goToNextTab() => _animateTo(horizontalScrollController.offset + _tabLength);

  /// Animates the horizontal scroll to the column at [index].
  void goToColumn(int index) => _animateTo(index * _columnWidth);

  void _animateTo(double offset) {
    if (!horizontalScrollController.hasClients) return;
    final position = horizontalScrollController.position;
    horizontalScrollController.animateTo(
      offset.clamp(position.minScrollExtent, position.maxScrollExtent),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }
}

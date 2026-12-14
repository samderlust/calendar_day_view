import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:flutter/material.dart';

import 'settings.dart';

/// Which demo view is showing; picks the view-specific settings section.
enum DemoTab {
  week('Week', 'multiDay', Icons.view_week_outlined, Icons.view_week_rounded),
  day('Day', 'multiColumn', Icons.view_day_outlined, Icons.view_day_rounded),
  overflow('Overflow', 'overflow', Icons.view_agenda_outlined, Icons.view_agenda_rounded),
  rooms('Rooms', 'category', Icons.meeting_room_outlined, Icons.meeting_room_rounded),
  inRow('In row', 'inRow', Icons.table_rows_outlined, Icons.table_rows_rounded),
  agenda('Agenda', 'eventOnly', Icons.list_alt_outlined, Icons.list_alt_rounded);

  const DemoTab(this.label, this.factory, this.icon, this.selectedIcon);

  final String label;

  /// The `CalendarDayView` factory the tab demonstrates.
  final String factory;
  final IconData icon;
  final IconData selectedIcon;
}

/// Every customization the package offers, live.
class SettingsPanel extends StatelessWidget {
  const SettingsPanel({super.key, required this.tab, this.controller});

  final DemoTab tab;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final s = SettingsScope.of(context);
    void set(VoidCallback change) => s.update(change);
    final usesDuration = tab == DemoTab.week || tab == DemoTab.day || tab == DemoTab.overflow || tab == DemoTab.rooms;
    final usesHeight = tab != DemoTab.agenda;

    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            Expanded(child: Text('Customize', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
            TextButton.icon(onPressed: s.reset, icon: const Icon(Icons.restart_alt_rounded, size: 18), label: const Text('Reset')),
          ],
        ),
        Text('Changes apply live to the ${tab.label.toLowerCase()} view.', style: Theme.of(context).textTheme.bodySmall),
        _Section('Appearance', children: [
          _Switch('Dark theme', s.dark, (v) => set(() => s.dark = v)),
          _Switch('Right-to-left', s.rtl, (v) => set(() => s.rtl = v), subtitle: 'Time column and day order follow the text direction'),
        ]),
        _Section('Grid', children: [
          _Label('Visible hours', '${s.hours.start.round()}:00 – ${s.hours.end.round()}:00'),
          RangeSlider(
            values: s.hours,
            min: 0,
            max: 24,
            divisions: 24,
            onChanged: (v) {
              if (v.end - v.start >= 2) set(() => s.hours = v);
            },
          ),
          _Label('Row length (timeGap)', '${s.timeGap} min'),
          _Segments<int>(
            values: const [15, 30, 60],
            label: (v) => '$v',
            selected: s.timeGap,
            onChanged: (v) => set(() => s.timeGap = v),
          ),
          if (usesHeight) ...[
            _Label('Zoom (heightPerMin)', s.heightPerMin.toStringAsFixed(1)),
            Slider(value: s.heightPerMin, min: .6, max: 3, divisions: 24, onChanged: (v) => set(() => s.heightPerMin = v)),
          ],
        ]),
        _Section('Time labels', children: [
          _Label('Format (time12)', switch (s.timeFormat) { TimeFormat.auto => 'From locale', TimeFormat.h12 => '12-hour', TimeFormat.h24 => '24-hour' }),
          _Segments<TimeFormat>(
            values: TimeFormat.values,
            label: (v) => switch (v) { TimeFormat.auto => 'Auto', TimeFormat.h12 => '12h', TimeFormat.h24 => '24h' },
            selected: s.timeFormat,
            onChanged: (v) => set(() => s.timeFormat = v),
          ),
          const _Label('Time column position', null),
          _Segments<TimeColumnPosition>(
            values: const [TimeColumnPosition.start, TimeColumnPosition.end, TimeColumnPosition.none],
            label: (v) => switch (v) { TimeColumnPosition.start => 'Start', TimeColumnPosition.end => 'End', _ => 'Hidden' },
            selected: s.position == TimeColumnPosition.left || s.position == TimeColumnPosition.right ? TimeColumnPosition.start : s.position,
            onChanged: (v) => set(() => s.position = v),
          ),
          _Label('Time column width', '${s.timeColumnWidth.round()} px'),
          Slider(value: s.timeColumnWidth, min: 44, max: 100, divisions: 14, onChanged: (v) => set(() => s.timeColumnWidth = v)),
        ]),
        _Section('Decoration', children: [
          _Switch('Shade lunch hour', s.shadeLunch, (v) => set(() => s.shadeLunch = v), subtitle: 'rowBackground builder'),
          _Switch('Shade off-hours', s.shadeOffHours, (v) => set(() => s.shadeOffHours = v)),
          const _Label('Dividers (divider builder)', null),
          _Segments<DividerStyle>(
            values: DividerStyle.values,
            label: (v) => switch (v) { DividerStyle.subtle => 'Subtle', DividerStyle.solid => 'Solid', DividerStyle.hourOnly => 'Hourly' },
            selected: s.dividerStyle,
            onChanged: (v) => set(() => s.dividerStyle = v),
          ),
          _Switch('Custom now line', s.customNowLine, (v) => set(() => s.customNowLine = v), subtitle: 'currentTimeLine builder'),
          _Switch('Header section', s.showHeader, (v) => set(() => s.showHeader = v), subtitle: 'header builder'),
        ]),
        _Section('Behavior', children: [
          _Switch('Current time line', s.showCurrentTimeLine, (v) => set(() => s.showCurrentTimeLine = v)),
          _Switch('Scroll to now on open', s.scrollToCurrentTime, (v) => set(() => s.scrollToCurrentTime = v)),
          if (tab != DemoTab.agenda && tab != DemoTab.inRow && tab != DemoTab.rooms) _Switch('Crop events at end of day', s.cropBottomEvents, (v) => set(() => s.cropBottomEvents = v)),
          if (usesDuration) ...[
            _Label('Open-ended events last', '${s.defaultDurationMins} min'),
            Slider(value: s.defaultDurationMins.toDouble(), min: 15, max: 120, divisions: 7, onChanged: (v) => set(() => s.defaultDurationMins = v.round())),
          ],
        ]),
        ..._viewSection(context, s, set),
      ],
    );
  }

  List<Widget> _viewSection(BuildContext context, DemoSettings s, void Function(VoidCallback) set) => switch (tab) {
        DemoTab.week || DemoTab.day => [
            _Section(tab == DemoTab.week ? 'Week view' : 'Day view', children: [
              if (tab == DemoTab.week) ...[
                const _Label('Days shown (numberOfDays)', null),
                _Segments<int>(values: const [3, 5, 7], label: (v) => '$v', selected: s.weekDays, onChanged: (v) => set(() => s.weekDays = v)),
              ],
              _Switch('All-day strip', s.showAllDay, (v) => set(() => s.showAllDay = v), subtitle: 'allDayEvents + allDayItemBuilder'),
              _Label('Drag snap (dragSnapMinutes)', '${s.dragSnap} min'),
              _Segments<int>(values: const [5, 15, 30], label: (v) => '$v', selected: s.dragSnap, onChanged: (v) => set(() => s.dragSnap = v)),
              const _Label('Overlap strategy', null),
              _Segments<OverlapMode>(
                values: OverlapMode.values,
                label: (v) => switch (v) { OverlapMode.smart => 'Columns', OverlapMode.stack => 'Stack', OverlapMode.halfWidth => '2 lanes' },
                selected: s.overlap,
                onChanged: (v) => set(() => s.overlap = v),
              ),
            ]),
          ],
        DemoTab.overflow => [
            _Section('Overflow view', children: [
              _Switch('Rows as horizontal lists', s.rowAsList, (v) => set(() => s.rowAsList = v), subtitle: 'renderRowAsListView'),
              _Switch('"More" button on busy rows', s.showMoreButton, (v) => set(() => s.showMoreButton = v), subtitle: 'showMoreOnRowButton'),
            ]),
          ],
        DemoTab.rooms => [
            _Section('Rooms view', children: [
              _Switch('Span events across rows', s.spanRows, (v) => set(() => s.spanRows = v), subtitle: 'spanEventsAcrossRows'),
              _Switch('All events in a cell', s.showAllInCell, (v) => set(() => s.showAllInCell = v), subtitle: 'showAllEventsInCell'),
              _Switch('Page columns horizontally', s.horizontalScroll, (v) => set(() => s.horizontalScroll = v), subtitle: 'allowHorizontalScroll'),
              if (s.horizontalScroll) ...[
                _Label('Columns per page', '${s.columnsPerPage}'),
                Slider(value: s.columnsPerPage.toDouble(), min: 1, max: 6, divisions: 5, onChanged: (v) => set(() => s.columnsPerPage = v.round())),
              ],
              _Switch('Freeze room names', s.freezeHeader, (v) => set(() => s.freezeHeader = v), subtitle: 'freezeCategoryTitleRow'),
              _Switch('Zebra rows', s.zebra, (v) => set(() => s.zebra = v), subtitle: 'evenRowColor / oddRowColor'),
              _Switch('Hint on empty cells', s.emptyTileHint, (v) => set(() => s.emptyTileHint = v), subtitle: 'emptyTileBuilder'),
            ]),
          ],
        DemoTab.inRow => [
            _Section('In-row view', children: [
              _Switch('Only rows with events', s.showWithEventOnly, (v) => set(() => s.showWithEventOnly = v), subtitle: 'showWithEventOnly'),
              _Switch('Build whole rows', s.rowBuilderMode, (v) => set(() => s.rowBuilderMode = v), subtitle: 'timeRowBuilder instead of itemBuilder'),
            ]),
          ],
        DemoTab.agenda => [
            _Section('Agenda view', children: [
              _Switch('Group by hour', s.showHourly, (v) => set(() => s.showHourly = v), subtitle: 'showHourly'),
            ]),
          ],
      };
}

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title.toUpperCase(), style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
          const SizedBox(height: 4),
          ...children,
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, this.value);

  final String text;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Row(
        children: [
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
          if (value != null) Text(value!, style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch(this.title, this.value, this.onChanged, {this.subtitle});

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(title, style: Theme.of(context).textTheme.bodyMedium),
        subtitle: subtitle == null ? null : Text(subtitle!, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
        value: value,
        onChanged: onChanged,
      );
}

class _Segments<T> extends StatelessWidget {
  const _Segments({required this.values, required this.label, required this.selected, required this.onChanged});

  final List<T> values;
  final String Function(T) label;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: SegmentedButton<T>(
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: [for (final v in values) ButtonSegment(value: v, label: Text(label(v)))],
          selected: {selected},
          onSelectionChanged: (v) => onChanged(v.single),
        ),
      );
}

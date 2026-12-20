import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'demo/settings.dart';
import 'demo/settings_panel.dart';
import 'demo/store.dart';
import 'views/list_views.dart';
import 'views/timeline_views.dart';

void main() => runApp(const DemoApp());

class DemoApp extends StatefulWidget {
  const DemoApp({super.key});

  @override
  State<DemoApp> createState() => _DemoAppState();
}

class _DemoAppState extends State<DemoApp> {
  final _settings = DemoSettings();
  final _store = DemoStore();

  @override
  void initState() {
    super.initState();
    // Deep links for the web demo: ?view=rooms&theme=dark&dir=rtl&scroll=off
    final query = Uri.base.queryParameters;
    _settings
      ..dark = query['theme'] == 'dark'
      ..rtl = query['dir'] == 'rtl'
      ..scrollToCurrentTime = query['scroll'] != 'off';
  }

  @override
  void dispose() {
    _settings.dispose();
    _store.dispose();
    super.dispose();
  }

  ThemeData _theme(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF4F6BED), brightness: brightness);
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(backgroundColor: scheme.surface, surfaceTintColor: Colors.transparent, scrolledUnderElevation: 0),
      navigationRailTheme: NavigationRailThemeData(backgroundColor: scheme.surfaceContainerLow),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      settings: _settings,
      child: StoreScope(
        store: _store,
        child: ListenableBuilder(
          listenable: _settings,
          builder: (context, _) => MaterialApp(
            title: 'calendar_day_view',
            debugShowCheckedModeBanner: false,
            theme: _theme(Brightness.light),
            darkTheme: _theme(Brightness.dark),
            themeMode: _settings.dark ? ThemeMode.dark : ThemeMode.light,
            builder: (context, child) => Directionality(textDirection: _settings.textDirection, child: child!),
            home: const DemoShell(),
          ),
        ),
      ),
    );
  }
}

/// Responsive shell: a navigation rail and a live settings panel on wide
/// screens, a bottom bar and a "Customize" sheet on phones.
class DemoShell extends StatefulWidget {
  const DemoShell({super.key});

  @override
  State<DemoShell> createState() => _DemoShellState();
}

class _DemoShellState extends State<DemoShell> {
  DemoTab _tab = DemoTab.values.firstWhere((t) => t.name == Uri.base.queryParameters['view'], orElse: () => DemoTab.week);
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  bool _panelOpen = true;

  /// How far the arrows move: a whole page of days in the week view.
  int _step(DemoSettings s) => _tab == DemoTab.week ? (weekDaysFor(context, s) == 3 ? 3 : 7) : 1;

  void _shift(int days) => setState(() => _date = DateUtils.addDaysToDate(_date, days));

  void _goToday() => setState(() => _date = DateUtils.dateOnly(DateTime.now()));

  Future<void> _pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (picked != null) setState(() => _date = picked);
  }

  void _shuffle() {
    final store = StoreScope.of(context);
    if (_tab == DemoTab.rooms) {
      store.shuffleBookings(_date);
    } else {
      store.shuffleDay(_date);
    }
  }

  void _openSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .6,
        maxChildSize: .95,
        builder: (context, controller) => SettingsPanel(tab: _tab, controller: controller),
      ),
    );
  }

  Widget _view() {
    final key = ValueKey(_tab);
    return switch (_tab) {
      DemoTab.week => WeekView(key: key, date: _date),
      DemoTab.day => DayView(key: key, date: _date, onDateChanged: (date) => setState(() => _date = date)),
      DemoTab.overflow => OverflowView(key: key, date: _date),
      DemoTab.rooms => RoomsView(key: key, date: _date),
      DemoTab.inRow => InRowView(key: key, date: _date),
      DemoTab.agenda => AgendaView(key: key, date: _date),
    };
  }

  String _title(DemoSettings s) {
    if (_tab == DemoTab.week) {
      final days = weekDaysFor(context, s);
      final start = weekStart(_date, days);
      final end = DateUtils.addDaysToDate(start, days - 1);
      return '${DateFormat.MMMd().format(start)} – ${start.month == end.month ? DateFormat.d().format(end) : DateFormat.MMMd().format(end)}';
    }
    return DateFormat.MMMMEEEEd().format(_date);
  }

  @override
  Widget build(BuildContext context) {
    final s = SettingsScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1100;
    final medium = width >= 720;
    final theme = Theme.of(context);
    final isToday = DateUtils.isSameDay(_date, DateTime.now());

    final appBar = AppBar(
      titleSpacing: medium ? 20 : null,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_title(s), style: (medium ? theme.textTheme.titleLarge : theme.textTheme.titleMedium)?.copyWith(fontWeight: FontWeight.w800)),
          Text('CalendarDayView.${_tab.factory}()', style: theme.textTheme.labelSmall?.copyWith(fontFamily: 'monospace', color: theme.colorScheme.primary)),
        ],
      ),
      actions: [
        IconButton(tooltip: 'Previous', onPressed: () => _shift(-_step(s)), icon: const Icon(Icons.chevron_left_rounded)),
        if (medium)
          OutlinedButton(onPressed: isToday ? null : _goToday, child: const Text('Today'))
        else if (!isToday)
          IconButton(tooltip: 'Today', onPressed: _goToday, icon: const Icon(Icons.today_rounded)),
        IconButton(tooltip: 'Next', onPressed: () => _shift(_step(s)), icon: const Icon(Icons.chevron_right_rounded)),
        if (medium) IconButton(tooltip: 'Pick a date', onPressed: _pickDate, icon: const Icon(Icons.calendar_month_rounded)),
        IconButton(tooltip: 'Shuffle events', onPressed: _shuffle, icon: const Icon(Icons.shuffle_rounded)),
        IconButton(
          tooltip: 'Customize',
          isSelected: wide && _panelOpen,
          onPressed: wide ? () => setState(() => _panelOpen = !_panelOpen) : _openSheet,
          icon: const Icon(Icons.tune_rounded),
        ),
        const SizedBox(width: 8),
      ],
    );

    final body = AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: _view());

    if (!medium) {
      return Scaffold(
        appBar: appBar,
        body: body,
        bottomNavigationBar: NavigationBar(
          height: 64,
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          selectedIndex: _tab.index,
          onDestinationSelected: (i) => setState(() => _tab = DemoTab.values[i]),
          destinations: [for (final t in DemoTab.values) NavigationDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selectedIcon), label: t.label)],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: wide,
            minExtendedWidth: 200,
            selectedIndex: _tab.index,
            onDestinationSelected: (i) => setState(() => _tab = DemoTab.values[i]),
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: wide
                  ? Row(children: [
                      Icon(Icons.calendar_view_day_rounded, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Text('calendar_day_view', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                    ])
                  : Icon(Icons.calendar_view_day_rounded, color: theme.colorScheme.primary),
            ),
            destinations: [for (final t in DemoTab.values) NavigationRailDestination(icon: Icon(t.icon), selectedIcon: Icon(t.selectedIcon), label: Text(t.label))],
          ),
          Expanded(child: Scaffold(appBar: appBar, body: body)),
          if (wide && _panelOpen) ...[
            const VerticalDivider(width: 1),
            SizedBox(width: 340, child: Material(color: theme.colorScheme.surfaceContainerLowest, child: SettingsPanel(tab: _tab))),
          ],
        ],
      ),
    );
  }
}

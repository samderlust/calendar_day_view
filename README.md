# Calendar Day View

[![pub package](https://img.shields.io/pub/v/calendar_day_view.svg)](https://pub.dev/packages/calendar_day_view)
[![pub likes](https://img.shields.io/pub/likes/calendar_day_view)](https://pub.dev/packages/calendar_day_view/score)
[![pub points](https://img.shields.io/pub/points/calendar_day_view)](https://pub.dev/packages/calendar_day_view/score)
[![style: flutter lints](https://img.shields.io/badge/style-flutter__lints-40c4ff.svg)](https://pub.dev/packages/flutter_lints)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Buy Me A Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-support-FFDD00?logo=buymeacoffee&logoColor=black)](https://www.buymeacoffee.com/samderlust)

A powerful and customizable Flutter library for displaying calendar events in day view format. Perfect for applications requiring detailed daily event visualization.

## 🆕 What's New in v6.1.0

A bug-fix and polish release. No breaking changes.

- **Last row no longer missing** — with the default `endOfDay` of 18:59, the 18:00 row is now drawn (previously the grid stopped at 17:00 and late events fell below it)
- **Views size from their parent** — overflow, multi-column and category views use the space they are given instead of the full screen width, so they work in split views, side panels and dialogs
- **In-row view** — each event appears once, in the row where it starts (`[row, row + timeGap)`); `onTimeTap` now reports the tapped time rounded to 5 minutes, and empty space in a row is tappable
- **Current time line** — starts at the event column for every `timeColumnPosition`, only shows on the matching date, keeps ticking when `showCurrentTimeLine` is switched on after the first build, and updates on the minute boundary
- **Category views**
  - `showCurrentTimeLine` and `scrollToCurrentTime` now work (vertical scroll uses `CategoryDayViewController.verticalScrollController` when given)
  - `evenRowColor`, `oddRowColor`, `verticalDivider`, `horizontalDivider`, `headerDecoration` (whole header row), `physics`, `decoration.dividerColor` and `decoration.timeTextColor` are now applied
  - all categories fit the width when `allowHorizontalScroll` is false
  - overflow cells place events at the right offset for any `timeGap`, and honor `showAllEventsInCell`
  - cells built with `emptyTileBuilder` still fire `onTimeTap`
  - `CategoryDayViewController.dispose()` no longer disposes scroll controllers you passed in; tab navigation is clamped to the scroll range
- **Overflow view** — `moreOnRowButton` is used; events starting before `startOfDay` are skipped consistently; `cropBottomEvents` applies to every row
- **Event-only view** — events on different days are no longer merged into one time slot
- **Models** — `CategorizedDayEvent.copyWith` keeps the category; `DayEvent.compare` returns 0 for equal starts; equality between `DayEvent` and `CategorizedDayEvent` is symmetric
- `decoration.timeTextColor` now works in every view; `InRowDayViewConfig` has a `const` constructor

See the [Changelog](CHANGELOG.md) for the full list.

## 🚨 Breaking Changes in v6.0.0

### Migration from v5.x

**Renamed tap callbacks** — all tap callbacks are now consistently named `onTimeTap`:

| View | Before (v5) | After (v6) |
|------|-------------|------------|
| `CalendarDayView.category()` | `onTileTap` | `onTimeTap` |
| `CalendarDayView.categoryOverflow()` | `onTileTap` | `onTimeTap` |
| `CalendarDayView.inRow()` | `onTap` | `onTimeTap` |
| `CalendarDayView.overflow()` | `onTimeTap` | `onTimeTap` (no change) |
| `CategoryDayView()` | `onTileTap` | `onTimeTap` |
| `CategoryOverflowDayView()` | `onTileTap` | `onTimeTap` |

**Removed parameters:**
- `controlBarBuilder` removed from `CalendarDayView.category()` and `CalendarDayView.categoryOverflow()`
- `backgroundTimeTileBuilder` removed from `CalendarDayView.categoryOverflow()`

**Typedefs now exported** — all typedefs (e.g., `CategoryDayViewEventBuilder`, `DayViewItemBuilder`) are now accessible via the main `import 'package:calendar_day_view/calendar_day_view.dart'` import. No need to import `src/models/typedef.dart` directly.

**Styling moved to `DayViewDecoration`** — all visual customization is now grouped in a separate `DayViewDecoration` object, passed via `config.decoration`:

```dart
// Before (v5.x)
OverFlowDayViewConfig(
  currentDate: DateTime.now(),
  timeColumnWidth: 70,
  dividerColor: Colors.black,
  currentTimeLineColor: Colors.red,
  timeLabelBuilder: (ctx, t) => Text(...),
)

// After (v6.x)
OverFlowDayViewConfig(
  currentDate: DateTime.now(),
  decoration: DayViewDecoration(
    timeColumnWidth: 70,
    dividerColor: Colors.black,
    currentTimeLineColor: Colors.red,
    timeLabel: (ctx, t) => Text(...),
  ),
)
```

Properties moved to `DayViewDecoration`: `timeColumnWidth`, `timeTextStyle`, `timeTextColor`, `dividerColor`, `currentTimeLineColor`, `timeLabel` (was `timeLabelBuilder`), `currentTimeLine` (was `currentTimeLineBuilder`), `rowBackground` (was `timeRowBackgroundBuilder`), `divider` (was `dividerBuilder`). The same decoration can be reused across multiple views for consistent branding.

### What's New in v6.0.0

- **Auto-scroll to current time** — set `scrollToCurrentTime: true` in config to auto-scroll on load (overflow, multi-column and in-row views; category views from v6.1.0)
- **Custom current time line** — use `currentTimeLine` in `DayViewDecoration` to fully customize the current time indicator
- **Show all events in category cell** — set `showAllEventsInCell: true` in `CategoryDavViewConfig` to display all events horizontally instead of only the first
- **Empty tile builder** — use `emptyTileBuilder` in category views to customize empty cells
- **Null end time safety** — overflow views now default to 30 min duration for events without an end time instead of crashing
- **Multi-Column Day View** — new Google Calendar-style layout where overlapping events are placed side-by-side in columns with smart column reuse
- **Config consolidation** — `cropBottomEvents` moved to base `DavViewConfig`, available to all views without duplication
- **Time row background builder** — use `rowBackground` in `DayViewDecoration` to shade specific time ranges (lunch break, working hours, unavailable blocks) in overflow, multi-column, and in-row views
- **Divider builder** — use `divider` in `DayViewDecoration` for custom dividers per row (dashed lines, per-row thickness, hide specific dividers)
- **`DayViewDecoration`** — new visual decoration class groups all styling and builder callbacks. Reusable across view types for shared theming
- **Time column position** — `timeColumnPosition: TimeColumnPosition.left | .right | .none` in decoration for flexible layouts
- **Header / footer builders** — `header` and `footer` in decoration for custom widgets above/below the time grid
- **Custom overlap strategy** — `overlapStrategy` on `MultiColumnDayViewConfig<T>` for custom multi-column layout algorithms

For full details, see the [Changelog](CHANGELOG.md).

## 📱 Live Demo

Check out the live demo at: [https://samderlust.github.io/calendardayview](https://samderlust.github.io/calendardayview)

## ✨ Features

### View Types

- **Multi-Column Day View**: Google Calendar-style layout — overlapping events are placed side-by-side in columns with smart column reuse
- **Category Overflow Day View**: Display events across multiple time slots within categorized columns
- **Category Day View**: Organize events by categories (e.g., meeting rooms, resources)
- **Overflow Day View**: Traditional calendar view with events spanning multiple time slots
- **In Row Day View**: Group events starting in the same time window
- **Event Day View**: Simple chronological list of daily events

### Customization Options

- ⏰ Customizable day start and end times
- ⏱️ Adjustable time slot duration
- 🕒 Current time indicator with custom builder support
- 👆 Interactive time slot tapping
- 🎨 Fully customizable event widgets
- 📱 Responsive: views size themselves from their parent, not the screen
- 🔄 Auto-scroll to current time on load
- 📋 Show all events or first-only in category cells
- 🏷️ Custom empty tile builder for category views

## 📦 Installation

Add the package to your `pubspec.yaml`:

```yaml
dependencies:
  calendar_day_view: <latest_version>
```

Then import it in your Dart code:

```dart
import 'package:calendar_day_view/calendar_day_view.dart';
```

## 🚀 Usage

### Shared Decoration (v6.0+)

All visual customization is done via `DayViewDecoration`, which can be reused across view types:

```dart
final myDecoration = DayViewDecoration(
  timeColumnWidth: 70,
  dividerColor: Colors.grey.shade300,
  currentTimeLineColor: Colors.red,
  timeLabel: (context, time) => Text(
    DateFormat('HH:mm').format(time),
    style: const TextStyle(fontWeight: FontWeight.bold),
  ),
  rowBackground: (context, rowTime, constraints) {
    // Shade lunch break
    if (rowTime.hour == 12) {
      return Container(color: Colors.grey.withValues(alpha: 0.1));
    }
    return null;
  },
  divider: (context, rowTime) {
    // Thicker line at the hour
    if (rowTime.minute == 0) {
      return Divider(color: Colors.grey.shade400, thickness: 1.5, height: 0);
    }
    return null; // skip divider
  },
);

// Reuse the same decoration across different views
OverFlowDayViewConfig(currentDate: DateTime.now(), decoration: myDecoration);
MultiColumnDayViewConfig(currentDate: DateTime.now(), decoration: myDecoration);
```

### Multi-Column Day View

Google Calendar-style layout. Overlapping events are automatically placed side-by-side in columns. Column count is determined by the overlap pattern — solo events get full width.

```dart
CalendarDayView.multiColumn(
  config: MultiColumnDayViewConfig(
    currentDate: DateTime.now(),
    timeGap: 60,
    heightPerMin: 2,
    startOfDay: const TimeOfDay(hour: 7, minute: 0),
    endOfDay: const TimeOfDay(hour: 20, minute: 0),
    scrollToCurrentTime: true,
  ),
  events: events,
  onTimeTap: (time) => handleTimeTap(time),
  itemBuilder: (context, constraints, event, columnIndex, totalColumns) {
    return Container(
      margin: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: Colors.blue.shade100,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(event.value),
    );
  },
);
```

### Category Day View

Perfect for displaying events across multiple categories (e.g., meeting rooms, resources).

```dart
CalendarDayView.category(
  config: CategoryDavViewConfig(
    time12: true,
    allowHorizontalScroll: true,
    columnsPerPage: 2,
    currentDate: DateTime.now(),
    timeGap: 60,
    heightPerMin: 1,
    showAllEventsInCell: true, // show all events in cell horizontally
  ),
  categories: categories,
  events: events,
  onTimeTap: (category, time) {
    // Handle time slot tap
  },
  emptyTileBuilder: (constraints, category, time) {
    return Center(child: Text('Available'));
  },
  eventBuilder: (constraints, category, _, event) => YourEventWidget(),
);
```

### Overflow Day View

Display events with duration visualization across multiple time slots.

```dart
CalendarDayView.overflow(
  config: OverFlowDayViewConfig(
    currentDate: DateTime.now(),
    timeGap: 60,
    heightPerMin: 2,
    endOfDay: const TimeOfDay(hour: 20, minute: 0),
    startOfDay: const TimeOfDay(hour: 4, minute: 0),
    renderRowAsListView: true,
    time12: true,
    scrollToCurrentTime: true, // auto-scroll to current time
  ),
  onTimeTap: (time) => handleTimeTap(time),
  events: UnmodifiableListView(events),
  overflowItemBuilder: (context, constraints, itemIndex, event) => YourEventWidget(),
);
```

### Event Only Day View

Simple chronological list of events.

```dart
CalendarDayView.eventOnly(
  config: EventDayViewConfig(
    showHourly: true,
    currentDate: DateTime.now(),
  ),
  events: events,
  eventDayViewItemBuilder: (context, event) => YourEventWidget(),
);
```

### In Row Day View

Group events starting in the same time window.

```dart
CalendarDayView.inRow(
  config: InRowDayViewConfig(
    heightPerMin: 1,
    showCurrentTimeLine: true,
    dividerColor: Colors.black,
    timeGap: 60,
    showWithEventOnly: true,
    currentDate: DateTime.now(),
    startOfDay: const TimeOfDay(hour: 3, minute: 00),
    endOfDay: const TimeOfDay(hour: 22, minute: 00),
    scrollToCurrentTime: true, // auto-scroll to current time
  ),
  events: UnmodifiableListView(events),
  onTimeTap: (time) => handleTimeTap(time),
  itemBuilder: (context, constraints, itemIndex, event) => YourEventWidget(),
);
```

## 📸 Screenshots

### Category Day View

![Category Day View](https://raw.githubusercontent.com/samderlust/images/main/cagetorydayview.png)

### Overflow Day View

| Normal                                                                               | ListView                                                                                |
| ------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------- |
| ![Overflow Normal](https://raw.githubusercontent.com/samderlust/images/main/of1.png) | ![Overflow ListView](https://raw.githubusercontent.com/samderlust/images/main/ofl2.png) |

### Event Only Day View

![Event Only Day View](https://raw.githubusercontent.com/samderlust/images/main/eventdayview.png)

### In Row Day View

![In Row Day View](https://raw.githubusercontent.com/samderlust/images/main/inrowdayview.png)

## 🤝 Contributing

We welcome contributions! Please feel free to submit a Pull Request. For major changes, please open an issue first to discuss what you would like to change.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Format your code with `dart format --line-length 200 lib/ test/ example/`
5. Push to the branch (`git push origin feature/amazing-feature`)
6. Open a Pull Request

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## ☕ Support

If this package saves you time, you can support its development:

[![Buy Me A Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-support-FFDD00?style=for-the-badge&logo=buymeacoffee&logoColor=black)](https://www.buymeacoffee.com/samderlust)

## 🙏 Acknowledgments

- Thanks to all contributors who have helped improve this package
- Special thanks to the Flutter team for creating such an amazing framework

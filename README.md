# Calendar Day View

[![pub package](https://img.shields.io/pub/v/calendar_day_view.svg)](https://pub.dev/packages/calendar_day_view)
[![pub likes](https://img.shields.io/pub/likes/calendar_day_view)](https://pub.dev/packages/calendar_day_view/score)
[![pub points](https://img.shields.io/pub/points/calendar_day_view)](https://pub.dev/packages/calendar_day_view/score)
[![style: flutter lints](https://img.shields.io/badge/style-flutter__lints-40c4ff.svg)](https://pub.dev/packages/flutter_lints)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Buy Me A Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-support-FFDD00?logo=buymeacoffee&logoColor=black)](https://www.buymeacoffee.com/samderlust)

A powerful and customizable Flutter library for displaying calendar events in day view format. Perfect for applications requiring detailed daily event visualization.

## 🚨 Breaking Changes in v7.0.0

### Migration from v6.x

Run `dart fix --apply` first: it renames the configs and builder parameters for you.

`dart fix` cannot change a builder's parameters: in `category` and `categoryOverflow` item builders, add the `context` parameter at the front by hand.

| Before (v6) | After (v7) |
|-------------|------------|
| `DavViewConfig`, `CategoryDavViewConfig` | `DayViewConfig`, `CategoryDayViewConfig` |
| `overflow(overflowItemBuilder:)` | `overflow(itemBuilder:)` |
| `eventOnly(eventDayViewItemBuilder:)` | `eventOnly(itemBuilder:)` |
| `category(eventBuilder: (constraints, category, time, event) => ...)` | `category(itemBuilder: (context, constraints, category, time, event) => ...)` |
| `CategoryDayView(...)` and other view widgets | `CalendarDayView.category(...)` and the other factories |

**Behavior changes:**
- `time12` now defaults to `null`: time labels follow the app locale and the device 24-hour setting. Pass `time12: true` or `false` for the old fixed format.
- The time column defaults to `TimeColumnPosition.start`, so it sits on the right in RTL apps. Use `TimeColumnPosition.left` to pin it left.
- Events without an `end` use `config.defaultEventDuration` (30 minutes by default).

See the [Changelog](CHANGELOG.md) for new features, such as `spanEventsAcrossRows` for category views.

## Breaking Changes in v6.0.0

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

For new features, bug fixes and full release notes, see the [Changelog](CHANGELOG.md).

## 📱 Live Demo

Check out the live demo at: [https://samderlust.github.io/calendardayview](https://samderlust.github.io/calendardayview)

## ✨ Features

### View Types

- **Multi-Day View** (new in 7.0): 3-day or week columns sharing one time column, with an all-day strip and drag across days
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
- ✋ Drag to move and resize events, long-press drag to create (multi-column, multi-day)
- 🗓️ All-day event strip, swipe between days (`DayPageView`), scroll to a time of day
- 🌍 Locale-aware time labels and right-to-left layouts
- ♿ Tappable rows and cells exposed to screen readers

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

### Multi-Day View, drag and drop, all-day events

```dart
CalendarDayView.multiDay<Meeting>(
  numberOfDays: 7,
  config: MultiColumnDayViewConfig(
    currentDate: monday,
    dragSnapMinutes: 15,
  ),
  events: events,
  itemBuilder: (context, constraints, event, column, totalColumns) => EventTile(event, constraints),
  // Long-press an event to move it (also to another day), drag its bottom edge to resize.
  onEventChanged: (event, start, end) => setState(() => replace(event, event.copyWith(start: start, end: end))),
  // Long-press empty space and drag to select a range.
  onRangeSelected: (start, end) => createEvent(start, end),
  allDayEvents: holidays,
  allDayItemBuilder: (context, constraints, event) => AllDayBar(event),
);
```

`CalendarDayView.multiColumn` takes the same `onEventChanged`, `onRangeSelected` and `allDayEvents` options for a single day.

### Swipe between days, scroll to a time

```dart
final pages = DayPageController(initialDate: DateTime.now());
final scroll = ScrollController();

DayPageView(
  controller: pages,
  onDateChanged: (date) => setState(() => title = date),
  dayBuilder: (context, date) => CalendarDayView.multiColumn(
    config: MultiColumnDayViewConfig(currentDate: date, controller: scroll),
    events: eventsOn(date),
    itemBuilder: ...,
  ),
);

pages.nextDay();
scroll.animateToTime(config, const TimeOfDay(hour: 12, minute: 0));
```

### Category Day View

Perfect for displaying events across multiple categories (e.g., meeting rooms, resources).

```dart
CalendarDayView.category(
  config: CategoryDayViewConfig(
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
  itemBuilder: (context, constraints, category, _, event) => YourEventWidget(),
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
  itemBuilder: (context, constraints, itemIndex, event) => YourEventWidget(),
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
  itemBuilder: (context, event) => YourEventWidget(),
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

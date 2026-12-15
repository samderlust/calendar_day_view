## 7.0.0-beta.3

- Allow `two_dimensional_scrollables` 0.4 and 0.5 (was `^0.3.3`); 0.3.3 and later 0.3.x still work.

## 7.0.0-beta.2

- README screenshots now load on pub.dev.

## 7.0.0-beta.1

API cleanup, the long-requested category row span (#20), drag and drop, a multi-day view, day paging, locale/RTL support and accessibility. Most renames migrate automatically with `dart fix --apply`.

### Breaking changes

- [BREAKING] rename `DavViewConfig` → `DayViewConfig` and `CategoryDavViewConfig` → `CategoryDayViewConfig`. The old names remain as deprecated typedefs until 8.0.0.
- [BREAKING] builder parameters are now a required `itemBuilder` in every factory: `overflow(overflowItemBuilder:)`, `eventOnly(eventDayViewItemBuilder:)`, `category(eventBuilder:)` and `categoryOverflow(eventBuilder:)` are renamed (`dart fix` migrates them).
- [BREAKING] `CategoryDayViewEventBuilder` now receives `BuildContext` first: `(context, constraints, category, time, event)`. `dart fix` renames the parameter but cannot change your function: add `context` at the front by hand.
- [BREAKING] concrete view widgets (`OverFlowCalendarDayView`, `CategoryDayView`, `CategoryOverflowDayView`, `InRowCalendarDayView`, `EventCalendarDayView`, `MultiColumnCalendarDayView`, `InRowEventRowWidget`) are no longer exported. Build views with the `CalendarDayView.*()` factories.
- [BREAKING] `DayViewConfig.time12` is now `bool?` and defaults to `null`: default labels follow the app locale and the device 24-hour setting (e.g. `7:00 AM` in `en_US`). Pass `time12: true` / `false` to keep the fixed `07:00 AM` / `07:00` format.
- [BREAKING] `DayViewDecoration.timeColumnPosition` defaults to the new `TimeColumnPosition.start`, which puts the time column on the right in RTL apps. Use `TimeColumnPosition.left` to keep it on the left everywhere.
- [BREAKING] remove `OverflowTimeRowWidget` (deprecated in 6.1.0). Customize rows with `DayViewDecoration`.
- [BREAKING] `DayEvent` is now `@immutable`; `hashCode` of `DayEvent` and `CategorizedDayEvent` uses `Object.hash`.

### New features

- add `CalendarDayView.multiDay`: several days side by side (3-day, week) sharing one time column, with day headers (`dayHeaderBuilder`) and per-day `onTimeTap`
- add drag and drop to `multiColumn` and `multiDay`: `onEventChanged` (long-press an event to move it, across days in `multiDay`; drag its bottom edge to resize) and `onRangeSelected` (long-press empty space and drag to select a range), snapped to `MultiColumnDayViewConfig.dragSnapMinutes`
- add an all-day strip to `multiColumn` and `multiDay`: `allDayEvents` + `allDayItemBuilder`, bars span the days they cover and pack into lanes (`MultiColumnDayViewConfig.allDayRowHeight`)
- add `DayPageView` + `DayPageController` to swipe between days (`jumpToDate`, `animateToDate`, `nextDay`, `previousDay`, `today`)
- add `ScrollController.animateToTime` / `jumpToTime` / `offsetForTime` to scroll a view to a time of day
- multi-column and category views lay out again only when their events or layout settings change (benchmarked with 500 events)
- `EventCategory` constructor is now `const`
- add `CategoryDayViewConfig.spanEventsAcrossRows`: the regular category view stretches an event over every row it lasts into, stopping before the next row with its own events (#20)
- add `DayViewConfig.defaultEventDuration` (category, overflow, multi-column) for events without an `end`, replacing the hardcoded 30 minutes; add `DayEvent.endOr()` / `durationInMinsOr()` and `kDefaultEventDuration`
- add `TimeColumnPosition.start` / `end` and `DayViewDecoration.resolveTimeColumnPosition()`
- tappable time rows and empty category cells are exposed to screen readers as labelled buttons
- ship `lib/fix_data.yaml` so `dart fix` migrates the renames

### Bug fixes

- events that start before `startOfDay` but end inside the visible range (e.g. crossing midnight) were dropped; overflow, multi-column and category views now draw their visible part from the top
- in-row view rows scrolled over `DayViewDecoration.header` instead of being clipped below it
- default dividers indented on the wrong side in right-to-left apps
- without `MaterialLocalizations`, default time labels ignored the device 24-hour setting
- in-row rows with `onTimeTap` merged their event tiles into the row's screen reader label; tiles now keep their own semantics
- a custom `overlapStrategy` now receives events without an `end` with one set from `defaultEventDuration`, so it lays them out like the default strategy does
- duplicate `EventCategory` ids now fail an assert in debug builds instead of silently sharing one column
- time-row taps fire on tap-up, so a long press or a scroll no longer also counts as a tap

### Migration

```dart
// 6.x
CalendarDayView.category<String>(
  config: CategoryDavViewConfig(currentDate: DateTime.now()),
  eventBuilder: (constraints, category, time, event) => Tile(event),
  ...
);
CalendarDayView.overflow<String>(overflowItemBuilder: (context, constraints, i, event) => Tile(event), ...);

// 7.x
CalendarDayView.category<String>(
  config: CategoryDayViewConfig(currentDate: DateTime.now()),
  itemBuilder: (context, constraints, category, time, event) => Tile(event),
  ...
);
CalendarDayView.overflow<String>(itemBuilder: (context, constraints, i, event) => Tile(event), ...);
```

## 6.1.0

Bug-fix and polish release. No breaking changes.

### Bug fixes

- fix the last time row being dropped: `timeList` now keeps a partial last row, so the default `07:00 → 18:59` range shows the 18:00 row (events in that hour were drawn below the grid and could not be scrolled to)
- fix in-row view rendering an event in two rows and placing events that start mid-gap in the next row; rows now hold events that start in `[row, row + timeGap)`
- fix in-row current time line: worked only when the gap stayed inside one hour, and was drawn on dates other than today
- fix `CategoryOverflowDayView` placing events at `start.minute` instead of their offset from the row start (wrong for any `timeGap` other than 60)
- fix category views without horizontal scroll: the non-overflow view divided the width by `columnsPerPage`, pushing extra categories off screen
- fix `CategoryDavViewConfig` fields that had no effect: `evenRowColor`, `oddRowColor`, `verticalDivider`, `horizontalDivider`, `showCurrentTimeLine`; `headerDecoration` now also applies to the category title cells
- fix category cells built with `emptyTileBuilder` not firing `onTimeTap`
- fix `OverFlowDayViewConfig.moreOnRowButton` being ignored
- fix overflow processing: the first event was not checked against `startOfDay`/`endOfDay`, and `cropBottomEvents` was not applied when a new row started
- fix the default current time line using a hardcoded offset: it now starts at the event column for `timeColumnPosition` left, right and none
- fix the current time line not ticking when `showCurrentTimeLine` is turned on after the first build; ticks now land on the minute boundary
- fix `decoration.timeTextColor` only working in the overflow view
- fix in-row `onTimeTap` reporting the row start instead of the tapped time rounded to 5 minutes; empty space in a row is now tappable
- fix event-only view merging events from different days that share an hour and minute
- fix `CategoryDayViewController.dispose()` disposing scroll controllers owned by the caller; tab navigation is clamped to the scroll range
- fix `CategorizedDayEvent.copyWith` returning a plain `DayEvent` (losing `categoryId`)
- fix `DayEvent.compare` never returning 0, and `DayEvent ==` being asymmetric with `CategorizedDayEvent`

### Improvements

- overflow, multi-column and category views size from their parent (`LayoutBuilder`) instead of `MediaQuery` screen width
- category views support `scrollToCurrentTime` and `physics`
- `showAllEventsInCell` also applies to `CategoryOverflowDayView`
- `InRowDayViewConfig` constructor is now `const`
- `OnTimeTap` and `CategoryDayViewTileTap` now declare a `void` return type
- shared internal current-time and time-row logic across views (less duplicated code)
- `OverflowTimeRowWidget` is deprecated (internal widget, removed in 7.0.0)
- README: refreshed badges (pub likes/points, flutter_lints style, new Buy Me a Coffee badge) and corrected v6.0.0 notes
- add regression tests for all fixes above

## 6.0.0

### New day view

- add `CalendarDayView.multiColumn()` — Google Calendar-style layout where overlapping events are placed side-by-side in columns with smart column reuse (transitively-overlapping events share the same cluster width while non-overlapping events reclaim columns).

### Visual customization: `DayViewDecoration`

- [BREAKING] introduce `DayViewDecoration` — all visual/styling properties and builders moved out of the config classes into a single reusable `decoration` field. Config classes now focus on behavior (time range, scroll, event handling); decoration handles visual customization and can be reused across view types for shared theming.
- properties on `DayViewDecoration`:
  - `timeColumnWidth`, `timeColumnPosition` (`left`, `right`, `none`) — position the time column on the left, right, or hide it entirely
  - `timeTextStyle`, `timeTextColor`, `dividerColor`, `currentTimeLineColor` — styling primitives
  - `timeLabel` builder — custom time label widget per row
  - `currentTimeLine` builder — fully custom current time line widget
  - `rowBackground` builder — custom background per time row (shade lunch break, highlight working hours, mark unavailable blocks, etc.)
  - `divider` builder — custom divider per row (dashed lines, thickness variations, hide specific dividers)
  - `header` / `footer` builders — render custom widgets above/below the scrollable time grid (date headers, legends, action bars, etc.)

### New features

- add `scrollToCurrentTime` option to auto-scroll to current time on initial render (overflow, multi-column, and in-row views)
- add `showAllEventsInCell` to `CategoryDavViewConfig` — show all events in a category cell horizontally instead of only the first
- add `emptyTileBuilder` to category views for customizing empty cells
- add `categoryTitleTextStyle` support to non-overflow `CategoryDayView`
- add `overlapStrategy` to `MultiColumnDayViewConfig<T>` — lets users provide a custom overlap layout algorithm instead of the default greedy interval coloring
- consolidate `cropBottomEvents` onto the base `DavViewConfig` so it's available to all relevant views without duplication

### Breaking changes

- [BREAKING] `DayViewDecoration` introduction — visual properties must be moved from the config into a `decoration:` field (see above)
- [BREAKING] standardize tap callback naming: `onTileTap` and `onTap` renamed to `onTimeTap` across all views
- [BREAKING] `MultiColumnDayViewConfig` is now generic: `MultiColumnDayViewConfig<T>`
- remove unused `controlBarBuilder` and `backgroundTimeTileBuilder` params from factory constructors (they were accepted but never forwarded to the underlying views)
- remove unused typedefs (`CategoryBackgroundTimeRowBuilder`, `CategoryDayViewRowBuilder`, `OverflowEventsSorter`, `CategoryDayViewHeaderTileBuilder`, `CategoryDayViewControlBarBuilder`, `CategoryBackgroundTimeTileBuilder`)

### Bug fixes

- fix `CategorizedDayEvent.operator==` to compare all fields instead of only `categoryId`
- handle null `end` in overflow views gracefully (defaults to 30 min duration instead of crashing)
- add `mounted` check in timer callbacks for `OverFlowCalendarDayView` and `InRowCalendarDayView`

### Internal refactor

- consolidate `CategoryDayView` and `CategoryOverflowDayView` into a shared internal widget
- remove unused internal widgets (`TimeAndLogoWidget`, `TimeRowBackground`, `CategoryTitleRow`, `DayViewRow`, `OverflowDayViewRow`)
- remove unused `DayViewProvider` and `DayViewState`
- replace custom `firstWhereOrNull` extension with Dart 3 built-in `.firstOrNull`
- inline `earlierThan`/`laterThan` extensions with standard `isBefore`/`isAfter`
- remove commented-out code and unused fields
- export `typedef.dart` and `column_event.dart` from the barrel file so public typedefs are accessible via the main import
- clean all analyzer warnings and lint issues

### Example app

- complete overhaul: every day view now has a Floating Action Button (tune icon) that opens a settings bottom sheet exposing all configurable options (time gap, height per min, time column position, current time line, scroll to current time, and view-specific flags)
- uses `NavigationBar` with 6 tabs (Overflow, Category Overflow, Category, In Row, Events, Multi Column)
- multi-column tab demonstrates `overlapStrategy` with 3 modes: Default, Stack, ½ Width
- category tabs: prev/next tab controls moved to a dedicated toolbar above the day view

## 5.0.0

- refactor category day view to use `two_dimensional_scrollables` for better performance and clearer code
- add `freezeCategoryTitleRow` to CategoryDavViewConfig. If true, the category titile row will be frozen when scrolling
- CategoryDayView and CategoryOverflowCalendarDayView now have `CategoryDayViewController` to control the day view
  - add `goToPreviousTab` to go to the previous tab
  - add `goToNextTab` to go to the next tab
  - add `calbliate` to calculate the width of the column and the length of the tab
- refactor overflow day view
- overflow day view now round the time to nearest 5 minutes when user tap on the time row
  - `OverFlowCalendarDayView.onTimeTap` will return hour and minute closest to the tapped time
  - this help creating event works better when user tap on the time row
- update dependencies

## 4.0.2

- added TimeLabelBuilder to DayViewConfig which allow users to customize how time label display.
- fix CategoryCalendarDayView issue where event start at minute 0 doesn't show

## 4.0.1

- fix CategoryOverflowCalendarDayView maxHeight of event issue [#25](https://github.com/samderlust/calendar_day_view/issues/25)

## 4.0.0

- optimize code where needed
- group parameters in each constructor into config class.
- introduce `CategoryDavViewConfig`, `OverFlowDayViewConfig`, `EventDayViewConfig`, `InRowDayViewConfig`
- update example
- fix InRowDayView issue

## 3.3.3

- [Fix incorrect display 12hours format](https://github.com/samderlust/calendar_day_view/issues/27) Thanks to @ArizArmeidi

## 3.3.2

- Fix bug in EventOnly Day view, where it duplicate events
- add `showHourly` in EventOnly Day view.

## 3.3.1

- add `time12` property to all dayviews. This allow to display hour in 12 hour format

## 3.3.0

- Category Overflow DayView:
  - [Breaking] `CategoryDayViewEventBuilder` now only provide not null event.
  - Added `CategoryBackgroundTimeTileBuilder` - Allow user to customize the UI of each time slot in the background. (see example)

## 3.2.0

- add option to crop bottom events in overflow day view
- hide current timeline if not in day view time range

## 3.1.1

- fix Overflow Day View padding
- fix Overflow Day View item position
- fix Category Day View layout
- fix Category Day View item size
- re-organize code base
- update example

## 3.1.0

- Provide factory constructors to create different Day Views. Reduce confusion.
- Added `CategoryOverflowCalendarDayView` where day view is divided into multiple category with fixed time slot. Events can be display overflowed into different time slot but within the same category column

## 3.0.1

dar- fix padding issue in overflow day view

## 3.0.0

- [breaking] `currentDate` is required in order to support on time click
- Change to CategoryCalendarDayView:
  - add custom header builder for category day view
  - add `allowHorizontalScroll` to allow vertical scroll to show more category, unless all categories columns will be divided to fit the screen
  - add `eventColumnWith` to customize the width of each category column, only has effect when [allowHorizontalScroll] = true
  - add `logo` The widget that will be place at top left corner tile of this day view
- empty tile builder for category day view
- fix tile height in Overflow day view.
- Support tab view for Category Day View.

## 2.0.0

- Add CategoryCalendarDayView to show event in day by categories
- fix Typedef
- provide index of the event in the event builder of Day View (this will be useful for decoration base on index).
- pump sdk version to 2.17.1

## 1.5.1

- fix example issue

## 1.5.0

- allow user to add `ScrollController`, `physic` and `primary`.
- calendar Day View now work better with Sliver (thanks @Paul-Todd).
- update example

## 1.4.1

- fix doc typo

## 1.4.0

- add onTimeTap in OverflowDayView. Allow user to tap on day view (ex: tap to create event at that time)
- fix typo in readme
- refactor code and algorithm

## 1.3.0

- refactor code of day views to use ListView.
- add indicator for more item in overflow List view row.
- update example and readme

## 1.2.0

- allow to render events rows as ListView in [OverFlowCalendarDayView].
  this can be achieve by set `renderRowAsListView = true`. This brings more flexibility to you to customize your Overflow event presentation.
- fix event height issue in [OverFlowCalendarDayView]
- refactor code base

## 1.1.4

- fix `didUpdateWidget`

## 1.1.3

- fix scale issue

## 1.1.2

- fix time line gap calculation

## 1.1.1

- fix time line issue,
- fix row height consistency

## 1.1.0

- alow to set height per minute in [InRowCalendarDayView] and [OverflowItemBuilder]
- option to show a line that indicates current hour and minute in day view
- refactor code to reflect height per minute correctly

## 1.0.2

- fix type of [OverflowItemBuilder]

## 1.0.1

- Support older sdk version

## 1.0.0

- All features are ready to use

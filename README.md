# Smokeless

A smoking cessation tracker for iOS. Counts time since quitting, logs cravings with
their triggers, and visualises resistance patterns over time.

Built with SwiftUI, SwiftData and Swift Charts under the Swift 6 language mode.

| Today | Journal | Insights | Settings |
|---|---|---|---|
| ![Today](Screenshots/today.png) | ![Journal](Screenshots/journal.png) | ![Insights](Screenshots/insights.png) | ![Settings](Screenshots/settings.png) |

---

## Requirements

| | |
|---|---|
| Deployment target | iOS 18.0 |
| Toolchain | Xcode 26.4, Swift 6.3 |
| Language mode | Swift 6 (`SWIFT_VERSION = 6.0`) |
| Default actor isolation | `MainActor` |
| Devices | iPhone |
| Dependencies | None — first-party frameworks only |

---

## Features

- **Live counter** — time since the active quit attempt, refreshed on a `TimelineView`
  cadence rather than a manually managed timer.
- **Derived statistics** — cigarettes avoided and money saved, computed from stored
  consumption preferences; never persisted separately.
- **Health milestones** — eleven checkpoints from 20 minutes to 10 years, with progress
  toward the next one.
- **Craving log** — intensity, trigger, outcome and free-text note, filterable by
  outcome through a predicate-backed query.
- **Charts** — seven-day stacked bar of daily cravings by outcome, and a ranked
  horizontal bar of triggers.
- **Multiple quit attempts** — modelled as records with history rather than a single
  stored date.

---

## Architecture

### No per-screen view models

Domain logic lives in value types that import neither SwiftUI nor SwiftData:

| Type | Responsibility |
|---|---|
| `QuitCalculator` | Elapsed time, cigarettes avoided, money saved, milestone progress |
| `CravingAggregator` | Daily and per-trigger tallies, resistance rate, mean intensity |
| `CravingDraft` | Unsaved form state and its validation |
| `ElapsedFormatter` | Duration → display string |

These are `struct`/`enum`, `Sendable`, and take `now` and `Calendar` as parameters
instead of reading the clock internally — which makes every branch reachable from a
test and keeps them usable from a widget extension.

SwiftUI views own only ephemeral UI state (`@State`); persistent state lives in
SwiftData models, and user preferences in `UserDefaults` via `@AppStorage`.

### Navigation

A single `@Observable` router holds the selected tab and one path array per tab,
injected through the environment:

```swift
@Observable
final class AppRouter {
    var selectedTab: AppTab = .today
    var todayPath: [TodayRoute] = []
    var journalPath: [JournalRoute] = []
    var insightsPath: [InsightsRoute] = []
}
```

Each tab owns a `NavigationStack` bound to its own path, so cross-tab navigation never
resets a stack. Routes are `Hashable` enums, which keeps destinations exhaustive at
compile time and makes deep links a matter of appending a value.

Because observation is key-path scoped, pushing onto `journalPath` does not invalidate
views that only read `todayPath`.

### Persistence

```
QuitAttempt ──1───N── CravingLog
   startDate            date
   endDate?             intensity
   note                 trigger      (Codable enum, stored inline)
                        resisted
                        note
```

The relationship is declared once, on the to-many side, with the inverse named
explicitly so SwiftData keeps both ends in sync:

```swift
@Relationship(deleteRule: .cascade, inverse: \CravingLog.attempt)
var cravings: [CravingLog] = []
```

Schema is derived from the model types at container construction — there is no
`.xcdatamodeld`.

### Concurrency

The project runs in Swift 6 language mode with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`,
so every type is main-actor isolated unless it opts out. Consequences that shaped the
design:

- Pure computation types are declared `nonisolated` so they can be reached from any
  isolation domain.
- Bulk inserts, deletes and aggregate reads run on a `@ModelActor` (`CravingStore`) that
  builds its own `ModelContext` internally — `ModelContainer` is `Sendable` and crosses
  the boundary, `ModelContext` is not.
- Only `Sendable` value types cross actor boundaries. `summary(since:)` returns a
  `CravingSummary` struct rather than `[CravingLog]`, because `@Model` instances are
  bound to the context that created them.

### Platform API adoption

iOS 26 tab-bar behaviour is adopted behind runtime availability checks, with a
`safeAreaInset` fallback for iOS 18–25. The branching is isolated in a `ViewModifier`
so the `TabView` is constructed once and its identity is not affected:

```swift
if #available(iOS 26.1, *) {
    content.tabBarMinimizeBehavior(.onScrollDown)
           .tabViewBottomAccessory(isEnabled: router.isAtRoot) { CravingButton(...) }
} else if #available(iOS 26.0, *) {
    …
} else {
    content.safeAreaInset(edge: .bottom) { … }
}
```

The live counter uses two `TimelineView` cadences — one second for the elapsed-time
readout, one minute for the derived money and cigarette counts — so refresh frequency
matches how fast each value actually changes.

Form validation uses typed throws, which lets the call site handle the error without a
cast:

```swift
func validate() throws(CravingDraftError)
```

---

## Project structure

```
Smokeless/
├── App/
│   ├── SigarasizApp.swift          @main, ModelContainer setup
│   └── RootView.swift              TabView, TabBarChrome, global sheet
├── Core/
│   ├── Models/                     @Model types, Codable enums, draft + sample data
│   ├── Navigation/AppRouter.swift  Tabs, routes, navigation state
│   ├── Persistence/CravingStore.swift   @ModelActor
│   ├── Preferences/StorageKey.swift     @AppStorage keys and defaults
│   ├── QuitCalculator.swift        Elapsed time, savings, milestones
│   └── CravingAggregator.swift     Chart aggregation
├── DesignSystem/
└── Features/
    ├── Today/                      Live counter, milestone progress
    ├── Journal/                    Filtered list, detail, craving form
    ├── Insights/                   Swift Charts
    └── Settings/                   Preferences, quit date, developer tools
```

---

## Testing

35 tests using **Swift Testing**, covering the layers that carry logic:

| Suite | Covers |
|---|---|
| `QuitCalculatorTests` | Elapsed time, savings, milestone unlocking, division guards |
| `CravingAggregatorTests` | Daily bucketing with empty days, ranking, tie-breaking |
| `CravingDraftTests` | Validation boundaries and typed-throws error cases |
| `RelationshipTests` | Inverse synchronisation in both directions, cascade delete |
| `CravingStoreTests` | Background actor writes, cross-context visibility |
| `ElapsedFormatterTests` | Duration formatting |

Each SwiftData suite builds its own in-memory `ModelContainer`, so tests stay isolated
and can run in parallel. Time-dependent tests inject a fixed `now` and a UTC `Calendar`
rather than reading the system clock.

```bash
xcodebuild test \
  -project "Smokeless.xcodeproj" \
  -scheme "Smokeless" \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

---

## Design notes

- **Chart forms follow the data's job.** Discrete daily counts are bars, not a line;
  seven trigger categories are ranked horizontal bars, not a pie — angle comparison is
  harder to read than length.
- **Chart colours are chosen for colour-vision deficiency.** The green/orange pairing
  used in list rows (where an icon also carries the meaning) is replaced by teal/orange
  in the stacked bar chart, where colour is the only channel. A legend is present
  whenever more than one series is drawn.
- **Invalid states are rejected at the boundary.** `QuitCalculator` clamps its inputs
  instead of trusting UI-side validation, so a widget or a migration cannot produce a
  divide-by-zero.
- **Preferences and facts are stored differently.** Cigarettes per day and pack price
  are preferences and live in `UserDefaults`; the quit date is an event with history and
  lives in `QuitAttempt`.

---

## Known limitations

- **No localisation.** UI strings are hard-coded Turkish, while system-formatted dates
  and chart axis labels follow the app language and render in English. A String Catalog
  is the fix.
- **Notifications are not implemented.** The reminder toggle stores a preference only.
- **No schema migration plan yet.** Adding a non-optional property to an existing model
  will require a `SchemaMigrationPlan`.

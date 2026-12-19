# Daily deeds

A calm iPhone app for muhasabah: log prayers and good deeds, note slips privately, and seek forgiveness. A fine-line brass lantern glows brighter as the day fills with good deeds. Slips dim it a step, never fully dark, until you tap "I sought forgiveness".

Built in SwiftUI from the Lantern designs.

## Principles

- **Hope first.** Bad deeds never get a number, and there is no good-minus-bad total. Slips only dim the light.
- **Private.** Everything is stored on the phone with SwiftData (no CloudKit, no network calls). Face ID lock, with the passcode as a backup. Nothing is shared.
- **Mature and quiet.** Ivory page, Fraunces headings, Inter body, small uppercase labels, brass as the only accent, the lantern on a dark card.

## Screens

| Screen | File |
| --- | --- |
| Today: lantern, prayers, good deeds, private slips | `DailyDeeds/Screens/TodayView.swift` |
| Reflect: tonight's light, one win, one thing to do better, close the day | `DailyDeeds/Screens/ReflectView.swift` |
| A quiet moment: note a slip, say istighfar three times, erase the note | `DailyDeeds/Screens/QuietMomentView.swift` |
| The straight path (sirat al-mustaqeem): a brass line and your trail, drifting with slips and returning with good deeds and forgiveness. Pinch for week, month or year | `DailyDeeds/Path/PathView.swift` |
| This week: a small lantern per day, prayer grid, patterns, wins | `DailyDeeds/Screens/WeekView.swift` |
| Add a deed | `DailyDeeds/Screens/AddDeedView.swift` |
| Settings: Face ID, reminders, prayer times, Ramadan and Dhul Hijjah modes, edit deeds | `DailyDeeds/Screens/SettingsView.swift` |

The lantern drawing and its animation (about 1.5 s fades, breathing glow, flickering flame) are in `DailyDeeds/Lantern/`. The brightness rules are in `LanternLight.swift`: each unforgiven slip dims by 25%, with a floor of 30%.

## Running it

Requires Xcode 16 or later and iOS 17 or later. Open `DailyDeeds.xcodeproj`, pick your team under Signing & Capabilities, and run. The project uses a synced folder, so any file added under `DailyDeeds/` is picked up automatically.

## Not done yet

- **Prayer times** are set by hand in Settings (rough times for reminders). Calculating them from location is the obvious next step.
- **Sources** for each deed (ayah or hadith) are left empty on purpose until they've been gathered and checked.
- **App icon** is not drawn yet.
- No tests yet. `LanternLight` and `DeedStore` are pure and are the first things to cover.
- Linking with the Qada app (from the brainstorm) is not started.

## Fonts

Fraunces and Inter are bundled under the SIL Open Font License (`DailyDeeds/Resources/Fonts/`). Fraunces is shipped as static Regular and Italic cuts made from the variable font.

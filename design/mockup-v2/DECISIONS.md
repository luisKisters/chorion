# Chorion v2 decisions
Mockup: `design/mockup-v2/index.html`. The picker shows the same state. It replaces the first mockup (`index.html` in the repo root).

## Brief
- The user's words: "rn the ui is dogshit imo its unclear i wanna have lists of things like i can do and nice stats as well".
- Scope: lists, statistics (with one chore over time) and the running timer. The Live Activity stays.
- All chores, times and dates are invented.

## Round 1 (open)
Nothing is locked. The first option is the recommendation.

| Element | Options |
| --- | --- |
| What your lists look like | **Several lists, open below each other** / tiles / one to-do list / by free time |
| How a list says what needs doing | **How long ago** / your rhythm / nothing |
| The running timer | **The whole screen drains** / a disc that gets smaller / ring (as today) |
| Which time counts down | **Usual time (middle of the last 5)** / last time (as today) / best time |
| When a chore is finished | **Show the result, then ask** / start the next one after 5 seconds / back to the list |
| Top of the statistics | **Your time per day** / where your time goes / on which days |
| How long each chore really takes | **Usual time with a line of the last 10 times** / fastest to slowest / bars |

## Changed without a decision
- Words: "Handgriff" is now "Aufgabe" (chore). "Run" is gone: you start one chore or a whole list.
- One chore can start alone. Today a run always contains all chores.
- Lists replace the fixed categories "Aufräumen", "Putzen" and "Kürzen".
- Rows show rounded minutes. Exact seconds are only in the timer and in the history of a chore.
- Over time reads "+1:20". Today it reads "−01:20".
- Greys are neutral. Mint means running or done. Red-orange means over time or overdue.
- While a timer runs, a small bar above the tabs keeps it in reach.

## What each pick needs in the app
- History per chore, the usual time and all statistics come from `records`, which already exist.
- `records` store the chore name, not its ID. New records need the ID, so a renamed chore keeps its history.
- Named lists, one chore alone, and "Your rhythm" need new fields in `Store`.
- The floating tab bar and the bar above it are the iOS 26 look. On iOS 17 the system draws its own tab bar.

## Sources
- `base/`: the app today, from the iPhone 17 simulator (iOS 26.3) with the app's own demo data.
- Icons are SF Symbols, exported as masks for this mockup. The status bar comes from the same simulator. The phone has no drawn frame.
- Guidance: designr, tasteskill (general rules only) and product-design-rules. System font, SF Symbols and native controls replace its web fonts, icon sets and web kits.

## Alignment check
Press G (or "Alignment guides" in the picker). 19 states checked (every scene, and every option that changes the layout): no red box, nothing outside the screen, no name cut off.

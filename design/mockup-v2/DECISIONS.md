# Chorion v2 decisions
Mockup: `design/mockup-v2/index.html`. The picker shows the same state. It replaces the first mockup (`index.html` in the repo root).

## Brief
- The user's words: "rn the ui is dogshit imo its unclear i wanna have lists of things like i can do and nice stats as well".
- Scope: lists, statistics (with one chore over time) and the running timer. The Live Activity stays.
- All chores, times and dates are invented.

## Locked in round 1
| Element | Pick |
| --- | --- |
| What your lists look like | Several lists as tiles |
| How a list says what needs doing | Your rhythm: "heute dran", "2 Tage überfällig" |
| The running timer | The whole screen drains |
| Which time counts down | Usual time (middle of the last 5) |
| When a chore is finished | In a list: straight into the next one. One chore alone: result first |
| Top of the statistics | Your time per day |
| How long each chore really takes | Usual time with a line of the last 10 times |

"When a chore is finished" combines two answers. The picks text said "Show the result, then ask for the next one". The message said "wenn eine Aufgabe fertig ist, eine von mehreren [...] Dann soll es direkt in die nächste reingehen". So the message rules in a list, and the picks text rules for one chore alone.

## Round 2 (open)
The first option is the recommendation.

| Element | Feedback | Options |
| --- | --- | --- |
| Where you see your time when the next chore starts at once | "Dann soll es direkt in die nächste reingehen" | **A short note in the next timer** / the result fills the screen for 2 seconds / only at the end of the list |
| When the stopwatch becomes a countdown | "when there isnt enough data i think there should be just a stopwatch basically" | **After 3 times** / after the first time (as today) / after 5 times |
| Where you set the rhythm of a chore | "das der rythumus erst hier definiert wird ergibt null sinn das muss früher kommen" | **For each new chore** / once per list / suggested from the name |
| When a temporary list is finished | "ich will auch, dass eine Liste temporär sein kann" | **It goes away on its own** / the app asks / it stays until a day you choose |

## Changed without a decision
Round 2:
- The page of a chore shows the rhythm but no longer sets it. "Bearbeiten" in its menu changes it.
- A list has a menu with "Liste bearbeiten" and "Liste löschen". The switch "Temporär" is in the form of a list, so an existing list can become temporary too.
- Chores in a temporary list have no rhythm. They are not in "Zuerst dran" and not in "So lange dauert es wirklich". Their minutes count in the time per day.
- The stopwatch is black and only counts up. It says when the countdown starts.
- The lock screen shows the position in the list, for example "Küche, 2 von 6".

Round 1:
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
- Named lists, one chore alone, the rhythm, and temporary lists need new fields in `Store`.
- The floating tab bar and the bar above it are the iOS 26 look. On iOS 17 the system draws its own tab bar.

## Sources
- `base/`: the app today, from the iPhone 17 simulator (iOS 26.3) with the app's own demo data.
- Icons are SF Symbols, exported as masks for this mockup. The status bar comes from the same simulator. The phone has no drawn frame.
- Guidance: designr, tasteskill (general rules only) and product-design-rules. System font, SF Symbols and native controls replace its web fonts, icon sets and web kits.

## Alignment check
Press G (or "Alignment guides" in the picker). Round 2: 30 states checked (every scene, and every option that changes the layout). No red box, nothing outside the screen. One long list name is shortened, only in the replaced option "open below each other".

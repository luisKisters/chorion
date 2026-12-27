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

## Locked in round 2
| Element | Pick |
| --- | --- |
| Where you see your time when the next chore starts at once | A short note in the next timer, with "Zurück" |
| When the stopwatch becomes a countdown | After 3 times |
| Where you set the rhythm of a chore | For each new chore |
| When a temporary list is finished | It goes away on its own |

## Round 3 (open)
The first option is the recommendation.

| Element | Feedback | Options |
| --- | --- | --- |
| How you set the rhythm | "Den Rhythmus, [...] Die Buttons sind richtig scheiße, die können deutlich schöner sein" | **A scale you drag** / one line with a menu / a switch and two wheels |
| How your own order works in a list | "man kann gerade, glaube ich, nicht Aufgaben reordern" | **Due chores on top, your order inside** / only your order / by rhythm until you drag |
| How you put a chore off | "dass man das quasi dann skippt, wenn was eigentlich dran ist und snoost" | **Swipe to the left** / tap on "heute dran" / only on the page of the chore |
| What a chore says when you did not do it in time | "das wird überfällig, ich weiß nicht, ob ich das gut finde" | **It stays "heute dran"** / "seit 2 Tagen dran" / "2 Tage überfällig" with a red dot |

The last one reopens a part of the round 1 pick "Your rhythm", because the user asked for it. The rhythm itself stays.

## Changed without a decision
Round 3:
- "+" on the Lists page makes a list. "+" in a list makes a chore. The switch "Aufgabe / Liste" is gone.
- The form for a chore and a list is new: the name is the title, and the list is one small line below it.
- A chore can be "Einmalig". It is done once and does not come back.
- "Fertig" is below "Für nächstes Mal behalten". The same rule now holds everywhere: the main button is always the lowest one ("Starten" is below "Zur Liste" and "Nicht heute").
- "Nicht heute" is on the page of a chore in every option. Putting off shows a note with "Zurück".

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
- Named lists, one chore alone, the rhythm, the order, putting off (a date per chore) and temporary lists need new fields in `Store`.
- The floating tab bar and the bar above it are the iOS 26 look. On iOS 17 the system draws its own tab bar.

## Sources
- `base/`: the app today, from the iPhone 17 simulator (iOS 26.3) with the app's own demo data.
- Icons are SF Symbols, exported as masks for this mockup. The status bar comes from the same simulator. The phone has no drawn frame.
- Guidance: designr, tasteskill (general rules only) and product-design-rules. System font, SF Symbols and native controls replace its web fonts, icon sets and web kits.

## Alignment check
Press G (or "Alignment guides" in the picker). Round 3: 38 states checked (every scene, and every option that changes the layout). No red box. Outside the screen: only the part of a row that you swiped away. One long list name is shortened, only in the replaced option "open below each other".

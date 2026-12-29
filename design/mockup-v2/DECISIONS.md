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
| How a list says what needs doing | Your rhythm (removed in round 4) |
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
| Where you set the rhythm of a chore | For each new chore (removed in round 4) |
| When a temporary list is finished | It goes away on its own |

## Round 4: no rhythm (nothing open)
Feedback: "ich würde Recurring einfach generell rausmachen [...] es soll clean und simpel sein. Ganz ehrlich, man macht das halt, wenn man es macht und die Stats sind cool so."

So the rhythm is gone, and with it everything that existed only because of it:

| Element | Now |
| --- | --- |
| How a list says what needs doing (round 1) | It does not. A row has the name, the usual time and play |
| Where you set the rhythm of a chore (round 2) | Removed. A new chore needs only a name. The list is one small line |
| The 4 open decisions of round 3 (set the rhythm, order, put off, not done in time) | Removed. A list always keeps your own order: drag to move |
| "Zuerst dran" on the Lists page | Removed. The page has the tiles and what you finished today |

A chore stays in its list. When you did it, it is under "Heute erledigt" until the end of the day, and the next day it is open again. Things you do only once go into a temporary list. The page of a chore says "Zuletzt vor 6 Tagen".

## Changed without a decision
Round 3 (what is still in):
- "+" on the Lists page makes a list. "+" in a list makes a chore. The switch "Aufgabe / Liste" is gone.
- The form for a chore and a list is new: the name is the title, and the list is one small line below it.
- "Fertig" is below "Für nächstes Mal behalten". The same rule now holds everywhere: the main button is always the lowest one ("Starten" is below "Zur Liste").
- You drag a chore to move it in its list. On the iPhone you hold it first.

Round 2:
- A list has a menu with "Liste bearbeiten" and "Liste löschen". The switch "Temporär" is in the form of a list, so an existing list can become temporary too.
- Chores in a temporary list are not in "So lange dauert es wirklich". Their minutes count in the time per day.
- The stopwatch is black and only counts up. It says when the countdown starts.
- The lock screen shows the position in the list, for example "Küche, 2 von 6".

Round 1:
- Words: "Handgriff" is now "Aufgabe" (chore). "Run" is gone: you start one chore or a whole list.
- One chore can start alone. Today a run always contains all chores.
- Lists replace the fixed categories "Aufräumen", "Putzen" and "Kürzen".
- Rows show rounded minutes. Exact seconds are only in the timer and in the history of a chore.
- Over time reads "+1:20". Today it reads "−01:20".
- Greys are neutral. Mint means running or done. Red-orange means over time.
- While a timer runs, a small bar above the tabs keeps it in reach.

## The app
Built in SwiftUI from this mockup (`Chorion/`). Tokens are in `Shared/Palette.swift`. `-demo -scene <name>` opens a mockup scene with the invented data (debug builds only), and `UITests/ScreenTests.swift` takes a picture of each one.

- Old data comes along: a category becomes a list, a task becomes a chore, and measured times keep their date. The old file stays on the phone unchanged. The invented run that the first version came with is left out.
- New data is in `chorion-2.json`: lists, chores, one entry per measured time (with the ID of the chore, so a renamed chore keeps its history) and the running timer.
- Differences from the mockup:
  - The side margin is 16 pt, not 20 pt, so tiles and buttons share the edge of the system title.
  - Back, "…" and "+" are the system buttons, also the tab bar and the switch.
  - If you start a chore while another timer runs, the app asks first: save the time and change, or change without a time.
  - Deleting a list or a chore asks first. Your times stay in the statistics.
  - The Live Activity shows the result of the last chore for one minute, without buttons.

## Sources
- `base/`: the app today, from the iPhone 17 simulator (iOS 26.3) with the app's own demo data.
- Icons are SF Symbols, exported as masks for this mockup. The status bar comes from the same simulator. The phone has no drawn frame.
- Guidance: designr, tasteskill (general rules only) and product-design-rules. System font, SF Symbols and native controls replace its web fonts, icon sets and web kits.

## Alignment check
Press G (or "Alignment guides" in the picker). Round 4: 26 states checked (every scene, and every option that changes the layout). No red box, nothing outside the screen. One long list name is shortened, only in the replaced option "open below each other".

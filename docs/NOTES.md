# Disorder - Quest Log: notes

## Agreed (user, 2026-12-23)

The problem: the game's log groups quests by where they come from, so a region's heading says little about how many
quests are there. Finding things inside a zone is fine; knowing which zone to go to next, or to turn in, isn't.

- A movable window that opens and closes with the map. Regions with counts, the current one first, then most quests.
- Finished quests first in a region, marked as turn-ins. Clicking a quest focuses it and shows its region.
- Quests with no place stay under their log header. A quest with several places holds still while the map is browsed.
- Blizzard's log beside the map is hidden.
- Dungeon quests go under their dungeon with "(Dungeon)" on the right (user, 0.4.0). By entrance, the game split
  Blackrock Depths between Burning Steppes and Searing Gorge. The Love Potion goes there too: it's handed in inside.
- It must work with OpenMap, which the user keeps for seeing quests in other zones.
- Dropped: a panel that shows a quest's text when its pin is clicked. That was a second problem, not the main one.

Looks (user, 2026-12-23, after 0.1.0): like Blizzard's log, with its level of detail. A window of our own made from its
templates, since filling Blizzard's isn't safe. The user said it looks really
good in game (0.2.0) and asked for the search and the total count (0.3.0). Left out for now: the right-click menu to
share or abandon.

## How it works

From Blizzard's source (Gethe/wow-ui-source, branch `forever`), OpenMap 0.8.19.2's source, and the Quests probe in
`../disorder-probe` (`docs/NOTES.md` there has the data). Not all seen in game.

- A quest's place is `GetQuestUiMapID(id, true)`, which skips stops on the way, walked up to its zone.
- That answer depends on the map being looked at when a quest has several places. So it's kept until an objective or
  the quest is finished, then read at once and again after 3 seconds, in case the game moves it a moment later.
- A dungeon's or raid's quest is known by its tag, and its region's name is its log header. When finished it moves to the
  zone the game gives, unless its point there is within 0.02 of a dungeon entrance: then it's handed in inside. The 0.02
  is a guess, unseen in game.
- A quest's text (user, 0.5.0) is `Page.lua`, over the list. Blizzard's `QuestInfo_Display` isn't called: its frame is
  shared with the map and quest givers. All reward calls take the quest's ID, so the game's selected quest isn't changed.
  Not shown: honor, title, skill and reputation rewards, and items to choose from that are currencies.
- Upgrade icons (user, 0.5.0) come from `ForeverLevelingBiS_API`: `GetSpecLines` and `GetGain`, with its own rule from
  its `QuestWindow.lua`. Its marks alternate an arrow and the spec's icon; ours is the icon, still. Its settings for
  quest marks and off specs aren't in the API, so ours ignore them. It has quest reward data of its own; we use the
  game's.
- Blizzard's log is hidden with its own setting, the CVar `questLogOpen`, set to 0 at login. Its frames aren't touched.
  Its key ignores the setting, so an override binding makes it run `TOGGLEWORLDMAP` (user, 0.7.0). The map's arrow, the
  micro menu's button and a click on a quest in the tracker still open the log; ours hides while it's open (user, 0.6.1:
  never both). `/reload` sets the arrow's setting back.
- The look: `DefaultPanelTemplate`, `ScrollFrameTemplate`, `QuestLogBorderFrameTemplate`, `ListHeader*Template`,
  `QuestLogTitleTemplate` with its scripts replaced, `QuestLogObjectiveTemplate`. Not `POIButtonTemplate`: its style
  comes from `QuestCache`, which the map reads too, so the round icons are drawn from the same art. Spacing is from
  `QuestLogQuests_AddQuestButton`.
- Rearranging Blizzard's own list isn't an option: the code that builds it is local to its file, and changing the map
  from an addon gets its pins blocked in combat.
- With OpenMap: `OpenMapAPI.WorldFromMap` and `ShowWorld`, its public calls for other addons. The zoom fits the whole
  zone, like Blizzard's log (user, 0.3.1; it was a fixed 6). OpenMap's own `FitZoom` isn't public, so it's worked out. Without it:
  `C_Map.OpenWorldMap`, which Questie doesn't call in combat, so neither do we.
- Clicking a pin scrolls the list to its quest (user, 0.6.0), by a hook on `C_SuperTrack.SetSuperTrackedQuestID`, so
  anything else that focuses a quest does too.
- OpenMap's pins only focus tracked quests, and in combat only once the fight ends, so `Pins.lua` focuses the quest
  itself (user, 0.8.0). It has no call for pin clicks: the quest is read off the pin under the mouse (`data.id`, and
  `questMark`, which only its quest pins have), so an OpenMap update can end it. Its setting "Highlight quest in log on
  click" also tracks the quest, which its author warns can break Blizzard's tracker. Zoomed in on a zone the pins are
  Blizzard's, which track and focus any quest.
- Clicking a quest never tracks it; only the tick does, out of combat: `AddQuestWatch` from an addon runs Blizzard's tracker as the addon (OpenMap's comments),
  and Disorder - Quest Tracker would take it for a pin.

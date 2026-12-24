# Disorder - Quest Log: TODO

As of v0.8.0, 2026-12-23. Confirmed in game with OpenMap on, up to 0.4.0: the look, search, count, zone-fit zoom, dungeon regions and labels. Clicking quests in the list works in combat (user, 0.5.0).

## Backlog

- The area's name for a quest (user, 2026-12-23: backlog), such as the village in Felwood for Deadwood of the North.
  The region stays the zone. My suggestion was the hover tooltip. `C_MapExplorationInfo.GetExploredAreaIDsAtPosition` at
  the quest's point, then `C_Map.GetAreaInfo`, as Blizzard's `MapUtil.FindBestAreaNameAtMouse`: explored areas only.

## Proposed, not agreed

- A glow of our own on the map while hovering a quest. OpenMap's `GetView`, `WorldFromMap` and `MapFromWorld` should
  place it. Not Blizzard's highlight: it writes to `POIButtonHighlightManager`, which the map's pins read.

## To see in game

- Clicking a pin: the list scrolls to its quest, unfolding its region. OpenMap's too, for a quest that isn't tracked, and
  in combat. That dragging the map by a pin doesn't focus it.
- L: opens the map with our window, in combat too.
- The map's arrow: only Blizzard's log shows, and ours returns when it closes.
- The quest text page: look, rewards, tooltips, and in combat.
- Upgrade icons matching those on Blizzard's log.
- That closing the map ends the search.
- The Love Potion staying under Blackrock Depths once finished.
- Where the window opens with OpenMap, and when the map fills the screen.
- Clicking a quest: in this zone, in another. That it focuses a quest that isn't tracked.
- A finished quest moving to the region where it's handed in.
- Any blocked actions. The Quests probe logs them.

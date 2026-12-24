# Disorder - Quest Log

A World of Warcraft: Forever addon that lists your quests by the region they send you to, instead of where you picked
them up.

## Installing

Put this folder in the game's `Interface/AddOns` as `Disorder_QuestLog`. It's listed under **Disorder** in the addon
list.

## Using it

The window opens and closes with the map, against its right edge. Drag it by its title to put it elsewhere, and back to
the edge to attach it again.

- The region you're in comes first, then the ones with the most quests. Click a region to fold it.
- Finished quests come first in their region, with a **?** and where to take them. The others list what's left to do.
- The box at the top searches titles, summaries and objectives. Beside it is how many quests you have.
- Right-click a quest to read its text and see its rewards. **Back** returns to the list.
- With Forever Leveling BiS, an icon after a title or on a reward means it's an upgrade for that spec of yours.
- The tick on the right tracks a quest. It can't be changed in combat.
- Click a quest to focus it and see where it is on the map. This works with OpenMap too.
- Click a quest's pin on the map to focus it and scroll the list to it. This works with OpenMap too.
- Dungeon and raid quests are listed under their dungeon, and labelled, until they're to be handed in outside it.
- Quests the game gives no place stay under their usual heading.

The game's own quest log no longer opens beside the map. Its key, L by default, opens the map with this
window instead. The arrow on the corner of the map still opens the game's own, and this window steps aside until it
closes. That's where to share or abandon a quest.
If you remove this addon, use the arrow on the corner of the map to bring it back.

## Working on it

`docs/NOTES.md` has the design, `docs/TODO.md` what's next. There's no build step. After a change:

```sh
sh dev/check_globals.sh
lua dev/log_check.lua
```

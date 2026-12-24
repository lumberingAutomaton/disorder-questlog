# Disorder - Quest Log

A WoW: Forever addon: your quests by the region they send you to, in a window beside the map. Lua, no build step: the
game loads this folder as `Interface/AddOns/Disorder_QuestLog`. One of the Disorder family;
`../disorder-itemmanager-docs` has the fuller docs on how we work (`WORKING.md`), which apply here too.

## Read first

- `README.md`: what it does, for players. Keep it current when features change.
- `docs/NOTES.md`: the design and what the game does.
- `docs/TODO.md`: what's next and still open.

## Checks

Run from this folder after every change: `sh dev/check_globals.sh`, `lua dev/log_check.lua`.

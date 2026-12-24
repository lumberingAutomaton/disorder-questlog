#!/bin/sh
# Fail if any addon file reads or writes a global that isn't a known WoW API, Lua library or the addon's own.
# Catches a local declared below the function that uses it. Usage: sh dev/check_globals.sh (from the addon folder).
# Add new legitimate names to ALLOWED.
ALLOWED="GetMouseFoci GetCursorPosition IsModifierKeyDown type GetBindingKey SetOverrideBinding ClearOverrideBindings hooksecurefunc ipairs pairs math table CreateFrame UIParent C_Timer InCombatLockdown C_QuestLog C_Map C_SuperTrack
GetQuestUiMapID GetRealZoneText Enum EventUtil SetCVar WorldMapFrame wipe PlaySound SOUNDKIT GameTooltip GetDifficultyColor
C_PlayerInfo QUEST_OBJECTIVE_HIGHLIGHT_FONT_COLOR QUEST_OBJECTIVE_FONT_COLOR QUEST_WATCH_QUEST_READY QUEST_DASH GetMoney
GetMoneyString GetQuestLogCompletionText GetQuestLogQuestText GetNumQuestLeaderBoards GetQuestLogLeaderBoard OpenMapAPI C_EncounterJournal IsInInstance select
PARENS_TEMPLATE CALENDAR_TYPE_DUNGEON RAID ForeverLevelingBiS_API
C_Item GetNumQuestLogChoices GetNumQuestLogRewards GetQuestLogChoiceInfo GetQuestLogRewardInfo GetQuestLogRewardXP
GetQuestLogRewardMoney GetQuestLogItemLink C_QuestInfoSystem C_SpellBook GameTooltip_ShowCompareItem IsModifiedClick
HandleModifiedItemClick SetItemButtonQuality BreakUpLargeNumbers REWARD_ITEMS_ONLY REWARD_ITEMS REWARD_CHOICES REWARD_SPELL
QUEST_DESCRIPTION REQUIRED_MONEY REWARDS BACK COMPLETE
Constants QUEST_LOG_COUNT_TEMPLATE RED_FONT_COLOR_CODE SEARCH_QUEST_LOG Disorder_QuestLogCharDB"
status=0
for f in *.lua; do
	luac -p "$f" || { status=1; continue; }
	for name in $(luac -p -l "$f" | grep -E '(GET|SET)TABUP.*_ENV' | grep -oE '"[A-Za-z_][A-Za-z_0-9]*"' | tr -d '"' | sort -u); do
		case " $(echo $ALLOWED) " in
			*" $name "*) ;;
			*) echo "$f: unexpected global '$name'"; status=1 ;;
		esac
	done
done
[ $status -eq 0 ] && echo "globals OK"
exit $status

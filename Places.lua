-- Places: which region each quest sends you to next, and the list of regions.

local _, ns = ...

-- After an objective or the quest is finished, the game may take a moment to move it: read it again after this.
local SETTLE_SECONDS = 3
local AT_ENTRANCE = 0.02 -- of a map's width and height

local places = {} -- questID -> { state, mapID }

-- Walk up from a subzone's map to its zone.
local function zoneOf(mapID)
	for _ = 1, 10 do
		local info = mapID and mapID ~= 0 and C_Map.GetMapInfo(mapID)
		if not info then
			return nil
		end
		if info.mapType <= Enum.UIMapType.Zone or not info.parentMapID or info.parentMapID == 0 then
			return mapID, info.name
		end
		mapID = info.parentMapID
	end
end

local function isFinished(questID)
	return (C_QuestLog.ReadyForTurnIn(questID) or C_QuestLog.IsComplete(questID)) and true or false
end

-- What's done of a quest: the objectives finished so far, and the quest itself.
local function stateOf(questID)
	local parts = { isFinished(questID) and "done" or "open" }
	for _, objective in ipairs(C_QuestLog.GetQuestObjectives(questID) or {}) do
		parts[#parts + 1] = objective.finished and "1" or "0"
	end
	return table.concat(parts)
end

-- A quest with several places is given a different one depending on the map being looked at. So its place is kept
-- until something in it is finished, or it would jump between regions while the map is browsed.
local function placeOf(questID)
	local state = stateOf(questID)
	local place = places[questID]
	if not place then
		place = { state = state }
		places[questID] = place
	elseif place.state ~= state then
		place.state, place.mapID = state, nil
		C_Timer.After(SETTLE_SECONDS, function()
			place.mapID = nil
			ns.RefreshSoon()
		end)
	end
	if not place.mapID then
		-- true: where the quest ends up, not a boat or portal on the way
		local mapID = GetQuestUiMapID(questID, true)
		place.mapID = mapID and mapID ~= 0 and mapID or nil
	end
	return place.mapID
end

-- "(Dungeon)" or "(Raid)", as the game's log has it, or nil.
local function tagOf(questID)
	local info = C_QuestLog.GetQuestTagInfo(questID)
	local tag = info and info.tagID
	if tag == Enum.QuestTag.Dungeon then
		return PARENS_TEMPLATE:format(CALENDAR_TYPE_DUNGEON)
	elseif tag == Enum.QuestTag.Raid then
		return PARENS_TEMPLATE:format(RAID)
	end
end

-- Whether a quest's point on a map is a dungeon's entrance, which is what the game gives for anything inside.
local function isAtEntrance(questID, mapID)
	for _, quest in ipairs(C_QuestLog.GetQuestsOnMap(mapID) or {}) do
		if quest.questID == questID then
			for _, entrance in ipairs(C_EncounterJournal.GetDungeonEntrancesForMap(mapID) or {}) do
				local x, y = entrance.position:GetXY()
				if math.abs(x - quest.x) < AT_ENTRANCE and math.abs(y - quest.y) < AT_ENTRANCE then
					return true
				end
			end
		end
	end
	return false
end

-- Regions, each { name, quests }: the one you're in first, then those with the most quests. Finished quests come first
-- in a region, otherwise they're in quest log order. A quest the game gives no place stays under its log header, and so
-- does a dungeon's until it's to be handed in outside: the game would put it in the zone the entrance is in.
function ns.Regions()
	local regions, byName, seen, header = {}, {}, {}, nil
	for i = 1, (C_QuestLog.GetNumQuestLogEntries()) do
		local info = C_QuestLog.GetInfo(i)
		if info and info.isHeader then
			header = info.title
		elseif info and info.questID and info.questID > 0 and not info.isHidden and not info.isTask and not info.isBounty then
			local id = info.questID
			seen[id] = true
			local mapID = placeOf(id)
			local finished, tag = isFinished(id), tagOf(id)
			local _, name = zoneOf(mapID)
			if tag and header and (not finished or mapID and isAtEntrance(id, mapID)) then
				name = header
			end
			name = name or header or ""
			local region = byName[name]
			if not region then
				region = { name = name, quests = {} }
				byName[name] = region
				regions[#regions + 1] = region
			end
			region.quests[#region.quests + 1] = {
				id = id, title = info.title, level = info.difficultyLevel or info.level or 0, mapID = mapID,
				finished = finished, tag = tag, order = i, -- order: its place in the log, which the game's text calls ask for
			}
		end
	end
	for id in pairs(places) do
		if not seen[id] then
			places[id] = nil
		end
	end
	local here
	if not IsInInstance() then
		here = select(2, zoneOf(C_Map.GetBestMapForUnit("player")))
	end
	here = here or GetRealZoneText()
	for _, region in ipairs(regions) do
		table.sort(region.quests, function(a, b)
			if a.finished ~= b.finished then
				return a.finished
			end
			return a.order < b.order
		end)
	end
	table.sort(regions, function(a, b)
		if (a.name == here) ~= (b.name == here) then
			return a.name == here
		elseif #a.quests ~= #b.quests then
			return #a.quests > #b.quests
		end
		return a.name < b.name
	end)
	return regions
end

-- Show a whole map on OpenMap's, as large as fits, which is how the game's own log shows a quest's region.
-- OpenMap doesn't share its own sum for that. Zoom 1 is the whole world in view, and a zone's map is 3 by 2, which
-- gives the world's shape too.
local function showOnOpenMap(api, mapID)
	local left, top = api.WorldFromMap(mapID, 0, 0)
	local right, bottom = api.WorldFromMap(mapID, 1, 1)
	if not left or not right then
		return false
	end
	local across, down = right - left, bottom - top
	local shape = 1.5 * down / across -- the world's width for a height of 1
	local width, height = WorldMapFrame.ScrollContainer:GetSize()
	local zoom = math.min(width / (across * shape), height / down) / math.min(width / shape, height)
	return api.ShowWorld((left + right) / 2, (top + bottom) / 2, zoom)
end

-- Focus a quest and show its region on the map. OpenMap has its own call for that, which works in combat. Without it the
-- game opens the region's map, which an addon may only ask for out of combat.
function ns.ShowQuest(quest)
	C_SuperTrack.SetSuperTrackedQuestID(quest.id)
	if not quest.mapID then
		return
	end
	local api = OpenMapAPI
	if api and api.IsStitched and api.IsStitched() then
		-- A cave may have no place on OpenMap's map; its zone does.
		if showOnOpenMap(api, quest.mapID) or showOnOpenMap(api, (zoneOf(quest.mapID))) then
			return
		end
	end
	if not InCombatLockdown() then
		C_Map.OpenWorldMap(quest.mapID)
	end
end

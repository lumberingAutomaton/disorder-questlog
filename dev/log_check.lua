-- Runs the addon against a small mock of the game. Usage: lua dev/log_check.lua (from the addon folder).
local fails = 0
local function check(cond, msg) if not cond then fails = fails + 1; print("FAIL: " .. msg) end end

local W = {}
W.__index = function(_, k) return W[k] or (type(k) == "string" and k:match("^[A-Z]") and function() end) or nil end
local frames, rows = {}, {}
local function widget() return setmetatable({ shown = true, scripts = {}, events = {} }, W) end
function W:SetScript(n, f) self.scripts[n] = f end
W.HookScript = W.SetScript
function W:RegisterEvent(e) self.events[e] = true end
function W:UnregisterEvent(e) self.events[e] = nil end
function W:Show() self.shown = true end
function W:Hide() self.shown = false end
function W:SetShown(s) self.shown = s and true or false end
function W:IsShown() return self.shown end
function W:SetText(t) self.value = t end
function W:SetHeaderText(t) self.value = t end
function W:SetAtlas(a) self.atlas = a end
function W:SetHeight(h) self.height = h end
function W:SetScale(s) self.scale = s end
function W:SetClickHandler(f) self.scripts.OnClick = f end
function W:UpdateCollapsedState(c) self.folded = c end
function W:GetHeight() return 12 end
W.GetStringHeight = W.GetHeight
function W:UpdateScrollChildRect() self.measured = true end
function W:GetVerticalScroll() return self.offset or 0 end
function W:SetVerticalScroll(o) self.offset = o end
function W:GetVerticalScrollRange() return 1000 end
function hooksecurefunc(t, k, f) local old = t[k]; t[k] = function(...) old(...); f(...) end end
function W:GetFrameLevel() return 1 end
function W:GetEffectiveScale() return 1 end
function W:GetLeft() return self.left or 0 end
function W:GetTop() return self.top or 0 end
function W:GetRight() return self.right or 0 end
function W:IsMouseMotionFocus() return false end
function W:IsMaximized() return self.maximized end
function W:SetPoint(...) self.point = { ... } end
local allTexts = {}
function W:CreateFontString() local t = widget(); allTexts[#allTexts + 1] = t; return t end
function W:CreateTexture() return widget() end
function W:GetText() return self.value or "" end
function W:SetFormattedText(...) self.value = string.format(...) end
Constants = { QuestLogConsts = { MAXIMUM_NUM_QUESTS_LOG_CAN_ACCEPT = 40 } }
QUEST_LOG_COUNT_TEMPLATE, RED_FONT_COLOR_CODE, SEARCH_QUEST_LOG = "Quests: %s%d|r/%d", "|cffff2020", "Search Quest Log"
local window, box, back
local tiles = {}
function CreateFrame(_, _, _, template)
	local w = widget(); frames[#frames + 1] = w; w.template = template
	if template == "DefaultPanelTemplate" then w.TitleContainer = widget(); w.TitleContainer.TitleText = widget(); window = w end
	if template == "UIPanelButtonTemplate" then back = w end
	if template == "SmallQuestRewardItemButtonTemplate" then
		for _, k in ipairs({ "Icon", "Name", "Count" }) do w[k] = widget() end
		tiles[#tiles + 1] = w
	end
	if template == "SearchBoxTemplate" then w.Instructions = widget(); box = w end
	if template == "ScrollFrameTemplate" then w.ScrollBar = widget() end
	if template == "QuestLogObjectiveTemplate" then w.Text, w.Dash = widget(), widget() end
	if template == "ListHeaderVisualTemplate, ListHeaderCodeTemplate" then w.CollapseButton = widget(); rows[#rows + 1] = w end
	if template == "QuestLogTitleTemplate" then
		for _, k in ipairs({ "Text", "TagText", "TagTexture", "StorylineTexture", "HighlightTexture", "Checkbox" }) do w[k] = widget() end
		w.Checkbox.CheckMark = widget()
		rows[#rows + 1] = w
	end
	return w
end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function PlaySound() end
SOUNDKIT = {}
GameTooltip = widget()
local tip
function GameTooltip:SetText(t) tip = { t } end
function GameTooltip:AddLine(t) tip[#tip + 1] = t end
C_PlayerInfo = { GetContentDifficultyQuestForPlayer = function() return 2 end }
function GetDifficultyColor() return { r = 1, g = 1, b = 0 }, { r = 1, g = 1, b = 1 } end
QUEST_OBJECTIVE_FONT_COLOR = { GetRGB = function() return 1, 1, 1 end }
QUEST_OBJECTIVE_HIGHLIGHT_FONT_COLOR = QUEST_OBJECTIVE_FONT_COLOR
QUEST_WATCH_QUEST_READY, QUEST_DASH = "Ready for turn-in", "- "
function GetMoney() return 5 end
function GetMoneyString(c) return c .. "c" end
local function fire(event, arg) for _, f in ipairs(frames) do if f.events[event] then f.scripts.OnEvent(f, event, arg) end end end
local now, timers = 0, {}
function GetTime() return now end
C_Timer = { After = function(s, f) timers[#timers + 1] = { now + s, f } end }
local function wait(s)
	now = now + s
	local due, rest = {}, {}
	for _, t in ipairs(timers) do table.insert(t[1] <= now and due or rest, t) end
	timers = rest
	for _, t in ipairs(due) do t[2]() end
end
local combat = false
function InCombatLockdown() return combat end
local cvars = {}
function SetCVar(k, v) cvars[k] = v end
UIParent, WorldMapFrame = widget(), widget()
WorldMapFrame.shown = false
WorldMapFrame.QuestLog = widget()
WorldMapFrame.QuestLog.shown = false
EventUtil = { ContinueOnAddOnLoaded = function(_, f) f() end }
Enum = { QuestTag = { Dungeon = 81, Raid = 62 }, UIMapType = { Zone = 3 } }

local maps = {
	[1] = { name = "Kalimdor", mapType = 2 }, [10] = { name = "Silithus", mapType = 3, parentMapID = 1 },
	[11] = { name = "Teldrassil", mapType = 3, parentMapID = 1 }, [12] = { name = "Mount Hyjal", mapType = 3, parentMapID = 1 },
	[13] = { name = "Barkskin Burrow", mapType = 5, parentMapID = 12 }, [14] = { name = "Ashenvale", mapType = 3, parentMapID = 1 },
	[15] = { name = "Tanaris", mapType = 3, parentMapID = 1 },
}
local at, viewed = 11, 11
C_Map = {
	GetMapInfo = function(id) return maps[id] end, GetBestMapForUnit = function() return at end,
	OpenWorldMap = function(id) viewed = id end,
}
function GetRealZoneText() return "Dire Maul" end
local focus
C_SuperTrack = { GetSuperTrackedQuestID = function() return focus end, SetSuperTrackedQuestID = function(id) focus = id end }
local done, objective, places = { [2] = true, [3] = true }, {}, { [1] = 12, [2] = 10, [3] = 10, [4] = 13, [5] = 12, [6] = 0, [8] = 14 }
local log = {
	{ isHeader = true, title = "Darnassus" }, { questID = 1, title = "Hyjal A", difficultyLevel = 57 }, { questID = 2, title = "Silithus A" },
	{ isHeader = true, title = "Moonglade" }, { questID = 3, title = "Silithus B" }, { questID = 4, title = "Burrow" },
	{ questID = 5, title = "Hyjal B" },
	{ isHeader = true, title = "Dire Maul" }, { questID = 6, title = "Lethtendris's Web" },
	{ questID = 7, title = "Hidden", isHidden = true }, { questID = 8, title = "The Love Potion" },
	{ isHeader = true, title = "Blackrock Depths" }, { questID = 9, title = "Incendius!" }, { questID = 10, title = "The Fate" },
}
function GetQuestUiMapID(id, direct)
	assert(direct == true, "stops along the way must be skipped")
	if id == 8 and not objective[8] and viewed == 15 then return 15 end
	return places[id]
end
C_QuestLog = {
	GetNumQuestLogEntries = function() return #log, 7 end, GetInfo = function(i) return log[i] end,
	IsComplete = function(id) return done[id] end, ReadyForTurnIn = function() end,
	GetQuestObjectives = function(id) return { { finished = objective[id] or false } } end,
	GetQuestsOnMap = function(m) return m == 15 and { { questID = 9, x = 0.51, y = 0.49 } } or m == 14 and { { questID = 10, x = 0.2, y = 0.3 } } or {} end,
}

local watched = { [1] = true }
C_QuestLog.GetQuestWatchType = function(id) return watched[id] and 0 or nil end
C_QuestLog.AddQuestWatch = function(id) watched[id] = true end
C_QuestLog.RemoveQuestWatch = function(id) watched[id] = nil end
C_QuestLog.IsEliteQuest = function(id) return id == 6 end
C_QuestLog.GetRequiredMoney = function(id) return id == 5 and 9 or 0 end
-- The game's text calls take the quest's place in the log.
local texts = { [2] = { { "0/5 Frayed Wire", false }, { "5/5 Metal Scrap", true } } }
function GetNumQuestLeaderBoards(i) return #(texts[i] or {}) end
function GetQuestLogLeaderBoard(n, i) return texts[i][n][1], "item", texts[i][n][2] end
function GetQuestLogCompletionText(i) return i == 3 and "Return to Commander Mar'alith." or nil end
function GetQuestLogQuestText() return "Long text", "Scavenge the remains." end

C_QuestLog.GetQuestTagInfo = function(id) return (id == 9 or id == 10) and { tagID = 81 } or nil end
PARENS_TEMPLATE, CALENDAR_TYPE_DUNGEON, RAID = "(%s)", "Dungeon", "Raid"
C_EncounterJournal = { GetDungeonEntrancesForMap = function(m)
	return m == 15 and { { position = { GetXY = function() return 0.5, 0.5 end } } } or {}
end }
-- Rewards: quest 1 has a choice of two and one that always comes, quest 5 nothing.
C_QuestLog.GetLogIndexForQuestID = function(id) for i, q in ipairs(log) do if q.questID == id then return i end end end
C_QuestLog.GetTitleForQuestID = function(id) return log[C_QuestLog.GetLogIndexForQuestID(id)].title end
C_QuestLog.ShouldShowQuestRewards = function() return true end
C_QuestLog.GetQuestRewardCurrencies = function() return {} end
C_QuestInfoSystem = { GetQuestRewardSpells = function() return {} end }
C_SpellBook = {}
local requested
C_Item = { RequestLoadItemDataByID = function(id) requested = id end }
local choices, always = { [1] = { 101, 102 } }, { [1] = { 103 } }
function GetNumQuestLogChoices(id) return #(choices[id] or {}) end
function GetNumQuestLogRewards(id) return #(always[id] or {}) end
function GetQuestLogChoiceInfo(i, id) local n = choices[id][i]; return "Item " .. n, 1, 1, 2, true, n end
function GetQuestLogRewardInfo(i, id) local n = always[id][i]; return "Item " .. n, 1, 1, 2, true, n end
function GetQuestLogRewardXP(id) return id == 1 and 6200 or 0 end
function GetQuestLogRewardMoney() return 0 end
function BreakUpLargeNumbers(n) return tostring(n) end
function SetItemButtonQuality() end
REWARD_ITEMS_ONLY, REWARD_ITEMS, REWARD_CHOICES, REWARD_SPELL = "You will receive:", "You will also receive:", "Choose:", "Learn:"
QUEST_DESCRIPTION, REQUIRED_MONEY, REWARDS, BACK, COMPLETE = "Description", "Required money:", "Rewards", "Back", "Complete"
local instance = false
function IsInInstance() return instance end
places[9], places[10] = 15, 14

local ns = {}
for _, file in ipairs({ "Places.lua", "Upgrades.lua", "Page.lua", "Pins.lua", "Window.lua" }) do assert(loadfile(file))("Disorder_QuestLog", ns) end
local logKeys, bound, sets = { "L" }, {}, 0
function GetBindingKey(command) assert(command == "TOGGLEQUESTLOG"); return table.unpack(logKeys) end
function ClearOverrideBindings() assert(not combat); bound = {} end
function SetOverrideBinding(_, _, key, command)
	assert(not combat, "keys can't be set in combat")
	bound[key], sets = command, sets + 1
	fire("UPDATE_BINDINGS")
end
fire("PLAYER_LOGIN")
check(bound.L == "TOGGLEWORLDMAP", "the quest log's key opens the map")
fire("UPDATE_BINDINGS"); check(sets == 1, "once is enough")
logKeys = { "K", "SHIFT-L" }; combat = true; fire("UPDATE_BINDINGS")
check(bound.L, "in combat a new key waits")
combat = false; fire("PLAYER_REGEN_ENABLED")
check(not bound.L and bound.K and bound["SHIFT-L"], "then it's taken, and the old one let go")
check(cvars.questLogOpen == "0", "Blizzard's log is hidden by its own setting")

local function nameOf(r) return r.value or r.Text.value:gsub("^%[.-%] ", "") end
local function shown()
	local list = {}
	for _, r in ipairs(rows) do if r.shown then list[#list + 1] = r end end
	table.sort(list, function(a, b) return a.point[3] > b.point[3] end) -- by where they are down the list
	local out = {}
	for _, r in ipairs(list) do
		out[#out + 1] = nameOf(r) .. (r.count and " " .. r.count.value or r.quest.finished and " Turn in" or "")
	end
	return table.concat(out, ", ")
end
local function row(name) for _, r in ipairs(rows) do if r.shown and nameOf(r) == name then return r end end end
local function click(name) local r = row(name); r.scripts.OnClick(r) end
local function linesOf(name)
	local out = {}
	for i, l in ipairs(row(name).lines) do out[i] = l.Text.value end
	return table.concat(out, " | ")
end

WorldMapFrame.shown = true
WorldMapFrame.scripts.OnShow(WorldMapFrame)
local first = "Mount Hyjal 3, Hyjal A, Burrow, Hyjal B, Blackrock Depths 2, Incendius!, The Fate, Silithus 2, Silithus A Turn in, Silithus B Turn in, "
	.. "Ashenvale 1, The Love Potion, Dire Maul 1, Lethtendris's Web"
check(shown() == first, "regions by destination, most quests first: " .. shown())

-- One log at a time.
local blizzards = WorldMapFrame.QuestLog
blizzards.shown = true; blizzards.scripts.OnShow(blizzards)
check(not window.shown, "Blizzard's log opened, ours goes")
WorldMapFrame.scripts.OnShow(WorldMapFrame)
check(not window.shown, "and stays away if the map opens with it")
blizzards.shown = false; blizzards.scripts.OnHide(blizzards)
check(window.shown and shown() == first, "Blizzard's closed, ours is back")
WorldMapFrame.shown = false; window.shown = false; blizzards.scripts.OnHide(blizzards)
check(not window.shown, "but not when the map closed with it")
WorldMapFrame.shown = true; WorldMapFrame.scripts.OnShow(WorldMapFrame)

-- What a quest shows.
check(row("Hyjal A").Text.value == "[57] Hyjal A" and row("Lethtendris's Web").Text.value == "[0+] Lethtendris's Web", "titles have levels")
check(linesOf("Hyjal A") == "0/5 Frayed Wire", "what's left to do is listed: " .. linesOf("Hyjal A"))
check(linesOf("Hyjal B") == "5c / 9c", "money still needed is listed")
check(linesOf("Silithus A") == "Return to Commander Mar'alith." and linesOf("Silithus B") == "Ready for turn-in", "a finished quest says where to go")
check(row("Silithus A").mark.atlas == "UI-QuestIcon-TurnIn-Normal" and row("Hyjal A").mark.atlas:find("In%-Progress"), "icons")
check(row("Hyjal A").height == 8 + 12 + 6 + 12 + 3, "a quest's height is Blizzard's")
local a = row("Hyjal A"); a.scripts.OnEnter(a)
check(table.concat(tip, "/") == "Hyjal A/ /Scavenge the remains./ /- 0/5 Frayed Wire/- 5/5 Metal Scrap", "tooltip: " .. table.concat(tip, "/"))
a.scripts.OnLeave(a)

-- Tracking.
local function tick(name) local b = row(name).Checkbox; b.scripts.OnMouseUp(b, "LeftButton", true) end
check(row("Hyjal A").Checkbox.CheckMark.shown and not row("Hyjal B").Checkbox.CheckMark.shown, "tracked quests are ticked")
tick("Hyjal B"); tick("Hyjal A")
check(watched[5] and not watched[1] and row("Hyjal B").Checkbox.CheckMark.shown, "the tick can be clicked")
combat = true; tick("Hyjal B"); combat = false
check(watched[5], "but not in combat")

-- Beside the map, dragged away, and back.
check(window.point[2] == WorldMapFrame, "it starts against the map")
WorldMapFrame.right, WorldMapFrame.top = 900, 700
window.left, window.top = 300, 400; window.scripts.OnDragStop(window)
check(Disorder_QuestLogCharDB.pos.x == 300 and window.point[2] == UIParent, "dragged away, it stays there")
window.left, window.top = 910, 690; window.scripts.OnDragStop(window)
check(not Disorder_QuestLogCharDB.pos and window.point[2] == WorldMapFrame, "let go by the map's edge, it goes back")
WorldMapFrame.maximized = true; WorldMapFrame.scripts.OnSizeChanged(WorldMapFrame)
check(window.point[2] == UIParent, "a full-screen map has it on top")
WorldMapFrame.maximized = nil; WorldMapFrame.scripts.OnSizeChanged(WorldMapFrame)

-- The region you're in comes first.
at = 10; fire("ZONE_CHANGED_NEW_AREA"); wait(1)
check(shown():find("^Silithus 2"), "your region first: " .. shown())
at = nil; fire("ZONE_CHANGED_NEW_AREA"); wait(1)
check(shown():find("^Dire Maul 1"), "a dungeon without a map goes by its name: " .. shown())
at = 11

-- Looking at another map doesn't move a quest with several places; finishing something in it does.
viewed = 15; fire("QUEST_LOG_UPDATE"); wait(1)
check(shown() == first, "a quest holds still while the map is browsed: " .. shown())
done[1] = true; fire("QUEST_LOG_UPDATE"); wait(1)
places[1] = 11; wait(3); wait(1) -- the game moves it a moment later
check(shown():find("Teldrassil 1, Hyjal A Turn in", 1, true), "a finished quest moves to its turn-in: " .. shown())

-- Dungeons: one region, wherever the game puts the entrance, until a quest is handed in outside.
check(shown():find("Blackrock Depths 2, Incendius!, The Fate", 1, true), "a dungeon's quests are together: " .. shown())
check(row("Incendius!").TagText.value == "(Dungeon)" and row("Incendius!").TagText.shown and not row("Hyjal B").TagText.shown, "dungeon quests are labelled")
done[9], done[10] = true, true; fire("QUEST_LOG_UPDATE"); wait(1); wait(3); wait(1)
check(shown():find("Blackrock Depths 1, Incendius! Turn in", 1, true), "handed in inside, it stays: " .. shown())
check(shown():find("Ashenvale 2", 1, true), "handed in outside, it moves there: " .. shown())
instance = true; check(ns.Regions()[1].name == "Dire Maul", "in a dungeon, its region is first"); instance = false

-- Folding.
click("Silithus")
check(not row("Silithus A") and row("Silithus").count.value == 2 and row("Silithus").folded, "a folded region keeps its count")
click("Silithus")

-- The count and the search.
check(window.count.value == "Quests: |cffffffff7|r/40", "the count: " .. window.count.value)
local function find(text) box:SetText(text); box.scripts.OnTextChanged(box) end
local all = shown()
click("Silithus")
find("SILITHUS B"); check(shown() == "Silithus 1, Silithus B Turn in", "search looks in titles, folded regions too: " .. shown())
check(not row("Silithus").folded, "a region with a match is open")
click("Silithus"); find("")
check(row("Silithus").folded, "folds are as they were after a search")
click("Silithus"); check(shown() == all, "an emptied search shows everything: " .. shown())
find("frayed"); check(shown():find("Hyjal A") and not shown():find("Hyjal B"), "search looks in objectives: " .. shown())
find("%"); check(shown() == "", "search takes text as it's typed")
find("scavenge"); check(shown() == all, "search looks in summaries")
find("frayed")
WorldMapFrame.scripts.OnHide(WorldMapFrame); box.scripts.OnTextChanged(box); WorldMapFrame.scripts.OnShow(WorldMapFrame)
check(shown() == all, "closing the map ends the search: " .. shown())

-- A quest's text.
local function visible(list, get)
	local out = {}
	for _, w in ipairs(list) do if w.shown and get(w) then out[#out + 1] = get(w) end end
	return table.concat(out, "/")
end
local function tilesShown() return visible(tiles, function(t) return t.Name.value end) end
local function hasText(text) for _, t in ipairs(allTexts) do if t.shown and t.value == text then return true end end end
local function rightClick(name) local r = row(name); r.scripts.OnClick(r, "RightButton") end
local before = focus
rightClick("Hyjal A")
check(focus == before, "reading a quest doesn't focus it")
check(not window.bar.shown and not window.scroll.shown and hasText("Long text") and hasText("Scavenge the remains."), "a right click shows the text in place of the list")
check(hasText("Ready for turn-in"), "a finished quest says so")
done[1] = nil; ns.Refresh()
check(hasText("0/5 Frayed Wire\n|cff6666665/5 Metal Scrap (Complete)|r"), "with its objectives")
done[1] = true; ns.Refresh()
check(tilesShown() == "Item 101/Item 102/6200/Item 103", "and its rewards: " .. tilesShown())
check(hasText("Choose:") and hasText("You will also receive:"), "under Blizzard's headings")
fire("QUEST_LOG_UPDATE"); wait(1)
check(hasText("Long text") and not window.scroll.shown, "it stays while the log updates")
back.scripts.OnClick(back)
check(window.scroll.shown and window.bar.shown and shown() == all, "Back returns to the list")
rightClick("Hyjal B")
check(tilesShown() == "", "a quest without rewards shows none: " .. tilesShown())
local entry = log[7]; assert(entry.questID == 5); log[7] = { isHeader = true, title = "Moonglade" }
fire("QUEST_LOG_UPDATE"); wait(1)
check(window.scroll.shown and not row("Hyjal B"), "a quest that's gone returns to the list")
log[7] = entry; fire("QUEST_LOG_UPDATE"); wait(1)

-- Upgrades, from Forever Leveling BiS.
local gain, onChanged = {}, nil
ForeverLevelingBiS_API = {
	version = 9, UPGRADE_GAIN = 0.05, GetSpecLines = function() return { { icon = "prot" }, { icon = "holy" }, { icon = "ret" } } end,
	GetGain = function(id, line) local g = gain[id .. ":" .. line]; if g == "wait" then return nil, true end return g end,
}
local function marked(text) return text:match("|T(%a+):") end
local function changed() ns.ForgetUpgrades(); fire("QUEST_LOG_UPDATE"); wait(1) end
local function titleMark() for _, r in ipairs(rows) do if r.shown and r.quest and r.quest.id == 1 then return marked(r.Text.value) end end end
gain = { ["101:2"] = 1, ["103:3"] = 2, ["102:1"] = 0.01 }; changed()
check(titleMark() == "ret", "with nothing for the main spec, the off spec that gains most: " .. tostring(titleMark()))
gain["102:1"] = 0.5; changed()
check(titleMark() == "prot", "the main spec comes first: " .. tostring(titleMark()))
for _, r in ipairs(rows) do if r.shown and r.quest and r.quest.id == 1 then r.scripts.OnClick(r, "RightButton") break end end
check(not marked(tiles[1].Name.value) and marked(tiles[2].Name.value) == "prot", "the reward itself is marked")
back.scripts.OnClick(back)
gain = { ["101:1"] = "wait" }; changed()
check(not titleMark() and requested == 101, "an item still loading is asked for")
gain = { ["101:1"] = 1 }; fire("GET_ITEM_INFO_RECEIVED"); wait(1)
check(titleMark() == "prot", "and marked once it's here")
ForeverLevelingBiS_API = nil; changed()
check(not titleMark() and shown() == all, "without that addon there are no marks")

-- Clicking, without OpenMap and with it.
click("Silithus A")
check(focus == 2 and viewed == 10, "a click focuses the quest and opens its region")
check(row("Silithus A").HighlightTexture.shown and not row("Silithus B").HighlightTexture.shown, "the focused quest is lit")
combat = true; click("Burrow")
check(focus == 4 and viewed == 10, "in combat the game's map isn't asked for")
local gone
OpenMapAPI = {
	IsStitched = function() return true end,
	-- A square world, 2000 by 2000, with each zone 300 by 200 in it. Caves aren't on it.
	WorldFromMap = function(m, x, y)
		if m and m ~= 13 then return (m - 10) * 0.15 + x * 0.15, 0.2 + y * 0.1 end
	end,
	ShowWorld = function(u, v, z) gone = { u, v, z }; return true end,
}
WorldMapFrame.ScrollContainer = { GetSize = function() return 600, 400 end }
local function near(a, b) return math.abs(a - b) < 0.0001 end
click("Silithus A")
check(gone and near(gone[1], 0.075) and near(gone[2], 0.25) and viewed == 10, "with OpenMap, its map moves to the zone, in combat too")
check(near(gone[3], 10), "the whole zone fits: " .. gone[3]) -- 2 px a unit, where the whole world is 0.2
gone = nil; click("Burrow")
check(gone and near(gone[1], 0.375), "a cave shows its zone")
gone = nil; click("Lethtendris's Web")
check(focus == 6 and not gone, "a quest without a place is only focused")

-- OpenMap's quest pins: focused by us, tracked or not, in combat too.
local under, cursor, held = {}, 0, false
function GetMouseFoci() return under end
function GetCursorPosition() return cursor, 0 end
function IsModifierKeyDown() return held end
local function mapIcon(data, mark) return { data = data, questMark = mark, IsForbidden = function() return false end } end
local function press(icon, button, drag)
	under, focus = { icon }, nil
	fire("GLOBAL_MOUSE_DOWN", button); cursor = cursor + (drag or 0); fire("GLOBAL_MOUSE_UP", button)
	return focus
end
local questPin = mapIcon({ id = 6 }, widget())
watched[6] = nil; WorldMapFrame.shown = true
check(combat and press(questPin, "LeftButton") == 6, "a click on OpenMap's pin focuses the quest")
check(not watched[6], "without tracking it")
check(not press(questPin, "RightButton"), "a right click doesn't")
check(not press(questPin, "LeftButton", 40), "nor does dragging the map by it")
held = true; check(not press(questPin, "LeftButton"), "nor a click that places a pin"); held = false
check(not press(mapIcon({ id = 6 }), "LeftButton") and not press(mapIcon({ Id = 6 }), "LeftButton"), "nor other icons")
WorldMapFrame.shown = false; check(not press(questPin, "LeftButton"), "nor a closed map"); WorldMapFrame.shown = true

-- A pin clicked on the map: the list goes to its quest. The mock's list is 12 high.
OpenMapAPI, combat = nil, false
local list = window.scroll
local function pin(id) C_SuperTrack.SetSuperTrackedQuestID(id) end
local function inView(name) local r = row(name); return r and list.offset <= r.top and r.bottom <= list.offset + 12 or r and near(list.offset, (r.top + r.bottom - 12) / 2) end
list.offset = 0; pin(6)
check(list.offset > 0 and inView("Lethtendris's Web"), "a pin's quest is scrolled to")
list.offset = 0; pin(6)
check(inView("Lethtendris's Web"), "again when it already has the focus")
click("Silithus"); pin(2)
check(row("Silithus A") and inView("Silithus A"), "its region is unfolded")
list.offset = 0; click("Lethtendris's Web")
check(list.offset == 0, "a click in the list doesn't move it")
find("silithus"); pin(6)
check(list.offset == 0 and not row("Lethtendris's Web"), "a search is left alone")
find(""); rightClick("Hyjal B"); pin(6)
check(list.offset == 0 and not list.shown, "so is a quest's text")
back.scripts.OnClick(back)
pin(999); check(list.offset == 0, "a quest that isn't listed moves nothing")
WorldMapFrame.scripts.OnHide(WorldMapFrame); pin(6)
check(list.offset == 0, "nor does anything while the map is closed")
local calls = #timers; fire("QUEST_LOG_UPDATE")
check(#timers == calls, "nothing is read while the map is closed")

print(fails == 0 and "log OK" or fails .. " failed")
os.exit(fails == 0 and 0 or 1)

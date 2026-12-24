-- The window: Blizzard's quest log to look at, made from the same templates and art, with our regions in it. It opens
-- and closes with the map, against its right edge unless dragged away.
-- Everything here is a frame of our own. Blizzard's quest log, map and their shared data are never written to: what an
-- addon writes there gets the map's pins blocked in combat. So the round icons are drawn from their art, not made from
-- POIButtonTemplate, which fills a cache the map reads too.

local _, ns = ...

local WIDTH, HEIGHT = 338, 534 -- the height of the map's own window
local LIST_WIDTH = 304
local SNAP = 30 -- let go this close to the map's edge, it goes back against it
local QUIET_SECONDS = 0.3 -- quest events come in bursts: draw once they've settled

local frame, db, map
local headers, titles, objectives = {}, {}, {} -- frames made so far
local used -- how many of the objectives are in this drawing
local waiting
local choosing -- true while a click in the list focuses a quest
local search = "" -- what's in the search box, in lower case

local function take(list, i, kind, template)
	if not list[i] then
		list[i] = CreateFrame(kind, nil, frame.child, template)
		return list[i], true
	end
	return list[i]
end

-- Regions ----------------------------------------------------------------------------------------

local function drawHeader(i, region, y)
	local header, new = take(headers, i, "Button", "ListHeaderVisualTemplate, ListHeaderCodeTemplate")
	if new then
		header:SetSize(289, 22)
		header.count = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		header.count:SetPoint("RIGHT", header.CollapseButton, "LEFT", -4, 0)
		header:SetClickHandler(function(self)
			if search ~= "" then
				return
			end
			db.folded[self.region] = not db.folded[self.region] or nil
			ns.Refresh()
		end)
	end
	header.region = region.name
	header:SetPoint("TOPLEFT", 9, -y)
	header:SetHeaderText(region.name)
	header:UpdateCollapsedState(search == "" and db.folded[region.name] == true)
	header.count:SetText(#region.quests)
	header:Show()
	return 22
end

-- Quests -----------------------------------------------------------------------------------------

local function setColors(title, lit)
	local color, bright = GetDifficultyColor(C_PlayerInfo.GetContentDifficultyQuestForPlayer(title.quest.id))
	color = lit and bright or color
	title.Text:SetTextColor(color.r, color.g, color.b)
	title.TagText:SetTextColor(color.r, color.g, color.b)
	local text = lit and QUEST_OBJECTIVE_HIGHLIGHT_FONT_COLOR or QUEST_OBJECTIVE_FONT_COLOR
	for _, line in ipairs(title.lines) do
		line.Text:SetTextColor(text:GetRGB())
		line.Dash:SetTextColor(text:GetRGB())
	end
	title.HighlightTexture:SetShown(lit or title.focused)
end

local function completionText(quest)
	return GetQuestLogCompletionText(quest.order) or QUEST_WATCH_QUEST_READY
end

local function moneyLine(quest)
	local needed, have = C_QuestLog.GetRequiredMoney(quest.id), GetMoney()
	if needed and needed > have then
		return GetMoneyString(have) .. " / " .. GetMoneyString(needed)
	end
end

local function showTooltip(title)
	local quest = title.quest
	GameTooltip:SetOwner(title, "ANCHOR_RIGHT", 30, 0)
	GameTooltip:SetText(quest.title)
	GameTooltip:AddLine(" ")
	if quest.finished then
		GameTooltip:AddLine(completionText(quest), 1, 1, 1, true)
	else
		local _, summary = GetQuestLogQuestText(quest.order)
		GameTooltip:AddLine(summary, 1, 1, 1, true)
		GameTooltip:AddLine(" ")
		for i = 1, GetNumQuestLeaderBoards(quest.order) do
			local text, _, done = GetQuestLogLeaderBoard(i, quest.order)
			if text then
				local shade = done and 0.5 or 1
				GameTooltip:AddLine(QUEST_DASH .. text, shade, shade, shade, true)
			end
		end
		local money = moneyLine(quest)
		if money then
			GameTooltip:AddLine(QUEST_DASH .. money, 1, 1, 1)
		end
	end
	GameTooltip:Show()
end

-- Tracking redraws the game's tracker, whose quest item buttons can't be touched in combat.
local function toggleTracked(title)
	if InCombatLockdown() then
		return
	end
	local id = title.quest.id
	if C_QuestLog.GetQuestWatchType(id) ~= nil then
		C_QuestLog.RemoveQuestWatch(id)
	else
		C_QuestLog.AddQuestWatch(id)
	end
	ns.Refresh()
end

local function newTitle(title)
	title.lines = {}
	title.badge = title:CreateTexture(nil, "ARTWORK", nil, 1)
	title.badge:SetPoint("CENTER", title, "TOPLEFT", 16, -14)
	title.mark = title:CreateTexture(nil, "ARTWORK", nil, 2)
	title.mark:SetPoint("CENTER", title.badge)
	-- The template's own scripts belong to Blizzard's log.
	title:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	title:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
			GameTooltip:Hide()
			ns.OpenQuestText(self.quest)
			return
		end
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		choosing = true
		ns.ShowQuest(self.quest)
		choosing = nil
		ns.Refresh()
	end)
	title:SetScript("OnEnter", function(self)
		setColors(self, true)
		showTooltip(self)
	end)
	title:SetScript("OnLeave", function(self)
		setColors(self, false)
		GameTooltip:Hide()
	end)
	title.Checkbox:SetScript("OnMouseUp", function(_, button, inside)
		if button == "LeftButton" and inside then
			toggleTracked(title)
		end
	end)
	title.TagTexture:Hide()
	title.StorylineTexture:Hide()
	title.TagText:ClearAllPoints()
	title.TagText:SetPoint("RIGHT", title.Checkbox, "LEFT", -4, 0)
end

local function addLine(title, text, gap)
	used = used + 1
	local line = take(objectives, used, "Frame", "QuestLogObjectiveTemplate")
	local above = title.lines[#title.lines]
	line:ClearAllPoints()
	line:SetPoint("TOPLEFT", above or title.Text, "BOTTOMLEFT", 0, -gap)
	line.Text:SetText(text)
	local height = line.Text:GetStringHeight()
	line:SetHeight(height)
	line:Show()
	title.lines[#title.lines + 1] = line
	return height + gap
end

local function drawTitle(i, quest, focused, y)
	local title, new = take(titles, i, "Button", "QuestLogTitleTemplate")
	if new then
		newTitle(title)
	end
	title.quest, title.focused = quest, quest.id == focused
	wipe(title.lines)
	title:SetPoint("TOPLEFT", 4, -y)
	local upgrade = ns.QuestUpgrade(quest.id)
	title.Text:SetText("[" .. quest.level .. (C_QuestLog.IsEliteQuest(quest.id) and "+" or "") .. "] " .. quest.title
		.. (upgrade and " " .. upgrade or ""))
	title.TagText:SetText(quest.tag or "")
	title.TagText:SetShown(quest.tag ~= nil)
	title.Text:SetPoint("RIGHT", quest.tag and title.TagText or title.Checkbox, "LEFT", quest.tag and -4 or -6, 0)
	title.Checkbox.CheckMark:SetShown(C_QuestLog.GetQuestWatchType(quest.id) ~= nil)
	title.badge:SetAtlas(title.focused and "UI-QuestPoi-QuestNumber-SuperTracked" or "UI-QuestPoi-QuestNumber", true)
	if quest.finished then
		title.mark:SetAtlas("UI-QuestIcon-TurnIn-Normal", true)
	else
		title.mark:SetAtlas(title.focused and "Quest-In-Progress-Icon-Brown" or "Quest-In-Progress-Icon-yellow", true)
	end

	-- Blizzard's own spacing.
	local height = 8 + title.Text:GetHeight() + 6
	if quest.finished then
		height = height + addLine(title, completionText(quest), 3)
	else
		for n = 1, GetNumQuestLeaderBoards(quest.order) do
			local text, _, done = GetQuestLogLeaderBoard(n, quest.order)
			if text and not done then
				height = height + addLine(title, text, #title.lines == 0 and 3 or 2)
			end
		end
		local money = moneyLine(quest)
		if money then
			height = height + addLine(title, money, #title.lines == 0 and 3 or 2)
		end
	end
	title:SetHeight(height)
	title.top, title.bottom = y, y + height
	title:Show()
	setColors(title, title:IsMouseMotionFocus())
	return height
end

-- The list ---------------------------------------------------------------------------------------

local function hideFrom(list, first)
	for i = first, #list do
		list[i]:Hide()
	end
end

-- The same texts Blizzard's search looks in: the title, the summary and the objectives.
local function matches(quest)
	local function has(text)
		return text and text:lower():find(search, 1, true)
	end
	local _, summary = GetQuestLogQuestText(quest.order)
	if has(quest.title) or has(summary) then
		return true
	end
	for i = 1, GetNumQuestLeaderBoards(quest.order) do
		if has((GetQuestLogLeaderBoard(i, quest.order))) then
			return true
		end
	end
	return false
end

-- With a search, only the regions and quests that match, and nothing folded.
local function regionsToShow()
	local regions = ns.Regions()
	if search == "" then
		return regions
	end
	local found = {}
	for _, region in ipairs(regions) do
		local quests = {}
		for _, quest in ipairs(region.quests) do
			if matches(quest) then
				quests[#quests + 1] = quest
			end
		end
		if #quests > 0 then
			found[#found + 1] = { name = region.name, quests = quests }
		end
	end
	return found
end

local function drawCount()
	local _, count = C_QuestLog.GetNumQuestLogEntries()
	local most = Constants.QuestLogConsts.MAXIMUM_NUM_QUESTS_LOG_CAN_ACCEPT
	frame.count:SetFormattedText(QUEST_LOG_COUNT_TEMPLATE, count > most and RED_FONT_COLOR_CODE or "|cffffffff", count, most)
end

function ns.Refresh()
	if not frame or not frame:IsShown() then
		return
	end
	if ns.RefreshQuestText() then
		return
	end
	local focused = C_SuperTrack.GetSuperTrackedQuestID()
	local headerCount, titleCount, y = 0, 0, 8
	used = 0
	drawCount()
	for _, region in ipairs(regionsToShow()) do
		headerCount = headerCount + 1
		y = y + drawHeader(headerCount, region, y) + 2
		if search ~= "" or not db.folded[region.name] then
			for _, quest in ipairs(region.quests) do
				titleCount = titleCount + 1
				y = y + drawTitle(titleCount, quest, focused, y) - 3
			end
			y = y + 3
		end
		y = y + 4
	end
	hideFrom(headers, headerCount + 1)
	hideFrom(titles, titleCount + 1)
	hideFrom(objectives, used + 1)
	frame.child:SetHeight(y)
end

-- Scroll a quest into view, unfolding its region. A search or a quest's text being read is left alone.
local function reveal(questID)
	if not frame:IsShown() or not frame.scroll:IsShown() or search ~= "" then
		return
	end
	for _, region in ipairs(ns.Regions()) do
		for _, quest in ipairs(region.quests) do
			if quest.id == questID then
				db.folded[region.name] = nil
			end
		end
	end
	ns.Refresh()
	for _, title in ipairs(titles) do
		if title:IsShown() and title.quest.id == questID then
			local scroll = frame.scroll
			scroll:UpdateScrollChildRect() -- the list may just have grown
			local offset, view = scroll:GetVerticalScroll(), scroll:GetHeight()
			if title.top < offset or title.bottom > offset + view then
				local middle = (title.top + title.bottom - view) / 2
				scroll:SetVerticalScroll(math.max(0, math.min(middle, scroll:GetVerticalScrollRange())))
			end
			return
		end
	end
end

function ns.RefreshSoon()
	if waiting or not frame or not frame:IsShown() then
		return
	end
	waiting = true
	C_Timer.After(QUIET_SECONDS, function()
		waiting = nil
		ns.Refresh()
	end)
end

-- Where it goes ----------------------------------------------------------------------------------

local function place()
	frame:ClearAllPoints()
	if db.pos then
		frame:SetScale(1)
		frame:SetSize(WIDTH, HEIGHT)
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", db.pos.x, db.pos.y)
	elseif map:IsMaximized() then
		-- No room beside it: over its right side.
		frame:SetScale(1)
		frame:SetSize(WIDTH, HEIGHT)
		frame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -80)
	else
		frame:SetScale(map:GetEffectiveScale() / UIParent:GetEffectiveScale())
		frame:SetWidth(WIDTH)
		frame:SetPoint("TOPLEFT", map, "TOPRIGHT", 0, 0)
		frame:SetPoint("BOTTOMLEFT", map, "BOTTOMRIGHT", 0, 0)
	end
end

-- With the map, unless Blizzard's log is open beside it: one log at a time.
local function follow()
	if map:IsShown() and not map.QuestLog:IsShown() then
		place()
		frame:Show()
		ns.Refresh()
	else
		frame:Hide()
	end
end

local function dropped()
	frame:StopMovingOrSizing()
	local scale = frame:GetEffectiveScale()
	local mapScale = map:GetEffectiveScale()
	local x, y = frame:GetLeft() * scale, frame:GetTop() * scale
	local beside = not map:IsMaximized() and math.abs(x - map:GetRight() * mapScale) < SNAP
		and math.abs(y - map:GetTop() * mapScale) < SNAP
	local ui = UIParent:GetEffectiveScale()
	db.pos = not beside and { x = x / ui, y = y / ui } or nil
	place()
end

-- The search box and the quest count, side by side over the list.
local function buildTop()
	local bar = CreateFrame("Frame", nil, frame)
	bar:SetAllPoints()
	frame.bar = bar
	local box = CreateFrame("EditBox", nil, bar, "SearchBoxTemplate")
	box:SetSize(197, 20)
	box:SetPoint("TOPLEFT", 16, -27)
	box:SetMaxLetters(60)
	box.Instructions:SetText(SEARCH_QUEST_LOG)
	box:HookScript("OnTextChanged", function(self)
		local text = self:GetText():lower()
		if text ~= search then
			search = text
			ns.Refresh()
			frame.scroll.ScrollBar:ScrollToBegin()
		end
	end)
	frame.search = box

	-- The box around the count, from the search box's art.
	local left = bar:CreateTexture(nil, "ARTWORK")
	left:SetAtlas("common-search-border-left")
	left:SetSize(8, 20)
	left:SetPoint("LEFT", box, "RIGHT", 2, 0)
	local right = bar:CreateTexture(nil, "ARTWORK")
	right:SetAtlas("common-search-border-right")
	right:SetSize(8, 20)
	right:SetPoint("LEFT", left, "RIGHT", 84, 0)
	local middle = bar:CreateTexture(nil, "ARTWORK")
	middle:SetAtlas("common-search-border-middle")
	middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
	middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
	frame.count = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	frame.count:SetPoint("RIGHT", right, "RIGHT", -6, 0)
end

-- The scrolling part of the window, for the list and for a quest's text.
function ns.NewScroll(parent, art)
	local scroll = CreateFrame("ScrollFrame", nil, parent, "ScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 10, -56)
	scroll:SetPoint("BOTTOMRIGHT", -24, 10)
	scroll.ScrollBar:ClearAllPoints()
	scroll.ScrollBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 8, 2)
	scroll.ScrollBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 8, -4)
	local background = scroll:CreateTexture(nil, "BACKGROUND")
	background:SetAtlas(art)
	background:SetAllPoints()
	CreateFrame("Frame", nil, scroll, "QuestLogBorderFrameTemplate")
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(LIST_WIDTH, 1)
	scroll:SetScrollChild(child)
	return scroll, child
end

-- The list, or a quest's text over the same space.
function ns.ShowList(shown)
	frame.bar:SetShown(shown)
	frame.scroll:SetShown(shown)
	if shown then
		ns.Refresh()
	end
end

local function build()
	frame = CreateFrame("Frame", nil, UIParent, "DefaultPanelTemplate")
	frame:Hide()
	frame:SetFrameStrata("DIALOG") -- over the map, which can fill the screen
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", dropped)
	frame.TitleContainer.TitleText:SetText("Quests")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonDefaultAnchors")
	close:SetFrameLevel(frame.TitleContainer:GetFrameLevel() + 1)
	close:SetScript("OnClick", function()
		frame:Hide()
	end)

	buildTop()

	frame.scroll, frame.child = ns.NewScroll(frame, "QuestLog-main-background")
	ns.BuildPage(frame)
end

local events = CreateFrame("Frame")

-- The quest log's keys open the map with our window, as the map's own key does. An override of the game's binding: the
-- player's saved keys aren't changed, and the game runs it itself, so it works in combat. Setting it there doesn't.
local boundKeys = ""
local function takeKeys()
	if InCombatLockdown() then
		events:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	events:UnregisterEvent("PLAYER_REGEN_ENABLED")
	local keys = { GetBindingKey("TOGGLEQUESTLOG") }
	local now = table.concat(keys, " ")
	if now == boundKeys then
		return -- our own override also says the bindings changed
	end
	boundKeys = now
	ClearOverrideBindings(events)
	for _, key in ipairs(keys) do
		SetOverrideBinding(events, false, key, "TOGGLEWORLDMAP")
	end
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event)
	if event == "GET_ITEM_INFO_RECEIVED" then
		if ns.awaitingItems then
			ns.awaitingItems = nil
			ns.RefreshSoon()
		end
		return
	elseif event == "UPDATE_BINDINGS" or event == "PLAYER_REGEN_ENABLED" then
		takeKeys()
		return
	elseif event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_LEVEL_UP" then
		ns.ForgetUpgrades()
	end
	if event ~= "PLAYER_LOGIN" then
		ns.RefreshSoon()
		return
	end
	Disorder_QuestLogCharDB = Disorder_QuestLogCharDB or {}
	db = Disorder_QuestLogCharDB
	db.folded = db.folded or {}
	db.windowPos = nil -- left by version 0.1.0

	takeKeys()
	self:RegisterEvent("UPDATE_BINDINGS")

	-- Blizzard's own switch for the quest log beside the map. The arrow on the map still opens it.
	SetCVar("questLogOpen", "0")

	EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", function()
		map = WorldMapFrame
		build()
		-- A click on a quest's pin, Blizzard's or OpenMap's (Pins.lua), asks the game for the focus here. The event for it
		-- doesn't come when the quest already has it.
		hooksecurefunc(C_SuperTrack, "SetSuperTrackedQuestID", function(questID)
			if not choosing then
				reveal(questID)
			end
		end)
		map:HookScript("OnShow", follow)
		map.QuestLog:HookScript("OnShow", follow)
		map.QuestLog:HookScript("OnHide", follow)
		map:HookScript("OnHide", function()
			ns.CloseQuestText()
			frame.search:SetText("")
			frame:Hide()
		end)
		map:HookScript("OnSizeChanged", function() -- windowed or full screen
			if frame:IsShown() then
				place()
			end
		end)
	end)
	self:RegisterEvent("QUEST_LOG_UPDATE")
	self:RegisterEvent("QUEST_WATCH_LIST_CHANGED")
	self:RegisterEvent("SUPER_TRACKING_CHANGED")
	self:RegisterEvent("ZONE_CHANGED_NEW_AREA")
	self:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
	self:RegisterEvent("PLAYER_LEVEL_UP")

	local api = ForeverLevelingBiS_API
	if api and api.OnChanged then
		api.OnChanged(function()
			ns.ForgetUpgrades()
			ns.RefreshSoon()
		end)
	end
end)

-- A quest's text and rewards, in place of the list. Looks like Blizzard's own page, but nothing of Blizzard's is used
-- beyond templates and art: its page is one shared frame that the map and quest givers use too.

local _, ns = ...

local TEXT_WIDTH, BOX_WIDTH = 285, 304
local TILE_WIDTH, TILE_HEIGHT = 134, 30

local page, shownID
local strings, tiles = {}, {}
local usedStrings, usedTiles

local function newString(parent, font, width)
	usedStrings = usedStrings + 1
	local key = usedStrings
	if not strings[key] then
		strings[key] = page.child:CreateFontString(nil, "ARTWORK")
		strings[key]:SetJustifyH("LEFT")
	end
	local text = strings[key]
	text:SetParent(parent)
	text:SetFontObject(font)
	text:SetWidth(width)
	text:ClearAllPoints()
	text:Show()
	return text
end

-- Rewards ----------------------------------------------------------------------------------------

local function tileEnter(tile)
	GameTooltip:SetOwner(tile, "ANCHOR_RIGHT")
	if tile.kind then
		GameTooltip:SetQuestLogItem(tile.kind, tile.index, tile.questID)
		GameTooltip_ShowCompareItem(GameTooltip)
	elseif tile.spellID then
		GameTooltip:SetSpellByID(tile.spellID)
	elseif tile.currencyID then
		GameTooltip:SetCurrencyByID(tile.currencyID, tile.amount)
	else
		GameTooltip:Hide()
		return
	end
	GameTooltip:Show()
end

local function tileClick(tile)
	if tile.kind and IsModifiedClick() then -- a link in chat, or the dressing room
		HandleModifiedItemClick(GetQuestLogItemLink(tile.kind, tile.index, tile.questID))
	end
end

local function newTile(info)
	usedTiles = usedTiles + 1
	local tile = tiles[usedTiles]
	if not tile then
		tile = CreateFrame("Button", nil, page.box, "SmallQuestRewardItemButtonTemplate")
		tiles[usedTiles] = tile
		-- The template's own scripts belong to Blizzard's page.
		tile:SetScript("OnUpdate", nil)
		tile:SetScript("OnEnter", tileEnter)
		tile:SetScript("OnLeave", function()
			GameTooltip:Hide()
		end)
		tile:SetScript("OnClick", tileClick)
	end
	tile.kind, tile.index, tile.questID = info.kind, info.index, info.questID
	tile.spellID, tile.currencyID, tile.amount = info.spellID, info.currencyID, info.amount
	tile.Icon:SetTexture(info.texture)
	tile.Name:SetText((info.mark and info.mark .. " " or "") .. (info.name or ""))
	tile.Count:SetText(info.count and info.count > 1 and info.count or "")
	SetItemButtonQuality(tile, info.quality, info.itemID)
	local other = info.unusable and 0 or 1
	tile.Icon:SetVertexColor(info.unusable and 0.9 or 1, other, other)
	tile:ClearAllPoints()
	tile:Show()
	return tile
end

local function itemTiles(kind, items, questID, into)
	local read = kind == "choice" and GetQuestLogChoiceInfo or GetQuestLogRewardInfo
	local marks = ns.Upgrades(items)
	for i in ipairs(items) do
		local name, texture, count, quality, usable, itemID = read(i, questID)
		if itemID and (not name or name == "") then
			ns.awaitingItems = true
			C_Item.RequestLoadItemDataByID(itemID)
		end
		into[#into + 1] = {
			kind = kind, index = i, questID = questID, name = name, texture = texture, count = count, quality = quality,
			unusable = not usable, itemID = itemID, mark = marks[i],
		}
	end
end

local function spellTiles(questID)
	local list = {}
	for _, spellID in ipairs(C_QuestInfoSystem.GetQuestRewardSpells(questID) or {}) do
		local info = spellID > 0 and C_QuestInfoSystem.GetQuestRewardSpellInfo(questID, spellID)
		if info and info.texture and not C_SpellBook.IsSpellInSpellBook(spellID, Enum.SpellBookSpellBank.Player, true) then
			list[#list + 1] = { spellID = spellID, name = info.name, texture = info.texture }
		end
	end
	return list
end

-- What a quest gives, as { heading, tiles } in Blizzard's order.
local function rewardsOf(questID)
	local sections = {}
	if not C_QuestLog.ShouldShowQuestRewards(questID) then
		return sections
	end
	local function add(heading, list)
		if #list > 0 then
			sections[#sections + 1] = { heading = heading, tiles = list }
		end
	end
	local choices, always = ns.RewardItems(questID)
	local list = {}
	itemTiles("choice", choices, questID, list)
	add(#list == 1 and REWARD_ITEMS_ONLY or REWARD_CHOICES, list)
	add(REWARD_SPELL, spellTiles(questID))

	list = {}
	local xp, money = GetQuestLogRewardXP(questID), GetQuestLogRewardMoney(questID)
	if xp > 0 then
		list[#list + 1] = { name = BreakUpLargeNumbers(xp), texture = "Interface\\Icons\\XP_Icon" }
	end
	if money > 0 then
		list[#list + 1] = { name = GetMoneyString(money), texture = "Interface\\Icons\\inv_misc_coin_01" }
	end
	itemTiles("reward", always, questID, list)
	for _, currency in ipairs(C_QuestLog.GetQuestRewardCurrencies(questID) or {}) do
		list[#list + 1] = {
			currencyID = currency.currencyID, amount = currency.totalRewardAmount, count = currency.totalRewardAmount,
			name = currency.name, texture = currency.texture, quality = currency.quality,
		}
	end
	add(#sections > 0 and REWARD_ITEMS or REWARD_ITEMS_ONLY, list)
	return sections
end

-- Draws the rewards into their box and returns its height, or 0 without any.
local function drawRewards(questID)
	local sections = rewardsOf(questID)
	page.box:SetShown(#sections > 0)
	if #sections == 0 then
		return 0
	end
	local y = 52 -- below the heading's art
	for _, section in ipairs(sections) do
		local heading = newString(page.box, "QuestMapRewardsFont", 265)
		heading:SetPoint("TOPLEFT", 12, -y)
		heading:SetText(section.heading)
		y = y + heading:GetStringHeight() + 5
		for i, info in ipairs(section.tiles) do
			local column = (i - 1) % 2
			newTile(info):SetPoint("TOPLEFT", 12 + column * (TILE_WIDTH + 8), -y)
			if column == 1 or i == #section.tiles then
				y = y + TILE_HEIGHT + 3
			end
		end
		y = y + 5
	end
	y = y + 10
	page.box:SetHeight(y)
	return y
end

-- The text ---------------------------------------------------------------------------------------

local function objectivesText(index, questID)
	if C_QuestLog.IsComplete(questID) or C_QuestLog.ReadyForTurnIn(questID) then
		return GetQuestLogCompletionText(index) or QUEST_WATCH_QUEST_READY
	end
	local lines = {}
	for i = 1, GetNumQuestLeaderBoards(index) do
		local text, _, done = GetQuestLogLeaderBoard(i, index)
		if text then
			lines[#lines + 1] = done and "|cff666666" .. text .. " (" .. COMPLETE .. ")|r" or text
		end
	end
	local money = C_QuestLog.GetRequiredMoney(questID)
	if money and money > 0 then
		lines[#lines + 1] = REQUIRED_MONEY .. " " .. GetMoneyString(money)
	end
	return table.concat(lines, "\n")
end

local function draw()
	local index = C_QuestLog.GetLogIndexForQuestID(shownID)
	if not index then
		ns.CloseQuestText() -- handed in or abandoned
		return
	end
	usedStrings, usedTiles = 0, 0
	local y = 0
	local function add(font, value, gap)
		if value and value ~= "" then
			local text = newString(page.child, font, TEXT_WIDTH)
			text:SetPoint("TOPLEFT", 8, -(y + gap))
			text:SetText(value)
			y = y + gap + text:GetStringHeight()
		end
	end
	local description, summary = GetQuestLogQuestText(index)
	add("QuestTitleFont", C_QuestLog.GetTitleForQuestID(shownID), 10)
	add("QuestFont", summary, 5)
	add("QuestFontNormalSmall", objectivesText(index, shownID), 10)
	if description and description ~= "" then
		add("QuestTitleFont", QUEST_DESCRIPTION, 20)
		add("QuestFont", description, 5)
	end
	y = y + 15

	local height = drawRewards(shownID)
	-- Under the text, or at the bottom of the page if the text is short.
	local top = math.max(y, page.scroll:GetHeight() - height)
	page.box:SetPoint("TOPLEFT", 0, -top)
	page.child:SetHeight(height > 0 and top + height or y)

	for i = usedStrings + 1, #strings do
		strings[i]:Hide()
	end
	for i = usedTiles + 1, #tiles do
		tiles[i]:Hide()
	end
end

-- Opening and closing ----------------------------------------------------------------------------

function ns.BuildPage(frame)
	page = CreateFrame("Frame", nil, frame)
	page:SetAllPoints()
	page:Hide()
	local back = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
	back:SetSize(90, 22)
	back:SetPoint("TOPLEFT", 11, -26)
	back:SetText(BACK)
	back:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		ns.CloseQuestText()
	end)

	page.scroll, page.child = ns.NewScroll(page, "QuestDetailsBackgrounds")
	local box = CreateFrame("Frame", nil, page.child)
	page.box = box
	box:SetWidth(BOX_WIDTH)
	local top = box:CreateTexture(nil, "BORDER", nil, 1)
	top:SetAtlas("questlog-reward-header-top", true)
	top:SetPoint("TOPLEFT")
	local bottom = box:CreateTexture(nil, "BORDER", nil, 1)
	bottom:SetAtlas("questlog-reward-bottom", true)
	bottom:SetPoint("BOTTOMLEFT")
	local middle = box:CreateTexture(nil, "BACKGROUND")
	middle:SetAtlas("questlog-reward-tile-vertical")
	middle:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
	middle:SetPoint("RIGHT", bottom)
	middle:SetPoint("BOTTOM")
	local label = box:CreateFontString(nil, "ARTWORK", "QuestFont_Huge")
	label:SetPoint("TOP", 0, -22)
	label:SetTextColor(0.902, 0.788, 0.671)
	label:SetText(REWARDS)
end

function ns.OpenQuestText(quest)
	shownID = quest.id
	ns.ShowList(false)
	page:Show()
	draw()
	page.scroll.ScrollBar:ScrollToBegin()
end

function ns.CloseQuestText()
	if shownID then
		shownID = nil
		page:Hide()
		ns.ShowList(true)
	end
end

-- Draws the page again if it's open, and says whether it is.
function ns.RefreshQuestText()
	if shownID then
		draw()
		return true
	end
end

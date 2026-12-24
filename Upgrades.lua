-- Which quest rewards are upgrades, as Forever Leveling BiS judges them, and its icon for the spec they're for. Without
-- that addon there are none. Its marks on Blizzard's quest log can't reach our rows, so it's asked through the calls it
-- has for other addons. The rule is its own: for your main spec, else for the off spec that gains most.

local _, ns = ...

local gains = {} -- itemID -> { [spec line] = gain, or false for none }, until the gear or the weights change

function ns.ForgetUpgrades()
	wipe(gains)
end

local function gainOf(api, itemID, line)
	local known = gains[itemID]
	if not known then
		known = {}
		gains[itemID] = known
	end
	if known[line] == nil then
		local gain, loading = api.GetGain(itemID, line)
		if loading then
			ns.awaitingItems = true
			C_Item.RequestLoadItemDataByID(itemID)
			return false
		end
		known[line] = gain or false
	end
	return known[line]
end

-- For a list of item IDs: { [place in the list] = icon, as text } and the icon of the biggest upgrade.
function ns.Upgrades(items)
	local api = ForeverLevelingBiS_API
	local lines = api and (api.version or 0) >= 5 and #items > 0 and api.GetSpecLines()
	local marks, best, bestGain = {}, nil, nil
	if not lines then
		return marks
	end
	local top = {}
	for n, line in ipairs(lines) do
		if n == 2 and best then
			break -- the main spec has one
		end
		for i, itemID in ipairs(items) do
			local gain = gainOf(api, itemID, n)
			if gain and gain >= api.UPGRADE_GAIN and line.icon and gain > (top[i] or 0) then
				top[i] = gain
				marks[i] = ("|T%s:12:12:0:0:64:64:5:59:5:59|t"):format(line.icon)
				if gain > (bestGain or 0) then
					best, bestGain = marks[i], gain
				end
			end
		end
	end
	return marks, best
end

-- The items a quest gives: those to choose from, and those that always come.
function ns.RewardItems(questID)
	local choices, always = {}, {}
	for i = 1, GetNumQuestLogChoices(questID) do
		choices[i] = select(6, GetQuestLogChoiceInfo(i, questID)) or 0
	end
	for i = 1, GetNumQuestLogRewards(questID) do
		always[i] = select(6, GetQuestLogRewardInfo(i, questID)) or 0
	end
	return choices, always
end

-- The mark for a quest's title, or nil.
function ns.QuestUpgrade(questID)
	local items, always = ns.RewardItems(questID)
	for _, itemID in ipairs(always) do
		items[#items + 1] = itemID
	end
	local _, best = ns.Upgrades(items)
	return best
end

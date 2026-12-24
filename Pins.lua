-- Clicks on OpenMap's quest pins. OpenMap itself focuses only quests that are tracked, and in combat only once the fight
-- ends, so its other pins did nothing but zoom. We focus the quest and leave the rest of the click to OpenMap.
-- OpenMap has no call for this: the quest is read off its pin (Map/Quests.lua there), and nothing on it is changed. If
-- an update changes its pins, clicks go back to being OpenMap's alone.

local CLICK_DISTANCE = 5 -- a press that moves further than this is dragging the map

local pressed, pressedX, pressedY

local function questUnderMouse()
	for _, frame in ipairs(GetMouseFoci()) do
		-- Only its quest pins have a questMark: not its pins for quests to pick up, nor Questie's.
		if not frame:IsForbidden() and type(frame.data) == "table" and type(frame.questMark) == "table" then
			return frame.data.id
		end
	end
end

local clicks = CreateFrame("Frame")
clicks:RegisterEvent("GLOBAL_MOUSE_DOWN")
clicks:RegisterEvent("GLOBAL_MOUSE_UP")
clicks:SetScript("OnEvent", function(_, event, button)
	if button ~= "LeftButton" then
		return
	end
	if event == "GLOBAL_MOUSE_DOWN" then
		pressed = nil
		-- With a key held, a click places OpenMap's own pin.
		if OpenMapAPI and WorldMapFrame and WorldMapFrame:IsShown() and not IsModifierKeyDown() then
			pressed = questUnderMouse()
			pressedX, pressedY = GetCursorPosition()
		end
		return
	end
	local questID = pressed
	pressed = nil
	if not questID then
		return
	end
	local x, y = GetCursorPosition()
	if math.abs(x - pressedX) <= CLICK_DISTANCE and math.abs(y - pressedY) <= CLICK_DISTANCE then
		C_SuperTrack.SetSuperTrackedQuestID(questID) -- Window.lua scrolls to it
	end
end)

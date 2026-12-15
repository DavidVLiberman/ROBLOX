--!nonstrict
-- Three daily quests (docs/mechanics-v2.md §3). Same set for everyone, reset at UTC midnight.
-- Progress only comes from server events: rolled snow, confirmed smashes, real sells.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Quests = {}

local function today(): number
	return math.floor(os.time() / 86400)
end

-- Rolls the save over to today's quests if the day changed. Safe to call any time.
function Quests.roll(data: any)
	local q = data.Quests
	local day = today()
	if q.Day ~= day then
		q.Day = day
		q.Progress = {}
		q.Claimed = {}
	end
end

function Quests.goal(row: any, day: number): number
	return if day % 2 == 0 then row.Even else row.Odd
end

-- kind: "Roll" | "Smash" | "Sell". Returns true when this add just completed a quest.
function Quests.add(data: any, kind: string, amount: number): boolean
	if amount <= 0 then
		return false
	end
	Quests.roll(data)
	local q = data.Quests
	for _, row in Config.Quests do
		if row.Kind == kind and not q.Claimed[row.Id] then
			local goal = Quests.goal(row, q.Day)
			local before = q.Progress[row.Id] or 0
			if before < goal then
				local after = math.min(goal, before + amount)
				q.Progress[row.Id] = after
				return after >= goal
			end
		end
	end
	return false
end

function Quests.snapshot(data: any)
	Quests.roll(data)
	local q = data.Quests
	local list = {}
	for _, row in Config.Quests do
		local goal = Quests.goal(row, q.Day)
		table.insert(list, {
			Id = row.Id,
			Text = string.format(row.Text, goal),
			Icon = row.Icon,
			Goal = goal,
			Progress = math.floor(q.Progress[row.Id] or 0),
			Claimed = q.Claimed[row.Id] == true,
		})
	end
	return { Day = q.Day, List = list, Resets = (q.Day + 1) * 86400 }
end

-- Validates and marks the quest claimed. The caller pays the reward in the same frame.
function Quests.claim(data: any, id: any): (boolean, string?)
	Quests.roll(data)
	local q = data.Quests
	for _, row in Config.Quests do
		if row.Id == id then
			if q.Claimed[id] then
				return false, "Already claimed"
			end
			if (q.Progress[id] or 0) < Quests.goal(row, q.Day) then
				return false, "Not finished yet"
			end
			q.Claimed[id] = true
			return true
		end
	end
	return false, "Unknown quest"
end

return Quests

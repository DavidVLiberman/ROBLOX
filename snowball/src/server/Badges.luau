--!nonstrict
-- Roblox badges (audit R2). The owner creates each badge in Creator Hub and pastes its ID into
-- Config.Badges; an ID of 0 is skipped, so this is safe to ship before the badges exist.
local BadgeService = game:GetService("BadgeService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local Badges = {}
local tried: { [Player]: { [string]: boolean } } = {}

function Badges.award(player: Player, key: string)
	local id = Config.Badges[key]
	if not id or id == 0 then
		return
	end
	local done = tried[player]
	if not done then
		done = {}
		tried[player] = done
	end
	if done[key] then
		return
	end
	done[key] = true
	task.spawn(function()
		local ok, err = pcall(BadgeService.AwardBadgeAsync, BadgeService, player.UserId, id)
		if not ok then
			done[key] = nil -- try again next time it's earned
			warn("[Badges]", key, err)
		end
	end)
end

function Badges.onLeave(player: Player)
	tried[player] = nil
end

return Badges

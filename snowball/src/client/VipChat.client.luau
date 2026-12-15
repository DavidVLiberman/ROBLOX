--!nonstrict
-- Gold [VIP] prefix in chat for players who own the VIP pass (server sets the VIP attribute).
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

TextChatService.OnIncomingMessage = function(message: TextChatMessage)
	local props = Instance.new("TextChatMessageProperties")
	local source = message.TextSource
	if source then
		local player = Players:GetPlayerByUserId(source.UserId)
		if player and player:GetAttribute("VIP") then
			props.PrefixText = "<font color='#FFD54A'>[VIP]</font> " .. message.PrefixText
		end
	end
	return props
end

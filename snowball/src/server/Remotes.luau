--!nonstrict
-- Creates the RemoteEvents/RemoteFunctions the client uses.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local function event(name: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = folder
	return r
end

local Remotes = {
	State = event("State"), -- server -> client: full player state
	Notify = event("Notify"), -- server -> client: toast(text, kind)
	Effect = event("Effect"), -- server -> all: visual effects
	Knockback = event("Knockback"), -- server -> client: push your character
	Throw = event("Throw"), -- client -> server: (origin, direction) throw a snowball in a fight
	Fight = event("Fight"), -- server -> client: duel/event state (kind, payload)
	Action = Instance.new("RemoteFunction"), -- client -> server: (action, arg) -> (ok, msg)
}
Remotes.Action.Name = "Action"
Remotes.Action.Parent = folder
folder.Parent = ReplicatedStorage

return Remotes

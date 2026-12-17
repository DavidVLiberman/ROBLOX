--!nonstrict
-- Global "Biggest Sell" board in the hub (OrderedDataStore).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Data = require(script.Parent.Data)

local Leaderboard = {}

local store: OrderedDataStore? = nil
pcall(function()
	store = DataStoreService:GetOrderedDataStore(Config.LeaderboardStoreName)
end)

local names: { [number]: string } = {}
local posted: { [number]: number } = {}

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = if ok then n else "Player"
	return names[userId]
end

local rows: { TextLabel } = {}

local function buildBoard()
	local map = workspace:WaitForChild("Map")
	local board = map:WaitForChild("Hub"):WaitForChild("Leaderboard"):WaitForChild("Board") :: BasePart
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25
	gui.LightInfluence = 0
	gui.Parent = board
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(20, 40, 80)
	bg.Parent = gui
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 0.16)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 220, 90)
	title.Text = "BIGGEST SELL EVER"
	title.Parent = bg
	for i = 1, 10 do
		local row = Instance.new("TextLabel")
		row.Size = UDim2.fromScale(0.92, 0.075)
		row.Position = UDim2.fromScale(0.04, 0.17 + (i - 1) * 0.082)
		row.BackgroundColor3 = if i % 2 == 0 then Color3.fromRGB(35, 60, 110) else Color3.fromRGB(45, 75, 130)
		row.Font = Enum.Font.FredokaOne
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = if i == 1 then Color3.fromRGB(255, 215, 80) elseif i <= 3 then Color3.fromRGB(220, 230, 255) else Color3.new(1, 1, 1)
		row.Text = "  " .. i .. ".  ---"
		row.Parent = bg
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.3, 0)
		c.Parent = row
		rows[i] = row
	end
end

local function refresh()
	if not store then
		return
	end
	local s = store :: OrderedDataStore
	for _, player in Players:GetPlayers() do
		local data = Data.get(player)
		-- Admin-command users are left off the board so test coins never count as a record.
		if data and not data.AdminUsed and data.BestSell > (posted[player.UserId] or 0) then
			local value = math.floor(data.BestSell)
			-- OrderedDataStore holds integers up to 2^63; store log-scaled for huge numbers.
			local stored = if value > 1e15 then math.floor(1e15 + math.log10(value) * 1e6) else value
			local ok = pcall(s.SetAsync, s, tostring(player.UserId), stored)
			if ok then
				posted[player.UserId] = data.BestSell
			end
		end
	end
	local ok, pages = pcall(s.GetSortedAsync, s, false, 10)
	if not ok then
		return
	end
	local entries = (pages :: DataStorePages):GetCurrentPage()
	for i = 1, 10 do
		local e = entries[i]
		if e then
			local v = e.value
			local shown = if v > 1e15 then 10 ^ ((v - 1e15) / 1e6) else v
			rows[i].Text = "  " .. i .. ".  " .. nameOf(tonumber(e.key) or 0) .. "  —  " .. Format.short(shown) .. " coins"
		else
			rows[i].Text = "  " .. i .. ".  ---"
		end
	end
end

function Leaderboard.init()
	task.spawn(function()
		buildBoard()
		while true do
			pcall(refresh)
			task.wait(75)
		end
	end)
end

return Leaderboard

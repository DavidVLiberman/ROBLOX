--!nonstrict
-- All game audio comes from one uploaded sprite file; each sound plays its own time region.
-- Loops: rolling snow (follows your speed and ball size), wind ambience, cozy music.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Sprite = require(ReplicatedStorage.Shared.SoundSprite)

local player = Players.LocalPlayer
local Audio = {}
Audio.sfxOn = true
Audio.musicOn = true

local id = Config.SoundSpriteId
local enabled = type(id) == "string" and id ~= ""
local folder = Instance.new("Folder")
folder.Name = "GameAudio"
folder.Parent = SoundService

local sfxGroup = Instance.new("SoundGroup")
sfxGroup.Name = "SFX"
sfxGroup.Parent = SoundService
local musicGroup = Instance.new("SoundGroup")
musicGroup.Name = "Music"
musicGroup.Parent = SoundService

local function makeSound(name: string, looped: boolean, group: SoundGroup): Sound?
	local region = Sprite[name]
	if not enabled or not region then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.PlaybackRegionsEnabled = true
	if looped then
		s.LoopRegion = NumberRange.new(region[1], region[2])
		s.PlaybackRegion = NumberRange.new(region[1], region[2])
		s.Looped = true
	else
		s.PlaybackRegion = NumberRange.new(region[1], region[2])
	end
	s.Volume = Config.SoundVolumes[name] or 0.5
	s.SoundGroup = group
	s.Parent = folder
	return s
end

-- A few voices per one-shot so rapid sounds overlap instead of cutting off.
local pools: { [string]: { sounds: { Sound }, next: number } } = {}
local lastPlayed: { [string]: number } = {}

function Audio.play(name: string, volume: number?, pitch: number?)
	if not enabled or not Audio.sfxOn then
		return
	end
	local now = os.clock()
	if now - (lastPlayed[name] or 0) < 0.03 then
		return -- de-duplicate the same sound in the same frame
	end
	lastPlayed[name] = now
	local pool = pools[name]
	if not pool then
		pool = { sounds = {}, next = 1 }
		local voices = if name == "Click" or name == "Pop" or name == "Smash" then 4 else 2
		for _ = 1, voices do
			local s = makeSound(name, false, sfxGroup)
			if s then
				table.insert(pool.sounds, s)
			end
		end
		pools[name] = pool
	end
	local s = pool.sounds[pool.next]
	if not s then
		return
	end
	pool.next = pool.next % #pool.sounds + 1
	s.Volume = (Config.SoundVolumes[name] or 0.5) * (volume or 1)
	s.PlaybackSpeed = pitch or 1
	s.TimePosition = Sprite[name][1]
	s:Play()
end

local roll, wind, music
local rollLevel = 0

function Audio.setMusic(on: boolean)
	Audio.musicOn = on
	if music then
		if on then
			if not music.IsPlaying then
				music:Play()
			end
		else
			music:Stop()
		end
	end
end

function Audio.setSfx(on: boolean)
	Audio.sfxOn = on
	sfxGroup.Volume = if on then 1 else 0
end

function Audio.init()
	if not enabled then
		warn("[Audio] Config.SoundSpriteId is empty: upload assets/SnowballSmashAudio.ogg and paste its id to hear sound.")
		return
	end
	roll = makeSound("RollLoop", true, sfxGroup)
	wind = makeSound("WindLoop", true, sfxGroup)
	music = makeSound("Music", true, musicGroup)
	if roll then
		roll.Volume = 0
		roll:Play()
	end
	if wind then
		wind:Play()
	end
	if music and Audio.musicOn then
		music:Play()
	end

	RunService.Heartbeat:Connect(function(dt)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local target = 0
		local ballSize = 3
		if root and hum and hum.FloorMaterial ~= Enum.Material.Air and root.Position.Z >= 0 then
			local v = root.AssemblyLinearVelocity
			target = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 22, 0, 1)
			local folderBalls = Workspace:FindFirstChild("Snowballs")
			local mine = folderBalls and folderBalls:FindFirstChild(player.Name)
			if mine then
				ballSize = mine.Size.X
			end
		end
		rollLevel += (target - rollLevel) * math.min(1, dt * 8)
		if roll then
			roll.Volume = Config.SoundVolumes.RollLoop * rollLevel * (0.6 + math.min(ballSize / 60, 0.6))
			roll.PlaybackSpeed = math.clamp(1.25 - ballSize / 180, 0.6, 1.25) * (0.9 + rollLevel * 0.15)
		end
		if wind then
			local blizzard = (ReplicatedStorage:GetAttribute("BlizzardEnd") or 0) > Workspace:GetServerTimeNow()
			local want = Config.SoundVolumes.WindLoop * (if blizzard then 2.6 else 1)
			wind.Volume += (want - wind.Volume) * math.min(1, dt * 2)
		end
	end)
end

return Audio

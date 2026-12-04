--!strict
-- Every sound the player hears from the interface and their own fishing.
-- Uses the sounds that ship with Roblox, so nothing has to be uploaded. Ids
-- set in Config.Sounds replace them, and add music per zone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Zones = require(ReplicatedStorage.Shared.Zones)

type Spec = { id: string, volume: number, pitch: number }

local function builtIn(file: string, volume: number, pitch: number): Spec
	return { id = `rbxasset://sounds/{file}`, volume = volume, pitch = pitch }
end

local function custom(id: number, fallback: Spec): Spec
	if id ~= 0 then
		return { id = `rbxassetid://{id}`, volume = fallback.volume, pitch = 1 }
	end
	return fallback
end

local SPECS: { [string]: Spec } = {
	Click = custom(Config.Sounds.Click, builtIn("volume_slider.ogg", 0.5, 1.3)),
	Tick = builtIn("volume_slider.ogg", 0.35, 1.8),
	Whoosh = builtIn("action_jump.mp3", 0.4, 1.6),
	Splash = builtIn("impact_water.mp3", 0.55, 1),
	Bubble = builtIn("action_swim.mp3", 0.35, 1.5),
	Hook = builtIn("action_jump_land.mp3", 0.8, 0.8),
	Coin = custom(Config.Sounds.Coin, builtIn("volume_slider.ogg", 0.6, 2.2)),
	Fanfare = custom(Config.Sounds.Fanfare, builtIn("impact_explosion_03.mp3", 0.25, 1.4)),
	Boom = builtIn("impact_explosion_03.mp3", 0.45, 0.8),
	Fail = builtIn("action_falling.ogg", 0.25, 0.7),
	Bounce = builtIn("action_jump.mp3", 0.6, 0.8),
}

local rng = Random.new()
local cache: { [string]: Sound } = {}

local function get(name: string): Sound?
	local existing = cache[name]
	if existing then
		return existing
	end
	local spec = SPECS[name]
	if not spec then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = spec.id
	sound.Volume = spec.volume
	sound.Parent = SoundService
	cache[name] = sound
	return sound
end

local Sounds = {}

-- Plays a sound for this player only. Pitch varies a little so repeats
-- don't sound mechanical; `pitch` shifts it further (1 = normal).
function Sounds.play(name: string, pitch: number?)
	local sound = get(name)
	local spec = SPECS[name]
	if not sound or not spec then
		return
	end
	sound.PlaybackSpeed = spec.pitch * (pitch or 1) * rng:NextNumber(0.95, 1.05)
	SoundService:PlayLocalSound(sound)
end

-- Background music for the zone the player stands in, if Config has any.
function Sounds.startMusic()
	local music = Instance.new("Sound")
	music.Name = "Music"
	music.Looped = true
	music.Volume = 0
	music.Parent = SoundService
	local playing = ""
	local player = Players.LocalPlayer
	task.spawn(function()
		while true do
			local character = player.Character
			local zone = character and Zones.At(character:GetPivot().Position)
			local id = if zone then Config.Sounds.Music[zone.id] or 0 else 0
			local want = if id ~= 0 then `rbxassetid://{id}` else ""
			if want ~= playing then
				playing = want
				local fadeOut = TweenService:Create(music, TweenInfo.new(1), { Volume = 0 })
				fadeOut:Play()
				fadeOut.Completed:Wait()
				music:Stop()
				if want ~= "" then
					music.SoundId = want
					music:Play()
					TweenService:Create(music, TweenInfo.new(2), { Volume = 0.3 }):Play()
				end
			end
			task.wait(1)
		end
	end)
end

return Sounds

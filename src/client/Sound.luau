--!strict
-- Sonidos del juego. Usa sonidos que vienen incluidos con Roblox
-- (rbxasset://), así que funcionan sin subir audio.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local player = Players.LocalPlayer

local SOUNDS: { [string]: { id: string, volume: number, speed: number? } } = {
	canasta = { id = "rbxasset://sounds/swoosh.wav", volume = 1 },
	finta = { id = "rbxasset://sounds/swoosh.wav", volume = 0.7, speed = 1.7 },
	fuego = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 1, speed = 0.6 },
	robo = { id = "rbxasset://sounds/clickfast.wav", volume = 0.8 },
	chicharra = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 1 },
	click = { id = "rbxasset://sounds/button.wav", volume = 0.6 },
}

local function group(name: string): SoundGroup
	local existing = SoundService:FindFirstChild(name)
	if existing and existing:IsA("SoundGroup") then
		return existing
	end
	local g = Instance.new("SoundGroup")
	g.Name = name
	g.Parent = SoundService
	return g
end

local effects = group("Efectos")
local musicGroup = group("Musica")

local music: Sound? = nil
if Config.MUSIC_ID ~= "" then
	local m = Instance.new("Sound")
	m.Name = "MusicaFondo"
	m.SoundId = Config.MUSIC_ID
	m.Looped = true
	m.Volume = 0.5
	m.SoundGroup = musicGroup
	m.Parent = SoundService
	m:Play()
	music = m
end

local function applyVolumes()
	effects.Volume = (player:GetAttribute("VolumenEfectos") :: number?) or 0.8
	musicGroup.Volume = (player:GetAttribute("VolumenMusica") :: number?) or 0.5
end
player:GetAttributeChangedSignal("VolumenEfectos"):Connect(applyVolumes)
player:GetAttributeChangedSignal("VolumenMusica"):Connect(applyVolumes)
applyVolumes()

local Sound = {}

Sound.hasMusic = music ~= nil

function Sound.play(name: string, position: Vector3?)
	local def = SOUNDS[name]
	if not def then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = def.id
	s.Volume = def.volume
	s.PlaybackSpeed = def.speed or 1
	s.SoundGroup = effects
	if position then
		local attachment = Instance.new("Attachment")
		attachment.WorldPosition = position
		attachment.Parent = workspace.Terrain
		s.RollOffMaxDistance = 250
		s.Parent = attachment
		Debris:AddItem(attachment, 5)
	else
		s.Parent = SoundService
		Debris:AddItem(s, 5)
	end
	s:Play()
end

return Sound

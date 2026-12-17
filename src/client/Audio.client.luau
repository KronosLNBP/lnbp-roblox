--!strict
-- Reproduce los efectos que manda el servidor (canastas, robos, chicharra).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sound = require(script.Parent:WaitForChild("Sound"))

local sfx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Sfx") :: RemoteEvent
sfx.OnClientEvent:Connect(function(name: string, position: Vector3?)
	Sound.play(name, position)
end)

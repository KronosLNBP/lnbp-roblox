--!strict
-- Controles: barra de tiro (mantener y soltar) y robo de balón.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local shootRemote = remotes:WaitForChild("Shoot") :: RemoteEvent
local stealRemote = remotes:WaitForChild("Steal") :: RemoteEvent
local trickRemote = remotes:WaitForChild("Trick") :: RemoteEvent
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local FILL_TIME = 0.9 -- segundos para llenar la barra

-------------------------------------------------------------------------------
-- Barra de tiro
-------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "LNBPControles"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local meter = Instance.new("Frame")
meter.Name = "BarraTiro"
meter.AnchorPoint = Vector2.new(0.5, 1)
meter.Position = UDim2.new(0.5, 0, 1, -90)
meter.Size = UDim2.fromOffset(280, 22)
meter.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
meter.Visible = false
meter.Parent = gui
local mc = Instance.new("UICorner")
mc.CornerRadius = UDim.new(0, 6)
mc.Parent = meter

local sweet = Instance.new("Frame")
sweet.BackgroundColor3 = Color3.fromRGB(60, 200, 90)
sweet.BorderSizePixel = 0
sweet.Position = UDim2.fromScale(Config.SHOT_SWEET_SPOT - 0.05, 0)
sweet.Size = UDim2.fromScale(0.1, 1)
sweet.Parent = meter

local fill = Instance.new("Frame")
fill.BackgroundColor3 = Color3.fromRGB(255, 200, 40)
fill.BackgroundTransparency = 0.25
fill.BorderSizePixel = 0
fill.Size = UDim2.fromScale(0, 1)
fill.Parent = meter

local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 0, -4)
hint.Size = UDim2.fromOffset(280, 20)
hint.Font = Enum.Font.GothamBold
hint.TextScaled = true
hint.TextColor3 = Color3.new(1, 1, 1)
hint.TextStrokeTransparency = 0.4
hint.Text = "Tienes el balón"
hint.Parent = meter

local charging = false
local chargeStart = 0

local function currentPower(): number
	-- Sube y baja (ping-pong) para que haya que soltar a tiempo.
	local t = (os.clock() - chargeStart) / FILL_TIME
	local cycle = t % 2
	return if cycle <= 1 then cycle else 2 - cycle
end

RunService.RenderStepped:Connect(function()
	local hasBall = player:GetAttribute("HasBall") == true and player:GetAttribute("InMenu") ~= true
	meter.Visible = hasBall
	if not hasBall then
		charging = false
	end
	local onFire = player:GetAttribute("Fuego") == true and player:GetAttribute("Mode") == "Calle"
	fill.Size = UDim2.fromScale(if charging then currentPower() else 0, 1)
	fill.BackgroundColor3 = if onFire then Color3.fromRGB(255, 90, 0) else Color3.fromRGB(255, 200, 40)
	hint.Text = if onFire
		then "¡TIRO DE FUEGO! Suelta cuando quieras"
		elseif charging then "¡Suelta en lo verde!"
		else "Mantén para tirar"
end)

local function onShoot(_: string, state: Enum.UserInputState, _input: InputObject): Enum.ContextActionResult
	if player:GetAttribute("HasBall") ~= true or player:GetAttribute("InMenu") == true then
		return Enum.ContextActionResult.Pass
	end
	if state == Enum.UserInputState.Begin then
		charging = true
		chargeStart = os.clock()
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		if charging then
			charging = false
			if state == Enum.UserInputState.End then
				shootRemote:FireServer(currentPower())
			end
		end
	end
	return Enum.ContextActionResult.Sink
end

local function onSteal(_: string, state: Enum.UserInputState, _input: InputObject): Enum.ContextActionResult
	if player:GetAttribute("InMenu") == true then
		return Enum.ContextActionResult.Pass
	end
	if state == Enum.UserInputState.Begin then
		stealRemote:FireServer()
	end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindAction("LNBP_Tirar", onShoot, true, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonR2)
ContextActionService:SetTitle("LNBP_Tirar", "Tirar")
ContextActionService:SetPosition("LNBP_Tirar", UDim2.new(1, -150, 1, -160))

ContextActionService:BindAction("LNBP_Robar", onSteal, true, Enum.KeyCode.E, Enum.KeyCode.ButtonX)

-------------------------------------------------------------------------------
-- Modo Calle: fintas y cámara más dinámica
-------------------------------------------------------------------------------
local camera = workspace.CurrentCamera
local BASE_FOV = 70
local STREET_FOV = 80

local function inStreet(): boolean
	return player:GetAttribute("Mode") == "Calle" and player:GetAttribute("InMenu") ~= true
end

local function fovPulse()
	camera.FieldOfView = STREET_FOV + 12
	TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FieldOfView = STREET_FOV,
	}):Play()
end

local trickIndex = 0
local function onTrick(_: string, state: Enum.UserInputState, _input: InputObject): Enum.ContextActionResult
	if not inStreet() or player:GetAttribute("HasBall") ~= true then
		return Enum.ContextActionResult.Pass
	end
	if state == Enum.UserInputState.Begin then
		trickIndex += 1
		trickRemote:FireServer(if trickIndex % 2 == 0 then "giro" else "cruce")
		fovPulse()
	end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindAction("LNBP_Finta", onTrick, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonY)
ContextActionService:SetTitle("LNBP_Finta", "Finta")
ContextActionService:SetPosition("LNBP_Finta", UDim2.new(1, -230, 1, -180))

local function syncFov()
	if player:GetAttribute("InMenu") == true then
		return
	end
	local target = if inStreet() then STREET_FOV else BASE_FOV
	TweenService:Create(camera, TweenInfo.new(0.6), { FieldOfView = target }):Play()
end
player:GetAttributeChangedSignal("Mode"):Connect(syncFov)
player:GetAttributeChangedSignal("InMenu"):Connect(syncFov)

-- Giro visual del personaje en cada finta propia.
player:GetAttributeChangedSignal("UltimaFinta"):Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local spin = 0
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function(dt)
		spin += dt * 4
		if spin >= 1 or not root.Parent then
			connection:Disconnect()
			return
		end
		root.CFrame *= CFrame.Angles(0, dt * 4 * math.pi * 2, 0)
	end)
end)
ContextActionService:SetTitle("LNBP_Robar", "Robar")
ContextActionService:SetPosition("LNBP_Robar", UDim2.new(1, -230, 1, -100))

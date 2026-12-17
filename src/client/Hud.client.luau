--!strict
-- Marcador, anuncios y menú para elegir equipo de la LNBP.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LNBP = require(Shared:WaitForChild("Teams"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local match = ReplicatedStorage:WaitForChild("Match")
local announceRemote = remotes:WaitForChild("Announce") :: RemoteEvent

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "LNBPHud"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
end

local function label(props: { [string]: any }, parent: Instance): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextScaled = true
	for k, v in props do
		(l :: any)[k] = v
	end
	l.Parent = parent
	return l
end

-------------------------------------------------------------------------------
-- Marcador
-------------------------------------------------------------------------------
local board = Instance.new("Frame")
board.Name = "Marcador"
board.AnchorPoint = Vector2.new(0.5, 0)
board.Position = UDim2.new(0.5, 0, 0, 10)
board.Size = UDim2.fromOffset(460, 64)
board.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
board.BackgroundTransparency = 0.1
board.Parent = gui
corner(board, 10)

local function teamBlock(xScale: number): (Frame, TextLabel, TextLabel)
	local block = Instance.new("Frame")
	block.Position = UDim2.fromScale(xScale, 0)
	block.Size = UDim2.fromScale(0.36, 1)
	block.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
	block.Parent = board
	corner(block, 10)
	local name = label({
		Position = UDim2.fromScale(0.05, 0.1),
		Size = UDim2.fromScale(0.5, 0.8),
		Text = "---",
		Font = Enum.Font.GothamBlack,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, block)
	local score = label({
		Position = UDim2.fromScale(0.55, 0.05),
		Size = UDim2.fromScale(0.4, 0.9),
		Text = "0",
		Font = Enum.Font.GothamBlack,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, block)
	return block, name, score
end

local homeBlock, homeName, homeScore = teamBlock(0)
local awayBlock, awayName, awayScore = teamBlock(0.64)
local clockLabel = label({
	Position = UDim2.fromScale(0.36, 0.05),
	Size = UDim2.fromScale(0.28, 0.55),
	Text = "3:00",
	Font = Enum.Font.Code,
	TextColor3 = Color3.fromRGB(255, 210, 60),
}, board)
local statusLabel = label({
	Position = UDim2.fromScale(0.36, 0.6),
	Size = UDim2.fromScale(0.28, 0.32),
	Text = "Esperando",
	Font = Enum.Font.Gotham,
}, board)

local function textColorFor(bg: Color3): Color3
	local lum = 0.299 * bg.R + 0.587 * bg.G + 0.114 * bg.B
	return if lum > 0.6 then Color3.fromRGB(20, 20, 20) else Color3.new(1, 1, 1)
end

local function refreshBoard()
	for _, entry in {
		{ "Home", homeBlock, homeName, homeScore },
		{ "Away", awayBlock, awayName, awayScore },
	} do
		local side = entry[1] :: string
		local block, nameL, scoreL = entry[2] :: Frame, entry[3] :: TextLabel, entry[4] :: TextLabel
		local info = LNBP.get(match:GetAttribute(side .. "TeamId") :: string)
		block.BackgroundColor3 = if info then info.primary else Color3.fromRGB(60, 60, 70)
		local fg = textColorFor(block.BackgroundColor3)
		nameL.Text = if info then info.short else (if side == "Home" then "LOC" else "VIS")
		nameL.TextColor3 = fg
		scoreL.Text = tostring(match:GetAttribute(side .. "Score") or 0)
		scoreL.TextColor3 = fg
	end
	local t = match:GetAttribute("TimeLeft") :: number? or 0
	clockLabel.Text = string.format("%d:%02d", t // 60, t % 60)
	local status = match:GetAttribute("Status") :: string? or ""
	statusLabel.Text = if status == "Jugando" then "Cuarto " .. tostring(match:GetAttribute("Quarter")) else status
end

match.AttributeChanged:Connect(refreshBoard)
refreshBoard()

-------------------------------------------------------------------------------
-- Anuncios
-------------------------------------------------------------------------------
local announceLabel = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 84),
	Size = UDim2.fromOffset(600, 40),
	Text = "",
	Font = Enum.Font.GothamBlack,
	TextStrokeTransparency = 0.3,
	TextTransparency = 1,
	TextStrokeColor3 = Color3.new(0, 0, 0),
}, gui)

local announceId = 0
announceRemote.OnClientEvent:Connect(function(text: string, color: Color3)
	announceId += 1
	local myId = announceId
	announceLabel.Text = text
	announceLabel.TextColor3 = color
	announceLabel.TextTransparency = 0
	announceLabel.TextStrokeTransparency = 0.3
	task.delay(2.5, function()
		if announceId == myId then
			TweenService:Create(announceLabel, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end)

-------------------------------------------------------------------------------
-- Botón para abrir el menú principal (Menu.client.luau)
-------------------------------------------------------------------------------
local menuButton = Instance.new("TextButton")
menuButton.Name = "AbrirMenu"
menuButton.AnchorPoint = Vector2.new(1, 0)
menuButton.Position = UDim2.new(1, -12, 0, 84)
menuButton.Size = UDim2.fromOffset(110, 36)
menuButton.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
menuButton.TextColor3 = Color3.new(1, 1, 1)
menuButton.Font = Enum.Font.GothamBold
menuButton.TextScaled = true
menuButton.Text = "Menú"
menuButton.Parent = gui
corner(menuButton, 8)
menuButton.Activated:Connect(function()
	player:SetAttribute("InMenu", true)
end)

-- El HUD se oculta mientras el menú principal está abierto.
local function syncVisibility()
	gui.Enabled = player:GetAttribute("InMenu") ~= true
end
player:GetAttributeChangedSignal("InMenu"):Connect(syncVisibility)
syncVisibility()

-- Ayuda de controles (se puede ocultar en Ajustes)
local helpLabel = label({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -12),
	Size = UDim2.fromOffset(330, 60),
	Text = "Acércate al balón para tomarlo\nMantén clic (o R2) para tirar, suelta en la zona verde\nE (o X) para robar el balón",
	Font = Enum.Font.Gotham,
	TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Bottom,
	TextStrokeTransparency = 0.5,
}, gui)

local function syncHelp()
	helpLabel.Visible = player:GetAttribute("MostrarAyuda") ~= false
end
player:GetAttributeChangedSignal("MostrarAyuda"):Connect(syncHelp)
syncHelp()

-------------------------------------------------------------------------------
-- Panel de práctica
-------------------------------------------------------------------------------
local practice = Instance.new("Frame")
practice.Name = "Practica"
practice.AnchorPoint = Vector2.new(0.5, 0)
practice.Position = UDim2.new(0.5, 0, 0, 10)
practice.Size = UDim2.fromOffset(420, 70)
practice.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
practice.BackgroundTransparency = 0.1
practice.Visible = false
practice.Parent = gui
corner(practice, 10)

label({
	Position = UDim2.fromScale(0.04, 0.08),
	Size = UDim2.fromScale(0.6, 0.38),
	Text = "MODO PRÁCTICA",
	Font = Enum.Font.GothamBlack,
	TextColor3 = Color3.fromRGB(255, 120, 30),
	TextXAlignment = Enum.TextXAlignment.Left,
}, practice)
local practiceStats = label({
	Position = UDim2.fromScale(0.04, 0.5),
	Size = UDim2.fromScale(0.66, 0.38),
	Text = "",
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, practice)

local leave = Instance.new("TextButton")
leave.AnchorPoint = Vector2.new(1, 0.5)
leave.Position = UDim2.new(1, -10, 0.5, 0)
leave.Size = UDim2.fromScale(0.26, 0.64)
leave.BackgroundColor3 = Color3.fromRGB(255, 120, 30)
leave.TextColor3 = Color3.fromRGB(20, 20, 20)
leave.Font = Enum.Font.GothamBlack
leave.TextScaled = true
leave.Text = "SALIR"
leave.Parent = practice
corner(leave, 8)
leave.Activated:Connect(function()
	local setMode = remotes:WaitForChild("SetMode") :: RemoteFunction
	setMode:InvokeServer("Partido")
	player:SetAttribute("InMenu", true)
end)

local function refreshPractice()
	local inPractice = player:GetAttribute("Mode") == "Practica"
	practice.Visible = inPractice
	board.Visible = not inPractice and player:GetAttribute("Mode") ~= "Calle"
	local made = (player:GetAttribute("SesionAciertos") :: number?) or 0
	local shots = (player:GetAttribute("SesionTiros") :: number?) or 0
	local streak = (player:GetAttribute("Racha") :: number?) or 0
	local pct = if shots > 0 then math.round(made / shots * 100) else 0
	practiceStats.Text = string.format("Aciertos %d/%d  ·  %d%%  ·  Racha %d", made, shots, pct, streak)
end
player.AttributeChanged:Connect(function(name)
	if name == "Mode" or name == "SesionAciertos" or name == "SesionTiros" or name == "Racha" then
		refreshPractice()
	end
end)
refreshPractice()

-------------------------------------------------------------------------------
-- Panel del Modo Calle: marcador a 21 y medidor de estilo
-------------------------------------------------------------------------------
local streetState = ReplicatedStorage:WaitForChild("Calle")
local NEON_GREEN = Color3.fromRGB(57, 255, 20)
local NEON_PINK = Color3.fromRGB(255, 0, 170)

local streetPanel = Instance.new("Frame")
streetPanel.Name = "Calle"
streetPanel.AnchorPoint = Vector2.new(0.5, 0)
streetPanel.Position = UDim2.new(0.5, 0, 0, 10)
streetPanel.Size = UDim2.fromOffset(440, 66)
streetPanel.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
streetPanel.BackgroundTransparency = 0.05
streetPanel.Rotation = -1.5
streetPanel.Visible = false
streetPanel.Parent = gui
corner(streetPanel, 6)
local streetStroke = Instance.new("UIStroke")
streetStroke.Color = Color3.fromRGB(0, 230, 255)
streetStroke.Thickness = 2
streetStroke.Parent = streetPanel

local norteLabel = label({
	Position = UDim2.fromScale(0.03, 0.08),
	Size = UDim2.fromScale(0.36, 0.84),
	Text = "NORTE 0",
	Font = Enum.Font.PermanentMarker,
	TextColor3 = NEON_GREEN,
	TextXAlignment = Enum.TextXAlignment.Left,
}, streetPanel)
local surLabel = label({
	Position = UDim2.fromScale(0.61, 0.08),
	Size = UDim2.fromScale(0.36, 0.84),
	Text = "0 SUR",
	Font = Enum.Font.PermanentMarker,
	TextColor3 = NEON_PINK,
	TextXAlignment = Enum.TextXAlignment.Right,
}, streetPanel)
label({
	Position = UDim2.fromScale(0.39, 0.15),
	Size = UDim2.fromScale(0.22, 0.7),
	Text = "A 21",
	Font = Enum.Font.PermanentMarker,
	TextColor3 = Color3.fromRGB(255, 230, 0),
}, streetPanel)

-- Medidor de estilo
local styleFrame = Instance.new("Frame")
styleFrame.Name = "Estilo"
styleFrame.AnchorPoint = Vector2.new(0, 1)
styleFrame.Position = UDim2.new(0, 16, 1, -90)
styleFrame.Size = UDim2.fromOffset(240, 46)
styleFrame.BackgroundTransparency = 1
styleFrame.Visible = false
styleFrame.Parent = gui
local styleTitle = label({
	Size = UDim2.new(1, 0, 0, 20),
	Text = "ESTILO",
	Font = Enum.Font.PermanentMarker,
	TextColor3 = Color3.fromRGB(255, 230, 0),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextStrokeTransparency = 0.3,
}, styleFrame)
local styleBar = Instance.new("Frame")
styleBar.Position = UDim2.new(0, 0, 0, 24)
styleBar.Size = UDim2.new(1, 0, 0, 18)
styleBar.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
styleBar.Rotation = -2
styleBar.Parent = styleFrame
corner(styleBar, 4)
local styleFill = Instance.new("Frame")
styleFill.Size = UDim2.fromScale(0, 1)
styleFill.BackgroundColor3 = Color3.fromRGB(0, 230, 255)
styleFill.BorderSizePixel = 0
styleFill.Parent = styleBar
corner(styleFill, 4)
local styleGradient = Instance.new("UIGradient")
styleGradient.Color = ColorSequence.new(Color3.fromRGB(0, 230, 255), Color3.fromRGB(255, 0, 170))
styleGradient.Parent = styleFill

local function refreshStreet()
	local inStreet = player:GetAttribute("Mode") == "Calle"
	streetPanel.Visible = inStreet
	styleFrame.Visible = inStreet
	if inStreet then
		board.Visible = false
	elseif player:GetAttribute("Mode") ~= "Practica" then
		board.Visible = true
	end
	norteLabel.Text = "NORTE " .. tostring(streetState:GetAttribute("NorteScore") or 0)
	surLabel.Text = tostring(streetState:GetAttribute("SurScore") or 0) .. " SUR"
	local side = player:GetAttribute("CalleSide")
	streetStroke.Color = if side == "Norte" then NEON_GREEN elseif side == "Sur" then NEON_PINK else Color3.fromRGB(0, 230, 255)
	local style = (player:GetAttribute("Estilo") :: number?) or 0
	local onFire = player:GetAttribute("Fuego") == true
	TweenService:Create(styleFill, TweenInfo.new(0.25), { Size = UDim2.fromScale(if onFire then 1 else style / 100, 1) }):Play()
	styleGradient.Color = if onFire
		then ColorSequence.new(Color3.fromRGB(255, 200, 0), Color3.fromRGB(255, 40, 0))
		else ColorSequence.new(Color3.fromRGB(0, 230, 255), Color3.fromRGB(255, 0, 170))
	styleTitle.Text = if onFire then "¡EN FUEGO!" else "ESTILO  (Q = finta)"
end
streetState.AttributeChanged:Connect(refreshStreet)
player.AttributeChanged:Connect(function(name)
	if name == "Mode" or name == "CalleSide" or name == "Estilo" or name == "Fuego" then
		refreshStreet()
	end
end)
refreshStreet()

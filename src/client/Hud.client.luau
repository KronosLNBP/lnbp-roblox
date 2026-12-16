--!strict
-- Marcador, anuncios y menú para elegir equipo de la LNBP.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LNBP = require(Shared:WaitForChild("Teams"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local match = ReplicatedStorage:WaitForChild("Match")
local selectTeam = remotes:WaitForChild("SelectTeam") :: RemoteFunction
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
-- Menú de equipos
-------------------------------------------------------------------------------
local menu = Instance.new("Frame")
menu.Name = "ElegirEquipo"
menu.AnchorPoint = Vector2.new(0.5, 0.5)
menu.Position = UDim2.fromScale(0.5, 0.55)
menu.Size = UDim2.fromOffset(620, 430)
menu.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
menu.BackgroundTransparency = 0.05
menu.Parent = gui
corner(menu, 14)

local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MaxSize = Vector2.new(620, 430)
sizeLimit.Parent = menu
menu.Size = UDim2.new(0.92, 0, 0.7, 0)

label({
	Position = UDim2.fromScale(0.04, 0.03),
	Size = UDim2.fromScale(0.92, 0.09),
	Text = "Elige tu equipo de la LNBP",
	Font = Enum.Font.GothamBlack,
}, menu)

local message = label({
	Position = UDim2.fromScale(0.04, 0.12),
	Size = UDim2.fromScale(0.92, 0.06),
	Text = "El primer equipo elegido es Local y el segundo Visitante.",
	Font = Enum.Font.Gotham,
	TextColor3 = Color3.fromRGB(200, 200, 210),
}, menu)

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromScale(0.04, 0.2)
list.Size = UDim2.fromScale(0.92, 0.76)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = menu

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.48, 0, 0, 56)
grid.CellPadding = UDim2.new(0.02, 0, 0, 8)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

for index, info in LNBP.list do
	local button = Instance.new("TextButton")
	button.Name = info.id
	button.LayoutOrder = index
	button.Text = ""
	button.AutoButtonColor = true
	button.BackgroundColor3 = info.primary
	button.Parent = list
	corner(button, 8)

	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(0, 10, 1, 0)
	stripe.BackgroundColor3 = info.secondary
	stripe.BorderSizePixel = 0
	stripe.Parent = button
	corner(stripe, 8)

	local fg = textColorFor(info.primary)
	label({
		Position = UDim2.new(0, 18, 0.08, 0),
		Size = UDim2.new(1, -24, 0.5, 0),
		Text = info.name,
		Font = Enum.Font.GothamBlack,
		TextColor3 = fg,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, button)
	label({
		Position = UDim2.new(0, 18, 0.58, 0),
		Size = UDim2.new(1, -24, 0.34, 0),
		Text = info.city,
		Font = Enum.Font.Gotham,
		TextColor3 = fg,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, button)

	button.Activated:Connect(function()
		local ok, result = selectTeam:InvokeServer(info.id)
		message.Text = result
		message.TextColor3 = if ok then Color3.fromRGB(120, 230, 140) else Color3.fromRGB(255, 120, 120)
		if ok then
			task.wait(0.6)
			menu.Visible = false
		end
	end)
end

-- Botón para volver a abrir el menú
local toggle = Instance.new("TextButton")
toggle.Name = "CambiarEquipo"
toggle.AnchorPoint = Vector2.new(1, 0)
toggle.Position = UDim2.new(1, -12, 0, 84)
toggle.Size = UDim2.fromOffset(150, 36)
toggle.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
toggle.TextColor3 = Color3.new(1, 1, 1)
toggle.Font = Enum.Font.GothamBold
toggle.TextScaled = true
toggle.Text = "Cambiar equipo"
toggle.Parent = gui
corner(toggle, 8)
toggle.Activated:Connect(function()
	menu.Visible = not menu.Visible
end)

-- Ayuda de controles
label({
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

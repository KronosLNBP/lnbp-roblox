--!strict
-- Menú principal: pantalla de inicio, selección de equipo y cómo jugar.
-- Mientras está abierto, la cámara recorre la cancha y el personaje no se mueve.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LNBP = require(Shared:WaitForChild("Teams"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local match = ReplicatedStorage:WaitForChild("Match")
local selectTeam = remotes:WaitForChild("SelectTeam") :: RemoteFunction

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local BG = Color3.fromRGB(12, 15, 24)
local PANEL = Color3.fromRGB(22, 26, 40)
local ACCENT = Color3.fromRGB(255, 120, 30)
local WHITE = Color3.new(1, 1, 1)
local MUTED = Color3.fromRGB(170, 175, 190)

-------------------------------------------------------------------------------
-- Utilidades de UI
-------------------------------------------------------------------------------
local function corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
end

local function new(className: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function text(props: { [string]: any }, parent: Instance): TextLabel
	local defaults: { [string]: any } = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = WHITE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in props do
		defaults[k] = v
	end
	return new("TextLabel", defaults, parent)
end

local function button(label: string, primary: boolean, parent: Instance): TextButton
	local b = new("TextButton", {
		Text = label,
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = if primary then Color3.fromRGB(20, 20, 20) else WHITE,
		BackgroundColor3 = if primary then ACCENT else PANEL,
		AutoButtonColor = true,
		Size = UDim2.new(1, 0, 0, 52),
	}, parent)
	corner(b, 10)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
	}, b)
	if not primary then
		new("UIStroke", {
			Color = Color3.fromRGB(60, 66, 90),
			Thickness = 1.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, b)
	end
	return b
end

local function textColorFor(bg: Color3): Color3
	local lum = 0.299 * bg.R + 0.587 * bg.G + 0.114 * bg.B
	return if lum > 0.6 then Color3.fromRGB(20, 20, 20) else WHITE
end

-------------------------------------------------------------------------------
-- Pantalla base
-------------------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "MenuPrincipal",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 10,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

local shade = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = BG,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
}, gui)
new("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.45, 0.25),
		NumberSequenceKeypoint.new(1, 0.85),
	}),
}, shade)

local pages: { [string]: Frame } = {}
local function page(name: string): Frame
	local f = new("Frame", {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	pages[name] = f
	return f
end

local function showPage(name: string)
	for n, f in pages do
		f.Visible = n == name
	end
end

-------------------------------------------------------------------------------
-- Página: Inicio
-------------------------------------------------------------------------------
local home = page("Inicio")

local column = new("Frame", {
	Position = UDim2.new(0, 48, 0.5, 0),
	AnchorPoint = Vector2.new(0, 0.5),
	Size = UDim2.new(0.34, 0, 0, 470),
	BackgroundTransparency = 1,
}, home)
new("UISizeConstraint", { MinSize = Vector2.new(260, 0), MaxSize = Vector2.new(420, math.huge) }, column)

text({ Size = UDim2.new(1, 0, 0, 110), Text = "LNBP", Font = Enum.Font.GothamBlack }, column)
new("Frame", {
	Position = UDim2.new(0, 0, 0, 114),
	Size = UDim2.new(0.5, 0, 0, 6),
	BackgroundColor3 = ACCENT,
	BorderSizePixel = 0,
}, column)
text({
	Position = UDim2.new(0, 0, 0, 128),
	Size = UDim2.new(1, 0, 0, 32),
	Text = "BASQUETBOL",
	Font = Enum.Font.GothamBlack,
	TextColor3 = MUTED,
}, column)

local buttons = new("Frame", {
	Position = UDim2.new(0, 0, 0, 190),
	Size = UDim2.new(1, 0, 0, 260),
	BackgroundTransparency = 1,
}, column)
new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, buttons)

local playButton = button("JUGAR", true, buttons)
playButton.LayoutOrder = 1
local teamButton = button("ELEGIR EQUIPO", false, buttons)
teamButton.LayoutOrder = 2
local howButton = button("CÓMO JUGAR", false, buttons)
howButton.LayoutOrder = 3

-- Tarjeta del partido actual
local matchCard = new("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -40, 1, -40),
	Size = UDim2.fromOffset(340, 150),
	BackgroundColor3 = PANEL,
	BackgroundTransparency = 0.1,
}, home)
corner(matchCard, 14)
new("UIPadding", {
	PaddingTop = UDim.new(0, 14),
	PaddingBottom = UDim.new(0, 14),
	PaddingLeft = UDim.new(0, 16),
	PaddingRight = UDim.new(0, 16),
}, matchCard)
text({ Size = UDim2.new(1, 0, 0, 20), Text = "PARTIDO EN LA CANCHA", TextColor3 = MUTED }, matchCard)
local matchTeams = text({
	Position = UDim2.new(0, 0, 0, 30),
	Size = UDim2.new(1, 0, 0, 30),
	Text = "",
	Font = Enum.Font.GothamBlack,
}, matchCard)
local matchScore = text({
	Position = UDim2.new(0, 0, 0, 64),
	Size = UDim2.new(1, 0, 0, 30),
	Text = "",
	Font = Enum.Font.GothamBlack,
	TextColor3 = ACCENT,
}, matchCard)
local matchStatus = text({
	Position = UDim2.new(0, 0, 0, 100),
	Size = UDim2.new(1, 0, 0, 20),
	Text = "",
	Font = Enum.Font.Gotham,
	TextColor3 = MUTED,
}, matchCard)

local function teamName(side: string): string
	local info = LNBP.get(match:GetAttribute(side .. "TeamId") :: string)
	return if info then info.name else "Libre"
end

local function refreshMatchCard()
	matchTeams.Text = teamName("Home") .. "  vs  " .. teamName("Away")
	matchScore.Text = string.format("%d  -  %d", match:GetAttribute("HomeScore") or 0, match:GetAttribute("AwayScore") or 0)
	local status = match:GetAttribute("Status") :: string? or ""
	local t = match:GetAttribute("TimeLeft") :: number? or 0
	matchStatus.Text = if status == "Jugando"
		then string.format("Cuarto %d · %d:%02d", match:GetAttribute("Quarter") or 1, t // 60, t % 60)
		else status
end

-------------------------------------------------------------------------------
-- Página: Elegir equipo
-------------------------------------------------------------------------------
local teamsPage = page("Equipos")

local teamsPanel = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.92, 0.86),
	BackgroundColor3 = BG,
	BackgroundTransparency = 0.05,
}, teamsPage)
corner(teamsPanel, 16)
new("UISizeConstraint", { MaxSize = Vector2.new(1000, 620) }, teamsPanel)
new("UIPadding", {
	PaddingTop = UDim.new(0, 20),
	PaddingBottom = UDim.new(0, 20),
	PaddingLeft = UDim.new(0, 20),
	PaddingRight = UDim.new(0, 20),
}, teamsPanel)

text({ Size = UDim2.new(0.6, 0, 0, 36), Text = "ELIGE TU EQUIPO", Font = Enum.Font.GothamBlack }, teamsPanel)
local backFromTeams = button("← VOLVER", false, teamsPanel)
backFromTeams.AnchorPoint = Vector2.new(1, 0)
backFromTeams.Position = UDim2.new(1, 0, 0, 0)
backFromTeams.Size = UDim2.fromOffset(130, 38)
text({
	Position = UDim2.new(0, 0, 0, 42),
	Size = UDim2.new(0.6, 0, 0, 18),
	Text = "El primer equipo elegido es Local y el segundo Visitante.",
	Font = Enum.Font.Gotham,
	TextColor3 = MUTED,
}, teamsPanel)

local grid = new("ScrollingFrame", {
	Position = UDim2.new(0, 0, 0, 72),
	Size = UDim2.new(0.6, 0, 1, -72),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, teamsPanel)
new("UIGridLayout", {
	CellSize = UDim2.new(0.31, 0, 0, 78),
	CellPadding = UDim2.new(0.02, 0, 0, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, grid)

-- Vista previa del equipo seleccionado
local preview = new("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 72),
	Size = UDim2.new(0.37, 0, 1, -72),
	BackgroundColor3 = PANEL,
}, teamsPanel)
corner(preview, 14)
local previewBanner = new("Frame", {
	Size = UDim2.new(1, 0, 0.45, 0),
	BackgroundColor3 = PANEL,
}, preview)
corner(previewBanner, 14)
local previewStripe = new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(1, 0, 0, 12),
	BackgroundColor3 = PANEL,
	BorderSizePixel = 0,
}, previewBanner)
local previewShort = text({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromScale(0.8, 0.5),
	Text = "?",
	Font = Enum.Font.GothamBlack,
	TextXAlignment = Enum.TextXAlignment.Center,
}, previewBanner)
local previewName = text({
	Position = UDim2.new(0.06, 0, 0.49, 0),
	Size = UDim2.new(0.88, 0, 0.09, 0),
	Text = "Selecciona un equipo",
	Font = Enum.Font.GothamBlack,
}, preview)
local previewCity = text({
	Position = UDim2.new(0.06, 0, 0.59, 0),
	Size = UDim2.new(0.88, 0, 0.06, 0),
	Text = "",
	Font = Enum.Font.Gotham,
	TextColor3 = MUTED,
}, preview)
local previewSide = text({
	Position = UDim2.new(0.06, 0, 0.67, 0),
	Size = UDim2.new(0.88, 0, 0.06, 0),
	Text = "",
	Font = Enum.Font.GothamBold,
	TextColor3 = ACCENT,
}, preview)
local feedback = text({
	Position = UDim2.new(0.06, 0, 0.74, 0),
	Size = UDim2.new(0.88, 0, 0.07, 0),
	Text = "",
	Font = Enum.Font.Gotham,
	TextWrapped = true,
}, preview)
local confirm = button("¡A JUGAR!", true, preview)
confirm.AnchorPoint = Vector2.new(0.5, 1)
confirm.Position = UDim2.new(0.5, 0, 1, -14)
confirm.Size = UDim2.new(0.88, 0, 0, 52)

local selectedId: string? = nil
local cards: { [string]: { button: TextButton, badge: TextLabel, stroke: UIStroke } } = {}

local function sideOf(teamId: string): string?
	if match:GetAttribute("HomeTeamId") == teamId then
		return "Local"
	elseif match:GetAttribute("AwayTeamId") == teamId then
		return "Visitante"
	end
	return nil
end

local function bothTaken(): boolean
	return match:GetAttribute("HomeTeamId") ~= "" and match:GetAttribute("AwayTeamId") ~= ""
end

local function refreshCards()
	for id, card in cards do
		local side = sideOf(id)
		local mine = player:GetAttribute("TeamId") == id and player:GetAttribute("Side") ~= nil
		card.badge.Text = if mine then "TU EQUIPO" elseif side then string.upper(side) else ""
		card.badge.Visible = card.badge.Text ~= ""
		card.button.BackgroundTransparency = if bothTaken() and not side then 0.55 else 0
		card.stroke.Enabled = id == selectedId
	end
	local info = LNBP.get(selectedId)
	if info then
		local side = sideOf(info.id)
		previewSide.Text = if side
			then "Jugarías como " .. side
			elseif bothTaken() then "Ya hay dos equipos en la cancha"
			elseif match:GetAttribute("HomeTeamId") == "" then "Jugarías como Local"
			else "Jugarías como Visitante"
	else
		previewSide.Text = ""
	end
end

local function selectCard(id: string)
	local info = LNBP.get(id)
	if not info then
		return
	end
	selectedId = id
	previewBanner.BackgroundColor3 = info.primary
	previewStripe.BackgroundColor3 = info.secondary
	previewShort.Text = info.short
	previewShort.TextColor3 = textColorFor(info.primary)
	previewName.Text = info.name
	previewCity.Text = info.city
	feedback.Text = ""
	refreshCards()
end

for index, info in LNBP.list do
	local b = new("TextButton", {
		Name = info.id,
		LayoutOrder = index,
		Text = "",
		AutoButtonColor = true,
		BackgroundColor3 = info.primary,
	}, grid)
	corner(b, 10)
	local stroke = new("UIStroke", {
		Color = WHITE,
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Enabled = false,
	}, b)
	new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 8),
		BackgroundColor3 = info.secondary,
		BorderSizePixel = 0,
	}, b)
	local fg = textColorFor(info.primary)
	text({
		Position = UDim2.new(0, 10, 0, 8),
		Size = UDim2.new(1, -20, 0, 26),
		Text = info.name,
		Font = Enum.Font.GothamBlack,
		TextColor3 = fg,
	}, b)
	text({
		Position = UDim2.new(0, 10, 0, 38),
		Size = UDim2.new(1, -20, 0, 18),
		Text = info.city,
		Font = Enum.Font.Gotham,
		TextColor3 = fg,
	}, b)
	local badge = text({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -6, 0, -8),
		Size = UDim2.fromOffset(84, 18),
		Text = "",
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.fromRGB(20, 20, 20),
		BackgroundTransparency = 0,
		BackgroundColor3 = ACCENT,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 3,
	}, b)
	corner(badge, 6)
	cards[info.id] = { button = b, badge = badge, stroke = stroke }
	b.Activated:Connect(function()
		selectCard(info.id)
	end)
end

-------------------------------------------------------------------------------
-- Página: Cómo jugar
-------------------------------------------------------------------------------
local howPage = page("ComoJugar")
local howPanel = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.9, 0.8),
	BackgroundColor3 = BG,
	BackgroundTransparency = 0.05,
}, howPage)
corner(howPanel, 16)
new("UISizeConstraint", { MaxSize = Vector2.new(640, 520) }, howPanel)
new("UIPadding", {
	PaddingTop = UDim.new(0, 24),
	PaddingBottom = UDim.new(0, 24),
	PaddingLeft = UDim.new(0, 28),
	PaddingRight = UDim.new(0, 28),
}, howPanel)
text({ Size = UDim2.new(1, 0, 0, 36), Text = "CÓMO JUGAR", Font = Enum.Font.GothamBlack }, howPanel)

local rows = {
	{ "Tomar el balón", "Acércate al balón y lo agarras solo." },
	{ "Tirar", "Mantén clic (R2 o botón Tirar) y suelta en la zona verde." },
	{ "Triples", "Desde fuera del arco la canasta vale 3 puntos." },
	{ "Robar", "Pulsa E (o X) junto a un rival que tenga el balón." },
	{ "Partido", "4 cuartos de 3 minutos. Gana quien anote más." },
}
local list = new("Frame", {
	Position = UDim2.new(0, 0, 0, 56),
	Size = UDim2.new(1, 0, 1, -130),
	BackgroundTransparency = 1,
}, howPanel)
new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, list)
for i, row in rows do
	local r = new("Frame", {
		LayoutOrder = i,
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = PANEL,
	}, list)
	corner(r, 10)
	text({
		Position = UDim2.new(0, 14, 0, 6),
		Size = UDim2.new(0.3, -14, 1, -12),
		Text = row[1],
		Font = Enum.Font.GothamBlack,
		TextColor3 = ACCENT,
	}, r)
	text({
		Position = UDim2.new(0.3, 0, 0, 10),
		Size = UDim2.new(0.7, -14, 1, -20),
		Text = row[2],
		Font = Enum.Font.Gotham,
	}, r)
end
local backFromHow = button("← VOLVER", false, howPanel)
backFromHow.AnchorPoint = Vector2.new(0.5, 1)
backFromHow.Position = UDim2.new(0.5, 0, 1, 0)
backFromHow.Size = UDim2.new(0.5, 0, 0, 48)

-------------------------------------------------------------------------------
-- Abrir y cerrar el menú
-------------------------------------------------------------------------------
local function getControls(): any
	local ok, controls = pcall(function()
		local module = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: ModuleScript) :: any
		return module:GetControls()
	end)
	return if ok then controls else nil
end
local controls = getControls()

local orbitConnection: RBXScriptConnection? = nil
local orbitAngle = 0

local function startOrbit()
	if orbitConnection then
		return
	end
	camera.CameraType = Enum.CameraType.Scriptable
	orbitConnection = RunService.RenderStepped:Connect(function(dt)
		orbitAngle += dt * 0.08
		local eye = Vector3.new(math.cos(orbitAngle) * 70, 32, math.sin(orbitAngle) * 50)
		camera.CFrame = CFrame.lookAt(eye, Vector3.new(0, 4, 0))
	end)
end

local function stopOrbit()
	if orbitConnection then
		orbitConnection:Disconnect()
		orbitConnection = nil
	end
	camera.CameraType = Enum.CameraType.Custom
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		camera.CameraSubject = humanoid
	end
end

local function hasTeam(): boolean
	return player:GetAttribute("Side") ~= nil
end

local function refreshHome()
	playButton.Text = if hasTeam() then "CONTINUAR" else "JUGAR"
	refreshMatchCard()
end

local function applyMenuState()
	local open = player:GetAttribute("InMenu") == true
	gui.Enabled = open
	if open then
		if controls then
			controls:Disable()
		end
		showPage("Inicio")
		refreshHome()
		startOrbit()
		shade.BackgroundTransparency = 1
		TweenService:Create(shade, TweenInfo.new(0.4), { BackgroundTransparency = 0.15 }):Play()
	else
		if controls then
			controls:Enable()
		end
		stopOrbit()
	end
end

player:GetAttributeChangedSignal("InMenu"):Connect(applyMenuState)

local function closeMenu()
	player:SetAttribute("InMenu", false)
end

local function openTeams()
	showPage("Equipos")
	if not selectedId then
		local current = player:GetAttribute("TeamId") :: string?
		selectCard(if current and current ~= "" then current else LNBP.list[1].id)
	else
		refreshCards()
	end
end

playButton.Activated:Connect(function()
	if hasTeam() then
		closeMenu()
	else
		openTeams()
	end
end)
teamButton.Activated:Connect(openTeams)
howButton.Activated:Connect(function()
	showPage("ComoJugar")
end)
backFromTeams.Activated:Connect(function()
	showPage("Inicio")
	refreshHome()
end)
backFromHow.Activated:Connect(function()
	showPage("Inicio")
end)

local busy = false
confirm.Activated:Connect(function()
	if busy or not selectedId then
		return
	end
	busy = true
	confirm.Text = "..."
	local ok, result = selectTeam:InvokeServer(selectedId)
	confirm.Text = "¡A JUGAR!"
	busy = false
	feedback.Text = result
	feedback.TextColor3 = if ok then Color3.fromRGB(120, 230, 140) else Color3.fromRGB(255, 120, 120)
	refreshCards()
	if ok then
		task.wait(0.5)
		closeMenu()
	end
end)

match.AttributeChanged:Connect(function()
	if gui.Enabled then
		refreshMatchCard()
		refreshCards()
	end
end)
player.AttributeChanged:Connect(function(name)
	if name == "Side" or name == "TeamId" then
		refreshHome()
		refreshCards()
	end
end)

-- Si reapareces con el menú abierto, la cámara sigue en modo menú.
player.CharacterAdded:Connect(function()
	if player:GetAttribute("InMenu") == true then
		task.defer(function()
			if controls then
				controls:Disable()
			end
			if orbitConnection then
				orbitConnection:Disconnect()
				orbitConnection = nil
			end
			startOrbit()
		end)
	end
end)

-- El menú se abre al entrar al juego.
player:SetAttribute("InMenu", true)
applyMenuState()

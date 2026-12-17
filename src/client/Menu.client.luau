--!strict
-- Menú principal: pantalla de inicio, selección de equipo y cómo jugar.
-- Mientras está abierto, la cámara recorre la cancha y el personaje no se mueve.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LNBP = require(Shared:WaitForChild("Teams"))
local Venues = require(Shared:WaitForChild("Venues"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local match = ReplicatedStorage:WaitForChild("Match")
local selectTeam = remotes:WaitForChild("SelectTeam") :: RemoteFunction
local selectVenue = remotes:WaitForChild("SelectVenue") :: RemoteFunction
local setMode = remotes:WaitForChild("SetMode") :: RemoteFunction
local saveSetting = remotes:WaitForChild("SaveSetting") :: RemoteEvent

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
	b.Activated:Connect(function()
		Sound.play("click")
	end)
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
	Size = UDim2.new(0.34, 0, 0, 610),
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
	Position = UDim2.new(0, 0, 0, 180),
	Size = UDim2.new(1, 0, 0, 430),
	BackgroundTransparency = 1,
}, column)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, buttons)

local function menuButton(label: string, primary: boolean, order: number): TextButton
	local b = button(label, primary, buttons)
	b.LayoutOrder = order
	b.Size = UDim2.new(1, 0, 0, if primary then 52 else 42)
	return b
end
local playButton = menuButton("JUGAR", true, 1)
local streetButton = menuButton("MODO CALLE", false, 2)
streetButton.Font = Enum.Font.PermanentMarker
streetButton.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
streetButton.TextColor3 = Color3.fromRGB(57, 255, 20)
local streetStroke = streetButton:FindFirstChildOfClass("UIStroke")
if streetStroke then
	streetStroke.Color = Color3.fromRGB(255, 0, 170)
	streetStroke.Thickness = 2
end
local practiceButton = menuButton("PRÁCTICA", false, 3)
local teamButton = menuButton("ELEGIR EQUIPO", false, 4)
local venueButton = menuButton("SEDES", false, 5)
local statsButton = menuButton("ESTADÍSTICAS", false, 6)
local settingsButton = menuButton("AJUSTES", false, 7)
local howButton = menuButton("CÓMO JUGAR", false, 8)

-- Tarjeta del partido actual
local matchCard = new("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -40, 1, -40),
	Size = UDim2.fromOffset(360, 176),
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
local matchVenue = text({
	Position = UDim2.new(0, 0, 0, 124),
	Size = UDim2.new(1, 0, 0, 18),
	Text = "",
	Font = Enum.Font.GothamBold,
	TextColor3 = WHITE,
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
	local venue = Venues.get(match:GetAttribute("VenueId") :: string)
	matchVenue.Text = if venue then "Sede: " .. venue.name .. ", " .. venue.city else ""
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
	Size = UDim2.fromScale(0.9, 0.9),
	BackgroundColor3 = BG,
	BackgroundTransparency = 0.05,
}, howPage)
corner(howPanel, 16)
new("UISizeConstraint", { MaxSize = Vector2.new(680, 640) }, howPanel)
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
	{ "Práctica", "Cancha aparte con balones para ti. Cuenta tus aciertos." },
	{ "Modo Calle", "Norte vs Sur a 21. Q (o Y) = finta; llena el estilo para el tiro de fuego." },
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
-- Páginas con panel central y botón de volver
-------------------------------------------------------------------------------
local function panelPage(name: string, title: string, maxSize: Vector2): (Frame, Frame, TextButton)
	local pg = page(name)
	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.86),
		BackgroundColor3 = BG,
		BackgroundTransparency = 0.05,
	}, pg)
	corner(panel, 16)
	new("UISizeConstraint", { MaxSize = maxSize }, panel)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 20),
		PaddingBottom = UDim.new(0, 20),
		PaddingLeft = UDim.new(0, 20),
		PaddingRight = UDim.new(0, 20),
	}, panel)
	text({ Size = UDim2.new(0.7, 0, 0, 36), Text = title, Font = Enum.Font.GothamBlack }, panel)
	local back = button("← VOLVER", false, panel)
	back.AnchorPoint = Vector2.new(1, 0)
	back.Position = UDim2.new(1, 0, 0, 0)
	back.Size = UDim2.fromOffset(130, 38)
	return pg, panel, back
end

-------------------------------------------------------------------------------
-- Página: Sedes
-------------------------------------------------------------------------------
local _venuesPage, venuesPanel, backFromVenues = panelPage("Sedes", "SEDES", Vector2.new(1000, 620))
local venueMessage = text({
	Position = UDim2.new(0, 0, 0, 42),
	Size = UDim2.new(0.7, 0, 0, 18),
	Text = "Elige dónde se juega. Si nadie elige, se juega en la casa del equipo local.",
	Font = Enum.Font.Gotham,
	TextColor3 = MUTED,
}, venuesPanel)
local venueGrid = new("ScrollingFrame", {
	Position = UDim2.new(0, 0, 0, 72),
	Size = UDim2.new(1, 0, 1, -72),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, venuesPanel)
new("UIGridLayout", {
	CellSize = UDim2.new(0.485, 0, 0, 120),
	CellPadding = UDim2.new(0.03, 0, 0, 12),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, venueGrid)

local venueCards: { [string]: { stroke: UIStroke, play: TextButton } } = {}
for index, venue in Venues.list do
	local card = new("Frame", { LayoutOrder = index, BackgroundColor3 = PANEL }, venueGrid)
	corner(card, 12)
	local stroke = new("UIStroke", { Color = ACCENT, Thickness = 3, Enabled = false }, card)
	local band = new("Frame", { Size = UDim2.new(0, 14, 1, 0), BackgroundColor3 = venue.standsA, BorderSizePixel = 0 }, card)
	corner(band, 12)
	new("Frame", {
		Position = UDim2.new(0, 14, 0, 0),
		Size = UDim2.new(0, 8, 1, 0),
		BackgroundColor3 = venue.standsB,
		BorderSizePixel = 0,
	}, card)
	local team = LNBP.get(venue.teamId)
	text({
		Position = UDim2.new(0, 34, 0, 12),
		Size = UDim2.new(1, -46, 0, 24),
		Text = venue.name,
		Font = Enum.Font.GothamBlack,
	}, card)
	text({
		Position = UDim2.new(0, 34, 0, 40),
		Size = UDim2.new(1, -46, 0, 18),
		Text = venue.city .. (if team then "  ·  Casa de " .. team.name else ""),
		Font = Enum.Font.Gotham,
		TextColor3 = MUTED,
	}, card)
	text({
		Position = UDim2.new(0, 34, 0, 62),
		Size = UDim2.new(0.5, 0, 0, 16),
		Text = string.format("Aforo aprox. %s", tostring(venue.capacity)),
		Font = Enum.Font.Gotham,
		TextColor3 = MUTED,
	}, card)
	local play = button("JUGAR AQUÍ", true, card)
	play.AnchorPoint = Vector2.new(1, 1)
	play.Position = UDim2.new(1, -12, 1, -12)
	play.Size = UDim2.new(0.42, 0, 0, 36)
	venueCards[venue.id] = { stroke = stroke, play = play }
	play.Activated:Connect(function()
		local ok, result = selectVenue:InvokeServer(venue.id)
		venueMessage.Text = result
		venueMessage.TextColor3 = if ok then Color3.fromRGB(120, 230, 140) else Color3.fromRGB(255, 120, 120)
	end)
end

local function refreshVenues()
	local current = match:GetAttribute("VenueId")
	for id, card in venueCards do
		local isCurrent = id == current
		card.stroke.Enabled = isCurrent
		card.play.Text = if isCurrent then "SEDE ACTUAL" else "JUGAR AQUÍ"
		card.play.AutoButtonColor = not isCurrent
	end
end

-------------------------------------------------------------------------------
-- Página: Estadísticas
-------------------------------------------------------------------------------
local statsPage, statsPanel, backFromStats = panelPage("Estadisticas", "ESTADÍSTICAS", Vector2.new(1000, 620))

text({
	Position = UDim2.new(0, 0, 0, 56),
	Size = UDim2.new(0.45, 0, 0, 22),
	Text = "TU CARRERA",
	TextColor3 = ACCENT,
	Font = Enum.Font.GothamBlack,
}, statsPanel)
local careerGrid = new("Frame", {
	Position = UDim2.new(0, 0, 0, 86),
	Size = UDim2.new(0.45, 0, 1, -86),
	BackgroundTransparency = 1,
}, statsPanel)
new("UIGridLayout", {
	CellSize = UDim2.new(0.48, 0, 0, 70),
	CellPadding = UDim2.new(0.04, 0, 0, 10),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, careerGrid)

local careerTiles: { [string]: TextLabel } = {}
for i, tile in {
	{ "jugados", "Partidos" },
	{ "ganados", "Ganados" },
	{ "puntos", "Puntos" },
	{ "triples", "Triples" },
	{ "robos", "Robos" },
	{ "tiro", "% de tiro" },
	{ "practica", "% práctica" },
	{ "tiros", "Tiros" },
} do
	local f = new("Frame", { LayoutOrder = i, BackgroundColor3 = PANEL }, careerGrid)
	corner(f, 10)
	careerTiles[tile[1]] = text({
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(1, -24, 0, 34),
		Text = "0",
		Font = Enum.Font.GothamBlack,
	}, f)
	text({
		Position = UDim2.new(0, 12, 0, 44),
		Size = UDim2.new(1, -24, 0, 16),
		Text = tile[2],
		Font = Enum.Font.Gotham,
		TextColor3 = MUTED,
	}, f)
end

text({
	Position = UDim2.new(0.5, 0, 0, 56),
	Size = UDim2.new(0.5, 0, 0, 22),
	Text = "ESTE PARTIDO",
	TextColor3 = ACCENT,
	Font = Enum.Font.GothamBlack,
}, statsPanel)
local boxHeader = new("Frame", {
	Position = UDim2.new(0.5, 0, 0, 86),
	Size = UDim2.new(0.5, 0, 0, 22),
	BackgroundTransparency = 1,
}, statsPanel)
local boxList = new("ScrollingFrame", {
	Position = UDim2.new(0.5, 0, 0, 112),
	Size = UDim2.new(0.5, 0, 1, -112),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, statsPanel)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, boxList)

local COLUMNS = { { "Jugador", 0.46 }, { "Eq.", 0.15 }, { "PTS", 0.13 }, { "3P", 0.13 }, { "ROB", 0.13 } }
local function boxRow(parent: Instance, values: { string }, color: Color3, bold: boolean)
	local x = 0
	for i, col in COLUMNS do
		text({
			Position = UDim2.new(x, 8, 0, 0),
			Size = UDim2.new(col[2], -8, 1, 0),
			Text = values[i],
			Font = if bold then Enum.Font.GothamBlack else Enum.Font.GothamBold,
			TextColor3 = color,
			TextXAlignment = if i == 1 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,
		}, parent)
		x += col[2]
	end
end
boxRow(boxHeader, { "Jugador", "Eq.", "PTS", "3P", "ROB" }, MUTED, true)

local function statOf(p: Player, name: string): number
	local config = p:FindFirstChild("Estadisticas")
	return if config then (config:GetAttribute(name) :: number?) or 0 else 0
end

local function pct(a: number, b: number): string
	return if b > 0 then tostring(math.round(a / b * 100)) .. "%" else "-"
end

local function refreshStats()
	careerTiles.jugados.Text = tostring(statOf(player, "PartidosJugados"))
	careerTiles.ganados.Text = tostring(statOf(player, "PartidosGanados"))
	careerTiles.puntos.Text = tostring(statOf(player, "Puntos"))
	careerTiles.triples.Text = tostring(statOf(player, "Triples"))
	careerTiles.robos.Text = tostring(statOf(player, "Robos"))
	careerTiles.tiros.Text = tostring(statOf(player, "Tiros"))
	careerTiles.tiro.Text = pct(statOf(player, "Canastas"), statOf(player, "Tiros"))
	careerTiles.practica.Text = pct(statOf(player, "PracticaAciertos"), statOf(player, "PracticaTiros"))

	for _, child in boxList:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local rowsData = {}
	for _, p in Players:GetPlayers() do
		local side = p:GetAttribute("Side")
		if side then
			table.insert(rowsData, { player = p, side = side, pts = statOf(p, "PartidoPuntos") })
		end
	end
	table.sort(rowsData, function(a, b)
		return a.pts > b.pts
	end)
	for i, row in rowsData do
		local info = LNBP.get(match:GetAttribute(row.side .. "TeamId") :: string)
		local f = new("Frame", {
			LayoutOrder = i,
			Size = UDim2.new(1, -8, 0, 34),
			BackgroundColor3 = if info then info.primary else PANEL,
		}, boxList)
		corner(f, 8)
		boxRow(f, {
			row.player.DisplayName,
			if info then info.short else "-",
			tostring(row.pts),
			tostring(statOf(row.player, "PartidoTriples")),
			tostring(statOf(row.player, "PartidoRobos")),
		}, if info then textColorFor(info.primary) else WHITE, false)
	end
	if #rowsData == 0 then
		local f = new("Frame", { Size = UDim2.new(1, -8, 0, 34), BackgroundTransparency = 1 }, boxList)
		text({ Size = UDim2.fromScale(1, 1), Text = "Nadie está jugando todavía.", Font = Enum.Font.Gotham, TextColor3 = MUTED }, f)
	end
end

-------------------------------------------------------------------------------
-- Página: Ajustes
-------------------------------------------------------------------------------
local _settingsPage, settingsPanel, backFromSettings = panelPage("Ajustes", "AJUSTES", Vector2.new(620, 460))
local settingsList = new("Frame", {
	Position = UDim2.new(0, 0, 0, 60),
	Size = UDim2.new(1, 0, 1, -60),
	BackgroundTransparency = 1,
}, settingsPanel)
new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }, settingsList)

local function changeSetting(name: string, value: any)
	player:SetAttribute(name, value) -- se aplica al instante en este cliente
	saveSetting:FireServer(name, value) -- y el servidor lo guarda
end

local function settingRow(order: number, title: string, note: string?): Frame
	local row = new("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = PANEL }, settingsList)
	corner(row, 10)
	text({
		Position = UDim2.new(0, 16, 0, if note then 10 else 18),
		Size = UDim2.new(0.5, 0, 0, 26),
		Text = title,
		Font = Enum.Font.GothamBlack,
	}, row)
	if note then
		text({
			Position = UDim2.new(0, 16, 0, 38),
			Size = UDim2.new(0.55, 0, 0, 16),
			Text = note,
			Font = Enum.Font.Gotham,
			TextColor3 = MUTED,
		}, row)
	end
	return row
end

local function volumeRow(order: number, title: string, attribute: string, note: string?)
	local row = settingRow(order, title, note)
	local value = text({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -70, 0.5, 0),
		Size = UDim2.fromOffset(80, 30),
		Text = "",
		Font = Enum.Font.GothamBlack,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, row)
	local minus = button("–", false, row)
	minus.AnchorPoint = Vector2.new(1, 0.5)
	minus.Position = UDim2.new(1, -156, 0.5, 0)
	minus.Size = UDim2.fromOffset(48, 40)
	local plus = button("+", false, row)
	plus.AnchorPoint = Vector2.new(1, 0.5)
	plus.Position = UDim2.new(1, -12, 0.5, 0)
	plus.Size = UDim2.fromOffset(48, 40)
	local function current(): number
		return (player:GetAttribute(attribute) :: number?) or 0.5
	end
	local function refresh()
		value.Text = tostring(math.round(current() * 100)) .. "%"
	end
	minus.Activated:Connect(function()
		changeSetting(attribute, math.clamp(math.round(current() * 10 - 1) / 10, 0, 1))
	end)
	plus.Activated:Connect(function()
		changeSetting(attribute, math.clamp(math.round(current() * 10 + 1) / 10, 0, 1))
	end)
	player:GetAttributeChangedSignal(attribute):Connect(refresh)
	refresh()
end

volumeRow(1, "Efectos", "VolumenEfectos", "Canastas, robos, chicharra y botones")
volumeRow(
	2,
	"Música",
	"VolumenMusica",
	if Sound.hasMusic then "Música de fondo" else "Agrega un ID de música en Config.luau"
)

local helpRow = settingRow(3, "Ayuda de controles", "Texto de controles en la esquina")
local helpToggle = button("", false, helpRow)
helpToggle.AnchorPoint = Vector2.new(1, 0.5)
helpToggle.Position = UDim2.new(1, -12, 0.5, 0)
helpToggle.Size = UDim2.fromOffset(110, 40)
local function refreshHelpToggle()
	local on = player:GetAttribute("MostrarAyuda") ~= false
	helpToggle.Text = if on then "SÍ" else "NO"
	helpToggle.BackgroundColor3 = if on then Color3.fromRGB(40, 150, 80) else PANEL
end
helpToggle.Activated:Connect(function()
	changeSetting("MostrarAyuda", player:GetAttribute("MostrarAyuda") == false)
end)
player:GetAttributeChangedSignal("MostrarAyuda"):Connect(refreshHelpToggle)
refreshHelpToggle()

local saveNote = settingRow(4, "Guardado", "Tus ajustes y estadísticas se guardan en tu cuenta")
saveNote.BackgroundTransparency = 0.5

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
		local eye = Vector3.new(math.cos(orbitAngle) * 55, 26, math.sin(orbitAngle) * 36)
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
	playButton.Text = if hasTeam() and player:GetAttribute("Mode") == "Partido" then "CONTINUAR" else "JUGAR"
	practiceButton.Text = if player:GetAttribute("Mode") == "Practica" then "SEGUIR PRACTICANDO" else "PRÁCTICA"
	streetButton.Text = if player:GetAttribute("Mode") == "Calle" then "SEGUIR EN LA CALLE" else "MODO CALLE"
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

local function inPractice(): boolean
	return player:GetAttribute("Mode") == "Practica"
end

playButton.Activated:Connect(function()
	if inPractice() or player:GetAttribute("Mode") == "Calle" then
		setMode:InvokeServer("Partido")
	end
	if hasTeam() then
		closeMenu()
	else
		openTeams()
	end
end)
streetButton.Activated:Connect(function()
	streetButton.Text = "..."
	setMode:InvokeServer("Calle")
	streetButton.Text = "MODO CALLE"
	closeMenu()
end)
practiceButton.Activated:Connect(function()
	practiceButton.Text = "..."
	setMode:InvokeServer("Practica")
	practiceButton.Text = "PRÁCTICA"
	closeMenu()
end)
venueButton.Activated:Connect(function()
	refreshVenues()
	showPage("Sedes")
end)
statsButton.Activated:Connect(function()
	refreshStats()
	showPage("Estadisticas")
end)
settingsButton.Activated:Connect(function()
	showPage("Ajustes")
end)
for _, back in { backFromVenues, backFromStats, backFromSettings } do
	back.Activated:Connect(function()
		showPage("Inicio")
		refreshHome()
	end)
end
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
		refreshVenues()
	end
end)

-- Las estadísticas se actualizan cada segundo mientras la página está abierta.
task.spawn(function()
	while true do
		task.wait(1)
		if gui.Enabled and statsPage.Visible then
			refreshStats()
		end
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

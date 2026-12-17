--!strict
-- Construye la cancha completa por código: piso, líneas FIBA, tableros,
-- aros, redes, gradas y el punto de aparición.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Venues = require(ReplicatedStorage.Shared.Venues)

type Venue = Venues.Venue

local L = Config.COURT_LENGTH
local W = Config.COURT_WIDTH
local LINE = Config.LINE_WIDTH

local WOOD = Color3.fromRGB(214, 167, 112)
local WOOD_DARK = Color3.fromRGB(190, 140, 90)
local LINE_COLOR = Color3.fromRGB(250, 250, 250)

export type Hoop = {
	side: number, -- -1 o 1 según el lado de la cancha
	rimCenter: Vector3,
	paint: BasePart,
}

local Court = {}

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

-- Línea pintada sobre el piso entre dos puntos (x, z).
local function line(a: Vector2, b: Vector2, parent: Instance)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	if len < 0.01 then
		return
	end
	local angle = math.atan2(b.Y - a.Y, b.X - a.X)
	part({
		Name = "Linea",
		Size = Vector3.new(len + LINE * 0.5, 0.05, LINE),
		CFrame = CFrame.new(mid.X, 0.025, mid.Y) * CFrame.Angles(0, -angle, 0),
		Color = LINE_COLOR,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	}, parent)
end

-- Arco de círculo con centro (x, z), de a0 a a1 radianes.
local function arc(center: Vector2, radius: number, a0: number, a1: number, segments: number, parent: Instance)
	local prev = center + Vector2.new(math.cos(a0), math.sin(a0)) * radius
	for i = 1, segments do
		local a = a0 + (a1 - a0) * (i / segments)
		local nextPoint = center + Vector2.new(math.cos(a), math.sin(a)) * radius
		line(prev, nextPoint, parent)
		prev = nextPoint
	end
end

local function buildFloor(model: Model, venue: Venue?)
	-- Zona exterior (apron) y duela.
	part({
		Name = "Apron",
		Size = Vector3.new(L + 40, 2, W + 30),
		CFrame = CFrame.new(0, -1.05, 0),
		Color = if venue then venue.apron else Color3.fromRGB(40, 44, 52),
		Material = Enum.Material.Concrete,
	}, model)
	part({
		Name = "Duela",
		Size = Vector3.new(L + 8, 2, W + 8),
		CFrame = CFrame.new(0, -1, 0),
		Color = if venue then venue.wood else WOOD,
		Material = Enum.Material.WoodPlanks,
	}, model)

	-- Logo LNBP en texto (sin logos oficiales) al centro.
	local center = part({
		Name = "CentroLNBP",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.04, Config.CIRCLE_RADIUS * 2, Config.CIRCLE_RADIUS * 2),
		CFrame = CFrame.new(0, 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = WOOD_DARK,
		Material = Enum.Material.WoodPlanks,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	}, model)
	center.Name = "CentroLNBP"

	local label = part({
		Name = "TextoLNBP",
		Size = Vector3.new(Config.CIRCLE_RADIUS * 1.4, 0.05, Config.CIRCLE_RADIUS * 0.7),
		CFrame = CFrame.new(0, 0.03, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	}, model)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = label
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = "LNBP"
	text.TextScaled = true
	text.Font = Enum.Font.GothamBlack
	text.TextColor3 = Color3.fromRGB(255, 255, 255)
	text.Rotation = 90
	text.Parent = gui
end

local function buildLines(model: Model)
	local hx, hz = L / 2, W / 2
	-- Perímetro
	line(Vector2.new(-hx, -hz), Vector2.new(hx, -hz), model)
	line(Vector2.new(-hx, hz), Vector2.new(hx, hz), model)
	line(Vector2.new(-hx, -hz), Vector2.new(-hx, hz), model)
	line(Vector2.new(hx, -hz), Vector2.new(hx, hz), model)
	-- Media cancha y círculo central
	line(Vector2.new(0, -hz), Vector2.new(0, hz), model)
	arc(Vector2.zero, Config.CIRCLE_RADIUS, 0, math.pi * 2, 32, model)

	for _, s in { -1, 1 } do
		local baseline = s * hx
		local rimX = s * (hx - Config.RIM_FROM_BASELINE)
		local inward = -s

		-- Pintura (zona restringida)
		local keyEnd = baseline + inward * Config.KEY_LENGTH
		local kw = Config.KEY_WIDTH / 2
		line(Vector2.new(baseline, -kw), Vector2.new(keyEnd, -kw), model)
		line(Vector2.new(baseline, kw), Vector2.new(keyEnd, kw), model)
		line(Vector2.new(keyEnd, -kw), Vector2.new(keyEnd, kw), model)
		arc(Vector2.new(keyEnd, 0), Config.CIRCLE_RADIUS, 0, math.pi * 2, 28, model)

		-- Línea de tres puntos: rectas en las esquinas + arco
		local R = Config.THREE_POINT_RADIUS
		local cornerZ = hz - Config.THREE_POINT_CORNER
		local theta = math.asin(cornerZ / R)
		local arcStartX = rimX + inward * R * math.cos(theta)
		line(Vector2.new(baseline, -cornerZ), Vector2.new(arcStartX, -cornerZ), model)
		line(Vector2.new(baseline, cornerZ), Vector2.new(arcStartX, cornerZ), model)
		local baseAngle = if s == 1 then math.pi else 0
		arc(Vector2.new(rimX, 0), R, baseAngle - theta, baseAngle + theta, 40, model)
	end
end

local function buildHoop(model: Model, s: number): Hoop
	local hoopModel = Instance.new("Model")
	hoopModel.Name = if s == -1 then "CanastaOeste" else "CanastaEste"
	hoopModel.Parent = model

	local hx = L / 2
	local rimX = s * (hx - Config.RIM_FROM_BASELINE)
	local boardX = s * (hx - Config.BACKBOARD_FROM_BASELINE)
	local rimY = Config.RIM_HEIGHT
	local boardBottom = rimY - 0.15 * Config.METER
	local bw, bh = Config.BACKBOARD_SIZE.X, Config.BACKBOARD_SIZE.Y

	-- Pintura de color (se tiñe con el equipo)
	local paint = part({
		Name = "Pintura",
		Size = Vector3.new(Config.KEY_LENGTH, 0.02, Config.KEY_WIDTH),
		CFrame = CFrame.new(s * (hx - Config.KEY_LENGTH / 2), 0.01, 0),
		Color = WOOD_DARK,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.15,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	}, hoopModel)

	-- Tablero de cristal
	part({
		Name = "Tablero",
		Size = Vector3.new(0.25, bh, bw),
		CFrame = CFrame.new(boardX, boardBottom + bh / 2, 0),
		Color = Color3.fromRGB(230, 240, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.35,
	}, hoopModel)
	-- Cuadro del tablero
	local sq = Vector2.new(0.59 * Config.METER, 0.45 * Config.METER)
	local faceX = boardX - s * 0.14
	local sqBottom = rimY + 0.05
	for _, edge in {
		{ CFrame.new(faceX, sqBottom + sq.Y, 0), Vector3.new(0.02, 0.15, sq.X) },
		{ CFrame.new(faceX, sqBottom, 0), Vector3.new(0.02, 0.15, sq.X) },
		{ CFrame.new(faceX, sqBottom + sq.Y / 2, -sq.X / 2), Vector3.new(0.02, sq.Y, 0.15) },
		{ CFrame.new(faceX, sqBottom + sq.Y / 2, sq.X / 2), Vector3.new(0.02, sq.Y, 0.15) },
	} do
		part({
			Name = "CuadroTablero",
			CFrame = edge[1],
			Size = edge[2],
			Color = Color3.fromRGB(255, 255, 255),
			CanCollide = false,
			CanQuery = false,
		}, hoopModel)
	end

	-- Poste y brazo detrás de la línea de fondo
	local postX = s * (hx + 1.6 * Config.METER)
	part({
		Name = "Poste",
		Size = Vector3.new(1.2, boardBottom + bh, 1.2),
		CFrame = CFrame.new(postX, (boardBottom + bh) / 2, 0),
		Color = Color3.fromRGB(30, 30, 35),
		Material = Enum.Material.Metal,
	}, hoopModel)
	part({
		Name = "Base",
		Size = Vector3.new(3, 2, 4),
		CFrame = CFrame.new(postX + s * 0.6, 1, 0),
		Color = Color3.fromRGB(20, 60, 140),
		Material = Enum.Material.Fabric,
	}, hoopModel)
	local armLen = math.abs(postX - boardX)
	part({
		Name = "Brazo",
		Size = Vector3.new(armLen, 0.6, 0.6),
		CFrame = CFrame.new((postX + boardX) / 2, boardBottom + bh * 0.6, 0),
		Color = Color3.fromRGB(30, 30, 35),
		Material = Enum.Material.Metal,
	}, hoopModel)

	-- Aro: anillo de segmentos con colisión para que el balón rebote
	local r = Config.RIM_RADIUS
	local segments = 18
	local segLen = 2 * math.pi * r / segments * 1.15
	for i = 0, segments - 1 do
		local a = (i / segments) * math.pi * 2
		local pos = Vector3.new(rimX + math.cos(a) * r, rimY, math.sin(a) * r)
		part({
			Name = "Aro",
			Size = Vector3.new(0.18, 0.18, segLen),
			CFrame = CFrame.new(pos) * CFrame.Angles(0, -a, 0),
			Color = Color3.fromRGB(255, 90, 20),
			Material = Enum.Material.Metal,
		}, hoopModel)
	end
	-- Unión aro-tablero
	part({
		Name = "SoporteAro",
		Size = Vector3.new(math.abs(boardX - rimX) - r + 0.1, 0.18, 0.5),
		CFrame = CFrame.new((boardX - s * 0.12 + rimX + s * r) / 2, rimY, 0),
		Color = Color3.fromRGB(255, 90, 20),
		Material = Enum.Material.Metal,
	}, hoopModel)

	-- Red (solo visual)
	local netHeight = 1.6
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		local top = Vector3.new(rimX + math.cos(a) * r, rimY, math.sin(a) * r)
		local bottom = Vector3.new(rimX + math.cos(a) * r * 0.6, rimY - netHeight, math.sin(a) * r * 0.6)
		local len = (top - bottom).Magnitude
		part({
			Name = "Red",
			Size = Vector3.new(0.06, len, 0.06),
			CFrame = CFrame.lookAt((top + bottom) / 2, bottom) * CFrame.Angles(math.rad(90), 0, 0),
			Color = Color3.fromRGB(255, 255, 255),
			Material = Enum.Material.Fabric,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		}, hoopModel)
	end

	return {
		side = s,
		rimCenter = Vector3.new(rimX, rimY, 0),
		paint = paint,
	}
end

local function standRows(venue: Venue): number
	return math.clamp(math.round(venue.capacity / 900), 4, 10)
end

local function buildStands(model: Model, venue: Venue)
	local rows = standRows(venue)
	for _, side in { -1, 1 } do
		for row = 0, rows - 1 do
			local depth = 3
			local z = side * (W / 2 + 7 + row * depth)
			local height = 1.5 + row * 1.5
			part({
				Name = "Grada",
				Size = Vector3.new(L + 10, height, depth),
				CFrame = CFrame.new(0, height / 2, z),
				Color = if row % 2 == 0 then venue.standsA else venue.standsB,
				Material = Enum.Material.SmoothPlastic,
			}, model)
		end
	end
end

-- Muros, techo y letreros con el nombre de la sede.
local function buildArena(model: Model, venue: Venue)
	local rows = standRows(venue)
	local halfZ = W / 2 + 7 + rows * 3 + 3
	local halfX = L / 2 + 25
	local height = 55
	local wallProps: { [string]: any } = {
		Color = venue.walls,
		Material = Enum.Material.Concrete,
	}
	for _, s in { -1, 1 } do
		local wz = table.clone(wallProps)
		wz.Name = "Muro"
		wz.Size = Vector3.new(halfX * 2 + 2, height, 2)
		wz.CFrame = CFrame.new(0, height / 2, s * halfZ)
		part(wz, model)
		local wx = table.clone(wallProps)
		wx.Name = "Muro"
		wx.Size = Vector3.new(2, height, halfZ * 2 + 2)
		wx.CFrame = CFrame.new(s * halfX, height / 2, 0)
		part(wx, model)
	end
	part({
		Name = "Techo",
		Size = Vector3.new(halfX * 2 + 2, 2, halfZ * 2 + 2),
		CFrame = CFrame.new(0, height + 1, 0),
		Color = venue.walls,
		Material = Enum.Material.DiamondPlate,
	}, model)

	-- Letrero con el nombre de la sede en cada muro de fondo.
	for _, s in { -1, 1 } do
		local sign = part({
			Name = "LetreroSede",
			Size = Vector3.new(0.2, 8, 60),
			CFrame = CFrame.new(s * (halfX - 1.2), 22, 0),
			Color = venue.standsA,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		}, model)
		local gui = Instance.new("SurfaceGui")
		gui.Face = if s == 1 then Enum.NormalId.Left else Enum.NormalId.Right
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 20
		gui.Parent = sign
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Font = Enum.Font.GothamBlack
		label.Text = string.upper(venue.name) .. " · " .. string.upper(venue.city)
		local lum = 0.299 * venue.standsA.R + 0.587 * venue.standsA.G + 0.114 * venue.standsA.B
		label.TextColor3 = if lum > 0.6 then Color3.fromRGB(20, 20, 20) else Color3.new(1, 1, 1)
		label.Parent = gui
	end
end

local function buildLighting(venue: Venue)
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 20
	Lighting.Brightness = 2
	Lighting.Ambient = venue.ambient
	Lighting.OutdoorAmbient = venue.ambient
end

-- Construye una cancha completa. Con sede: gradas, muros, techo, letreros
-- y punto de aparición. Sin sede (práctica): solo cancha y aros.
function Court.build(name: string, offset: Vector3, venue: Venue?): { Hoop }
	local existing = workspace:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name

	buildFloor(model, venue)
	buildLines(model)
	if venue then
		buildStands(model, venue)
		buildArena(model, venue)
	end
	local hoops = { buildHoop(model, -1), buildHoop(model, 1) }

	-- Luces sobre la cancha
	for _, x in { -L / 4, L / 4 } do
		local lamp = part({
			Name = "Lampara",
			Size = Vector3.new(4, 0.5, 4),
			CFrame = CFrame.new(x, 50, 0),
			Color = Color3.fromRGB(255, 255, 240),
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, model)
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Bottom
		light.Range = 60
		light.Angle = 120
		light.Brightness = 3
		light.Parent = lamp
	end

	if not venue then
		model.WorldPivot = CFrame.identity
		model:PivotTo(CFrame.new(offset))
		for _, hoop in hoops do
			hoop.rimCenter += offset
		end
		model.Parent = workspace
		return hoops
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Aparicion"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 0.2, 4)
	spawn.CFrame = CFrame.new(0, 0.1, -(W / 2 + 3))
	spawn.Neutral = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Duration = 0
	spawn.Parent = model

	model.WorldPivot = CFrame.identity
	model:PivotTo(CFrame.new(offset))
	for _, hoop in hoops do
		hoop.rimCenter += offset
	end
	model.Parent = workspace
	buildLighting(venue)
	return hoops
end

local function setPaintStreet(hoops: { Hoop })
	hoops[1].paint.Color = Color3.fromRGB(57, 255, 20)
	hoops[1].paint.Material = Enum.Material.Neon
	hoops[1].paint.Transparency = 0.6
	hoops[2].paint.Color = Color3.fromRGB(255, 0, 170)
	hoops[2].paint.Material = Enum.Material.Neon
	hoops[2].paint.Transparency = 0.6
end

-------------------------------------------------------------------------------
-- Cancha de calle (Modo Calle): asfalto, reja, murales y luces de neón.
-------------------------------------------------------------------------------
local NEON_GREEN = Color3.fromRGB(57, 255, 20)
local NEON_PINK = Color3.fromRGB(255, 0, 170)
local NEON_CYAN = Color3.fromRGB(0, 230, 255)
local NEON_YELLOW = Color3.fromRGB(255, 230, 0)

Court.STREET_COLORS = { Norte = NEON_GREEN, Sur = NEON_PINK }

local function graffiti(parent: BasePart, face: Enum.NormalId, words: string, color: Color3, rotation: number?)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	gui.LightInfluence = 0
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Font = Enum.Font.PermanentMarker
	label.Text = words
	label.TextColor3 = color
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0
	label.Rotation = rotation or 0
	label.Parent = gui
end

function Court.buildStreet(name: string, offset: Vector3): { Hoop }
	local existing = workspace:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name

	local fx, fz = L / 2 + 12, W / 2 + 12

	-- Piso: asfalto alrededor y cancha pintada
	part({
		Name = "Asfalto",
		Size = Vector3.new(L + 60, 2, W + 60),
		CFrame = CFrame.new(0, -1.05, 0),
		Color = Color3.fromRGB(42, 42, 46),
		Material = Enum.Material.Asphalt,
	}, model)
	part({
		Name = "CanchaPintada",
		Size = Vector3.new(L + 6, 2, W + 6),
		CFrame = CFrame.new(0, -1, 0),
		Color = Color3.fromRGB(30, 60, 110),
		Material = Enum.Material.Concrete,
	}, model)
	local center = part({
		Name = "CentroCalle",
		Size = Vector3.new(Config.CIRCLE_RADIUS * 1.6, 0.05, Config.CIRCLE_RADIUS * 1.6),
		CFrame = CFrame.new(0, 0.03, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	}, model)
	graffiti(center, Enum.NormalId.Top, "21", NEON_YELLOW, 90)

	buildLines(model)
	local hoops = { buildHoop(model, -1), buildHoop(model, 1) }
	setPaintStreet(hoops)

	-- Reja perimetral: postes, malla semitransparente y barandal
	local fenceHeight = 14
	local function fenceRun(a: Vector3, b: Vector3)
		local len = (b - a).Magnitude
		local mid = (a + b) / 2
		local look = CFrame.lookAt(mid, b)
		part({
			Name = "Malla",
			Size = Vector3.new(0.2, fenceHeight, len),
			CFrame = look * CFrame.new(0, fenceHeight / 2, 0),
			Color = Color3.fromRGB(150, 155, 160),
			Material = Enum.Material.DiamondPlate,
			Transparency = 0.75,
		}, model)
		part({
			Name = "Barandal",
			Size = Vector3.new(0.4, 0.4, len),
			CFrame = look * CFrame.new(0, fenceHeight, 0),
			Color = Color3.fromRGB(90, 95, 100),
			Material = Enum.Material.Metal,
		}, model)
		part({
			Name = "NeonReja",
			Size = Vector3.new(0.3, 0.3, len),
			CFrame = look * CFrame.new(0, 0.3, 0),
			Color = NEON_CYAN,
			Material = Enum.Material.Neon,
			CanCollide = false,
		}, model)
		local posts = math.max(1, math.floor(len / 10))
		for i = 0, posts do
			local p = a:Lerp(b, i / posts)
			part({
				Name = "Poste",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(fenceHeight, 0.6, 0.6),
				CFrame = CFrame.new(p + Vector3.new(0, fenceHeight / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(80, 85, 90),
				Material = Enum.Material.Metal,
			}, model)
		end
	end
	fenceRun(Vector3.new(-fx, 0, -fz), Vector3.new(fx, 0, -fz))
	fenceRun(Vector3.new(-fx, 0, fz), Vector3.new(fx, 0, fz))
	fenceRun(Vector3.new(-fx, 0, -fz), Vector3.new(-fx, 0, fz))
	fenceRun(Vector3.new(fx, 0, -fz), Vector3.new(fx, 0, fz))

	-- Muro de murales detrás de una banda
	local wallZ = -(fz + 8)
	local wall = part({
		Name = "MuroMurales",
		Size = Vector3.new(L + 30, 22, 2),
		CFrame = CFrame.new(0, 11, wallZ),
		Color = Color3.fromRGB(120, 60, 50),
		Material = Enum.Material.Brick,
	}, model)
	wall.Name = "MuroMurales"
	local murals = {
		{ x = -40, w = 26, color = NEON_PINK, words = "LA CANCHA", text = NEON_YELLOW, rot = -4 },
		{ x = -12, w = 22, color = NEON_CYAN, words = "LNBP CALLE", text = Color3.fromRGB(20, 20, 20), rot = 3 },
		{ x = 14, w = 22, color = NEON_YELLOW, words = "NORTE vs SUR", text = NEON_PINK, rot = -2 },
		{ x = 42, w = 26, color = NEON_GREEN, words = "A 21", text = Color3.fromRGB(20, 20, 20), rot = 5 },
	}
	for _, m in murals do
		local panel = part({
			Name = "Mural",
			Size = Vector3.new(m.w, 14, 0.2),
			CFrame = CFrame.new(m.x, 10, wallZ + 1.1) * CFrame.Angles(0, 0, math.rad(m.rot * 0.5)),
			Color = m.color,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		}, model)
		graffiti(panel, Enum.NormalId.Back, m.words, m.text, m.rot)
	end

	-- Postes de luz con lámpara de neón
	for _, x in { -L / 3, 0, L / 3 } do
		for _, sz in { -1, 1 } do
			local z = sz * (fz + 3)
			part({
				Name = "PosteLuz",
				Size = Vector3.new(0.8, 30, 0.8),
				CFrame = CFrame.new(x, 15, z),
				Color = Color3.fromRGB(40, 40, 45),
				Material = Enum.Material.Metal,
			}, model)
			local lamp = part({
				Name = "Lampara",
				Size = Vector3.new(3, 0.6, 5),
				CFrame = CFrame.new(x, 30, z - sz * 2),
				Color = Color3.fromRGB(255, 240, 210),
				Material = Enum.Material.Neon,
				CanCollide = false,
			}, model)
			local light = Instance.new("SpotLight")
			light.Face = Enum.NormalId.Bottom
			light.Range = 50
			light.Angle = 110
			light.Brightness = 2.5
			light.Color = Color3.fromRGB(255, 230, 190)
			light.Parent = lamp
		end
	end

	-- Bancas de cada barrio
	for _, s in { -1, 1 } do
		part({
			Name = "Banca",
			Size = Vector3.new(14, 1.5, 3),
			CFrame = CFrame.new(s * L / 4, 0.75, fz - 3),
			Color = if s == -1 then NEON_GREEN else NEON_PINK,
			Material = Enum.Material.SmoothPlastic,
		}, model)
	end

	model.WorldPivot = CFrame.identity
	model:PivotTo(CFrame.new(offset))
	for _, hoop in hoops do
		hoop.rimCenter += offset
	end
	model.Parent = workspace
	return hoops
end

function Court.setPaintColor(hoop: Hoop, color: Color3?)
	hoop.paint.Color = color or WOOD_DARK
end

return Court

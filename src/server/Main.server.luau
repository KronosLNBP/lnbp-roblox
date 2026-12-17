--!strict
-- Lógica del juego: equipos, sedes, balones (partido y práctica), tiros,
-- robos, canastas, reloj, marcador y estadísticas.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local TeamsService = game:GetService("Teams")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local LNBP = require(Shared.Teams)
local Venues = require(Shared.Venues)
local Court = require(script.Parent.Court)
local Stats = require(script.Parent.Stats)

type Side = "Home" | "Away"
type Mode = "Partido" | "Practica" | "Calle"
type StreetSide = "Norte" | "Sur"
type Hoop = Court.Hoop

local MAIN_COURT = "CanchaLNBP"
local PRACTICE_COURT = "CanchaPractica"
local STREET_COURT = "CanchaCalle"

-------------------------------------------------------------------------------
-- Remotos y estado compartido
-------------------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"

local function remote(className: string, name: string): any
	local r = Instance.new(className)
	r.Name = name
	r.Parent = remotes
	return r
end

local selectTeamRemote = remote("RemoteFunction", "SelectTeam") :: RemoteFunction
local setModeRemote = remote("RemoteFunction", "SetMode") :: RemoteFunction
local selectVenueRemote = remote("RemoteFunction", "SelectVenue") :: RemoteFunction
local shootRemote = remote("RemoteEvent", "Shoot") :: RemoteEvent
local stealRemote = remote("RemoteEvent", "Steal") :: RemoteEvent
local trickRemote = remote("RemoteEvent", "Trick") :: RemoteEvent
local announceRemote = remote("RemoteEvent", "Announce") :: RemoteEvent
local sfxRemote = remote("RemoteEvent", "Sfx") :: RemoteEvent
local settingRemote = remote("RemoteEvent", "SaveSetting") :: RemoteEvent
remotes.Parent = ReplicatedStorage

local match = Instance.new("Configuration")
match.Name = "Match"
match:SetAttribute("HomeTeamId", "")
match:SetAttribute("AwayTeamId", "")
match:SetAttribute("HomeScore", 0)
match:SetAttribute("AwayScore", 0)
match:SetAttribute("Quarter", 1)
match:SetAttribute("TimeLeft", Config.QUARTER_SECONDS)
match:SetAttribute("Status", "Esperando")
match:SetAttribute("VenueId", Venues.default.id)
match.Parent = ReplicatedStorage

-- Marcador del Modo Calle (a 21 puntos)
local street = Instance.new("Configuration")
street.Name = "Calle"
street:SetAttribute("NorteScore", 0)
street:SetAttribute("SurScore", 0)
street:SetAttribute("Target", Config.STREET_TARGET)
street.Parent = ReplicatedStorage

local function announce(text: string, color: Color3?)
	announceRemote:FireAllClients(text, color or Color3.new(1, 1, 1))
end

local function sfx(name: string, position: Vector3?)
	sfxRemote:FireAllClients(name, position)
end

-------------------------------------------------------------------------------
-- Canchas
-------------------------------------------------------------------------------
local matchHoops: { Hoop } = Court.build(MAIN_COURT, Vector3.zero, Venues.default)
local practiceHoops: { Hoop } = Court.build(PRACTICE_COURT, Config.PRACTICE_OFFSET, nil)
local streetHoops: { Hoop } = Court.buildStreet(STREET_COURT, Config.STREET_OFFSET)

-------------------------------------------------------------------------------
-- Equipos
-------------------------------------------------------------------------------
local robloxTeams: { [Side]: Team } = {}
for _, side: Side in { "Home" :: Side, "Away" :: Side } do
	local team = Instance.new("Team")
	team.Name = if side == "Home" then "Local" else "Visitante"
	team.AutoAssignable = false
	team.TeamColor = if side == "Home" then BrickColor.new("Bright blue") else BrickColor.new("Bright red")
	team.Parent = TeamsService
	robloxTeams[side] = team
end

local function sideTeamId(side: Side): string
	return match:GetAttribute(side .. "TeamId") :: string
end

local function getSide(player: Player): Side?
	return player:GetAttribute("Side") :: Side?
end

local function getMode(player: Player): Mode
	local mode = player:GetAttribute("Mode")
	return if mode == "Practica" then "Practica" elseif mode == "Calle" then "Calle" else "Partido"
end

local function getStreetSide(player: Player): StreetSide?
	return player:GetAttribute("CalleSide") :: StreetSide?
end

local function playersOnSide(side: Side): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if getSide(p) == side then
			n += 1
		end
	end
	return n
end

local function repaint()
	for i, side: Side in { "Home" :: Side, "Away" :: Side } do
		local info = LNBP.get(sideTeamId(side))
		Court.setPaintColor(matchHoops[i], if info then info.primary else nil)
	end
end

local function refreshRobloxTeam(side: Side)
	local info = LNBP.get(sideTeamId(side))
	local team = robloxTeams[side]
	local label = if side == "Home" then "Local" else "Visitante"
	if info then
		team.Name = info.name .. " (" .. label .. ")"
		local brick = BrickColor.new(info.primary)
		local other = robloxTeams[if side == "Home" then "Away" else "Home"]
		if other.TeamColor == brick then
			brick = BrickColor.new(info.secondary)
		end
		if other.TeamColor == brick then
			brick = if side == "Home" then BrickColor.new("Bright blue") else BrickColor.new("Bright red")
		end
		team.TeamColor = brick
	else
		team.Name = label
	end
	repaint()
end

local function dressCharacter(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local primary: Color3, secondary: Color3
	local streetSide = getStreetSide(player)
	if getMode(player) == "Calle" and streetSide then
		primary = Court.STREET_COLORS[streetSide]
		secondary = Color3.fromRGB(25, 25, 28)
	else
		local side = getSide(player)
		local info = side and LNBP.get(sideTeamId(side))
		if not info then
			return
		end
		primary, secondary = info.primary, info.secondary
	end
	for _, child in character:GetChildren() do
		if child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic") then
			child:Destroy()
		end
	end
	local colors = character:FindFirstChildOfClass("BodyColors")
	if not colors then
		colors = Instance.new("BodyColors")
		colors.Parent = character
	end
	assert(colors)
	colors.TorsoColor3 = primary
	colors.LeftLegColor3 = secondary
	colors.RightLegColor3 = secondary
end

local function teleport(player: Player, position: Vector3)
	local character = player.Character
	if character then
		character:PivotTo(CFrame.new(position + Vector3.new(0, 4, 0)))
	end
end

local MAIN_SPAWN = Vector3.new(0, 0, -(Config.COURT_WIDTH / 2 + 3))
local PRACTICE_SPAWN = Config.PRACTICE_OFFSET + Vector3.new(0, 0, -(Config.COURT_WIDTH / 2 + 3))
local STREET_SPAWN = Config.STREET_OFFSET + Vector3.new(0, 0, Config.COURT_WIDTH / 2 + 6)

-------------------------------------------------------------------------------
-- Balones
-------------------------------------------------------------------------------
pcall(function()
	PhysicsService:RegisterCollisionGroup("Balon")
	PhysicsService:RegisterCollisionGroup("Jugadores")
end)
PhysicsService:CollisionGroupSetCollidable("Balon", "Jugadores", false)

type ShotInfo = { side: Side?, player: Player, points: number, time: number, fire: boolean }

type Ball = {
	part: Part,
	mode: Mode,
	home: Vector3,
	center: Vector3,
	holder: Player?,
	weld: Weld?,
	lastToucher: Player?,
	lastShot: ShotInfo?,
	prevPos: Vector3,
	lastBasket: number,
}

local balls: { Ball } = {}
local heldBall: { [Player]: Ball } = {}
local regrabBlock: { [Player]: number } = {}
local stealCooldown: { [Player]: number } = {}
local rng = Random.new()

local function makeBall(mode: Mode, home: Vector3, center: Vector3): Ball
	local part = Instance.new("Part")
	part.Name = if mode == "Partido" then "Balon" else "BalonPractica"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * Config.BALL_DIAMETER
	part.Color = Color3.fromRGB(230, 100, 25)
	part.Material = Enum.Material.Leather
	part.CustomPhysicalProperties = PhysicalProperties.new(0.4, 0.6, 0.72, 1, 1)
	part.CollisionGroup = "Balon"
	part.CFrame = CFrame.new(home)
	part.Parent = workspace
	local ball: Ball = {
		part = part,
		mode = mode,
		home = home,
		center = center,
		holder = nil,
		weld = nil,
		lastToucher = nil,
		lastShot = nil,
		prevPos = home,
		lastBasket = 0,
	}
	table.insert(balls, ball)
	return ball
end

local matchBall = makeBall("Partido", Vector3.new(0, 6, 0), Vector3.zero)
local streetBall = makeBall("Calle", Config.STREET_OFFSET + Vector3.new(0, 6, 0), Config.STREET_OFFSET)
for i = 1, Config.PRACTICE_BALLS do
	local x = (i - (Config.PRACTICE_BALLS + 1) / 2) * 8
	makeBall("Practica", Config.PRACTICE_OFFSET + Vector3.new(x, 4, 0), Config.PRACTICE_OFFSET)
end

local function hoopsFor(ball: Ball): { Hoop }
	return if ball.mode == "Partido" then matchHoops elseif ball.mode == "Calle" then streetHoops else practiceHoops
end

local function clearFire(ball: Ball)
	local fire = ball.part:FindFirstChild("Fuego")
	if fire then
		fire:Destroy()
	end
end

local function releaseBall(ball: Ball)
	if ball.weld then
		ball.weld:Destroy()
		ball.weld = nil
	end
	local holder = ball.holder
	if holder then
		heldBall[holder] = nil
		holder:SetAttribute("HasBall", false)
	end
	ball.holder = nil
	ball.part.Massless = false
	ball.part.CanCollide = true
	pcall(function()
		ball.part:SetNetworkOwner(nil)
	end)
end

local function resetBall(ball: Ball)
	releaseBall(ball)
	ball.lastShot = nil
	ball.part.AssemblyLinearVelocity = Vector3.zero
	ball.part.AssemblyAngularVelocity = Vector3.zero
	ball.part.CFrame = CFrame.new(ball.home)
	ball.prevPos = ball.home
end

local function giveBall(ball: Ball, player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local current = heldBall[player]
	if current then
		releaseBall(current)
	end
	releaseBall(ball)
	ball.holder = player
	ball.lastToucher = player
	ball.lastShot = nil
	heldBall[player] = ball
	player:SetAttribute("HasBall", true)
	ball.part.CanCollide = false
	ball.part.Massless = true
	ball.part.AssemblyLinearVelocity = Vector3.zero
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = ball.part
	weld.C0 = CFrame.new(1.4, -1.2, -1.4)
	weld.Parent = ball.part
	ball.weld = weld
end

local function dropHeld(player: Player)
	local ball = heldBall[player]
	if ball then
		releaseBall(ball)
	end
end

-------------------------------------------------------------------------------
-- Sedes
-------------------------------------------------------------------------------
-- La sede sigue al equipo local mientras nadie haya elegido otra a mano.
local venueChosenByPlayer = false

local function setVenue(venueId: string, by: Player?)
	local venue = Venues.get(venueId)
	if not venue or match:GetAttribute("VenueId") == venueId then
		return
	end
	match:SetAttribute("VenueId", venueId)
	matchHoops = Court.build(MAIN_COURT, Vector3.zero, venue)
	repaint()
	resetBall(matchBall)
	announce(
		string.format("Sede: %s, %s%s", venue.name, venue.city, if by then " (elegida por " .. by.DisplayName .. ")" else ""),
		venue.standsA
	)
end

selectVenueRemote.OnServerInvoke = function(player: Player, venueId: any): (boolean, string)
	if typeof(venueId) ~= "string" or not Venues.get(venueId) then
		return false, "Sede inválida."
	end
	if match:GetAttribute("VenueId") == venueId then
		return true, "Ya se juega en esta sede."
	end
	venueChosenByPlayer = true
	setVenue(venueId, player)
	return true, "¡Sede cambiada!"
end

-------------------------------------------------------------------------------
-- Modo (partido o práctica)
-------------------------------------------------------------------------------
local function streetCount(side: StreetSide): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if getMode(p) == "Calle" and getStreetSide(p) == side then
			n += 1
		end
	end
	return n
end

local function setMode(player: Player, mode: Mode)
	if getMode(player) == mode then
		return
	end
	dropHeld(player)
	local wasStreet = getMode(player) == "Calle"
	player:SetAttribute("Mode", mode)
	if wasStreet then
		player:SetAttribute("CalleSide", nil)
		player:SetAttribute("Fuego", false)
		player:SetAttribute("Estilo", 0)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = 16
		end
	end
	if mode == "Practica" then
		player:SetAttribute("SesionTiros", 0)
		player:SetAttribute("SesionAciertos", 0)
		player:SetAttribute("Racha", 0)
		teleport(player, PRACTICE_SPAWN)
	elseif mode == "Calle" then
		local side: StreetSide = if streetCount("Sur") < streetCount("Norte") then "Sur" else "Norte"
		player:SetAttribute("CalleSide", side)
		player:SetAttribute("Estilo", 0)
		player:SetAttribute("Fuego", false)
		teleport(player, STREET_SPAWN)
		announce(player.DisplayName .. " llegó a la cancha de calle con el barrio " .. side, Court.STREET_COLORS[side])
	else
		teleport(player, MAIN_SPAWN)
	end
	dressCharacter(player)
end

setModeRemote.OnServerInvoke = function(player: Player, mode: any): boolean
	if mode ~= "Partido" and mode ~= "Practica" and mode ~= "Calle" then
		return false
	end
	setMode(player, mode)
	return true
end

settingRemote.OnServerEvent:Connect(function(player: Player, name: any, value: any)
	Stats.setSetting(player, name, value)
end)

-------------------------------------------------------------------------------
-- Selección de equipo
-------------------------------------------------------------------------------
local function assignSide(player: Player, side: Side)
	local previous = getSide(player)
	dropHeld(player)
	player:SetAttribute("Side", side)
	player:SetAttribute("TeamId", sideTeamId(side))
	player.Team = robloxTeams[side]
	dressCharacter(player)
	if previous and previous ~= side and playersOnSide(previous) == 0 then
		match:SetAttribute(previous .. "TeamId", "")
		refreshRobloxTeam(previous)
	end
end

local function followHomeVenue()
	if venueChosenByPlayer then
		return
	end
	local venue = Venues.forTeam(sideTeamId("Home"))
	if venue then
		setVenue(venue.id, nil)
	end
end

selectTeamRemote.OnServerInvoke = function(player: Player, teamId: any): (boolean, string)
	if typeof(teamId) ~= "string" or LNBP.get(teamId) == nil then
		return false, "Equipo inválido."
	end
	local info = assert(LNBP.get(teamId))
	local home, away = sideTeamId("Home"), sideTeamId("Away")
	local mySide = getSide(player)

	local function finish(side: Side): (boolean, string)
		if sideTeamId(side) ~= teamId then
			match:SetAttribute(side .. "TeamId", teamId)
			refreshRobloxTeam(side)
		end
		assignSide(player, side)
		for _, p in Players:GetPlayers() do
			dressCharacter(p)
		end
		setMode(player, "Partido")
		if side == "Home" then
			followHomeVenue()
		end
		announce(player.DisplayName .. " juega con " .. info.name .. " de " .. info.city, info.primary)
		return true, "Ahora juegas con " .. info.name .. "."
	end

	-- Si soy el único de mi lado, puedo cambiar el equipo de ese lado.
	if mySide and playersOnSide(mySide) == 1 then
		local otherId = sideTeamId(if mySide == "Home" then "Away" else "Home")
		if otherId ~= teamId then
			return finish(mySide)
		end
	end

	if home == teamId then
		return finish("Home")
	elseif away == teamId then
		return finish("Away")
	elseif home == "" then
		return finish("Home")
	elseif away == "" then
		return finish("Away")
	end
	local h, a = LNBP.get(home), LNBP.get(away)
	return false,
		string.format(
			"El partido es %s vs %s. Únete a uno de esos equipos.",
			if h then h.name else "?",
			if a then a.name else "?"
		)
end

-------------------------------------------------------------------------------
-- Tiro
-------------------------------------------------------------------------------
local function nearestHoop(hoops: { Hoop }, position: Vector3): (Hoop, number)
	local best, bestDist = hoops[1], math.huge
	for _, hoop in hoops do
		local d = Vector2.new(position.X - hoop.rimCenter.X, position.Z - hoop.rimCenter.Z).Magnitude
		if d < bestDist then
			best, bestDist = hoop, d
		end
	end
	return best, bestDist
end

shootRemote.OnServerEvent:Connect(function(player: Player, power: any)
	local ball = heldBall[player]
	if not ball or typeof(power) ~= "number" or power ~= power then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	power = math.clamp(power, 0, 1)

	local hoop, dist = nearestHoop(hoopsFor(ball), root.Position)
	local start = root.Position + Vector3.new(0, 2.5, 0) + root.CFrame.LookVector * 1.5
	local target = hoop.rimCenter + Vector3.new(0, 0.2, 0)

	-- Velocidad ideal para llegar al aro en un tiempo que depende de la distancia.
	local g = Vector3.new(0, -workspace.Gravity, 0)
	local t = 0.55 + dist * 0.008
	local velocity = (target - start - 0.5 * g * t * t) / t

	-- Tiro de fuego (Modo Calle): siempre perfecto y vale doble.
	local fire = ball.mode == "Calle" and player:GetAttribute("Fuego") == true
	if fire then
		power = Config.SHOT_SWEET_SPOT
		player:SetAttribute("Fuego", false)
		player:SetAttribute("Estilo", 0)
	end

	-- Error según qué tan lejos quedó la barra del punto ideal.
	local err = power - Config.SHOT_SWEET_SPOT
	local perfect = math.abs(err) <= 0.05
	local rangeFactor = if perfect then 1 else 1 + err * 0.35
	local spread = if fire then 0 else (if perfect then 0.004 else 0.02 + math.abs(err) * 0.08) + dist * 0.0004
	local angle = rng:NextNumber(-1, 1) * spread
	local horizontal = Vector3.new(velocity.X, 0, velocity.Z) * rangeFactor
	horizontal = CFrame.Angles(0, angle, 0):VectorToWorldSpace(horizontal)
	velocity = Vector3.new(horizontal.X, velocity.Y, horizontal.Z)

	local outside = dist > Config.THREE_POINT_RADIUS
	local points = if ball.mode == "Calle" then (if outside then 2 else 1) else (if outside then 3 else 2)
	if fire then
		points *= 2
	end

	releaseBall(ball)
	humanoid.Jump = true
	regrabBlock[player] = os.clock() + Config.REGRAB_COOLDOWN
	ball.lastToucher = player
	ball.lastShot = { side = getSide(player), player = player, points = points, time = os.clock(), fire = fire }
	clearFire(ball)
	if fire then
		local flame = Instance.new("Fire")
		flame.Name = "Fuego"
		flame.Size = 4
		flame.Heat = 12
		flame.Parent = ball.part
		task.delay(4, function()
			if flame.Parent then
				flame:Destroy()
			end
		end)
		sfx("fuego", ball.part.Position)
	end
	ball.part.CFrame = CFrame.new(start)
	ball.prevPos = start
	ball.part.AssemblyLinearVelocity = velocity
	ball.part.AssemblyAngularVelocity = root.CFrame.RightVector * -12

	if ball.mode == "Partido" then
		Stats.add(player, "Tiros")
		Stats.add(player, "PartidoTiros")
	elseif ball.mode == "Calle" then
		-- nada que contar
	else
		Stats.add(player, "PracticaTiros")
		player:SetAttribute("SesionTiros", ((player:GetAttribute("SesionTiros") :: number?) or 0) + 1)
		-- Si en 3 segundos no entra, se rompe la racha.
		local shot = ball.lastShot
		task.delay(3, function()
			if ball.lastShot == shot and shot ~= nil then
				player:SetAttribute("Racha", 0)
			end
		end)
	end
end)

-------------------------------------------------------------------------------
-- Robo de balón (solo en partido)
-------------------------------------------------------------------------------
local function areRivals(a: Player, b: Player): boolean
	local mode = getMode(a)
	if mode ~= getMode(b) then
		return false
	end
	if mode == "Partido" then
		return getSide(a) ~= nil and getSide(b) ~= nil and getSide(a) ~= getSide(b)
	elseif mode == "Calle" then
		return getStreetSide(a) ~= nil and getStreetSide(b) ~= nil and getStreetSide(a) ~= getStreetSide(b)
	end
	return false
end

stealRemote.OnServerEvent:Connect(function(player: Player)
	local mode = getMode(player)
	if mode == "Practica" or (stealCooldown[player] or 0) > os.clock() then
		return
	end
	local targetBall = if mode == "Partido" then matchBall else streetBall
	local holder = targetBall.holder
	if not holder or holder == player or not areRivals(player, holder) then
		return
	end
	stealCooldown[player] = os.clock() + Config.STEAL_COOLDOWN
	local myChar, theirChar = player.Character, holder.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart") :: BasePart?
	local theirRoot = theirChar and theirChar:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not myRoot or not theirRoot then
		return
	end
	if (myRoot.Position - theirRoot.Position).Magnitude > Config.STEAL_RANGE then
		return
	end
	if rng:NextNumber() < Config.STEAL_CHANCE then
		giveBall(targetBall, player)
		regrabBlock[holder] = os.clock() + Config.REGRAB_COOLDOWN * 2
		if mode == "Partido" then
			Stats.add(player, "Robos")
			Stats.add(player, "PartidoRobos")
		end
		sfx("robo", myRoot.Position)
		announce("¡Robo de " .. player.DisplayName .. "!", Color3.fromRGB(255, 220, 80))
	end
end)

local function addStyle(player: Player, amount: number)
	if getMode(player) ~= "Calle" or player:GetAttribute("Fuego") == true then
		return
	end
	local style = math.min(100, ((player:GetAttribute("Estilo") :: number?) or 0) + amount)
	player:SetAttribute("Estilo", style)
	if style >= 100 then
		player:SetAttribute("Fuego", true)
		announce("¡" .. player.DisplayName .. " está EN FUEGO! Su próximo tiro vale doble", Color3.fromRGB(255, 140, 0))
	end
end

-------------------------------------------------------------------------------
-- Fintas (Modo Calle): velocidad, estilo y rivales que se caen
-------------------------------------------------------------------------------
local trickCooldown: { [Player]: number } = {}
local stunnedUntil: { [Player]: number } = {}

local function rootOf(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

trickRemote.OnServerEvent:Connect(function(player: Player, trickName: any)
	if getMode(player) ~= "Calle" or heldBall[player] ~= streetBall then
		return
	end
	if (trickCooldown[player] or 0) > os.clock() or (stunnedUntil[player] or 0) > os.clock() then
		return
	end
	trickCooldown[player] = os.clock() + Config.TRICK_COOLDOWN
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local root = rootOf(player)
	if not humanoid or not root then
		return
	end
	local name = if trickName == "giro" then "giro" else "cruce"
	player:SetAttribute("UltimaFinta", name .. tostring(os.clock()))
	humanoid.WalkSpeed = Config.TRICK_SPEED
	task.delay(Config.TRICK_DURATION, function()
		if humanoid.Parent and (stunnedUntil[player] or 0) <= os.clock() then
			humanoid.WalkSpeed = 16
		end
	end)
	sfx("finta", root.Position)

	local style = Config.TRICK_STYLE
	-- Rivales cerca se quedan clavados un momento.
	for _, other in Players:GetPlayers() do
		if other ~= player and areRivals(player, other) then
			local otherRoot = rootOf(other)
			local otherHumanoid = other.Character and other.Character:FindFirstChildOfClass("Humanoid")
			if otherRoot and otherHumanoid and (otherRoot.Position - root.Position).Magnitude < Config.TRICK_SHAKE_RANGE then
				stunnedUntil[other] = os.clock() + Config.TRICK_STUN
				otherHumanoid.WalkSpeed = 0
				otherHumanoid.Sit = true
				task.delay(Config.TRICK_STUN, function()
					if otherHumanoid.Parent then
						otherHumanoid.WalkSpeed = 16
						otherHumanoid.Sit = false
					end
				end)
				style += 15
				announce("¡" .. player.DisplayName .. " dejó sentado a " .. other.DisplayName .. "!", Color3.fromRGB(255, 230, 0))
			end
		end
	end
	addStyle(player, style)
end)

-------------------------------------------------------------------------------
-- Canastas
-------------------------------------------------------------------------------
local function addMatchScore(side: Side, points: number, scorer: Player?)
	local key = side .. "Score"
	match:SetAttribute(key, (match:GetAttribute(key) :: number) + points)
	if scorer then
		local stats = scorer:FindFirstChild("leaderstats")
		local pts = stats and stats:FindFirstChild("Puntos") :: IntValue?
		if pts then
			pts.Value += points
		end
		Stats.add(scorer, "Puntos", points)
		Stats.add(scorer, "Canastas")
		Stats.add(scorer, "PartidoPuntos", points)
		Stats.add(scorer, "PartidoCanastas")
		if points == 3 then
			Stats.add(scorer, "Triples")
			Stats.add(scorer, "PartidoTriples")
		end
	end
	local info = LNBP.get(sideTeamId(side))
	local who = if scorer then scorer.DisplayName else "Alguien"
	local kind = if points == 3 then "¡TRIPLE" else "¡Canasta"
	announce(
		string.format("%s de %s! +%d %s", kind, who, points, if info then info.name else ""),
		if info then info.primary else nil
	)
end

local streetResetting = false
local function streetBasket(ball: Ball, shot: ShotInfo?)
	local shooter = if shot then shot.player else ball.lastToucher
	if not shooter or not shooter.Parent then
		return
	end
	local side = getStreetSide(shooter)
	if not side or streetResetting then
		return
	end
	local points = if shot and os.clock() - shot.time < 6 then shot.points else 1
	local key = side .. "Score"
	local total = (street:GetAttribute(key) :: number) + points
	street:SetAttribute(key, total)
	addStyle(shooter, Config.BASKET_STYLE + points * 5)
	local color = Court.STREET_COLORS[side]
	local fireText = if shot and shot.fire then " ¡DE FUEGO!" else ""
	announce(string.format("Calle: %s +%d%s (%s %d)", shooter.DisplayName, points, fireText, side, total), color)
	if total >= Config.STREET_TARGET then
		streetResetting = true
		announce("¡Gana el barrio " .. side .. " " .. total .. "!", color)
		sfx("chicharra", ball.part.Position)
		task.delay(5, function()
			street:SetAttribute("NorteScore", 0)
			street:SetAttribute("SurScore", 0)
			resetBall(streetBall)
			streetResetting = false
			announce("Calle: nuevo juego a " .. Config.STREET_TARGET)
		end)
	end
end

local function onBasket(ball: Ball, hoop: Hoop)
	sfx("canasta", hoop.rimCenter)
	local shot = ball.lastShot
	ball.lastShot = nil
	clearFire(ball)
	if ball.mode == "Calle" then
		streetBasket(ball, shot)
		return
	end
	if ball.mode == "Practica" then
		local shooter = if shot then shot.player else ball.lastToucher
		if shooter and shooter.Parent then
			Stats.add(shooter, "PracticaAciertos")
			shooter:SetAttribute("SesionAciertos", ((shooter:GetAttribute("SesionAciertos") :: number?) or 0) + 1)
			shooter:SetAttribute("Racha", ((shooter:GetAttribute("Racha") :: number?) or 0) + 1)
		end
		return
	end
	if shot and shot.side and os.clock() - shot.time < 6 then
		addMatchScore(shot.side, shot.points, shot.player)
	elseif ball.lastToucher and getSide(ball.lastToucher) then
		addMatchScore(assert(getSide(ball.lastToucher)), 2, ball.lastToucher)
	end
end

local function checkBasket(ball: Ball)
	local current = ball.part.Position
	local prev = ball.prevPos
	ball.prevPos = current
	if ball.holder or os.clock() - ball.lastBasket < 1 then
		return
	end
	for _, hoop in hoopsFor(ball) do
		local rimY = hoop.rimCenter.Y
		if prev.Y >= rimY and current.Y < rimY then
			local alpha = (prev.Y - rimY) / (prev.Y - current.Y)
			local crossing = prev:Lerp(current, alpha)
			local flat = Vector2.new(crossing.X - hoop.rimCenter.X, crossing.Z - hoop.rimCenter.Z)
			if flat.Magnitude < Config.RIM_RADIUS - 0.15 then
				ball.lastBasket = os.clock()
				onBasket(ball, hoop)
				return
			end
		end
	end
end

-------------------------------------------------------------------------------
-- Recoger balón y dribleo
-------------------------------------------------------------------------------
local function canPickup(player: Player, ball: Ball): boolean
	if heldBall[player] or (regrabBlock[player] or 0) > os.clock() then
		return false
	end
	if ball.mode == "Partido" then
		return getSide(player) ~= nil and getMode(player) == "Partido"
	elseif ball.mode == "Calle" then
		return getMode(player) == "Calle"
	end
	return getMode(player) == "Practica"
end

local function tryPickup(ball: Ball)
	if ball.holder then
		return
	end
	for _, player in Players:GetPlayers() do
		if canPickup(player, ball) then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 and (root.Position - ball.part.Position).Magnitude < 4 then
				giveBall(ball, player)
				return
			end
		end
	end
end

local function updateDribble(ball: Ball)
	local weld = ball.weld
	local holder = ball.holder
	if not weld or not holder then
		return
	end
	local character = holder.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or weld.Part0 == nil or weld.Part0.Parent == nil then
		releaseBall(ball)
		return
	end
	-- El balón baja hasta el piso y regresa a la mano mientras corres.
	local moving = humanoid.MoveDirection.Magnitude > 0.1
	local y = if moving then -2.3 + math.abs(math.sin(os.clock() * 9)) * 1.3 else -1.2
	weld.C0 = CFrame.new(1.4, y, -1.4)
end

RunService.Heartbeat:Connect(function()
	for _, ball in balls do
		updateDribble(ball)
		tryPickup(ball)
		checkBasket(ball)
		local p = ball.part.Position - ball.center
		if p.Y < -30 or math.abs(p.X) > Config.COURT_LENGTH or math.abs(p.Z) > Config.COURT_WIDTH * 2 then
			resetBall(ball)
			if ball.mode == "Partido" then
				announce("Balón fuera. Saque desde el centro.")
			end
		end
	end
end)

-------------------------------------------------------------------------------
-- Jugadores
-------------------------------------------------------------------------------
local function setCollisionGroup(character: Model)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Jugadores"
		end
	end
	character.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.CollisionGroup = "Jugadores"
		end
	end)
end

Players.PlayerAdded:Connect(function(player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local pts = Instance.new("IntValue")
	pts.Name = "Puntos"
	pts.Parent = stats
	stats.Parent = player

	player:SetAttribute("HasBall", false)
	player:SetAttribute("Mode", "Partido")
	player.CharacterAdded:Connect(function(character)
		setCollisionGroup(character)
		character:WaitForChild("Humanoid")
		task.wait(0.2)
		dressCharacter(player)
		if getMode(player) == "Practica" then
			teleport(player, PRACTICE_SPAWN)
		elseif getMode(player) == "Calle" then
			teleport(player, STREET_SPAWN)
		end
	end)
	Stats.load(player)
end)

local function resetMatch()
	match:SetAttribute("HomeScore", 0)
	match:SetAttribute("AwayScore", 0)
	match:SetAttribute("Quarter", 1)
	match:SetAttribute("TimeLeft", Config.QUARTER_SECONDS)
	for _, p in Players:GetPlayers() do
		local stats = p:FindFirstChild("leaderstats")
		local pts = stats and stats:FindFirstChild("Puntos") :: IntValue?
		if pts then
			pts.Value = 0
		end
		Stats.resetMatch(p)
	end
end

Players.PlayerRemoving:Connect(function(player)
	dropHeld(player)
	regrabBlock[player] = nil
	stealCooldown[player] = nil
	trickCooldown[player] = nil
	stunnedUntil[player] = nil
	local side = getSide(player)
	player:SetAttribute("Side", nil)
	if side and playersOnSide(side) == 0 then
		match:SetAttribute(side .. "TeamId", "")
		refreshRobloxTeam(side)
	end
	if playersOnSide("Home") + playersOnSide("Away") == 0 then
		resetMatch()
		venueChosenByPlayer = false
		match:SetAttribute("Status", "Esperando")
	end
	Stats.save(player)
end)

game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		Stats.save(p)
	end
end)

-------------------------------------------------------------------------------
-- Reloj del partido
-------------------------------------------------------------------------------
local function playingCount(): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if getSide(p) and getMode(p) == "Partido" then
			n += 1
		end
	end
	return n
end

local function finishMatch()
	match:SetAttribute("Status", "Final")
	sfx("chicharra", nil)
	local hs, as = match:GetAttribute("HomeScore") :: number, match:GetAttribute("AwayScore") :: number
	local h, a = LNBP.get(sideTeamId("Home")), LNBP.get(sideTeamId("Away"))
	local winnerSide: Side? = if hs > as then "Home" elseif as > hs then "Away" else nil
	if winnerSide == nil then
		announce(string.format("¡Final! Empate %d - %d", hs, as))
	else
		local winner = if winnerSide == "Home" then h else a
		announce(
			string.format(
				"¡Final! Gana %s %d - %d",
				if winner then winner.name else (if winnerSide == "Home" then "Local" else "Visitante"),
				math.max(hs, as),
				math.min(hs, as)
			),
			if winner then winner.primary else nil
		)
	end
	for _, p in Players:GetPlayers() do
		local side = getSide(p)
		if side then
			Stats.add(p, "PartidosJugados")
			if side == winnerSide then
				Stats.add(p, "PartidosGanados")
			end
			task.spawn(Stats.save, p)
		end
	end
	resetBall(matchBall)
end

task.spawn(function()
	while true do
		task.wait(1)
		local status = match:GetAttribute("Status")
		if status == "Esperando" then
			if playingCount() > 0 then
				resetMatch()
				resetBall(matchBall)
				match:SetAttribute("Status", "Jugando")
				sfx("chicharra", nil)
				announce("¡Comienza el partido!")
			end
		elseif status == "Jugando" then
			local timeLeft = (match:GetAttribute("TimeLeft") :: number) - 1
			match:SetAttribute("TimeLeft", math.max(timeLeft, 0))
			if timeLeft <= 0 then
				local quarter = match:GetAttribute("Quarter") :: number
				if quarter >= Config.QUARTERS then
					finishMatch()
					task.wait(15)
					resetMatch()
					match:SetAttribute("Status", "Esperando")
				else
					match:SetAttribute("Status", "Descanso")
					sfx("chicharra", nil)
					announce("Fin del cuarto " .. quarter)
					task.wait(Config.BREAK_SECONDS)
					match:SetAttribute("Quarter", quarter + 1)
					match:SetAttribute("TimeLeft", Config.QUARTER_SECONDS)
					resetBall(matchBall)
					match:SetAttribute("Status", "Jugando")
					announce("Cuarto " .. (quarter + 1))
				end
			end
		end
	end
end)

-- Guardado periódico por si el servidor se cae.
task.spawn(function()
	while true do
		task.wait(120)
		for _, p in Players:GetPlayers() do
			task.spawn(Stats.save, p)
		end
	end
end)

--!strict
-- Lógica del partido: selección de equipos, balón, tiros, robos,
-- canastas, reloj y marcador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local TeamsService = game:GetService("Teams")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local LNBP = require(Shared.Teams)
local Court = require(script.Parent.Court)

type Side = "Home" | "Away"

local hoops = Court.build()

-------------------------------------------------------------------------------
-- Remotos y estado compartido
-------------------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"

local selectTeamRemote = Instance.new("RemoteFunction")
selectTeamRemote.Name = "SelectTeam"
selectTeamRemote.Parent = remotes

local shootRemote = Instance.new("RemoteEvent")
shootRemote.Name = "Shoot"
shootRemote.Parent = remotes

local stealRemote = Instance.new("RemoteEvent")
stealRemote.Name = "Steal"
stealRemote.Parent = remotes

local announceRemote = Instance.new("RemoteEvent")
announceRemote.Name = "Announce"
announceRemote.Parent = remotes

remotes.Parent = ReplicatedStorage

-- Estado del partido como atributos, para que los clientes lo lean.
local match = Instance.new("Configuration")
match.Name = "Match"
match:SetAttribute("HomeTeamId", "")
match:SetAttribute("AwayTeamId", "")
match:SetAttribute("HomeScore", 0)
match:SetAttribute("AwayScore", 0)
match:SetAttribute("Quarter", 1)
match:SetAttribute("TimeLeft", Config.QUARTER_SECONDS)
match:SetAttribute("Status", "Esperando")
match.Parent = ReplicatedStorage

local function announce(text: string, color: Color3?)
	announceRemote:FireAllClients(text, color or Color3.new(1, 1, 1))
end

-------------------------------------------------------------------------------
-- Equipos de Roblox (para la lista de jugadores)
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

local function playersOnSide(side: Side): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if getSide(p) == side then
			n += 1
		end
	end
	return n
end

local function refreshRobloxTeam(side: Side)
	local info = LNBP.get(sideTeamId(side))
	local team = robloxTeams[side]
	if info then
		team.Name = info.name .. " (" .. (if side == "Home" then "Local" else "Visitante") .. ")"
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
		team.Name = if side == "Home" then "Local" else "Visitante"
	end
	local hoop = hoops[if side == "Home" then 1 else 2]
	Court.setPaintColor(hoop, if info then info.primary else nil)
end

-- Uniforme: torso con el color principal, piernas con el secundario.
local function dressCharacter(player: Player)
	local character = player.Character
	local side = getSide(player)
	if not character or not side then
		return
	end
	local info = LNBP.get(sideTeamId(side))
	if not info then
		return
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
	colors.TorsoColor3 = info.primary
	colors.LeftLegColor3 = info.secondary
	colors.RightLegColor3 = info.secondary
end

-------------------------------------------------------------------------------
-- Balón
-------------------------------------------------------------------------------
pcall(function()
	PhysicsService:RegisterCollisionGroup("Balon")
	PhysicsService:RegisterCollisionGroup("Jugadores")
end)
PhysicsService:CollisionGroupSetCollidable("Balon", "Jugadores", false)

local ball = Instance.new("Part")
ball.Name = "Balon"
ball.Shape = Enum.PartType.Ball
ball.Size = Vector3.one * Config.BALL_DIAMETER
ball.Color = Color3.fromRGB(230, 100, 25)
ball.Material = Enum.Material.Leather
ball.CustomPhysicalProperties = PhysicalProperties.new(0.4, 0.6, 0.72, 1, 1)
ball.CollisionGroup = "Balon"
ball.Parent = workspace

local CENTER = Vector3.new(0, 6, 0)

type ShotInfo = { side: Side, player: Player, points: number, time: number }

local holder: Player? = nil
local holdWeld: Weld? = nil
local lastToucher: Player? = nil
local lastShot: ShotInfo? = nil
local lastBasketTime = 0
local regrabBlock: { [Player]: number } = {}
local stealCooldown: { [Player]: number } = {}

local function setOwnerServer()
	pcall(function()
		ball:SetNetworkOwner(nil)
	end)
end

local function releaseBall()
	if holdWeld then
		holdWeld:Destroy()
		holdWeld = nil
	end
	if holder then
		holder:SetAttribute("HasBall", false)
	end
	holder = nil
	ball.Massless = false
	ball.CanCollide = true
	setOwnerServer()
end

local function resetBall(position: Vector3?)
	releaseBall()
	lastShot = nil
	ball.AssemblyLinearVelocity = Vector3.zero
	ball.AssemblyAngularVelocity = Vector3.zero
	ball.CFrame = CFrame.new(position or CENTER)
end

local function giveBall(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	releaseBall()
	holder = player
	lastToucher = player
	lastShot = nil
	player:SetAttribute("HasBall", true)
	ball.CanCollide = false
	ball.Massless = true
	ball.AssemblyLinearVelocity = Vector3.zero
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = ball
	weld.C0 = CFrame.new(1.4, -1.2, -1.4)
	weld.Parent = ball
	holdWeld = weld
end

-------------------------------------------------------------------------------
-- Selección de equipo
-------------------------------------------------------------------------------
local function assignSide(player: Player, side: Side)
	local previous = getSide(player)
	if holder == player then
		releaseBall()
	end
	player:SetAttribute("Side", side)
	player:SetAttribute("TeamId", sideTeamId(side))
	player.Team = robloxTeams[side]
	dressCharacter(player)
	if previous and previous ~= side and playersOnSide(previous) == 0 then
		match:SetAttribute(previous .. "TeamId", "")
		refreshRobloxTeam(previous)
	end
end

selectTeamRemote.OnServerInvoke = function(player: Player, teamId: any): (boolean, string)
	if typeof(teamId) ~= "string" or LNBP.get(teamId) == nil then
		return false, "Equipo inválido."
	end
	local info = assert(LNBP.get(teamId))
	local home, away = sideTeamId("Home"), sideTeamId("Away")
	local mySide = getSide(player)

	-- Si soy el único de mi lado, puedo cambiar el equipo de ese lado.
	if mySide and playersOnSide(mySide) == 1 then
		local otherId = sideTeamId(if mySide == "Home" then "Away" else "Home")
		if otherId ~= teamId then
			match:SetAttribute(mySide .. "TeamId", teamId)
			refreshRobloxTeam(mySide)
			assignSide(player, mySide)
			for _, p in Players:GetPlayers() do
				dressCharacter(p)
			end
			announce(player.DisplayName .. " juega con " .. info.name .. " de " .. info.city, info.primary)
			return true, "Ahora juegas con " .. info.name .. "."
		end
	end

	local side: Side
	if home == teamId then
		side = "Home"
	elseif away == teamId then
		side = "Away"
	elseif home == "" then
		side = "Home"
	elseif away == "" then
		side = "Away"
	else
		local h, a = LNBP.get(home), LNBP.get(away)
		return false,
			string.format(
				"El partido es %s vs %s. Únete a uno de esos equipos.",
				if h then h.name else "?",
				if a then a.name else "?"
			)
	end

	if sideTeamId(side) == "" then
		match:SetAttribute(side .. "TeamId", teamId)
		refreshRobloxTeam(side)
	end
	assignSide(player, side)
	announce(player.DisplayName .. " juega con " .. info.name .. " de " .. info.city, info.primary)
	return true, "Ahora juegas con " .. info.name .. "."
end

-------------------------------------------------------------------------------
-- Tiro
-------------------------------------------------------------------------------
local rng = Random.new()

local function nearestHoop(position: Vector3)
	local best, bestDist = hoops[1], math.huge
	for _, hoop in hoops do
		local d = (Vector3.new(position.X, 0, position.Z) - Vector3.new(hoop.rimCenter.X, 0, hoop.rimCenter.Z)).Magnitude
		if d < bestDist then
			best, bestDist = hoop, d
		end
	end
	return best, bestDist
end

shootRemote.OnServerEvent:Connect(function(player: Player, power: any)
	if holder ~= player or typeof(power) ~= "number" or power ~= power then
		return
	end
	local side = getSide(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not side or not root or not humanoid then
		return
	end
	power = math.clamp(power, 0, 1)

	local hoop, dist = nearestHoop(root.Position)
	local start = root.Position + Vector3.new(0, 2.5, 0) + root.CFrame.LookVector * 1.5
	local target = hoop.rimCenter + Vector3.new(0, 0.2, 0)

	-- Velocidad ideal para llegar al aro en un tiempo que depende de la distancia.
	local g = Vector3.new(0, -workspace.Gravity, 0)
	local t = 0.55 + dist * 0.008
	local velocity = (target - start - 0.5 * g * t * t) / t

	-- Error según qué tan lejos quedó la barra del punto ideal.
	local err = power - Config.SHOT_SWEET_SPOT
	local perfect = math.abs(err) <= 0.05
	local rangeFactor = if perfect then 1 else 1 + err * 0.35
	local spread = (if perfect then 0.004 else 0.02 + math.abs(err) * 0.08) + dist * 0.0004
	local angle = rng:NextNumber(-1, 1) * spread
	local horizontal = Vector3.new(velocity.X, 0, velocity.Z) * rangeFactor
	horizontal = CFrame.Angles(0, angle, 0):VectorToWorldSpace(horizontal)
	velocity = Vector3.new(horizontal.X, velocity.Y, horizontal.Z)

	local points = if dist > Config.THREE_POINT_RADIUS then 3 else 2

	releaseBall()
	humanoid.Jump = true
	regrabBlock[player] = os.clock() + Config.REGRAB_COOLDOWN
	lastToucher = player
	lastShot = { side = side, player = player, points = points, time = os.clock() }
	ball.CFrame = CFrame.new(start)
	ball.AssemblyLinearVelocity = velocity
	ball.AssemblyAngularVelocity = root.CFrame.RightVector * -12
end)

-------------------------------------------------------------------------------
-- Robo de balón
-------------------------------------------------------------------------------
stealRemote.OnServerEvent:Connect(function(player: Player)
	local currentHolder = holder
	local mySide = getSide(player)
	if not currentHolder or currentHolder == player or not mySide then
		return
	end
	if getSide(currentHolder) == mySide then
		return
	end
	if (stealCooldown[player] or 0) > os.clock() then
		return
	end
	stealCooldown[player] = os.clock() + Config.STEAL_COOLDOWN
	local myChar, theirChar = player.Character, currentHolder.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart") :: BasePart?
	local theirRoot = theirChar and theirChar:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not myRoot or not theirRoot then
		return
	end
	if (myRoot.Position - theirRoot.Position).Magnitude > Config.STEAL_RANGE then
		return
	end
	if rng:NextNumber() < Config.STEAL_CHANCE then
		giveBall(player)
		regrabBlock[currentHolder] = os.clock() + Config.REGRAB_COOLDOWN * 2
		announce("¡Robo de " .. player.DisplayName .. "!", Color3.fromRGB(255, 220, 80))
	end
end)

-------------------------------------------------------------------------------
-- Canastas
-------------------------------------------------------------------------------
local function addScore(side: Side, points: number, scorer: Player?)
	local key = side .. "Score"
	match:SetAttribute(key, (match:GetAttribute(key) :: number) + points)
	if scorer then
		local stats = scorer:FindFirstChild("leaderstats")
		local pts = stats and stats:FindFirstChild("Puntos") :: IntValue?
		if pts then
			pts.Value += points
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

local previousBallPos = ball.Position

local function checkBasket()
	local current = ball.Position
	local prev = previousBallPos
	previousBallPos = current
	if holder or os.clock() - lastBasketTime < 1 then
		return
	end
	for _, hoop in hoops do
		local rimY = hoop.rimCenter.Y
		if prev.Y >= rimY and current.Y < rimY then
			local alpha = (prev.Y - rimY) / (prev.Y - current.Y)
			local crossing = prev:Lerp(current, alpha)
			local flat = Vector2.new(crossing.X - hoop.rimCenter.X, crossing.Z - hoop.rimCenter.Z)
			if flat.Magnitude < Config.RIM_RADIUS - 0.15 then
				lastBasketTime = os.clock()
				local shot = lastShot
				if shot and os.clock() - shot.time < 6 then
					addScore(shot.side, shot.points, shot.player)
				elseif lastToucher and getSide(lastToucher) then
					addScore(assert(getSide(lastToucher)), 2, lastToucher)
				end
				lastShot = nil
				return
			end
		end
	end
end

-------------------------------------------------------------------------------
-- Recoger balón y dribleo
-------------------------------------------------------------------------------
local function tryPickup()
	if holder then
		return
	end
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		if getSide(player) and (regrabBlock[player] or 0) < now then
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and humanoid and humanoid.Health > 0 then
				if (root.Position - ball.Position).Magnitude < 4 then
					giveBall(player)
					return
				end
			end
		end
	end
end

local function updateDribble()
	local weld = holdWeld
	local currentHolder = holder
	if not weld or not currentHolder then
		return
	end
	local character = currentHolder.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or weld.Part0 == nil or weld.Part0.Parent == nil then
		releaseBall()
		return
	end
	local moving = humanoid.MoveDirection.Magnitude > 0.1
	-- El balón baja hasta el piso y regresa a la mano mientras corres.
	local y = if moving then -2.3 + math.abs(math.sin(os.clock() * 9)) * 1.3 else -1.2
	weld.C0 = CFrame.new(1.4, y, -1.4)
end

RunService.Heartbeat:Connect(function()
	updateDribble()
	tryPickup()
	checkBasket()
	local p = ball.Position
	if p.Y < -30 or math.abs(p.X) > Config.COURT_LENGTH or math.abs(p.Z) > Config.COURT_WIDTH * 2 then
		resetBall()
		announce("Balón fuera. Saque desde el centro.")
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
	player.CharacterAdded:Connect(function(character)
		setCollisionGroup(character)
		character:WaitForChild("Humanoid")
		task.wait(0.2)
		dressCharacter(player)
	end)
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
	end
end

Players.PlayerRemoving:Connect(function(player)
	if holder == player then
		resetBall()
	end
	regrabBlock[player] = nil
	stealCooldown[player] = nil
	local side = getSide(player)
	player:SetAttribute("Side", nil)
	if side and playersOnSide(side) == 0 then
		match:SetAttribute(side .. "TeamId", "")
		refreshRobloxTeam(side)
	end
	if playersOnSide("Home") + playersOnSide("Away") == 0 then
		resetMatch()
		match:SetAttribute("Status", "Esperando")
	end
end)

-------------------------------------------------------------------------------
-- Reloj del partido
-------------------------------------------------------------------------------
local function anyPlaying(): boolean
	return playersOnSide("Home") + playersOnSide("Away") > 0
end

task.spawn(function()
	while true do
		task.wait(1)
		local status = match:GetAttribute("Status")
		if status == "Esperando" then
			if anyPlaying() then
				resetMatch()
				resetBall()
				match:SetAttribute("Status", "Jugando")
				announce("¡Comienza el partido!")
			end
		elseif status == "Jugando" then
			local timeLeft = (match:GetAttribute("TimeLeft") :: number) - 1
			match:SetAttribute("TimeLeft", math.max(timeLeft, 0))
			if timeLeft <= 0 then
				local quarter = match:GetAttribute("Quarter") :: number
				if quarter >= Config.QUARTERS then
					match:SetAttribute("Status", "Final")
					local hs, as = match:GetAttribute("HomeScore") :: number, match:GetAttribute("AwayScore") :: number
					local h, a = LNBP.get(sideTeamId("Home")), LNBP.get(sideTeamId("Away"))
					if hs == as then
						announce(string.format("¡Final! Empate %d - %d", hs, as))
					else
						local winner = if hs > as then h else a
						announce(
							string.format(
								"¡Final! Gana %s %d - %d",
								if winner then winner.name else (if hs > as then "Local" else "Visitante"),
								math.max(hs, as),
								math.min(hs, as)
							),
							if winner then winner.primary else nil
						)
					end
					resetBall()
					task.wait(15)
					resetMatch()
					match:SetAttribute("Status", "Esperando")
				else
					match:SetAttribute("Status", "Descanso")
					announce("Fin del cuarto " .. quarter)
					task.wait(Config.BREAK_SECONDS)
					match:SetAttribute("Quarter", quarter + 1)
					match:SetAttribute("TimeLeft", Config.QUARTER_SECONDS)
					resetBall()
					match:SetAttribute("Status", "Jugando")
					announce("Cuarto " .. (quarter + 1))
				end
			end
		end
	end
end)

resetBall()

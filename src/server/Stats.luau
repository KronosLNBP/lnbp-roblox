--!strict
-- Estadísticas y ajustes por jugador. Se guardan en un DataStore; si el
-- DataStore no está disponible (por ejemplo en Studio sin acceso a las API),
-- el juego sigue funcionando y solo no se guarda nada.

local DataStoreService = game:GetService("DataStoreService")

local Stats = {}

-- Estadísticas de carrera (se guardan).
Stats.CAREER = {
	"PartidosJugados",
	"PartidosGanados",
	"Puntos",
	"Canastas",
	"Triples",
	"Tiros",
	"Robos",
	"PracticaAciertos",
	"PracticaTiros",
}

-- Estadísticas del partido actual (no se guardan).
Stats.MATCH = { "PartidoPuntos", "PartidoTriples", "PartidoRobos", "PartidoTiros", "PartidoCanastas" }

-- Ajustes del jugador (se guardan) con sus valores por defecto.
Stats.SETTINGS_DEFAULTS = {
	VolumenEfectos = 0.8,
	VolumenMusica = 0.5,
	MostrarAyuda = true,
} :: { [string]: any }

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("LNBP_Jugadores_v1")
end)

local function keyFor(player: Player): string
	return "jugador_" .. player.UserId
end

local function folder(player: Player): Configuration
	return player:FindFirstChild("Estadisticas") :: Configuration
end

function Stats.load(player: Player)
	local config = Instance.new("Configuration")
	config.Name = "Estadisticas"
	for _, name in Stats.CAREER do
		config:SetAttribute(name, 0)
	end
	for _, name in Stats.MATCH do
		config:SetAttribute(name, 0)
	end
	config.Parent = player

	for name, value in Stats.SETTINGS_DEFAULTS do
		player:SetAttribute(name, value)
	end

	local data: any = nil
	if store then
		local ok, result = pcall(function()
			return (store :: DataStore):GetAsync(keyFor(player))
		end)
		if ok then
			data = result
		else
			warn("[LNBP] No se pudieron cargar los datos de " .. player.Name .. ": " .. tostring(result))
		end
	end
	if typeof(data) == "table" then
		if typeof(data.carrera) == "table" then
			for _, name in Stats.CAREER do
				local v = data.carrera[name]
				if typeof(v) == "number" then
					config:SetAttribute(name, v)
				end
			end
		end
		if typeof(data.ajustes) == "table" then
			for name, default in Stats.SETTINGS_DEFAULTS do
				local v = data.ajustes[name]
				if typeof(v) == typeof(default) then
					player:SetAttribute(name, v)
				end
			end
		end
	end
	player:SetAttribute("DatosCargados", true)
end

function Stats.save(player: Player)
	local config = folder(player)
	if not store or not config then
		return
	end
	local carrera = {}
	for _, name in Stats.CAREER do
		carrera[name] = config:GetAttribute(name)
	end
	local ajustes = {}
	for name in Stats.SETTINGS_DEFAULTS do
		ajustes[name] = player:GetAttribute(name)
	end
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(keyFor(player), { carrera = carrera, ajustes = ajustes })
	end)
	if not ok then
		warn("[LNBP] No se pudieron guardar los datos de " .. player.Name .. ": " .. tostring(err))
	end
end

function Stats.add(player: Player, name: string, amount: number?)
	local config = folder(player)
	if config then
		config:SetAttribute(name, ((config:GetAttribute(name) :: number?) or 0) + (amount or 1))
	end
end

function Stats.resetMatch(player: Player)
	local config = folder(player)
	if config then
		for _, name in Stats.MATCH do
			config:SetAttribute(name, 0)
		end
	end
end

-- Guarda un ajuste enviado por el cliente, validando tipo y rango.
function Stats.setSetting(player: Player, name: any, value: any)
	if typeof(name) ~= "string" then
		return
	end
	local default = Stats.SETTINGS_DEFAULTS[name]
	if default == nil or typeof(value) ~= typeof(default) then
		return
	end
	if typeof(value) == "number" then
		if value ~= value then
			return
		end
		value = math.clamp(value, 0, 1)
	end
	player:SetAttribute(name, value)
end

return Stats

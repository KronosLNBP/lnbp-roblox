--!strict
-- Sedes de la LNBP. Son canchas inspiradas en cada arena (colores del equipo
-- local, tamaño de las gradas según su aforo); no copian diseños ni logos.

export type Venue = {
	id: string,
	name: string,
	city: string,
	teamId: string, -- equipo que juega de local ahí
	capacity: number,
	apron: Color3, -- piso alrededor de la duela
	wood: Color3,
	standsA: Color3,
	standsB: Color3,
	walls: Color3,
	ambient: Color3,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Venues: { Venue } = {
	{
		id = "MOBIL",
		name = "Arena Mobil",
		city = "Monterrey",
		teamId = "FRM",
		capacity = 5000,
		apron = rgb(18, 18, 20),
		wood = rgb(222, 176, 118),
		standsA = rgb(25, 25, 28),
		standsB = rgb(200, 30, 45),
		walls = rgb(30, 30, 34),
		ambient = rgb(125, 120, 130),
	},
	{
		id = "JDB",
		name = "Gimnasio Olímpico Juan de la Barrera",
		city = "Ciudad de México",
		teamId = "DIA",
		capacity = 5242,
		apron = rgb(120, 15, 30),
		wood = rgb(210, 160, 105),
		standsA = rgb(200, 16, 46),
		standsB = rgb(25, 25, 25),
		walls = rgb(70, 20, 25),
		ambient = rgb(135, 115, 115),
	},
	{
		id = "MBA",
		name = "Gimnasio Manuel Bernardo Aguirre",
		city = "Chihuahua",
		teamId = "DOR",
		capacity = 9600,
		apron = rgb(35, 32, 25),
		wood = rgb(214, 167, 112),
		standsA = rgb(212, 160, 23),
		standsB = rgb(30, 30, 30),
		walls = rgb(60, 55, 40),
		ambient = rgb(135, 130, 110),
	},
	{
		id = "DOMO",
		name = "Domo de la Feria",
		city = "León",
		teamId = "ABE",
		capacity = 4463,
		apron = rgb(30, 30, 30),
		wood = rgb(225, 182, 120),
		standsA = rgb(255, 199, 44),
		standsB = rgb(25, 25, 25),
		walls = rgb(55, 50, 35),
		ambient = rgb(140, 135, 110),
	},
	{
		id = "PSF",
		name = "Auditorio PSF",
		city = "Mexicali",
		teamId = "SOL",
		capacity = 4779,
		apron = rgb(0, 35, 80),
		wood = rgb(218, 170, 110),
		standsA = rgb(255, 140, 0),
		standsB = rgb(0, 35, 80),
		walls = rgb(20, 35, 60),
		ambient = rgb(140, 125, 110),
	},
	{
		id = "ASTROS",
		name = "Arena Astros",
		city = "Guadalajara",
		teamId = "AST",
		capacity = 4000,
		apron = rgb(0, 45, 98),
		wood = rgb(214, 167, 112),
		standsA = rgb(0, 45, 98),
		standsB = rgb(235, 110, 31),
		walls = rgb(15, 30, 60),
		ambient = rgb(120, 125, 140),
	},
	{
		id = "POLI",
		name = "Polifórum Benito Juárez",
		city = "Cancún",
		teamId = "CAL",
		capacity = 4800,
		apron = rgb(0, 120, 130),
		wood = rgb(228, 186, 128),
		standsA = rgb(255, 102, 0),
		standsB = rgb(0, 170, 180),
		walls = rgb(0, 70, 80),
		ambient = rgb(125, 140, 140),
	},
}

local byId: { [string]: Venue } = {}
local byTeam: { [string]: Venue } = {}
for _, v in Venues do
	byId[v.id] = v
	byTeam[v.teamId] = v
end

return {
	list = Venues,
	default = Venues[1],
	get = function(id: string?): Venue?
		return if id then byId[id] else nil
	end,
	forTeam = function(teamId: string?): Venue?
		return if teamId then byTeam[teamId] else nil
	end,
}

--!strict
-- Equipos de la LNBP (Liga Nacional de Baloncesto Profesional de México).
-- Solo usamos nombre, ciudad y colores aproximados: no hay logos oficiales.
-- Para agregar o quitar un equipo basta con editar esta lista.

export type TeamInfo = {
	id: string,
	name: string,
	city: string,
	short: string,
	primary: Color3,
	secondary: Color3,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Teams: { TeamInfo } = {
	{ id = "ABE", name = "Abejas", city = "León", short = "ABE", primary = rgb(255, 199, 44), secondary = rgb(25, 25, 25) },
	{ id = "AST", name = "Astros", city = "Jalisco", short = "AST", primary = rgb(0, 45, 98), secondary = rgb(235, 110, 31) },
	{ id = "CAL", name = "El Calor", city = "Cancún", short = "CAL", primary = rgb(255, 102, 0), secondary = rgb(0, 170, 180) },
	{ id = "DIA", name = "Diablos Rojos", city = "México", short = "DIA", primary = rgb(200, 16, 46), secondary = rgb(25, 25, 25) },
	{ id = "DOR", name = "Dorados", city = "Chihuahua", short = "DOR", primary = rgb(212, 160, 23), secondary = rgb(30, 30, 30) },
	{ id = "FRM", name = "Fuerza Regia", city = "Monterrey", short = "FRM", primary = rgb(20, 20, 20), secondary = rgb(200, 30, 45) },
	{ id = "HAL", name = "Halcones", city = "Xalapa", short = "HAL", primary = rgb(0, 82, 155), secondary = rgb(230, 180, 40) },
	{ id = "LIB", name = "Libertadores", city = "Querétaro", short = "LIB", primary = rgb(0, 51, 153), secondary = rgb(240, 240, 240) },
	{ id = "LOB", name = "Lobos Plateados BUAP", city = "Puebla", short = "LOB", primary = rgb(165, 168, 175), secondary = rgb(0, 40, 85) },
	{ id = "MIN", name = "Mineros", city = "Zacatecas", short = "MIN", primary = rgb(0, 60, 130), secondary = rgb(250, 200, 0) },
	{ id = "PAN", name = "Panteras", city = "Aguascalientes", short = "PAN", primary = rgb(85, 40, 130), secondary = rgb(25, 25, 25) },
	{ id = "SAN", name = "Santos", city = "San Luis Potosí", short = "SAN", primary = rgb(0, 122, 61), secondary = rgb(230, 190, 60) },
	{ id = "SOL", name = "Soles", city = "Mexicali", short = "SOL", primary = rgb(255, 140, 0), secondary = rgb(0, 35, 80) },
}

local byId: { [string]: TeamInfo } = {}
for _, team in Teams do
	byId[team.id] = team
end

return {
	list = Teams,
	get = function(id: string?): TeamInfo?
		if id == nil then
			return nil
		end
		return byId[id]
	end,
}

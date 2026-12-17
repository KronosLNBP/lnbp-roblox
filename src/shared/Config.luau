--!strict
-- Medidas FIBA convertidas a studs (1 m = 3.5 studs) y reglas del partido.

local M = 3.5 -- studs por metro

local Config = {
	METER = M,

	-- Cancha (28 x 15 m)
	COURT_LENGTH = 28 * M,
	COURT_WIDTH = 15 * M,
	COURT_ORIGIN = Vector3.new(0, 0, 0),
	LINE_WIDTH = 0.05 * M + 0.1,

	-- Aro y tablero
	RIM_HEIGHT = 3.05 * M,
	RIM_RADIUS = 1.3, -- un poco más grande que el real para que sea divertido
	RIM_FROM_BASELINE = 1.575 * M,
	BACKBOARD_FROM_BASELINE = 1.2 * M,
	BACKBOARD_SIZE = Vector2.new(1.8 * M, 1.05 * M),

	-- Líneas
	THREE_POINT_RADIUS = 6.75 * M,
	THREE_POINT_CORNER = 0.9 * M, -- distancia de la línea de tres a la banda
	KEY_WIDTH = 4.9 * M,
	KEY_LENGTH = 5.8 * M,
	CIRCLE_RADIUS = 1.8 * M,

	-- Balón
	BALL_DIAMETER = 1.4,

	-- Partido
	QUARTERS = 4,
	QUARTER_SECONDS = 180,
	BREAK_SECONDS = 10,
	REGRAB_COOLDOWN = 0.6,
	STEAL_RANGE = 6,
	STEAL_CHANCE = 0.35,
	STEAL_COOLDOWN = 1.5,
	SHOT_SWEET_SPOT = 0.8, -- punto ideal de la barra de tiro (0 a 1)

	-- Práctica: cancha aparte, lejos de la principal
	PRACTICE_OFFSET = Vector3.new(0, 0, 260),
	PRACTICE_BALLS = 4,

	-- Modo Calle: cancha urbana, barrios Norte y Sur, a 21 puntos
	STREET_OFFSET = Vector3.new(-320, 0, 0),
	STREET_TARGET = 21,
	TRICK_COOLDOWN = 1.2,
	TRICK_SPEED = 28,
	TRICK_DURATION = 0.9,
	TRICK_STYLE = 18,
	TRICK_SHAKE_RANGE = 7,
	TRICK_STUN = 0.9,
	BASKET_STYLE = 25,

	-- Sonido. Pon aquí el ID de una pista de audio del Creator Store
	-- (por ejemplo "rbxassetid://1234567890") para tener música de fondo.
	MUSIC_ID = "",
}

return Config

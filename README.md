# LNBP Roblox: cancha de basquetbol

Juego de basquetbol para Roblox con los equipos de la **LNBP** (Liga Nacional de
Baloncesto Profesional de México). Todo se genera por código: la cancha con
medidas FIBA, los aros, el balón, el marcador y el menú de equipos.

> Solo se usan los nombres, ciudades y colores de los equipos. No se incluyen
> logos oficiales.

## Qué trae

- **Cancha** de 28 x 15 m con duela, líneas de tres puntos, pintura, círculos,
  tableros de cristal, aros con rebote, redes, gradas y luces.
- **Equipos LNBP**: Abejas de León, Astros de Jalisco, El Calor de Cancún,
  Diablos Rojos del México, Dorados de Chihuahua, Fuerza Regia de Monterrey,
  Halcones de Xalapa, Libertadores de Querétaro, Lobos Plateados BUAP,
  Mineros de Zacatecas, Panteras de Aguascalientes, Santos del Potosí y
  Soles de Mexicali. Se editan en `src/shared/Teams.luau`.
- **Menú principal**: al entrar ves la cancha desde una cámara que gira, con
  botones para Jugar, Práctica, Elegir equipo (con vista previa de colores y
  de qué lado jugarías), Sedes, Estadísticas, Ajustes y Cómo jugar, más una
  tarjeta con el partido en curso. El botón *Menú* en el juego lo vuelve a
  abrir.
- **Sedes**: Arena Mobil (Monterrey), Gimnasio Olímpico Juan de la Barrera
  (CDMX), Gimnasio Manuel Bernardo Aguirre (Chihuahua), Domo de la Feria
  (León), Auditorio PSF (Mexicali), Arena Astros (Guadalajara) y Polifórum
  Benito Juárez (Cancún). Cada una cambia colores del piso, gradas, muros y
  letreros, y el tamaño de las gradas va según su aforo. Si nadie elige sede,
  se juega en la casa del equipo local. Se editan en `src/shared/Venues.luau`.
- **Modo Calle** (basket callejero arcade, diseño propio): cancha urbana al
  aire libre con asfalto, reja, murales de grafiti y luces de neón. Barrio
  Norte contra barrio Sur, a 21 puntos (1 adentro, 2 desde fuera del arco).
  Con **Q** (Y en control, botón *Finta* en celular) haces fintas que te dan
  velocidad y sientan al rival que esté cerca. Las fintas y canastas llenan el
  medidor de **estilo**; al llenarlo quedas *en fuego* y tu siguiente tiro es
  perfecto y vale doble. La cámara se abre más en este modo.
- **Práctica**: una cancha aparte con balones propios que cuenta aciertos,
  porcentaje y racha.
- **Estadísticas**: de carrera (partidos, ganados, puntos, triples, robos,
  porcentaje de tiro y de práctica) y del partido en curso por jugador. Se
  guardan con DataStore; en Studio activa *Game Settings > Security > Enable
  Studio Access to API Services* para que se guarden al probar.
- **Ajustes**: volumen de efectos y de música, y mostrar u ocultar la ayuda
  de controles. Para música de fondo pon un ID de audio en `MUSIC_ID` dentro
  de `src/shared/Config.luau`.
- **Partido**: el primer equipo elegido es Local y el segundo Visitante. Tu
  personaje se viste con los colores del equipo y la pintura de cada canasta
  se tiñe del color del equipo.
- **Balón**: acércate para tomarlo y driblea al correr. Mantén clic (R2 en
  control, botón *Tirar* en celular) y suelta cuando la barra esté en la zona
  verde. Desde fuera del arco vale 3 puntos. Con **E** (X en control) intentas
  robar el balón a un rival cercano.
- **Marcador y reloj**: 4 cuartos de 3 minutos, anuncios de canastas, triples
  y robos, y puntos por jugador en la tabla de Roblox.

Las reglas y medidas (duración de cuartos, tamaño del aro, probabilidad de
robo, etc.) están en `src/shared/Config.luau`.

## Abrirlo en Roblox Studio

### Opción rápida: archivo de lugar

1. Instala [Rokit](https://github.com/rojo-rbx/rokit) o descarga
   [Rojo 7.4](https://github.com/rojo-rbx/rojo/releases).
2. En la carpeta del repo ejecuta:
   ```sh
   rojo build -o LNBP.rbxlx
   ```
3. Abre `LNBP.rbxlx` con doble clic (o *Archivo > Abrir* en Studio) y dale
   **Play**.

### Opción con sincronización en vivo (para seguir programando)

1. Instala las herramientas con `rokit install` (usa `rokit.toml`).
2. Instala el plugin de Rojo en Studio: `rojo plugin install`.
3. En la carpeta del repo ejecuta `rojo serve`.
4. En Studio abre una *Baseplate* nueva, borra la `Baseplate` del Workspace,
   abre el panel **Rojo** y pulsa **Connect**. Cada cambio que guardes en
   `src/` aparece en Studio al instante.

Para probar con dos equipos usa *Test > Clients and Servers* con 2 jugadores.

## Estructura

```
default.project.json         Mapa de Rojo hacia Studio
src/shared/   -> ReplicatedStorage.Shared
  Teams.luau                 Equipos LNBP (nombre, ciudad, colores)
  Venues.luau                Sedes (nombre, ciudad, colores, aforo)
  Config.luau                Medidas de la cancha, reglas y música
src/server/   -> ServerScriptService.Server
  Court.luau                 Construye la cancha y cada sede
  Stats.luau                 Estadísticas y ajustes guardados (DataStore)
  Main.server.luau           Partido, práctica, balones, tiros, robos, marcador
src/client/   -> StarterPlayer.StarterPlayerScripts.Client
  Menu.client.luau           Menú principal y selección de equipo
  Hud.client.luau            Marcador, anuncios y panel de práctica
  Sound.luau / Audio.client.luau  Efectos de sonido y música
  Controls.client.luau       Barra de tiro y robo
```

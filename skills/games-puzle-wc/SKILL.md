---
name: games-puzle-wc
description: "Desarrollo y verificación de juegos de puzle estilo Tetris con pygame: contrato de coordenadas, límites, tests headless en sandbox y errores de render ya conocidos."
---

# Games Puzle (WC) — desarrollo y verificación de juegos de puzle con pygame

Usar esta skill al crear o modificar juegos de puzle (Tetris, match-3, sokoban, puzles de bloques) en Python con pygame, o al depurar fallas de límites, posiciones o render en ese tipo de juego.

## 1. Arquitectura

- Separar lógica pura de renderizado: una clase `Game` (tablero, piezas, puntuación, temporizadores) que no toque superficies de pygame. Así toda la lógica se puede probar headless sin ventana.
- Un único punto de verdad para las colisiones: una función `valid(piece, x, y, rot)` que rechace celdas fuera de `COLS×ROWS` o sobre bloques fijos. Wall kicks, hold y spawns deben validarse a través de esa misma función; nunca con comprobaciones ad hoc.
- Constantes de tablero (`COLS`, `ROWS`) y de tiempos (DAS, ARR, lock delay) en un bloque único al inicio.

## 2. Contrato de coordenadas (causa raíz del peor bug hasta ahora)

- Documentar si las celdas de una forma son `(col, fila)` dentro de una cuadrícula 4×4, y no mezclar convenciones.
- Un helper tipo `cells_of(piece, x, y, rot)` debe devolver coordenadas **absolutas** del tablero (ya con `piece.x`/`piece.y` sumados). Contrato: quien lo llame NO vuelve a sumar `piece.x`/`piece.y`.
- Síntoma de violar el contrato: la pieza se dibuja al doble de su posición, queda recortada por el clip del marco y parece "salirse por la derecha" o "caer por debajo del horizonte".
- Para pieza fantasma / previsualización de aterrizaje: conservar la columna y mover solo la fila → `fila_aterrizaje = ghost_y + (fila_celda - piece.y)`.

## 3. Renderizado

- Recortar todo lo dibujado dentro del tablero con `surf.set_clip(frame)`. Pero ojo: **el clip esconde los bugs de posición** (los corta sin dejar píxeles fuera del marco). Nunca verificar el render solo buscando "sangrado fuera del marco".
- Efectos que registran un origen (rastro de hard drop, partículas): capturar el valor **antes** de mutar la posición (p. ej. `orig_y` antes del bucle de caída), si no el rastro nace en el impacto.
- Fondos y degradados: dibujarlos sobre la superficie que realmente se hace blit a la pantalla. Una superficie `world` opaca rellenada con un color plano tapa el degradado dibujado antes en `screen`.
- Elementos decorativos (piezas flotantes del menú): hacerlos oscilar o envolverlos considerando el tamaño completo del elemento en píxeles (span × tamaño de celda). Con `( ...) % h` sin considerar la altura, la pieza queda media hundida en el borde y teletransporta.
- Miniaturas de preview (HOLD / SIGUIENTES): aplicar `set_clip(caja)` alrededor del dibujado para que el glow no se salga de la caja.

## 4. Verificación headless en el sandbox

- PyPI puede estar bloqueado: instalar pygame desde el wheel que suba el usuario (cp310 linux x86_64) con `python3 -m pip install --break-system-packages <ruta.whl>`.
- Ejecutar sin pantalla: `SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy`. Guardar frames con `pygame.image.save(screen, "frame.png")` e inspeccionarlos con la herramienta Read.
- Cheques de píxel con `pygame.surfarray.pixels3d(screen)`: el arreglo viene en orden `(ancho, alto, 3)`, o sea se indexa `arr[x, y]`. Indexarlo como `arr[y, x]` (transpuesto) hace que un test correcto parezca fallar.
- Test de posición (el que detecta el bug de coordenadas duplicadas): renderizar con y sin pieza activa, diferencia las dos imágenes y exigir que el cambio exista exactamente en las celdas absolutas esperadas y NO en posiciones alternativas erróneas.
- Probar el layout en varias resoluciones: mínima permitida, por defecto, grande y vertical/retratos.

## 5. Disciplina de tests

- Test de estrés de invariantes: N partidas × M acciones aleatorias (mover, rotar, soft drop, hard drop, hold, DAS), verificando tras cada paso que ninguna celda quede fuera de límites; reiniciar la partida al hacer game over.
- Tests deterministas por mecánica: tablero fabricado a mano para limpieza de líneas, kicks SRS, rastro del hard drop, hold con bloqueo.
- Comprobación de mutación: reproducir el bug en una copia del archivo y confirmar que el test FALLA. Un test que nunca ha fallado no prueba nada.
- Recordar que la lógica puede estar sana y el bug estar solo en el render: probar ambas capas por separado.

## 6. Referencia de mecánicas (estilo Tetris moderno)

- 7-bag randomizer, cola de próximas piezas visible, hold con un uso por pieza.
- Rotación SRS con tablas de wall kicks convertidas a coordenadas de pantalla (y hacia abajo).
- DAS/ARR para movimiento horizontal sostenido, lock delay con número máx de resets.
- Puntuación con combo y back-to-back; nivel por líneas con curva de gravedad acotada (mínimo segundos por fila).
- Efectos de "game feel" opcionales: temblor de cámara, flash al tetris, partículas al limpiar líneas, rastro en hard drop — todos deben vivir dentro del clip o de sus cajas.

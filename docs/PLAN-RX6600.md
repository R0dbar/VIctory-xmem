# Plan: VIctory-xmem en una RX 6600 (8 GB)

Meta: la partida carga y aguanta 5 minutos sin corromperse ni agotar la VRAM.

**Estado (2026-11-30): meta de 5 minutos cumplida en 11 de 11 ejecuciones** (`t5` con la imagen rota).

## Punto de partida (2026-11-30, antes de los puntos 1-5)

Escenas con más de 1.000 draws.

| Métrica | Prueba de ~5 min | Última prueba |
|---|---|---|
| FPS / tiempo por frame | 14,7 / 85 ms | 13,3 / 76 ms |
| Espera a la GPU | 31 ms | 35 ms |
| Draws descartados | 234 de 3.190 (7 %) | 386 de 4.418 (9 %) |
| VRAM máxima | agotada | 8.145 de 8.176 MB |
| GTT máxima | sin medir | 13.933 de 15.962 MB |

Límite crítico: la VRAM. Las tres últimas pruebas acabaron en `pin failed`.

## Plan priorizado

| # | Problema | Breve descripción | Salida planteada | Coste | Mejora | Evidencia | Estado |
|---|---|---|---|---|---|---|---|
| 1 | Resolución interna al máximo | `NATIVE=1` renderiza a 1080p; render targets ~1,8 GB | `VICTORY_RENDER_SCALE=0.67` | Almost None | High | Consumo medido | Hecho: render targets 1,47-1,59 GB (antes 1,82) |
| 2 | Draws descartados sin desglose | El contador suma causas distintas | Registrar la causa de cada descarte | Almost None | High | `draw.rs` | Hecho: todo es `builder off` (intencionado) |
| 3 | Memoria del título en 8 GB | Mínimo fijo de 1 GB de VRAM para el título | `VICTORY_TITLE_VRAM_MB` (probar 384) | Low | High | `um.rs` | Hecho: 144 MB del título en VRAM (antes 854) |
| 4 | Presupuesto de VRAM no respetado | El hueco en bloques cuenta como sitio libre | `VICTORY_ROOM_REAL` de foxhound | Low | High | Código; HUD 8,00 de 6,25 GB | Aplicado; el presupuesto se sigue superando |
| 5 | Merge sin commit ni tests | Cambios sin fijar | `cargo test` y commit en una rama | Low | High | Verificado | Hecho (ver Resultados) |
| 6 | Merge en `0x218` | La ruta del fork RDNA2 y su lista de 623 shaders quedan sin uso | Elegir una sola ruta y probarla | Low | Low | `device.rs`; un test falla por ello | Hecho: queda la ruta del fork RDNA2; el test roto desaparece |
| 7 | GTT casi llena | Puede no haber sitio para desalojar VRAM | Ampliar `ttm.pages_limit` y comparar | Low | Low | GTT llegó a 15.045 de 15.962 MB | Pendiente |
| 8 | Pases prescindibles | Defrag de decals y calor | `LEAVE_OUT=1` | Almost None | Low | `p8b`: frame 57 ms frente a 58-59 | Probado: actúa; ganancia de ~1 ms, al límite del ruido |
| 9 | Pipelines gráficos nativos (`0x1c8`) | Más de 16.000 peticiones fallan | `VICTORY_NATIVE_GRAPHICS=1` | Almost None probar / Max arreglar | Max potencial | 34 creados, 24.122 sin pipeline | Probado: sin mejora; casi nada traduce. Coste real: Max |
| 10 | Pipelines de cómputo nativos (`0x218`) | 2.048 fuera; con ellos imagen gris | Activar por mitades hasta hallar el fallo | High | High | `t5`: 625 creados; la cara se corrompe | Probado: imagen rota; sin activar. Falta aislar el shader (High) |
| 11 | Sin alternativa con VRAM llena | Texturas esperan o se resuben | Portar `TEXTURES_IN_PC` y `TEXTURES_BACK` | High | High | Síntoma medido | Pendiente |
| 12 | Streaming atascado | 50.936 en espera; 612.770 sin mapear | Revisar tras 3, 4 y 11 | High | High | Causa sin investigar | Pendiente |
| 13 | Coste GPU de shaders traducidos | 31-35 ms de espera | Perfilar; `HOIST_LOADS`, `BIND_FILTER` | Max | High | `p13`: el cómputo del juego domina | Medido; sin optimizar |
| 14 | Sin ray tracing | Iluminación estimada | Mantener apagado | Max | Almost None | Otros forks | Descartado |

## Notas
- `VICTORY_UNIFIED_VRAM` solo aparece en un comentario: no hace nada.
- ROCm/HIP es cómputo e IA; no se aplica a este renderizador. GTT/TTM es el punto 7.

## Resultados

### Punto 5: tests (2026-11-30)

Con el Wine del sistema 11.22, `vkd3d-proton` y el RADV del repo, en un prefijo desechable. El Wine de
Proton (el ejecutor de `./build.sh test`) no devuelve salida y se cuelga. `victory-gpu` se ejecuta en
serie, saltando el test que tumba el proceso. Línea base: el fork RDNA2 sin nuestros cambios.

| Crate | Resultado | Frente a la base |
|---|---|---|
| core, pe, pipeline, formats, game, victory | todo pasa | sin comparar |
| shader | 398 pasan, 5 fallan | 4 heredados; 1 nuestro: `method_0x218_pieces_make_a_compute_program` |
| gpu | 300 pasan, 12 fallan, 1 tumba el proceso | ningún fallo nuevo; la base tiene 1 más |
| hle | 204 pasan, 2 fallan (`ws2_32` de Wine, carpeta no NTFS) | sin comparar |
| loader | 1 falla (intenta ejecutar `cargo` desde Windows) | sin comparar |

El fallo nuestro: al fusionar quedó la forma del fork RDNA2 de dimensionar las constantes raíz de `0x218`
(documenta un caso, media casa recortada), incompatible con la del test. Esa ruta está apagada por defecto.

### Prueba `trial5` (2026-11-30, puntos 1-4 juntos)

`run.conf` (ignorado por git): `NATIVE=1`, `VICTORY_RENDER_SCALE=0.67`, `VICTORY_BVH_BUILDER=0`,
`VICTORY_BVH_IN_PLACE=0`, `VICTORY_TEXTURE_MAX=1024`, `VICTORY_TITLE_VRAM_MB=1024`,
`VICTORY_AMBIENT=1.0`, `VICTORY_AMBIENT_FLOOR=0.1`. Enter automático; sin tocar el mando.

| Métrica | Antes | `trial5` |
|---|---|---|
| Aguante tras Enter | 42 s y 67 s (`pin failed`) | **302 s**, parada por el vigilante al cumplir el objetivo |
| Crashes / errores / `pin failed` | `pin failed` | 0 / 0 / 0 |
| VRAM máxima | 8.145-8.154 MB | 7.966 MB (media 7.923 desde el segundo 60) |
| GTT máxima | 13.933 MB | **15.045 MB** de 15.962 |
| FPS medios (más de 1.000 draws) | 13,3-14,7 | 17,3 (escenas distintas; no es una comparación exacta) |
| Tiempo por frame / espera GPU | 76-85 / 31-35 ms | 63 / 40 ms |
| Memoria del título en VRAM | 854 MB | 144 MB |

- Imagen correcta en las capturas de los segundos 15, 60, 120, 180 y 300: carga, celda, pasillo,
  reja con objetivo y exterior. La más pesada (9.500 draws) bajó a 7,2 FPS.
- **Descartes:** en 332 muestras, todos son `builder off` (pases de ray tracing apagados a propósito).
  Las otras cuatro causas suman 0: no se pierde ningún draw de la imagen.
- **Streaming:** siguen 44.183 texturas esperando memoria y 439.087 saltadas por no mapeadas.
- No se puede atribuir la mejora a un punto concreto: se aplicaron juntos.

### Mando DualShock 4 (2026-11-30)

El volante G29 y un Arduino Leonardo ocupaban las ranuras 0 y 1 de XInput. En `run.conf`:
`SDL_GAMECONTROLLER_IGNORE_DEVICES` y `SDL_JOYSTICK_IGNORE_DEVICES=0x046d/0xc260,0x2341/0x8036`.
Con un sondeo de XInput en el prefijo del juego: antes 2 ranuras activas; después solo la 0, que se
apaga al ignorar también el DS4 (`054c:09cc`). Comprobado jugando por el usuario.

### Un cambio por prueba (2026-11-30, de 30 a 300 s tras el Enter)

| Prueba | Cambio | ms/frame | FPS | Espera GPU | Draws | VRAM máx. | GTT máx. |
|---|---|---|---|---|---|---|---|
| `trial5` | referencia | 59 | 20,7 | 37,9 | 3.752 | 7.963 | 15.045 |
| `ref2` | referencia | 59 | 17,3 | 37,0 | 4.821 | 7.539 | 14.449 |
| `p8-leaveout` | `LEAVE_OUT=1` (sin efecto: otra referencia) | 58 | 17,7 | 36,8 | 4.289 | 7.625 | 14.288 |
| `p9-nativegfx` | `VICTORY_NATIVE_GRAPHICS=1` | 58 | 17,7 | 37,4 | 4.244 | 7.514 | 14.289 |
| `p8b-leaveout` | `LEAVE_OUT=1`, con el salto ya en release | 57 | 17,7 | 35,6 | 4.413 | 7.584 | 14.393 |

- Las cuatro aguantan los 5 minutos, sin crashes, errores ni `pin failed`.
- Ruido entre referencias: 1 ms/frame, unos 3 FPS y 450 MB de VRAM. Usar ms/frame para comparar.
- Las escenas no siempre coinciden: `ref2` avanzó al pasillo mientras `p8` y `p9` seguían en la ventana.
- Punto 9: `graphics_started=34`, `graphics_refused=1`, `graphics_without=24122`. 1.317 shaders no
  traducen; los motivos principales son posición de píxel en punto fijo sin `SV_Position` (779) y una
  dirección desde un parámetro raíz que no lo es (396), seguidos de máscaras de carril.

- Punto 8 (`p8b`): para que `LEAVE_OUT` funcionara hubo que sacar el salto de pipelines de los builds
  `diagnostics` (`pipeline.rs`, `draw.rs`). Omite alrededor de 1 dispatch por frame (sin la opción, 0).
  Espera a la GPU: 35,6 ms frente a 36,8 en `p8`, mismas escenas. Capturas de 60, 180 y 300 s sin
  diferencias visibles; no se ha visto una escena con calor en el exterior. No activado en `run.conf`.

### Punto 13: reparto del tiempo de GPU (`p13`, 2026-12-01)

Build `diag` con `VICTORY_RT_STAMPS=1 VICTORY_PASS_SAMPLE=1`, 258 informes de 30 a 300 s. Aguantó los
5 minutos. Con esta instrumentación el frame sube a 86 ms (58 en release): valen las proporciones, no las
cifras absolutas. Los tiempos pueden solaparse; draws y dispatches se muestrean 1 de cada 32.

| Trabajo | ms/frame | Llamadas por frame |
|---|---|---|
| Cómputo del juego (total muestreado) | 49,2 | ~4.000 |
| Mesh | 9,6 | ~3.700 |
| Draws clásicos | 5,1 | ~730 |
| Barreras de la capa | 0,3 | ~800 |
| Programas que recorren estructuras de RT (con RT apagado) | 2,3 | ~15 |

Dentro del cómputo, los pipelines más caros: `512416d975ace48b` 4,0 ms (204 llamadas),
`f22a76fcb967ee59` 2,0 ms (1 llamada, recorre estructuras), `4a05640ec16718ad` 1,7,
`4115dd63f99a09d7` 1,3, `3cf39f4495b908d0` 1,3, `5b6eed17c131f881` 1,1, `82a2ad6d07417d36` 1,1.
Sin identificar por nombre.

### `t1-rtmiss`: `VICTORY_RT_MISS=1` (2026-12-01)

Omite los pases de skinning que solo alimentan el ray tracing (`CSComputeSkinning*`); no cambia los
recorridos de rayos (eso es `VICTORY_BVH_MISS`).

| | referencias (5 pruebas: 4 sin la opción y `p8b`) | `t1-rtmiss` |
|---|---|---|
| ms/frame | 57-59 | **53** |
| FPS medios | 17,3-20,7 | 18,8 |
| Espera a la GPU | 35,6-37,9 ms | 34,2 ms |
| VRAM máx. | 7.539-7.963 MB | 7.688 MB |

Aguantó los 5 minutos. Capturas de 60, 180 y 300 s sin diferencias visibles frente a `p8`. Una sola
ejecución. **Activado en `run.conf`** el 2026-12-01.

### `t2-bvhmiss`: `VICTORY_BVH_MISS=1` sobre `RT_MISS` (2026-12-01)

La prueba de nodos de rayos falla siempre. 55 ms/frame frente a 53 en `t1`, espera a la GPU 33,9 frente a
34,2: sin mejora medible. Capturas sin diferencias visibles. Aguantó los 5 minutos. Rehace pipelines en la
primera ejecución (unos 2,5 min). **No activado.**

### `t3-scale050`: `VICTORY_RENDER_SCALE=0.5` (frente a 0,67, con `RT_MISS`)

| | `t1` (0,67) | `t3` (0,5) |
|---|---|---|
| ms/frame | 53 | **45** |
| FPS medios | 18,8 | 22,5 |
| Espera a la GPU | 34,2 ms | 26,9 ms |
| VRAM máx. | 7.688 MB | 7.471 MB |

Aguantó los 5 minutos. Con un 44 % menos de píxeles la espera a la GPU baja un 21 %: una parte grande
del trabajo no depende de la resolución. Imagen más blanda; pendiente de que el usuario la valore.
**No activado.**

### `t4-hoist`: `VICTORY_HOIST_LOADS=1` (2026-12-01)

56 ms/frame frente a 53 en `t1`, misma espera a la GPU (34,3 / 34,2). Sin mejora. Aguantó los 5 minutos;
rehacer los pipelines tardó unos 13 minutos. **No activado.**

### Punto 6 (2026-12-01)

`0x218` usa solo la ruta del fork RDNA2. Tests: `shader` 397 pasan, 4 fallos heredados; `gpu` 299 pasan,
los mismos 12 fallos y 1 caída que antes.

### `t5-nativecs`: `VICTORY_NATIVE_COMPUTE=1` (punto 10, 2026-12-01)

625 pipelines creados, 0 rechazados. A los 60 s la cara del personaje está rota (solo ojos y dientes):
al menos un programa se traduce o se ejecuta mal. 54 ms/frame frente a 53 en `t1`, espera a la GPU 35,5
frente a 34,2: **tampoco hay ganancia**. Aguantó los 5 minutos. Solo hay capturas hasta los 60 s (la
ventana dejó de tener el foco). **No activado.**

Para aislar el fallo: dividir `config/native-compute.txt` por mitades con `VICTORY_NATIVE_COMPUTE_ONLY`
(unas 10 pruebas). Sin ganancia de rendimiento, solo se justificaría por calidad de imagen.

## Cambio de prioridad (2026-12-01): fidelidad gráfica antes que FPS

Regresión introducida por este plan y corregida: con `VICTORY_VRAM_BUDGET_MB=6400` el uso superaba el
97 % del presupuesto recortado, así que `over_cap` limitaba **toda textura a 256 px** y `ROOM_REAL`
negaba sitio a texturas nuevas (desde `trial4`). Las caras destrozadas de `t5` son de
`VICTORY_NATIVE_COMPUTE=1` (no activado); en ese log no aparece `61e54e90adccaf6a`, el shader de formas
de la cabeza según VIctory-AMD (relación sin demostrar).

### `f1-fidelity`: texturas a 1024, sin recorte de VRAM ni `RT_MISS`

302 s, 57 ms/frame, 0 shaders sin traducir, VRAM máx. 7.987 MB (**189 MB de margen**), GTT 14.528 MB.
Capturas a resolución completa cada 15 s: caras con forma y piel correctas. Duda abierta: bordes dentados
en lo visto a través del cristal con alambrada (refracción del juego o fallo del pase).
**Es la configuración activa.**

## Memoria unificada: M1-M4 (2026-12-01)

Referencia de partida: `f1`, 57 ms/frame. Enlace de la tarjeta: PCIe 4.0 x8. Todas las pruebas
aguantaron 302 s sin crash ni error.

| Paso | Cambio | Resultado | Decisión |
|---|---|---|---|
| M1 | `VICTORY_TITLE_VRAM_MB` 384 / 1024 / 2048 | 57 / 50 / 49 ms; VRAM del título 144 / 854 / 854 MB | **1024 en `run.conf`** |
| M2 | Texturas a la RAM si la VRAM está llena (`VICTORY_TEXTURES_IN_PC`) | 95.000 creadas en RAM; avisos "sin sitio" 514 -> 0; 50 ms | **Activo por defecto** |
| M3 | `VICTORY_TITLE_VRAM_MB=3200` (bloque de 2.199 MB en VRAM) | 54 ms, preparación 6,8 ms (5,1), VRAM 8.162 MB sobresaturada | **Descartado:** la CPU lee ese bloque |
| M4 | `VICTORY_RECORDS_AUDIT=2048` (por defecto 8192) | avisos 179.000 -> 115.000/frame; ronda 2,86 -> 2,41 ms; frame igual (50 ms); imágenes correctas | **Disponible, no activado** |

- Pendiente: VRAM máxima 8.055-8.162 de 8.176 MB (margen mínimo); GTT hasta 14.802 de 15.962 MB.
- Las copias de textura en RAM no vuelven a la VRAM cuando hay sitio (`back_to_card` de foxhound sin portar).
- Texturas en espera: unas 26.000 en todas las pruebas; esperan a que el juego mapee su memoria.

### `run.conf` vigente (ignorado por git)

`NATIVE=1`, `VICTORY_RENDER_SCALE=0.67`, `VICTORY_BVH_BUILDER=0`, `VICTORY_BVH_IN_PLACE=0`,
`VICTORY_TEXTURE_MAX=1024`, `VICTORY_TITLE_VRAM_MB=1024`, `VICTORY_AMBIENT=1.0`,
`VICTORY_AMBIENT_FLOOR=0.1` (sin `VRAM_BUDGET_MB` ni `RT_MISS`),
`SDL_GAMECONTROLLER_IGNORE_DEVICES` y `SDL_JOYSTICK_IGNORE_DEVICES=0x046d/0xc260,0x2341/0x8036`.

## Siguiente

1. `VICTORY_RT_MISS=1`: activado (4-6 ms menos). `VICTORY_BVH_MISS=1` no añade nada.
2. `VICTORY_RENDER_SCALE=0.5`: medido (8 ms menos); decidir si compensa la pérdida de nitidez.
3. `VICTORY_HOIST_LOADS=1`: probado, sin mejora.
4. Puntos 7 (GTT, `sudo`), 11 y 12 (streaming), 9 y 10 (traductor).

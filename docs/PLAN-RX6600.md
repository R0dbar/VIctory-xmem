# Plan: VIctory-xmem en una RX 6600 (8 GB)

Meta: la partida carga y aguanta 5 minutos sin corromperse ni agotar la VRAM.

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
| 1 | Resolución interna al máximo | `NATIVE=1` renderiza a 1080p; render targets ~1,8 GB | `VICTORY_RENDER_SCALE=0.67` | Almost None | High | Consumo medido; ganancia estimada | Aplicado, por probar |
| 2 | Draws descartados sin desglose | El contador suma causas distintas | Registrar la causa de cada descarte | Almost None | High | `draw.rs` | Aplicado, por probar |
| 3 | Memoria del título en 8 GB | Mínimo fijo de 1 GB de VRAM para el título | `VICTORY_TITLE_VRAM_MB` (probar 384) | Low | High | `um.rs` | Aplicado, por probar |
| 4 | Presupuesto de VRAM no respetado | El hueco en bloques cuenta como sitio libre | `VICTORY_ROOM_REAL` de foxhound | Low | High | Código; HUD 8,00 de 6,25 GB | Aplicado, por probar |
| 5 | Merge sin commit ni tests | Cambios sin fijar | `cargo test` y commit en una rama | Low | High | Verificado | Hecho (ver Resultados) |
| 6 | Merge en `0x218` | La ruta del fork RDNA2 y su lista de 623 shaders quedan sin uso | Elegir una sola ruta y probarla | Low | Low | `device.rs`; un test falla por ello | Pendiente |
| 7 | GTT casi llena | Puede no haber sitio para desalojar VRAM | Ampliar `ttm.pages_limit` y comparar | Low | Low | Hipótesis | Pendiente |
| 8 | Pases prescindibles | Defrag de decals y calor | `LEAVE_OUT=1` | Almost None | Low | +1,5 FPS (fork RDNA2, otra tarjeta) | Pendiente |
| 9 | Pipelines gráficos nativos (`0x1c8`) | Más de 16.000 peticiones fallan | `VICTORY_NATIVE_GRAPHICS=1` | Almost None probar / Max arreglar | Max potencial | Fallos medidos | Pendiente |
| 10 | Pipelines de cómputo nativos (`0x218`) | 2.048 fuera; con ellos imagen gris | Activar por mitades hasta hallar el fallo | High | High | Medido | Pendiente |
| 11 | Sin alternativa con VRAM llena | Texturas esperan o se resuben | Portar `TEXTURES_IN_PC` y `TEXTURES_BACK` | High | High | Síntoma medido | Pendiente |
| 12 | Streaming atascado | 50.936 en espera; 612.770 sin mapear | Revisar tras 3, 4 y 11 | High | High | Causa sin investigar | Pendiente |
| 13 | Coste GPU de shaders traducidos | 31-35 ms de espera | Perfilar; `HOIST_LOADS`, `BIND_FILTER` | Max | High | Reparto sin medir | Pendiente |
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

# Plan: 10 mejoras de rendimiento a partir del modelo de la consola (2026-12-01)

Equipo: RX 6600 8 GB (PCIe 4.0 x8), i5-12400F (6C/12T), 31 GB, CachyOS 7.3, Proton, ntsync activo.
Referencia: ~48,7 ms/frame, GPU 95-97 % ocupada, preparación en CPU ~4 ms, escena inicial sin mando.

Alcance de la lectura: la documentación son ~5.900 ficheros. Se leyeron los de memoria, GPU,
presentación, pipelines, hilos y almacenamiento relevantes para el rendimiento, no todos. Este
documento resume con palabras propias; no se copia texto del GDK al repositorio.

## Lo que importa de la consola

| Consola | Aquí | Consecuencia |
|---|---|---|
| Series S: GPU de 20 CU, ~8 GB rápidos a 224 GB/s | RX 6600: 28 CU, 8 GB a 224 GB/s, se lanza como Series X | El perfil Series X pide más memoria y resolución de la que hay |
| Memoria unificada; el juego dice si un bloque es write-combined (la CPU no lo lee) o cacheado | Lo write-combined que no cabe en VRAM queda en RAM cacheada | La GPU lo lee consultando la caché de la CPU por PCIe |
| Dos anchos de banda: memoria "óptima para GPU" y estándar | No se distingue | Colocar por tipo, no solo por tamaño |
| Colas de cómputo asíncrono en paralelo a la gráfica | Una sola cola `DIRECT` en el host | El cómputo del juego se serializa |
| Shaders y pipelines ya compilados | Traducción y compilación en el PC | Tirones y primera carga lenta |
| 7 núcleos reservados al juego | 6C/12T compartidos con el traductor y el escritorio | Afecta sobre todo a los tirones |
| Almacenamiento con descompresión por hardware | 8 hilos en CPU | Streaming, no FPS |

## Plan priorizado

Cada punto se mide con 302 s sin intervención, ms/frame. Ruido conocido: ±1,5 ms; dos corridas mínimo.

| # | Mejora | Qué se hace | Esperado | Riesgo | Estado |
|---|---|---|---|---|---|
| 1 | Perfil de consola Series S | `CONSOLE=series-s` | Alto (GPU y memoria) | Fidelidad: decide el usuario | **Descartado:** más lento |
| 2 | Memoria write-combined en RAM sin caché | `VICTORY_TITLE_WC_RAM=1` en `um.rs` | Medio (GPU) | Lecturas nuestras en CPU mucho más lentas | **Activado** en `run.conf` |
| 3 | SAM de RADV | Quitar `RADV_PERFTEST=nosam` | Bajo-medio | Más presión de VRAM | **Descartado:** inestable |
| 4 | Relojes de la GPU | Medir relojes; perfil de energía 3D/alto | Bajo-medio | Cambiarlo exige `sudo` | Sin margen; no se cambió |
| 5 | Cómputo asíncrono | Contar el trabajo de la cola de cómputo; si pesa, cola `COMPUTE` en el host | Alto si pesa | Sincronización y estados entre colas | Etapa 1 escrita; **sin probar en el juego** |
| 6 | Reparto de hilos | Prioridades y núcleos frente a los hilos del juego | Tirones | `sched_ext` exige root | Probado en parte: sin mejora |
| 7 | Shaders calientes | Identificar y optimizar los dispatches que dominan la GPU | Alto, coste muy alto | Imagen | Probado `RT_MISS`; desactivado |
| 8 | Ritmo de presentación | Revisar el intervalo que pide el juego frente al nuestro | Tirones | Bajo | Probado: sin mejora |
| 9 | Streaming | Hilos y prioridad de DirectStorage, lectura anticipada | Tirones | Bajo | Probado la caché: sin mejora |
| 10 | Pipelines por adelantado | `run.sh warm` completo antes de jugar | Tirones y primera carga | Tiempo | Medido antes; sin cambios |

## Resultados

302 s por corrida, escena inicial sin mando, VIctory-xmem rama `xen-ports` con cambios sin commit.

| # | Prueba | ms/frame (cada corrida) | Referencia | Decisión |
|---|---|---|---|---|
| 1 | `CONSOLE=series-s` | 59,4 / 59,3 | 49,0 / 48,7 | Descartado. El juego pide además `amd_fidelityfx_upscaler_xbox.dll`, que el host rechaza (causa de la lentitud sin demostrar) |
| 2 | `VICTORY_TITLE_WC_RAM=1` | 45,8 / 45,6 / 45,7 / 45,8 | 49,0 / 48,7 / 48,3 / 48,6 | **Activado.** Intervalos con un frame de más de 100 ms: 20 y 21 frente a 63 y 66. Preparación en CPU +0,8 ms. Capturas sin diferencias visibles |
| 3 | Sin `nosam` | 48,1 / 90,6 | 49,0 / 48,7 | Descartado: una corrida sobresaturó la VRAM (8.167 de 8.176 MB) y bajó el reloj de memoria |
| 4 | Relojes de la GPU | reloj medio ~2.600 de 2.750 MHz, memoria ~860 de 875 MHz | | Sin margen apreciable. Forzar el perfil exige `sudo` |
| 5 | Cola de cómputo | 45 % de los dispatches (9,5 de 21 millones) van a listas de cómputo | | Sin implementar: el host usa una sola cola y cercos, estados y reciclado lo dan por hecho. Es un diseño aparte |
| 6 | Solo un hilo por núcleo (`WINE_CPU_TOPOLOGY=6:0,2,4,6,8,10`) | 45,9 / 45,5 | 45,7 (con 2) | Sin mejora: menos espera a la GPU y más preparación en CPU. `sched_ext` sin probar (root) |
| 7 | `VICTORY_RT_MISS=1` | 44,5 / 44,7 | 45,7 (con 2) | -1,1 ms, capturas iguales. Sigue desactivado por la decisión previa de fidelidad |
| 8 | `VICTORY_FRAME_INTERVAL_MS=0` | 45,8 / 45,6 | 45,7 (con 2) | Sin mejora |
| 9 | `VICTORY_DSTORAGE_CACHE_MB=1024` | 46,8 / 46,8 | 45,7 (con 2) | Sin mejora en esta escena (14-19 repeticiones/s). Falta probarlo moviendo la cámara |
| 10 | Pipelines por adelantado | primera carga tras cambiar el traductor: 525 s; con caché: 42-63 s | | No afecta a ms/frame; sin cambios |

Sin probar en ningún punto: partida en movimiento.

## Punto 5: cola de cómputo (en curso)

Barrido por temas de los 5.879 ficheros y revisión de la muestra de postproceso en cadena: en la
consola el solape entre cola gráfica y de cómputo es una práctica recomendada, y el juego dispone de
varias colas de cómputo con prioridad. Aquí:

1. Una segunda cola `COMPUTE` en el host, con sus asignadores y listas (hoy todo es `DIRECT`).
2. Las listas de cómputo del título se traducen a listas `COMPUTE`: comprobar que no usan nada solo
   gráfico (copias de profundidad, estados de render target, barreras que la cola no admite).
3. El orden entre colas lo marcan esperas del título sobre memoria, que hoy resuelve la línea de
   envío en CPU: deben pasar a cercos de GPU entre las dos colas.
4. Reciclado de memoria, descriptores y copias: esperar a los cercos de las dos colas.
5. Apagado por defecto; medir ms/frame y comparar capturas antes de activarlo.

Riesgo: imagen corrupta o cuelgue de la GPU que también dibuja el escritorio. Ganancia sin estimar:
depende de cuánto cómputo pueda solaparse de verdad, que no está medido.

### Medido (versión de diagnóstico, escena inicial)

- `VICTORY_CARD_SPANS=1`: los envíos de las colas de cómputo ocupan 6,2-7,7 ms de 42-46 ms de GPU
  por frame (últimas líneas de la corrida). Es el techo de lo que puede ganar el solape.
- `VICTORY_QUEUE_TRACE=5000`: el juego ordena las colas solo con esperas sobre memoria, y entre el
  lanzamiento de un cómputo y la espera de su resultado deja trabajo gráfico. Hay solape posible.

### Etapa 1: cola de cómputo en serie (`VICTORY_ASYNC_COMPUTE=1`, apagada)

Las listas de cómputo del juego se graban como listas `COMPUTE` y van a una segunda cola. Las dos
colas se turnan con dos cercos, así que **no hay solape ni ganancia**: sirve para ver si esas listas
se ejecutan bien allí. Test de GPU propio: pasa. Resto: 309 pasan y los mismos 12 fallos conocidos.

### Etapa 2: solape (sin escribir)

- La cola gráfica espera al cómputo solo donde el juego espera un valor que ese cómputo escribe.
- También donde un envío gráfico cambia el estado de una textura que el cómputo en vuelo usa, o
  donde la copia previa a la memoria de la tarjeta escribe lo que ese cómputo lee.
- El cerco de cada envío debe seguir avanzando en orden: lo señala una tercera cola que espera a
  las dos.

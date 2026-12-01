# Plan: cuelgue del escritorio, tirones y fallos de imagen (2026-12-01)

Sesión analizada: `local/run/play-20261201-210451.log` (hora local; el log va en UTC, una hora menos).
Binario: la rama `foxhound-ports` (hueco más justo de textura), sin cola de cómputo, sin `run.conf`
con tope de VRAM.

## 1. Por qué se cayó Hyprland

Es el mismo fallo del 30-11 (`Failed to pin framebuffer: -ENOMEM`, anotado en `run.conf`).

| Dato del log | Valor |
|---|---|
| VRAM en el corte de la cinemática | **8.386 de 8.176 MB** (el escritorio solo usa unos 394) |
| Bloques de textura creados en esos 10 s | +320 MB (2.496 a 2.816) |
| Memoria compartida (GTT) | **14.940 de 14.983 MB** |
| Kernel | `Not enough memory for command submission!` y después los `pin failed` |

Con la VRAM llena y la memoria compartida llena, el kernel no tiene dónde mover nada y no puede
fijar el framebuffer del escritorio. Hyprland aborta por la señal 6.

La causa en el programa: el tope `VICTORY_VRAM_BUDGET_MB` estaba apagado (se quitó por fidelidad,
porque bajaba las texturas a 256 px), y el aviso de "hay sitio" se consulta cada décima de segundo:
en el corte de una cinemática se hicieron miles de texturas dentro de esa décima.

### Arreglado

- `bd3cfc0`: no se crea un bloque de textura nuevo si `uso + 64 MB` pasa del presupuesto
  (`pool::block_fits`, con test).
- `run.conf` vuelve a llevar `VICTORY_VRAM_BUDGET_MB`. Ya no baja las texturas a 256 px: con
  `VICTORY_TEXTURE_MAX=1024` fijo, `over_cap` no mira el presupuesto.

### Medido (escena inicial, 2 corridas por valor)

| Tope | ms/frame | VRAM pico del sistema | Margen hasta 8.176 |
|---|---|---|---|
| sin tope (antes) | 45,6 / 45,7 | 7.953 | unos 220 MB |
| 7.400 | 47,7 / 47,1 | 8.070-8.090 | **unos 100 MB: poco** |
| **7.000 (elegido)** | 47,3 (1 corrida) | 7.973 | unos 200 MB |

Los bloques ya no se pasan del tope, pero los render targets y otras copias sí lo rebasan (unos
280 MB). Por eso 7.400 deja poco margen. El coste del tope es el mismo con 7.400 y con 7.000
(unos +1,7 ms frente a sin tope), así que `run.conf` queda en 7.000. El margen de 200 MB sigue
siendo justo: si vuelve a caerse, bajar a 6.800.

## 2. Por qué hay tirones y popping

En la sesión, en el mundo abierto:

| Hora (log) | VRAM del proceso | Frame medio |
|---|---|---|
| 20:05-20:11 | 7.250-7.800 MB | 34-55 ms |
| 20:14-20:17 | **8.114-8.227 MB (sobre el presupuesto)** | **94-124 ms, picos de 200 ms** |
| 20:18 | 8.386 MB | cuelgue |

El presupuesto de VRAM se pasó, y el sistema empezó a mover memoria de la tarjeta a la RAM. El
juego tuvo 20.000 texturas en la memoria del PC. Esa fase explica los tirones y que las texturas
aparezcan tarde. El tope de la sección 1 es también el arreglo de esto; falta comprobarlo en el
mundo abierto.

## 3. Liberar la GPU con la RAM

Hay dos límites distintos, y la RAM libre no sirve para el segundo:

1. **VRAM (8 GB):** lo ocupan el juego (854 MB), las texturas (2,5 a 5,3 GB), los render targets
   y otros (1,4 a 1,8 GB) y los bloques con huecos (300 a 480 MB).
2. **Memoria compartida (GTT): 15.962 MB**, la mitad de tu RAM. Ahí viven los 11,1 GB de memoria
   del juego y las texturas que no caben en la VRAM. Estaba al 100 % en el cuelgue, así que tu RAM
   libre no ayudaba.

Cambiar el segundo límite necesita root, así que es decisión tuya (la RAM sobra: tienes 31 GB):

```
echo 'options ttm pages_limit=6291456' | sudo tee /etc/modprobe.d/ttm.conf   # 24 GB
echo 'options amdgpu gttsize=24576'    | sudo tee /etc/modprobe.d/amdgpu-gtt.conf
sudo mkinitcpio -P && reboot
```

Mover más cosas a la RAM no sale gratis: la tarjeta las lee por PCIe, que es más lento. Lo medido
(bloque de 2,2 GB del juego en VRAM o en RAM) y `TITLE_VRAM_MB` 384 frente a 1.024 lo confirman. La
carga de la GPU solo baja con menos trabajo: escala de render, pipelines omitidos y el solape del
punto 5 del plan del GDK.

## 4. Fallos de imagen: pistas, sin causa demostrada

No puedo reproducirlos (solo llego a la escena inicial). Estas son las pistas del log y cómo
comprobarlas. Los avisos de abajo salen también en logs del 30-11, antes de mis cambios.

| Síntoma | Pista | Prueba |
|---|---|---|
| Caras que se deforman al hablar, bultos | `title memory outside unified memory: the card is shown zeros there (0x0, 4 MB)` y 16 avisos `a buffer view read by number could not be made yet` | Los datos de forma de la cara se leen como ceros si su vista de búfer no se hace. Mirar qué rangos y qué shader lee esas vistas |
| Cuadrados de colores en caras y texturas | `a placed texture lies where a texture the host writes does` y `HERO LEAD: a placed texture view lies in the memory of a texture the host copied into` | Dos texturas comparten memoria del juego y una se rellena con los bytes de la otra |
| Luces que parpadean | Con el ray tracing apagado, el sustituto de la luz indirecta se promedia "por reloj" (`VICTORY_AMBIENT_SETTLE`, 250 ms) | Comparar `VICTORY_AMBIENT_SETTLE` y `VICTORY_AMBIENT_FLOOR` |
| Escenas claras casi quemadas | `VICTORY_AMBIENT=1.0` suma luz fija en cada escena | Probar 0,8 |

### Cómo comprobarlo tú, con el launcher

Mismo punto de guardado y mismos 3 minutos para cada prueba. En el launcher, la fila `EXE` elige
el binario y las demás filas los interruptores:

| Prueba | Para qué |
|---|---|
| `victory-base.exe` | El juego sin ninguno de mis cambios de hoy: si las caras y los cuadrados siguen, no son míos |
| `victory-ports.exe`, `victory-r2.exe`, `victory-gdk.exe` | Dónde aparece, si aparece |
| actual con `VICTORY_TITLE_WC_RAM=0` | Quita la memoria sin caché |
| actual con `VICTORY_AMBIENT=0.8` | Quita el exceso de luz |

## 5. Plan priorizado

| # | Qué | Estado |
|---|---|---|
| 1 | Tope de VRAM y bloques que respetan el presupuesto | **Hecho** (falta afinar el valor) |
| 2 | Subir el límite de la memoria compartida | Necesita root: comandos arriba |
| 3 | Bajar de la VRAM lo que no se usa: pasar a la RAM las texturas frías, no solo las nuevas | Sin hacer. Hoy solo hay camino de vuelta a la tarjeta |
| 4 | Render targets: 1,4 a 1,8 GB, y solo 38 MB se solapan | Sin hacer. Es el mayor bloque que queda |
| 5 | Caras, cuadrados, luces: probar con los ejecutables y los interruptores de la sección 4 | Esperando tu prueba |
| 6 | Cola de cómputo con solape (punto 5 del plan del GDK, etapa 2) | Sin escribir; techo medido de unos 7 ms |

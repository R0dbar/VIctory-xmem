# RX 6950 XT (RDNA 2, 16 GB, BAR redimensionable, PCIe 4.0 x16) + Ryzen 5 7600X (6C/12T), 30 GB.
# El escritorio (Hyprland, 1440p + 1080p) también va en esta tarjeta. Se carga desde run.conf.
#
# Medido aquí (local/run/play-20261201-232842.log, release, 1080p a escala 1.0, sin ray tracing):
# 30-35 ms/frame con 3.000-4.000 draws y 46-63 ms con más de 8.000. Manda la tarjeta: el envío espera
# unos 17 ms por frame a que bajen sus 256 listas en vuelo. Más píxeles o ray tracing cuestan FPS.
#
# Pruebas del 2026-12-02 (300 s cada una desde la misma partida, Enter automático, vigilante de VRAM,
# GTT y kernel): ninguna con errores, pérdida del dispositivo ni avisos de amdgpu. Prioridad: estabilidad
# y fidelidad antes que FPS.
NATIVE=1
VICTORY_RENDER_SCALE=1
# 1080p para aliviar la GPU: 37,9 ms/frame frente a 46,5 a 1440p (sin RT). La interfaz va en su plano
# de 4K. 2560x1440 se ve bastante más nítido en el monitor de 1440p (costuras, texto, estampados).
VICTORY_OUTPUT=1920x1080
# Tope de 20 FPS (el juego también va a 20; por defecto 10 ms, sin límite en la práctica). 300 s a 1080p
# con RT, por segundo: sin tope 26,7 FPS de media con desviación 6,2, 60 % de segundos sin frames de
# más de 70 ms; con tope 19,7 con desviación 1,4 y 88 %. Las caídas que quedan son de CPU, en la
# entrada al mundo y en los cortes de cinemática. La GPU va al 85 %: deja margen a las escenas pesadas.
VICTORY_FRAME_INTERVAL_MS=50
# Ray tracing apagado, por la regularidad de los 20 FPS: al cambiar de escena el RT construye las
# estructuras de toda la geometría nueva. En el corte de cinemática, con RT, frames de 292-574 ms y
# caídas a 6-9 FPS; sin RT, 157 ms como peor y nunca por debajo de 12,8. En toda la partida, variación
# entre segundos 0,9 frente a 1,6-1,9. La imagen cambia poco (capturas comparadas: el RT asienta algo
# más las sombras). =1 en las dos líneas para volver a la luz trazada (con la banda 0,7-1,5 contra el
# parpadeo).
VICTORY_BVH_BUILDER=0
VICTORY_BVH_IN_PLACE=0
# 0.8 (el valor del código): 1.0 ponía un velo gris en interiores; en exteriores no cambia nada.
VICTORY_AMBIENT=0.8
VICTORY_AMBIENT_FLOOR=0.1
# Fijo en 1024: sin bajar a 512/256 cerca del presupuesto. Más de 1024 llena también una tarjeta de
# 16 GB y deja miles de texturas esperando (resource.rs, over_cap).
VICTORY_TEXTURE_MAX=1024
# Memoria write-combined del juego en RAM sin caché (docs/PLAN-GDK.md, punto 2: -3 ms/frame).
VICTORY_TITLE_WC_RAM=1
# 16.368 MB en la tarjeta; el escritorio usa unos 1.300 y los render targets pasan unos 280 del
# presupuesto. Con 14.000 quedan unos 800 MB para que Hyprland fije su framebuffer (con 15.000 no
# quedaba nada: el cuelgue -ENOMEM de docs/PLAN-ESTABILIDAD.md). Bajar si se usan más programas en la GPU.
VICTORY_VRAM_BUDGET_MB=14000
# Sin el nosam que run.sh pone a RADV (se quitó en la RX 6600 porque llenaba sus 8 GB): la memoria
# interna de RADV pasa a la VRAM. Pico de GTT 14.489 y 14.867 MB en dos partidas, frente a 15.040-15.293
# en siete con nosam; misma VRAM (13.572-13.761 MB) y mismo ritmo de frames.
RADV_PERFTEST=
# Límite que queda: la memoria compartida (GTT) llega a 15.077-15.293 de 15.594 MB en los cortes de
# cinemática (ráfagas de 8,6 GB de texturas en 25 s). Arreglo con root: ttm.pages_limit=5242880 (20 GiB)
# junto al ttm.page_pool_size=5242880 de GRUB_CMDLINE_LINUX_DEFAULT, grub-mkconfig y reiniciar.
# Sin VICTORY_TITLE_VRAM_MB: es un mínimo, y esta tarjeta ya da al juego 4.080 MB (16 GB menos los 12
# que guarda para el host, um.rs).
#
# Fallos de imagen (docs/PLAN-ESTABILIDAD.md, sección 4). Quitar la línea si algo empeora.
# Cuadrados de colores y estampados, números, maquillaje o tatuajes que faltan: la copia del juego a
# una textura llega también a las vistas colocadas sobre ella (3741148). El log tenía las dos pistas
# ("a placed texture lies where..." y "HERO LEAD") y 277 horneados de decoración con fuentes desfasadas.
# Probado: igual que =0 en la escena de prueba (imagen, memoria y ms/frame); se queda por lo documentado.
VICTORY_PLACED_COPIED=1
# Texturas que llegan tarde: los bloques que se vacían sueltan también las texturas en uso (17df586;
# en una RX 9070 XT a 1440p, bloques devueltos 1 -> 17). El log: solo 6-10 devueltos y 8 reutilizados
# por falta de sitio. Probado: igual que =0 en la escena de prueba.
VICTORY_POOL_MOVE=1

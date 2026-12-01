# RX 6950 XT (RDNA 2, 16 GB, BAR redimensionable, PCIe 4.0 x16) + Ryzen 5 7600X (6C/12T), 30 GB.
# El escritorio (Hyprland, 1440p + 1080p) también va en esta tarjeta. Se carga desde run.conf.
#
# Medido aquí (local/run/play-20261201-232842.log, release, 1080p a escala 1.0, sin ray tracing):
# 30-35 ms/frame con 3.000-4.000 draws y 46-63 ms con más de 8.000. Manda la tarjeta: el envío espera
# unos 17 ms por frame a que bajen sus 256 listas en vuelo. Más píxeles o ray tracing cuestan FPS.
NATIVE=1
VICTORY_RENDER_SCALE=1
# Ray tracing apagado: la luz trazada del juego parpadea y se va a negro en interiores (ambient.rs);
# el sustituto de la luz indirecta va en su lugar.
VICTORY_BVH_BUILDER=0
VICTORY_BVH_IN_PLACE=0
VICTORY_AMBIENT=1.0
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
# Sin VICTORY_TITLE_VRAM_MB: es un mínimo, y esta tarjeta ya da al juego 4.080 MB (16 GB menos los 12
# que guarda para el host, um.rs).
#
# Fallos de imagen (docs/PLAN-ESTABILIDAD.md, sección 4). Quitar la línea si algo empeora.
# Cuadrados de colores y estampados, números, maquillaje o tatuajes que faltan: la copia del juego a
# una textura llega también a las vistas colocadas sobre ella (3741148). El log tenía las dos pistas
# ("a placed texture lies where..." y "HERO LEAD") y 277 horneados de decoración con fuentes desfasadas.
VICTORY_PLACED_COPIED=1
# Texturas que llegan tarde: los bloques que se vacían sueltan también las texturas en uso (17df586;
# en una RX 9070 XT a 1440p, bloques devueltos 1 -> 17). El log: solo 6-10 devueltos y 8 reutilizados
# por falta de sitio.
VICTORY_POOL_MOVE=1

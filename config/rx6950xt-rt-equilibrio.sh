# Con ray tracing, equilibrio: 1080p, luz trazada, tope de 20 FPS.
# Medido (t12, t13 y t16, 300-540 s): 19,7 FPS de media, desviación entre segundos 1,5-1,9, el 93-95 %
# de los segundos a 19 FPS o más; jugando tras la cinemática, 20,0 FPS el 99 % del tiempo. En los cortes
# de cinemática, caídas a 6-9 FPS y frames de 292-574 ms (construcción del RT para la geometría nueva).
source "$root/config/rx6950xt.sh"
VICTORY_OUTPUT=1920x1080
VICTORY_BVH_BUILDER=1
VICTORY_BVH_IN_PLACE=1
VICTORY_FRAME_INTERVAL_MS=50

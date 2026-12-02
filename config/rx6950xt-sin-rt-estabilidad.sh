# Sin ray tracing, máxima estabilidad: 1080p, luz estimada, tope de 20 FPS. El más regular medido.
# Medido (t17, t19, t20 y t21, 300-540 s): 19,8-19,9 FPS de media, desviación entre segundos 0,7-1,0,
# el 95-97 % de los segundos a 19 FPS o más; jugando tras la cinemática, el 100 %. En los cortes de
# cinemática, mínimo de unos 13 FPS y 157-222 ms como peor frame. VRAM 13.708 MB, GTT 14.551 MB.
source "$root/config/rx6950xt.sh"
VICTORY_OUTPUT=1920x1080
VICTORY_BVH_BUILDER=0
VICTORY_BVH_IN_PLACE=0
VICTORY_FRAME_INTERVAL_MS=50

# Sin ray tracing, equilibrio: 1440p nativo, luz estimada, tope de 18 FPS.
# La nitidez de 1440p sin el coste del RT. Con tope de 20 no se sostiene: la GPU va justa (espera 10 ms)
# y solo el 85 % de los segundos llega a 19 FPS. Con tope de 18 (300 s): 17,8 FPS de media, desviación
# entre segundos 1,0, el 95 % de los segundos a 17 FPS o más y el 100 % jugando tras la cinemática; la
# GPU espera 1,2 ms. Corte de cinemática: mínimo de 11,4 FPS. VRAM 13.990 MB, GTT 14.743 MB.
source "$root/config/rx6950xt.sh"
VICTORY_OUTPUT=2560x1440
VICTORY_BVH_BUILDER=0
VICTORY_BVH_IN_PLACE=0
VICTORY_FRAME_INTERVAL_MS=55.556

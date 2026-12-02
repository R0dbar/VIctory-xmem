# Con ray tracing, máxima fidelidad: 1440p nativo, luz trazada, sin tope de FPS.
# Medido con esta base (300 s): 20,8 FPS de media pero irregulares; desviación entre segundos 4,4, el 5 %
# más lento a 12,9 FPS, el 63 % de los segundos a 19 FPS o más. En el corte de cinemática, caídas a
# 8,6 FPS y frames de 275 ms (construcción del RT para la geometría nueva). Estable: sin errores, VRAM
# 14.061 de 16.368 MB, GTT 14.925 de 15.594 MB. Antes, en 540 s (t8): 19,2 FPS, sin errores.
# Lo más nítido en el monitor de 1440p (costuras, texto, estampados); los rótulos salen algo mayores.
source "$root/config/rx6950xt.sh"
VICTORY_OUTPUT=2560x1440
VICTORY_BVH_BUILDER=1
VICTORY_BVH_IN_PLACE=1

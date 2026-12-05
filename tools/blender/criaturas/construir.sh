#!/usr/bin/env bash
# Refaz as CRIATURAS (Bizentty, Rukist, Barat, Brutoy, Taran) e leva pro jogo.
#
#     tools/blender/criaturas/construir.sh                # todas
#     tools/blender/criaturas/construir.sh rukist barat   # so' essas
#     tools/blender/criaturas/construir.sh pontos taran   # so' as fotos do esqueleto
#
# 1. montar.py    scan -> malha decimada + esqueleto (criaturas.py) + pesos
#                 (proxy de voxel do rig_lib) + mascara de flex (cor do vertice)
#                 -> Red-Valve-Blender/criaturas/<nome>/<nome>.blend
#                 -> red-valve/assets/3d_model/enemies/<nome>/<nome>_rig.glb
#                 e as fotos da pose de teste (pose_F/L/P.png) do lado do .blend
# 2. Godot --import (o reimport pelo editor nao reescreve o .scn)
#
# Os sons sao outro passo: python3 tools/audio/gerar_sons_criaturas.py
# As fotos das poses do jogo: red-valve/tools/criaturas/foto_criatura.tscn
set -e
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
GODOT="${GODOT:-/home/dev/Applications/Godot_v4.6.1-stable_linux.x86_64}"
AQUI="$RAIZ/tools/blender/criaturas"
FILTRO="^  |==|Error|Traceback|line [0-9]|!!"
cd "$RAIZ"
MODO=""
if [ "${1:-}" = "pontos" ]; then MODO="pontos"; shift; fi
NOMES=("$@")
if [ ${#NOMES[@]} -eq 0 ]; then NOMES=(bizentty rukist barat brutoy taran); fi
for n in "${NOMES[@]}"; do
	echo "== $n"
	blender -b --factory-startup -P "$AQUI/montar.py" -- "$n" $MODO 2>&1 | grep -E "$FILTRO" || true
done
if [ "$MODO" = "" ]; then
	echo "== importando"
	"$GODOT" --headless --path "$RAIZ/red-valve" --import 2>&1 \
		| grep -viE "leaked|ObjectDB|RID alloc|only available" | tail -3
fi
echo "== pronto"

#!/usr/bin/env bash
# Refaz o Leo Weaky (o chefe da arena 2) e leva pro jogo.
#
#     tools/blender/leo_weak/construir.sh           # rig + clipes + import
#     tools/blender/leo_weak/construir.sh animar    # so' os clipes
#
# 1. montar_leo.py  scan -> malha decimada + esqueleto + pesos
#                   (pontos medidos na malha + AJUSTES dos bracos: o scan
#                   nao e' simetrico; e os consertos da mao encostada no
#                   joelho e do cotovelo encostado na nadega)
#                   (Red-Valve-Blender/leo_weak/leo_weak.blend)
# 2. animar_leo.py  clipes + export + a PASSADA (scripts/enemies/leo_weak/leo_weak_dados.gd)
#                   (assets/3d_model/enemies/leo_weak/leo_weak_rig.glb)
# 3. Godot --import (o reimport pelo editor nao reescreve o .scn)
set -e
RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
BLEND="$(dirname "$RAIZ")/Red-Valve-Blender/leo_weak/leo_weak.blend"
GODOT="${GODOT:-/home/dev/Applications/Godot_v4.6.1-stable_linux.x86_64}"
AQUI="$RAIZ/tools/blender/leo_weak"
FILTRO="^  |PASSADA|CLIPE|==|Error|Traceback|line [0-9]|!!"
cd "$RAIZ"
if [ "${1:-}" != "animar" ]; then
	echo "== montar"
	blender -b --factory-startup -P "$AQUI/montar_leo.py" 2>&1 | grep -E "$FILTRO" || true
fi
echo "== animar"
blender -b "$BLEND" -P "$AQUI/animar_leo.py" 2>&1 | grep -E "$FILTRO" || true
echo "== importando"
"$GODOT" --headless --path "$RAIZ/red-valve" --import 2>&1 \
	| grep -viE "leaked|ObjectDB|RID alloc|only available" | tail -3
echo "== pronto"

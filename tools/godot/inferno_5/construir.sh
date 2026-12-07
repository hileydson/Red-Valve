#!/usr/bin/env bash
# Gera a CAPELA DOS OSSOS e o INFERNO 5 — e IMPORTA. Rode sempre este.
#
#     tools/godot/inferno_5/construir.sh
#
# Os geradores cospem .gltf/.png, e o Godot so' enxerga depois de importar
# (o reimport pelo editor nao reescreve o .scn: ver tools/godot/escola).
set -e

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
GODOT="${GODOT:-/home/dev/Applications/Godot_v4.6.1-stable_linux.x86_64}"
AQUI="$RAIZ/tools/godot/inferno_5"

if [ ! -x "$GODOT" ]; then
	echo "Godot 4.6 nao encontrado em $GODOT — defina GODOT=<caminho>" >&2
	exit 1
fi

echo "== conferindo a planta =="
python3 -B "$AQUI/planta_inferno_5.py"

echo "== inferno 5 =="
python3 -B "$AQUI/gerar_cena_inferno_5.py"

echo "== capela =="
python3 -B "$RAIZ/tools/godot/capela/gerar_cena_capela.py"

echo "== importando =="
"$GODOT" --headless --path "$RAIZ/red-valve" --import 2>&1 \
	| grep -viE "leaked at exit|ObjectDB instances|only available when using|RID allocation" \
	| tail -5

echo "== pronto =="

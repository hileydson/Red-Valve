#!/usr/bin/env bash
# Gera os TRÊS SANTUÁRIOS DAS AURAS (forja, torre, poço) — e IMPORTA.
#
#     tools/godot/santuarios/construir.sh            (os três)
#     tools/godot/santuarios/construir.sh forja      (só um: forja, torre ou poco)
#
# O gerador cospe .gltf/.json/.tscn, e o Godot só enxerga o modelo depois de
# importar (o reimport pelo editor não reescreve o .scn: ver tools/godot/escola).
set -e

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
GODOT="${GODOT:-/home/dev/Applications/Godot_v4.6.1-stable_linux.x86_64}"
AQUI="$RAIZ/tools/godot/santuarios"

if [ ! -x "$GODOT" ]; then
	echo "Godot 4.6 nao encontrado em $GODOT — defina GODOT=<caminho>" >&2
	exit 1
fi

echo "== santuarios =="
python3 -B "$AQUI/gerar_santuarios.py" "$@"

echo "== importando =="
"$GODOT" --headless --path "$RAIZ/red-valve" --import 2>&1 \
	| grep -viE "leaked at exit|ObjectDB instances|only available when using|RID allocation" \
	| tail -5

echo "== pronto =="

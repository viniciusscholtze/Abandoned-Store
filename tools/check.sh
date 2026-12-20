#!/usr/bin/env bash
# Monta o jogo e roda todas as verificações que não dependem do Studio.
# Uso (Git Bash, na raiz do projeto): bash tools/check.sh
set -euo pipefail
cd "$(dirname "$0")/.."

rojo=.tools/rojo/rojo.exe
lune=.tools/lune/lune.exe
luau_lsp=.tools/luau-lsp/luau-lsp.exe

mkdir -p build
printf '%s' "$(date '+%d/%m %H:%M')" > build/version.txt
"$rojo" sourcemap default.project.json --include-non-scripts -o sourcemap.json
"$rojo" build default.project.json -o build/AbandonedStore.rbxl

echo "== Tipos e lint"
"$luau_lsp" analyze --platform=roblox --sourcemap=sourcemap.json \
	--definitions=.tools/types/globalTypes.d.luau src tools/remote

echo "== Unidade"
"$lune" run tests/unit

echo "== Arquivo do jogo"
"$lune" run tests/place

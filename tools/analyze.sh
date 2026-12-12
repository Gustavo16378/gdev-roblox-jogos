#!/usr/bin/env bash
# luau-analyze em toda a base e nos jogos. Sem as definições do Roblox aqui, os globais e tipos
# do Roblox (game, Instance, Frame...) aparecem como desconhecidos: esses são filtrados. Sobra o que
# importa: erro de sintaxe, variável que não existe, função chamada com argumento errado etc.
# Uso: tools/analyze.sh [arquivos ou pastas]   (padrão: base e jogos)
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ANALYZE="${LUAU_ANALYZE:-$(command -v luau-analyze || echo /home/claude/bin/luau-analyze)}"
cd "$ROOT"
targets=("$@")
[ ${#targets[@]} -eq 0 ] && targets=(base jogos)
files=$(find "${targets[@]}" -name "*.luau" -not -path "*/out/*")
ROBLOX='game|workspace|script|plugin|shared|Instance|Enum|UDim|UDim2|Vector2|Vector3|Vector2int16|Vector3int16|Color3|CFrame|TweenInfo|ColorSequence|ColorSequenceKeypoint|NumberSequence|NumberSequenceKeypoint|NumberRange|Random|task|warn|tick|time|elapsedTime|delay|spawn|wait|Rect|BrickColor|PhysicalProperties|RaycastParams|OverlapParams|DateTime|Font|Region3|Ray|Axes|Faces|settings|UserSettings|typeof|PathWaypoint|SharedTable|buffer|debug'
out=$("$ANALYZE" $files 2>&1 | grep -v "Unknown type '" | grep -Ev "Unknown global '($ROBLOX)'")
if [ -n "$out" ]; then
	echo "$out"
	echo "== luau-analyze achou problemas"
	exit 1
fi
echo "== luau-analyze: nada além dos globais do Roblox"

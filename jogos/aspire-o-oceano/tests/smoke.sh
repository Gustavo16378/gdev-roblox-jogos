#!/usr/bin/env bash
# Fumaça do servidor do Aspire o Oceano (o tools/test.sh só roda os testes de lógica pura do jogo).
# Cola o Roblox de mentira do tests/server_smoke.luau da base (até "-- o jogo") com o
# jogos/aspire-o-oceano/tests/server_smoke.luau e roda com o Core e a mecânica Vacuum de verdade.
# Uso: jogos/aspire-o-oceano/tests/smoke.sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
GAME="$ROOT/jogos/aspire-o-oceano"
LUAU="${LUAU:-$(command -v luau || echo /home/claude/bin/luau)}"
OUT="$ROOT/out/tests"
mkdir -p "$OUT"
awk '/^-- o jogo$/{exit} {print}' "$ROOT/tests/server_smoke.luau" > "$OUT/aso_smoke_src.luau"
cat "$GAME/tests/server_smoke.luau" >> "$OUT/aso_smoke_src.luau"
python3 "$ROOT/tools/luau_bundle.py" "$OUT/aso_smoke.luau" "$OUT/aso_smoke_src.luau" \
	"$GAME/src/shared" "$GAME/src/server" "$ROOT/base/shared" "$ROOT/base/server"
"$LUAU" "$OUT/aso_smoke.luau"

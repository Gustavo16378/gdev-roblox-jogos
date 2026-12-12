#!/usr/bin/env bash
# Fumaça do servidor do Cave a Praia (Core da base + Map, Dig, Gear e Kit num Roblox de mentira).
# O tools/test.sh só monta src/shared dos jogos; este junta também src/server e base/server.
# Uso: jogos/cave-a-praia/tests/smoke.sh
set -eu
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
GAME="$ROOT/jogos/cave-a-praia"
LUAU="${LUAU:-$(command -v luau || echo /home/claude/bin/luau)}"
OUT="$ROOT/out/tests/cave-a-praia_server_smoke.luau"
mkdir -p "$(dirname "$OUT")"
python3 "$ROOT/tools/luau_bundle.py" "$OUT" "$GAME/tests/server_smoke.luau" \
	"$GAME/src/shared" "$GAME/src/server" "$ROOT/base/shared" "$ROOT/base/server"
"$LUAU" "$OUT"

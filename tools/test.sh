#!/usr/bin/env bash
# Testes de lógica pura em luau (fora do Roblox).
#  1. tests/*_test.luau          base, com o Config do jogo-modelo (jogos/_modelo)
#  2. tests/server_smoke.luau     o servidor da base rodando com a mecânica do _modelo (Roblox de mentira)
#  3. tests/config_check.luau     confere o Config de CADA jogo (GameApi.validate + sanidade)
#  4. jogos/<slug>/tests/*_test.luau   testes do próprio jogo (com o Config e os módulos dele)
# Uso: tools/test.sh            (todos)   |   tools/test.sh <slug>   (só um jogo)
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LUAU="${LUAU:-$(command -v luau || echo /home/claude/bin/luau)}"
OUT="$ROOT/out/tests"
mkdir -p "$OUT"
fails=0

run() { # nome bundle teste pastas...
	local name="$1" bundle="$2" test="$3"
	shift 3
	python3 "$ROOT/tools/luau_bundle.py" "$bundle" "$test" "$@" || { echo "ERRO ao montar $name"; fails=$((fails + 1)); return; }
	if ! "$LUAU" "$bundle"; then
		echo "FALHOU: $name"
		fails=$((fails + 1))
	fi
}

only="${1:-}"
if [ -z "$only" ]; then
	for t in "$ROOT"/tests/*_test.luau; do
		[ -e "$t" ] || continue
		n="$(basename "$t" .luau)"
		run "$n" "$OUT/$n.luau" "$t" "$ROOT/jogos/_modelo/src/shared" "$ROOT/base/shared"
	done
fi
if [ -z "$only" ] || [ "$only" = "_modelo" ]; then
	# fumaça do servidor: o Core de verdade com a mecânica do _modelo, num Roblox de mentira
	run "server_smoke" "$OUT/server_smoke.luau" "$ROOT/tests/server_smoke.luau" \
		"$ROOT/jogos/_modelo/src/shared" "$ROOT/jogos/_modelo/src/server" "$ROOT/base/shared" "$ROOT/base/server"
fi
for g in "$ROOT"/jogos/*/; do
	slug="$(basename "$g")"
	[ -n "$only" ] && [ "$slug" != "$only" ] && continue
	[ -f "$g/src/shared/Config.luau" ] || continue
	run "config $slug" "$OUT/config_$slug.luau" "$ROOT/tests/config_check.luau" "$g/src/shared" "$ROOT/base/shared"
	for t in "$g"/tests/*_test.luau; do
		[ -e "$t" ] || continue
		n="$(basename "$t" .luau)"
		run "$slug/$n" "$OUT/${slug}_$n.luau" "$t" "$g/src/shared" "$ROOT/base/shared"
	done
done

if [ "$fails" -gt 0 ]; then
	echo "== $fails teste(s) falharam"
	exit 1
fi
echo "== todos os testes passaram"

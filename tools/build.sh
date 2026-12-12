#!/usr/bin/env bash
# Gera o place de cada jogo: jogos/<slug>/<slug>.project.json -> out/<slug>.rbxlx (fora do git).
# Falha (código 1) se algum build falhar. Uso: tools/build.sh [slug]
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ROJO="${ROJO:-$(command -v rojo || echo /home/claude/bin/rojo)}"
mkdir -p "$ROOT/out"
fails=0
count=0
for project in "$ROOT"/jogos/*/*.project.json; do
	[ -e "$project" ] || continue
	slug="$(basename "$project" .project.json)"
	if [ -n "${1:-}" ] && [ "$slug" != "$1" ]; then
		continue
	fi
	count=$((count + 1))
	if "$ROJO" build "$project" -o "$ROOT/out/$slug.rbxlx" >/dev/null 2>"$ROOT/out/$slug.build.log"; then
		echo "ok    $slug -> out/$slug.rbxlx"
	else
		echo "ERRO  $slug (out/$slug.build.log):"
		sed 's/^/      /' "$ROOT/out/$slug.build.log"
		fails=$((fails + 1))
	fi
done
if [ "$count" -eq 0 ]; then
	echo "nenhum jogos/*/*.project.json encontrado"
	exit 1
fi
if [ "$fails" -gt 0 ]; then
	echo "== $fails de $count build(s) falharam"
	exit 1
fi
echo "== $count build(s) ok"

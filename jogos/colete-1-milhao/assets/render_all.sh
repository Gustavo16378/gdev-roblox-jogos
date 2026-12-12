#!/bin/sh
# Renderiza todas as folhas de prévia em out/previews (e copia pra pasta de prévias do projeto, se existir).
# Uma de cada vez: a máquina tem só 2 CPUs. C1M_SAMPLES=12 por padrão.
cd "$(dirname "$0")"
OUT="${1:-out/previews}"
for s in candies bags pets eggs worlds shop; do
  python3 "$s.py" render "$OUT" 2>&1 | grep -E "^sheet|Error|Traceback"
done

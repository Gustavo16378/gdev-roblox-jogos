#!/bin/sh
# Gera tudo do Cave a Praia: folhas de prévia, texturas e o FBX do kit (saída em out/, fora do git).
#   sh build.sh
set -e
cd "$(dirname "$0")"
for s in tools treasures pets eggs scenery; do python3 "$s.py" render out/preview; done
python3 gen_textures.py out/textures
cp out/textures/_sheet.png out/preview/CAP_textures.png
python3 export_all.py out

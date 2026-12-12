# Exporta o kit inteiro do Aspire o Oceano num FBX só (+ .colors.json com a cor sugerida de cada
# papel e .tris.txt com a contagem de triângulos), ou renderiza todas as folhas de prévia.
#   python3 export_all.py export out/AspireOceano_Kit.fbx
#   python3 export_all.py render out/            (uma folha por família, uma de cada vez)
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
FAMILIES = ["tools", "tanks", "pets", "eggs", "pool", "club", "waterpark", "lake", "ocean", "station", "loot"]


def main():
    action, out = sys.argv[1], sys.argv[2]
    if action == "render":
        for f in FAMILIES:
            subprocess.run([sys.executable, os.path.join(HERE, f + ".py"), "render", out], check=True)
        return
    import importlib
    import kit
    builders, colors = [], {}
    for f in FAMILIES:
        mod = importlib.import_module(f)
        builders += mod.BUILDERS
        for g, c in mod.COLORS.items():
            if g == "*":
                continue
            colors[g] = {**mod.COLORS.get("*", {}), **c}
        for g, _ in mod.BUILDERS:
            colors.setdefault(g, dict(mod.COLORS.get("*", {})))
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    built = kit.export_fbx(builders, colors, out)
    with open(os.path.splitext(out)[0] + ".tris.txt", "w") as fh:
        fh.write("\n".join(kit.report(built)) + "\n")
        fh.write(f"TOTAL {sum(t for _, _, t in built)} tris, {len(built)} modelos\n")


if __name__ == "__main__":
    main()

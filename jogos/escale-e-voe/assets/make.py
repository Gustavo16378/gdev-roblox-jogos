# Gera tudo do Escale e Voe de uma vez.
#   python3 make.py export [out/EscaleEVoe_Kit.fbx]  -> FBX do kit inteiro + _tris.json, _meta.json (torres), _palette.json
#   python3 make.py render [out/previews]            -> todas as folhas EEV_*.png (uma família por processo)
# Prévia rápida: EEV_SCALE=0.5 EEV_SAMPLES=8 python3 make.py render
import sys, os, json, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
FAMILIES = ["towers", "wings", "pets", "eggs", "plazas"]


def export(path):
    sys.path.insert(0, HERE)
    import kit
    import towers, wings, pets, eggs, plazas  # noqa: E401
    kit.reset()
    rep = {}
    total = 0
    pal = {}
    for mod in (towers, wings, pets, eggs, plazas):
        total += kit.build_all(mod.BUILDERS, mod.LIMITS, rep)
        for g, _ in mod.BUILDERS:
            cols = dict(mod.COLORS.get("*", {}))
            cols.update(mod.COLORS.get(g, {}))
            if mod is towers:
                cols = dict(towers.PAL[g.replace("Base", "").replace("Seg", "").replace("Top", "")])
            pal[g] = {r: list(c) for r, c in cols.items() if r in rep[g]["roles"]}
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    kit.export_fbx(path)
    base = os.path.splitext(path)[0]
    json.dump(rep, open(base + "_tris.json", "w"), indent=1)
    json.dump(pal, open(base + "_palette.json", "w"), indent=1)
    json.dump({k: dict(v, climb_half=towers.CLIMB_HALF) for k, v in towers.TOWER_META.items()}, open(base + "_meta.json", "w"), indent=1)
    print(f"TOTAL {total} tris em {len(rep)} modelos -> {path}")


def render(folder):
    os.makedirs(folder, exist_ok=True)
    for fam in FAMILIES:
        print("render", fam, flush=True)
        subprocess.run([sys.executable, os.path.join(HERE, fam + ".py"), "render", folder], check=True,
                       stdout=subprocess.DEVNULL)


if __name__ == "__main__":
    args = sys.argv[1:]
    if args[0] == "export":
        export(args[1] if len(args) > 1 else os.path.join(HERE, "out", "EscaleEVoe_Kit.fbx"))
    elif args[0] == "render":
        render(args[1] if len(args) > 1 else os.path.join(HERE, "out", "previews"))

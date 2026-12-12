# Junta todas as famílias do Lave a Cidade.
#   python3 build_all.py export <arquivo.fbx>  -> FBX do kit inteiro + um FBX por família ao lado,
#                                                 LAC_colors.json (cor sugerida por grupo/papel) e LAC_tris.json
#   python3 build_all.py render <pasta>        -> todas as folhas de prévia LAC_*.png
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
import tools, objects, pets, eggs, scenery  # noqa: E402

FAMILIES = [
    ("tools", "Ferramentas de limpeza (6 níveis)", tools, 4, 1.0),
    ("objects", "Objetos pra lavar (versão limpa; a sujeira entra por cima no jogo)", objects, 4, 1.0),
    ("pets", "Pets (7 + 1 limitado)", pets, 4, 1.0),
    ("eggs", "Ovos dos 5 mundos (frasco de bolha de sabão)", eggs, 5, 1.25),
    ("scenery", "Cenário dos 5 mundos + venda, melhorias e portal", scenery, 5, 1.0),
]


def colors_of(mod, groups):
    out = {}
    for g in groups:
        roles = {}
        for k, v in mod.COLORS.get("*", {}).items():
            roles[k] = list(v)
        for k, v in mod.COLORS.get(g, {}).items():
            roles[k] = list(v)
        out[g] = roles
    return out


def export(path):
    d = os.path.dirname(os.path.abspath(path))
    os.makedirs(d, exist_ok=True)
    report, colors = {}, {}
    for fam, _, mod, _, _ in FAMILIES:  # um FBX por família
        kit.reset()
        res = kit.build_all(mod.BUILDERS)
        kit.export_fbx(os.path.join(d, f"LAC_{fam}.fbx"))
        report.update(res)
        cols = colors_of(mod, res.keys())
        colors.update({g: {r: cols[g].get(r, [200, 200, 200]) for r in roles} for g, roles in res.items()})
    kit.reset()
    for fam, _, mod, _, _ in FAMILIES:  # kit inteiro
        kit.build_all(mod.BUILDERS)
    bad = kit.print_report(report)
    kit.export_fbx(path)
    with open(os.path.join(d, "LAC_colors.json"), "w") as f:
        json.dump(colors, f, indent=1, ensure_ascii=False)
    with open(os.path.join(d, "LAC_tris.json"), "w") as f:
        json.dump({g: {"total": sum(r.values()), "limit": kit.limit_of(g), "roles": r} for g, r in report.items()}, f, indent=1)
    print(len(report), "modelos;", "acima do limite:", bad or "nenhum")


def render(folder):
    os.makedirs(folder, exist_ok=True)
    only = sys.argv[3:]
    for fam, title, mod, cols, aspect in FAMILIES:
        if only and fam not in only:
            continue
        kit.render_sheet(fam, title, mod.BUILDERS, mod.COLORS, folder, cols=cols, aspect=aspect)


if __name__ == "__main__":
    args = sys.argv[1:]
    {"export": export, "render": render}[args[0]](args[1])

# Exporta o kit inteiro do Colete 1 Milhão num FBX só (doces, ímã/mochilas, pets, ovos, cenário, loja e contador)
# e imprime a tabela de triângulos de cada modelo.
#   python3 export_all.py out/Colete1Milhao_Kit.fbx
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import kit  # noqa: E402
import candies, bags, pets, eggs, worlds, shop  # noqa: E402

FAMILIES = [
    ("Doces", candies.BUILDERS, 500),
    ("Ímã e mochilas", bags.BUILDERS, 3000),
    ("Pets", pets.BUILDERS, 3000),
    ("Ovos", eggs.BUILDERS, 3000),
    ("Cenário", worlds.BUILDERS, 5000),
    ("Loja e contador", shop.BUILDERS, 5000),
]

if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    out = os.path.abspath(args[0] if args else os.path.join(os.path.dirname(__file__), "out", "Colete1Milhao_Kit.fbx"))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    kit.reset()
    grand, bad = 0, []
    for fam, builders, limit in FAMILIES:
        print(f"\n== {fam} (limite {limit})")
        for group, tot in kit.build_all(builders, verbose=False):
            flag = "" if tot <= limit else "  <-- ACIMA"
            if flag:
                bad.append(group)
            print(f"   {group:24s} {tot:6d}{flag}")
            grand += tot
    bpy.ops.export_scene.fbx(filepath=out, use_selection=False, object_types={"MESH"}, apply_scale_options="FBX_SCALE_ALL")
    print(f"\nexportado {out}: {len(bpy.data.objects)} malhas, {grand} triângulos no total")
    if bad:
        print("ACIMA DO LIMITE:", ", ".join(bad))
        sys.exit(1)

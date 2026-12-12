# Exporta o kit inteiro do Cave a Praia num FBX só + as cores de cada papel + a lista de triângulos.
#   python3 export_all.py [pasta]   (padrão: out/)
# Saída:
#   CaveAPraia.fbx      todas as malhas Grupo_Papel (ferramentas, mochilas, tesouros, pets, ovos, cenário)
#   colors.json         {"Grupo": {"Papel": {"rgb": [r, g, b], "material": "Neon|Glass|Metal|SmoothPlastic|..."}}}
#   tris.txt            triângulos por modelo e o limite de cada família
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit  # noqa: E402
import tools, treasures, pets, eggs, scenery  # noqa: E402

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
os.makedirs(OUT, exist_ok=True)

MODULES = [("Ferramentas e mochilas", tools, 5000), ("Tesouros", treasures, 5000), ("Pets", pets, 3000), ("Ovos", eggs, 5000),
           ("Cenário", scenery, 5000)]

# material sugerido no Roblox por papel (o resto fica SmoothPlastic)
MATERIAL = {"Glow": "Neon", "GlowLight": "Neon", "Light": "Neon", "Flame": "Neon", "Glass": "Glass", "Metal": "Metal",
            "Teeth": "Metal", "Gem": "Glass", "Crystal": "Glass", "CrystalLight": "Glass", "Ice": "Ice", "Snow": "Snow",
            "Sand": "Sand", "SandDark": "Sand", "Wood": "Wood", "WoodDark": "Wood", "Trunk": "Wood", "TrunkDark": "Wood",
            "Rock": "Slate", "RockDark": "Slate", "Stone": "Limestone", "StoneDark": "Limestone", "Regolith": "Sand",
            "RegolithDark": "Sand", "Straw": "Fabric", "StrawDark": "Fabric", "Cloth": "Fabric", "Canopy": "Fabric",
            "Black": "Cobblestone", "White": "Cobblestone", "Coin": "Foil", "Crown": "Foil", "Pearl": "SmoothPlastic"}

builders, colors, limits, family = [], {}, {}, {}
for fam, mod, lim in MODULES:
    for group, fn in mod.BUILDERS:
        builders.append((group, fn))
        limits[group] = lim
        family[group] = fam

kit.reset()
rows = kit.build_all(builders)
import bpy  # noqa: E402
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "CaveAPraia.fbx"), use_selection=False, object_types={"MESH"},
                         apply_scale_options="FBX_SCALE_ALL", mesh_smooth_type="FACE")

for fam, mod, lim in MODULES:
    for group, _ in mod.BUILDERS:
        roles = next(r[2] for r in rows if r[0] == group)
        colors[group] = {}
        for role in roles:
            rgb = mod.COLORS.get(group, {}).get(role) or mod.COLORS.get("*", {}).get(role) or (200, 200, 200)
            colors[group][role] = {"rgb": list(rgb), "material": MATERIAL.get(role, "SmoothPlastic")}
with open(os.path.join(OUT, "colors.json"), "w") as f:
    json.dump(colors, f, indent=1, ensure_ascii=False)

lines, total, over = [], 0, []
cur = None
for group, tot, roles in rows:
    if family[group] != cur:
        cur = family[group]
        lines.append(f"\n## {cur} (limite {limits[group]} por modelo)")
    flag = "" if tot <= limits[group] else "  <-- ACIMA DO LIMITE"
    if flag:
        over.append(group)
    lines.append(f"{group:28s} {tot:6d} tris   papéis: {', '.join(roles)}{flag}")
    total += tot
lines.append(f"\nTotal: {len(rows)} modelos, {total} triângulos, {sum(len(r[2]) for r in rows)} malhas")
txt = "\n".join(lines)
with open(os.path.join(OUT, "tris.txt"), "w") as f:
    f.write(txt.strip() + "\n")
print(txt)
print("FBX:", os.path.join(OUT, "CaveAPraia.fbx"), "| acima do limite:", over or "nenhum")

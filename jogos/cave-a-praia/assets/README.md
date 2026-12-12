# Modelos 3D do Cave a Praia

Tudo é gerado por código com o Blender (`import bpy`, Blender 5.3), no mesmo padrão do Kick a Ball:
cada modelo é feito de peças por **papel** e sai como malhas `Grupo_Papel` (ex.: `Pet_Crab_Hat`), com a
origem no chão no centro do modelo e a frente para -Y. 1 unidade = 1 stud. O jogo pinta cada papel por
código com as cores de `out/colors.json`, que também sugere o material do Roblox (Neon para `Glow`,
Glass para `Glass`, Metal, Sand...).

```sh
sh build.sh          # folhas de prévia, texturas e FBX (tudo em out/, fora do git)
python3 pets.py render out/preview Pet_Crab   # só um modelo, pra testar rápido
```

| Script | O que tem | Folha |
|---|---|---|
| `kit.py` | base comum: `Model` (peças por papel), helpers de forma, render Workbench e export | |
| `tools.py` | 7 ferramentas (`Tool_Glove`, `Tool_BeachShovel`, `Tool_Shovel`, `Tool_Pickaxe`, `Tool_Jackhammer`, `Tool_Drill`, `Vehicle_Excavator`) e 4 mochilas (`Bag_Pail`, `Bag_Bucket`, `Bag_Backpack`, `Bag_MegaTank`) | `CAP_tools.png`, `CAP_bags.png` |
| `treasures.py` | baús `Chest_Wood/Silver/Gold`, fósseis `Fossil_*`, conchas e joias `Shell_Scallop`, `Shell_Conch`, `Gem_Pearl`, `Gem_Diamond` | `CAP_chests.png`, `CAP_fossils.png`, `CAP_shells.png` |
| `pets.py` | 8 pets + `Pet_SandDragon_Limited` | `CAP_pets.png` |
| `eggs.py` | `Egg_Beach`, `Egg_Desert`, `Egg_Ice`, `Egg_Volcano`, `Egg_Moon` | `CAP_eggs.png` |
| `scenery.py` | cenário dos 5 mundos (`Beach_*`, `Desert_*`, `Ice_*`, `Volcano_*`, `Moon_*`) | `CAP_world_<mundo>.png` |
| `gen_textures.py` | texturas 1024x1024 sem emenda das camadas: `sand_light`, `sand_wet`, `clay`, `stone`, `ice`, `volcanic`, `regolith` | `CAP_textures.png` |
| `export_all.py` | `out/CaveAPraia.fbx` (kit inteiro), `out/colors.json`, `out/tris.txt` | |

## Pontos de encaixe

- **Ferramentas de mão** (`Tool_*`): origem na pegada (onde a mão fecha), cabo no eixo Z, frente -Y. A luva
  tem a origem no punho.
- **Escavadeira** (`Vehicle_Excavator`): origem no chão; o assento fica em torno de (0, 0.6, 2.8). Lança e
  caçamba saem pela frente (-Y).
- **Mochilas** (`Bag_*`): origem no ponto das costas; a bolsa cresce para +Y (para trás) e as alças passam
  por cima do ombro até y = -1. O papel `Sand` é a areia aparecendo: pinte com a cor da camada atual.
- **Baús**: a tampa vem separada (`Lid` e `LidBand`) para abrir girando no eixo X em y = +0.85, z = 1.3.
- **Quiosque**: o papel `Sign` é a placa grande lisa no alto (frente -Y) e o cardápio do lado, para o
  `SurfaceGui` escrever VENDER/SELL.
- **Calçadão** (`Beach_Boardwalk`): placa de 16x16 studs que emenda repetindo em X e em Y.

## Limites

Pets abaixo de 3 mil triângulos, cenário e o resto abaixo de 5 mil (o `export_all.py` avisa se passar).
A contagem de cada modelo fica em `out/tris.txt`.

## Texturas no Studio

As PNGs de `out/textures/` sobem pelo Gerenciador de ativos e viram `MaterialVariant` no MaterialService
(uma por camada), como as do Kick a Ball.

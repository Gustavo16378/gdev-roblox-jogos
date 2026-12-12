# Modelos 3D do Aspire o Oceano

Scripts Blender (Python `bpy`, Blender 5.3) que geram todos os modelos do jogo. Nada é baixado de fora: tudo é modelado por código.
A saída vai pra `out/`, que fica fora do git.

## Como rodar

```
python3 export_all.py export out/AspireOceano_Kit.fbx   # FBX do kit inteiro + .colors.json + .tris.txt
python3 export_all.py render out/                       # todas as folhas de prévia (ASO_<família>.png)
python3 pets.py render out/ Pet_CoolFish                # uma família só, ou só alguns modelos
ASO_SCALE=0.5 ASO_SAMPLES=8 python3 pool.py render /tmp/x/   # prévia rápida pra testar
```

## Convenções (iguais às do Kick a Ball)

- Cada modelo é um grupo de malhas `Grupo_Papel` (ex.: `Pet_CoolFish_Body`, `Pet_CoolFish_Lens`). O jogo pinta cada papel por código; a cor sugerida de cada papel sai no `out/AspireOceano_Kit.colors.json`.
- 1 unidade do Blender = 1 stud. Frente do modelo = -Y (o Roblox gira 180° ao importar).
- Cenário, pets, ovos e tesouros: origem no chão no centro.
- Ferramentas: origem na empunhadura, bico apontando pra frente.
- Tanques de costas: origem no ponto que encosta no meio das costas, o tanque cresce pra trás.
- Papéis com regra no jogo: `Glow`, `Lamp`, `Bulb` e `Pearl` ficam em Neon; `Glass` e `Bubble` ficam transparentes (~0.5); `Water` é a água dentro dos tanques e reservatórios: o jogo encolhe na vertical (mantendo a base) pra mostrar o nível.
- Limite: pet e ovo < 3 mil triângulos, ferramenta e cenário < 5 mil (o `export` avisa quem passar).

## Famílias

| Script | Modelos |
| --- | --- |
| `tools.py` | `Tool_Straw`, `Tool_HandVac`, `Tool_PoolVac`, `Tool_VacBlaster`, `Tool_TwinTurbo`, `Tool_Industrial` (nível 1 a 6) |
| `tanks.py` | `Tank_Small`, `Tank_Medium`, `Tank_Large` |
| `pets.py` | `Pet_CoolFish`, `Pet_DuckFloat`, `Pet_DJOctopus`, `Pet_CapShark`, `Pet_GrumpyPuffer`, `Pet_SnorkelCrab`, `Pet_SurfTurtle`, `Pet_JellyBow`, `Pet_XmasNarwhal` (limitado de Natal) |
| `eggs.py` | `Egg_Pool`, `Egg_Club`, `Egg_Waterpark`, `Egg_Lake`, `Egg_Ocean` |
| `pool.py` | `PoolWall_Tile`, `PoolEdge`, `PoolEdge_Corner`, `PoolLadder`, `PoolFloat`, `Parasol` |
| `club.py` | `DivingBoard`, `Lounger`, `LifeguardChair` |
| `waterpark.py` | `SlideShort`, `WaterCastle` (balde `Bucket` separado pra girar) |
| `lake.py` | `Pier`, `LakeRocks`, `Reeds`, `LilyPads` |
| `ocean.py` | `OceanRock`, `Coral`, `Lighthouse` |
| `station.py` | `PumpStation` (placa `Sign` lisa pro texto, roda `Wheel` pra girar, área de venda `Pad`) |
| `loot.py` | `Chest` (tampa `Lid` separada), `Seashell`, `Conch`, `Starfish`, `BottomFish`, `PearlClam` |

`kit.py` é a base comum (peças com quina arredondada, torno, loft, varredura de perfil, pedra low poly, render da folha e exportação), adaptada do `props_kit.py` do Kick a Ball.

## Importar no Studio

Importar o `AspireOceano_Kit.fbx` pelo Importador 3D e guardar em `ReplicatedStorage.Assets`. O código usa o modelo quando existe e cai no placeholder de peças quando não.

# Modelos 3D: Colete 1 Milhão de Doces

Scripts Python do Blender (`import bpy`, Blender 5.3) que geram todos os modelos do jogo. Mesmo padrão do Kick a Ball:
cada modelo é feito de peças agrupadas por **papel** e sai como malhas `Grupo_Papel` (ex.: `Pet_DonutPup_Icing`),
com origem no chão no centro do modelo, frente = -Y no Blender (o Roblox gira 180° ao importar) e 1 unidade = 1 stud.
O jogo pinta cada papel por código, então dá pra trocar cor, deixar `Glow`/`Bulb` em Neon e `Glass` transparente.

Saída em `out/` (fora do git).

```sh
python3 export_all.py out/Colete1Milhao_Kit.fbx   # kit inteiro num FBX + tabela de triângulos (falha se passar do limite)
./render_all.sh out/previews                       # todas as folhas de prévia (Cycles na CPU, C1M_SAMPLES=12)
python3 pets.py render out/teste Pet_DonutPup      # só um modelo (vale pra qualquer script)
C1M_SCALE=0.5 C1M_SAMPLES=6 python3 worlds.py render out/teste   # prévia rápida em meia resolução
```

| Script | Modelos | Limite |
|---|---|---|
| `kit.py` | base comum: `Model` (primitivas por papel), rostinho dos pets (`face`), mordida (`carve`), letreiro 3D (`text`), folha de prévia e exportação | |
| `candies.py` | 12 doces coletáveis `Candy_*`: Wrapped, Lollipop, Gumdrop, Cookie, Donut, Cupcake, Macaron, ChocoBar, Heart, CandyCane, Gingerbread (Natal), Golden (raro) | 500 |
| `bags.py` | recipientes de doce por nível `Bag_Jar` → `Bag_Sack` → `Bag_Lollipack` → `Bag_FlyChest`, e o ícone `Magnet` | 3000 |
| `pets.py` | `Pet_AngryCookie`, `Pet_GummyTwins`, `Pet_CoolCupcake`, `Pet_GhostMallow`, `Pet_DonutPup`, `Pet_SleepyMacaron`, `Pet_ChocoBunny`, `Pet_DerpLollipop` e o limitado de Natal `Pet_XmasGingerbread` | 3000 |
| `eggs.py` | um ovo por mundo, embrulhado como bombom: `Egg_Cookie`, `Egg_Lollipop`, `Egg_Chocolate`, `Egg_Volcano`, `Egg_Cotton` | 3000 |
| `worlds.py` | cenário dos 5 mundos (lista abaixo) | 5000 |
| `shop.py` | `CandyShop`, `ShopText_EN`, `ShopText_PT`, `SellPad`, `Counter_Board`, `Digit_0..9`, `Digit_Dot`, `Digit_Comma` | 5000 |

## Cenário por mundo

1. Vila de Biscoito: `Gingerhouse_A` (casa de gengibre), `Gingerhouse_B` (torre), `CookieFence`, `GumdropBush`
2. Floresta de Pirulito: `LollipopTree_A` (espiral), `LollipopTree_B` (bola listrada), `LollipopTree_C` (trio), `CandyMushroom`
3. Rio de Chocolate: `WaferBridge` (vão de 24 studs no eixo X, largura 8), `ChocoRock`, `MallowStones`, `ChocoFountain`
4. Vulcão de Bala: `CandyVolcano` (28 de base, 16 de altura), `CandyCrystals`, `Jawbreaker`
5. Nuvem de Algodão-doce: `CottonCloud`, `CottonCandyTree`, `RainbowArch`

## Papéis que o código precisa conhecer

- Rosto dos pets (igual em todos): `Eye`, `Shine`, `Blush`, `Mouth`, `Brow`, `Tongue`.
- Brilho (Neon no jogo): `Glow`, `Bulb`. Vidro (transparente): `Glass` (pote, potes do balcão).
- Mochilas: frente -Y como o jogador; as alças (`Strap`) ficam no lado -Y (encostam nas costas) e a arte fica no +Y.
- Loja: `ShopText_EN` e `ShopText_PT` têm a mesma origem da `CandyShop`; põe no mesmo CFrame e escolhe pelo idioma.
  `SignBoard` é a face lisa da placa (serve pra SurfaceGui se precisar de texto dinâmico).

## Contador gigante

`Counter_Board` tem 37 x 9 studs (placa começa 4 studs acima do chão). Cada caractere é um modelo próprio (`Digit` na frente,
`Outline` de contorno atrás), com origem no meio da linha de base. Pra montar "1.000.000" coloque cada dígito em
`(x, -0.8, 6.7)` relativo à origem da placa, com x por casa (gerado por `shop.digit_cells`):

| 1 | . | 0 | 0 | 0 | . | 0 | 0 | 0 |
|---|---|---|---|---|---|---|---|---|
| -14.8 | -11.7 | -8.6 | -4.3 | 0 | 3.1 | 6.2 | 10.5 | 14.8 |

Casa de dígito = 4.3 studs, casa de separador = 1.9. Em inglês troca `Digit_Dot` por `Digit_Comma`.
As 4 bolinhas `Milestone` embaixo do número são os marcos 1K, 10K, 100K e 1M (acende uma por marco).

# Modelos 3D do Lave a Cidade

Scripts Blender (bpy, rodam com `python3`) no mesmo padrão do Kick a Ball: cada modelo é feito de peças por
papel e sai como `Grupo_Papel`, origem no chão no centro, frente = -Y (o Roblox gira 180° ao importar),
1 unidade = 1 stud. O jogo pinta cada papel por código; a cor sugerida de cada grupo/papel sai em
`out/LAC_colors.json`. Papéis `Glass`, `Bubble`, `Water` e `Shell` são semitransparentes; `Glow`, `Lamp` e
`Shine` são neon. Saída em `out/` (fora do git).

- `kit.py`: base comum (helpers copiados do Kick a Ball + folha de prévia em grade com triângulos e tamanho).
- `tools.py`: 6 ferramentas por nível `Tool_Toothbrush`, `Tool_Sponge`, `Tool_Squeegee` + `Tool_Bucket`,
  `Tool_Hose`, `Tool_PressureWasher` + `Tool_PressureWasher_Pack` (mochila), `Tool_WaterCannon`.
  Exceção à regra da origem: ferramenta tem origem no ponto onde a mão segura (vira o Handle); a mochila,
  no meio da face que encosta nas costas.
- `objects.py`: o que se lava, na versão limpa: `Car`, `Bus`, `Plane_Small`, `Wall_Graffiti` (pichação em
  `GraffitiA/B/C`, só formas, pode sumir por código), `Bench`, `Statue`, `Fountain`, `Facade_House`,
  `Facade_Shop`, `Facade_Apartment`.
- `pets.py`: `Pet_RoboVac`, `Pet_BubbleBuddy`, `Pet_RubberDuck`, `Pet_SpongeBuddy`, `Pet_SprayBot`,
  `Pet_DustBunny`, `Pet_SoapBar` e o limitado `Pet_JetWhale` (menos de 3 mil triângulos cada).
- `eggs.py`: um ovo-frasco por mundo `Egg_Quintal`, `Egg_Rua`, `Egg_Praca`, `Egg_Centro`, `Egg_Aeroporto`.
- `scenery.py`: kit dos mundos (`Q_*` Quintal, `R_*` Rua, `P_*` Praça, `C_*` Centro, `A_*` Aeroporto),
  `Shop_SellTruck`, `Shop_SellStation`, `Shop_Upgrades` (papel `Sign` = placa onde o código escreve) e
  `Portal_Gate`. `R_Sidewalk` (16x8) e `A_Runway` (24x40) emendam lado a lado.
- `gen_textures.py`: sujeira em camadas 1024x1024 RGBA sem emenda (`dirt_mud`, `dirt_dust`, `dirt_moss`,
  `dirt_grease`), `soap_foam` e duas pichações `graffiti_a/b` (decal, sem palavras) em `out/textures/`.
- `build_all.py`: tudo de uma vez.

```
python3 build_all.py export out/LAC_Kit.fbx   # FBX do kit + um por família + LAC_colors.json + LAC_tris.json
python3 build_all.py render out [família...]  # folhas LAC_<família>.png (Cycles, LAC_SAMPLES=16 pra ir rápido)
python3 gen_textures.py                        # texturas + LAC_textures.png
python3 pets.py render out Pet_RubberDuck      # uma família ou só alguns grupos
```

Limites: pet < 3.000 triângulos, resto < 6.000 (a folha marca em vermelho o que passar).

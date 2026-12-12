# Modelos 3D do Escale e Voe

Scripts Blender (bpy 5.3, rodam com `python3` direto). Saída em `out/` (fora do git).

```
python3 make.py export   # out/EscaleEVoe_Kit.fbx + _tris.json, _palette.json, _meta.json
python3 make.py render   # out/previews/EEV_*.png (Cycles, 16 amostras + denoise)
EEV_SCALE=0.5 EEV_SAMPLES=8 python3 make.py render   # prévia rápida
python3 towers.py render out/x IronSeg               # uma família ou alguns grupos
```

Padrão igual ao do Kick a Ball: cada modelo é feito de peças por papel e sai como `Grupo_Papel`
(ex.: `IronSeg_Beam`, `PetHelmetBee_Visor`), origem no chão no centro, frente = -Y no Blender
(o Roblox gira 180° ao importar), 1 unidade = 1 stud. O jogo pinta cada papel por código;
as cores sugeridas estão em `out/EscaleEVoe_Kit_palette.json`. Papéis `Glow` vão em Neon.

`kit.py` é a base comum (copiada e adaptada do `props_kit.py` + `pets.py` do Kick a Ball).

## Famílias

- `towers.py`: 5 torres modulares, cada uma com `<T>Base`, `<T>Seg` e `<T>Top`
  (T = Iron, Glass, Bean, Cloud, Moon). O Seg tem 40 studs e empilha nele mesmo; o Base termina
  em `base_h`; o Top entra em cima do último Seg. Face de escalada (papel `Climb`) sempre na frente
  (-Y), centrada, de x = -2 a +2, em `y = climb_y`: o jogo põe a TrussPart invisível ali.
  Números de cada torre em `out/EscaleEVoe_Kit_meta.json`.
- `wings.py`: 8 asas `WingFeather`, `WingButterfly`, `WingBat`, `WingAngel`, `WingDragon`,
  `WingCrystal`, `WingFire`, `WingRainbow`. Aqui a origem é o ponto de encaixe (centro do papel
  `Mount`), não o chão: soldar o Mount atrás do UpperTorso (+Y no Blender = costas).
- `pets.py`: `PetChubbyBird`, `PetBabyDragon`, `PetHelmetBee`, `PetPropPenguin`, `PetPilotOwl`,
  `PetCloudPuff`, `PetToastWing` e o limitado de Natal `PetCometReindeer` (< 3000 triângulos cada).
- `eggs.py`: ovos `EggIron`, `EggGlass`, `EggBean`, `EggCloud`, `EggMoon` e coletáveis da queda
  `Coin`, `Gem`, `StarBoost`, `RingBasic`, `RingGold` (anéis de 10 studs, em pé, de frente pra -Y).
- `plazas.py`: praça de cada mundo `PlazaIron`, `PlazaGlass`, `PlazaBean`, `PlazaCloud`,
  `PlazaMoon` (octógono de 96 studs, piso com 1 stud de altura, círculo `Socket` de raio 21 no meio
  pro Base da torre, 3 plataformas de pouso, 2 placas grandes com `SignPanel` liso pro SurfaceGui) e
  peças soltas `LandingPad` e `BigSign`.

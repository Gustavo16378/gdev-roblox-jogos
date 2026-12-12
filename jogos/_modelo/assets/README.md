# Assets do jogo

Scripts Python do Blender (bpy) que geram os modelos do jogo, como no Kick a Ball
(`tools/assets`). A saída vai pra `assets/out/` (fora do git) e é importada no Studio em
`ReplicatedStorage.Assets`:

- `Assets.Pets.<petId>`: modelo de cada pet (o `PetModel` usa quando existe; senão, placeholder)
- `Assets.<Nome>`: peças do mapa que o `Map.luau` do jogo procura (ex.: `Assets.Rock`)

O jogo-modelo não tem modelos: usa peças provisórias pra testar o loop.

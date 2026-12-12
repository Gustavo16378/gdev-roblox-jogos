# Jogos de Roblox da GDEV TECH

Monorepo dos simuladores "incrementais" da GDEV TECH. Todos têm o mesmo esqueleto: uma ação
principal coleta um recurso, a mochila enche, vende no balcão, compra melhorias, libera mundos
no portal, choca pets de ovo e renasce pra ganhar multiplicador. Esse esqueleto fica em `base/`;
cada jogo escreve só o Config dele e a mecânica principal.

## Estrutura

```
base/
  shared/   GameApi (o contrato + padrões), Rules (contas puras), Format, Lang, Mutations, PetModel
  server/   Core (estado, recurso, venda, loja, ovos, pets, mundos, rebirth, boosts, produtos),
            PlayerData, Monetization, FreeGifts, Quests, Tutorial, Portals, Leaderboards,
            LimitedStock, Social
  client/   App (monta tudo), Hud, Layout, LayoutCheck, Ui, Effects, Shop, EggUi, PetsPanel,
            WorldsPanel, FreeGiftsUi, QuestUi, Tutorial, RecordTower, RankBoards, Offers,
            SocialUi, Followers, PortalsUi, Localize, Prices, Net, Panels, State
jogos/<slug>/
  <slug>.project.json   base aninhada como filho "Base" de Shared, Server e Client
  src/shared/Config.luau
  src/server/           init.server.luau (Core.start com os ganchos) + mecânica + mapa
  src/client/           init.client.luau (App.start) + interface da mecânica
  assets/               scripts do Blender do jogo (saída em out/, fora do git)
tests/                  testes de lógica pura e fumaça do servidor (luau, fora do Roblox)
tools/                  build.sh, test.sh, analyze.sh
```

O contrato completo (o que o jogo fornece e o que a base oferece) está no topo de
`base/shared/GameApi.luau`. Os padrões de tudo (passes, presentes, missões, placares) ficam em
`GameApi.DEFAULTS`: o Config do jogo só precisa mandar o que muda.

## Criar um jogo novo

1. Copie `jogos/_modelo` para `jogos/<slug>` e renomeie `_modelo.project.json` para `<slug>.project.json`
   (troque o `"name"` dentro dele).
2. No `src/shared/Config.luau`: `Slug`, `Name`, **`SAVE_KEY` novo e único**, moeda, recurso, mochila,
   melhorias, mundos, pets, ovos, rebirth, missões, tutorial e as traduções em `Texts.pt`.
3. Troque `src/server/Mining.luau` pela mecânica do jogo (ganchos `onAction`, `getResourceGain`,
   `autoTick`, `onSell`...) e `src/server/Map.luau` pelo mapa, mantendo as tags `Gdev*` nos pontos
   (spawn, venda, loja, ovo, portal, placar, limitado, alvos do tutorial).
4. Troque `src/client/MiningUi.luau` pelo feedback da mecânica (botão de ação, efeitos).
5. `tools/test.sh <slug>` e `tools/build.sh <slug>`.

## Build e testes

```
tools/build.sh            # todos os jogos -> out/<slug>.rbxlx (falha se algum falhar)
tools/test.sh             # lógica pura, fumaça do servidor e o Config de cada jogo
tools/analyze.sh          # luau-analyze (filtra só os globais do Roblox)
```

## Testar no Studio

1. Abra `out/<slug>.rbxlx` (ou `rojo serve jogos/<slug>/<slug>.project.json` + plugin do Rojo).
2. Game Settings > Security > **Enable Studio Access to API Services** (pra salvar progresso).
3. Play. Pra conferir sobreposição na tela: `game.Players.LocalPlayer:SetAttribute("LayoutCheck", true)`.
4. Atalhos de teste (barra de comando, lado do servidor): `workspace:SetAttribute("QuestSkip", true)`,
   `workspace:SetAttribute("QuestXp", 500)`, `workspace:SetAttribute("FreeGiftsDebug", "play:30")` (só no Studio).

## Checklist antes de publicar

- `SAVE_KEY` único e definitivo (trocar depois zera o progresso de todo mundo).
- Mapa com modelos do Blender/CC0 em `ReplicatedStorage.Assets` (pets em `Assets.Pets.<id>`), nada de peça
  provisória, nada de marca, gente real ou logo do Roblox.
- Passes e produtos criados no Creator Hub e os ids colocados no Config (id 0 = escondido; nunca inventar).
- Ovo só com moeda ganha jogando; nenhum produto vende moeda; sorteio pago marcado com `random = true`.
- Chances dos ovos aparecendo (janela do ovo e aba EGGS da loja).
- Textos em pt-BR conferidos com o Roblox em português.
- `tools/test.sh` e `tools/build.sh` passando; LayoutCheck sem sobreposição em PC e celular.
- Publicar primeiro pra 16+, olhar retenção e receita por visita no Analytics.
- Convite e anúncio com recompensa só depois de conferir a API no Studio (`Config.Social`).

-- Lang: frases da base, padrões e as frases do jogo (Config.Texts) registradas pelo GameApi.config().
local GameApi, Lang = MODULES.GameApi, MODULES.Lang
GameApi.config() -- registra Texts.pt do _modelo

T.eq(Lang.translate("SHOP"), "LOJA", "frase da base")
T.eq(Lang.translate("Rocks"), "Pedras", "frase do jogo")
T.eq(Lang.translate("Hit rocks 10 times!"), "Bata nas pedras 10 vezes!", "padrão do jogo")
T.eq(Lang.translate("Golden Pebble Pup"), "Cãozinho de Pedra de Ouro", "padrão com trecho traduzido")
T.eq(Lang.translate("🔒 Needs 2 rebirths"), "🔒 Precisa de 2 renascimento(s)", "emoji na ponta")
T.eq(Lang.translate("Texto sem tradução"), "Texto sem tradução", "fica igual")
T.eq(Lang.upper("ação"), "AÇÃO", "caixa alta com acento")

T.done("lang")

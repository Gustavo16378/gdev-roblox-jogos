-- Ponto de entrada do cliente do jogo-modelo: liga a interface da base e a parte da mecânica.

local App = require(script.Base.App)
local MiningUi = require(script.MiningUi)

local app = App.start()
MiningUi.start(app)

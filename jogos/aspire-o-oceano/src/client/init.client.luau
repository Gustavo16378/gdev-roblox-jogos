-- Cliente do Aspire o Oceano: liga a interface da base e a parte da mecânica (aspirar, água, fundo).

local App = require(script.Base.App)
local VacuumUi = require(script.VacuumUi)

local app = App.start()
VacuumUi.start(app)

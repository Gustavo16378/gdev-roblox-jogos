-- Ponto de entrada do cliente do Cave a Praia: liga a interface da base, a escavação e a luz
-- de cada mundo.

local App = require(script.Base.App)
local DigUi = require(script.DigUi)
local WorldLook = require(script.WorldLook)

local app = App.start()
DigUi.start(app)
WorldLook.start(app)

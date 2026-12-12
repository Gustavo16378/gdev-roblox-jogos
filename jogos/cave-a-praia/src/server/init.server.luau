-- Ponto de entrada do servidor do Cave a Praia: monta os 5 mundos, os modelos dos pets do kit
-- e liga a base com os ganchos da escavação.

local Core = require(script.Base.Core)
local Map = require(script.Map)
local Dig = require(script.Dig)

Map.build()
Dig.buildPetAssets()
local hooks, teleport = Dig.hooks(Core)
Core.start(hooks)
Dig.bindRemotes(teleport)

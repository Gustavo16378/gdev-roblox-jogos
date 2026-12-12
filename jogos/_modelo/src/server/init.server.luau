-- Ponto de entrada do servidor do jogo-modelo: monta o mapa e liga a base com os ganchos da mecânica.

local Core = require(script.Base.Core)
local Map = require(script.Map)
local Mining = require(script.Mining)

Map.build()
Core.start(Mining.hooks(Core))

-- Servidor do Aspire o Oceano: monta os 5 mundos, prepara os pets do kit e liga a base com a mecânica.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = require(script.Base.Core)
local Map = require(script.Map)
local Vacuum = require(script.Vacuum)
local Kit = require(ReplicatedStorage.Shared.Kit)

Kit.installPets(Core.config)
Map.build()
local hooks, start = Vacuum.hooks(Core)
Core.start(hooks)
start()

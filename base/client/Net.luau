--[[
	Net: atalho pros remotes do servidor (ReplicatedStorage.Remotes, criados pelo Core).
	Net.invoke devolve nil se o servidor errar (nunca quebra a interface).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local folder: Folder? = nil

function Net.remote(name: string): Instance
	if not folder then
		folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	end
	return (folder :: Folder):WaitForChild(name)
end

function Net.invoke(name: string, ...): any
	local args = table.pack(...)
	local ok, result = pcall(function()
		return (Net.remote(name) :: RemoteFunction):InvokeServer(table.unpack(args, 1, args.n))
	end)
	return if ok then result else nil
end

function Net.fire(name: string, ...)
	(Net.remote(name) :: RemoteEvent):FireServer(...)
end

function Net.on(name: string, fn: (...any) -> ()): RBXScriptConnection
	return (Net.remote(name) :: RemoteEvent).OnClientEvent:Connect(fn)
end

-- ação principal do jogo (o payload é livre: o hooks.onAction do servidor recebe)
function Net.action(payload: any?)
	Net.fire("Action", payload)
end

-- compra: ("upgrade", id) ("world", n) ("egg", id, quantos) ("pass", nome) ("product", nome)
function Net.buy(kind: string, a: any?, b: any?): any
	return Net.invoke("Buy", kind, a, b)
end

return Net

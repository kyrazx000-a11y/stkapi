--[[
	HorizonServer (opcional) - Script em ServerScriptService, só nas SUAS experiências.
	Libera: preferências salvas (DataStore), botões de teste e teleporte.
	Para salvar no Studio: Game Settings > Security > Enable Studio Access to API Services.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ADMINS = {
	-- [123456789] = true, -- UserIds extras (o dono da experiência já é admin)
}
local PERMS = { speed = true, jump = true, fly = true, noclip = true, fov = true, debug = true }

local store
pcall(function()
	store = DataStoreService:GetDataStore("HorizonHubPrefs")
end)

local function isAdmin(player)
	if RunService:IsStudio() or ADMINS[player.UserId] then
		return true
	end
	-- em experiências de grupo, liste os UserIds em ADMINS
	return game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId
end

local function teleport(player, target)
	local character = player.Character
	if not (character and target) then
		return { ok = false, err = "destino ou personagem indisponível" }
	end
	character:PivotTo(target + Vector3.new(0, 5, 0))
	return { ok = true }
end

local lastCall, lastSave = {}, {}
local handlers = {}

function handlers.session(player)
	if not isAdmin(player) then
		return { ok = false }
	end
	local points, list = {}, {}
	local folder = workspace:FindFirstChild("HorizonTestPoints")
	for _, part in ipairs(folder and folder:GetChildren() or {}) do
		if part:IsA("BasePart") then
			table.insert(points, part.Name)
		end
	end
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			table.insert(list, { Id = other.UserId, Name = other.Name })
		end
	end
	return { ok = true, perms = PERMS, points = points, players = list }
end

function handlers.load(player)
	if not store then
		return { ok = false, err = "DataStore indisponível" }
	end
	local ok, data = pcall(store.GetAsync, store, tostring(player.UserId))
	if not ok then
		return { ok = false, err = "falha ao ler" }
	end
	return { ok = true, data = data or "" }
end

function handlers.save(player, data)
	if not store or type(data) ~= "string" or #data > 100000 then
		return { ok = false, err = "dados inválidos ou DataStore indisponível" }
	end
	local now = os.clock()
	if lastSave[player] and now - lastSave[player] < 6 then
		return { ok = false, err = "aguarde alguns segundos" }
	end
	lastSave[player] = now
	local ok = pcall(store.SetAsync, store, tostring(player.UserId), data)
	return { ok = ok, err = not ok and "falha ao gravar" or nil }
end

function handlers.teleport_point(player, name)
	if not isAdmin(player) or type(name) ~= "string" then
		return { ok = false, err = "sem permissão" }
	end
	local folder = workspace:FindFirstChild("HorizonTestPoints")
	local part = folder and folder:FindFirstChild(name)
	return teleport(player, part and part:IsA("BasePart") and part.CFrame)
end

function handlers.teleport_player(player, userId)
	if not isAdmin(player) or type(userId) ~= "number" then
		return { ok = false, err = "sem permissão" }
	end
	local other = Players:GetPlayerByUserId(userId)
	local root = other and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
	return teleport(player, root and root.CFrame)
end

local remote = Instance.new("RemoteFunction")
remote.Name = "HorizonRemote"
remote.OnServerInvoke = function(player, action, arg)
	local handler = type(action) == "string" and handlers[action]
	if not handler then
		return { ok = false, err = "ação desconhecida" }
	end
	-- limite simples por ação
	local calls = lastCall[player] or {}
	lastCall[player] = calls
	local now = os.clock()
	if calls[action] and now - calls[action] < 0.3 then
		return { ok = false, err = "muitas chamadas" }
	end
	calls[action] = now
	return handler(player, arg)
end
remote.Parent = ReplicatedStorage

Players.PlayerRemoving:Connect(function(player)
	lastCall[player], lastSave[player] = nil, nil
end)

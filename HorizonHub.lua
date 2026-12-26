--[[
	HorizonHub 2.1
	Tipo: LocalScript
	Local: StarterPlayer > StarterPlayerScripts
	Servidor: opcional. HorizonServer.lua em ServerScriptService libera Testes, teleporte e salvamento.

	Para uso nas suas próprias experiências ou em experiências que autorizaram você.

	Seções (Ctrl+F em "== N."):
	  == 1. CONFIG        == 6. JANELA
	  == 2. BASE          == 7. COMPONENTES
	  == 3. TEMA          == 8. AJUSTES, RECURSOS E SERVIDOR
	  == 4. ÍCONES        == 9. RECURSOS
	  == 5. ENTRADA       == 10. PÁGINAS
	                      == 11. LAYOUT, ABERTURA E LIMPEZA
]]

----------------------------------------------------------------------
-- == 1. CONFIG
----------------------------------------------------------------------
local CONFIG = {
	Name = "HorizonHub",
	Version = "2.1",
	Build = "2026-12-25.3",
	ToggleKey = Enum.KeyCode.RightShift,
	Creator = { Name = "zyKyrazx", UserId = 0, Avatar = "" }, -- UserId 0 = procura pelo nome
	AssistCredit = "Assistido por ChatGPT", -- texto discreto da abertura ("" esconde)

	-- Opcional: IDs de IMAGEM seus. Vazio = tudo é desenhado por código.
	Background = "", -- fundo da abertura
	IntroLogo = "", -- logo central da abertura (vazio = buraco negro desenhado)
	Logo = "rbxassetid://123839598052707",
	LogoShape = { w = 1536, h = 1024, cx = 0.5039, cy = 0.4834, fw = 0.8268 },

	MinLoading = 2.6, -- tempo mínimo da abertura, em segundos
	MaxLoading = 12, -- depois disso o hub abre de qualquer forma
	IconScale = 1.4, -- compensa a margem transparente dos PNGs

	Icons = {
		home = "rbxassetid://122245611438787",
		tasks = "rbxassetid://123653396171455",
		tuning = "rbxassetid://105849992222204",
		eye = "rbxassetid://110733300797707",
		timer = "rbxassetid://72001448090723",
		palette = "rbxassetid://97664536937224",
		settings = "rbxassetid://133229216751834",
		info = "rbxassetid://129759378766355",
		close = "rbxassetid://114822702735977",
		minimize = "rbxassetid://71443966910395",
		maximize = "rbxassetid://100104261663394",
		notifications = "rbxassetid://124108240815593",
		confirm = "rbxassetid://95140456846494",
		search = "rbxassetid://82126761932752",
		trash = "rbxassetid://7901120567330",
		add = "rbxassetid://139224618113547",
		play = "rbxassetid://74384589137476",
		pause = "rbxassetid://118256542202940",
		refresh = "rbxassetid://121311402593611",
		download = "rbxassetid://79284356816395",
		upload = "rbxassetid://132621088460089",
		location = "rbxassetid://140696372853430",
		performance = "rbxassetid://125987578428293",
	},

	-- Listas da aba Notas (as chaves antigas foram mantidas para não perder dados)
	Lists = {
		{ key = "prog_items", title = "Objetivos", hint = "Novo objetivo" },
		{ key = "trk_bosses", title = "Eventos e marcos", hint = "Nome e detalhes", categories = { "Evento", "Marco", "Outro" } },
		{ key = "trk_items", title = "Itens do projeto", hint = "Nome do item", categories = { "Modelo", "Script", "Interface", "Som", "Material", "Outro" } },
		{ key = "trk_fruits", title = "Locais e anotações", hint = "Local ou anotação", categories = { "Local", "Referência", "Anotação" } },
	},

	-- Integração por experiência: [game.GameId] = function(Horizon) ... end
	-- Também é lido o ModuleScript opcional ReplicatedStorage.HorizonGame.
	Games = {},
}

----------------------------------------------------------------------
-- == 2. BASE
----------------------------------------------------------------------
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = game:GetService("Stats")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local V2 = Vector2.new

-- Remove cópias anteriores (a limpeza delas roda pelo evento Destroying)
for _, name in ipairs({ "HorizonHub", "HorizonHubLoading", "HorizonHubLoadingText", "HorizonHubCurtain", "HorizonHubDevice" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

local Log = { last = nil }
local function safe(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		Log.last = tostring(err)
		warn("[HorizonHub] " .. Log.last)
	end
	return ok
end

-- Janitor: tudo o que um recurso cria entra aqui e é desfeito de uma vez
local Janitor = {}
Janitor.__index = Janitor
function Janitor.new()
	return setmetatable({ items = {} }, Janitor)
end
function Janitor:add(item)
	table.insert(self.items, item)
	return item
end
function Janitor:clean()
	local items = self.items
	self.items = {}
	for i = #items, 1, -1 do
		local item = items[i]
		safe(function()
			local kind = typeof(item)
			if kind == "function" then
				item()
			elseif kind == "RBXScriptConnection" then
				item:Disconnect()
			elseif kind == "thread" then
				task.cancel(item)
			elseif kind == "Instance" then
				item:Destroy()
			end
		end)
	end
end
local Root = Janitor.new() -- vive enquanto o hub existir

local function withTimeout(seconds, fn)
	local done, ok, result = false, false, nil
	task.spawn(function()
		ok, result = pcall(fn)
		done = true
	end)
	local start = os.clock()
	while not done and os.clock() - start < seconds do
		task.wait(0.05)
	end
	return done and ok, result, done
end

local function trim(s)
	return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", ""))
end

-- Minúsculas sem acento, para a busca ("camera" encontra "Câmera")
local ACCENTS = {}
for plain, list in pairs({ a = "á à â ã ä Á À Â Ã Ä", e = "é è ê ë É È Ê Ë", i = "í ì î ï Í Ì Î Ï", o = "ó ò ô õ ö Ó Ò Ô Õ Ö", u = "ú ù û ü Ú Ù Û Ü", c = "ç Ç", n = "ñ Ñ" }) do
	for ch in string.gmatch(list, "%S+") do
		ACCENTS[ch] = plain
	end
end
local function fold(s)
	s = string.lower(tostring(s or ""))
	return (string.gsub(s, "[\194-\244][\128-\191]*", ACCENTS))
end

local Motion = { reduced = false, particles = true }
pcall(function()
	Motion.reduced = GuiService.ReducedMotionEnabled == true
end)

local function tween(inst, seconds, props, style, direction)
	if Motion.reduced or seconds <= 0 then
		for k, v in pairs(props) do
			inst[k] = v
		end
		return nil
	end
	local tw = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

----------------------------------------------------------------------
-- == 3. TEMA (monocromático; a cor de destaque é opcional)
----------------------------------------------------------------------
local rgb = Color3.fromRGB
local PALETTE_ORDER = { "LUNAR", "ECLIPSE", "LUAR" }
local PALETTES = {
	LUNAR = { label = "Lunar", Bg = rgb(11, 11, 13), Panel = rgb(18, 18, 21), Row = rgb(27, 27, 31), Hover = rgb(39, 39, 45), Input = rgb(9, 9, 11), Border = rgb(62, 62, 70), Off = rgb(56, 56, 63), Text = rgb(246, 246, 248), Sub = rgb(198, 198, 205), Muted = rgb(142, 142, 151) },
	ECLIPSE = { label = "Eclipse", Bg = rgb(0, 0, 0), Panel = rgb(7, 7, 8), Row = rgb(17, 17, 19), Hover = rgb(29, 29, 32), Input = rgb(0, 0, 0), Border = rgb(52, 52, 58), Off = rgb(46, 46, 52), Text = rgb(255, 255, 255), Sub = rgb(206, 206, 212), Muted = rgb(138, 138, 146) },
	LUAR = { label = "Luar", light = true, Bg = rgb(230, 230, 233), Panel = rgb(241, 241, 243), Row = rgb(255, 255, 255), Hover = rgb(222, 222, 227), Input = rgb(255, 255, 255), Border = rgb(180, 180, 189), Off = rgb(178, 178, 187), Text = rgb(16, 16, 18), Sub = rgb(52, 52, 58), Muted = rgb(98, 98, 108) },
}
local SURFACES = { "Bg", "Panel", "Row", "Hover", "Input", "Border", "Off" }

local Theme = {
	state = { preset = "LUNAR", hue = 0, tint = 0, brightness = 0, opacity = 100, glow = 70 },
	colors = {}, bound = {}, repaint = {}, tracked = {},
}

local function contrastOn(c)
	local function lin(v)
		return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4
	end
	local l = 0.2126 * lin(c.R) + 0.7152 * lin(c.G) + 0.0722 * lin(c.B)
	if (l + 0.05) / 0.05 > 1.05 / (l + 0.05) then
		return rgb(10, 10, 12)
	end
	return rgb(255, 255, 255)
end

function Theme.build()
	local st = Theme.state
	local base = PALETTES[st.preset] or PALETTES.LUNAR
	local c = { Text = base.Text, Sub = base.Sub, Muted = base.Muted }
	for _, key in ipairs(SURFACES) do
		local h, s, v = base[key]:ToHSV()
		c[key] = Color3.fromHSV(h, s, math.clamp(v + st.brightness / 100, 0, 1))
	end
	local tint = st.tint / 100
	local hue = (st.hue % 360) / 360
	c.Accent = Color3.fromHSV(hue, tint, base.light and (0.1 + 0.6 * tint) or 1)
	c.OnAccent = contrastOn(c.Accent)
	c.White = rgb(255, 255, 255) -- fixo: usado sobre a paisagem escura da abertura
	return c
end
Theme.colors = Theme.build()

function Theme.track(inst)
	if Theme.tracked[inst] then
		return
	end
	Theme.tracked[inst] = true
	inst.Destroying:Connect(function()
		Theme.tracked[inst], Theme.bound[inst], Theme.repaint[inst] = nil, nil, nil
	end)
end
function Theme.bind(inst, prop, role)
	inst[prop] = Theme.colors[role]
	Theme.track(inst)
	Theme.bound[inst] = Theme.bound[inst] or {}
	Theme.bound[inst][prop] = role
end
function Theme.onRepaint(inst, fn) -- cores que dependem de estado (ligado, aba ativa...)
	Theme.track(inst)
	Theme.repaint[inst] = fn
end
function Theme.apply()
	Theme.colors = Theme.build()
	for inst, props in pairs(Theme.bound) do
		for prop, role in pairs(props) do
			inst[prop] = Theme.colors[role]
		end
	end
	for _, fn in pairs(Theme.repaint) do
		safe(fn)
	end
end

local function R(role)
	return { themeRole = role }
end

local function new(className, props, children)
	local inst = Instance.new(className)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		elseif type(v) == "table" and v.themeRole then
			Theme.bind(inst, k, v.themeRole)
		else
			inst[k] = v
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function assign(inst, extra)
	for k, v in pairs(extra or {}) do
		inst[k] = v
	end
	return inst
end

local function corner(radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius) })
end
local function round()
	return new("UICorner", { CornerRadius = UDim.new(1, 0) })
end
local function stroke(role, thickness, transparency, parent)
	return new("UIStroke", {
		Parent = parent,
		Color = R(role),
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end
local function box(parent, extra)
	local f = new("Frame", { Parent = parent, BackgroundTransparency = 1, BorderSizePixel = 0 })
	return assign(f, extra)
end
local function list(padding, extra)
	local layout = new("UIListLayout", { Padding = UDim.new(0, padding), SortOrder = Enum.SortOrder.LayoutOrder })
	return assign(layout, extra)
end
local function padding(left, right, top, bottom)
	return new("UIPadding", {
		PaddingLeft = UDim.new(0, left), PaddingRight = UDim.new(0, right),
		PaddingTop = UDim.new(0, top), PaddingBottom = UDim.new(0, bottom),
	})
end

local FONTS = { black = Enum.Font.GothamBlack, bold = Enum.Font.GothamBold, medium = Enum.Font.GothamMedium }
local function label(parent, text, size, role, weight, extra)
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		TextColor3 = R(role or "Text"),
		Font = FONTS[weight or "medium"],
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.new(1, 0, 0, size + 4),
	})
	assign(l, extra)
	l.Parent = parent
	return l
end

local function fade(points) -- UIGradient só de transparência
	local keys = {}
	for i, p in ipairs(points) do
		keys[i] = NumberSequenceKeypoint.new(p[1], p[2])
	end
	return NumberSequence.new(keys)
end

----------------------------------------------------------------------
-- == 4. ÍCONES E LOGO
----------------------------------------------------------------------
-- Desenho de reserva numa grade 64x64, usado quando um PNG não carrega
local SHAPES = {
	clock = { { "ci", 32, 32, 22 }, { "pl", 32, 19, 32, 32, 43, 32 } },
	ping = { { "pl", 16, 50, 16, 40 }, { "pl", 32, 50, 32, 28 }, { "pl", 48, 50, 48, 14 } },
	spark = { { "pl", 32, 8, 38, 26, 56, 32, 38, 38, 32, 56, 26, 38, 8, 32, 26, 26, 32, 8 } },
	mobile = { { "rc", 18, 6, 28, 52, 7 }, { "dt", 32, 49 } },
	pc = { { "rc", 6, 10, 52, 34, 5 }, { "pl", 32, 44, 32, 54 }, { "pl", 20, 55, 44, 55 } },
	home = { { "pl", 10, 32, 32, 12, 54, 32 }, { "pl", 16, 28, 16, 52, 48, 52, 48, 28 } },
	tasks = { { "rc", 14, 12, 36, 44, 4 }, { "pl", 22, 28, 26, 32, 32, 25 }, { "pl", 22, 44, 42, 44 }, { "pl", 37, 29, 43, 29 } },
	tuning = { { "pl", 10, 18, 54, 18 }, { "pl", 10, 32, 54, 32 }, { "pl", 10, 46, 54, 46 }, { "ci", 40, 18, 6 }, { "ci", 24, 32, 6 }, { "ci", 36, 46, 6 } },
	eye = { { "pl", 8, 32, 20, 20, 32, 17, 44, 20, 56, 32, 44, 44, 32, 47, 20, 44, 8, 32 }, { "ci", 32, 32, 8 } },
	timer = { { "ci", 32, 36, 18 }, { "pl", 32, 36, 32, 25 }, { "pl", 26, 9, 38, 9 }, { "pl", 32, 9, 32, 18 } },
	palette = { { "ci", 32, 32, 22 }, { "dt", 22, 28 }, { "dt", 32, 21 }, { "dt", 42, 28 } },
	settings = { { "ci", 32, 32, 14 }, { "pl", 46, 32, 55, 32 }, { "pl", 32, 46, 32, 55 }, { "pl", 18, 32, 9, 32 }, { "pl", 32, 18, 32, 9 } },
	info = { { "ci", 32, 32, 22 }, { "pl", 32, 30, 32, 44 }, { "dt", 32, 21 } },
	close = { { "pl", 16, 16, 48, 48 }, { "pl", 48, 16, 16, 48 } },
	minimize = { { "pl", 14, 32, 50, 32 } },
	maximize = { { "pl", 10, 24, 10, 10, 24, 10 }, { "pl", 40, 10, 54, 10, 54, 24 }, { "pl", 54, 40, 54, 54, 40, 54 }, { "pl", 24, 54, 10, 54, 10, 40 } },
	notifications = { { "pl", 32, 10, 56, 52, 8, 52, 32, 10 }, { "pl", 32, 24, 32, 38 }, { "dt", 32, 45 } },
	confirm = { { "pl", 14, 33, 27, 46, 50, 20 } },
	search = { { "ci", 27, 27, 16 }, { "pl", 39, 39, 54, 54 } },
	trash = { { "pl", 12, 18, 52, 18 }, { "pl", 24, 18, 24, 10, 40, 10, 40, 18 }, { "pl", 18, 18, 21, 54, 43, 54, 46, 18 } },
	add = { { "pl", 32, 12, 32, 52 }, { "pl", 12, 32, 52, 32 } },
	play = { { "pl", 20, 12, 50, 32, 20, 52, 20, 12 } },
	pause = { { "pl", 23, 12, 23, 52 }, { "pl", 41, 12, 41, 52 } },
	refresh = { { "pl", 50, 24, 42, 14, 28, 12, 16, 20, 12, 34, 18, 46, 30, 52, 44, 50, 52, 42 }, { "pl", 52, 10, 50, 24, 36, 24 } },
	download = { { "pl", 32, 8, 32, 40 }, { "pl", 20, 28, 32, 40, 44, 28 }, { "pl", 12, 44, 12, 54, 52, 54, 52, 44 } },
	upload = { { "pl", 32, 42, 32, 10 }, { "pl", 20, 22, 32, 10, 44, 22 }, { "pl", 12, 44, 12, 54, 52, 54, 52, 44 } },
	location = { { "ci", 32, 26, 16 }, { "pl", 19, 36, 32, 56, 45, 36 } },
	performance = { { "pl", 8, 46, 10, 34, 18, 22, 32, 18, 46, 22, 54, 34, 56, 46 }, { "pl", 32, 44, 44, 28 } },
}

local Icons = { status = {}, boxes = {}, logos = {} }

function Icons.shapes(holder, key, size, role)
	local k = size / 64
	local w = math.max(2, 6 * k)
	local function line(x1, y1, x2, y2)
		local dx, dy = (x2 - x1) * k, (y2 - y1) * k
		new("Frame", {
			Parent = holder, AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.fromOffset((x1 + x2) / 2 * k, (y1 + y2) / 2 * k),
			Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + w, w),
			Rotation = math.deg(math.atan2(dy, dx)),
			BackgroundColor3 = R(role), BorderSizePixel = 0,
		}, { round() })
	end
	for _, sh in ipairs(SHAPES[key] or {}) do
		if sh[1] == "pl" then
			for i = 2, #sh - 3, 2 do
				line(sh[i], sh[i + 1], sh[i + 2], sh[i + 3])
			end
		elseif sh[1] == "ci" then
			local d = math.max(2 * sh[4] * k - w, 2)
			local c = new("Frame", { Parent = holder, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(sh[2] * k, sh[3] * k), Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1 }, { round() })
			stroke(role, w, 0, c)
		elseif sh[1] == "rc" then
			local r = new("Frame", { Parent = holder, Position = UDim2.fromOffset(sh[2] * k + w / 2, sh[3] * k + w / 2), Size = UDim2.fromOffset(math.max(sh[4] * k - w, 2), math.max(sh[5] * k - w, 2)), BackgroundTransparency = 1 }, { corner(math.max(sh[6] * k, 0)) })
			stroke(role, w, 0, r)
		else
			new("Frame", { Parent = holder, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(sh[2] * k, sh[3] * k), Size = UDim2.fromOffset(w * 1.5, w * 1.5), BackgroundColor3 = R(role), BorderSizePixel = 0 }, { round() })
		end
	end
end

function Icons.fill(holder)
	local info = Icons.boxes[holder]
	if not info then
		return
	end
	for _, child in ipairs(holder:GetChildren()) do
		child:Destroy()
	end
	local id = CONFIG.Icons[info.key]
	if id and id ~= "" and Icons.status[id] ~= "falhou" then
		local px = math.floor(info.size * CONFIG.IconScale + 0.5)
		new("ImageLabel", {
			Name = "Image", Parent = holder, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(px, px), BackgroundTransparency = 1, Image = id,
			ImageColor3 = R(info.role), ScaleType = Enum.ScaleType.Fit, ZIndex = holder.ZIndex,
		})
	else
		Icons.shapes(holder, info.key, info.size, info.role)
		for _, child in ipairs(holder:GetChildren()) do
			child.ZIndex = holder.ZIndex
		end
	end
end

function Icons.make(parent, key, size, role, extra)
	local holder = box(parent, { Size = UDim2.fromOffset(size, size) })
	assign(holder, extra)
	Icons.boxes[holder] = { key = key, size = size, role = role or "Text" }
	holder.Destroying:Connect(function()
		Icons.boxes[holder] = nil
	end)
	Icons.fill(holder)
	return holder
end

function Icons.set(holder, key, role)
	local info = Icons.boxes[holder]
	if not info then
		return
	end
	role = role or info.role
	if key and key ~= info.key then
		info.key, info.role = key, role
		Icons.fill(holder)
		return
	end
	info.role = role -- mesmo desenho: só troca a cor, sem recriar nada
	for _, part in ipairs(holder:GetDescendants()) do
		if part:IsA("ImageLabel") then
			Theme.bind(part, "ImageColor3", role)
		elseif part:IsA("UIStroke") then
			Theme.bind(part, "Color", role)
		elseif part:IsA("Frame") and part.BackgroundTransparency < 1 then
			Theme.bind(part, "BackgroundColor3", role)
		end
	end
end

-- Logo: PNG do HorizonHub; se falhar, um planeta com anel desenhado por código
local function logoFallback(frame, size, role)
	local t = math.max(1.5, size * 0.06)
	local planet = new("Frame", { Parent = frame, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size * 0.56, size * 0.56), BackgroundTransparency = 1, ZIndex = frame.ZIndex }, { round() })
	stroke(role, t, 0, planet)
	local ring = new("Frame", { Parent = frame, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size * 0.96, size * 0.28), Rotation = -22, BackgroundTransparency = 1, ZIndex = frame.ZIndex }, { round() })
	stroke(role, t, 0, ring)
end

local function createLogo(parent, size, extra, role)
	role = role or "Text"
	local frame = box(parent, { Size = UDim2.fromOffset(size, size) })
	assign(frame, extra)
	local id = CONFIG.Logo
	if id ~= "" and Icons.status[id] ~= "falhou" then
		local s = CONFIG.LogoShape
		local k = 1 / s.fw
		local img = new("ImageLabel", {
			Parent = frame, AnchorPoint = V2(s.cx, s.cy), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(k, k * s.h / s.w), BackgroundTransparency = 1, Image = id,
			ImageColor3 = R(role), ScaleType = Enum.ScaleType.Stretch, ZIndex = frame.ZIndex,
		})
		Icons.logos[img] = { frame = frame, size = size, role = role }
		img.Destroying:Connect(function()
			Icons.logos[img] = nil
		end)
	else
		logoFallback(frame, size, role)
	end
	return frame
end

-- Emblema provisório da abertura: buraco negro feito só com Frames.
-- Para usar a logo definitiva, preencha CONFIG.IntroLogo; nada mais muda.
local function createEmblem(parent, width, extra)
	local height = width * 0.56
	local frame = box(parent, { Name = "Emblem", Size = UDim2.fromOffset(width, height) })
	assign(frame, extra)
	if CONFIG.IntroLogo ~= "" then
		new("ImageLabel", { Parent = frame, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = CONFIG.IntroLogo, ScaleType = Enum.ScaleType.Fit })
		return frame
	end
	local cx, cy, tilt = width / 2, height / 2, math.rad(-13)
	local cosT, sinT = math.cos(tilt), math.sin(tilt)
	local function gray(v)
		return Color3.fromRGB(v, v, v)
	end
	local function dot(d, color, transparency, z)
		new("Frame", { Parent = frame, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(d, d), BackgroundColor3 = color, BackgroundTransparency = transparency, BorderSizePixel = 0, ZIndex = z }, { round() })
	end
	for i = 0, 5 do -- halo em camadas
		dot(width * (0.46 - i * 0.031), gray(255), 0.965 - i * 0.012, 1)
	end
	dot(width * 0.27, gray(245), 0, 3)
	dot(width * 0.232, gray(0), 0, 4)
	-- disco inclinado: elipses em segmentos (metade de trás atrás do núcleo, metade da frente por cima)
	local rings = { { 0.49, 0.105, 34 }, { 0.43, 0.09, 66 }, { 0.37, 0.074, 112 }, { 0.31, 0.058, 176 }, { 0.255, 0.043, 245 } }
	local SEGMENTS = 44
	for _, r in ipairs(rings) do
		local rx, ry = width * r[1], width * r[2]
		local px, py
		for i = 0, SEGMENTS do
			local a = i / SEGMENTS * math.pi * 2
			local ex, ey = math.cos(a) * rx, math.sin(a) * ry
			local x, y = cx + ex * cosT - ey * sinT, cy + ex * sinT + ey * cosT
			if px then
				local dx, dy = x - px, y - py
				local front = math.sin(a - math.pi / SEGMENTS) > 0
				new("Frame", {
					Parent = frame, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset((x + px) / 2, (y + py) / 2),
					Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1.5, math.max(1.5, width * 0.02)),
					Rotation = math.deg(math.atan2(dy, dx)), BackgroundColor3 = gray(r[3]), BorderSizePixel = 0,
					ZIndex = front and 5 or 2,
				}, { round() })
			end
			px, py = x, y
		end
	end
	return frame
end

-- Estrelas estáticas de tamanhos e brilhos variados
local function starfield(parent, count, z)
	local stars = {}
	for i = 1, count do
		local d = (i % 11 == 0) and 4 or math.random(1, 2)
		local base = 0.2 + math.random() * 0.55
		local star = new("Frame", { Parent = parent, Position = UDim2.fromScale(math.random(), math.random()), Size = UDim2.fromOffset(d, d), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = base, BorderSizePixel = 0, ZIndex = z or 1 }, { round() })
		stars[i] = { frame = star, base = base, speed = 0.6 + math.random() * 1.6, phase = math.random() * 6 }
	end
	return stars
end

-- Carrega as imagens de verdade e troca por desenho as que o Roblox recusar
function Icons.preload(extra)
	local ids, seen, probes = {}, {}, {}
	local function want(id)
		if id and id ~= "" and not seen[id] then
			seen[id] = true
			table.insert(ids, id)
		end
	end
	for _, id in pairs(CONFIG.Icons) do
		want(id)
	end
	want(CONFIG.Logo)
	want(CONFIG.IntroLogo)
	want(extra)
	for i, id in ipairs(ids) do
		probes[i] = new("ImageLabel", { Image = id })
	end
	ContentProvider:PreloadAsync(probes, function(id, status)
		if status == Enum.AssetFetchStatus.Success then
			Icons.status[id] = "ok"
		elseif status == Enum.AssetFetchStatus.Failure then
			Icons.status[id] = "falhou"
		end
	end)
	for _, probe in ipairs(probes) do
		probe:Destroy()
	end
	for holder, info in pairs(Icons.boxes) do
		if Icons.status[CONFIG.Icons[info.key]] == "falhou" then
			Icons.fill(holder)
		end
	end
	local broken = {}
	for img, info in pairs(Icons.logos) do
		if Icons.status[CONFIG.Logo] == "falhou" then
			table.insert(broken, { img, info })
		end
	end
	for _, pair in ipairs(broken) do
		pair[1]:Destroy()
		logoFallback(pair[2].frame, pair[2].size, pair[2].role)
	end
end

----------------------------------------------------------------------
-- == 5. ENTRADA (mouse e toque)
----------------------------------------------------------------------
-- Um único gesto de interface por vez: um segundo dedo não move nem ajusta nada.
local Input = { active = nil }

function Input.track(handle, cb)
	handle.InputBegan:Connect(function(input)
		if Input.active then
			return
		end
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
			return
		end
		if input.UserInputState ~= Enum.UserInputState.Begin then
			return -- dedo que só passou por cima
		end
		local start = input.Position
		local conns = {}
		local gesture = { handle = handle }
		function gesture.finish(cancelled)
			if Input.active ~= gesture then
				return
			end
			Input.active = nil
			for _, c in ipairs(conns) do
				c:Disconnect()
			end
			if cb.ended then
				safe(cb.ended, cancelled)
			end
		end
		Input.active = gesture
		if cb.began then
			safe(cb.began, input)
		end
		table.insert(conns, input.Changed:Connect(function()
			local state = input.UserInputState
			if state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
				gesture.finish(state == Enum.UserInputState.Cancel)
			elseif kind == Enum.UserInputType.Touch and cb.moved then
				safe(cb.moved, input, input.Position - start)
			end
		end))
		if kind == Enum.UserInputType.MouseButton1 then
			table.insert(conns, UserInputService.InputChanged:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseMovement and cb.moved then
					safe(cb.moved, i, i.Position - start)
				end
			end))
		end
		table.insert(conns, UserInputService.InputEnded:Connect(function(i)
			if i == input or (kind == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseButton1) then
				gesture.finish(false)
			end
		end))
	end)
	handle.Destroying:Connect(function()
		if Input.active and Input.active.handle == handle then
			Input.active.finish(true)
		end
	end)
end

function Input.cancel()
	if Input.active then
		Input.active.finish(true)
	end
end
Root:add(UserInputService.WindowFocusReleased:Connect(Input.cancel))

----------------------------------------------------------------------
-- == 6. JANELA
----------------------------------------------------------------------
local gui = new("ScreenGui", { Name = "HorizonHub", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 100 })
gui.Parent = playerGui

local function areaSize()
	local a = gui.AbsoluteSize
	if a.X < 10 or a.Y < 10 then
		local cam = workspace.CurrentCamera
		a = cam and cam.ViewportSize or V2(800, 450)
	end
	return a
end

local function clampToScreen(target)
	local area = areaSize()
	local pos = target.AbsolutePosition - gui.AbsolutePosition
	local size = target.AbsoluteSize
	local maxX, maxY = area.X - size.X, area.Y - size.Y
	local nx = maxX < 0 and maxX / 2 or math.clamp(pos.X, 0, maxX)
	local ny = maxY < 0 and maxY / 2 or math.clamp(pos.Y, 0, maxY)
	if math.abs(nx - pos.X) > 0.5 or math.abs(ny - pos.Y) > 0.5 then
		local p = target.Position
		target.Position = UDim2.new(p.X.Scale, p.X.Offset + nx - pos.X, p.Y.Scale, p.Y.Offset + ny - pos.Y)
	end
end

local function draggable(handle, target, onMoved)
	local state = { moved = false }
	local origin
	Input.track(handle, {
		began = function()
			state.moved = false
			origin = target.Position
		end,
		moved = function(_, delta)
			if delta.Magnitude > 6 then
				state.moved = true
			end
			if state.moved then
				target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + delta.X, origin.Y.Scale, origin.Y.Offset + delta.Y)
				clampToScreen(target)
				if onMoved then
					onMoved()
				end
			end
		end,
	})
	return state
end

-- Resposta visual ao toque: leve recuo e um anel de luz no ponto tocado
local function feedback(button)
	local scale = new("UIScale", { Parent = button })
	button.ClipsDescendants = true
	button.InputBegan:Connect(function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		tween(scale, 0.08, { Scale = 0.975 })
		local conn
		conn = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
				tween(scale, 0.18, { Scale = 1 })
				conn:Disconnect()
			end
		end)
		-- em linhas de altura automática o anel esticaria a linha: nelas fica só o recuo
		if Motion.reduced or button.AutomaticSize ~= Enum.AutomaticSize.None then
			return
		end
		local x = math.clamp((input.Position.X - button.AbsolutePosition.X) / math.max(button.AbsoluteSize.X, 1), 0, 1)
		local y = math.clamp((input.Position.Y - button.AbsolutePosition.Y) / math.max(button.AbsoluteSize.Y, 1), 0, 1)
		local ring = new("Frame", {
			Parent = button, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(0, 0),
			BackgroundColor3 = Theme.colors.Accent, BackgroundTransparency = 0.82, BorderSizePixel = 0,
		}, { round() })
		tween(ring, 0.5, { Size = UDim2.fromOffset(180, 180), BackgroundTransparency = 1 })
		task.delay(0.55, function()
			ring:Destroy()
		end)
	end)
	button.MouseLeave:Connect(function()
		tween(scale, 0.18, { Scale = 1 })
	end)
end

local function hover(button, normal, over)
	button.MouseEnter:Connect(function()
		tween(button, 0.15, { BackgroundColor3 = Theme.colors[over] })
	end)
	button.MouseLeave:Connect(function()
		tween(button, 0.15, { BackgroundColor3 = Theme.colors[normal] })
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			tween(button, 0.15, { BackgroundColor3 = Theme.colors[normal] })
		end
	end)
end

-- Faíscas curtas quando algo é ligado
local function burst(origin)
	if Motion.reduced or not Motion.particles then
		return
	end
	local p = origin.AbsolutePosition + origin.AbsoluteSize / 2 - gui.AbsolutePosition
	for i = 1, 7 do
		local angle = i / 7 * math.pi * 2 + math.random()
		local reach = 16 + math.random() * 14
		local dot = new("Frame", { Parent = gui, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = Theme.colors.Accent, BorderSizePixel = 0, ZIndex = 80 }, { round() })
		tween(dot, 0.45, { Position = UDim2.fromOffset(p.X + math.cos(angle) * reach, p.Y + math.sin(angle) * reach), BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1) }, Enum.EasingStyle.Quad)
		task.delay(0.5, function()
			dot:Destroy()
		end)
	end
end

-- Notificações: topo da tela, longe do joystick e do botão de pulo
local toastArea = box(gui, { Name = "Toasts", AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(300, 10), ZIndex = 90 })
list(6).Parent = toastArea
local toasts, toastOrder = {}, 0

local function notify(text, icon)
	toastOrder = toastOrder + 1
	local slot = box(toastArea, { LayoutOrder = toastOrder, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 90 })
	local card = new("Frame", { Parent = slot, Position = UDim2.fromOffset(0, -14), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = R("Panel"), ZIndex = 90 }, { corner(12) })
	stroke("Accent", 1, 0.6, card)
	Icons.make(card, icon or "confirm", 16, "Text", { Position = UDim2.fromOffset(12, 12), ZIndex = 91 })
	local text_ = label(card, text, 13, "Text", "bold", { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -48, 0, 40), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, ZIndex = 91 })
	padding(0, 0, 10, 10).Parent = text_
	text_.Size = UDim2.new(1, -48, 0, 0)
	tween(card, 0.35, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
	table.insert(toasts, slot)
	while #toasts > 3 do
		table.remove(toasts, 1):Destroy()
	end
	task.delay(2.8, function()
		local index = table.find(toasts, slot)
		if not index then
			return
		end
		tween(card, 0.22, { Position = UDim2.fromOffset(0, -14), BackgroundTransparency = 1 })
		task.wait(Motion.reduced and 0 or 0.24)
		index = table.find(toasts, slot)
		if index then
			table.remove(toasts, index)
			slot:Destroy()
		end
	end)
end

-- Estrutura da janela ------------------------------------------------
local HEADER = 52
local scaler = box(gui, { Name = "Scaler", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(620, 400), Visible = false })
local responsive = new("UIScale", { Parent = scaler })
local holder = box(scaler, { Name = "Holder", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
local pop = new("UIScale", { Parent = holder })

local glow = box(holder, { Name = "Glow", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 6, 1, 6) })
corner(21).Parent = glow
local glowStroke = stroke("Accent", 5, 0.9, glow)

local window = new("Frame", { Name = "Window", Parent = holder, Size = UDim2.fromScale(1, 1), BackgroundColor3 = R("Bg"), BorderSizePixel = 0, Active = true, ClipsDescendants = true, ZIndex = 2 }, { corner(18) })
-- Contorno iluminado como a borda de um planeta: forte num canto, some no outro
local rim = stroke("Accent", 1.4, 0, window)
new("UIGradient", { Parent = rim, Rotation = 40, Transparency = fade({ { 0, 0.05 }, { 0.35, 0.65 }, { 0.7, 0.88 }, { 1, 0.55 } }) })

local header = box(window, { Name = "Header", Size = UDim2.new(1, 0, 0, HEADER), Active = true, ZIndex = 2 })
local sky = box(header, { Name = "Sky", Size = UDim2.fromScale(1, 1), ClipsDescendants = true })
local headerStars = {}
for i = 1, 14 do
	local d = math.random(1, 2)
	local star = { x = math.random(), y = math.random(), depth = 0.3 + math.random() * 0.7 }
	star.frame = new("Frame", { Parent = sky, Position = UDim2.fromScale(star.x, star.y), Size = UDim2.fromOffset(d, d), BackgroundColor3 = R("Accent"), BackgroundTransparency = 0.45, BorderSizePixel = 0 })
	headerStars[i] = star
end
createLogo(header, 28, { Position = UDim2.fromOffset(14, 12), ZIndex = 3 })
local titleLabel = label(header, CONFIG.Name, 17, "Text", "black", { Position = UDim2.fromOffset(50, 0), Size = UDim2.fromOffset(112, HEADER), ZIndex = 3 })
local dockLabel = label(header, "", 12, "Muted", "bold", { Position = UDim2.fromOffset(170, 0), Size = UDim2.new(1, -274, 1, 0), Visible = false, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
local horizonLine = new("Frame", { Parent = header, AnchorPoint = V2(0, 1), Position = UDim2.new(0, 14, 1, 0), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = R("Accent"), BorderSizePixel = 0 })
new("UIGradient", { Parent = horizonLine, Transparency = fade({ { 0, 1 }, { 0.5, 0.35 }, { 1, 1 } }) })

local function headerButton(icon, x)
	local b = new("TextButton", { Parent = header, AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(44, 40), BackgroundColor3 = R("Row"), Text = "", AutoButtonColor = false, ZIndex = 3 }, { corner(10) })
	local image = Icons.make(b, icon, 14, "Text", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4 })
	hover(b, "Row", "Hover")
	feedback(b)
	return b, image
end
local closeButton = headerButton("close", -8)
local dockButton, dockIcon = headerButton("minimize", -56)

local sidebar = box(window, { Name = "Sidebar", Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(0, 160, 1, -HEADER), ZIndex = 2 })
local nav = new("ScrollingFrame", { Name = "Nav", Parent = sidebar, Size = UDim2.new(1, 0, 1, -4), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y }, { list(4), padding(8, 8, 8, 4) })

-- Avatar do jogador atual no topo (só aparece se a miniatura carregar e houver espaço)
local headerAvatar = new("ImageLabel", { Name = "UserAvatar", Parent = header, AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -108, 0.5, 0), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = R("Hover"), BorderSizePixel = 0, Visible = false, ZIndex = 3 }, { round() })
local Avatar = { headReady = false, body = nil, bodyWatchers = {} }
task.spawn(function()
	local ok, image, ready = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	end)
	if ok and ready and headerAvatar.Parent then
		headerAvatar.Image = image
		Avatar.headReady = true
		if Avatar.onHead then
			Avatar.onHead()
		end
	end
end)
task.spawn(function()
	local ok, image, ready = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size420x420)
	end)
	if ok and ready then
		Avatar.body = image
		for _, fn in ipairs(Avatar.bodyWatchers) do
			safe(fn)
		end
	end
end)

local content = new("Frame", { Name = "Content", Parent = window, Position = UDim2.fromOffset(160, HEADER + 6), Size = UDim2.new(1, -168, 1, -(HEADER + 14)), BackgroundColor3 = R("Panel"), BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2 }, { corner(14) })
local pagesHolder = box(content, { Name = "Pages", Size = UDim2.fromScale(1, 1), ClipsDescendants = true })

-- Busca (no cabeçalho em telas largas; no topo do conteúdo em telas estreitas)
local search = new("Frame", { Name = "Search", Parent = header, BackgroundColor3 = R("Input"), BorderSizePixel = 0, ZIndex = 3 }, { corner(10) })
stroke("Border", 1, 0.3, search)
Icons.make(search, "search", 13, "Muted", { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), ZIndex = 4 })
local searchBox = new("TextBox", { Parent = search, Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -72, 1, 0), BackgroundTransparency = 1, Text = "", PlaceholderText = "Buscar", PlaceholderColor3 = R("Muted"), TextColor3 = R("Text"), Font = Enum.Font.GothamMedium, TextSize = 13, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 })
local clearSearch = new("TextButton", { Parent = search, AnchorPoint = V2(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(38, 36), BackgroundTransparency = 1, Text = "", Visible = false, ZIndex = 5 })
Icons.make(clearSearch, "close", 10, "Muted", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 6 })
clearSearch.Activated:Connect(function()
	searchBox.Text = ""
end)

-- Cortina usada para o conteúdo surgir suavemente ao abrir
local veil = new("Frame", { Name = "Veil", Parent = window, Size = UDim2.fromScale(1, 1), BackgroundColor3 = R("Bg"), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 50 }, { corner(18) })

-- Páginas e navegação -------------------------------------------------
local Pages = { byId = {}, order = {}, current = nil }

local function hasMatch(container, q)
	for _, child in ipairs(container:GetChildren()) do
		local key = child:GetAttribute("Search")
		if key and string.find(key, q, 1, true) then
			return true
		end
		if child:GetAttribute("Container") and hasMatch(child, q) then
			return true
		end
	end
	return false
end

-- Mostra só o que combina; grupos recolhidos abrem durante a busca
local function filter(container, q)
	local any = false
	for _, child in ipairs(container:GetChildren()) do
		local key = child:GetAttribute("Search")
		if key then
			local show = q == "" or string.find(key, q, 1, true) ~= nil
			child.Visible = show
			any = any or show
		elseif child:GetAttribute("Static") then
			child.Visible = q == ""
		elseif child:GetAttribute("Container") then
			local found = filter(child, q)
			if child:GetAttribute("Body") then
				child.Visible = (q ~= "" and found) or (q == "" and child:GetAttribute("Expanded") == true)
			elseif child:GetAttribute("Group") then
				child.Visible = q == "" or found
			end
			any = any or found
		end
	end
	return any
end

local searchHints = box(content, { Name = "Hints", Position = UDim2.fromOffset(12, 56), Size = UDim2.new(1, -24, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 6 })
list(6).Parent = searchHints

local function applySearch()
	local page = Pages.current and Pages.byId[Pages.current]
	if not page then
		return
	end
	local q = fold(trim(searchBox.Text))
	clearSearch.Visible = q ~= ""
	local found = filter(page.frame, q)
	for _, child in ipairs(searchHints:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	searchHints.Visible = q ~= "" and not found
	if not searchHints.Visible then
		return
	end
	label(searchHints, "Nada nesta página.", 13, "Muted", "medium", { LayoutOrder = 0, TextXAlignment = Enum.TextXAlignment.Center })
	for i, id in ipairs(Pages.order) do
		local other = Pages.byId[id]
		if id ~= Pages.current and other.button.Visible and hasMatch(other.frame, q) then
			local b = new("TextButton", { Parent = searchHints, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = R("Row"), Text = "Ver em " .. other.title, TextColor3 = R("Text"), Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false, ZIndex = 6 }, { corner(10) })
			b.Activated:Connect(function()
				local text = searchBox.Text
				Pages.select(id)
				searchBox.Text = text
			end)
		end
	end
end
searchBox:GetPropertyChangedSignal("Text"):Connect(applySearch)

local function paintNav(id, instant)
	local page = Pages.byId[id]
	local active = id == Pages.current
	local dur = instant and 0 or 0.2
	tween(page.button, dur, { BackgroundTransparency = active and 0 or 1 })
	page.edge.Transparency = active and 0.35 or 1
	tween(page.bar, dur, { Size = UDim2.fromOffset(3, active and 22 or 0) })
	page.name.TextColor3 = active and Theme.colors.Text or Theme.colors.Sub
	Icons.set(page.icon, nil, active and "Text" or "Muted")
end

function Pages.select(id)
	local page = Pages.byId[id]
	if not page then
		return
	end
	searchBox.Text = ""
	local previous = Pages.current
	Pages.current = id
	for other, p in pairs(Pages.byId) do
		p.frame.Visible = other == id
		paintNav(other)
	end
	if previous ~= id then
		page.frame.Position = UDim2.fromOffset(0, 16)
		tween(page.frame, 0.3, { Position = UDim2.fromOffset(0, 0) })
	end
	searchBox.PlaceholderText = "Buscar em " .. page.title
	dockLabel.Text = page.title
	applySearch()
	if page.onShow then
		safe(page.onShow)
	end
end

function Pages.add(id, title, icon)
	assert(not Pages.byId[id], "página duplicada: " .. id)
	local index = #Pages.order + 1
	local button = new("TextButton", { Name = id, Parent = nav, LayoutOrder = index, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = R("Row"), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, { corner(12) })
	local edge = stroke("Accent", 1.2, 1, button)
	local bar = new("Frame", { Parent = button, AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0), Size = UDim2.fromOffset(3, 0), BackgroundColor3 = R("Accent"), BorderSizePixel = 0 }, { round() })
	local image = Icons.make(button, icon, 17, "Muted", { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
	local name = label(button, title, 13, "Sub", "bold", { Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -44, 1, 0) })
	feedback(button)
	local frame = new("ScrollingFrame", { Name = id, Parent = pagesHolder, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = R("Muted"), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false }, { list(8), padding(10, 12, 10, 14) })
	Pages.byId[id] = { id = id, title = title, frame = frame, button = button, edge = edge, bar = bar, icon = image, name = name }
	Pages.order[index] = id
	button.Activated:Connect(function()
		Pages.select(id)
	end)
	Theme.onRepaint(button, function()
		paintNav(id, true)
	end)
	return frame
end

function Pages.show(id, visible)
	local page = Pages.byId[id]
	if page then
		page.button.Visible = visible
		if not visible and Pages.current == id then
			Pages.select("home")
		end
	end
end

----------------------------------------------------------------------
-- == 7. COMPONENTES
----------------------------------------------------------------------
local UI = {}

local function nextOrder(parent)
	local n = (parent:GetAttribute("Order") or 0) + 1
	parent:SetAttribute("Order", n)
	return n
end

-- Registra o texto pesquisável (inclui o nome da seção)
local function searchable(inst, parent, text)
	inst:SetAttribute("Search", fold(text .. " " .. (parent:GetAttribute("Section") or "")))
end

local function card(parent, height, className)
	local props = { Parent = parent, LayoutOrder = nextOrder(parent), Size = UDim2.new(1, 0, 0, height or 56), BackgroundColor3 = R("Row"), BorderSizePixel = 0 }
	if className == "TextButton" then
		props.Text, props.AutoButtonColor = "", false
	end
	local row = new(className or "Frame", props, { corner(12) })
	local edge = stroke("Border", 1, 0.45, row)
	return row, edge
end

-- Nome e descrição com quebra de linha; "reserve" é o espaço do controle à direita
local function rowText(row, name, desc, reserve)
	row.AutomaticSize = Enum.AutomaticSize.Y
	local column = box(row, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -reserve, 0, 56), AutomaticSize = Enum.AutomaticSize.Y })
	list(2, { VerticalAlignment = Enum.VerticalAlignment.Center }).Parent = column
	padding(0, 0, 10, 10).Parent = column
	local function line(text, size, role, weight, order)
		return label(column, text, size, role, weight, { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true })
	end
	local nameLabel = line(name, 14, "Text", "bold", 1)
	local descLabel = desc and line(desc, 12, "Muted", "medium", 2) or nil
	return nameLabel, descLabel
end

function UI.section(page, title)
	page:SetAttribute("Section", title)
	local holder_ = box(page, { LayoutOrder = nextOrder(page), Size = UDim2.new(1, 0, 0, 28) })
	label(holder_, title, 13, "Sub", "black", { Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -4, 0, 18) })
	searchable(holder_, page, title)
	return holder_
end

function UI.text(page, text)
	local l = label(page, text, 12, "Sub", "medium", { LayoutOrder = nextOrder(page), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	l:SetAttribute("Static", true)
	return l
end

local function textButton(parent, text, extra)
	local b = new("TextButton", { Parent = parent, BackgroundColor3 = R("Hover"), Text = text, TextColor3 = R("Text"), Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false, BorderSizePixel = 0 }, { corner(10) })
	stroke("Accent", 1, 0.72, b)
	assign(b, extra)
	hover(b, "Hover", "Off")
	feedback(b)
	return b
end

function UI.button(page, o) -- name, desc, action, icon, run
	local row = card(page)
	rowText(row, o.name, o.desc, 148)
	local b = textButton(row, o.action or "Executar", { AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(116, 40), TextTruncate = Enum.TextTruncate.AtEnd })
	if o.icon then
		padding(20, 0, 0, 0).Parent = b
		Icons.make(b, o.icon, 13, "Text", { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, -11, 0.5, 0), ZIndex = 3 })
	end
	b.Activated:Connect(function()
		if o.run then
			safe(o.run, b)
		end
	end)
	searchable(row, page, o.name .. " " .. (o.desc or ""))
	return b, row
end

-- Interruptor. O desenho sempre vem de o.get(): mostra o estado real, não o que foi pedido.
function UI.toggle(page, o) -- name, desc, get, set, available
	local row, edge = card(page, 56, "TextButton")
	local _, descLabel = rowText(row, o.name, o.desc or (o.available and "") or nil, 84)
	local track = new("Frame", { Parent = row, AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(46, 26), BackgroundColor3 = R("Off"), BorderSizePixel = 0 }, { round() })
	local knob = new("Frame", { Parent = track, Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = R("Muted"), BorderSizePixel = 0 }, { round() })
	local function paint(animate)
		local on = o.get() == true
		local ok, reason = true, nil
		if o.available then
			ok, reason = o.available()
		end
		local dur = animate and 0.2 or 0
		tween(track, dur, { BackgroundColor3 = on and Theme.colors.Accent or Theme.colors.Off })
		tween(knob, dur, { Position = UDim2.fromOffset(on and 23 or 3, 3), BackgroundColor3 = on and Theme.colors.OnAccent or Theme.colors.Muted })
		edge.Color = on and Theme.colors.Accent or Theme.colors.Border
		edge.Transparency = on and 0.3 or 0.45
		track.BackgroundTransparency = ok and 0 or 0.6
		knob.BackgroundTransparency = ok and 0 or 0.4
		if descLabel then
			descLabel.Text = ok and (o.desc or "") or ("Indisponível: " .. tostring(reason))
		end
	end
	row.Activated:Connect(function()
		o.set(not (o.get() == true))
		paint(true)
		if o.get() == true then
			burst(track)
		end
	end)
	hover(row, "Row", "Hover")
	feedback(row)
	Theme.onRepaint(row, paint)
	paint(false)
	searchable(row, page, o.name .. " " .. (o.desc or ""))
	return row, paint
end

local function findScroller(inst)
	while inst and not inst:IsA("ScrollingFrame") do
		inst = inst.Parent
	end
	return inst
end

function UI.slider(page, o) -- name, min, max, step, suffix, get, set
	local row = card(page, 68)
	label(row, o.name, 14, "Text", "bold", { Position = UDim2.fromOffset(14, 9), Size = UDim2.new(1, -108, 0, 18) })
	local valueLabel = label(row, "", 13, "Text", "black", { AnchorPoint = V2(1, 0), Position = UDim2.new(1, -14, 0, 9), Size = UDim2.fromOffset(84, 18), TextXAlignment = Enum.TextXAlignment.Right })
	local track = new("Frame", { Parent = row, Position = UDim2.fromOffset(16, 46), Size = UDim2.new(1, -32, 0, 6), BackgroundColor3 = R("Off"), BorderSizePixel = 0 }, { round() })
	local fill = new("Frame", { Parent = track, Size = UDim2.fromScale(0, 1), BackgroundColor3 = R("Accent"), BorderSizePixel = 0 }, { round() })
	local knob = new("Frame", { Parent = track, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = R("Accent"), BorderSizePixel = 0, ZIndex = 3 }, { round() })
	stroke("Bg", 3, 0, knob)
	local hit = new("TextButton", { Parent = row, Position = UDim2.fromOffset(6, 26), Size = UDim2.new(1, -12, 0, 42), BackgroundTransparency = 1, Text = "", ZIndex = 4 })
	local step = o.step or 1
	local preview -- controles "deferred" só aplicam ao soltar (ex.: tamanho da interface)

	local function paint()
		local v = preview or o.get()
		local a = math.clamp((v - o.min) / (o.max - o.min), 0, 1)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.fromScale(a, 0.5)
		valueLabel.Text = tostring(math.floor(v + 0.5)) .. (o.suffix or "")
	end
	local function fromX(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = o.min + math.floor((o.max - o.min) * a / step + 0.5) * step
		v = math.clamp(v, o.min, o.max)
		if o.deferred then
			preview = v
		else
			o.set(v)
		end
		paint()
	end

	local scroller = findScroller(page)
	local axis, start, canvas
	local function grab()
		axis = "x"
		scroller.ScrollingEnabled = false
		tween(knob, 0.1, { Size = UDim2.fromOffset(23, 23) })
	end
	Input.track(hit, {
		began = function(input)
			axis, start, canvas = nil, input.Position, scroller.CanvasPosition
			if input.UserInputType ~= Enum.UserInputType.Touch then
				grab()
				fromX(input.Position.X)
			end
		end,
		moved = function(input, delta)
			if not axis then
				if math.abs(delta.X) > 8 and math.abs(delta.X) > math.abs(delta.Y) * 1.2 then
					grab()
				elseif math.abs(delta.Y) > 8 then
					axis = "y" -- é rolagem da página
				end
			end
			if axis == "x" then
				fromX(input.Position.X)
			end
		end,
		ended = function(cancelled)
			-- toque curto: só vale se a página não rolou
			if not axis and not cancelled and start and (scroller.CanvasPosition - canvas).Magnitude < 2 then
				fromX(start.X)
			end
			start = nil
			scroller.ScrollingEnabled = true
			if preview then
				local v = preview
				preview = nil
				o.set(v)
				paint()
			end
			tween(knob, 0.15, { Size = UDim2.fromOffset(18, 18) })
		end,
	})
	Theme.onRepaint(row, paint)
	paint()
	searchable(row, page, o.name)
	return row, paint
end

local function textBox(parent, placeholder, extra)
	local b = new("TextBox", { Parent = parent, BackgroundColor3 = R("Input"), Text = "", PlaceholderText = placeholder or "", PlaceholderColor3 = R("Muted"), TextColor3 = R("Text"), Font = Enum.Font.GothamMedium, TextSize = 13, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0 }, { corner(10), padding(10, 8, 4, 4) })
	stroke("Border", 1, 0.3, b)
	assign(b, extra)
	return b
end

function UI.field(page, o) -- name, placeholder, multi, maxLen, get, set
	local row = card(page, o.multi and 112 or 70)
	label(row, o.name, 13, "Text", "bold", { Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -28, 0, 18) })
	local input = textBox(row, o.placeholder, { Position = UDim2.fromOffset(8, 28), Size = UDim2.new(1, -16, 1, -34), MultiLine = o.multi == true, TextWrapped = true, TextYAlignment = o.multi and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center })
	local function paint()
		input.Text = o.get()
	end
	input.FocusLost:Connect(function()
		o.set(string.sub(input.Text, 1, o.maxLen or 200))
		paint()
	end)
	paint()
	searchable(row, page, o.name)
	return row, paint
end

-- Seletor de opções lado a lado
function UI.choice(page, o) -- name, options {{value, label}}, get, set
	local row = card(page, 80)
	label(row, o.name, 13, "Text", "bold", { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 18) })
	local line = box(row, { Position = UDim2.fromOffset(8, 30), Size = UDim2.new(1, -16, 0, 42) })
	list(6, { FillDirection = Enum.FillDirection.Horizontal }).Parent = line
	local count = #o.options
	local marks = {}
	local function paint()
		for value, pair in pairs(marks) do
			local on = o.get() == value
			pair.button.BackgroundColor3 = on and Theme.colors.Accent or Theme.colors.Hover
			pair.button.TextColor3 = on and Theme.colors.OnAccent or Theme.colors.Text
		end
	end
	for i, option in ipairs(o.options) do
		local b = new("TextButton", { Parent = line, LayoutOrder = i, Size = UDim2.new(1 / count, -6 * (count - 1) / count, 1, 0), BackgroundColor3 = R("Hover"), Text = option[2], TextColor3 = R("Text"), Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false, BorderSizePixel = 0 }, { corner(10) })
		feedback(b)
		b.Activated:Connect(function()
			o.set(option[1])
			paint()
		end)
		marks[option[1]] = { button = b }
	end
	Theme.onRepaint(row, paint)
	paint()
	searchable(row, page, o.name)
	return row, paint
end

-- Lista marcável e recolhível. def: title, hint, categories; data: read(), write(novaLista)
function UI.list(page, def, data)
	local MAX_ITEMS, MAX_LEN = 40, 80
	local group = box(page, { LayoutOrder = nextOrder(page), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	list(6).Parent = group
	group:SetAttribute("Container", true)
	group:SetAttribute("Group", true)

	local head = card(group, 48, "TextButton")
	label(head, def.title, 14, "Text", "bold", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -118, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
	local summary = label(head, "", 12, "Muted", "medium", { AnchorPoint = V2(1, 0), Position = UDim2.new(1, -36, 0, 0), Size = UDim2.new(0, 64, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })
	local sign = label(head, "+", 18, "Text", "bold", { AnchorPoint = V2(1, 0), Position = UDim2.new(1, -12, 0, 0), Size = UDim2.new(0, 18, 1, 0), TextXAlignment = Enum.TextXAlignment.Center })
	feedback(head)

	local body = box(group, { LayoutOrder = nextOrder(group), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false })
	list(6).Parent = body
	body:SetAttribute("Container", true)
	body:SetAttribute("Body", true)
	body:SetAttribute("Section", def.title)
	body:SetAttribute("Expanded", false)
	head.Activated:Connect(function()
		local open = not body:GetAttribute("Expanded")
		body:SetAttribute("Expanded", open)
		body.Visible = open
		sign.Text = open and "–" or "+"
	end)

	local addRow = box(body, { LayoutOrder = nextOrder(body), Size = UDim2.new(1, 0, 0, 42) })
	addRow:SetAttribute("Static", true)
	local category = 1
	local left = 0
	if def.categories then
		left = 88
		local cat = textButton(addRow, def.categories[1], { Size = UDim2.fromOffset(82, 42), TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd })
		cat.Activated:Connect(function()
			category = category % #def.categories + 1
			cat.Text = def.categories[category]
		end)
	end
	local input = textBox(addRow, def.hint, { Position = UDim2.fromOffset(left, 0), Size = UDim2.new(1, -(left + 50), 1, 0) })
	local addButton = textButton(addRow, "", { AnchorPoint = V2(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(44, 42) })
	Icons.make(addButton, "add", 14, "Text", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 3 })

	local items = box(body, { LayoutOrder = nextOrder(body), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	list(6).Parent = items
	items:SetAttribute("Container", true)

	local function copy()
		local out = {}
		for i, it in ipairs(data.read()) do
			out[i] = { t = it.t, d = it.d, c = it.c }
		end
		return out
	end

	local function render()
		for _, child in ipairs(items:GetChildren()) do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
		local current, done = data.read(), 0
		for i, it in ipairs(current) do
			if it.d then
				done = done + 1
			end
			local row = new("Frame", { Parent = items, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = R("Row"), BorderSizePixel = 0 }, { corner(10) })
			local check = new("TextButton", { Parent = row, Position = UDim2.fromOffset(2, 1), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = "" })
			local mark = new("Frame", { Parent = check, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = R(it.d and "Accent" or "Input"), BorderSizePixel = 0 }, { corner(7) })
			stroke("Muted", 1, 0.3, mark)
			if it.d then
				Icons.make(mark, "confirm", 12, "OnAccent", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			end
			check.Activated:Connect(function()
				local nextList = copy()
				nextList[i].d = not nextList[i].d
				data.write(nextList)
			end)
			local category_ = def.categories and (def.categories[it.c or 1] or def.categories[1])
			label(row, it.t, 13, it.d and "Muted" or "Text", "medium", { Position = UDim2.fromOffset(48, category_ and 6 or 0), Size = UDim2.new(1, -96, 0, category_ and 18 or 46), TextTruncate = Enum.TextTruncate.AtEnd })
			if category_ then
				label(row, category_, 11, "Muted", "medium", { Position = UDim2.fromOffset(48, 25), Size = UDim2.new(1, -96, 0, 14) })
			end
			local remove = new("TextButton", { Parent = row, AnchorPoint = V2(1, 0), Position = UDim2.new(1, -2, 0, 1), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = "" })
			Icons.make(remove, "trash", 13, "Muted", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			remove.Activated:Connect(function()
				local nextList = copy()
				table.remove(nextList, i)
				data.write(nextList)
			end)
			searchable(row, body, it.t .. " " .. (category_ or ""))
		end
		summary.Text = #current == 0 and "vazia" or (done .. " de " .. #current)
		applySearch()
	end

	local function add()
		local text = string.sub(trim(input.Text), 1, MAX_LEN)
		local nextList = copy()
		if text == "" then
			notify("Digite o texto antes de adicionar", "notifications")
		elseif #nextList >= MAX_ITEMS then
			notify("Limite de " .. MAX_ITEMS .. " itens nesta lista", "notifications")
		else
			table.insert(nextList, { t = text, d = false, c = def.categories and category or nil })
			input.Text = ""
			data.write(nextList)
		end
	end
	addButton.Activated:Connect(add)
	input.FocusLost:Connect(function(enter)
		if enter then
			add()
		end
	end)

	local clear = textButton(body, "Remover marcados", { LayoutOrder = nextOrder(body), Size = UDim2.new(1, 0, 0, 40) })
	clear:SetAttribute("Static", true)
	clear.Activated:Connect(function()
		local kept = {}
		for _, it in ipairs(copy()) do
			if not it.d then
				table.insert(kept, it)
			end
		end
		data.write(kept)
	end)
	render()
	return render
end

----------------------------------------------------------------------
-- == 8. AJUSTES, RECURSOS E SERVIDOR
----------------------------------------------------------------------
local Settings = { defs = {}, order = {} }

-- def: default, min, max, maxLen, clean(v), apply(v) -> valor real, persist
function Settings.define(key, def)
	def.value, def.type, def.watchers = def.default, type(def.default), {}
	Settings.defs[key] = def
	table.insert(Settings.order, key)
end
function Settings.get(key)
	return Settings.defs[key].value
end
function Settings.watch(key, fn)
	table.insert(Settings.defs[key].watchers, fn)
end
function Settings.set(key, value, source)
	local d = Settings.defs[key]
	if not d or type(value) ~= d.type then
		return false
	end
	if d.type == "number" then
		if value ~= value then
			return false
		end
		value = math.clamp(value, d.min or -math.huge, d.max or math.huge)
	elseif d.type == "string" then
		value = string.sub(value, 1, d.maxLen or 20000)
	end
	if d.clean then
		value = d.clean(value)
	end
	d.value = value
	if d.apply then
		local ok, actual = pcall(d.apply, value)
		if not ok then
			warn("[HorizonHub] ajuste " .. key .. ": " .. tostring(actual))
		elseif type(actual) == d.type then
			d.value = actual
		end
	end
	for _, fn in ipairs(d.watchers) do
		safe(fn)
	end
	if source ~= "load" and d.persist ~= false and Settings.onChange then
		Settings.onChange()
	end
	return true
end
function Settings.export()
	local out = {}
	for _, key in ipairs(Settings.order) do
		if Settings.defs[key].persist ~= false then
			out[key] = Settings.get(key)
		end
	end
	return out
end
function Settings.import(data, source)
	local applied, ignored = 0, 0
	for key, value in pairs(data) do
		local d = Settings.defs[key]
		if d and d.persist ~= false and Settings.set(key, value, source) then
			applied = applied + 1
		else
			ignored = ignored + 1
		end
	end
	return applied, ignored
end

local function encodeList(items)
	if #items == 0 then
		return "[]"
	end
	return HttpService:JSONEncode(items)
end
local function decodeList(text, categories)
	local ok, raw = pcall(function()
		return HttpService:JSONDecode(text)
	end)
	local clean = {}
	if ok and type(raw) == "table" then
		for _, it in ipairs(raw) do
			if type(it) == "table" and type(it.t) == "string" and #clean < 40 then
				local c = tonumber(it.c) or 1
				if not categories or c < 1 or c > #categories or c % 1 ~= 0 then
					c = categories and 1 or nil
				end
				table.insert(clean, { t = string.sub(it.t, 1, 80), d = it.d == true, c = c })
			end
		end
	end
	return clean
end

local Server = { status = "procurando", perms = {}, points = {}, players = {}, canSave = false }

local Features = { list = {}, byId = {} }

function Features.register(def)
	assert(type(def) == "table" and type(def.id) == "string" and def.id ~= "", "recurso precisa de id")
	assert(not Features.byId[def.id], "recurso duplicado: " .. def.id)
	def.name = def.name or def.id
	def.enabled, def.maid, def.painters, def.rows = false, Janitor.new(), {}, {}
	Features.byId[def.id] = def
	table.insert(Features.list, def)
	return def
end

function Features.available(def)
	if def.permission and not Server.perms[def.permission] then
		return false, "sem permissão do servidor"
	end
	if def.universeIds and not table.find(def.universeIds, game.GameId) then
		return false, "feito para outra experiência"
	end
	if def.requires then
		local ok, yes, reason = pcall(def.requires)
		if not ok then
			return false, "erro ao verificar"
		elseif not yes then
			return false, reason or "requisito não atendido"
		end
	end
	return true
end

local function repaintFeature(def)
	for _, paint in ipairs(def.painters) do
		safe(paint)
	end
end

function Features.set(id, on)
	local def = Features.byId[id]
	if not def then
		return false
	end
	on = on == true
	if on ~= def.enabled then
		if on then
			local ok, reason = Features.available(def)
			if not ok then
				notify(def.name .. ": " .. reason, "notifications")
			else
				local done, err = pcall(def.enable or function() end, def.maid)
				if done then
					def.enabled = true
				else
					def.maid:clean()
					if def.disable then
						safe(def.disable)
					end
					Log.last = def.id .. ": " .. tostring(err)
					warn("[HorizonHub] " .. Log.last)
					notify(def.name .. ": não foi possível ativar", "close")
				end
			end
		else
			def.enabled = false
			if def.disable then
				safe(def.disable)
			end
			def.maid:clean() -- desconecta e restaura tudo o que o recurso criou
		end
	end
	repaintFeature(def)
	return def.enabled
end

function Features.unregister(id)
	local def = Features.byId[id]
	if not def then
		return
	end
	Features.set(id, false)
	def.painters = {}
	for _, row in ipairs(def.rows) do
		row:Destroy()
	end
	Features.byId[id] = nil
	table.remove(Features.list, table.find(Features.list, def))
end

function Features.disableAll(group)
	for _, def in ipairs(Features.list) do
		if def.enabled and (not group or def.group == group) then
			Features.set(def.id, false)
		end
	end
end

local function featureToggle(page, id)
	local def = Features.byId[id]
	local row, paint = UI.toggle(page, {
		name = def.name,
		desc = def.desc,
		get = function()
			return def.enabled
		end,
		set = function(v)
			if def.setting then
				Settings.set(def.setting, v)
			else
				Features.set(id, v)
			end
		end,
		available = function()
			return Features.available(def)
		end,
	})
	table.insert(def.painters, function()
		paint(true)
	end)
	table.insert(def.rows, row)
	return row
end

-- Servidor ------------------------------------------------------------
function Server.invoke(action, arg)
	local remote = Server.remote
	if not remote then
		return nil, "servidor não encontrado"
	end
	local ok, res, finished = withTimeout(6, function()
		return remote:InvokeServer(action, arg)
	end)
	if not finished then
		return nil, "o servidor não respondeu"
	end
	if not ok or type(res) ~= "table" then
		return nil, "falha na comunicação"
	end
	return res
end

function Server.session()
	local res = Server.invoke("session")
	if res and res.ok then
		Server.status = "autorizado"
		Server.perms, Server.points, Server.players = res.perms or {}, res.points or {}, res.players or {}
	else
		Server.status = res and "negado" or "erro"
		Server.perms, Server.points, Server.players = {}, {}, {}
		Features.disableAll("test")
	end
	if Server.onSession then
		safe(Server.onSession)
	end
end

function Server.connect(seconds)
	local remote = ReplicatedStorage:WaitForChild("HorizonRemote", seconds)
	if not (remote and remote:IsA("RemoteFunction")) then
		Server.status = "ausente"
		if Server.onSession then
			safe(Server.onSession)
		end
		return
	end
	Server.remote = remote
	Server.session()
	local res = Server.invoke("load")
	if res and res.ok then
		-- só permite salvar depois de ler com sucesso, para não apagar o que já existe
		if type(res.data) == "string" and res.data ~= "" then
			local ok, data = pcall(function()
				return HttpService:JSONDecode(res.data)
			end)
			if ok and type(data) == "table" then
				Settings.import(data, "load")
			end
		end
		Server.canSave = true
	end
end

local savePending = false
function Settings.onChange()
	if not Server.canSave or savePending then
		return
	end
	savePending = true
	task.delay(3, function()
		savePending = false
		local res = Server.invoke("save", HttpService:JSONEncode(Settings.export()))
		Server.saveError = not (res and res.ok) and tostring(res and res.err or "sem resposta") or nil
	end)
end

----------------------------------------------------------------------
-- == 9. RECURSOS
----------------------------------------------------------------------
local function body()
	local char = player.Character
	return char, char and char:FindFirstChildOfClass("Humanoid"), char and char:FindFirstChild("HumanoidRootPart")
end

local function rayAhead()
	local char, _, root = body()
	if not root then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	return workspace:Raycast(root.Position, root.CFrame.LookVector * 60, params)
end

-- Indicadores flutuantes (FPS e relógio), no canto superior direito
local hud = box(gui, { Name = "HUD", AnchorPoint = V2(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(220, 32), ZIndex = 5 })
list(6, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right }).Parent = hud
local function hudPill(maid, name, order, icon, text, width)
	local pill = maid:add(new("Frame", { Name = name, Parent = hud, LayoutOrder = order, Size = UDim2.fromOffset(width, 30), BackgroundColor3 = R("Bg"), BackgroundTransparency = 0.08, BorderSizePixel = 0 }, { corner(10) }))
	stroke("Border", 1, 0.2, pill)
	Icons.make(pill, icon, 13, "Sub", { AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 9, 0.5, 0) })
	return label(pill, text, 13, "Text", "bold", { Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -34, 1, 0) })
end

-- Um único medidor de quadros, ligado só enquanto alguém usa
local Perf = { users = {}, fps = 0 }
function Perf.need(name, callback)
	Perf.users[name] = callback
	local any = next(Perf.users) ~= nil
	if any and not Perf.conn then
		local frames, elapsed = 0, 0
		Perf.conn = RunService.Heartbeat:Connect(function(dt)
			frames, elapsed = frames + 1, elapsed + dt
			if elapsed >= 0.5 then
				Perf.fps = math.floor(frames / elapsed + 0.5)
				frames, elapsed = 0, 0
				for _, fn in pairs(Perf.users) do
					safe(fn)
				end
			end
		end)
	elseif not any and Perf.conn then
		Perf.conn:Disconnect()
		Perf.conn = nil
	end
end
local function getPing()
	local ok, v = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and v then
		return math.floor(v)
	end
	return math.floor(player:GetNetworkPing() * 2000)
end

Features.register({
	id = "fps", name = "Mostrar FPS na tela", desc = "Desligado por padrão.", setting = "showfps",
	enable = function(maid)
		local pill = hudPill(maid, "FPS", 1, "performance", "-- FPS", 90)
		maid:add(function()
			Perf.need("hud", nil)
		end)
		Perf.need("hud", function()
			pill.Text = Perf.fps .. " FPS"
		end)
	end,
})

Features.register({
	id = "clock", name = "Relógio flutuante", desc = "Hora do seu aparelho no canto da tela.", setting = "mod_clock",
	enable = function(maid)
		local pill = hudPill(maid, "Clock", 2, "clock", os.date("%H:%M"), 80)
		maid:add(task.spawn(function()
			while true do
				task.wait(1)
				pill.Text = os.date("%H:%M")
			end
		end))
	end,
})

-- Trilha cósmica: só visual, só na sua tela, sem imagens externas
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function range(...)
	local keys = {}
	for _, p in ipairs({ ... }) do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(keys)
end

local function spawnPlanet(folder, position)
	local dark = math.random() < 0.5
	local d = 0.25 + math.random() * 0.25
	local function piece(shape, size, color, material, cframe, transparency)
		return new("Part", {
			Shape = shape, Size = size, Color = color, Material = material, CFrame = cframe, Transparency = transparency,
			Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Parent = folder,
		})
	end
	local cf = CFrame.new(position)
	local color = dark and Color3.fromRGB(14, 14, 18) or Color3.fromRGB(190, 190, 198)
	local planet = piece(Enum.PartType.Ball, Vector3.new(d, d, d), color, Enum.Material.SmoothPlastic, cf, 0)
	local parts = { planet }
	if math.random() < 0.6 then -- anel fino
		local tilt = cf * CFrame.Angles(math.rad(math.random(-25, 25)), 0, math.rad(90 + math.random(-20, 20)))
		parts[2] = piece(Enum.PartType.Cylinder, Vector3.new(0.02, d * 1.9, d * 1.9), Color3.fromRGB(225, 225, 232), Enum.Material.Neon, tilt, 0.65)
	end
	local rise = Vector3.new(0, 0.8, 0)
	for _, p in ipairs(parts) do
		TweenService:Create(p, TweenInfo.new(1.3, Enum.EasingStyle.Sine), { Size = p.Size * 0.1, Transparency = 1, CFrame = p.CFrame + rise }):Play()
		task.delay(1.35, function()
			p:Destroy()
		end)
	end
end

Features.register({
	id = "trail", name = "Trilha cósmica", desc = "Poeira estelar e pequenos planetas ao andar. Só você vê.", setting = "move_trail",
	enable = function(maid)
		local rig = maid:add(Instance.new("Folder"))
		rig.Name, rig.Parent = "HorizonCosmos", workspace
		local perCharacter = Janitor.new()
		maid:add(function()
			perCharacter:clean()
		end)
		local emitters, currentRoot = {}, nil
		local light = UserInputService.TouchEnabled and 0.6 or 1 -- menos partículas em telas de toque

		local function attach(root)
			perCharacter:clean()
			emitters, currentRoot = {}, root
			local at = perCharacter:add(new("Attachment", { Name = "HorizonCosmic", Position = Vector3.new(0, -1.4, 0.9), Parent = root }))
			local function emitter(props)
				props.Parent, props.Enabled = at, false
				props.Rate = props.Rate * light
				props.LockedToPart = false
				props.SpreadAngle = Vector2.new(180, 180)
				props.Rotation = NumberRange.new(0, 360)
				table.insert(emitters, perCharacter:add(new("ParticleEmitter", props)))
			end
			-- poeira escura
			emitter({ Texture = SMOKE, Rate = 14, Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(0.3, 1.2), LightEmission = 0, Drag = 2,
				Color = ColorSequence.new(Color3.fromRGB(4, 4, 8)), Size = range({ 0, 0.9 }, { 1, 0.15 }), Transparency = range({ 0, 0.55 }, { 1, 1 }), RotSpeed = NumberRange.new(-40, 40) })
			-- névoa cinza
			emitter({ Texture = SMOKE, Rate = 7, Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(0.2, 0.9), LightEmission = 0.2, Drag = 2,
				Color = ColorSequence.new(Color3.fromRGB(110, 110, 120)), Size = range({ 0, 0.6 }, { 1, 0.1 }), Transparency = range({ 0, 0.72 }, { 1, 1 }) })
			-- pontos luminosos
			emitter({ Texture = SPARK, Rate = 16, Lifetime = NumberRange.new(0.5, 1.4), Speed = NumberRange.new(0.6, 2.4), LightEmission = 1, Drag = 3,
				Color = ColorSequence.new(Color3.new(1, 1, 1)), Size = range({ 0, 0.28 }, { 1, 0 }), Transparency = range({ 0, 0 }, { 0.7, 0.3 }, { 1, 1 }), RotSpeed = NumberRange.new(-90, 90) })
		end

		local wait_, planetClock, moving = 0, 0, false
		maid:add(RunService.Heartbeat:Connect(function(dt)
			wait_, planetClock = wait_ + dt, planetClock + dt
			if wait_ < 0.1 then
				return
			end
			wait_ = 0
			local _, hum, root = body()
			if root and root ~= currentRoot then
				attach(root)
				moving = false
			end
			local v = root and root.AssemblyLinearVelocity
			local now = v ~= nil and hum ~= nil and hum.Health > 0 and (v.X * v.X + v.Z * v.Z) > 4
			if now ~= moving then
				moving = now
				for _, e in ipairs(emitters) do
					e.Enabled = now -- ao parar, o que já saiu desaparece sozinho
				end
			end
			if moving and not Motion.reduced and planetClock > 1.4 / light then
				planetClock = 0
				local offset = Vector3.new(math.random(-18, 18) / 10, math.random(-15, 5) / 10, 2 + math.random())
				spawnPlanet(rig, root.CFrame:PointToWorldSpace(offset))
			end
		end))
	end,
})

-- Testes: exigem permissão do HorizonServer. Cada um guarda o valor original no maid.
local function testFeature(def)
	def.group, def.permission = "test", def.id
	Features.register(def)
end

testFeature({
	id = "speed", name = "Velocidade de teste", reapply = true,
	enable = function(maid)
		local _, hum = body()
		assert(hum, "sem personagem")
		local original = hum.WalkSpeed
		maid:add(function()
			hum.WalkSpeed = original
		end)
		hum.WalkSpeed = Settings.get("test_speed")
	end,
	update = function()
		local _, hum = body()
		if hum then
			hum.WalkSpeed = Settings.get("test_speed")
		end
	end,
})

testFeature({
	id = "jump", name = "Altura do pulo de teste", reapply = true,
	enable = function(maid)
		local _, hum = body()
		assert(hum, "sem personagem")
		local usePower, height = hum.UseJumpPower, hum.JumpHeight
		maid:add(function()
			hum.JumpHeight = height
			hum.UseJumpPower = usePower
		end)
		hum.UseJumpPower = false
		hum.JumpHeight = Settings.get("test_jump")
	end,
	update = function()
		local _, hum = body()
		if hum then
			hum.JumpHeight = Settings.get("test_jump")
		end
	end,
})

testFeature({
	id = "fly", name = "Voo de teste", desc = "Joystick ou WASD movem. Subir e Descer (ou Espaço e Q).", reapply = true,
	enable = function(maid)
		local _, hum, root = body()
		assert(hum and root, "sem personagem")
		local attach = maid:add(new("Attachment", { Parent = root, Name = "HorizonFly" }))
		local velocity = maid:add(new("LinearVelocity", { Parent = root, Attachment0 = attach, MaxForce = 1e6, RelativeTo = Enum.ActuatorRelativeTo.World, VectorVelocity = Vector3.new(0, 0, 0) }))
		local held = { up = false, down = false }
		local pad = maid:add(box(gui, { Name = "FlyPad", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -14, 0.4, 0), Size = UDim2.fromOffset(72, 112) }))
		for i, info in ipairs({ { "up", "Subir" }, { "down", "Descer" } }) do
			local b = new("TextButton", { Parent = pad, Position = UDim2.fromOffset(0, (i - 1) * 60), Size = UDim2.fromOffset(72, 52), BackgroundColor3 = R("Bg"), BackgroundTransparency = 0.2, Text = info[2], TextColor3 = R("Text"), Font = Enum.Font.GothamBold, TextSize = 13 }, { corner(14) })
			stroke("Accent", 1.2, 0.4, b)
			b.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					held[info[1]] = true
					local conn
					conn = input.Changed:Connect(function()
						if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
							held[info[1]] = false
							conn:Disconnect()
						end
					end)
				end
			end)
		end
		maid:add(RunService.Heartbeat:Connect(function()
			local typing = UserInputService:GetFocusedTextBox() ~= nil
			local up = held.up or (not typing and UserInputService:IsKeyDown(Enum.KeyCode.Space))
			local down = held.down or (not typing and UserInputService:IsKeyDown(Enum.KeyCode.Q))
			local y = (up and 1 or 0) - (down and 1 or 0)
			velocity.VectorVelocity = (hum.MoveDirection + Vector3.new(0, y, 0)) * Settings.get("test_fly")
		end))
	end,
})

testFeature({
	id = "noclip", name = "Noclip de teste", desc = "Desliga a colisão do seu personagem.", reapply = true,
	enable = function(maid)
		assert(player.Character, "sem personagem")
		local changed = {}
		maid:add(function()
			for part in pairs(changed) do
				if part.Parent then
					part.CanCollide = true
				end
			end
		end)
		maid:add(RunService.Stepped:Connect(function()
			local char = player.Character
			for _, part in ipairs(char and char:GetDescendants() or {}) do
				if part:IsA("BasePart") and part.CanCollide then
					changed[part] = true
					part.CanCollide = false
				end
			end
		end))
	end,
})

testFeature({
	id = "fov", name = "Campo de visão (FOV)",
	enable = function(maid)
		local cam, original
		local function restore()
			if cam then
				cam.FieldOfView = original
			end
		end
		local function apply()
			restore()
			cam = workspace.CurrentCamera
			original = cam.FieldOfView
			cam.FieldOfView = Settings.get("test_fov")
		end
		maid:add(restore)
		maid:add(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(apply))
		apply()
	end,
	update = function()
		workspace.CurrentCamera.FieldOfView = Settings.get("test_fov")
	end,
})

Features.register({
	id = "debug", name = "Destacar objeto à frente", desc = "Destaca a peça à sua frente no momento em que liga.",
	group = "test", permission = "debug",
	enable = function(maid)
		local hit = rayAhead()
		assert(hit and not hit.Instance:IsA("Terrain"), "nenhuma peça à frente")
		maid:add(new("Highlight", { Parent = gui, Adornee = hit.Instance, FillColor = Color3.new(1, 1, 1), FillTransparency = 0.7, OutlineColor = Color3.new(1, 1, 1) }))
	end,
})

local currentTrack
local function stopAnimation()
	if currentTrack then
		currentTrack:Stop()
		currentTrack:Destroy()
		currentTrack = nil
	end
end
local function playAnimation(id)
	assert(Server.perms.debug, "sem permissão do servidor")
	assert(tonumber(id), "digite só o número do asset")
	local _, hum = body()
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	assert(animator, "personagem sem Animator")
	stopAnimation()
	local anim = new("Animation", { AnimationId = "rbxassetid://" .. id })
	currentTrack = animator:LoadAnimation(anim)
	currentTrack:Play()
	anim:Destroy()
end

local function restoreTests()
	Features.disableAll("test")
	stopAnimation()
end

-- Renascimento: os testes são desligados no personagem antigo e religados no novo
local respawnToken, pending = 0, {}
Root:add(player.CharacterRemoving:Connect(function()
	respawnToken = respawnToken + 1
	for _, def in ipairs(Features.list) do
		if def.group == "test" and def.enabled and def.id ~= "fov" then
			if def.reapply then
				pending[def.id] = true
			end
			Features.set(def.id, false)
		end
	end
	stopAnimation()
end))
Root:add(player.CharacterAdded:Connect(function(char)
	local token = respawnToken
	if not char:WaitForChild("Humanoid", 10) or token ~= respawnToken then
		return
	end
	task.wait(0.5) -- deixa os scripts do jogo definirem os valores originais
	if token ~= respawnToken or not gui.Parent then
		return
	end
	local again = pending
	pending = {}
	for id in pairs(again) do
		Features.set(id, true)
	end
end))

----------------------------------------------------------------------
-- == 10. AJUSTES E PÁGINAS
----------------------------------------------------------------------
local Window = { open = false, docked = false, ready = false, userMoved = false, token = 0 }
local Experience = {}

local function themeNumber(key, field, default, min, max)
	Settings.define(key, { default = default, min = min, max = max, apply = function(v)
		Theme.state[field] = v
		Theme.apply()
	end })
end
Settings.define("theme_preset", { default = "LUNAR", clean = function(v)
	return PALETTES[v] and v or "LUNAR"
end, apply = function(v)
	Theme.state.preset = v
	Theme.apply()
end })
themeNumber("theme_tint", "tint", 0, 0, 100)
themeNumber("theme_hue", "hue", 0, 0, 359)
themeNumber("theme_brightness", "brightness", 0, -10, 15)
themeNumber("theme_opacity", "opacity", 100, 70, 100)
themeNumber("theme_glow", "glow", 70, 0, 100)

Settings.define("uiscale", { default = 100, min = 80, max = 130, apply = function()
	Window.layout()
end })
Settings.define("anim_on", { default = true })
Settings.define("device_mode", { default = "", noReset = true, clean = function(v)
	return (v == "mobile" or v == "pc") and v or ""
end, apply = function()
	Window.layout()
end })
local TOGGLE_KEYS = { "RightShift", "RightControl", "Insert", "F4" }
Settings.define("toggle_key", { default = CONFIG.ToggleKey.Name, clean = function(v)
	return table.find(TOGGLE_KEYS, v) and v or "RightShift"
end })
function Window.isMobile()
	local mode = Settings.get("device_mode")
	if mode == "" then
		return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	end
	return mode == "mobile"
end
Settings.define("reduce_motion", { default = Motion.reduced, apply = function(v)
	Motion.reduced = v
	if Window.syncMotion then
		Window.syncMotion()
	end
end })
Settings.define("particles", { default = true, apply = function(v)
	Motion.particles = v
	sky.Visible = v
	if Window.syncMotion then
		Window.syncMotion()
	end
end })
for key, id in pairs({ showfps = "fps", mod_clock = "clock", move_trail = "trail" }) do
	Settings.define(key, { default = false, apply = function(v)
		return Features.set(id, v)
	end })
end
for _, t in ipairs({ { "test_speed", 24, 8, 120, "speed" }, { "test_jump", 12, 2, 60, "jump" }, { "test_fly", 50, 10, 150, "fly" }, { "test_fov", 80, 40, 120, "fov" } }) do
	Settings.define(t[1], { default = t[2], min = t[3], max = t[4], apply = function()
		local def = Features.byId[t[5]]
		if def and def.enabled and def.update then
			def.update()
		end
	end })
end
Settings.define("test_anim", { default = "", maxLen = 20 })
for _, t in ipairs({ { "prog_level", 12 }, { "prog_next", 120 }, { "prog_quests", 1000 }, { "prog_materials", 1000 } }) do
	Settings.define(t[1], { default = "", maxLen = t[2], noReset = true })
end
for _, def in ipairs(CONFIG.Lists) do
	Settings.define(def.key, { default = "[]", noReset = true, clean = function(v)
		return encodeList(decodeList(v, def.categories))
	end })
end

local function restoreDefaults(prefix)
	for _, key in ipairs(Settings.order) do
		local d = Settings.defs[key]
		if not d.noReset and (not prefix or string.sub(key, 1, #prefix) == prefix) then
			Settings.set(key, d.default, "reset")
		end
	end
end

-- Atalhos para ligar controles a um ajuste salvo
local function settingSlider(page, key, name, extra)
	local d = Settings.defs[key]
	local o = assign({ name = name, min = d.min, max = d.max, get = function()
		return Settings.get(key)
	end, set = function(v)
		Settings.set(key, v)
	end }, extra)
	local _, paint = UI.slider(page, o)
	Settings.watch(key, paint)
end
local function settingToggle(page, key, name, desc)
	local _, paint = UI.toggle(page, { name = name, desc = desc, get = function()
		return Settings.get(key)
	end, set = function(v)
		Settings.set(key, v)
	end })
	Settings.watch(key, paint)
end
local function settingField(page, key, name, placeholder, multi)
	local _, paint = UI.field(page, { name = name, placeholder = placeholder, multi = multi, maxLen = Settings.defs[key].maxLen, get = function()
		return Settings.get(key)
	end, set = function(v)
		Settings.set(key, v)
	end })
	Settings.watch(key, paint)
end

local function row(page, height, gap)
	local r = box(page, { LayoutOrder = nextOrder(page), Size = UDim2.new(1, 0, 0, height) })
	r:SetAttribute("Static", true)
	list(gap or 8, { FillDirection = Enum.FillDirection.Horizontal }).Parent = r
	return r
end

local pgHome = Pages.add("home", "Início", "home")
local pgRecords = Pages.add("records", "Notas", "tasks")
local pgTests = Pages.add("tests", "Testes", "tuning")
local pgDiag = Pages.add("diag", "Diagnóstico", "eye")
local pgUtils = Pages.add("utils", "Utilidades", "timer")
local pgLook = Pages.add("look", "Aparência", "palette")
local pgConfig = Pages.add("config", "Config", "settings")
local pgInfo = Pages.add("info", "Info", "info")
Pages.byId.tests.button.Visible = false
Pages.byId.diag.button.Visible = false

local function serverText()
	local status = Server.status
	if status == "autorizado" then
		return "Permissão confirmada pelo servidor."
	elseif status == "negado" then
		return "O servidor não liberou os testes para a sua conta. Adicione o seu UserId em Admins no HorizonServer."
	elseif status == "ausente" then
		return "Modo local: a interface funciona normalmente. Testes, teleporte e salvamento permanente precisam do HorizonServer na sua experiência."
	elseif status == "erro" then
		return "O servidor não respondeu corretamente. Veja a janela Output do Studio."
	end
	return "Procurando o servidor…"
end

-- INÍCIO ---------------------------------------------------------------
do
	local stage = card(pgHome, 250)
	stage:SetAttribute("Static", true)
	stage.ClipsDescendants = true
	local space = box(stage, { Size = UDim2.fromScale(1, 1) })
	starfield(space, 26)
	for i, size in ipairs({ 150, 196 }) do -- órbitas discretas atrás do personagem
		local orbit = box(space, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 108), Size = UDim2.fromOffset(size, size) })
		round().Parent = orbit
		stroke("Accent", 1, 0.86 + i * 0.035, orbit)
	end

	local figure = box(stage, { AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(190, 190), ZIndex = 2 })
	local placeholder = box(figure, { Size = UDim2.fromScale(1, 1) })
	for _, p in ipairs({ { 70, 34, 50, 50, 25 }, { 52, 90, 86, 76, 24 } }) do -- silhueta de reserva
		local part = new("Frame", { Parent = placeholder, Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(p[3], p[4]), BackgroundColor3 = R("Hover"), BorderSizePixel = 0 }, { corner(p[5]) })
		stroke("Border", 1, 0.3, part)
	end
	local model = new("ImageLabel", { Parent = figure, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Visible = false, ZIndex = 2 })
	local function paintAvatar()
		if Avatar.body then
			model.Image, model.Visible, placeholder.Visible = Avatar.body, true, false
		end
	end
	table.insert(Avatar.bodyWatchers, paintAvatar)
	paintAvatar()

	local isCreator = player.Name == CONFIG.Creator.Name or (CONFIG.Creator.UserId ~= 0 and player.UserId == CONFIG.Creator.UserId)
	local nameLabel = label(stage, player.DisplayName, 16, "Text", "black", { Position = UDim2.fromOffset(8, 202), Size = UDim2.new(1, -16, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
	local roleLabel = label(stage, isCreator and "Criador do HorizonHub" or "Jogando com o HorizonHub", 12, "Muted", "medium", { Position = UDim2.fromOffset(8, 224), Size = UDim2.new(1, -16, 0, 16), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })

	local function stat(title, icon)
		local c = new("Frame", { Parent = stage, BackgroundColor3 = R("Bg"), BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 3 }, { corner(10) })
		stroke("Border", 1, 0.45, c)
		Icons.make(c, icon, 13, "Muted", { Position = UDim2.fromOffset(10, 9), ZIndex = 4 })
		label(c, title, 11, "Muted", "bold", { Position = UDim2.fromOffset(30, 8), Size = UDim2.new(1, -34, 0, 14), ZIndex = 4 })
		return label(c, "--", 18, "Text", "black", { Position = UDim2.fromOffset(10, 26), Size = UDim2.new(1, -14, 0, 22), ZIndex = 4 }), c
	end
	local fpsValue, fpsCard = stat("FPS", "performance")
	local pingValue, pingCard = stat("Ping ms", "ping")
	local timeValue, timeCard = stat("Hora", "clock")
	local onValue, onCard = stat("Ativos", "spark")

	-- Largo: cartões dos dois lados do personagem. Estreito: grade 2x2 abaixo.
	function Window.homeLayout(width)
		local wide = width >= 400
		local cards = { fpsCard, pingCard, timeCard, onCard }
		for i, c in ipairs(cards) do
			local right, second = i > 2, i % 2 == 0
			if wide then
				c.Size = UDim2.fromOffset(104, 56)
				c.Position = UDim2.new(right and 1 or 0, right and -114 or 10, 0, second and 112 or 44)
			else
				local col, line = (i - 1) % 2, math.floor((i - 1) / 2)
				c.Size = UDim2.new(0.5, -12, 0, 56)
				c.Position = UDim2.new(col * 0.5, col == 0 and 8 or 4, 0, 248 + line * 64)
			end
		end
		stage.Size = UDim2.new(1, 0, 0, wide and 250 or 376)
	end

	local function updateStats()
		if not (Window.open and Pages.current == "home") then
			Perf.need("home", nil)
			return
		end
		fpsValue.Text = Perf.fps > 0 and tostring(Perf.fps) or "--"
		pingValue.Text = tostring(getPing())
		timeValue.Text = os.date("%H:%M")
		local active = 0
		for _, def in ipairs(Features.list) do
			if def.enabled then
				active = active + 1
			end
		end
		onValue.Text = tostring(active)
	end
	function Window.startStats()
		if Window.open and Pages.current == "home" then
			Perf.need("home", updateStats)
			updateStats()
		end
	end

	local shortcuts = row(pgHome, 46)
	for i, info in ipairs({ { "records", "Notas" }, { "utils", "Utilidades" }, { "look", "Aparência" } }) do
		local b = textButton(shortcuts, info[2], { LayoutOrder = i, Size = UDim2.new(1 / 3, -6, 1, 0), TextSize = 12 })
		b.Activated:Connect(function()
			Pages.select(info[1])
		end)
	end

	local statusLine = UI.text(pgHome, "")
	local tip = UI.text(pgHome, "")
	local function refreshHome()
		statusLine.Text = serverText()
		tip.Text = Window.isMobile() and "Dica: arraste a barra superior para mover a janela. O X deixa um botão flutuante para reabrir."
			or ("Dica: " .. Settings.get("toggle_key") .. " abre e fecha a janela. Arraste a barra superior para movê-la.")
	end
	Settings.watch("toggle_key", refreshHome)
	Settings.watch("device_mode", refreshHome)
	Window.refreshHome = refreshHome
	Pages.byId.home.onShow = function()
		refreshHome()
		Window.startStats()
	end
end

-- REGISTROS ------------------------------------------------------------
do
	UI.section(pgRecords, "Seus dados")
	UI.text(pgRecords, "Anotações preenchidas por você sobre os seus projetos.")
	settingField(pgRecords, "prog_next", "Próximo passo", "ex.: terminar o menu do projeto")
	settingField(pgRecords, "prog_quests", "Tarefas concluídas", "Uma por linha", true)
	settingField(pgRecords, "prog_materials", "Pendências", "Uma por linha", true)
	UI.section(pgRecords, "Listas")
	for _, def in ipairs(CONFIG.Lists) do
		local render = UI.list(pgRecords, def, {
			read = function()
				return decodeList(Settings.get(def.key), def.categories)
			end,
			write = function(items)
				Settings.set(def.key, encodeList(items))
			end,
		})
		Settings.watch(def.key, render)
	end
	local armed = false
	UI.button(pgRecords, { name = "Apagar notas", desc = "Campos e objetivos. Toque duas vezes.", action = "Apagar", icon = "trash", run = function(b)
		if not armed then
			armed = true
			b.Text = "Confirmar?"
			task.delay(3, function()
				armed = false
				b.Text = "Apagar"
			end)
			return
		end
		armed = false
		b.Text = "Apagar"
		for _, key in ipairs({ "prog_level", "prog_next", "prog_quests", "prog_materials" }) do
			Settings.set(key, "")
		end
		Settings.set("prog_items", "[]") -- as outras listas são mantidas
		notify("Notas apagadas", "confirm")
	end })
end

-- TESTES ---------------------------------------------------------------
do
	local serverNote = UI.text(pgTests, serverText())

	UI.section(pgTests, "Movimento")
	featureToggle(pgTests, "speed")
	settingSlider(pgTests, "test_speed", "Velocidade")
	featureToggle(pgTests, "jump")
	settingSlider(pgTests, "test_jump", "Altura do pulo")
	featureToggle(pgTests, "fly")
	settingSlider(pgTests, "test_fly", "Velocidade do voo")
	featureToggle(pgTests, "noclip")

	UI.section(pgTests, "Câmera")
	featureToggle(pgTests, "fov")
	settingSlider(pgTests, "test_fov", "Ângulo de visão", { suffix = "°" })

	UI.button(pgTests, { name = "Restaurar valores originais", desc = "Desliga todos os testes.", action = "Restaurar", icon = "refresh", run = function()
		restoreTests()
		notify("Valores originais restaurados", "confirm")
	end })

	UI.section(pgTests, "Teleporte")
	UI.text(pgTests, "Executado pelo servidor. Os pontos são peças dentro de Workspace.HorizonTestPoints.")
	local pointIndex, playerIndex = 1, 1
	local pointButton, playerButton
	local function paintTeleport()
		pointIndex = math.clamp(pointIndex, 1, math.max(#Server.points, 1))
		playerIndex = math.clamp(playerIndex, 1, math.max(#Server.players, 1))
		pointButton.Text = Server.points[pointIndex] or "nenhum"
		local other = Server.players[playerIndex]
		playerButton.Text = other and other.Name or "ninguém"
	end
	local function ask(action, argument)
		local res, err = Server.invoke(action, argument)
		if not res then
			notify(err, "close")
		elseif not res.ok then
			notify("Servidor: " .. tostring(res.err), "notifications")
		else
			notify("Teleportado", "confirm")
		end
	end
	pointButton = UI.button(pgTests, { name = "Ponto de teste", desc = "Toque para trocar.", action = "nenhum", run = function()
		pointIndex = pointIndex % math.max(#Server.points, 1) + 1
		paintTeleport()
	end })
	UI.button(pgTests, { name = "Ir ao ponto", action = "Teleportar", icon = "location", run = function()
		local point = Server.points[pointIndex]
		if point then
			ask("teleport_point", point)
		else
			notify("Nenhum ponto de teste configurado", "notifications")
		end
	end })
	playerButton = UI.button(pgTests, { name = "Jogador de teste", desc = "Toque para trocar.", action = "ninguém", run = function()
		playerIndex = playerIndex % math.max(#Server.players, 1) + 1
		paintTeleport()
	end })
	UI.button(pgTests, { name = "Ir ao jogador", action = "Teleportar", icon = "location", run = function()
		local other = Server.players[playerIndex]
		if other then
			ask("teleport_player", other.Id)
		else
			notify("Nenhum outro jogador no servidor", "notifications")
		end
	end })
	UI.button(pgTests, { name = "Atualizar permissões e listas", action = "Atualizar", icon = "refresh", run = function()
		Server.session()
		notify("Listas atualizadas", "confirm")
	end })

	-- DIAGNÓSTICO ------------------------------------------------------
	UI.section(pgDiag, "Objetos e animação")
	featureToggle(pgDiag, "debug")
	settingField(pgDiag, "test_anim", "ID de uma animação sua", "somente o número")
	UI.button(pgDiag, { name = "Tocar animação", action = "Tocar", icon = "play", run = function()
		local ok, err = pcall(playAnimation, Settings.get("test_anim"))
		if not ok then
			Log.last = tostring(err)
			notify("Animação: " .. string.gsub(tostring(err), "^.-:%d+: ", ""), "close")
		end
	end })
	UI.button(pgDiag, { name = "Parar animação", action = "Parar", icon = "pause", run = stopAnimation })
	UI.section(pgDiag, "Estado")
	local output
	UI.button(pgDiag, { name = "Ler estado atual", desc = "Personagem, câmera e ambiente.", action = "Ler", icon = "performance", run = function()
		local _, hum, root = body()
		local active = 0
		for _, def in ipairs(Features.list) do
			if def.enabled then
				active = active + 1
			end
		end
		local lines = {}
		if hum and root then
			local v, p = root.AssemblyLinearVelocity, root.Position
			table.insert(lines, string.format("Posição: %.0f, %.0f, %.0f", p.X, p.Y, p.Z))
			table.insert(lines, string.format("Velocidade atual: %.1f", v.Magnitude))
			table.insert(lines, string.format("WalkSpeed: %.0f", hum.WalkSpeed))
			table.insert(lines, "Estado: " .. tostring(hum:GetState()))
		else
			table.insert(lines, "Sem personagem.")
		end
		table.insert(lines, "Gravidade: " .. tostring(math.floor(workspace.Gravity + 0.5)))
		table.insert(lines, "StreamingEnabled: " .. tostring(workspace.StreamingEnabled))
		table.insert(lines, "Recursos ativos: " .. active)
		local cam = workspace.CurrentCamera
		table.insert(lines, string.format("Tela: %d x %d", math.floor(cam.ViewportSize.X), math.floor(cam.ViewportSize.Y)))
		table.insert(lines, "Último erro: " .. (Log.last or "nenhum"))
		output.Text = table.concat(lines, "\n")
	end })
	output = UI.text(pgDiag, "Sem leitura ainda.")

	Server.onSession = function()
		local allowed = Server.status == "autorizado"
		local visible = allowed or RunService:IsStudio() -- no Studio, mostra o que falta configurar
		Pages.show("tests", visible)
		Pages.show("diag", visible)
		serverNote.Text = serverText()
		for _, def in ipairs(Features.list) do
			repaintFeature(def)
		end
		paintTeleport()
		Window.refreshHome()
		Window.layout()
	end
end

-- UTILIDADES -----------------------------------------------------------
do
	UI.section(pgUtils, "Tela")
	featureToggle(pgUtils, "fps")
	featureToggle(pgUtils, "clock")
	UI.button(pgUtils, { name = "Centralizar janela", desc = "Volta o menu para a posição padrão.", action = "Centralizar", run = function()
		Window.userMoved = false
		Window.place()
	end })

	UI.section(pgUtils, "Efeitos")
	featureToggle(pgUtils, "trail")

	UI.section(pgUtils, "Cronômetro")
	local watch = card(pgUtils, 112)
	local display = label(watch, "00:00.00", 30, "Text", "black", { Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 36), TextXAlignment = Enum.TextXAlignment.Center })
	local startButton = textButton(watch, "Iniciar", { Position = UDim2.new(0, 12, 0, 58), Size = UDim2.new(0.5, -18, 0, 44) })
	local resetButton = textButton(watch, "Zerar", { Position = UDim2.new(0.5, 6, 0, 58), Size = UDim2.new(0.5, -18, 0, 44) })
	local elapsed, running, connection = 0, false, nil
	local function show()
		display.Text = string.format("%02d:%05.2f", math.floor(elapsed / 60), elapsed % 60)
	end
	local function stop()
		running = false
		startButton.Text = "Iniciar"
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end
	startButton.Activated:Connect(function()
		if running then
			stop()
			return
		end
		running = true
		startButton.Text = "Pausar"
		connection = RunService.Heartbeat:Connect(function(dt)
			elapsed = elapsed + dt
			if Window.open and Pages.current == "utils" then
				show()
			end
		end)
	end)
	resetButton.Activated:Connect(function()
		stop()
		elapsed = 0
		show()
	end)
	Pages.byId.utils.onShow = show
	Root:add(stop)
	searchable(watch, pgUtils, "cronômetro iniciar zerar tempo")
end

-- APARÊNCIA ------------------------------------------------------------
do
	UI.section(pgLook, "Tema")
	UI.text(pgLook, "Intensidade 0 mantém o destaque branco.")
	local options = {}
	for _, id in ipairs(PALETTE_ORDER) do
		table.insert(options, { id, PALETTES[id].label })
	end
	local _, paintPreset = UI.choice(pgLook, { name = "Paleta", options = options, get = function()
		return Settings.get("theme_preset")
	end, set = function(v)
		Settings.set("theme_preset", v)
	end })
	Settings.watch("theme_preset", paintPreset)
	settingSlider(pgLook, "theme_tint", "Intensidade da cor", { suffix = "%" })
	settingSlider(pgLook, "theme_hue", "Matiz da cor", { suffix = "°" })
	settingSlider(pgLook, "theme_brightness", "Brilho dos painéis")
	settingSlider(pgLook, "theme_opacity", "Opacidade da janela", { suffix = "%" })
	settingSlider(pgLook, "theme_glow", "Luz do contorno", { suffix = "%" })

	UI.section(pgLook, "Movimento e tamanho")
	settingToggle(pgLook, "reduce_motion", "Reduzir animações", "Desliga transições, faíscas e parallax.")
	settingToggle(pgLook, "particles", "Partículas e estrelas", "Faíscas e estrelas do cabeçalho.")
	settingToggle(pgLook, "anim_on", "Abertura cinematográfica", "Vale na próxima entrada, com o salvamento ativo.")
	settingSlider(pgLook, "uiscale", "Tamanho da interface", { suffix = "%", step = 5, deferred = true })
	UI.button(pgLook, { name = "Restaurar aparência", action = "Restaurar", icon = "refresh", run = function()
		restoreDefaults("theme_")
		restoreDefaults("uiscale")
		notify("Aparência restaurada", "confirm")
	end })
end

-- CONFIG ---------------------------------------------------------------
do
	UI.section(pgConfig, "Salvamento")
	local saveText = UI.text(pgConfig, "")
	UI.section(pgConfig, "Código de configuração")
	UI.text(pgConfig, "Gere, copie e guarde. Para restaurar, cole o código e toque em Aplicar. Códigos da versão 1.0 funcionam para registros e listas.")
	local holder_ = card(pgConfig, 104)
	local codeBox = textBox(holder_, "O código aparece aqui", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), MultiLine = true, TextWrapped = true, TextSize = 11, TextYAlignment = Enum.TextYAlignment.Top })
	searchable(holder_, pgConfig, "código gerar aplicar backup")
	UI.button(pgConfig, { name = "Gerar código", action = "Gerar", icon = "download", run = function()
		local ok, code = pcall(function()
			return HttpService:JSONEncode(Settings.export())
		end)
		if ok then
			codeBox.Text = code
			notify("Código gerado: copie da caixa", "confirm")
		else
			notify("Não foi possível gerar o código", "close")
		end
	end })
	UI.button(pgConfig, { name = "Aplicar código", action = "Aplicar", icon = "upload", run = function()
		local text = trim(codeBox.Text)
		local ok, data = pcall(function()
			return HttpService:JSONDecode(text)
		end)
		if #text > 30000 or not ok or type(data) ~= "table" then
			notify("Código inválido", "close")
			return
		end
		local applied, ignored = Settings.import(data)
		if applied == 0 then
			notify("Nada reconhecido nesse código", "close")
		else
			notify("Aplicado: " .. applied .. (ignored > 0 and (" · ignorados: " .. ignored) or ""), "confirm")
		end
	end })
	UI.section(pgConfig, "Padrões")
	UI.button(pgConfig, { name = "Restaurar padrões", desc = "Mantém seus registros e listas.", action = "Restaurar", icon = "refresh", run = function()
		restoreTests()
		restoreDefaults()
		Window.userMoved = false
		Window.place()
		notify("Padrões restaurados", "confirm")
	end })
	UI.section(pgConfig, "Modo de uso")
	local _, paintMode = UI.choice(pgConfig, { name = "Dispositivo", options = { { "mobile", "Mobile" }, { "pc", "PC" } }, get = function()
		return Window.isMobile() and "mobile" or "pc"
	end, set = function(v)
		Settings.set("device_mode", v)
	end })
	Settings.watch("device_mode", paintMode)
	UI.section(pgConfig, "Teclado")
	local keys = {}
	for _, name in ipairs(TOGGLE_KEYS) do
		table.insert(keys, { name, (name:gsub("Right", "R.")) })
	end
	local _, paintKey = UI.choice(pgConfig, { name = "Abrir e fechar", options = keys, get = function()
		return Settings.get("toggle_key")
	end, set = function(v)
		Settings.set("toggle_key", v)
	end })
	Settings.watch("toggle_key", paintKey)
	UI.section(pgConfig, "Encerrar")
	local quitArmed = false
	UI.button(pgConfig, { name = "Encerrar HorizonHub", desc = "Remove interface e efeitos. Toque duas vezes.", action = "Encerrar", icon = "close", run = function(b)
		if not quitArmed then
			quitArmed = true
			b.Text = "Confirmar?"
			task.delay(3, function()
				quitArmed = false
				b.Text = "Encerrar"
			end)
			return
		end
		gui:Destroy()
	end })
	Pages.byId.config.onShow = function()
		if Server.canSave then
			saveText.Text = Server.saveError and ("Último salvamento falhou: " .. Server.saveError) or "Ativo. Os ajustes são salvos no servidor desta experiência."
		else
			saveText.Text = "Somente nesta sessão: sem o HorizonServer (ou sem DataStore) nada é salvo de forma permanente. Guarde o código abaixo."
		end
	end
end

-- INFO -----------------------------------------------------------------
do
	UI.section(pgInfo, "Sobre")
	UI.text(pgInfo, CONFIG.Name .. " " .. CONFIG.Version .. " (" .. CONFIG.Build .. ") · criado por " .. CONFIG.Creator.Name .. ".")
	UI.text(pgInfo, "Interface para as suas experiências. Os testes de movimento exigem permissão do servidor e não devem ser usados em jogos de terceiros.")
	UI.section(pgInfo, "Diagnóstico da interface")
	local diag = UI.text(pgInfo, "")
	UI.section(pgInfo, "Dependências")
	UI.text(pgInfo, "Serviços do Roblox apenas. Nenhum código é baixado da internet. As imagens vêm dos IDs em CONFIG; se um ícone falhar, ele é desenhado por código.")
	local decal = {} -- id -> true quando o ID enviado é de Decal, erro comum
	Pages.byId.info.onShow = function()
		local failed = {}
		for key, id in pairs(CONFIG.Icons) do
			if Icons.status[id] == "falhou" then
				if decal[id] == nil then
					local ok, info = pcall(function()
						return MarketplaceService:GetProductInfo(tonumber(string.match(id, "%d+")), Enum.InfoType.Asset)
					end)
					decal[id] = ok and type(info) == "table" and info.AssetTypeId == 13
				end
				table.insert(failed, decal[id] and (key .. " (ID de Decal: use o ID da Imagem)") or key)
			end
		end
		table.sort(failed)
		diag.Text = "Experiência: " .. tostring(Experience.name or "desconhecida")
			.. "\nPlaceId: " .. tostring(game.PlaceId) .. " · UniverseId: " .. tostring(game.GameId)
			.. "\nServidor: " .. serverText()
			.. "\nÍcones que falharam: " .. (#failed > 0 and table.concat(failed, ", ") or "nenhum detectado")
			.. "\nFundo da abertura: " .. (CONFIG.Background ~= "" and "imagem configurada" or "desenhado por código")
			.. "\nÚltimo erro: " .. (Log.last or "nenhum")
	end
end

-- API para integrações por experiência ---------------------------------
local Horizon = {
	version = CONFIG.Version,
	notify = notify,
	section = UI.section, text = UI.text, button = UI.button, toggle = UI.toggle, slider = UI.slider, field = UI.field,
	addPage = function(id, title, icon)
		local frame = Pages.add(id, title, icon or "tuning")
		Window.layout()
		return frame
	end,
	unregister = Features.unregister,
	setEnabled = Features.set,
	isEnabled = function(id)
		local def = Features.byId[id]
		return def ~= nil and def.enabled
	end,
}
-- def = { id, name, desc, page, section, permission, requires, universeIds, default, enable(maid), disable }
function Horizon.register(def)
	Features.register(def)
	local page = (type(def.page) == "string" and Pages.byId[def.page] and Pages.byId[def.page].frame) or (type(def.page) ~= "string" and def.page) or pgUtils
	if def.section and page:GetAttribute("Section") ~= def.section then
		UI.section(page, def.section)
	end
	featureToggle(page, def.id)
	if def.default then
		Features.set(def.id, true)
	end
	return def
end

local function runIntegrations()
	local custom = CONFIG.Games[game.GameId]
	if custom then
		safe(custom, Horizon)
	end
	local module = ReplicatedStorage:FindFirstChild("HorizonGame")
	if module and module:IsA("ModuleScript") then
		task.spawn(safe, function()
			require(module)(Horizon)
		end)
	end
end

----------------------------------------------------------------------
-- == 11. LAYOUT, ABERTURA E LIMPEZA
----------------------------------------------------------------------
-- Calcula tamanho e escala: primeiro encolhe a altura (o conteúdo rola), só depois a escala
local function metrics()
	local area = areaSize()
	local user = Settings.get("uiscale") / 100
	local mobile = Window.isMobile()
	-- no modo Mobile deitado, deixa as laterais livres para o joystick e o pulo
	local side = (mobile and area.X > area.Y) and 110 or 10
	local maxW, maxH = area.X - side * 2, area.Y - (mobile and 12 or 40)
	local compact = maxW / user < 500
	local w
	if compact then
		maxW = area.X - 16
		w = math.max(math.min(380, maxW / user), 300)
	else
		w = math.min(mobile and 620 or 760, maxW / user)
	end
	local scale = math.min(user, maxW / w)
	local h = math.clamp(maxH / scale, 260, compact and 520 or (mobile and 400 or 460))
	if h * scale > maxH then
		scale = maxH / h
	end
	return compact, math.floor(w), math.floor(h), scale
end

local fullHeight = 400 -- altura expandida, usada para manter a barra no lugar

function Window.place()
	if Window.userMoved then
		task.defer(clampToScreen, scaler)
		return
	end
	local area = areaSize()
	local full = fullHeight * responsive.Scale
	local top = (area.Y - full) / 2
	if Window.isMobile() and area.X > area.Y then
		top = 6
	end
	scaler.Position = UDim2.new(0.5, 0, 0, top + scaler.Size.Y.Offset * responsive.Scale / 2)
	task.defer(clampToScreen, scaler)
end

function Window.layout(keepTop)
	local oldHeight = scaler.Size.Y.Offset * responsive.Scale
	local compact, w, h, scale = metrics()
	local mobile = Window.isMobile()
	local docked = Window.docked
	local sideW = compact and 60 or (mobile and 160 or 150)
	fullHeight = h
	responsive.Scale = scale
	scaler.Size = UDim2.fromOffset(w, docked and HEADER or h) -- a largura nunca muda ao minimizar
	sidebar.Visible, content.Visible, horizonLine.Visible = not docked, not docked, not docked
	search.Visible = not docked
	dockLabel.Visible = docked
	sidebar.Size = UDim2.new(0, sideW, 1, -HEADER)
	content.Position = UDim2.fromOffset(sideW, HEADER + 6)
	content.Size = UDim2.new(1, -(sideW + 8), 1, -(HEADER + 14))

	local bw, bh = mobile and 46 or 38, mobile and 44 or 34
	closeButton.Size, dockButton.Size = UDim2.fromOffset(bw, bh), UDim2.fromOffset(bw, bh)
	dockButton.Position = UDim2.new(1, -(12 + bw), 0.5, 0)
	headerAvatar.Position = UDim2.new(1, -(20 + bw * 2), 0.5, 0)
	headerAvatar.Visible = Avatar.headReady and w >= 500

	if compact then
		search.Parent = content
		search.Position, search.Size = UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 38)
		pagesHolder.Position, pagesHolder.Size = UDim2.fromOffset(0, 48), UDim2.new(1, 0, 1, -48)
		searchHints.Position = UDim2.fromOffset(12, 96)
	else
		search.Parent = header
		search.Position, search.Size = UDim2.fromOffset(172, 7), UDim2.new(1, -(172 + bw * 2 + 64), 0, 38)
		pagesHolder.Position, pagesHolder.Size = UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1)
		searchHints.Position = UDim2.fromOffset(12, 56)
	end

	for _, id in ipairs(Pages.order) do
		local page = Pages.byId[id]
		page.button.Size = UDim2.new(1, 0, 0, mobile and 46 or 38)
		page.name.Visible = not compact
		page.icon.AnchorPoint = compact and V2(0.5, 0.5) or V2(0, 0.5)
		page.icon.Position = compact and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 14, 0.5, 0)
	end
	Window.homeLayout(w - sideW - 30)

	toastArea.Position = UDim2.new(0.5, 0, 0, (docked and Window.open) and (HEADER * scale + 14) or 46)
	if keepTop and Window.userMoved then
		local p = scaler.Position
		local delta = (scaler.Size.Y.Offset * scale - oldHeight) / 2
		scaler.Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + delta)
		task.defer(clampToScreen, scaler)
	else
		Window.place()
	end
end
Avatar.onHead = function()
	Window.layout(true)
end

-- Botão flutuante que reabre o hub
local fab = new("TextButton", { Name = "Toggle", Parent = gui, AnchorPoint = V2(0.5, 0.5), Position = UDim2.new(0, 40, 0.34, 0), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = R("Bg"), Text = "", AutoButtonColor = false, Visible = false, ZIndex = 20 }, { round() })
local fabHalo = box(fab, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8), ZIndex = 19 })
round().Parent = fabHalo
local fabHaloStroke = stroke("Accent", 4, 0.92, fabHalo)
local fabRim = stroke("Accent", 1.5, 0, fab)
new("UIGradient", { Parent = fabRim, Rotation = 40, Transparency = fade({ { 0, 0.05 }, { 0.6, 0.8 }, { 1, 0.5 } }) })
createLogo(fab, 34, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 21 })
local fabScale = new("UIScale", { Parent = fab })
local fabDrag = draggable(fab, fab)

-- Efeito ligado ao movimento: estrelas do cabeçalho deslizam e o halo do botão acende
local motionConnection
local function motionStep(dt)
	local _, _, root = body()
	local velocity = root and root.AssemblyLinearVelocity
	local speed = velocity and math.sqrt(velocity.X * velocity.X + velocity.Z * velocity.Z) or 0
	local drift = math.min(speed, 60) / 60
	if Window.open then
		for _, s in ipairs(headerStars) do
			s.x = (s.x - dt * (0.004 + drift * 0.07) * s.depth) % 1
			s.frame.Position = UDim2.fromScale(s.x, s.y)
		end
	else
		fabHaloStroke.Transparency = 0.92 - drift * 0.45
	end
end
function Window.syncMotion()
	local need = Window.ready and Motion.particles and not Motion.reduced and (Window.open or fab.Visible)
	if need and not motionConnection then
		motionConnection = RunService.Heartbeat:Connect(motionStep)
	elseif not need and motionConnection then
		motionConnection:Disconnect()
		motionConnection = nil
	end
end
Root:add(function()
	if motionConnection then
		motionConnection:Disconnect()
	end
	Perf.users = {}
	if Perf.conn then
		Perf.conn:Disconnect()
		Perf.conn = nil
	end
end)

function Window.set(open)
	if not Window.ready or open == Window.open then
		return
	end
	Window.open = open
	Input.cancel()
	Window.token = Window.token + 1
	local token = Window.token
	if open then
		scaler.Visible = true
		fab.Visible = false
		Window.layout()
		pop.Scale = 0.93
		tween(pop, 0.42, { Scale = 1 }, Enum.EasingStyle.Back)
		if not Motion.reduced then
			veil.Visible = true
			veil.BackgroundTransparency = 0
			tween(veil, 0.35, { BackgroundTransparency = 1 })
		end
		Window.startStats()
		task.delay(0.36, function()
			if token == Window.token then
				veil.Visible = false
			end
		end)
	else
		searchBox:ReleaseFocus()
		tween(pop, 0.18, { Scale = 0.94 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		if not Motion.reduced then
			veil.Visible = true
			tween(veil, 0.16, { BackgroundTransparency = 0 })
		end
		fab.Visible = true
		fabScale.Scale = 0.3
		tween(fabScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(Motion.reduced and 0 or 0.18, function()
			if token == Window.token then
				scaler.Visible = false
				veil.Visible = false
			end
		end)
		task.defer(clampToScreen, fab)
	end
	Window.syncMotion()
end

function Window.dock(on)
	if Window.docked == on then
		return
	end
	Input.cancel()
	searchBox:ReleaseFocus()
	Window.docked = on
	Icons.set(dockIcon, on and "maximize" or "minimize")
	Window.layout(true) -- mantém a barra superior exatamente onde estava
end

closeButton.Activated:Connect(function()
	Window.set(false)
end)
dockButton.Activated:Connect(function()
	Window.dock(not Window.docked)
end)
fab.Activated:Connect(function()
	if not fabDrag.moved then
		Window.set(true)
	end
end)
draggable(header, scaler, function()
	Window.userMoved = true
end)
Root:add(UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode.Name == Settings.get("toggle_key") then
		Window.set(not Window.open)
	end
end))
Root:add(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	Input.cancel()
	Window.layout()
	task.defer(clampToScreen, fab)
end))

Theme.onRepaint(window, function()
	window.BackgroundTransparency = 1 - Theme.state.opacity / 100
	glowStroke.Transparency = 1 - Theme.state.glow / 100 * 0.16
end)
glowStroke.Transparency = 1 - Theme.state.glow / 100 * 0.16

function Experience.detect()
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	Experience.name = (ok and type(info) == "table" and info.Name) or game.Name
	if Experience.onName then
		safe(Experience.onName)
	end
end

----------------------------------------------------------------------
-- Abertura cinematográfica
----------------------------------------------------------------------
local WHITE, BLACK = rgb(255, 255, 255), rgb(0, 0, 0)

local function overlay(name, order, fullScreen)
	local screen = new("ScreenGui", { Name = name, ResetOnSpawn = false, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	if fullScreen then
		screen.IgnoreGuiInset = true
		pcall(function()
			screen.ScreenInsets = Enum.ScreenInsets.None
		end)
	end
	screen.Parent = playerGui
	return screen
end

local function plain(parent, extra)
	local f = new("Frame", { Parent = parent, BorderSizePixel = 0, BackgroundColor3 = WHITE })
	return assign(f, extra)
end

local function gradient(parent, rotation, colors, transparency)
	local g = new("UIGradient", { Parent = parent, Rotation = rotation })
	if colors then
		local keys = {}
		for i, p in ipairs(colors) do
			keys[i] = ColorSequenceKeypoint.new(p[1], p[2])
		end
		g.Color = ColorSequence.new(keys)
	end
	if transparency then
		g.Transparency = fade(transparency)
	end
	return g
end

-- Pergunta Mobile/PC. Espera a escolha; a detecção só destaca a sugestão.
local function askDevice(curtain)
	local screen = Root:add(overlay("HorizonHubDevice", 1001, true))
	local base = plain(screen, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, Active = true })
	starfield(base, 60)
	local area = areaSize()
	local panel = box(base, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(330, 250) })
	new("UIScale", { Parent = panel, Scale = math.min(1.15, area.X / 350, area.Y / 270) })
	label(panel, "Como você pretende usar o HorizonHub?", 17, "White", "black", { Size = UDim2.new(1, 0, 0, 48), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
	local suggested = Window.isMobile() and "mobile" or "pc"
	local chosen
	for i, info in ipairs({ { "mobile", "Mobile" }, { "pc", "PC" } }) do
		local b = new("TextButton", { Parent = panel, Position = UDim2.fromOffset((i - 1) * 170, 62), Size = UDim2.fromOffset(160, 140), BackgroundColor3 = rgb(14, 14, 17), Text = "", AutoButtonColor = false }, { corner(16) })
		new("UIStroke", { Parent = b, Color = WHITE, Thickness = info[1] == suggested and 2 or 1, Transparency = info[1] == suggested and 0.15 or 0.75, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		local icon = box(b, { Position = UDim2.fromOffset(56, 22), Size = UDim2.fromOffset(48, 48) })
		Icons.shapes(icon, info[1], 48, "White")
		label(b, info[2], 18, "White", "black", { Position = UDim2.fromOffset(0, 82), Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Center })
		if info[1] == suggested then
			label(b, "Sugerido", 11, "White", "medium", { Position = UDim2.fromOffset(0, 110), Size = UDim2.new(1, 0, 0, 14), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 0.35 })
		end
		b.Activated:Connect(function()
			chosen = info[1]
		end)
	end
	label(panel, "Você pode mudar depois em Config.", 12, "White", "medium", { Position = UDim2.fromOffset(0, 220), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 0.4 })
	tween(curtain, 0.3, { BackgroundTransparency = 1 })
	while not chosen and screen.Parent and gui.Parent do
		task.wait()
	end
	screen:Destroy()
	if chosen then
		Settings.set("device_mode", chosen)
	end
end

local function createLoading()
	local maid = Janitor.new()
	Root:add(function()
		maid:clean()
	end)
	local back = maid:add(overlay("HorizonHubLoading", 1000, true))
	local front = maid:add(overlay("HorizonHubLoadingText", 1001, false))
	local curtainGui = Root:add(overlay("HorizonHubCurtain", 1002, true))
	local curtain = plain(curtainGui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BackgroundTransparency = 0 })

	local base = plain(back, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, Active = true, ClipsDescendants = true })
	local scene = box(base, { Name = "Scene", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 32, 1, 24) })
	local art
	if CONFIG.Background ~= "" then
		art = new("ImageLabel", { Name = "Art", Parent = scene, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = CONFIG.Background, ScaleType = Enum.ScaleType.Crop })
	end

	-- Céu: estrelas com brilho suave, sem flashes
	local stars = starfield(base, 90)

	-- Emblema no centro, nome abaixo (dentro da área segura)
	local center = box(front, { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.43), Size = UDim2.fromOffset(340, 250) })
	local area = areaSize()
	local centerScale = new("UIScale", { Parent = center, Scale = math.clamp(math.min(area.Y / 420, area.X / 360), 0.65, 1.15) })
	createEmblem(center, 320, { Position = UDim2.fromOffset(10, 0) })
	local title = label(center, CONFIG.Name, 36, "White", "black", { Position = UDim2.fromOffset(0, 186), Size = UDim2.new(1, 0, 0, 44), TextXAlignment = Enum.TextXAlignment.Center })
	new("UIStroke", { Parent = title, Color = BLACK, Transparency = 0.6, Thickness = 1.5 })
	local line = plain(center, { AnchorPoint = V2(0.5, 0), Position = UDim2.fromOffset(170, 236), Size = UDim2.fromOffset(0, 1) })
	gradient(line, 0, nil, { { 0, 1 }, { 0.5, 0 }, { 1, 1 } })

	label(front, "Criado por " .. CONFIG.Creator.Name, 12, "White", "bold", { AnchorPoint = V2(0, 1), Position = UDim2.new(0, 16, 1, -10), Size = UDim2.fromOffset(220, 16) })
	if CONFIG.AssistCredit ~= "" then
		label(front, CONFIG.AssistCredit, 11, "White", "medium", { AnchorPoint = V2(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.fromOffset(200, 14), TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 0.4 })
	end
	local status = label(front, "Iniciando", 12, "White", "medium", { AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -50), Size = UDim2.new(0.8, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 0.15 })
	local track = plain(front, { AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(240, 3), BackgroundTransparency = 0.82 })
	round().Parent = track
	local fill = plain(track, { Size = UDim2.fromScale(0.04, 1) })
	round().Parent = fill

	tween(curtain, 0.8, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	tween(line, 1.4, { Size = UDim2.fromOffset(250, 1) })
	local finalScale = centerScale.Scale
	centerScale.Scale = finalScale * 0.9
	tween(centerScale, 1.2, { Scale = finalScale })

	local clock_ = 0
	maid:add(RunService.RenderStepped:Connect(function(dt)
		clock_ = clock_ + dt
		if Motion.reduced then
			return
		end
		scene.Position = UDim2.new(0.5, math.sin(clock_ * 0.35) * 10, 0.5, math.cos(clock_ * 0.27) * 6)
		for _, s in ipairs(stars) do
			s.frame.BackgroundTransparency = s.base + (1 - s.base) * 0.5 * (0.5 + 0.5 * math.sin(clock_ * s.speed + s.phase))
		end
	end))

	local screen = { done = false }
	function screen.status(text)
		if not screen.done then
			status.Text = text
		end
	end
	function screen.progress(alpha)
		if not screen.done then
			tween(fill, 0.3, { Size = UDim2.fromScale(math.clamp(alpha, 0.04, 1), 1) })
		end
	end
	-- Se a imagem de fundo não carregar, troca pela paisagem desenhada
	function screen.checkArt()
		if art and art.Parent and Icons.status[CONFIG.Background] == "falhou" then
			art:Destroy() -- ficam as estrelas sobre fundo preto
		end
	end
	function screen.finish()
		if screen.done then
			return
		end
		screen.done = true
		tween(curtain, 0.35, { BackgroundTransparency = 0 }, Enum.EasingStyle.Sine)
		task.wait(Motion.reduced and 0 or 0.38)
		maid:clean()
		if Settings.get("device_mode") == "" then
			askDevice(curtain)
		end
		if not gui.Parent then
			return
		end
		Window.ready = true
		Window.set(true)
		tween(curtain, 0.45, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
		task.wait(Motion.reduced and 0 or 0.46)
		curtainGui:Destroy()
	end
	return screen
end

gui.Destroying:Connect(function()
	Input.cancel()
	Window.ready = false
	Server.canSave = false -- uma cópia destruída não grava mais nada
	Features.disableAll() -- restaura valores e desconecta recursos
	stopAnimation()
	Root:clean()
end)

local function boot()
	local made, screen = pcall(createLoading)
	if not made then
		warn("[HorizonHub] abertura indisponível: " .. tostring(screen))
		Window.ready = true
		Window.set(true)
		screen = { done = true, status = function() end, progress = function() end, checkArt = function() end, finish = function() end }
	end
	local start = os.clock()
	-- limite de segurança: o hub abre mesmo que alguma etapa trave
	task.delay(CONFIG.MaxLoading, function()
		screen.finish()
	end)
	local steps = {
		{ "Carregando imagens", function()
			Icons.preload(CONFIG.Background)
			screen.checkArt()
		end, 5 },
		{ "Preparando os controles", function()
			runIntegrations()
			Window.layout()
		end, 3 },
		{ "Identificando a experiência", Experience.detect, 3 },
	}
	-- Com servidor presente, lê as preferências antes de continuar; sem ele, procura em segundo plano
	if ReplicatedStorage:FindFirstChild("HorizonRemote") then
		table.insert(steps, { "Lendo suas preferências", function()
			Server.connect(3)
		end, 8 })
	else
		task.spawn(safe, Server.connect, 10)
	end
	for i, step in ipairs(steps) do
		screen.status(step[1])
		local ok, err, finished = withTimeout(step[3], step[2])
		if not ok then
			Log.last = step[1] .. ": " .. (finished and tostring(err) or "sem resposta")
			warn("[HorizonHub] " .. Log.last)
			screen.status(step[1] .. ": não concluído, continuando")
			task.wait(0.4)
		end
		screen.progress(i / #steps)
	end
	local minimum = (Settings.get("anim_on") and not Motion.reduced) and CONFIG.MinLoading or 0.4
	while os.clock() - start < minimum do
		task.wait(0.05)
	end
	screen.status("Pronto")
	screen.finish()
	local broken = 0
	for _, status in pairs(Icons.status) do
		if status == "falhou" then
			broken = broken + 1
		end
	end
	if broken > 0 and gui.Parent then
		notify(broken .. " imagem(ns) não carregaram. Veja Info.", "notifications")
	end
end

Pages.select("home")
Window.layout()
task.spawn(boot)

--[[
	HORIZON 1.0
	Tipo: LocalScript
	Local: StarterPlayer > StarterPlayerScripts

	Seções (Ctrl+F no "=== N."):
	  === 1. SERVIÇOS
	  === 2. CONFIGURAÇÃO E THEMEMANAGER (paletas, cores, ajustes)
	  === 3. UTILIDADES (componentes de base, rastreador de ponteiro)
	  === 4. ESTADO
	  === 5. GUI RAIZ E NOTIFICAÇÕES
	  === 6. JANELA BASE (GUI raiz, topo, barra lateral, conteúdo)
	  === 7. COMPONENTES (seção, texto, botão, alternar, controle deslizante, campo de texto)
	  === 8. MÓDULOS (recursos ligáveis e desligáveis)
	  === 9. ABAS (Início, Progressão, Chefes e Eventos, Itens e Equip., Frutas e Locais,
	             Utilidades, Módulos, Aparência, Config, Info)
	  === 10. LAYOUT, APLICAÇÃO DO TEMA, ABRIR/FECHAR
	  === 11. ABERTURA (Matrix/terminal) E INICIALIZAÇÃO

	Tema: um único hub. Escolher uma paleta (RED, WHITE/GREEN, Crimson, Ruby, Scarlet,
	Obsidian, Emerald) ou personalizar cores atualiza o menu inteiro na hora. Todos os
	componentes pegam as cores de THEME pelo nome do papel (R("Accent"), R("Bg"), ...), e
	ThemeManager.apply() recolore tudo o que foi registrado, sem comparar cores antigas.

	SALVAMENTO: removido nesta versão (será reconsiderado numa atualização futura). As
	preferências valem só nesta sessão (memória).
]]

----------------------------------------------------------------------
-- === 1. SERVIÇOS
----------------------------------------------------------------------
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")
local MarketplaceService = game:GetService("MarketplaceService")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
while not camera do
	task.wait()
	camera = workspace.CurrentCamera
end

----------------------------------------------------------------------
-- === 2. CONFIGURAÇÃO E THEMEMANAGER
----------------------------------------------------------------------
local CONFIG = {
	Name = "HORIZON",
	Version = "1.0",
	Edition = "UNIVERSAL",
	-- Identificador do build (fonte única: aparece na aba Info e no Output). Mude a cada versão entregue.
	Build = "2026-12-21.h1",
	ToggleKey = Enum.KeyCode.RightShift,
	SplashTime = 2.6,
	WindowHeight = 380,
	WideWidth = 620, -- layout normal (barra lateral com nomes)
	CompactWidth = 440, -- layout compacto (barra lateral só com ícones)
	-- Criador mostrado na abertura. UserId (número) carrega o avatar oficial do Roblox;
	-- Avatar ("rbxassetid://ID") usa uma imagem sua. 0 / vazio = sem avatar (usa marcador).
	Creator = { Name = "zyKyrazx", Role = "Criador", UserId = 0, Avatar = "" },
	-- true = a logo enviada é a versão BRANCA (o tema a recolore); false = usa as cores da imagem.
	LogoTint = true,
	-- UniverseId das experiências que VOCÊ verificou e autorizou. Vazio por padrão:
	-- o hub abre em qualquer experiência, mas só como interface (sem integrações de gameplay).
	AuthorizedUniverseIds = {},
}
print("[Horizon] " .. CONFIG.Name .. " " .. CONFIG.Version .. " build " .. CONFIG.Build)

-- >>> ÍCONES: PNGs brancos com fundo transparente (256x256, ~20-25% de margem), tingidos pelo tema.
-- ICON_ASSETS guarda os 32 IDs oficiais, cada um uma única vez. ICONS liga as chaves da interface
-- (abas, botões do topo e avisos) a esses IDs. Chave vazia = o ícone é desenhado pelo script
-- (ICON_SHAPES). Se uma imagem falhar ao carregar, o desenho por código assume sozinho.
-- Logo: PNG branco do Horizon (ICONS.Logo, uma única configuração), tingido pelo tema (CONFIG.LogoTint).
-- Chaves extras (Buscar, Excluir, Adicionar, Reproduzir, Pausar, Restaurar, Gerar, Aplicar) são os ícones dos botões e do campo de busca.
local ICON_ASSETS = {
	add = "rbxassetid://139224618113547",
	calendar = "rbxassetid://99710985085449",
	clock = "rbxassetid://98105362698278",
	close = "rbxassetid://114822702735977",
	confirm = "rbxassetid://95140456846494",
	crown = "rbxassetid://123859760554508",
	download = "rbxassetid://79284356816395",
	eye = "rbxassetid://110733300797707",
	fruit = "rbxassetid://97759465235746",
	gem = "rbxassetid://74842384095905",
	home = "rbxassetid://122245611438787",
	info = "rbxassetid://129759378766355",
	location = "rbxassetid://140696372853430",
	maximize = "rbxassetid://100104261663394",
	minimize = "rbxassetid://71443966910395",
	modules = "rbxassetid://101273720209358",
	notifications = "rbxassetid://124108240815593",
	palette = "rbxassetid://97664536937224",
	pause = "rbxassetid://118256542202940",
	performance = "rbxassetid://125987578428293",
	play = "rbxassetid://74384589137476",
	progress = "rbxassetid://89341238722031",
	refresh = "rbxassetid://121311402593611",
	remove = "rbxassetid://118132458854032",
	search = "rbxassetid://82126761932752",
	settings = "rbxassetid://133229216751834",
	swords = "rbxassetid://81584479398713",
	tasks = "rbxassetid://123653396171455",
	timer = "rbxassetid://72001448090723",
	trash = "rbxassetid://7901120567330",
	tuning = "rbxassetid://105849992222204",
	upload = "rbxassetid://132621088460089",
}

local ICONS = {
	Logo = "rbxassetid://123839598052707",
	Inicio = ICON_ASSETS.home,
	Progressao = ICON_ASSETS.progress,
	Bosses = ICON_ASSETS.crown,
	Items = ICON_ASSETS.swords,
	Fruits = ICON_ASSETS.fruit,
	Ferramentas = ICON_ASSETS.timer,
	Modulos = ICON_ASSETS.modules,
	Aparencia = ICON_ASSETS.palette,
	Config = ICON_ASSETS.settings,
	Info = ICON_ASSETS.info,
	Fechar = ICON_ASSETS.close,
	Minimizar = ICON_ASSETS.minimize,
	Expandir = ICON_ASSETS.maximize,
	Aviso = "", -- sem PNG equivalente: continua o desenho por código
	Erro = ICON_ASSETS.close,
	Sucesso = ICON_ASSETS.confirm,
	Buscar = ICON_ASSETS.search,
	Excluir = ICON_ASSETS.trash,
	Adicionar = ICON_ASSETS.add,
	Reproduzir = ICON_ASSETS.play,
	Pausar = ICON_ASSETS.pause,
	Restaurar = ICON_ASSETS.refresh,
	Gerar = ICON_ASSETS.download,
	Aplicar = ICON_ASSETS.upload,
}

-- Formas dos ícones numa grade de 64x64 (traço 5, pontas arredondadas).
-- "pl" = linha ou polilinha, "ci" = círculo (cx, cy, r), "rc" = retângulo (x, y, larg, alt, raio), "dt" = ponto.
local ICON_SHAPES = {
	Inicio = { {"pl", 10, 32, 32, 12, 54, 32}, {"pl", 16, 28, 16, 52, 48, 52, 48, 28}, {"pl", 27, 52, 27, 38, 37, 38, 37, 52} },
	Progressao = { {"rc", 10, 38, 12, 14, 2}, {"rc", 26, 28, 12, 24, 2}, {"rc", 42, 16, 12, 36, 2} },
	Bosses = { {"pl", 10, 46, 10, 22, 22, 34, 32, 16, 42, 34, 54, 22, 54, 46, 10, 46} },
	Items = { {"pl", 10, 10, 54, 54}, {"pl", 34, 50, 50, 34}, {"pl", 54, 10, 10, 54}, {"pl", 30, 50, 14, 34} }, -- espadas cruzadas
	Fruits = { {"pl", 32, 56, 24, 37.5, 22.2, 36, 20.6, 34.2, 19.4, 32.1, 18.6, 29.9, 18.1, 27.6, 18, 25.3, 18.3, 22.9, 19.1, 20.7, 20.1, 18.6, 21.5, 16.7, 23.3, 15.1, 25.2, 13.8, 27.4, 12.8, 29.6, 12.2, 32, 12, 34.4, 12.2, 36.6, 12.8, 38.8, 13.8, 40.7, 15.1, 42.5, 16.7, 43.9, 18.6, 44.9, 20.7, 45.7, 22.9, 46, 25.3, 45.9, 27.6, 45.4, 29.9, 44.6, 32.1, 43.4, 34.2, 41.8, 36, 40, 37.5, 32, 56}, {"ci", 32, 26, 5} },
	Ferramentas = { {"ci", 32, 36, 18}, {"pl", 32, 36, 32, 25}, {"pl", 32, 36, 40, 40}, {"pl", 26, 9, 38, 9}, {"pl", 32, 9, 32, 18} },
	Modulos = { {"pl", 32, 8, 52, 20, 52, 44, 32, 56, 12, 44, 12, 20, 32, 8}, {"pl", 12, 20, 32, 32, 52, 20}, {"pl", 32, 32, 32, 56} }, -- cubo
	Aparencia = { {"ci", 32, 32, 22}, {"dt", 22, 28}, {"dt", 32, 21}, {"dt", 42, 28}, {"dt", 43, 40} }, -- paleta
	Config = { {"ci", 32, 32, 14}, {"pl", 46, 32, 55, 32}, {"pl", 41.9, 41.9, 48.3, 48.3}, {"pl", 32, 46, 32, 55}, {"pl", 22.1, 41.9, 15.7, 48.3}, {"pl", 18, 32, 9, 32}, {"pl", 22.1, 22.1, 15.7, 15.7}, {"pl", 32, 18, 32, 9}, {"pl", 41.9, 22.1, 48.3, 15.7}, {"ci", 32, 32, 5} },
	Info = { {"ci", 32, 32, 22}, {"pl", 32, 30, 32, 44}, {"dt", 32, 21} },
	Fechar = { {"pl", 16, 16, 48, 48}, {"pl", 48, 16, 16, 48} },
	Minimizar = { {"pl", 14, 32, 50, 32} },
	Expandir = { {"pl", 10, 24, 10, 10, 24, 10}, {"pl", 40, 10, 54, 10, 54, 24}, {"pl", 54, 40, 54, 54, 40, 54}, {"pl", 24, 54, 10, 54, 10, 40} }, -- maximizar
	Aviso = { {"pl", 32, 10, 56, 52, 8, 52, 32, 10}, {"pl", 32, 24, 32, 38}, {"dt", 32, 45} },
	Erro = { {"ci", 32, 32, 22}, {"pl", 24, 24, 40, 40}, {"pl", 40, 24, 24, 40} },
	Sucesso = { {"ci", 32, 32, 22}, {"pl", 21, 33, 29, 41, 44, 25} },
}

local MAX_ITEMS = 40
local MAX_ITEM_LEN = 80

-- Cor a partir de matiz em graus, saturação e valor (0 a 1)
local function hsvDeg(h, s, v)
	return Color3.fromHSV((h % 360) / 360, s, v)
end
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Papéis editáveis pelo jogador (chave da paleta, rótulo exibido)
local THEME_ROLES = {
	{ key = "Accent", label = "Principal" },
	{ key = "Highlight", label = "Destaques" },
	{ key = "Bg", label = "Fundo" },
	{ key = "Panel", label = "Painéis" },
	{ key = "Text", label = "Texto" },
	{ key = "Border", label = "Bordas" },
	{ key = "Header", label = "Cabeçalho" },
	{ key = "Button", label = "Botões" },
	{ key = "Control", label = "Controles" },
	{ key = "Icon", label = "Ícones" },
}

-- Chaves que recebem o ajuste de brilho
local SURFACE_KEYS = { "Bg", "Panel", "Sidebar", "Row", "RowHover", "Input", "Border", "Off" }

local PRESET_ORDER = { "OBSIDIAN", "WHITE", "RED", "CRIMSON", "RUBY", "SCARLET", "EMERALD" }
local PRESETS = {}

local function darkPreset(label, accent, extra)
	local p = {
		label = label,
		light = false,
		Bg = rgb(8, 8, 10),
		Panel = rgb(18, 18, 21),
		Sidebar = rgb(12, 12, 14),
		Row = rgb(26, 26, 30),
		RowHover = rgb(36, 36, 42),
		Input = rgb(11, 11, 14),
		Border = rgb(48, 48, 55),
		Off = rgb(50, 50, 56),
		Text = rgb(245, 245, 247),
		SubText = rgb(218, 218, 224),
		Muted = rgb(152, 152, 160),
		OnAccent = rgb(255, 255, 255),
		Accent = accent,
	}
	-- Superfícies com um toque da cor do tema: preto avermelhado no tema principal, em vez de cinza neutro
	for key, amount in pairs({ Bg = 0.05, Panel = 0.07, Sidebar = 0.08, Row = 0.09, RowHover = 0.12, Input = 0.05, Border = 0.14, Off = 0.10 }) do
		p[key] = p[key]:Lerp(accent, amount)
	end
	for k, v in pairs(extra or {}) do
		p[k] = v
	end
	return p
end

local function lightPreset(label, accent, extra)
	local p = {
		label = label,
		light = true,
		Bg = rgb(238, 241, 238),
		Panel = rgb(255, 255, 255),
		Sidebar = rgb(224, 231, 224),
		Row = rgb(247, 249, 247),
		RowHover = rgb(230, 237, 230),
		Input = rgb(255, 255, 255),
		Border = rgb(190, 202, 190),
		Off = rgb(190, 200, 190),
		Text = rgb(20, 28, 22),
		SubText = rgb(52, 64, 55),
		Muted = rgb(112, 124, 114),
		OnAccent = rgb(255, 255, 255),
		Accent = accent,
	}
	for k, v in pairs(extra or {}) do
		p[k] = v
	end
	return p
end

PRESETS.RED = darkPreset("RED", hsvDeg(354, 0.85, 0.92))
PRESETS.WHITE = lightPreset("WHITE/GREEN", hsvDeg(138, 0.72, 0.66))
PRESETS.CRIMSON = darkPreset("Crimson", hsvDeg(348, 0.9, 0.85), {
	Bg = rgb(10, 6, 8), Panel = rgb(22, 12, 16), Sidebar = rgb(16, 9, 12),
	Row = rgb(32, 18, 23), RowHover = rgb(44, 24, 31), Border = rgb(70, 30, 40),
})
PRESETS.RUBY = darkPreset("Ruby", hsvDeg(340, 0.8, 0.8), {
	Bg = rgb(12, 8, 10), Border = rgb(60, 36, 44),
})
PRESETS.SCARLET = darkPreset("Scarlet", hsvDeg(4, 0.9, 1))
PRESETS.OBSIDIAN = darkPreset("Obsidian", rgb(170, 176, 188), {
	Bg = rgb(6, 6, 7), Panel = rgb(20, 20, 23), Border = rgb(56, 58, 66), OnAccent = rgb(10, 10, 12),
})
PRESETS.EMERALD = darkPreset("Emerald", hsvDeg(150, 0.75, 0.8))

local ThemeManager = {}
ThemeManager.state = {
	preset = "OBSIDIAN", -- padrão neutro; o vermelho (RED, Crimson, Ruby, Scarlet) é só uma opção de tema
	custom = {}, -- papel -> { h = 0..359, s = 0..100, v = 0..100 }
	opacity = 100, -- opacidade do painel (70 a 100)
	brightness = 0, -- ajuste de brilho das superfícies (-30 a 30)
	glow = 100, -- intensidade dos destaques e brilhos (0 a 100)
	anim = true, -- animação de abertura
}

local function customColor(c)
	return Color3.fromHSV((c.h % 360) / 360, c.s / 100, c.v / 100)
end

-- Monta a paleta final: predefinição, cores personalizadas, brilho e derivados.
function ThemeManager.build(st)
	local base = PRESETS[st.preset] or PRESETS.OBSIDIAN
	local p = {}
	for k, v in pairs(base) do
		p[k] = v
	end
	local c = st.custom or {}
	for _, r in ipairs(THEME_ROLES) do
		if c[r.key] then
			p[r.key] = customColor(c[r.key])
		end
	end

	-- Brilho ajusta só as superfícies, sem mexer no texto
	if st.brightness ~= 0 then
		local d = st.brightness / 100
		for _, k in ipairs(SURFACE_KEYS) do
			local h, s, v = p[k]:ToHSV()
			p[k] = Color3.fromHSV(h, s, math.clamp(v + d, 0, 1))
		end
	end

	-- Variações derivadas da cor principal (recalculadas quando ela muda)
	local ah, as, av = p.Accent:ToHSV()
	if p.light then
		p.AccentLight = Color3.fromHSV(ah, as, math.max(av * 0.8, 0.3))
		p.AccentDark = Color3.fromHSV(ah, as, av * 0.7)
		p.AccentDeep = Color3.fromHSV(ah, as, av * 0.35)
		p.Highlight = p.AccentDark
	else
		p.AccentLight = Color3.fromHSV(ah, as * 0.5, 1)
		p.AccentDark = Color3.fromHSV(ah, as, av * 0.6)
		p.AccentDeep = Color3.fromHSV(ah, as, av * 0.3)
		p.Highlight = p.AccentLight
	end
	if c.Highlight then
		p.Highlight = customColor(c.Highlight)
	end
	-- Papéis com padrão derivado (cada um pode ser personalizado individualmente)
	p.Header = p.Header or p.Bg
	p.Button = p.Button or p.AccentDark
	p.Control = p.Control or p.Accent
	p.Icon = p.Icon or p.SubText
	local bh, bs, bv = p.Button:ToHSV()
	p.ButtonHover = Color3.fromHSV(bh, bs, math.clamp(p.light and (bv * 0.85) or (bv * 1.25 + 0.05), 0, 1))
	return p
end

local THEME = {}
for k, v in pairs(ThemeManager.build(ThemeManager.state)) do
	THEME[k] = v
end

local TOP_H = 44

-- Identificação da experiência atual. Nunca bloqueia o hub: apenas informa e decide
-- quais módulos são compatíveis. Não há IDs de jogos de terceiros neste arquivo.
local Experience = {
	placeId = game.PlaceId,
	universeId = game.GameId,
	name = nil,
	listeners = {}, -- funções chamadas quando o nome da experiência fica disponível
}

function Experience.isAuthorized()
	for _, id in ipairs(CONFIG.AuthorizedUniverseIds) do
		if id == Experience.universeId then
			return true
		end
	end
	return false
end

function Experience.statusText()
	if Experience.universeId == 0 then
		return "experiência não identificada (ambiente local ou não publicado): modo universal"
	elseif Experience.isAuthorized() then
		return "experiência autorizada: integrações específicas permitidas"
	end
	return "modo universal: somente interface, sem integrações de gameplay"
end

function Experience.detect()
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
		Experience.name = info.Name
	else
		local okName, n = pcall(function()
			return game.Name
		end)
		Experience.name = (okName and type(n) == "string" and n ~= "") and n or "Experiência desconhecida"
	end
	for _, fn in ipairs(Experience.listeners) do
		pcall(fn)
	end
end

----------------------------------------------------------------------
-- === 3. UTILIDADES
----------------------------------------------------------------------

-- Marcador de papel de cor: R("Accent") usa a cor atual da paleta e fica registrado
-- para ser recolorido quando o tema muda.
local function R(role)
	return { role = role }
end
local themed = {} -- { inst, prop, role }
local refreshers = {} -- funções que reaplicam o estado visual após troca de tema
local glowList = {} -- { inst, base } dos brilhos da janela

local function new(className, props, children)
	local inst = Instance.new(className)
	local parent
	if props then
		for k, v in pairs(props) do
			if k == "Parent" then
				parent = v
			elseif type(v) == "table" and v.role then
				inst[k] = THEME[v.role]
				table.insert(themed, { inst = inst, prop = k, role = v.role })
			else
				inst[k] = v
			end
		end
	end
	if children then
		for _, c in ipairs(children) do
			c.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function tween(inst, time, props, style, dir)
	local tw = TweenService:Create(
		inst,
		TweenInfo.new(time, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

local function corner(r)
	return new("UICorner", { CornerRadius = UDim.new(0, r) })
end

local function round()
	return new("UICorner", { CornerRadius = UDim.new(1, 0) })
end

local function stroke(role, thickness, transparency)
	return new("UIStroke", {
		Color = R(role or "Border"),
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

-- Transparência de um brilho conforme a intensidade escolhida (0 a 100)
local function glowT(base)
	return 1 - (1 - base) * (ThemeManager.state.glow / 100)
end

local function label(parent, text, size, role, font, extra)
	local props = {
		Parent = parent,
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		TextColor3 = R(role or "Text"),
		Font = font or Enum.Font.GothamMedium,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.new(1, 0, 0, size + 4),
	}
	if extra then
		for k, v in pairs(extra) do
			props[k] = v
		end
	end
	return new("TextLabel", props)
end

-- Ícones: usa o PNG (ICONS[chave]) se houver ID; senão desenha a forma de ICON_SHAPES com Frames.
local Icons = {
	parts = setmetatable({}, { __mode = "k" }),
	images = setmetatable({}, { __mode = "k" }),
	boxes = setmetatable({}, { __mode = "k" }), -- todas as caixas de ícone (para refazê-las após a correção)
}

function Icons.draw(box, key, size, role)
	local parts = {}
	Icons.parts[box] = parts
	local shapes = ICON_SHAPES[key]
	if not shapes then
		return
	end
	local k = size / 64
	local w = math.max(2, 6 * k)
	local function line(x1, y1, x2, y2)
		local dx, dy = (x2 - x1) * k, (y2 - y1) * k
		local f = new("Frame", {
			Parent = box,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((x1 + x2) / 2 * k, (y1 + y2) / 2 * k),
			Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + w, w),
			Rotation = math.deg(math.atan2(dy, dx)),
			BackgroundColor3 = R(role),
			BorderSizePixel = 0,
		}, { round() })
		table.insert(parts, { inst = f, prop = "BackgroundColor3" })
	end
	for _, sh in ipairs(shapes) do
		local kind = sh[1]
		if kind == "pl" then
			for i = 2, #sh - 3, 2 do
				line(sh[i], sh[i + 1], sh[i + 2], sh[i + 3])
			end
		elseif kind == "ci" then
			local d = math.max(2 * sh[4] * k - w, 2)
			local c = new("Frame", {
				Parent = box,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(sh[2] * k, sh[3] * k),
				Size = UDim2.fromOffset(d, d),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, { round() })
			local s = stroke(role, w, 0)
			s.Parent = c
			table.insert(parts, { inst = s, prop = "Color" })
		elseif kind == "rc" then
			local r = new("Frame", {
				Parent = box,
				Position = UDim2.fromOffset(sh[2] * k + w / 2, sh[3] * k + w / 2),
				Size = UDim2.fromOffset(math.max(sh[4] * k - w, 2), math.max(sh[5] * k - w, 2)),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, { corner(math.max(sh[6] * k, 0)) })
			local s = stroke(role, w, 0)
			s.Parent = r
			table.insert(parts, { inst = s, prop = "Color" })
		elseif kind == "dt" then
			local d = w * 1.5
			local f = new("Frame", {
				Parent = box,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(sh[2] * k, sh[3] * k),
				Size = UDim2.fromOffset(d, d),
				BackgroundColor3 = R(role),
				BorderSizePixel = 0,
			}, { round() })
			table.insert(parts, { inst = f, prop = "BackgroundColor3" })
		end
	end
end

-- Pinta o ícone (imagem ou formas) com uma cor
function Icons.tint(obj, color)
	local img = Icons.images[obj]
	if img then
		img.ImageColor3 = color
	end
	for _, e in ipairs(Icons.parts[obj] or {}) do
		e.inst[e.prop] = color
	end
end

-- Cada ícone é uma caixa size x size. Dentro dela fica a imagem (PNG) ou, se não houver ID ou a
-- imagem falhar, o desenho por código. O ImageLabel é maior que a caixa porque o PNG tem margem
-- transparente: assim o DESENHO ocupa o tamanho pedido e continua centralizado.
local ICON_IMG_SCALE = 1.4
local ICON_WARN_COLOR = Color3.fromRGB(255, 176, 32) -- ponto âmbar: aparece SÓ quando um PNG falhou
local iconLoaded = {} -- id -> true (carregou) | false (Failure permanente); evita repetir a verificação
local iconStatus = {} -- id -> "Success" | "Failure" | "TimedOut" (resposta do Roblox; usado em Info -> Assets)
local iconInfo = {} -- id -> { typeId, name } (consultado só para os PNGs que falharam; apenas para informar)

-- Ícone desenhado por código porque o PNG falhou: recebe um ponto âmbar para a falha ficar visível
local function markIconFailed(box, size)
	local d = math.max(5, math.floor(size * 0.32))
	new("Frame", {
		Name = "FailMark",
		Parent = box,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(d, d),
		BackgroundColor3 = ICON_WARN_COLOR,
		BorderSizePixel = 0,
		ZIndex = 20,
	}, { round() })
end

-- Pergunta ao Roblox se a imagem carregou e registra o status real. onFail() só roda quando o Roblox
-- informa Failure ou TimedOut; sem resposta (API indisponível) a imagem continua carregando normalmente.
local function watchImage(img, id, onFail)
	if iconStatus[id] ~= nil then
		return
	end
	task.spawn(function()
		local failedNow = false
		pcall(function()
			ContentProvider:PreloadAsync({ img }, function(_, status)
				pcall(function()
					if status == Enum.AssetFetchStatus.Success then
						iconLoaded[id] = true
						iconStatus[id] = "Success"
					elseif status == Enum.AssetFetchStatus.Failure then
						iconLoaded[id] = false
						iconStatus[id] = "Failure"
						failedNow = true
					elseif status == Enum.AssetFetchStatus.TimedOut then
						iconStatus[id] = "TimedOut" -- pode funcionar depois: sem falha permanente
						failedNow = true
					end
				end)
			end)
		end)
		if failedNow and img.Parent then
			onFail()
		end
	end)
end

local function buildIcon(box, key, size, role)
	box:SetAttribute("IconKey", key)
	Icons.boxes[box] = true
	local id = ICONS[key]
	if id and id ~= "" and iconLoaded[id] ~= false then
		local px = math.floor(size * ICON_IMG_SCALE + 0.5)
		local img = new("ImageLabel", {
			Name = "IconImage",
			Parent = box,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(px, px),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = id,
			ImageColor3 = R(role),
			ScaleType = Enum.ScaleType.Fit,
		})
		Icons.images[box] = img
		watchImage(img, id, function()
			if img.Parent == box then
				local color = img.ImageColor3
				img:Destroy()
				if Icons.images[box] == img then
					Icons.images[box] = nil
				end
				Icons.draw(box, key, size, role)
				Icons.tint(box, color)
				markIconFailed(box, size)
			end
		end)
	else
		Icons.draw(box, key, size, role)
		if id and id ~= "" then
			markIconFailed(box, size) -- tem ID, mas já se sabe que falhou
		end
	end
end

local function makeIcon(parent, key, size, role, extra)
	local box = new("Frame", {
		Parent = parent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(size, size),
	})
	box:SetAttribute("IconSize", size)
	box:SetAttribute("IconRole", role or "Text")
	buildIcon(box, key, size, role or "Text")
	if extra then
		for k, v in pairs(extra) do
			box[k] = v
		end
	end
	return box
end

local function setIconKey(obj, key)
	for _, c in ipairs(obj:GetChildren()) do
		c:Destroy()
	end
	Icons.images[obj] = nil
	buildIcon(obj, key, obj:GetAttribute("IconSize") or 16, obj:GetAttribute("IconRole") or "Text")
end

-- Ícone à esquerda de um botão de texto: o UIPadding abre espaço para o ícone e a posição compensa o recuo
local function btnIcon(btn, key, size, role)
	new("UIPadding", { Parent = btn, PaddingLeft = UDim.new(0, size + 4) })
	return makeIcon(btn, key, size, role or "OnAccent", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8 - (size + 4), 0.5, 0),
		ZIndex = 3,
	})
end

local orderCounter = setmetatable({}, { __mode = "k" })
local function nextOrder(parent)
	orderCounter[parent] = (orderCounter[parent] or 0) + 1
	return orderCounter[parent]
end

local function safe(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[HORIZON] erro em callback: " .. tostring(err))
	end
end

local function trimText(s)
	s = string.gsub(s, "^%s+", "")
	s = string.gsub(s, "%s+$", "")
	return s
end

local function hover(btn, normalKey, overKey)
	btn.MouseEnter:Connect(function()
		tween(btn, 0.15, { BackgroundColor3 = THEME[overKey] })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, 0.15, { BackgroundColor3 = THEME[normalKey] })
	end)
end

local function ripple(button)
	button.ClipsDescendants = true
	button.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local inset = GuiService:GetGuiInset()
		local rel = Vector2.new(input.Position.X, input.Position.Y) + inset - button.AbsolutePosition
		local px = math.clamp(rel.X / math.max(button.AbsoluteSize.X, 1), 0, 1)
		local py = math.clamp(rel.Y / math.max(button.AbsoluteSize.Y, 1), 0, 1)
		local r = new("Frame", {
			Parent = button,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(px, py),
			Size = UDim2.fromScale(0, 0),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			BackgroundColor3 = R("Accent"),
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, { round() })
		tween(r, 0.55, { Size = UDim2.fromScale(2.4, 2.4), BackgroundTransparency = 1 })
		task.delay(0.6, function()
			r:Destroy()
		end)
	end)
end

----------------------------------------------------------------------
-- RASTREADOR DE PONTEIRO
-- Cada controle acompanha UM único input (o dedo ou botão que começou o gesto).
-- Outros dedos são ignorados, e as conexões existem só durante o gesto.
----------------------------------------------------------------------
local activeGestures = {}

local function trackPointer(handle, cb)
	local active, startPos, conns, finishFn

	local function finish()
		if not active then
			return
		end
		active = nil
		for _, c in ipairs(conns or {}) do
			c:Disconnect()
		end
		conns = nil
		activeGestures[finishFn] = nil
		if cb.ended then
			safe(cb.ended)
		end
	end
	finishFn = finish

	handle.InputBegan:Connect(function(input)
		if active then
			return
		end
		local t = input.UserInputType
		if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
			return
		end
		active = input
		startPos = input.Position
		activeGestures[finishFn] = true
		if cb.began then
			safe(cb.began, input)
		end

		conns = {
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
					finish()
				elseif t == Enum.UserInputType.Touch and active == input then
					safe(cb.moved, input, input.Position - startPos)
				end
			end),
			UserInputService.InputEnded:Connect(function(i)
				if i == active or (t == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseButton1) then
					finish()
				end
			end),
		}
		if t == Enum.UserInputType.MouseButton1 then
			table.insert(
				conns,
				UserInputService.InputChanged:Connect(function(i)
					if active and i.UserInputType == Enum.UserInputType.MouseMovement then
						safe(cb.moved, i, i.Position - startPos)
					end
				end)
			)
		end
	end)
	return finish
end

local function cancelAllGestures()
	local list = {}
	for f in pairs(activeGestures) do
		table.insert(list, f)
	end
	for _, f in ipairs(list) do
		f()
	end
end

local function clampIntoView(target)
	local vp = camera.ViewportSize
	local pos, size = target.AbsolutePosition, target.AbsoluteSize
	local maxX = vp.X - size.X
	local maxY = vp.Y - size.Y
	local nx = (maxX < 0) and (maxX / 2) or math.clamp(pos.X, 0, maxX)
	local ny = (maxY < 0) and (maxY / 2) or math.clamp(pos.Y, 0, maxY)
	local dx, dy = nx - pos.X, ny - pos.Y
	if math.abs(dx) > 0.5 or math.abs(dy) > 0.5 then
		local p = target.Position
		target.Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset + dy)
	end
end

local function makeDraggable(handle, target)
	local state = { moved = false }
	local startPos
	trackPointer(handle, {
		began = function()
			state.moved = false
			startPos = target.Position
		end,
		moved = function(_, delta)
			if delta.Magnitude > 6 then
				state.moved = true
			end
			if state.moved then
				target.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
				clampIntoView(target)
			end
		end,
	})
	return state
end

-- Logo: usa a imagem (ICONS.Logo) quando houver ID; senão desenha um símbolo interno de 8 pétalas.
-- O PNG da logo é 1536x1024 e o desenho ocupa ~83% da largura, centrado em (50,4%; 48,3%). O ImageLabel é
-- ampliado e deslocado para o DESENHO preencher a caixa quadrada, sem distorcer (ScaleType.Stretch com a
-- proporção exata do arquivo). Cor: papel "Text" (branco nos temas escuros, escuro no tema claro).
local LOGO = { w = 1536, h = 1024, cx = 0.5039, cy = 0.4834, fw = 0.8268 }
local function createLogo(parent, size, _, extra)
	local frame = new("Frame", {
		Parent = parent,
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	})
	if extra then
		for k, v in pairs(extra) do
			frame[k] = v
		end
	end
	-- Desenho de reserva (planeta com anel): usado se a imagem falhar ou não houver ID
	local function drawFallback()
		local t = math.max(1.5, size * 0.07)
		new("Frame", {
			Parent = frame,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size * 0.6, size * 0.6),
			BackgroundTransparency = 1,
		}, { round(), stroke("Text", t, 0) })
		new("Frame", {
			Parent = frame,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(size * 0.98, size * 0.3),
			Rotation = -22,
			BackgroundTransparency = 1,
		}, { round(), stroke("Text", t, 0) })
	end
	local id = ICONS.Logo
	if id ~= "" and iconLoaded[id] ~= false then
		local widthScale = 1 / LOGO.fw
		local img = new("ImageLabel", {
			Name = "LogoImage",
			Parent = frame,
			AnchorPoint = Vector2.new(LOGO.cx, LOGO.cy),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(widthScale, widthScale * LOGO.h / LOGO.w),
			BackgroundTransparency = 1,
			Image = id,
			ImageColor3 = CONFIG.LogoTint and R("Text") or Color3.new(1, 1, 1),
			ScaleType = Enum.ScaleType.Stretch,
		})
		watchImage(img, id, function()
			img:Destroy()
			drawFallback()
			markIconFailed(frame, size)
		end)
	else
		drawFallback()
		if id ~= "" then
			markIconFailed(frame, size)
		end
	end
	return frame
end
----------------------------------------------------------------------
-- === 4. ESTADO
----------------------------------------------------------------------
local opened = false
local busy = true
local minimized = false
local userScale = 1
local currentTab
local compactLayout = false

local values = {} -- chave -> valor atual (usado pelo código de configuração e pelas listas)
local registry = {} -- chave -> { Type, Set, Default, NoReset }
local searchables = {} -- página -> { { frame, key, section, dyn } }
local tabs = {}

local refreshHeartbeat
local updateScale
local selectTab
-- Ponte para a aba Aparência (evita locais de nível superior extras; limite do Luau: 200)
local AP = {}
-- Ponte entre abas (cartões do Início, estatísticas e rastreadores)
local Trk = {}

----------------------------------------------------------------------
-- === 5. GUI RAIZ E NOTIFICAÇÕES
-- (o salvamento foi removido nesta versão; as preferências ficam em memória)
----------------------------------------------------------------------
for _, name in ipairs({ "Horizon", "HorizonIntroBG", "HyraHub", "KyraHub", "HyraHubIntroBG" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
local legacyBlur = Lighting:FindFirstChild("KyraHubBlur")
if legacyBlur then
	legacyBlur:Destroy()
end

local gui = new("ScreenGui", {
	Name = "Horizon",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 100,
	Parent = playerGui,
})

-- Camada de fundo da abertura: ScreenGui próprio em tela cheia (existe só durante a abertura).
-- Todos os caminhos de encerramento (fim normal, erro e rede de segurança) passam por destroyIntro().
local introBG
local function destroyIntro()
	local old = gui:FindFirstChild("Intro")
	if old then
		old:Destroy()
	end
	if introBG then
		introBG:Destroy()
		introBG = nil
	end
end

local currentToast
local function notify(text, kind)
	if currentToast then
		currentToast:Destroy()
	end
	local toast = new("Frame", {
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 40),
		Size = UDim2.fromOffset(290, 38),
		BackgroundColor3 = R("Panel"),
		ZIndex = 60,
	}, { corner(10), stroke("Accent", 1.5, 0.15) })
	currentToast = toast
	makeIcon(toast, kind or "Sucesso", 18, "AccentLight", { Position = UDim2.fromOffset(9, 10), ZIndex = 61 })
	label(toast, text, 13, "Text", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(32, 0),
		Size = UDim2.new(1, -40, 1, 0),
		ZIndex = 61,
	})
	tween(toast, 0.4, { Position = UDim2.new(0.5, 0, 1, -26) }, Enum.EasingStyle.Back)
	task.delay(2.4, function()
		if toast.Parent then
			tween(toast, 0.3, { Position = UDim2.new(0.5, 0, 1, 50) })
			task.wait(0.35)
			toast:Destroy()
		end
	end)
end

----------------------------------------------------------------------
-- === 6. JANELA BASE
----------------------------------------------------------------------
local function defaultPosition()
	return UDim2.new(0.5, 0, 0.5, GuiService:GetGuiInset().Y / 2)
end

local scaler = new("Frame", {
	Name = "Scaler",
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = defaultPosition(),
	Size = UDim2.fromOffset(CONFIG.WideWidth, CONFIG.WindowHeight),
	BackgroundTransparency = 1,
	Visible = false,
})
local responsiveScale = new("UIScale", { Parent = scaler })

local holder = new("Frame", {
	Name = "Holder",
	Parent = scaler,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
})
local animScale = new("UIScale", { Parent = holder, Scale = 0.92 })

local shadow = new("Frame", {
	Name = "Shadow",
	Parent = holder,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 5),
	Size = UDim2.new(1, 6, 1, 6),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, { corner(14) })

local glowOuter = new("Frame", {
	Name = "GlowOuter",
	Parent = holder,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, 8, 1, 8),
	BackgroundTransparency = 1,
}, { corner(15) })
local glowStrokeOuter = stroke("Highlight", 4, 1)
glowStrokeOuter.Parent = glowOuter

local glowInner = new("Frame", {
	Name = "GlowInner",
	Parent = holder,
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
}, { corner(12) })
local glowStrokeInner = stroke("Highlight", 2, 1)
glowStrokeInner.Parent = glowInner

table.insert(glowList, { inst = glowStrokeOuter, base = 0.86 })
table.insert(glowList, { inst = glowStrokeInner, base = 0.1 })

local window = new("CanvasGroup", {
	Name = "Window",
	Parent = holder,
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	GroupTransparency = 1,
	Active = true,
}, { corner(12) })

local windowBg = new("Frame", {
	Name = "Bg",
	Parent = window,
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = R("Panel"),
	BorderSizePixel = 0,
	ZIndex = 1,
}, { corner(12), stroke("Accent", 1.5, 0.55) })

-- Cabeçalho
local topbar = new("Frame", {
	Name = "TopBar",
	Parent = window,
	Size = UDim2.new(1, 0, 0, TOP_H),
	BackgroundColor3 = R("Header"),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 2,
})
new("Frame", {
	Parent = topbar,
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(1, 0, 0, 2),
	BackgroundColor3 = R("Accent"),
	BorderSizePixel = 0,
})

createLogo(topbar, 28, UDim.new(0, 7), { Position = UDim2.fromOffset(10, 8) })

local titleLbl = label(topbar, CONFIG.Name, 16, "Text", Enum.Font.GothamBlack, {
	Position = UDim2.fromOffset(46, 0),
	Size = UDim2.new(0, 110, 1, 0),
})

local versionWidth = math.max(30, #CONFIG.Version * 7 + 14)
local versionBadge = new("Frame", {
	Parent = topbar,
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 156, 0.5, 0),
	Size = UDim2.fromOffset(versionWidth, 18),
	BackgroundColor3 = R("AccentDeep"),
	BorderSizePixel = 0,
}, { corner(5) })
label(versionBadge, CONFIG.Version, 11, "OnAccent", Enum.Font.GothamBlack, {
	Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
})

local editionLbl = label(topbar, CONFIG.Edition, 10, "Muted", Enum.Font.GothamBold, {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 156 + versionWidth + 8, 0.5, 0),
	Size = UDim2.fromOffset(120, 14),
})
-- O rótulo mostra o nome da experiência atual assim que ela é identificada
table.insert(Experience.listeners, function()
	local n = Experience.name
	if n and n ~= "" then
		editionLbl.Text = string.upper(string.sub(n, 1, 22))
	end
end)

local function topButton(iconKey, xOffset)
	local b = new("TextButton", {
		Parent = topbar,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, xOffset, 0.5, 0),
		Size = UDim2.fromOffset(30, 28),
		BackgroundColor3 = R("Button"),
		Text = "",
		AutoButtonColor = false,
	}, { corner(7) })
	local icon = makeIcon(b, iconKey, 16, "OnAccent", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	hover(b, "Button", "ButtonHover")
	ripple(b)
	return b, icon
end
local closeBtn = topButton("Fechar", -10)
local minBtn, minIcon = topButton("Minimizar", -46)

-- Barra lateral
local sidebar = new("Frame", {
	Name = "Sidebar",
	Parent = window,
	Position = UDim2.fromOffset(0, TOP_H),
	Size = UDim2.new(0, 152, 1, -TOP_H),
	BackgroundColor3 = R("Sidebar"),
	BorderSizePixel = 0,
	ZIndex = 2,
})
new("Frame", {
	Parent = sidebar,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.new(0, 1, 1, 0),
	BackgroundColor3 = R("Border"),
	BorderSizePixel = 0,
})
local tabList = new("ScrollingFrame", {
	Parent = sidebar,
	Size = UDim2.new(1, 0, 1, -66),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = R("Accent"),
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
})
local keyHint = label(sidebar, "Tecla: " .. CONFIG.ToggleKey.Name, 10, "Muted", Enum.Font.GothamBold, {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 14, 1, -8),
	Size = UDim2.new(1, -20, 0, 16),
})

-- Perfil do criador: fica fixo na base da barra lateral (a lista de abas rola acima dele).
-- Avatar do Roblox quando disponível; senão, a inicial do nome. Botão de configurações abre a aba Config.
local layoutSidebar
do
	local PROFILE_H = { wide = 50, compact = 76 }
	local profile = new("Frame", {
		Name = "Profile",
		Parent = sidebar,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -8),
		Size = UDim2.new(1, -16, 0, PROFILE_H.wide),
		BackgroundColor3 = R("Row"),
		BorderSizePixel = 0,
		ZIndex = 3,
	}, { corner(10), stroke("Border", 1, 0) })
	local avatarBox = new("Frame", {
		Name = "Avatar",
		Parent = profile,
		Position = UDim2.fromOffset(8, 10),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = R("AccentDeep"),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 4,
	}, { round(), stroke("Highlight", 1.5, 0) })
	local avatarInitial = label(avatarBox, string.upper(string.sub(CONFIG.Creator.Name, 1, 1)), 14, "AccentLight", Enum.Font.GothamBlack, {
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	})
	local avatarImg = new("ImageLabel", {
		Parent = avatarBox,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		Visible = false,
		ZIndex = 6,
	})
	local profileName = label(profile, CONFIG.Creator.Name, 11, "Text", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(44, 10),
		Size = UDim2.new(1, -78, 0, 15),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	})
	local profileRole = label(profile, CONFIG.Creator.Role or "Criador", 10, "AccentLight", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(44, 25),
		Size = UDim2.new(1, -78, 0, 14),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	})
	local menuHeader = new("Frame", {
		Name = "MenuHeader",
		Parent = tabList,
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
	})
	label(menuHeader, "MENU", 10, "Muted", Enum.Font.GothamBlack, {
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -10, 0, 14),
	})
	local gearBtn = new("TextButton", {
		Name = "Settings",
		Parent = profile,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = R("RowHover"),
		Text = "",
		AutoButtonColor = false,
		ZIndex = 4,
	}, { corner(8) })
	makeIcon(gearBtn, "Config", 16, "SubText", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 5,
	})
	hover(gearBtn, "RowHover", "Button")
	ripple(gearBtn)
	gearBtn.MouseButton1Click:Connect(function()
		selectTab("Config")
	end)

	-- Avatar: imagem configurada > avatar do Roblox da conta do criador (por UserId ou pelo nome).
	-- Se nada carregar, fica a inicial. Nunca usa o avatar de outra conta.
	task.spawn(function()
		local image = CONFIG.Creator.Avatar
		if image == nil or image == "" then
			local userId = CONFIG.Creator.UserId
			if userId == 0 then
				local okId, found = pcall(function()
					return Players:GetUserIdFromNameAsync(CONFIG.Creator.Name)
				end)
				userId = okId and found or 0
			end
			if userId ~= 0 then
				local okThumb, content, ready = pcall(function()
					return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
				end)
				if okThumb and content and content ~= "" and ready ~= false then
					image = content
				end
			end
		end
		if image and image ~= "" and avatarImg.Parent then
			avatarImg.Image = image
			avatarImg.Visible = true
			avatarInitial.Visible = false
		end
	end)

	-- Layout largo (nomes) ou compacto (só avatar e engrenagem). Reserva espaço na lista de abas.
	layoutSidebar = function(compact)
		local h = compact and PROFILE_H.compact or PROFILE_H.wide
		local hintOn = (not compact) and not UserInputService.TouchEnabled
		profile.Position = UDim2.new(0, compact and 6 or 8, 1, -8)
		profile.Size = UDim2.new(1, compact and -12 or -16, 0, h)
		avatarBox.Position = compact and UDim2.fromOffset(7, 8) or UDim2.fromOffset(8, 10)
		profileName.Visible = not compact
		profileRole.Visible = not compact
		menuHeader.Visible = not compact
		gearBtn.AnchorPoint = compact and Vector2.new(0.5, 0) or Vector2.new(1, 0.5)
		gearBtn.Position = compact and UDim2.new(0.5, 0, 0, 44) or UDim2.new(1, -6, 0.5, 0)
		gearBtn.Size = compact and UDim2.fromOffset(30, 24) or UDim2.fromOffset(26, 26)
		tabList.Size = UDim2.new(1, 0, 1, -(h + 16 + (hintOn and 16 or 0)))
		keyHint.Visible = hintOn
		keyHint.Position = UDim2.new(0, 14, 1, -(h + 12))
	end
	layoutSidebar(false)
end

-- Área de conteúdo: busca no topo e páginas abaixo
local contentArea = new("Frame", {
	Name = "Content",
	Parent = window,
	Position = UDim2.fromOffset(152, TOP_H),
	Size = UDim2.new(1, -152, 1, -TOP_H),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 2,
})
local searchRow = new("Frame", {
	Parent = contentArea,
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundTransparency = 1,
})
local searchBox = new("TextBox", {
	Name = "Search",
	Parent = searchRow,
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.5, 0),
	Size = UDim2.new(1, -28, 0, 26),
	BackgroundColor3 = R("Input"),
	Text = "",
	PlaceholderText = "Buscar nesta aba...",
	PlaceholderColor3 = R("Muted"),
	TextColor3 = R("Text"),
	Font = Enum.Font.GothamMedium,
	TextSize = 13,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
}, {
	corner(7),
	stroke("Border", 1, 0),
	new("UIPadding", { PaddingLeft = UDim.new(0, 30), PaddingRight = UDim.new(0, 8) }),
})
makeIcon(searchBox, "Buscar", 14, "Muted", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -22, 0.5, 0) })
local pagesHolder = new("Frame", {
	Name = "Pages",
	Parent = contentArea,
	Position = UDim2.fromOffset(0, 38),
	Size = UDim2.new(1, 0, 1, -38),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
})

local function applySearch()
	if not currentTab then
		return
	end
	local q = string.lower(searchBox.Text)
	for _, it in ipairs(searchables[tabs[currentTab].page] or {}) do
		it.frame.Visible = (q == "") or ((not it.section) and string.find(it.key, q, 1, true) ~= nil)
	end
end
searchBox:GetPropertyChangedSignal("Text"):Connect(applySearch)

-- Estilo visual de uma aba (ativa ou não)
local function styleTab(name, active, instant)
	local t = tabs[name]
	if not t then
		return
	end
	local dur = instant and 0 or 0.2
	tween(t.bg, dur, { BackgroundTransparency = active and 0.78 or 1 })
	Icons.tint(t.icon, active and THEME.Text or THEME.Icon)
	tween(t.name, dur, { TextColor3 = active and THEME.Text or THEME.SubText })
end

local function refreshTabStyles()
	for n in pairs(tabs) do
		styleTab(n, n == currentTab, true)
	end
end
table.insert(refreshers, refreshTabStyles)

selectTab = function(name)
	if not tabs[name] then
		return
	end
	if searchBox.Text ~= "" then
		searchBox.Text = ""
	end
	for n, t in pairs(tabs) do
		local active = (n == name)
		styleTab(n, active)
		if active then
			if currentTab ~= n then
				t.page.Position = UDim2.fromOffset(0, 14)
			end
			t.page.Visible = true
			tween(t.page, 0.3, { Position = UDim2.fromOffset(0, 0) })
		else
			t.page.Visible = false
		end
	end
	currentTab = name
	if tabs[name].onShow then
		safe(tabs[name].onShow)
	end
end

local function createTab(id, title, order, iconKey)
	local btn = new("TextButton", {
		Parent = tabList,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
	})
	local bg = new("Frame", {
		Parent = btn,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = R("Accent"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, { corner(10) })
	local icon = makeIcon(btn, iconKey, 20, "Icon", { Position = UDim2.fromOffset(11, 8), ZIndex = 3 })
	local nameLbl = label(btn, title, 13, "SubText", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(40, 0),
		Size = UDim2.new(1, -44, 1, 0),
		ZIndex = 3,
	})
	ripple(btn)

	local page = new("ScrollingFrame", {
		Name = id,
		Parent = pagesHolder,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = R("Accent"),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", {
			PaddingTop = UDim.new(0, 12),
			PaddingBottom = UDim.new(0, 14),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 14),
		}),
	})
	searchables[page] = {}
	tabs[id] = { button = btn, bg = bg, icon = icon, name = nameLbl, page = page }
	btn.MouseButton1Click:Connect(function()
		selectTab(id)
	end)
	return page
end

-- Contador de FPS na tela (ligado pela aba Ferramentas)
local fpsOverlay = new("TextLabel", {
	Name = "FPS",
	Parent = gui,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 10),
	Size = UDim2.fromOffset(90, 26),
	BackgroundColor3 = R("Bg"),
	Text = "FPS --",
	TextColor3 = R("Text"),
	Font = Enum.Font.GothamBlack,
	TextSize = 14,
	Visible = false,
}, { corner(7), stroke("Accent", 1.5, 0.1) })

----------------------------------------------------------------------
-- === 7. COMPONENTES
----------------------------------------------------------------------
local function addSearchable(page, frame, key, isSection, dyn)
	table.insert(searchables[page], { frame = frame, key = string.lower(key or ""), section = isSection, dyn = dyn })
end

local function addSection(page, text)
	local f = new("Frame", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
	})
	new("Frame", {
		Parent = f,
		Position = UDim2.fromOffset(0, 4),
		Size = UDim2.fromOffset(3, 12),
		BackgroundColor3 = R("Accent"),
		BorderSizePixel = 0,
	}, { round() })
	label(f, string.upper(text), 11, "AccentLight", Enum.Font.GothamBlack, {
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -10, 1, -3),
	})
	new("Frame", {
		Parent = f,
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = R("Border"),
		BorderSizePixel = 0,
	})
	addSearchable(page, f, text, true)
	return f
end

local function addInfo(page, text)
	local l = label(page, text, 13, "SubText", Enum.Font.GothamMedium, {
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	addSearchable(page, l, "", true)
	return l
end

-- Botão de ação. Retorna o TextButton.
local function addButton(page, o)
	local row = new("Frame", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = R("Row"),
	}, { corner(10), stroke("Border", 1, 0.15) })

	label(row, o.Name, 14, "Text", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(14, 9),
		Size = UDim2.new(1, -140, 0, 18),
	})
	label(row, o.Desc or "", 12, "SubText", Enum.Font.GothamMedium, {
		Position = UDim2.fromOffset(14, 29),
		Size = UDim2.new(1, -140, 0, 16),
	})

	local btn = new("TextButton", {
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(104, 30),
		BackgroundColor3 = R("Button"),
		Text = o.Button or "Executar",
		TextColor3 = R("OnAccent"),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		AutoButtonColor = false,
	}, { corner(7) })
	if o.Icon then
		btnIcon(btn, o.Icon, 16)
	end
	hover(btn, "Button", "ButtonHover")
	ripple(btn)

	btn.MouseButton1Down:Connect(function()
		tween(btn, 0.08, { Size = UDim2.fromOffset(100, 28) })
	end)
	local function up()
		tween(btn, 0.12, { Size = UDim2.fromOffset(104, 30) })
	end
	btn.MouseButton1Up:Connect(up)
	btn.MouseLeave:Connect(up)
	btn.MouseButton1Click:Connect(function()
		if o.Callback then
			safe(o.Callback)
		end
	end)
	addSearchable(page, row, o.Name .. " " .. (o.Desc or ""), false)
	return btn
end

-- Interruptor ON/OFF. mode: "init" | "load" | "user" | "reset". Callback(valor, mode).
local function addToggle(page, o)
	local row = new("TextButton", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = R("Row"),
		Text = "",
		AutoButtonColor = false,
	}, { corner(10) })
	local rowStroke = stroke("Border", 1, 0.15)
	rowStroke.Parent = row

	label(row, o.Name, 14, "Text", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(14, 9),
		Size = UDim2.new(1, -90, 0, 18),
	})
	label(row, o.Desc or "", 12, "SubText", Enum.Font.GothamMedium, {
		Position = UDim2.fromOffset(14, 29),
		Size = UDim2.new(1, -90, 0, 16),
	})
	local switch = new("Frame", {
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(44, 24),
		BackgroundColor3 = R("Off"),
	}, { round() })
	local knob = new("Frame", {
		Parent = switch,
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = R("Muted"),
	}, { round() })

	ripple(row)
	hover(row, "Row", "RowHover")

	local state = false
	local function set(v, mode)
		state = v and true or false
		values[o.Key] = state
		tween(switch, 0.2, { BackgroundColor3 = state and THEME.Control or THEME.Off })
		tween(knob, 0.2, {
			Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
			BackgroundColor3 = state and THEME.OnAccent or THEME.Muted,
		})
		tween(rowStroke, 0.2, {
			Color = state and THEME.Accent or THEME.Border,
			Transparency = state and 0 or 0.3,
		})
		if mode ~= "init" and o.Callback then
			safe(o.Callback, state, mode)
		end
	end
	row.MouseButton1Click:Connect(function()
		set(not state, "user")
	end)

	registry[o.Key] = { Type = "boolean", Set = set, Default = o.Default or false, NoReset = o.NoReset }
	table.insert(refreshers, function()
		set(state, "init")
	end)
	set(o.Default or false, "init")
	addSearchable(page, row, o.Name .. " " .. (o.Desc or ""), false)
	return set
end

local function lockScroll(page, on)
	page.ScrollingEnabled = not on
end

-- Controle deslizante reutilizável. Sem registro próprio: retorna (linha, set, get).
-- Se o.Key existir, também grava em values.
local function buildSlider(page, o)
	local step = o.Step or 1
	local suffix = o.Suffix or ""
	local current = o.Default or o.Min

	local row = new("Frame", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 64),
		BackgroundColor3 = R("Row"),
	}, { corner(10), stroke("Border", 1, 0.15) })

	label(row, o.Name, 14, "Text", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -110, 0, 18),
	})
	local valueLbl = label(row, "", 13, "AccentLight", Enum.Font.GothamBlack, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 8),
		Size = UDim2.fromOffset(90, 18),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local track = new("Frame", {
		Parent = row,
		Position = UDim2.new(0, 14, 0, 46),
		Size = UDim2.new(1, -28, 0, 6),
		BackgroundColor3 = R("Off"),
		BorderSizePixel = 0,
	}, { round() })
	local fill = new("Frame", {
		Parent = track,
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = R("Control"),
		BorderSizePixel = 0,
	}, { round() })
	local knob = new("Frame", {
		Parent = track,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = R("Text"),
		ZIndex = 3,
	}, { round(), stroke("Bg", 2, 0) })
	local hit = new("TextButton", {
		Parent = track,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 4,
	})

	local function snap(v)
		v = math.clamp(v, o.Min, o.Max)
		v = o.Min + math.floor((v - o.Min) / step + 0.5) * step
		return math.clamp(math.floor(v * 1000 + 0.5) / 1000, o.Min, o.Max)
	end

	local function set(v, mode)
		local value = snap(v)
		current = value
		if o.Key then
			values[o.Key] = value
		end
		local a = (value - o.Min) / (o.Max - o.Min)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.fromScale(a, 0.5)
		local txt = (step % 1 == 0) and tostring(math.floor(value)) or string.format("%.1f", value)
		valueLbl.Text = txt .. suffix
		if mode ~= "init" and o.Callback then
			safe(o.Callback, value, mode)
		end
	end

	local function fromInput(input)
		local a = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		set(o.Min + (o.Max - o.Min) * a, "user")
	end

	trackPointer(hit, {
		began = function(input)
			lockScroll(page, true)
			tween(knob, 0.12, { Size = UDim2.fromOffset(21, 21) })
			fromInput(input)
		end,
		moved = function(input)
			fromInput(input)
		end,
		ended = function()
			lockScroll(page, false)
			tween(knob, 0.15, { Size = UDim2.fromOffset(16, 16) })
		end,
	})

	set(o.Default or o.Min, "init")
	return row, set, function()
		return current
	end
end

-- Controle deslizante com chave registrada
local function addSlider(page, o)
	local row, set, get = buildSlider(page, o)
	registry[o.Key] = { Type = "number", Set = set, Default = o.Default or o.Min, NoReset = o.NoReset }
	table.insert(refreshers, function()
		set(get(), "init")
	end)
	addSearchable(page, row, o.Name, false)
	return set
end

-- Campo de texto (uma linha ou várias). Aplica ao sair do campo (FocusLost).
local function addTextField(page, o)
	local multi = o.Multi == true
	local maxLen = o.MaxLen or 200

	local row = new("Frame", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, multi and 104 or 58),
		BackgroundColor3 = R("Row"),
	}, { corner(10), stroke("Border", 1, 0.15) })

	label(row, o.Name, 14, "Text", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -28, 0, 18),
	})
	local box = new("TextBox", {
		Parent = row,
		Position = UDim2.fromOffset(12, 30),
		Size = UDim2.new(1, -24, 1, multi and -38 or -36),
		BackgroundColor3 = R("Input"),
		Text = "",
		PlaceholderText = o.Placeholder or "",
		PlaceholderColor3 = R("Muted"),
		TextColor3 = R("Text"),
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		ClearTextOnFocus = false,
		MultiLine = multi,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = multi and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
	}, {
		corner(6),
		new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4) }),
	})

	local function set(v, mode)
		local text = string.sub(tostring(v or ""), 1, maxLen)
		values[o.Key] = text
		if box.Text ~= text then
			box.Text = text
		end
		if Trk.onChange then
			Trk.onChange()
		end
	end
	box.FocusLost:Connect(function()
		set(box.Text, "user")
	end)

	registry[o.Key] = { Type = "string", Set = set, Default = o.Default or "", NoReset = o.NoReset }
	set(o.Default or "", "init")
	addSearchable(page, row, o.Name .. " " .. (o.Placeholder or ""), false)
	return set
end

----------------------------------------------------------------------
-- === 8. MÓDULOS
-- Recurso ligável e desligável. Exemplo:
-- ModuleAPI.register({
--   Id = "meu_modulo", Name = "Meu módulo", Desc = "O que faz.", Default = false,
--   Requires = function() return true end,   -- ou return false, "motivo"
--   Enable = function() ... end,
--   Disable = function() ... end,            -- desfaça o que Enable fez
-- })
----------------------------------------------------------------------
local ModuleAPI = {}
local ModuleRegistry = {}
local ModuleById = {}

function ModuleAPI.register(def)
	assert(type(def) == "table" and type(def.Id) == "string" and def.Id ~= "", "módulo precisa de Id")
	assert(not ModuleById[def.Id], "módulo duplicado: " .. tostring(def.Id))
	def.Enabled = false
	def.Available = true
	def.Reason = nil
	ModuleById[def.Id] = def
	table.insert(ModuleRegistry, def)
	return def
end

-- Campos opcionais de um módulo para limitar onde ele pode ligar:
--   RequiresAuthorized = true  -> só em experiências listadas em CONFIG.AuthorizedUniverseIds
--   UniverseIds = { ... }      -> só nessas experiências
local function checkAvailability(def)
	def.Available, def.Reason = true, nil
	if def.RequiresAuthorized and not Experience.isAuthorized() then
		def.Available, def.Reason = false, "exige experiência autorizada (veja Info)"
		return false
	end
	if def.UniverseIds then
		local match = false
		for _, id in ipairs(def.UniverseIds) do
			if id == Experience.universeId then
				match = true
			end
		end
		if not match then
			def.Available, def.Reason = false, "projetado para outra experiência"
			return false
		end
	end
	if def.Requires then
		local okCall, a, b = pcall(def.Requires)
		if okCall then
			def.Available, def.Reason = (a and true or false), (not a) and b or nil
		else
			def.Available, def.Reason = false, "erro ao verificar: " .. tostring(a)
		end
	end
	return def.Available
end

-- mode: "init" | "load" | "user" | "reset"
local function setModuleState(def, on, mode)
	if on and not checkAvailability(def) then
		notify(def.Name .. " indisponível: " .. (def.Reason or "requisito não atendido"), "Aviso")
		on = false
	end
	if on == def.Enabled then
		if mode ~= "init" then
			values["mod_" .. def.Id] = on
		end
		return
	end
	def.Enabled = on
	if def.Tab and tabs[def.Tab.id] then
		tabs[def.Tab.id].button.Visible = on
		if not on and currentTab == def.Tab.id then
			selectTab("Inicio")
		end
	end
	local ok, err = pcall(on and (def.Enable or function() end) or (def.Disable or function() end))
	if not ok then
		warn("[HORIZON] módulo " .. def.Id .. " erro ao " .. (on and "ativar" or "desativar") .. ": " .. tostring(err))
		notify(def.Name .. ": erro ao " .. (on and "ativar" or "desativar"), "Erro")
	end
	if def.row then
		def.row.setVisualState(on)
	end
	if mode ~= "init" then
		values["mod_" .. def.Id] = on
	end
	if Trk.onChange then
		Trk.onChange()
	end
end
ModuleAPI.setState = setModuleState
ModuleAPI.checkAvailability = checkAvailability
ModuleAPI.list = ModuleRegistry
ModuleAPI.byId = ModuleById

-- Relógio flutuante
local clockLabel, clockConn
ModuleAPI.register({
	Id = "clock",
	Name = "Relógio flutuante",
	Desc = "Mostra a hora do seu dispositivo no canto da tela.",
	Default = false,
	Enable = function()
		local topInset = GuiService:GetGuiInset().Y
		clockLabel = new("TextLabel", {
			Name = "HorizonClock",
			Parent = gui,
			Position = UDim2.new(0, 12, 0, topInset + 10),
			Size = UDim2.fromOffset(74, 26),
			BackgroundColor3 = R("Bg"),
			Text = os.date("%H:%M"),
			TextColor3 = R("Text"),
			Font = Enum.Font.GothamBlack,
			TextSize = 14,
		}, { corner(7), stroke("Accent", 1.5, 0.1) })
		clockConn = RunService.Heartbeat:Connect(function()
			if clockLabel and clockLabel.Parent then
				clockLabel.Text = os.date("%H:%M")
			end
		end)
	end,
	Disable = function()
		if clockConn then
			clockConn:Disconnect()
			clockConn = nil
		end
		if clockLabel then
			clockLabel:Destroy()
			clockLabel = nil
		end
	end,
})

----------------------------------------------------------------------
-- === 9. ABAS
----------------------------------------------------------------------

-- INÍCIO --------------------------------------------------------------
do -- bloco Início (locais isolados)
local pgHome = createTab("Inicio", "Início", 1, "Inicio")

local hero = new("Frame", {
	Parent = pgHome,
	LayoutOrder = nextOrder(pgHome),
	Size = UDim2.new(1, 0, 0, 84),
	BackgroundColor3 = R("Panel"),
}, { corner(10), stroke("Accent", 1, 0.3) })
createLogo(hero, 60, nil, { Position = UDim2.fromOffset(12, 12) })
label(hero, CONFIG.Name .. " " .. CONFIG.Version, 18, "Text", Enum.Font.GothamBlack, {
	Position = UDim2.fromOffset(84, 14),
	Size = UDim2.new(1, -94, 0, 24),
})
label(hero, "Bem-vindo, " .. player.DisplayName, 12, "AccentLight", Enum.Font.GothamBold, {
	Position = UDim2.fromOffset(84, 40),
	Size = UDim2.new(1, -94, 0, 16),
})
label(hero, "Criador: " .. CONFIG.Creator.Name, 12, "SubText", Enum.Font.GothamMedium, {
	Position = UDim2.fromOffset(84, 58),
	Size = UDim2.new(1, -94, 0, 16),
})
addSearchable(pgHome, hero, "", true)

-- Cartões de estado: só mostram o que foi informado ou o que o hub realmente sabe
local grid = new("Frame", {
	Parent = pgHome,
	LayoutOrder = nextOrder(pgHome),
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, {
	new("UIGridLayout", {
		CellSize = UDim2.new(0.5, -4, 0, 58),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
addSearchable(pgHome, grid, "", true)

local function infoCard(order, title)
	local c = new("Frame", {
		Parent = grid,
		LayoutOrder = order,
		BackgroundColor3 = R("Row"),
	}, { corner(10), stroke("Border", 1, 0.15) })
	label(c, title, 11, "Muted", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 14),
	})
	return label(c, "--", 14, "Text", Enum.Font.GothamBlack, {
		Position = UDim2.fromOffset(12, 26),
		Size = UDim2.new(1, -24, 0, 24),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
end
local cPanel = infoCard(1, "ESTADO DO PAINEL")
local cExp = infoCard(2, "EXPERIÊNCIA ATUAL")
local cLevel = infoCard(3, "NÍVEL ATUAL")
local cGoal = infoCard(4, "OBJETIVO ATUAL")
local cProg = infoCard(5, "PROGRESSO REGISTRADO")
local cGear = infoCard(6, "EQUIPAMENTO DESEJADO")

local statsRow = new("Frame", {
	Parent = pgHome,
	LayoutOrder = nextOrder(pgHome),
	Size = UDim2.new(1, 0, 0, 62),
	BackgroundTransparency = 1,
}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }) })
addSearchable(pgHome, statsRow, "", true)

local function statCard(title)
	local c = new("Frame", {
		Parent = statsRow,
		Size = UDim2.new(1 / 3, -6, 1, 0),
		BackgroundColor3 = R("Row"),
	}, { corner(10), stroke("Border", 1, 0.15) })
	label(c, title, 11, "SubText", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 14),
	})
	return label(c, "--", 22, "AccentLight", Enum.Font.GothamBlack, {
		Position = UDim2.fromOffset(12, 26),
		Size = UDim2.new(1, -24, 0, 28),
	})
end
Trk.stats = { fps = statCard("FPS"), ping = statCard("PING (ms)"), players = statCard("JOGADORES") }

addSection(pgHome, "Atalhos")
local shortcutRow = new("Frame", {
	Parent = pgHome,
	LayoutOrder = nextOrder(pgHome),
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundTransparency = 1,
}, { new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }) })
addSearchable(pgHome, shortcutRow, "", true)
local function shortcut(title, tabId)
	local b = new("TextButton", {
		Parent = shortcutRow,
		Size = UDim2.new(1 / 3, -6, 1, 0),
		BackgroundColor3 = R("Button"),
		Text = title,
		TextColor3 = R("OnAccent"),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		AutoButtonColor = false,
	}, { corner(8) })
	hover(b, "Button", "ButtonHover")
	ripple(b)
	b.MouseButton1Click:Connect(function()
		selectTab(tabId)
	end)
end
shortcut("Progressão", "Progressao")
shortcut("Utilidades", "Ferramentas")
shortcut("Aparência", "Aparencia")

addSection(pgHome, "Compatibilidade e diagnóstico")
local homeCompat = addInfo(pgHome, "")

local function refreshHome()
	local st = ThemeManager.state
	local preset = PRESETS[st.preset]
	cPanel.Text = "Ativo · " .. (preset and preset.label or st.preset)
	cExp.Text = Experience.name or "identificando..."
	local lvl = values.prog_level
	cLevel.Text = (type(lvl) == "string" and lvl ~= "") and lvl or "não informado"
	local goal = values.prog_next
	cGoal.Text = (type(goal) == "string" and goal ~= "") and goal or "não informado"
	local pd, pt = 0, 0
	if Trk.prog_items then
		pd, pt = Trk.prog_items.stats()
	end
	cProg.Text = (pt == 0) and "nenhum objetivo registrado" or (pd .. " de " .. pt .. " concluídos")
	local gear = "não informado"
	if Trk.trk_items then
		local _, total, first = Trk.trk_items.stats()
		if total > 0 then
			gear = first and first.t or "tudo obtido"
		end
	end
	cGear.Text = gear

	local active, ready, blocked = 0, 0, {}
	for _, def in ipairs(ModuleRegistry) do
		ModuleAPI.checkAvailability(def)
		if def.Enabled then
			active += 1
		end
		if def.Available then
			ready += 1
		else
			table.insert(blocked, def.Name .. " (" .. (def.Reason or "indisponível") .. ")")
		end
	end
	local lines = {
		"Experiência: " .. (Experience.name or "identificando...") .. " · universo " .. tostring(Experience.universeId),
		"Compatibilidade: " .. Experience.statusText(),
		"Módulos: " .. active .. " ativos, " .. ready .. " compatíveis, " .. #ModuleRegistry .. " registrados",
	}
	if #blocked > 0 then
		table.insert(lines, "Indisponíveis: " .. table.concat(blocked, "; "))
	end
	homeCompat.Text = table.concat(lines, "\n")
end
Trk.onChange = refreshHome
table.insert(Experience.listeners, refreshHome)
tabs.Inicio.onShow = refreshHome
refreshHome()
end -- fim do bloco Início

do -- bloco Progressão (locais isolados)
-- PROGRESSÃO (estrutura manual, sem leitura do jogo) ------------------
local pgProg = createTab("Progressao", "Progressão", 2, "Progressao")

addSection(pgProg, "Seus dados")
addInfo(pgProg, "Estes campos são preenchidos manualmente. O script não lê nível, quests nem inventário do jogo.")
addTextField(pgProg, { Key = "prog_level", Name = "Nível atual", Placeholder = "Digite seu nível", MaxLen = 12, NoReset = true })
addTextField(pgProg, { Key = "prog_next", Name = "Próximo objetivo", Placeholder = "O que você quer alcançar", MaxLen = 120, NoReset = true })
addTextField(pgProg, { Key = "prog_quests", Name = "Quests concluídas", Placeholder = "Uma por linha", Multi = true, MaxLen = 1000, NoReset = true })
addTextField(pgProg, { Key = "prog_materials", Name = "Materiais que faltam", Placeholder = "Uma por linha", Multi = true, MaxLen = 1000, NoReset = true })

addSection(pgProg, "Checklist de objetivos")
local progSummary = addInfo(pgProg, "Nenhum objetivo cadastrado.")

local addRow = new("Frame", {
	Parent = pgProg,
	LayoutOrder = nextOrder(pgProg),
	Size = UDim2.new(1, 0, 0, 36),
	BackgroundTransparency = 1,
})
local newBox = new("TextBox", {
	Parent = addRow,
	Size = UDim2.new(1, -96, 1, 0),
	BackgroundColor3 = R("Input"),
	Text = "",
	PlaceholderText = "Novo objetivo...",
	PlaceholderColor3 = R("Muted"),
	TextColor3 = R("Text"),
	Font = Enum.Font.GothamMedium,
	TextSize = 13,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
}, {
	corner(7),
	stroke("Border", 1, 0),
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }),
})
local addBtn = new("TextButton", {
	Parent = addRow,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 0),
	Size = UDim2.fromOffset(88, 36),
	BackgroundColor3 = R("Button"),
	Text = "Adicionar",
	TextColor3 = R("OnAccent"),
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	AutoButtonColor = false,
}, { corner(7) })
btnIcon(addBtn, "Adicionar", 14)
hover(addBtn, "Button", "ButtonHover")
ripple(addBtn)

local itemsHolder = new("Frame", {
	Parent = pgProg,
	LayoutOrder = nextOrder(pgProg),
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local progItems = {} -- { { t = "texto", d = true/false } }
Trk.prog_items = {
	stats = function()
		local d = 0
		for _, it in ipairs(progItems) do
			if it.d then
				d += 1
			end
		end
		return d, #progItems
	end,
}

local function encodeItems(list)
	if #list == 0 then
		return "[]"
	end
	return HttpService:JSONEncode(list)
end

local function saveItems()
	values.prog_items = encodeItems(progItems)
end

local function renderChecklist()
	for _, c in ipairs(itemsHolder:GetChildren()) do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	local done, total = 0, #progItems
	for i, it in ipairs(progItems) do
		if it.d then
			done += 1
		end
		local row = new("Frame", {
			Parent = itemsHolder,
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = R("Row"),
		}, { corner(8), stroke("Border", 1, 0.15) })

		local box = new("TextButton", {
			Parent = row,
			Position = UDim2.fromOffset(10, 9),
			Size = UDim2.fromOffset(20, 20),
			BackgroundColor3 = it.d and R("Accent") or R("Input"),
			Text = "",
			AutoButtonColor = false,
		}, { corner(5), stroke("Muted", 1, 0.2) })
		if it.d then
			makeIcon(box, "Sucesso", 14, "OnAccent", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		end
		box.MouseButton1Click:Connect(function()
			it.d = not it.d
			saveItems()
			renderChecklist()
		end)

		label(row, it.t, 13, it.d and "Muted" or "Text", Enum.Font.GothamMedium, {
			Position = UDim2.fromOffset(40, 0),
			Size = UDim2.new(1, -112, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})

		local del = new("TextButton", {
			Parent = row,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -8, 0.5, 0),
			Size = UDim2.fromOffset(56, 24),
			BackgroundColor3 = R("AccentDeep"),
			Text = "",
			AutoButtonColor = false,
		}, { corner(6) })
		makeIcon(del, "Excluir", 14, "OnAccent", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		del.MouseButton1Click:Connect(function()
			table.remove(progItems, i)
			saveItems()
			renderChecklist()
		end)
	end
	if total == 0 then
		progSummary.Text = "Nenhum objetivo cadastrado."
	else
		progSummary.Text = "Concluídos: " .. done .. " de " .. total
	end
	if Trk.onChange then
		Trk.onChange()
	end
end
table.insert(refreshers, renderChecklist)

local function addItem()
	local text = string.sub(trimText(newBox.Text), 1, MAX_ITEM_LEN)
	if text == "" then
		notify("Digite o objetivo", "Aviso")
		return
	end
	if #progItems >= MAX_ITEMS then
		notify("Limite de " .. MAX_ITEMS .. " objetivos", "Aviso")
		return
	end
	table.insert(progItems, { t = text, d = false })
	newBox.Text = ""
	saveItems()
	renderChecklist()
end
addBtn.MouseButton1Click:Connect(addItem)
newBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		addItem()
	end
end)

addButton(pgProg, {
	Name = "Limpar concluídos",
	Desc = "Remove da lista os objetivos já marcados.",
	Button = "Limpar", Icon = "Excluir",
	Callback = function()
		local kept = {}
		for _, it in ipairs(progItems) do
			if not it.d then
				table.insert(kept, it)
			end
		end
		progItems = kept
		saveItems()
		renderChecklist()
		notify("Objetivos concluídos removidos", "Sucesso")
	end,
})

local clearArmed = false
local clearBtn
clearBtn = addButton(pgProg, {
	Name = "Limpar progressão",
	Desc = "Apaga campos e objetivos. Toque duas vezes para confirmar.",
	Button = "Limpar tudo",
	Callback = function()
		if not clearArmed then
			clearArmed = true
			clearBtn.Text = "Confirmar?"
			task.delay(3, function()
				clearArmed = false
				clearBtn.Text = "Limpar tudo"
			end)
			return
		end
		clearArmed = false
		clearBtn.Text = "Limpar tudo"
		for _, key in ipairs({ "prog_level", "prog_next", "prog_quests", "prog_materials" }) do
			registry[key].Set("", "user")
		end
		progItems = {}
		saveItems()
		renderChecklist()
		notify("Progressão apagada", "Sucesso")
	end,
})

registry.prog_items = {
	Type = "string",
	Default = "[]",
	NoReset = true,
	Set = function(v, mode)
		local ok, data = pcall(function()
			return HttpService:JSONDecode(v)
		end)
		local clean = {}
		if ok and typeof(data) == "table" then
			for _, it in ipairs(data) do
				if typeof(it) == "table" and typeof(it.t) == "string" then
					table.insert(clean, { t = string.sub(it.t, 1, MAX_ITEM_LEN), d = it.d == true })
					if #clean >= MAX_ITEMS then
						break
					end
				end
			end
		end
		progItems = clean
		values.prog_items = encodeItems(clean)
		renderChecklist()
	end,
}
values.prog_items = "[]"
renderChecklist()

end -- fim do bloco Progressão

-- RASTREADORES MANUAIS (Chefes e Eventos, Itens e Equipamentos, Frutas e Locais) -----
-- Listas preenchidas pelo jogador. O hub não traz nomes, requisitos nem locais do jogo:
-- só registra o que você digita (vale só nesta sessão).
do -- bloco rastreadores (locais isolados)
local function buildTracker(cfg)
	local page = createTab(cfg.Id, cfg.Title, cfg.Order, cfg.Icon)
	local cats = cfg.Cats
	local list = {} -- { { t = texto, c = índice da categoria, d = marcado } }
	local catIdx = 1
	local render

	addSection(page, cfg.Heading)
	addInfo(page, cfg.Info)
	local summary = addInfo(page, cfg.Empty)

	local addRow = new("Frame", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 36),
		BackgroundTransparency = 1,
	})
	local catBtn = new("TextButton", {
		Parent = addRow,
		Size = UDim2.fromOffset(96, 36),
		BackgroundColor3 = R("Row"),
		Text = cats[1],
		TextColor3 = R("Text"),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		AutoButtonColor = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, { corner(7), stroke("Border", 1, 0) })
	hover(catBtn, "Row", "RowHover")
	ripple(catBtn)
	local box = new("TextBox", {
		Parent = addRow,
		Position = UDim2.fromOffset(104, 0),
		Size = UDim2.new(1, -204, 1, 0),
		BackgroundColor3 = R("Input"),
		Text = "",
		PlaceholderText = cfg.Placeholder,
		PlaceholderColor3 = R("Muted"),
		TextColor3 = R("Text"),
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, {
		corner(7),
		stroke("Border", 1, 0),
		new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }),
	})
	local addBtn = new("TextButton", {
		Parent = addRow,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(92, 36),
		BackgroundColor3 = R("Button"),
		Text = "Adicionar",
		TextColor3 = R("OnAccent"),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		AutoButtonColor = false,
	}, { corner(7) })
	btnIcon(addBtn, "Adicionar", 14)
	hover(addBtn, "Button", "ButtonHover")
	ripple(addBtn)

	local holder = new("Frame", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

	local function encode()
		if #list == 0 then
			return "[]"
		end
		return HttpService:JSONEncode(list)
	end

	local function commit()
		values[cfg.Key] = encode()
		render()
		if Trk.onChange then
			Trk.onChange()
		end
	end

	render = function()
		for _, c in ipairs(holder:GetChildren()) do
			if not c:IsA("UIListLayout") then
				c:Destroy()
			end
		end
		local done = 0
		for i, it in ipairs(list) do
			if it.d then
				done += 1
			end
			local row = new("Frame", {
				Parent = holder,
				LayoutOrder = i,
				Size = UDim2.new(1, 0, 0, 38),
				BackgroundColor3 = R("Row"),
			}, { corner(8), stroke("Border", 1, 0.15) })
			local chk = new("TextButton", {
				Parent = row,
				Position = UDim2.fromOffset(10, 9),
				Size = UDim2.fromOffset(20, 20),
				BackgroundColor3 = it.d and R("Accent") or R("Input"),
				Text = "",
				AutoButtonColor = false,
			}, { corner(5), stroke("Muted", 1, 0.2) })
			if it.d then
				makeIcon(chk, "Sucesso", 14, "OnAccent", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			end
			chk.MouseButton1Click:Connect(function()
				it.d = not it.d
				commit()
			end)
			label(row, it.t, 13, it.d and "Muted" or "Text", Enum.Font.GothamMedium, {
				Position = UDim2.fromOffset(40, 0),
				Size = UDim2.new(1, -204, 1, 0),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			label(row, cats[it.c] or cats[1], 11, "Muted", Enum.Font.GothamBold, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -70, 0.5, 0),
				Size = UDim2.fromOffset(90, 16),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local del = new("TextButton", {
				Parent = row,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.fromOffset(56, 24),
				BackgroundColor3 = R("AccentDeep"),
				Text = "",
				AutoButtonColor = false,
			}, { corner(6) })
			makeIcon(del, "Excluir", 14, "OnAccent", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			del.MouseButton1Click:Connect(function()
				table.remove(list, i)
				commit()
			end)
		end
		if #list == 0 then
			summary.Text = cfg.Empty
		else
			summary.Text = cfg.DoneWord .. ": " .. done .. " de " .. #list
		end
	end
	table.insert(refreshers, render)

	catBtn.MouseButton1Click:Connect(function()
		catIdx = catIdx % #cats + 1
		catBtn.Text = cats[catIdx]
	end)
	local function add()
		local text = string.sub(trimText(box.Text), 1, MAX_ITEM_LEN)
		if text == "" then
			notify("Digite o nome primeiro", "Aviso")
			return
		end
		if #list >= MAX_ITEMS then
			notify("Limite de " .. MAX_ITEMS .. " registros nesta lista", "Aviso")
			return
		end
		table.insert(list, { t = text, c = catIdx, d = false })
		box.Text = ""
		commit()
	end
	addBtn.MouseButton1Click:Connect(add)
	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			add()
		end
	end)

	addButton(page, {
		Name = "Limpar marcados",
		Desc = "Remove da lista o que já está marcado.",
		Button = "Limpar", Icon = "Excluir",
		Callback = function()
			local kept = {}
			for _, it in ipairs(list) do
				if not it.d then
					table.insert(kept, it)
				end
			end
			list = kept
			commit()
			notify("Registros marcados removidos", "Sucesso")
		end,
	})

	Trk[cfg.Key] = {
		stats = function()
			local done, first = 0, nil
			for _, it in ipairs(list) do
				if it.d then
					done += 1
				elseif not first then
					first = it
				end
			end
			return done, #list, first
		end,
	}
	registry[cfg.Key] = {
		Type = "string",
		Default = "[]",
		NoReset = true,
		Set = function(v, mode)
			local ok, data = pcall(function()
				return HttpService:JSONDecode(v)
			end)
			local clean = {}
			if ok and typeof(data) == "table" then
				for _, it in ipairs(data) do
					if typeof(it) == "table" and typeof(it.t) == "string" then
						local c = tonumber(it.c) or 1
						if c < 1 or c > #cats or c % 1 ~= 0 then
							c = 1
						end
						table.insert(clean, { t = string.sub(it.t, 1, MAX_ITEM_LEN), c = c, d = it.d == true })
						if #clean >= MAX_ITEMS then
							break
						end
					end
				end
			end
			list = clean
			values[cfg.Key] = encode()
			render()
			if Trk.onChange then
				Trk.onChange()
			end
		end,
	}
	values[cfg.Key] = "[]"
	render()
end

buildTracker({
	Id = "Chefes", Title = "Chefes e Eventos", Order = 3, Icon = "Bosses", Key = "trk_bosses",
	Heading = "Chefes e eventos",
	Info = "Registre os chefes e eventos que quer acompanhar, com área e requisitos no nome. O Horizon não traz dados do jogo: só guarda o que você digitar.",
	Cats = { "Chefe", "Evento", "Outro" },
	Placeholder = "Nome, área e requisitos",
	Empty = "Nenhum chefe ou evento registrado.",
	DoneWord = "Concluídos",
})
buildTracker({
	Id = "Itens", Title = "Itens e Equip.", Order = 4, Icon = "Items", Key = "trk_items",
	Heading = "Itens e equipamentos",
	Info = "Monte sua lista de desejos e marque o que já obteve: frutas, espadas, estilos de luta, armas, materiais e maestrias.",
	Cats = { "Fruta", "Espada", "Estilo", "Arma", "Material", "Maestria" },
	Placeholder = "Nome do item ou objetivo",
	Empty = "Nenhum item registrado.",
	DoneWord = "Obtidos",
})
buildTracker({
	Id = "Frutas", Title = "Frutas e Locais", Order = 5, Icon = "Fruits", Key = "trk_fruits",
	Heading = "Frutas e localização",
	Info = "Anote locais que você já conhece. Sem coordenadas verificadas e sem permissão para lê-las, o Horizon não mostra marcadores nem distâncias.",
	Cats = { "Local", "Fruta", "Anotação" },
	Placeholder = "Local conhecido ou anotação",
	Empty = "Nenhuma anotação registrada.",
	DoneWord = "Visitados",
})
end -- fim do bloco rastreadores

-- FERRAMENTAS ---------------------------------------------------------
local pgTools = createTab("Ferramentas", "Utilidades", 6, "Ferramentas")

addSection(pgTools, "Tela")
addToggle(pgTools, {
	Key = "showfps",
	Name = "Mostrar FPS na tela",
	Desc = "Contador no canto superior direito.",
	Default = false,
	Callback = function(v)
		fpsOverlay.Visible = v
		refreshHeartbeat()
	end,
})
addButton(pgTools, {
	Name = "Centralizar menu",
	Desc = "Volta a janela para o centro da tela.",
	Button = "Centralizar",
	Callback = function()
		tween(scaler, 0.4, { Position = defaultPosition() })
	end,
})

addSection(pgTools, "Cronômetro")
local swRow = new("Frame", {
	Parent = pgTools,
	LayoutOrder = nextOrder(pgTools),
	Size = UDim2.new(1, 0, 0, 86),
	BackgroundColor3 = R("Row"),
}, { corner(10), stroke("Border", 1, 0.15) })
local swLabel = label(swRow, "00:00.00", 26, "Text", Enum.Font.GothamBlack, {
	Position = UDim2.fromOffset(14, 10),
	Size = UDim2.new(1, -28, 0, 34),
})
local swToggle = new("TextButton", {
	Parent = swRow,
	Position = UDim2.fromOffset(14, 52),
	Size = UDim2.fromOffset(120, 26),
	BackgroundColor3 = R("Button"),
	Text = "Iniciar",
	TextColor3 = R("OnAccent"),
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	AutoButtonColor = false,
}, { corner(7) })
local swIcon = btnIcon(swToggle, "Reproduzir", 14)
local swReset = new("TextButton", {
	Parent = swRow,
	Position = UDim2.fromOffset(144, 52),
	Size = UDim2.fromOffset(90, 26),
	BackgroundColor3 = R("RowHover"),
	Text = "Zerar",
	TextColor3 = R("Text"),
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	AutoButtonColor = false,
}, { corner(7), stroke("Border", 1, 0) })
hover(swToggle, "Button", "ButtonHover")
hover(swReset, "RowHover", "Off")
addSearchable(pgTools, swRow, "cronometro tempo", false)

local sw = { running = false, elapsed = 0, startedAt = 0, conn = nil }
local function swNow()
	if sw.running then
		return sw.elapsed + (os.clock() - sw.startedAt)
	end
	return sw.elapsed
end
local function swShow()
	local t = swNow()
	swLabel.Text = string.format("%02d:%02d.%02d", math.floor(t / 60), math.floor(t % 60), math.floor((t % 1) * 100))
end
local function swPause()
	if not sw.running then
		return
	end
	sw.elapsed = swNow()
	sw.running = false
	if sw.conn then
		sw.conn:Disconnect()
		sw.conn = nil
	end
	swToggle.Text = "Continuar"
	setIconKey(swIcon, "Reproduzir")
	swShow()
end
local function swStart()
	if sw.running then
		return
	end
	sw.running = true
	sw.startedAt = os.clock()
	sw.conn = RunService.Heartbeat:Connect(swShow)
	swToggle.Text = "Pausar"
	setIconKey(swIcon, "Pausar")
end
swToggle.MouseButton1Click:Connect(function()
	if sw.running then
		swPause()
	else
		swStart()
	end
end)
swReset.MouseButton1Click:Connect(function()
	swPause()
	sw.elapsed = 0
	swShow()
	swToggle.Text = "Iniciar"
	setIconKey(swIcon, "Reproduzir")
end)

-- MÓDULOS -------------------------------------------------------------
local pgModules = createTab("Modulos", "Módulos", 7, "Modulos")
addSection(pgModules, "Recursos")
for _, def in ipairs(ModuleRegistry) do
	checkAvailability(def)
	local desc = def.Desc or ""
	if not def.Available then
		desc = desc .. " — indisponível: " .. (def.Reason or "requisito não atendido")
	end
	local setVisual = addToggle(pgModules, {
		Key = "mod_" .. def.Id,
		Name = def.Name,
		Desc = desc,
		Default = def.Default,
		Callback = function(v, mode)
			ModuleAPI.setState(def, v, mode)
		end,
	})
	def.row = {
		setVisualState = function(v)
			setVisual(v, "init")
		end,
	}
end
for _, def in ipairs(ModuleRegistry) do
	ModuleAPI.setState(def, def.Default, "load")
end

addSection(pgModules, "Adicionar módulos")
addInfo(
	pgModules,
	"Novos recursos entram pelo registro ModuleAPI.register (exemplo na seção 8 do código). Um módulo pode exigir experiência autorizada (RequiresAuthorized) ou listar UniverseIds. Se não for compatível, a aba explica o motivo e o hub continua funcionando."
)

do -- bloco Aparência (locais isolados)
-- APARÊNCIA (tema completo) -------------------------------------------
local pgLook = createTab("Aparencia", "Aparência", 8, "Aparencia")

addSection(pgLook, "Paleta")
local presetGrid = new("Frame", {
	Parent = pgLook,
	LayoutOrder = nextOrder(pgLook),
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, {
	new("UIGridLayout", {
		CellSize = UDim2.new(0.5, -5, 0, 40),
		CellPadding = UDim2.fromOffset(10, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local presetMarks = {}
for i, name in ipairs(PRESET_ORDER) do
	local p = PRESETS[name]
	local b = new("TextButton", {
		Parent = presetGrid,
		LayoutOrder = i,
		BackgroundColor3 = R("Row"),
		Text = "",
		AutoButtonColor = false,
	}, { corner(10) })
	local mark = stroke("Accent", 2, 1)
	mark.Parent = b
	new("Frame", {
		Parent = b,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = p.Accent,
		BorderSizePixel = 0,
	}, { round() })
	label(b, p.label, 13, "Text", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(32, 0),
		Size = UDim2.new(1, -40, 1, 0),
	})
	ripple(b)
	hover(b, "Row", "RowHover")
	b.MouseButton1Click:Connect(function()
		ThemeManager.selectPreset(name, "user")
	end)
	presetMarks[name] = mark
end

addSection(pgLook, "Cores personalizadas")
local roleGrid = new("Frame", {
	Parent = pgLook,
	LayoutOrder = nextOrder(pgLook),
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, {
	new("UIGridLayout", {
		CellSize = UDim2.new(1 / 3, -6, 0, 32),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local editRole = THEME_ROLES[1]
local roleMarks = {}
local ed = {} -- controles dos sliders de cor: ed.h, ed.s, ed.v = { set, get }

local function syncEditor()
	local h, s, v = THEME[editRole.key]:ToHSV()
	ed.h.set(math.floor(h * 359 + 0.5), "init")
	ed.s.set(math.floor(s * 100 + 0.5), "init")
	ed.v.set(math.floor(v * 100 + 0.5), "init")
end

local function refreshRoleMarks()
	for key, mark in pairs(roleMarks) do
		mark.Transparency = (key == editRole.key) and 0 or 1
	end
end

for i, r in ipairs(THEME_ROLES) do
	local b = new("TextButton", {
		Parent = roleGrid,
		LayoutOrder = i,
		BackgroundColor3 = R("Row"),
		Text = r.label,
		TextColor3 = R("Text"),
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		AutoButtonColor = false,
	}, { corner(8) })
	local mark = stroke("Accent", 1.5, 1)
	mark.Parent = b
	hover(b, "Row", "RowHover")
	b.MouseButton1Click:Connect(function()
		editRole = r
		refreshRoleMarks()
		syncEditor()
	end)
	roleMarks[r.key] = mark
end

local function editCommit(mode)
	ThemeManager.state.custom[editRole.key] = {
		h = ed.h.get(),
		s = ed.s.get(),
		v = ed.v.get(),
	}
	ThemeManager.commit(mode, true)
end

local _, edHSet, edHGet = buildSlider(pgLook, {
	Name = "Matiz", Min = 0, Max = 359, Default = 0, Step = 1,
	Callback = function(_, mode) editCommit(mode) end,
})
ed.h = { set = edHSet, get = edHGet }
local _, edSSet, edSGet = buildSlider(pgLook, {
	Name = "Saturação", Min = 0, Max = 100, Default = 0, Step = 1, Suffix = "%",
	Callback = function(_, mode) editCommit(mode) end,
})
ed.s = { set = edSSet, get = edSGet }
local _, edVSet, edVGet = buildSlider(pgLook, {
	Name = "Brilho da cor", Min = 0, Max = 100, Default = 0, Step = 1, Suffix = "%",
	Callback = function(_, mode) editCommit(mode) end,
})
ed.v = { set = edVSet, get = edVGet }

addButton(pgLook, {
	Name = "Limpar cor selecionada",
	Desc = "Volta a cor da paleta atual para esse papel.",
	Button = "Limpar", Icon = "Excluir",
	Callback = function()
		ThemeManager.state.custom[editRole.key] = nil
		ThemeManager.commit("user")
	end,
})

addSection(pgLook, "Ajustes visuais")
addSlider(pgLook, {
	Key = "theme_opacity", Name = "Opacidade do painel", Min = 70, Max = 100, Default = 100, Step = 5, Suffix = "%",
	Callback = function(v, mode)
		ThemeManager.state.opacity = v
		ThemeManager.commit(mode)
	end,
})
addSlider(pgLook, {
	Key = "theme_brightness", Name = "Brilho das superfícies", Min = -30, Max = 30, Default = 0, Step = 5,
	Callback = function(v, mode)
		ThemeManager.state.brightness = v
		ThemeManager.commit(mode)
	end,
})
addSlider(pgLook, {
	Key = "theme_glow", Name = "Intensidade dos destaques", Min = 0, Max = 100, Default = 100, Step = 5, Suffix = "%",
	Callback = function(v, mode)
		ThemeManager.state.glow = v
		ThemeManager.commit(mode)
	end,
})
addToggle(pgLook, {
	Key = "anim_on",
	Name = "Animação de abertura",
	Desc = "Desligue para abrir o menu direto.",
	Default = true,
	Callback = function(v, mode)
		ThemeManager.state.anim = v
		ThemeManager.commit(mode)
	end,
})
addSlider(pgLook, {
	Key = "uiscale", Name = "Escala da interface", Min = 70, Max = 130, Default = 100, Step = 5, Suffix = "%",
	Callback = function(v)
		userScale = v / 100
		updateScale()
	end,
})
addInfo(pgLook, "As mudanças aparecem na hora. A animação de abertura usa a paleta escolhida.")

addSection(pgLook, "Restaurar")
addButton(pgLook, {
	Name = "Restaurar cores da paleta",
	Desc = "Remove as cores personalizadas e mantém a paleta atual.",
	Button = "Restaurar", Icon = "Restaurar",
	Callback = function()
		ThemeManager.state.custom = {}
		ThemeManager.commit("user")
		notify("Cores da paleta restauradas", "Sucesso")
	end,
})
addButton(pgLook, {
	Name = "Restaurar tema padrão",
	Desc = "Volta à paleta RED e aos ajustes visuais.",
	Button = "Restaurar", Icon = "Restaurar",
	Callback = function()
		for _, k in ipairs({ "theme_preset", "theme_custom", "theme_opacity", "theme_brightness", "theme_glow", "anim_on" }) do
			registry[k].Set(registry[k].Default, "user")
		end
		notify("Tema padrão restaurado", "Sucesso")
	end,
})

AP.syncEditor = syncEditor
AP.refreshRoleMarks = refreshRoleMarks
AP.presetMarks = presetMarks
end -- fim do bloco Aparência

-- CONFIG --------------------------------------------------------------
local pgConfig = createTab("Config", "Config", 9, "Config")
addSection(pgConfig, "Código de configuração (sem servidor)")
addInfo(pgConfig, "Gere o código, copie o texto e guarde onde quiser. Para restaurar, cole e toque em Aplicar.")
local codeRow = new("Frame", {
	Parent = pgConfig,
	LayoutOrder = nextOrder(pgConfig),
	Size = UDim2.new(1, 0, 0, 76),
	BackgroundColor3 = R("Row"),
}, { corner(10), stroke("Border", 1, 0.15) })
local codeBox = new("TextBox", {
	Parent = codeRow,
	Position = UDim2.fromOffset(8, 8),
	Size = UDim2.new(1, -16, 1, -16),
	BackgroundColor3 = R("Input"),
	Text = "",
	PlaceholderText = "{ ... }",
	PlaceholderColor3 = R("Muted"),
	TextColor3 = R("Text"),
	Font = Enum.Font.Code,
	TextSize = 12,
	ClearTextOnFocus = false,
	MultiLine = true,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
}, {
	corner(6),
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 6) }),
})
addSearchable(pgConfig, codeRow, "codigo configuracao exportar importar", false)
addButton(pgConfig, {
	Name = "Gerar código",
	Desc = "Cria o texto com as configurações atuais.",
	Button = "Gerar", Icon = "Gerar",
	Callback = function()
		codeBox.Text = HttpService:JSONEncode(values)
		notify("Código gerado: copie o texto", "Sucesso")
	end,
})
addButton(pgConfig, {
	Name = "Aplicar código",
	Desc = "Lê o texto da caixa e aplica.",
	Button = "Aplicar", Icon = "Aplicar",
	Callback = function()
		local ok, data = pcall(function()
			return HttpService:JSONDecode(codeBox.Text)
		end)
		if not (ok and typeof(data) == "table") then
			notify("Código inválido", "Erro")
			return
		end
		local n, ignored = 0, 0
		for key, v in pairs(data) do
			local c = registry[key]
			if c and typeof(v) == c.Type then
				c.Set(v, "user")
				n += 1
			else
				ignored += 1
			end
		end
		local msg = n .. " valores aplicados"
		if ignored > 0 then
			msg = msg .. ", " .. ignored .. " ignorados (chave ou tipo inválido)"
		end
		notify(msg, n > 0 and "Sucesso" or "Aviso")
	end,
})

addSection(pgConfig, "Padrões")
addButton(pgConfig, {
	Name = "Restaurar padrões",
	Desc = "Volta as opções do menu e o tema ao padrão. A progressão não é apagada.",
	Button = "Restaurar", Icon = "Restaurar",
	Callback = function()
		for _, c in pairs(registry) do
			if not c.NoReset then
				c.Set(c.Default, "reset")
			end
		end
		notify("Padrões restaurados", "Sucesso")
	end,
})

-- INFO ----------------------------------------------------------------
do -- bloco Info (locais isolados)
local pgInfo = createTab("Info", "Info", 10, "Info")
addSection(pgInfo, "Sobre")
addInfo(
	pgInfo,
	CONFIG.Name .. " " .. CONFIG.Version
		.. "\nBuild: " .. CONFIG.Build
		.. "\nCriador: " .. CONFIG.Creator.Name
		.. "\nInterface universal para experiências Roblox próprias ou autorizadas. Não executa automação de combate, farm, movimento nem teleporte."
)
addSection(pgInfo, "Compatibilidade")
local compatLbl = addInfo(pgInfo, "")
addSection(pgInfo, "Assets")
local assetLbl = addInfo(pgInfo, "")
addSection(pgInfo, "Dependências")
addInfo(
	pgInfo,
	"• Serviços do Roblox: Players, TweenService, UserInputService, RunService, GuiService, HttpService, MarketplaceService, Stats, Lighting.\n"
		.. "• Opcional: IDs de imagem em ICONS e CONFIG.Creator. Sem eles, o script desenha ícones e logo internamente."
)
addSection(pgInfo, "Créditos e licenças")
addInfo(
	pgInfo,
	"• Logo: fornecida pelo criador (" .. CONFIG.Creator.Name .. ").\n"
		.. "• Ícones e logo: imagens PNG do Horizon 1.0, com desenhos vetoriais de reserva se uma imagem falhar.\n"
		.. "• Nenhum asset de terceiros é incluído."
)

local function refreshInfo()
	compatLbl.Text = "Experiência: " .. (Experience.name or "identificando...")
		.. "\nPlaceId: " .. tostring(Experience.placeId) .. " | UniverseId: " .. tostring(Experience.universeId)
		.. "\n" .. Experience.statusText()
	local withId, total = 0, 0
	for key, id in pairs(ICONS) do
		if key ~= "Logo" then
			total += 1
			if id ~= "" then
				withId += 1
			end
		end
	end
	local avatar = "não configurado (marcador com iniciais)"
	if CONFIG.Creator.Avatar ~= "" then
		avatar = "imagem configurada"
	elseif CONFIG.Creator.UserId ~= 0 then
		avatar = "avatar do Roblox (UserId " .. CONFIG.Creator.UserId .. ")"
	end
	local imgOk, imgFail, imgWait, failNames = 0, 0, 0, {}
	for key, id in pairs(ICONS) do
		if id ~= "" then
			local st = iconStatus[id]
			if st == "Success" then
				imgOk += 1
			elseif st == "Failure" or st == "TimedOut" then
				imgFail += 1
				local inf = iconInfo[id]
				local kind = "tipo não consultado"
				if inf then
					kind = inf.typeId == 13 and "o ID é de Decal: o ImageLabel precisa do ID da Imagem"
						or (inf.typeId == 1 and "ID de Imagem: confira Open Use no Creator Dashboard" or ("tipo " .. tostring(inf.typeId)))
				end
				failNames[#failNames + 1] = key .. " = " .. string.match(id, "%d+") .. " (" .. st .. "; " .. kind .. ")"
			else
				imgWait += 1
			end
		end
	end
	table.sort(failNames)
	local logoState = ICONS.Logo == "" and "símbolo interno (sem ID)" or ("ID configurado, " .. (iconStatus[ICONS.Logo] or "aguardando resposta"))
	assetLbl.Text = "Logo: " .. logoState
		.. "\nÍcones: " .. withId .. " de " .. total .. " com ID; os demais são desenhados pelo script"
		.. "\nImagens (ícones + logo): " .. imgOk .. " carregadas, " .. imgFail .. " falharam, " .. imgWait .. " sem resposta"
		.. (imgFail > 0 and ("\nFalharam (ponto âmbar na interface): " .. table.concat(failNames, "; ")
			.. "\nPermissão: Creator Dashboard > Creations > Images > asset > Permissions: Open Use, ou conceda o jogo.") or "")
		.. "\nAvatar do criador: " .. avatar
end
table.insert(Experience.listeners, refreshInfo)
tabs.Info.onShow = refreshInfo
refreshInfo()
end -- fim do bloco Info

----------------------------------------------------------------------
-- === 10. LAYOUT, APLICAÇÃO DO TEMA, ABRIR/FECHAR
----------------------------------------------------------------------
local function applyLayout(compact)
	compactLayout = compact
	local w = compact and CONFIG.CompactWidth or CONFIG.WideWidth
	local sideW = compact and 56 or 152
	scaler.Size = UDim2.fromOffset(w, CONFIG.WindowHeight)
	sidebar.Size = UDim2.new(0, sideW, 1, -TOP_H)
	contentArea.Position = UDim2.fromOffset(sideW, TOP_H)
	contentArea.Size = UDim2.new(1, -sideW, 1, -TOP_H)
	for _, t in pairs(tabs) do
		t.name.Visible = not compact
		t.icon.Position = compact and UDim2.fromOffset(10, 8) or UDim2.fromOffset(11, 8)
	end
	versionBadge.Visible = not compact
	editionLbl.Visible = not compact
	layoutSidebar(compact)
end

updateScale = function()
	local vp = camera.ViewportSize
	local insetY = GuiService:GetGuiInset().Y
	-- Abaixo de ~527 px de largura, usa o layout compacto (só ícones)
	local wantCompact = (vp.X * 0.94 / CONFIG.WideWidth) < 0.8
	if wantCompact ~= compactLayout then
		applyLayout(wantCompact)
	end
	local w = compactLayout and CONFIG.CompactWidth or CONFIG.WideWidth
	local base = math.min(vp.X * 0.94 / w, (vp.Y - insetY - 12) / CONFIG.WindowHeight, 1.15)
	responsiveScale.Scale = math.max(base, 0.4) * userScale
	if scaler.Visible then
		task.defer(clampIntoView, scaler)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)

-- Aplica o tema inteiro: paleta, transparência, brilhos e estados visuais.
-- Não compara cores antigas: cada objeto foi registrado com seu papel.
function ThemeManager.apply()
	for k, v in pairs(ThemeManager.build(ThemeManager.state)) do
		THEME[k] = v
	end
	for i = #themed, 1, -1 do
		local e = themed[i]
		if e.inst:IsDescendantOf(gui) or (introBG and e.inst:IsDescendantOf(introBG)) then
			e.inst[e.prop] = THEME[e.role]
		else
			table.remove(themed, i)
		end
	end
	windowBg.BackgroundTransparency = 1 - ThemeManager.state.opacity / 100
	if opened then
		for _, g in ipairs(glowList) do
			g.inst.Transparency = glowT(g.base)
		end
	end
	for _, fn in ipairs(refreshers) do
		safe(fn)
	end
end

-- Grava o estado do tema em values (usado pelo código de configuração)
function ThemeManager.saveValues()
	local st = ThemeManager.state
	values.theme_preset = st.preset
	values.theme_custom = next(st.custom) and HttpService:JSONEncode(st.custom) or "{}"
	values.theme_opacity = st.opacity
	values.theme_brightness = st.brightness
	values.theme_glow = st.glow
	values.anim_on = st.anim
end

-- Ponto único de mudança: grava, aplica e sincroniza a interface do editor.
-- fromEditor = true evita reposicionar os sliders que o próprio jogador está arrastando.
function ThemeManager.commit(mode, fromEditor)
	ThemeManager.saveValues()
	ThemeManager.apply()
	if Trk.onChange then
		Trk.onChange()
	end
	if not fromEditor and AP.syncEditor then
		AP.syncEditor()
	end
	if AP.refreshRoleMarks then
		AP.refreshRoleMarks()
	end
	for name, mark in pairs(AP.presetMarks or {}) do
		mark.Transparency = (name == ThemeManager.state.preset) and 0 or 1
	end
end

-- Trocar de paleta limpa as cores personalizadas
function ThemeManager.selectPreset(name, mode)
	if not PRESETS[name] then
		return
	end
	ThemeManager.state.preset = name
	ThemeManager.state.custom = {}
	ThemeManager.commit(mode)
end

registry.theme_preset = {
	Type = "string",
	Default = "OBSIDIAN",
	Set = function(v, mode)
		if PRESETS[v] then
			ThemeManager.state.preset = v
		end
		ThemeManager.commit(mode)
	end,
}
registry.theme_custom = {
	Type = "string",
	Default = "{}",
	Set = function(v, mode)
		local ok, data = pcall(function()
			return HttpService:JSONDecode(v)
		end)
		local clean = {}
		if ok and typeof(data) == "table" then
			for _, r in ipairs(THEME_ROLES) do
				local c = data[r.key]
				if typeof(c) == "table" and tonumber(c.h) and tonumber(c.s) and tonumber(c.v) then
					clean[r.key] = {
						h = tonumber(c.h) % 360,
						s = math.clamp(tonumber(c.s), 0, 100),
						v = math.clamp(tonumber(c.v), 0, 100),
					}
				end
			end
		end
		ThemeManager.state.custom = clean
		ThemeManager.commit(mode)
	end,
}

-- Inicializa a interface do tema com o estado atual
AP.syncEditor()
AP.refreshRoleMarks()
for name, mark in pairs(AP.presetMarks) do
	mark.Transparency = (name == ThemeManager.state.preset) and 0 or 1
end

makeDraggable(topbar, scaler)

local function setMinimized(v)
	minimized = v
	setIconKey(minIcon, v and "Expandir" or "Minimizar")
	tween(holder, 0.35, { Size = v and UDim2.new(1, 0, 0, TOP_H) or UDim2.fromScale(1, 1) })
end
minBtn.MouseButton1Click:Connect(function()
	setMinimized(not minimized)
end)

-- Botão flutuante com o logo (sempre acessível com o menu fechado)
local fab = new("TextButton", {
	Name = "Toggle",
	Parent = gui,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, 42, 0.5, 0),
	Size = UDim2.fromOffset(56, 56),
	BackgroundColor3 = R("Bg"),
	Text = "",
	AutoButtonColor = false,
	Visible = false,
	ZIndex = 20,
}, { round(), stroke("Accent", 2.5, 0) })
local fabScale = new("UIScale", { Parent = fab, Scale = 0.001 })
createLogo(fab, 46, UDim.new(1, 0), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
local fabGlow = new("Frame", {
	Parent = fab,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, 10, 1, 10),
	BackgroundTransparency = 1,
}, { round() })
local fabGlowStroke = stroke("Highlight", 5, 0.6)
fabGlowStroke.Parent = fabGlow
local fabPulse = TweenService:Create(
	fabGlowStroke,
	TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Transparency = 0.9 }
)
local fabDrag = makeDraggable(fab, fab)

-- Loop de FPS e ping: roda com o menu aberto OU com o FPS na tela ligado
local hbConn
local acc, frames = 0, 0
local function getPing()
	local ok, v = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	if ok and v then
		return math.floor(v)
	end
	return math.floor(player:GetNetworkPing() * 2000)
end
local function onHeartbeat(dt)
	frames += 1
	acc += dt
	if acc >= 0.5 then
		local fps = math.floor(frames / acc + 0.5)
		frames, acc = 0, 0
		fpsOverlay.Text = "FPS " .. fps
		if opened and currentTab == "Inicio" and Trk.stats then
			Trk.stats.fps.Text = tostring(fps)
			Trk.stats.ping.Text = tostring(getPing())
			Trk.stats.players.Text = tostring(#Players:GetPlayers())
		end
	end
end
refreshHeartbeat = function()
	local need = opened or values.showfps == true
	if need and not hbConn then
		acc, frames = 0, 0
		hbConn = RunService.Heartbeat:Connect(onHeartbeat)
	elseif not need and hbConn then
		hbConn:Disconnect()
		hbConn = nil
	end
end

local function setOpen(v)
	if busy or v == opened then
		return
	end
	opened = v
	cancelAllGestures()
	refreshHeartbeat()
	if v then
		scaler.Visible = true
		animScale.Scale = 0.92
		window.GroupTransparency = 1
		glowStrokeInner.Transparency = 1
		glowStrokeOuter.Transparency = 1
		tween(animScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(window, 0.25, { GroupTransparency = 0 })
		tween(glowStrokeInner, 0.3, { Transparency = glowT(0.1) })
		tween(glowStrokeOuter, 0.3, { Transparency = glowT(0.86) })
		shadow.BackgroundTransparency = 1
		tween(shadow, 0.3, { BackgroundTransparency = 0.55 })
		tween(fabScale, 0.2, { Scale = 0.001 })
		fabPulse:Pause()
		task.delay(0.22, function()
			if opened then
				fab.Visible = false
			end
		end)
		task.defer(clampIntoView, scaler)
	else
		tween(animScale, 0.22, { Scale = 0.92 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(window, 0.2, { GroupTransparency = 1 })
		tween(glowStrokeInner, 0.2, { Transparency = 1 })
		tween(glowStrokeOuter, 0.2, { Transparency = 1 })
		tween(shadow, 0.2, { BackgroundTransparency = 1 })
		fab.Visible = true
		fabScale.Scale = 0.001
		tween(fabScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		fabPulse:Play()
		task.defer(clampIntoView, fab)
		task.delay(0.25, function()
			if not opened then
				scaler.Visible = false
			end
		end)
	end
end

closeBtn.MouseButton1Click:Connect(function()
	setOpen(false)
end)
fab.MouseButton1Click:Connect(function()
	if fabDrag.moved then
		return
	end
	setOpen(true)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or busy then
		return
	end
	if input.KeyCode == CONFIG.ToggleKey then
		setOpen(not opened)
	end
end)

----------------------------------------------------------------------
-- === 11. ABERTURA E INÍCIO
-- Abertura Matrix/terminal: usa a paleta do tema atual, reaproveita os mesmos objetos
-- a cada quadro e mostra apenas progresso real (etapas concluídas de verdade).
----------------------------------------------------------------------
updateScale()
selectTab("Inicio")

-- Rede de segurança: o hub sempre abre, mesmo que a abertura falhe ou trave
-- Diagnóstico dos PNGs (segundo plano; não troca nenhum ID). Espera o resultado do carregamento e, para
-- cada imagem que falhou, consulta o tipo do asset só para informar em Info -> Assets (Decal x Imagem).
-- O que continuar falhando fica com ponto âmbar na interface e é avisado uma vez.
task.spawn(function()
	local function failedIds()
		local out = {}
		for _, id in pairs(ICONS) do
			if id ~= "" and (iconStatus[id] == "Failure" or iconStatus[id] == "TimedOut") then
				out[id] = true
			end
		end
		return out
	end
	local t0 = os.clock()
	while os.clock() - t0 < 10 do
		local pending = false
		for _, id in pairs(ICONS) do
			if id ~= "" and iconStatus[id] == nil then
				pending = true
				break
			end
		end
		if not pending then
			break
		end
		task.wait(0.5)
	end
	local failed = failedIds()
	local count = 0
	for id in pairs(failed) do
		count += 1
		local n = tonumber(string.match(id, "%d+"))
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(n, Enum.InfoType.Asset)
		end)
		if ok and info then
			iconInfo[id] = { typeId = info.AssetTypeId, name = info.Name }
		end
		task.wait(0.25)
	end
	if count > 0 then
		notify(count .. " imagem(ns) do Horizon não carregaram. Veja Info > Assets.", "Aviso")
	end
end)

task.delay(CONFIG.SplashTime + 16, function()
	if busy then
		destroyIntro()
		busy = false
		setOpen(true)
		refreshHeartbeat()
	end
end)

task.spawn(function()
	local conn
	local alive = true

	local ok, err = pcall(function()
		local vp = camera.ViewportSize
		local inset = GuiService:GetGuiInset().Y
		local tStart = os.clock()
		local skipped = false

		destroyIntro() -- nunca deixa duas camadas de abertura ao mesmo tempo

		-- Camada de fundo: ScreenGui próprio com ScreenInsets = None, ou seja, cobre a tela real
		-- (inclusive as laterais do notch/furo da câmera em paisagem). Só contém fundo, chuva e
		-- partículas, que não são interativos. Fica logo abaixo do ScreenGui principal.
		introBG = new("ScreenGui", {
			Name = "HorizonIntroBG",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			DisplayOrder = gui.DisplayOrder - 1,
			Parent = playerGui,
		})
		local okInsets = pcall(function()
			introBG.ScreenInsets = Enum.ScreenInsets.None
		end)
		if not okInsets then
			warn("[HORIZON] ScreenInsets indisponível: o fundo da abertura pode não cobrir as laterais")
		end
		local bgRoot = new("CanvasGroup", {
			Name = "IntroBG",
			Parent = introBG,
			Position = UDim2.fromScale(0, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = R("Bg"),
			BorderSizePixel = 0,
			ZIndex = 1,
			Active = true,
		})

		-- Camada de conteúdo (logo, textos, terminal, progresso): fica no ScreenGui principal,
		-- que respeita a área segura do aparelho. Transparente para o fundo aparecer por trás.
		local intro = new("CanvasGroup", {
			Name = "Intro",
			Parent = gui,
			Position = UDim2.fromScale(0, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 100,
			Active = true,
		})

		-- Chuva de código: um rótulo por coluna, reaproveitado a cada quadro
		local textSize = math.clamp(math.floor(vp.Y / 26), 11, 16)
		local cols = math.clamp(math.floor(vp.X / (textSize * 1.15)), 12, 60)
		local colW = vp.X / cols
		local rows = math.ceil(vp.Y / (textSize * 1.2)) + 8
		local CHARS = "01ABCDEF<>/\\|{}[]$#%&*+=-:;"
		local pool = {}
		local rowsBuilt = 0
		local function buildPool(rowCount)
			rowsBuilt = rowCount
			for p = 1, 14 do
				local chars = {}
				for r = 1, rowCount do
					local n = math.random(#CHARS)
					chars[r] = string.sub(CHARS, n, n)
				end
				pool[p] = table.concat(chars, "\n")
			end
		end
		buildPool(rows)

		local rain = new("Frame", {
			Parent = bgRoot,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 1,
		})
		local gradients = {}
		local drops = {}
		for i = 1, cols do
			local lbl = new("TextLabel", {
				Parent = rain,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset((i - 1) * colW, -vp.Y),
				Size = UDim2.fromOffset(colW, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = pool[math.random(#pool)],
				Font = Enum.Font.Code,
				TextSize = textSize,
				TextColor3 = Color3.new(1, 1, 1),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextYAlignment = Enum.TextYAlignment.Top,
				ZIndex = 1,
			})
			local g = new("UIGradient", {
				Parent = lbl,
				Rotation = 90,
				Color = ColorSequence.new(THEME.Accent, THEME.AccentLight),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.7, 0.7),
					NumberSequenceKeypoint.new(1, 0),
				}),
			})
			table.insert(gradients, g)
			drops[i] = {
				lbl = lbl,
				x = (i - 1) * colW,
				y = -math.random(0, vp.Y),
				speed = vp.Y * (0.22 + math.random() * 0.38),
			}
		end
		local function recolor()
			for _, g in ipairs(gradients) do
				g.Color = ColorSequence.new(THEME.Accent, THEME.AccentLight)
			end
		end
		table.insert(refreshers, recolor)

		-- Partículas discretas
		local PN = (vp.X * vp.Y > 600000) and 26 or 18
		local parts = {}
		for i = 1, PN do
			local d = math.random(2, 4)
			local f = new("Frame", {
				Parent = bgRoot,
				Size = UDim2.fromOffset(d, d),
				BackgroundColor3 = R("Highlight"),
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, { round() })
			parts[i] = {
				f = f,
				x = math.random() * vp.X,
				y = math.random() * vp.Y,
				vx = (math.random() - 0.5) * 18,
				vy = -(8 + math.random() * 26),
			}
			f.Position = UDim2.fromOffset(parts[i].x, parts[i].y)
		end

		-- Conteúdo central: logo, título e perfil do criador
		local uiScale = new("UIScale", { Scale = math.clamp(math.min(vp.X / 560, vp.Y / 380), 0.55, 1.25) })
		local center = new("Frame", {
			Parent = intro,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(520, 300),
			BackgroundTransparency = 1,
			ZIndex = 5,
		}, { uiScale })
		createLogo(center, 120, nil, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 0),
			ZIndex = 5,
		})
		label(center, CONFIG.Name .. " " .. CONFIG.Version, 38, "Text", Enum.Font.GothamBlack, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 130),
			Size = UDim2.new(1, 0, 0, 46),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 5,
		})
		label(center, "interface universal · temas dinâmicos", 14, "AccentLight", Enum.Font.Code, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 180),
			Size = UDim2.new(1, 0, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 5,
		})

		local chip = new("Frame", {
			Parent = center,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 218),
			Size = UDim2.fromOffset(250, 56),
			BackgroundColor3 = R("Panel"),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			ZIndex = 5,
		}, { round(), stroke("Accent", 1.5, 0.2) })
		local av = new("Frame", {
			Parent = chip,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = R("Row"),
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 6,
		}, { round(), stroke("Highlight", 1.5, 0) })
		local avImg = new("ImageLabel", {
			Parent = av,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Crop,
			Visible = false,
			ZIndex = 7,
		})
		local creatorName = CONFIG.Creator.Name
		local initials = string.sub(creatorName, 1, 1) .. (string.match(creatorName, "%u") or "")
		local avInit = label(av, initials, 15, "AccentLight", Enum.Font.GothamBlack, {
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 7,
		})
		local function setAvatar(image)
			avImg.Image = image
			avImg.Visible = true
			avInit.Visible = false
		end
		if CONFIG.Creator.Avatar ~= "" then
			setAvatar(CONFIG.Creator.Avatar)
		elseif CONFIG.Creator.UserId ~= 0 then
			task.spawn(function()
				local okThumb, content = pcall(function()
					return Players:GetUserThumbnailAsync(
						CONFIG.Creator.UserId,
						Enum.ThumbnailType.HeadShot,
						Enum.ThumbnailSize.Size100x100
					)
				end)
				if okThumb and content and alive then
					setAvatar(content)
				end
			end)
		end
		label(chip, creatorName, 16, "Text", Enum.Font.GothamBlack, {
			Position = UDim2.fromOffset(58, 9),
			Size = UDim2.new(1, -68, 0, 20),
			ZIndex = 6,
		})
		label(chip, "criador do Horizon", 11, "Muted", Enum.Font.GothamBold, {
			Position = UDim2.fromOffset(58, 31),
			Size = UDim2.new(1, -68, 0, 14),
			ZIndex = 6,
		})

		-- Terminal e progresso real (cada etapa só conta quando realmente termina)
		local term = label(intro, "", 12, "AccentLight", Enum.Font.Code, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 14, 1, -16),
			Size = UDim2.new(1, -28, 0, 96),
			TextYAlignment = Enum.TextYAlignment.Bottom,
			ZIndex = 5,
		})
		local termLines = {}
		local cursorOn = true
		local function paintTerm()
			term.Text = table.concat(termLines, "\n") .. (cursorOn and "_" or " ")
		end
		local function say(text)
			table.insert(termLines, text)
			if #termLines > 5 then
				table.remove(termLines, 1)
			end
			paintTerm()
		end
		task.spawn(function()
			while alive and bgRoot.Parent do
				cursorOn = not cursorOn
				paintTerm()
				task.wait(0.5)
			end
		end)

		local barBg = new("Frame", {
			Parent = intro,
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 3),
			BackgroundColor3 = R("Border"),
			BorderSizePixel = 0,
			ZIndex = 6,
		})
		local barFill = new("Frame", {
			Parent = barBg,
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = R("Accent"),
			BorderSizePixel = 0,
			ZIndex = 7,
		})
		local stages = { interface = false, experience = false }
		local function mark(stage, line)
			if stages[stage] then
				return
			end
			stages[stage] = true
			local n = 0
			for _, v in pairs(stages) do
				if v then
					n += 1
				end
			end
			tween(barFill, 0.35, { Size = UDim2.fromScale(n / 2, 1) })
			if line then
				say(line)
			end
		end

		local skipBtn = new("TextButton", {
			Parent = intro,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14, 0, inset + 10),
			Size = UDim2.fromOffset(84, 34),
			BackgroundColor3 = R("Button"),
			Text = "PULAR",
			TextColor3 = R("OnAccent"),
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			AutoButtonColor = false,
			ZIndex = 10,
		}, { corner(8) })
		hover(skipBtn, "Button", "ButtonHover")
		skipBtn.MouseButton1Click:Connect(function()
			skipped = true
		end)

		-- Animação: uma única conexão, sem criar objetos novos a cada quadro
		local lastW, lastH = 0, 0
		local lastSW, lastSH = 0, 0
		conn = RunService.RenderStepped:Connect(function(dt)
			-- Se a abertura foi encerrada por outro caminho (erro ou rede de segurança), para aqui
			if not bgRoot.Parent then
				if conn then
					conn:Disconnect()
					conn = nil
				end
				return
			end
			dt = math.min(dt, 0.05)
			-- Fundo: tamanho real da camada de tela cheia (cai para ViewportSize antes do 1º layout)
			local vs = bgRoot.AbsoluteSize
			if vs.X < 1 or vs.Y < 1 then
				vs = camera.ViewportSize
			end
			local W, H = vs.X, vs.Y
			-- Conteúdo: tamanho da área segura (onde ficam os textos)
			local sa = intro.AbsoluteSize
			local SW, SH = W, H
			if sa.X >= 1 and sa.Y >= 1 then
				SW, SH = sa.X, sa.Y
			end
			if W ~= lastW or H ~= lastH or SW ~= lastSW or SH ~= lastSH then
				lastW, lastH, lastSW, lastSH = W, H, SW, SH
				colW = W / cols
				for i = 1, cols do
					local d = drops[i]
					d.x = (i - 1) * colW
					d.lbl.Size = UDim2.fromOffset(colW, 0)
				end
				-- Tela mais alta depois de girar: recria o texto das colunas com linhas suficientes
				local needRows = math.ceil(H / (textSize * 1.2)) + 8
				if needRows > rowsBuilt then
					buildPool(needRows)
				end
				uiScale.Scale = math.clamp(math.min(SW / 560, SH / 380), 0.55, 1.25)
			end
			for i = 1, cols do
				local d = drops[i]
				d.y += d.speed * dt
				if d.y > H then
					local h = d.lbl.AbsoluteSize.Y
					if h < 1 then
						h = H
					end
					d.y = -h - math.random(0, math.floor(H * 0.5))
					d.lbl.Text = pool[math.random(#pool)]
				end
				d.lbl.Position = UDim2.fromOffset(d.x, d.y)
			end
			for i = 1, PN do
				local p = parts[i]
				p.x += p.vx * dt
				p.y += p.vy * dt
				if p.y < -6 then
					p.y = H + 6
					p.x = math.random() * W
				end
				if p.x < -6 then
					p.x = W + 6
				elseif p.x > W + 6 then
					p.x = -6
				end
				p.f.Position = UDim2.fromOffset(p.x, p.y)
			end
		end)

		-- Sequência real de inicialização
		say("> horizon " .. CONFIG.Version)
		mark("interface", "> interface carregada")
		task.spawn(function()
			Experience.detect()
			if alive then
				mark("experience", "> experiência: " .. (Experience.name or "?"))
				say("> " .. Experience.statusText())
			end
		end)
		-- Tempo mínimo de exibição; termina antes se o jogador pular ou desligar a animação
		while alive and not skipped do
			local elapsed = os.clock() - tStart
			if not ThemeManager.state.anim then
				break
			end
			if elapsed >= CONFIG.SplashTime and (stages.experience or elapsed >= CONFIG.SplashTime + 3) then
				break
			end
			task.wait(0.05)
		end

		say("> pronto")
		local fade = (skipped or not ThemeManager.state.anim) and 0.15 or 0.45
		tween(intro, fade, { GroupTransparency = 1 })
		tween(bgRoot, fade, { GroupTransparency = 1 })
		task.wait(fade + 0.05)

		-- Limpeza: conexões, atualização de cores e objetos da abertura
		alive = false
		if conn then
			conn:Disconnect()
			conn = nil
		end
		for i = #refreshers, 1, -1 do
			if refreshers[i] == recolor then
				table.remove(refreshers, i)
			end
		end
		destroyIntro()

		busy = false
		setOpen(true)
		refreshHeartbeat()
	end)

	if not ok then
		alive = false
		warn("[HORIZON] falha na abertura (a interface abre sem a animação): " .. tostring(err))
		if conn then
			conn:Disconnect()
			conn = nil
		end
		destroyIntro()
		busy = false
		setOpen(true)
		refreshHeartbeat()
	end
end)


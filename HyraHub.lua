--[[
	HYRA HUB 5.0
	Tipo: LocalScript
	Local: StarterPlayer > StarterPlayerScripts

	Seções (Ctrl+F no "=== N."):
	  === 1. SERVIÇOS
	  === 2. CONFIGURAÇÃO (nome, tecla, ícones, paleta de cores)
	  === 3. UTILIDADES (inclui o rastreador de ponteiro, corrige o bug dos 2 dedos)
	  === 4. ESTADO
	  === 5. SAVE (cliente + diagnóstico)
	  === 6. INTERFACE BASE
	  === 7. COMPONENTES
	  === 8. MÓDULOS, ABAS E FUNÇÕES (adicione seus recursos aqui)
	  === 9. LAYOUT, TEMA, ABRIR/FECHAR
	  === 10. ABERTURA E INÍCIO

	NOVO NA 4.0: cartões de jogadores, teleporte validado no SERVIDOR, textos mais vivos,
	seleção de aba sem barra lateral, logo "DVD" na abertura.

	NOVO NA 5.0: arquitetura de MÓDULOS (seção === 8a). Cada recurso ligável/desligável
	(hoje: Jogadores, Jogador) é registrado com nome, descrição, ícone, verificação de
	compatibilidade, Enable/Disable e limpeza. A aba "Módulos" é gerada a partir desse
	registro — adicionar um módulo novo não exige mexer no layout da GUI. Veja o guia
	"Como criar um módulo" no arquivo GUIA_MODULOS.md.

	SALVAMENTO PERMANENTE: o DataStore só existe no servidor. A lógica fica aqui;
	"Hyra Hub 3.0 - Servidor.lua" (Script em ServerScriptService) só lê/grava.
	O Roblox NÃO permite que um LocalScript crie arquivos no aparelho. A alternativa
	sem servidor é o "código de configuração" (Config > Gerar/Aplicar código).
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
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
while not camera do
	task.wait()
	camera = workspace.CurrentCamera
end

----------------------------------------------------------------------
-- === 2. CONFIGURAÇÃO
----------------------------------------------------------------------
local CONFIG = {
	Name = "HYRA HUB",
	Version = "5.0",
	ToggleKey = Enum.KeyCode.RightShift,
	SplashTime = 2.2,
	WindowHeight = 380,
	WideWidth = 620, -- layout normal (barra lateral com nomes)
	CompactWidth = 440, -- layout compacto (barra lateral só com ícones, telas estreitas)
	DefaultHue = 354, -- matiz do vermelho Hyra (0-359)
	SaveMode = "server", -- "server" (permanente, precisa do Script) | "session" (só sessão)
}

-- >>> IDs DOS ÍCONES: "rbxassetid://NUMERO". Vazio = símbolo padrão. <<<
local ICONS = {
	Logo = "",
	Inicio = "",
	Jogadores = "",
	Jogador = "",
	Modulos = "",
	Ferramentas = "",
	Aparencia = "",
	Informacoes = "",
	Config = "",
	Fechar = "",
	Minimizar = "",
	Expandir = "",
	Pesquisar = "",
	Salvar = "",
	Carregar = "",
	Teleporte = "",
	Aviso = "",
	Erro = "",
	Sucesso = "",
}

local FALLBACK_ICONS = {
	Inicio = "🏠",
	Jogadores = "👥",
	Jogador = "🏃",
	Modulos = "🧩",
	Ferramentas = "🛠",
	Aparencia = "🎨",
	Informacoes = "ℹ",
	Config = "⚙",
	Fechar = "X",
	Minimizar = "-",
	Expandir = "+",
	Pesquisar = "🔍",
	Salvar = "💾",
	Carregar = "📂",
	Teleporte = "📍",
	Aviso = "⚠",
	Erro = "✖",
	Sucesso = "✔",
}

-- Paleta derivada de UM matiz: trocar o matiz recolore o menu inteiro.
local function hsv(h, s, v)
	return Color3.fromHSV(h, s, v)
end
local function buildPalette(hueDeg)
	local h = (hueDeg % 360) / 360
	return {
		Red = hsv(h, 0.86, 1),
		RedLight = hsv(h, 0.67, 1),
		RedDark = hsv(h, 0.86, 0.55),
		RedDeep = hsv(h, 0.86, 0.24),
		BtnA = hsv(h, 0.80, 0.98),
		BtnB = hsv(h, 0.88, 0.63),
		HdrA = hsv(h, 0.92, 0.47),
		HdrB = hsv(h, 0.85, 0.14),
		TabA = hsv(h, 0.92, 0.67),
		TabB = hsv(h, 0.90, 0.34),
		CardA = hsv(h, 0.76, 0.23),
		CardB = hsv(h, 0.55, 0.09),
		SplashEnd = hsv(h, 0.91, 0.27),
		Sidebar = hsv(h, 0.62, 0.095),
		Row = hsv(h, 0.62, 0.125),
		RowHover = hsv(h, 0.67, 0.18),
		Input = hsv(h, 0.55, 0.07),
		Off = hsv(h, 0.48, 0.245),
		BgTop = hsv(h, 0.50, 0.08),
		TitleA = hsv(h, 0.06, 1),
	}
end

local THEME = {
	Black = Color3.fromRGB(8, 8, 10),
	Text = Color3.fromRGB(245, 245, 247),
	SubText = Color3.fromRGB(224, 210, 214), -- 4.0: mais claro (antes 192,192,200)
	Muted = Color3.fromRGB(178, 154, 160), -- 4.0: mais claro (antes 125,105,110)
	Base = Color3.new(1, 1, 1), -- só base para UIGradient
}
local currentPalette = buildPalette(CONFIG.DefaultHue)
for k, v in pairs(currentPalette) do
	THEME[k] = v
end

local TOP_H = 46

----------------------------------------------------------------------
-- === 3. UTILIDADES
----------------------------------------------------------------------
local function new(className, props, children)
	local inst = Instance.new(className)
	local parent
	if props then
		for k, v in pairs(props) do
			if k == "Parent" then
				parent = v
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
local function stroke(color, thickness, transparency)
	return new("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end
-- UIGradient só em Frames separados (nunca em CanvasGroup nem em objeto com texto).
local function gradient(c0, c1, rotation)
	return new("UIGradient", { Color = ColorSequence.new(c0, c1), Rotation = rotation or 90 })
end

local function label(parent, text, size, color, font, extra)
	local props = {
		Parent = parent,
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		TextColor3 = color or THEME.Text,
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

local function makeIcon(parent, key, size, color, extra)
	local id = ICONS[key]
	local obj
	if id and id ~= "" then
		obj = new("ImageLabel", {
			Parent = parent,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(size, size),
			Image = id,
			ImageColor3 = color or THEME.Text,
			ScaleType = Enum.ScaleType.Fit,
		})
	else
		obj = new("TextLabel", {
			Parent = parent,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(size, size),
			Text = FALLBACK_ICONS[key] or "•",
			TextSize = math.floor(size * 0.85),
			Font = Enum.Font.GothamBold,
			TextColor3 = color or THEME.Text,
		})
	end
	if extra then
		for k, v in pairs(extra) do
			obj[k] = v
		end
	end
	return obj
end

local orderCounter = setmetatable({}, { __mode = "k" })
local function nextOrder(parent)
	orderCounter[parent] = (orderCounter[parent] or 0) + 1
	return orderCounter[parent]
end

local function safe(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[HYRA HUB] erro em callback: " .. tostring(err))
	end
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
			BackgroundColor3 = THEME.Red,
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
-- RASTREADOR DE PONTEIRO  (correção dos bugs 1, 2 e 3)
-- Problema da 2.0: o arrasto usava UserInputService.InputChanged global SEM saber
-- qual dedo iniciou o gesto. Com 2 dedos, o movimento do OUTRO dedo (ex.: direcional
-- do jogo) também movia a janela/slider. Além disso, as conexões ficavam
-- permanentes, mesmo com o menu fechado.
-- Agora: cada controle acompanha UM único InputObject (o dedo/botão que começou),
-- ignora outros dedos, e as conexões só existem durante o gesto.
----------------------------------------------------------------------
local activeGestures = {} -- finish() de cada gesto em andamento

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
			return -- já há um dedo/botão neste controle: ignora o segundo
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
			-- fim do gesto: só o NOSSO input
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

-- Mantém um elemento dentro da tela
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

-- Arrasto de janela/botão usando o rastreador (retorna estado .moved)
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

local function createLogo(parent, size, radius, extra)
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
	if ICONS.Logo ~= "" then
		new("ImageLabel", {
			Parent = frame,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = THEME.Black,
			BorderSizePixel = 0,
			Image = ICONS.Logo,
			ScaleType = Enum.ScaleType.Fit,
		}, { new("UICorner", { CornerRadius = radius }) })
	else
		local bg = new("Frame", {
			Parent = frame,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = THEME.Black,
			BorderSizePixel = 0,
		}, { new("UICorner", { CornerRadius = radius }), stroke(THEME.Red, 2, 0.2) })
		local t = new("TextLabel", {
			Parent = bg,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "HY",
			Font = Enum.Font.GothamBlack,
			TextScaled = true,
			TextColor3 = THEME.Base,
		}, {
			new("UIPadding", {
				PaddingTop = UDim.new(0.2, 0),
				PaddingBottom = UDim.new(0.2, 0),
				PaddingLeft = UDim.new(0.12, 0),
				PaddingRight = UDim.new(0.12, 0),
			}),
		})
		gradient(THEME.RedLight, THEME.RedDark, 90).Parent = t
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

local values = {} -- chave -> valor (é isto que é salvo)
local registry = {} -- chave -> {Type, Set, Default}
local searchables = {} -- página -> {{frame, key, section, dyn}}
local tabs = {}

local S = { walk = 16, jump = 50, walkMod = false, jumpMod = false, infjump = false }
-- Módulos: registrados via ModuleAPI (seção 8a), perto da aba de cada um.

-- funções definidas mais abaixo, usadas por callbacks
local refreshHeartbeat
local updateScale
local scheduleTheme
local setInfJump
local restorePlayerEffects
local reapplyPlayerEffects
local selectTab

----------------------------------------------------------------------
-- === 6a. GUI RAIZ (antes do save, para poder notificar)
----------------------------------------------------------------------
for _, name in ipairs({ "HyraHub", "KyraHub" }) do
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
	Name = "HyraHub",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 100,
	Parent = playerGui,
})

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
		BackgroundColor3 = THEME.Sidebar,
		ZIndex = 60,
	}, { corner(10), stroke(THEME.Red, 1.5, 0.15) })
	currentToast = toast
	makeIcon(toast, kind or "Sucesso", 16, THEME.RedLight, { Position = UDim2.fromOffset(10, 11), ZIndex = 61 })
	label(toast, text, 13, THEME.Text, Enum.Font.GothamBold, {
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
-- === 5. SAVE (cliente)
-- Fluxo: componentes -> values -> Save.queue() -> (1,5 s) -> RemoteFunction "Save"
--        -> Script do servidor -> DataStore.   Ao entrar: Save.load().
-- Só chamamos de "permanente" quando o servidor realmente respondeu.
----------------------------------------------------------------------
local Save = {
	folder = nil,
	loadRemote = nil,
	saveRemote = nil,
	permanent = false,
	queued = false,
	note = nil,
	lastLoad = "ainda não carregou",
	lastSend = "nenhum envio",
	labels = {},
}

function Save.diagText()
	local lines = {
		"Modo: " .. CONFIG.SaveMode,
		"Permanente: " .. (Save.permanent and "SIM (servidor respondeu)" or "NÃO (somente nesta sessão)"),
	}
	if Save.note then
		table.insert(lines, "Aviso: " .. Save.note)
	end
	table.insert(lines, "Último carregamento: " .. Save.lastLoad)
	table.insert(lines, "Último envio: " .. Save.lastSend)
	table.insert(
		lines,
		"Ambiente: " .. (RunService:IsStudio() and "Studio" or "jogo publicado")
			.. " | Toque: " .. tostring(UserInputService.TouchEnabled)
	)
	return table.concat(lines, "\n")
end

function Save.refreshLabels()
	for _, l in ipairs(Save.labels) do
		l.Text = Save.diagText()
	end
end

function Save.init()
	if CONFIG.SaveMode ~= "server" then
		Save.note = "modo SA: sem Script de servidor, nada é gravado entre sessões"
		return
	end
	local folder = ReplicatedStorage:WaitForChild("HyraHubRemotes", 6)
	if not folder then
		Save.note = "HyraHubRemotes não encontrado: o Script do servidor não está instalado/ativo"
		warn("[HYRA HUB] " .. Save.note)
		return
	end
	Save.folder = folder
	Save.loadRemote = folder:WaitForChild("Load", 4)
	Save.saveRemote = folder:WaitForChild("Save", 4)
	Save.permanent = Save.loadRemote ~= nil and Save.saveRemote ~= nil
	if not Save.permanent then
		Save.note = "RemoteFunctions Load/Save não encontradas"
	end
end

function Save.send(silent)
	if not Save.permanent then
		if not silent then
			notify("Somente nesta sessão: nada é gravado", "Aviso")
		end
		return
	end
	task.spawn(function()
		local ok, accepted, err = pcall(function()
			return Save.saveRemote:InvokeServer(values)
		end)
		local stamp = os.date("%H:%M:%S")
		if ok and accepted == true then
			Save.lastSend = stamp .. " aceito pelo servidor"
				.. (err and (" | último erro de gravação: " .. tostring(err)) or "")
			notify("Configurações salvas", "Sucesso")
		else
			Save.lastSend = stamp .. " FALHOU: " .. tostring(ok and err or accepted)
			notify("Falha ao salvar", "Erro")
		end
		Save.refreshLabels()
	end)
end

function Save.queue()
	if not Save.permanent or Save.queued then
		return
	end
	Save.queued = true
	task.delay(1.5, function()
		Save.queued = false
		Save.send(true)
	end)
end

function Save.load()
	if not Save.permanent then
		return false
	end
	local ok, success, data = pcall(function()
		return Save.loadRemote:InvokeServer()
	end)
	local stamp = os.date("%H:%M:%S")
	if not ok then
		Save.lastLoad = stamp .. " erro: " .. tostring(success)
	elseif success ~= true or typeof(data) ~= "table" then
		Save.lastLoad = stamp .. " servidor recusou: " .. tostring(data)
	else
		local n = 0
		for key, v in pairs(data) do
			local c = registry[key]
			if c and typeof(v) == c.Type then
				c.Set(v, "load")
				n += 1
			end
		end
		Save.lastLoad = stamp .. " OK (" .. n .. " valores aplicados)"
		Save.refreshLabels()
		return true
	end
	Save.refreshLabels()
	return false
end

----------------------------------------------------------------------
-- === 6b. INTERFACE BASE (janela)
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
local glowStrokeOuter = stroke(THEME.Red, 4, 1)
glowStrokeOuter.Parent = glowOuter

local glowInner = new("Frame", {
	Name = "GlowInner",
	Parent = holder,
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
}, { corner(12) })
local glowStrokeInner = stroke(THEME.Red, 2, 1)
glowStrokeInner.Parent = glowInner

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
	BackgroundColor3 = THEME.Base,
	BorderSizePixel = 0,
	ZIndex = 1,
}, { gradient(THEME.BgTop, THEME.Black, 90) })

local topbar = new("Frame", {
	Name = "TopBar",
	Parent = window,
	Size = UDim2.new(1, 0, 0, TOP_H),
	BackgroundColor3 = THEME.Base,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 2,
}, { gradient(THEME.HdrA, THEME.HdrB, 0) })

new("Frame", {
	Parent = topbar,
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.new(1, 0, 0, 2),
	BackgroundColor3 = THEME.Base,
	BorderSizePixel = 0,
}, { gradient(THEME.Red, THEME.RedDark, 0) })

createLogo(topbar, 32, UDim.new(0, 8), { Position = UDim2.fromOffset(10, 7) })

local titleLbl = label(topbar, CONFIG.Name, 19, THEME.Base, Enum.Font.GothamBlack, {
	Position = UDim2.fromOffset(50, 0),
	Size = UDim2.new(0, 108, 1, 0),
})
gradient(THEME.TitleA, THEME.Red, 90).Parent = titleLbl

local versionBadge = new("Frame", {
	Parent = topbar,
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 160, 0.5, 0),
	Size = UDim2.fromOffset(math.max(34, #CONFIG.Version * 7 + 14), 20),
	BackgroundColor3 = THEME.Red,
	BorderSizePixel = 0,
}, { corner(6) })
label(versionBadge, CONFIG.Version, 12, THEME.Text, Enum.Font.GothamBlack, {
	Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
})

local function topButton(iconKey, xOffset)
	local b = new("TextButton", {
		Parent = topbar,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, xOffset, 0.5, 0),
		Size = UDim2.fromOffset(32, 30),
		BackgroundColor3 = THEME.RedDeep,
		Text = "",
		AutoButtonColor = false,
	}, { corner(8), stroke(THEME.RedDark, 1, 0) })
	local icon = makeIcon(b, iconKey, 16, THEME.Text, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	hover(b, "RedDeep", "Red")
	ripple(b)
	return b, icon
end
local closeBtn = topButton("Fechar", -10)
local minBtn, minIcon = topButton("Minimizar", -48)

local searchBox = new("TextBox", {
	Name = "Search",
	Parent = topbar,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -90, 0.5, 0),
	Size = UDim2.fromOffset(170, 28),
	BackgroundColor3 = THEME.Input,
	Text = "",
	PlaceholderText = "Buscar função...",
	PlaceholderColor3 = THEME.Muted,
	TextColor3 = THEME.Text,
	Font = Enum.Font.GothamMedium,
	TextSize = 13,
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
}, {
	corner(8),
	stroke(THEME.RedDark, 1, 0),
	new("UIPadding", { PaddingLeft = UDim.new(0, 28), PaddingRight = UDim.new(0, 6) }),
})
makeIcon(searchBox, "Pesquisar", 14, THEME.SubText, { Position = UDim2.new(0, -22, 0.5, -7) })

local sidebar = new("Frame", {
	Name = "Sidebar",
	Parent = window,
	Position = UDim2.fromOffset(0, TOP_H),
	Size = UDim2.new(0, 152, 1, -TOP_H),
	BackgroundColor3 = THEME.Sidebar,
	BorderSizePixel = 0,
	ZIndex = 2,
})
new("Frame", {
	Parent = sidebar,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.new(0, 1, 1, 0),
	BackgroundColor3 = THEME.RedDark,
	BorderSizePixel = 0,
})
local tabList = new("Frame", {
	Parent = sidebar,
	Size = UDim2.new(1, 0, 1, -28),
	BackgroundTransparency = 1,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
})
local keyHint = label(sidebar, "Tecla: " .. CONFIG.ToggleKey.Name, 11, THEME.Muted, Enum.Font.GothamBold, {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 14, 1, -6),
	Size = UDim2.new(1, -20, 0, 18),
})

local content = new("Frame", {
	Name = "Content",
	Parent = window,
	Position = UDim2.fromOffset(152, TOP_H),
	Size = UDim2.new(1, -152, 1, -TOP_H),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 2,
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

selectTab = function(name)
	if not tabs[name] then
		return
	end
	if searchBox.Text ~= "" then
		searchBox.Text = ""
	end
	for n, t in pairs(tabs) do
		local active = (n == name)
		tween(t.bg, 0.2, { BackgroundTransparency = active and 0 or 1 })
		if t.icon:IsA("ImageLabel") then
			tween(t.icon, 0.2, { ImageColor3 = active and THEME.Text or THEME.SubText })
		end
		tween(t.name, 0.2, { TextColor3 = active and THEME.Text or THEME.SubText })
		if active then
			if currentTab ~= n then
				t.page.Position = UDim2.fromOffset(0, 16)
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

local function createTab(id, title, order)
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
		BackgroundColor3 = THEME.Base,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, { corner(8), gradient(THEME.TabA, THEME.TabB, 0) })
	local icon = makeIcon(btn, id, 18, THEME.Text, { Position = UDim2.fromOffset(12, 9), ZIndex = 3 })
	local nameLbl = label(btn, title, 14, THEME.SubText, Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(40, 0),
		Size = UDim2.new(1, -44, 1, 0),
		ZIndex = 3,
	})
	ripple(btn)

	local page = new("ScrollingFrame", {
		Name = id,
		Parent = content,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = THEME.Red,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", {
			PaddingTop = UDim.new(0, 14),
			PaddingBottom = UDim.new(0, 14),
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 16),
		}),
	})
	searchables[page] = {}
	tabs[id] = { button = btn, bg = bg, name = nameLbl, icon = icon, page = page }
	btn.MouseButton1Click:Connect(function()
		selectTab(id)
	end)
	return page
end

-- FPS na tela
local fpsOverlay = new("TextLabel", {
	Name = "FPS",
	Parent = gui,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 10),
	Size = UDim2.fromOffset(90, 26),
	BackgroundColor3 = THEME.Black,
	Text = "FPS --",
	TextColor3 = THEME.Text,
	Font = Enum.Font.GothamBlack,
	TextSize = 14,
	Visible = false,
}, { corner(8), stroke(THEME.Red, 1.5, 0.1) })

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
	label(f, string.upper(text), 12, THEME.RedLight, Enum.Font.GothamBlack, { Size = UDim2.new(1, 0, 1, -2) })
	new("Frame", {
		Parent = f,
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = THEME.Base,
		BorderSizePixel = 0,
	}, { gradient(THEME.RedDark, THEME.Black, 0) })
	addSearchable(page, f, text, true)
	return f
end

local function addInfo(page, text)
	local l = label(page, text, 13, THEME.SubText, Enum.Font.GothamMedium, {
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	addSearchable(page, l, "", true)
	return l
end

local function addButton(page, o)
	local row = new("Frame", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = THEME.Row,
	}, { corner(10), stroke(THEME.RedDark, 1, 0.2) })

	label(row, o.Name, 14, THEME.Text, Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(14, 9),
		Size = UDim2.new(1, -150, 0, 18),
	})
	label(row, o.Desc or "", 13, THEME.SubText, Enum.Font.GothamMedium, {
		Position = UDim2.fromOffset(14, 29),
		Size = UDim2.new(1, -150, 0, 16),
	})

	new("Frame", {
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 3),
		Size = UDim2.fromOffset(116, 32),
		BackgroundColor3 = THEME.RedDeep,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, { corner(8) })

	local btn = new("TextButton", {
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(116, 32),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 2,
	})
	new("Frame", {
		Parent = btn,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = THEME.Base,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, {
		corner(8),
		gradient(THEME.BtnA, THEME.BtnB, 90),
	})
	local textX = 0
	if o.Icon then
		makeIcon(btn, o.Icon, 16, THEME.Text, { Position = UDim2.fromOffset(10, 8), ZIndex = 3 })
		textX = 14
	end
	label(btn, o.Button or "Executar", 13, THEME.Text, Enum.Font.GothamBold, {
		Size = UDim2.new(1, textX, 1, 0),
		Position = UDim2.fromOffset(textX, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	})
	ripple(btn)

	local function up()
		tween(btn, 0.12, { Position = UDim2.new(1, -12, 0.5, 0) })
	end
	btn.MouseButton1Down:Connect(function()
		tween(btn, 0.08, { Position = UDim2.new(1, -12, 0.5, 2) })
	end)
	btn.MouseButton1Up:Connect(up)
	btn.MouseLeave:Connect(up)
	btn.MouseButton1Click:Connect(function()
		if o.Callback then
			safe(o.Callback)
		end
	end)
	addSearchable(page, row, o.Name .. " " .. (o.Desc or ""), false)
end

local function addToggle(page, o)
	local row = new("TextButton", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundColor3 = THEME.Row,
		Text = "",
		AutoButtonColor = false,
	}, { corner(10), stroke(THEME.RedDark, 1, 0.2) })
	local rowStroke = row:FindFirstChildOfClass("UIStroke")

	label(row, o.Name, 14, THEME.Text, Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(14, 9),
		Size = UDim2.new(1, -110, 0, 18),
	})
	label(row, o.Desc or "", 13, THEME.SubText, Enum.Font.GothamMedium, {
		Position = UDim2.fromOffset(14, 29),
		Size = UDim2.new(1, -110, 0, 16),
	})
	local stateLbl = label(row, "OFF", 11, THEME.Muted, Enum.Font.GothamBlack, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -66, 0.5, 0),
		Size = UDim2.fromOffset(30, 16),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local switch = new("Frame", {
		Parent = row,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(46, 24),
		BackgroundColor3 = THEME.Off,
	}, { round(), stroke(THEME.RedDark, 1, 0) })
	local knob = new("Frame", {
		Parent = switch,
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = THEME.Muted,
	}, { round() })

	ripple(row)
	hover(row, "Row", "RowHover")

	local state = false
	-- mode: "init" (sem callback) | "load" (callback) | "user"/"reset" (callback + salvar)
	local function set(v, mode)
		state = v and true or false
		values[o.Key] = state
		stateLbl.Text = state and "ON" or "OFF"
		tween(stateLbl, 0.2, { TextColor3 = state and THEME.RedLight or THEME.Muted })
		tween(switch, 0.2, { BackgroundColor3 = state and THEME.Red or THEME.Off })
		tween(knob, 0.2, {
			Position = state and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3),
			BackgroundColor3 = state and THEME.Text or THEME.Muted,
		})
		tween(rowStroke, 0.2, { Color = state and THEME.Red or THEME.RedDark, Transparency = state and 0 or 0.2 })
		if mode ~= "init" and o.Callback then
			safe(o.Callback, state)
		end
		if mode == "user" or mode == "reset" then
			Save.queue()
		end
	end
	row.MouseButton1Click:Connect(function()
		set(not state, "user")
	end)

	registry[o.Key] = { Type = "boolean", Set = set, Default = o.Default or false }
	set(o.Default or false, "init")
	addSearchable(page, row, o.Name .. " " .. (o.Desc or ""), false)
	return set
end

local scrollLocks = setmetatable({}, { __mode = "k" })
local function lockScroll(page, on)
	scrollLocks[page] = math.max(0, (scrollLocks[page] or 0) + (on and 1 or -1))
	page.ScrollingEnabled = scrollLocks[page] == 0
end

local function addSlider(page, o)
	local step = o.Step or 1
	local suffix = o.Suffix or ""

	local row = new("Frame", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, 64),
		BackgroundColor3 = THEME.Row,
	}, { corner(10), stroke(THEME.RedDark, 1, 0.2) })

	label(row, o.Name, 14, THEME.Text, Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -110, 0, 18),
	})
	local valueLbl = label(row, "", 13, THEME.RedLight, Enum.Font.GothamBlack, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 8),
		Size = UDim2.fromOffset(90, 18),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local track = new("Frame", {
		Parent = row,
		Position = UDim2.new(0, 14, 0, 46),
		Size = UDim2.new(1, -28, 0, 6),
		BackgroundColor3 = THEME.Off,
		BorderSizePixel = 0,
	}, { round() })
	local fill = new("Frame", {
		Parent = track,
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = THEME.Base,
		BorderSizePixel = 0,
	}, { round(), gradient(THEME.RedDark, THEME.Red, 0) })
	local knob = new("Frame", {
		Parent = track,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = THEME.Red,
		ZIndex = 3,
	}, { round(), stroke(THEME.Black, 2, 0) })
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
		values[o.Key] = value
		local a = (value - o.Min) / (o.Max - o.Min)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.fromScale(a, 0.5)
		local txt = (step % 1 == 0) and tostring(math.floor(value)) or string.format("%.1f", value)
		valueLbl.Text = txt .. suffix
		if mode ~= "init" and o.Callback then
			safe(o.Callback, value)
		end
		if mode == "user" or mode == "reset" then
			Save.queue()
		end
	end

	local function fromInput(input)
		local a = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		set(o.Min + (o.Max - o.Min) * a, "user")
	end

	-- cada slider acompanha apenas o SEU dedo; dois sliders podem ser usados ao mesmo tempo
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

	registry[o.Key] = { Type = "number", Set = set, Default = o.Default or o.Min }
	set(o.Default or o.Min, "init")
	addSearchable(page, row, o.Name, false)
end

----------------------------------------------------------------------
-- === 8. MÓDULOS, ABAS E FUNÇÕES

----------------------------------------------------------------------
-- === 8a. ARQUITETURA DE MÓDULOS
-- Cada recurso ligável/desligável é um "módulo": nome, descrição, ícone,
-- verificação de compatibilidade (Requires), Enable/Disable e nada mais
-- precisa mudar no layout da GUI para adicionar um novo. A aba "Módulos"
-- (seção 8c) é gerada a partir deste registro.
-- Guia completo com um exemplo pronto para copiar: GUIA_MODULOS.md.
----------------------------------------------------------------------
local ModuleAPI = {}
local ModuleRegistry = {} -- lista, na ordem de registro
local ModuleById = {}

-- def = {
--   Id = "string único", Name = "Nome exibido", Desc = "descrição curta",
--   Icon = "chave em ICONS/FALLBACK_ICONS" (opcional),
--   Tab = { id = "...", title = "...", order = N } (opcional: módulo com aba própria),
--   Default = true/false (estado inicial),
--   Requires = function() return disponivel:boolean, motivo:string? end (opcional),
--   Enable = function() end, Disable = function() end (opcional),
-- }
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

local function checkAvailability(def)
	if def.Requires then
		local okCall, a, b = pcall(def.Requires)
		if okCall then
			def.Available, def.Reason = (a and true or false), (not a) and b or nil
		else
			def.Available, def.Reason = false, "erro ao verificar: " .. tostring(a)
		end
	else
		def.Available, def.Reason = true, nil
	end
	return def.Available
end

local function setModuleState(def, on, mode)
	if on and not checkAvailability(def) then
		notify(def.Name .. " indisponível: " .. (def.Reason or "requisito não atendido"), "Aviso")
		on = false
	end
	if on == def.Enabled then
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
		warn("[HYRA HUB] módulo " .. def.Id .. " erro ao " .. (on and "ativar" or "desativar") .. ": " .. tostring(err))
		notify(def.Name .. ": erro ao " .. (on and "ativar" or "desativar"), "Erro")
	end
	if def.row then
		def.row.setVisualState(on)
	end
	if mode == "user" or mode == "load" then
		values["mod_" .. def.Id] = on
		if mode == "user" then
			Save.queue()
		end
	end
end
ModuleAPI.setState = setModuleState
ModuleAPI.checkAvailability = checkAvailability
ModuleAPI.list = ModuleRegistry
ModuleAPI.byId = ModuleById

----------------------------------------------------------------------
local function getHumanoid()
	local c = player.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

-- valores originais (para restaurar quando o módulo é desligado)
local orig = setmetatable({}, { __mode = "k" })
local origGravity = workspace.Gravity
local origFov = camera.FieldOfView

local function remember(h)
	if not orig[h] then
		orig[h] = { walk = h.WalkSpeed, jump = h.JumpPower, useJump = h.UseJumpPower }
	end
end

local function applyHumanoid()
	local h = getHumanoid()
	if not h or not (ModuleById.player and ModuleById.player.Enabled) then
		return
	end
	if S.walkMod then
		remember(h)
		h.WalkSpeed = S.walk
	end
	if S.jumpMod then
		remember(h)
		h.UseJumpPower = true
		h.JumpPower = S.jump
	end
end

player.CharacterAdded:Connect(function(char)
	char:WaitForChild("Humanoid", 10)
	task.wait(0.1)
	applyHumanoid()
end)

-- Pulo infinito: a conexão só existe enquanto o recurso está LIGADO
local jumpConn
setInfJump = function(on)
	S.infjump = on
	if on and ModuleById.player and ModuleById.player.Enabled then
		if not jumpConn then
			jumpConn = UserInputService.JumpRequest:Connect(function()
				local h = getHumanoid()
				if h then
					h:ChangeState(Enum.HumanoidStateType.Jumping)
				end
			end)
		end
	elseif jumpConn then
		jumpConn:Disconnect()
		jumpConn = nil
	end
end

restorePlayerEffects = function()
	local h = getHumanoid()
	local o = h and orig[h]
	if o then
		h.WalkSpeed = o.walk
		h.UseJumpPower = o.useJump
		h.JumpPower = o.jump
	end
	workspace.Gravity = origGravity
	local cam = workspace.CurrentCamera
	if cam then
		cam.FieldOfView = origFov
	end
	setInfJump(false)
end

reapplyPlayerEffects = function()
	for _, key in ipairs({ "walk", "jump", "gravity", "fov" }) do
		local c = registry[key]
		if c and values[key] ~= c.Default then
			c.Set(values[key], "load")
		end
	end
	setInfJump(values.infjump == true)
end

-- INÍCIO ---------------------------------------------------------------
local pgHome = createTab("Inicio", "Início", 1)

local card = new("Frame", {
	Parent = pgHome,
	LayoutOrder = nextOrder(pgHome),
	Size = UDim2.new(1, 0, 0, 96),
	BackgroundColor3 = THEME.Base,
}, { corner(10), stroke(THEME.Red, 1, 0.3), gradient(THEME.CardA, THEME.CardB, 0) })
createLogo(card, 72, UDim.new(0, 12), { Position = UDim2.fromOffset(12, 12) })
label(card, "Bem-vindo, " .. player.DisplayName, 18, THEME.Text, Enum.Font.GothamBlack, {
	Position = UDim2.fromOffset(96, 18),
	Size = UDim2.new(1, -106, 0, 24),
})
label(card, CONFIG.Name .. " " .. CONFIG.Version, 13, THEME.RedLight, Enum.Font.GothamBold, {
	Position = UDim2.fromOffset(96, 44),
	Size = UDim2.new(1, -106, 0, 18),
})
label(card, "Use as abas para ajustar o jogo.", 12, THEME.SubText, Enum.Font.GothamMedium, {
	Position = UDim2.fromOffset(96, 64),
	Size = UDim2.new(1, -106, 0, 16),
})
addSearchable(pgHome, card, "", true)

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
		BackgroundColor3 = THEME.Row,
	}, { corner(10), stroke(THEME.RedDark, 1, 0.2) })
	label(c, title, 11, THEME.SubText, Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 14),
	})
	return label(c, "--", 22, THEME.RedLight, Enum.Font.GothamBlack, {
		Position = UDim2.fromOffset(12, 26),
		Size = UDim2.new(1, -24, 0, 28),
	})
end
local fpsStat = statCard("FPS")
local pingStat = statCard("PING (ms)")
local playersStat = statCard("JOGADORES")

addSection(pgHome, "Dicas")
addInfo(
	pgHome,
	"• Toque/clique no botão com o logo para abrir o menu.\n"
		.. "• Arraste o cabeçalho para mover a janela (ela não sai da tela).\n"
		.. "• \"-\" minimiza e \"X\" fecha. No PC: tecla " .. CONFIG.ToggleKey.Name .. ".\n"
		.. "• A busca no cabeçalho filtra as funções da aba atual."
)

-- JOGADORES (cartões, perfil, avatar e teleporte) ------------------------
local pgPlayers = createTab("Jogadores", "Jogadores", 2)

local avatarCache = {}
local function loadAvatar(img, userId, tType, tSize)
	local ck = userId .. tType.Name .. tSize.Name
	if avatarCache[ck] then
		img.Image = avatarCache[ck]
		return
	end
	task.spawn(function()
		local ok, url = pcall(function()
			return Players:GetUserThumbnailAsync(userId, tType, tSize)
		end)
		if ok and url then
			avatarCache[ck] = url
			if img.Parent then
				img.Image = url
			end
		end
	end)
end

-- TELEPORTE: quem decide é o SERVIDOR (permissão + validação + espera entre usos).
-- O cliente só pergunta "posso?" e pede "levar". Sem o Script de servidor, não há teleporte.
local Teleport = { remote = nil, allowed = false, reason = "verificando...", lastTry = 0 }

function Teleport.init()
	if not Save.folder then
		Teleport.reason = (CONFIG.SaveMode ~= "server") and "modo SA: sem servidor, teleporte indisponível"
			or "Script do servidor não encontrado"
		return
	end
	Teleport.remote = Save.folder:FindFirstChild("Teleport")
	if not Teleport.remote then
		Teleport.reason = "o Script do servidor não tem o remote 'Teleport' (precisa do Script de servidor da 5.0, com TELEPORT_CONFIG)"
		return
	end
	local ok, allowed, reason = pcall(function()
		return Teleport.remote:InvokeServer("can")
	end)
	if ok then
		Teleport.allowed = (allowed == true)
		Teleport.reason = Teleport.allowed and "permitido" or tostring(reason or "sem permissão")
	else
		Teleport.reason = "erro ao consultar o servidor: " .. tostring(allowed)
	end
end

function Teleport.go(target)
	if not (Teleport.allowed and Teleport.remote) then
		notify("Teleporte indisponível: " .. Teleport.reason, "Aviso")
		return
	end
	if os.clock() - Teleport.lastTry < 1 then
		return
	end
	Teleport.lastTry = os.clock()
	task.spawn(function()
		local ok, success, msg = pcall(function()
			return Teleport.remote:InvokeServer("go", target.UserId)
		end)
		if ok and success == true then
			notify("Teleportado até " .. target.DisplayName, "Sucesso")
		else
			notify("Teleporte negado: " .. tostring(ok and msg or success), "Erro")
		end
	end)
end

-- Perfil do jogador selecionado (avatar + nome + botão de teleporte ao lado)
local selectedPlayer
local profile = new("Frame", {
	Parent = pgPlayers,
	LayoutOrder = nextOrder(pgPlayers),
	Size = UDim2.new(1, 0, 0, 140),
	BackgroundColor3 = THEME.Base,
}, { corner(10), stroke(THEME.Red, 1, 0.3), gradient(THEME.CardA, THEME.CardB, 0) })
addSearchable(pgPlayers, profile, "", true)

local avatarImg = new("ImageLabel", {
	Parent = profile,
	Position = UDim2.fromOffset(12, 20),
	Size = UDim2.fromOffset(100, 100),
	BackgroundColor3 = THEME.Input,
	BorderSizePixel = 0,
	Image = "",
}, { corner(10), stroke(THEME.RedDark, 1, 0) })
local pName = label(profile, "Nenhum jogador selecionado", 16, THEME.Text, Enum.Font.GothamBlack, {
	Position = UDim2.fromOffset(124, 14),
	Size = UDim2.new(1, -134, 0, 22),
})
local pUser = label(profile, "Toque em um cartão da lista", 13, THEME.RedLight, Enum.Font.GothamBold, {
	Position = UDim2.fromOffset(124, 37),
	Size = UDim2.new(1, -134, 0, 18),
})
local pInfo = label(profile, "", 13, THEME.SubText, Enum.Font.GothamMedium, {
	Position = UDim2.fromOffset(124, 58),
	Size = UDim2.new(1, -134, 0, 36),
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
})

-- Botão de teleporte: OCULTO enquanto não houver jogador selecionado (e permissão)
local tpBtn = new("TextButton", {
	Name = "TeleportButton",
	Parent = profile,
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -12, 1, -12),
	Size = UDim2.fromOffset(132, 34),
	BackgroundTransparency = 1,
	Text = "",
	AutoButtonColor = false,
	Visible = false,
	ZIndex = 2,
})
new("Frame", {
	Parent = tpBtn,
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = THEME.Base,
	BorderSizePixel = 0,
	ZIndex = 1,
}, { corner(8), gradient(THEME.BtnA, THEME.BtnB, 90) })
makeIcon(tpBtn, "Teleporte", 16, THEME.Text, { Position = UDim2.fromOffset(10, 9), ZIndex = 3 })
label(tpBtn, "Teleportar", 13, THEME.Text, Enum.Font.GothamBold, {
	Position = UDim2.fromOffset(14, 0),
	Size = UDim2.new(1, -14, 1, 0),
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 3,
})
ripple(tpBtn)
tpBtn.Activated:Connect(function()
	local t = selectedPlayer
	if t and t ~= player and t.Parent then
		Teleport.go(t)
	else
		notify("Selecione outro jogador", "Aviso")
	end
end)

local function updateProfileActions()
	local p = selectedPlayer
	local canShow = p ~= nil and p ~= player and p.Parent ~= nil and Teleport.allowed
	tpBtn.Visible = canShow
	if not p then
		pName.Text = "Nenhum jogador selecionado"
		pUser.Text = "Toque em um cartão da lista"
		pInfo.Text = ""
		avatarImg.Image = ""
		return
	end
	pName.Text = p.DisplayName
	pUser.Text = "@" .. p.Name
	local info = "ID: " .. p.UserId .. "\nConta: " .. p.AccountAge .. " dias" .. (p == player and "  (você)" or "")
	if p ~= player and not Teleport.allowed then
		info = info .. "\nTeleporte: " .. Teleport.reason
	end
	pInfo.Text = info
end

local listHeader = addSection(pgPlayers, "Jogadores no servidor")
local playerRows = {}
local rowStyle = {} -- jogador -> { row, stroke }
local playersDirty = true

-- Atualiza SÓ o visual da seleção (sem recriar os cartões)
local function styleRows()
	for p, r in pairs(rowStyle) do
		local sel = (p == selectedPlayer)
		tween(r.row, 0.15, { BackgroundColor3 = sel and THEME.RowHover or THEME.Row })
		tween(r.stroke, 0.15, { Color = sel and THEME.Red or THEME.RedDark, Transparency = sel and 0 or 0.2 })
	end
end

local function selectPlayer(p)
	selectedPlayer = p
	updateProfileActions()
	if p then
		avatarImg.Image = ""
		loadAvatar(avatarImg, p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
	end
	styleRows()
end

local function refreshPlayers()
	playersDirty = false
	for _, r in ipairs(playerRows) do
		r:Destroy()
	end
	table.clear(playerRows)
	table.clear(rowStyle)
	local list = searchables[pgPlayers]
	for i = #list, 1, -1 do
		if list[i].dyn then
			table.remove(list, i)
		end
	end

	local all = Players:GetPlayers()
	table.sort(all, function(a, b)
		return string.lower(a.DisplayName) < string.lower(b.DisplayName)
	end)
	listHeader:FindFirstChildOfClass("TextLabel").Text = "JOGADORES NO SERVIDOR (" .. #all .. ")"

	local stillThere = false
	for _, p in ipairs(all) do
		if p == selectedPlayer then
			stillThere = true
		end
		-- cartão do jogador: avatar + nome
		local row = new("TextButton", {
			Parent = pgPlayers,
			LayoutOrder = nextOrder(pgPlayers),
			Size = UDim2.new(1, 0, 0, 56),
			BackgroundColor3 = THEME.Row,
			Text = "",
			AutoButtonColor = false,
		}, { corner(10) })
		local st = stroke(THEME.RedDark, 1, 0.2)
		st.Parent = row
		local av = new("ImageLabel", {
			Parent = row,
			Position = UDim2.fromOffset(10, 8),
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = THEME.Input,
			BorderSizePixel = 0,
		}, { round() })
		loadAvatar(av, p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		label(row, p.DisplayName .. (p == player and " (você)" or ""), 14, THEME.Text, Enum.Font.GothamBold, {
			Position = UDim2.fromOffset(60, 9),
			Size = UDim2.new(1, -70, 0, 18),
		})
		label(row, "@" .. p.Name, 13, THEME.SubText, Enum.Font.GothamMedium, {
			Position = UDim2.fromOffset(60, 29),
			Size = UDim2.new(1, -70, 0, 17),
		})
		ripple(row)
		rowStyle[p] = { row = row, stroke = st }
		row.MouseEnter:Connect(function()
			tween(row, 0.12, { BackgroundColor3 = THEME.RowHover })
		end)
		row.MouseLeave:Connect(function()
			tween(row, 0.12, { BackgroundColor3 = (p == selectedPlayer) and THEME.RowHover or THEME.Row })
		end)
		-- Activated = toque/clique "de verdade" (não dispara se o dedo arrastou para rolar a lista)
		row.Activated:Connect(function()
			selectPlayer(selectedPlayer == p and nil or p)
		end)
		table.insert(playerRows, row)
		addSearchable(pgPlayers, row, p.DisplayName .. " " .. p.Name, false, true)
	end
	if selectedPlayer and not stillThere then
		selectPlayer(nil)
	end
	styleRows()
	applySearch()
end

-- conexões da lista: só existem enquanto o módulo Jogadores está ligado
local playerConns = {}
local function connectPlayerList()
	if #playerConns > 0 then
		return
	end
	local function onChange()
		if currentTab == "Jogadores" and opened then
			refreshPlayers()
		else
			playersDirty = true
		end
	end
	table.insert(playerConns, Players.PlayerAdded:Connect(onChange))
	table.insert(playerConns, Players.PlayerRemoving:Connect(function()
		task.defer(onChange)
	end))
end
local function disconnectPlayerList()
	for _, c in ipairs(playerConns) do
		c:Disconnect()
	end
	table.clear(playerConns)
end
ModuleAPI.register({
	Id = "players",
	Name = "Módulo Jogadores",
	Desc = "Aba com lista, perfil, avatar e teleporte.",
	Icon = "Jogadores",
	Tab = { id = "Jogadores" },
	Default = true,
	Enable = function()
		connectPlayerList()
		playersDirty = true
	end,
	Disable = function()
		disconnectPlayerList()
	end,
})
tabs.Jogadores.onShow = function()
	if playersDirty then
		refreshPlayers()
	end
end

-- JOGADOR (movimento, câmera, personagem) -------------------------------
local pgPlayer = createTab("Jogador", "Jogador", 3)
addSection(pgPlayer, "Movimento")
addSlider(pgPlayer, {
	Key = "walk", Name = "Velocidade de corrida", Min = 8, Max = 100, Default = 16, Step = 1,
	Callback = function(v)
		S.walk = v
		S.walkMod = true
		applyHumanoid()
	end,
})
addSlider(pgPlayer, {
	Key = "jump", Name = "Força do pulo", Min = 25, Max = 200, Default = 50, Step = 1,
	Callback = function(v)
		S.jump = v
		S.jumpMod = true
		applyHumanoid()
	end,
})
addToggle(pgPlayer, {
	Key = "infjump", Name = "Pulo infinito", Desc = "Pule quantas vezes quiser no ar.", Default = false,
	Callback = function(v)
		setInfJump(v)
	end,
})
addSection(pgPlayer, "Física e câmera")
addSlider(pgPlayer, {
	Key = "gravity", Name = "Gravidade", Min = 50, Max = 300, Default = 196, Step = 1,
	Callback = function(v)
		if ModuleById.player and ModuleById.player.Enabled then
			workspace.Gravity = v
		end
	end,
})
addSlider(pgPlayer, {
	Key = "fov", Name = "Campo de visão (FOV)", Min = 40, Max = 120, Default = 70, Step = 1,
	Callback = function(v)
		local cam = workspace.CurrentCamera
		if cam and ModuleById.player and ModuleById.player.Enabled then
			cam.FieldOfView = v
		end
	end,
})
addSection(pgPlayer, "Personagem")
addButton(pgPlayer, {
	Name = "Reiniciar personagem", Desc = "Volta ao ponto de nascimento.", Button = "Reiniciar",
	Callback = function()
		local h = getHumanoid()
		if h then
			h.Health = 0
		end
	end,
})

ModuleAPI.register({
	Id = "player",
	Name = "Módulo Jogador",
	Desc = "Velocidade, pulo, gravidade e FOV. Desligar restaura os valores originais.",
	Icon = "Jogador",
	Tab = { id = "Jogador" },
	Default = true,
	Enable = reapplyPlayerEffects,
	Disable = restorePlayerEffects,
})

local clockLabel, clockConn
ModuleAPI.register({
	Id = "clock",
	Name = "Relógio flutuante",
	Desc = "Mostra a hora do seu dispositivo no canto da tela.",
	Default = false,
	Enable = function()
		-- Posição calculada no momento de ligar: soma o recuo da barra do Roblox
		-- (GuiService:GetGuiInset().Y) para não ficar atrás dela, como já faz
		-- defaultPosition() e updateScale() em outros pontos deste arquivo.
		local topInset = GuiService:GetGuiInset().Y
		clockLabel = new("TextLabel", {
			Name = "HyraClock",
			Parent = gui,
			AnchorPoint = Vector2.new(0, 0),
			Position = UDim2.new(0, 12, 0, topInset + 10),
			Size = UDim2.fromOffset(74, 26),
			BackgroundColor3 = THEME.Black,
			Text = os.date("%H:%M"),
			TextColor3 = THEME.Text,
			Font = Enum.Font.GothamBlack,
			TextSize = 14,
		}, { corner(8), stroke(THEME.Red, 1.5, 0.1) })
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

-- MÓDULOS (gerada a partir do registro; adicionar um módulo novo não mexe aqui) ----
local pgModules = createTab("Modulos", "Módulos", 4)
addSection(pgModules, "Recursos instalados")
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
		Callback = function(v)
			ModuleAPI.setState(def, v, "user")
		end,
	})
	def.row = { setVisualState = function(v)
		setVisual(v, "init")
	end }
end
for _, def in ipairs(ModuleRegistry) do
	ModuleAPI.setState(def, def.Default, "load") -- aciona Enable/Disable sem contar como salvamento
end
addSection(pgModules, "Extras")

addSection(pgModules, "Adicionar módulos")
addInfo(
	pgModules,
	"Novos recursos administrativos para o seu próprio jogo entram aqui sem precisar mexer no"
		.. " layout da GUI. Veja o guia \"Como criar um módulo\" em GUIA_MODULOS.md."
)

-- FERRAMENTAS (utilitários e módulos) -----------------------------------
local pgTools = createTab("Ferramentas", "Ferramentas", 5)
addSection(pgTools, "Utilitários")
addToggle(pgTools, {
	Key = "showfps", Name = "Mostrar FPS na tela", Desc = "Contador no canto superior direito.", Default = false,
	Callback = function(v)
		fpsOverlay.Visible = v
		refreshHeartbeat()
	end,
})
addButton(pgTools, {
	Name = "Centralizar menu", Desc = "Volta a janela para o centro da tela.", Button = "Centralizar",
	Callback = function()
		tween(scaler, 0.4, { Position = defaultPosition() })
	end,
})
-- APARÊNCIA (cores e tamanho) -------------------------------------------
local pgLook = createTab("Aparencia", "Aparência", 6)
addSection(pgLook, "Cor do menu")

local swatchRow = new("Frame", {
	Parent = pgLook,
	LayoutOrder = nextOrder(pgLook),
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = THEME.Row,
}, {
	corner(10),
	stroke(THEME.RedDark, 1, 0.2),
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
	}),
	new("UIPadding", { PaddingLeft = UDim.new(0, 12) }),
})
addSearchable(pgLook, swatchRow, "cor tema presets", false)
local PRESETS = { { "Hyra", 354 }, { "Laranja", 22 }, { "Verde", 135 }, { "Azul", 215 }, { "Roxo", 275 }, { "Rosa", 325 } }
for _, p in ipairs(PRESETS) do
	-- as bolinhas usam cores fixas (não entram no recolorir do tema)
	local sw = new("TextButton", {
		Parent = swatchRow,
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = Color3.fromHSV(p[2] / 360, 0.86, 0.95),
		Text = "",
		AutoButtonColor = false,
	}, { round(), stroke(Color3.fromRGB(200, 200, 205), 1, 0.6) })
	sw.MouseButton1Click:Connect(function()
		registry.hue.Set(p[2], "user")
	end)
end
addSlider(pgLook, {
	Key = "hue", Name = "Matiz personalizado", Min = 0, Max = 359, Default = CONFIG.DefaultHue, Step = 1, Suffix = "°",
	Callback = function(v)
		scheduleTheme(v)
	end,
})
addButton(pgLook, {
	Name = "Voltar ao vermelho Hyra", Desc = "Restaura a cor original.", Button = "Restaurar",
	Callback = function()
		registry.hue.Set(CONFIG.DefaultHue, "user")
	end,
})
addSection(pgLook, "Janela")
addSlider(pgLook, {
	Key = "uiscale", Name = "Tamanho do menu", Min = 70, Max = 130, Default = 100, Step = 5, Suffix = "%",
	Callback = function(v)
		userScale = v / 100
		updateScale()
	end,
})
addSlider(pgLook, {
	Key = "uiopacity", Name = "Opacidade do fundo", Min = 70, Max = 100, Default = 100, Step = 5, Suffix = "%",
	Callback = function(v)
		windowBg.BackgroundTransparency = 1 - (v / 100)
	end,
})

-- INFO ---------------------------------------------------------------------
local pgInfo = createTab("Informacoes", "Info", 7)
addSection(pgInfo, "Sobre")
addInfo(pgInfo, CONFIG.Name .. " " .. CONFIG.Version .. "\nMenu para uso no seu próprio jogo ou ambiente autorizado.")
addSection(pgInfo, "Diagnóstico de salvamento")
table.insert(Save.labels, addInfo(pgInfo, ""))
addSection(pgInfo, "Teleporte")
local infoTeleportLbl = addInfo(pgInfo, "Verificando...")

-- CONFIG (salvar, carregar, código, padrões) --------------------------------
local pgConfig = createTab("Config", "Config.", 8)
addSection(pgConfig, "Salvamento no servidor")
addButton(pgConfig, {
	Name = "Salvar agora", Desc = "Envia as configurações ao servidor.", Button = "Salvar", Icon = "Salvar",
	Callback = function()
		Save.send(false)
	end,
})
addButton(pgConfig, {
	Name = "Carregar salvas", Desc = "Aplica o que está salvo no servidor.", Button = "Carregar", Icon = "Carregar",
	Callback = function()
		if not Save.permanent then
			notify("Somente nesta sessão: nada a carregar", "Aviso")
		elseif Save.load() then
			notify("Configurações carregadas", "Sucesso")
		else
			notify("Falha ao carregar (veja Info)", "Erro")
		end
	end,
})

addSection(pgConfig, "Código de configuração (sem servidor)")
addInfo(pgConfig, "Gere o código, copie o texto e guarde onde quiser. Para restaurar, cole e toque em Aplicar.")
local codeRow = new("Frame", {
	Parent = pgConfig,
	LayoutOrder = nextOrder(pgConfig),
	Size = UDim2.new(1, 0, 0, 76),
	BackgroundColor3 = THEME.Row,
}, { corner(10), stroke(THEME.RedDark, 1, 0.2) })
local codeBox = new("TextBox", {
	Parent = codeRow,
	Position = UDim2.fromOffset(8, 8),
	Size = UDim2.new(1, -16, 1, -16),
	BackgroundColor3 = THEME.Input,
	Text = "",
	PlaceholderText = "{ ... }",
	PlaceholderColor3 = THEME.Muted,
	TextColor3 = THEME.Text,
	Font = Enum.Font.Code,
	TextSize = 12,
	ClearTextOnFocus = false,
	MultiLine = true,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
}, { corner(6), new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 6) }) })
addSearchable(pgConfig, codeRow, "codigo configuracao exportar importar", false)
addButton(pgConfig, {
	Name = "Gerar código", Desc = "Cria o texto com as configurações atuais.", Button = "Gerar", Icon = "Salvar",
	Callback = function()
		codeBox.Text = HttpService:JSONEncode(values)
		notify("Código gerado: copie o texto", "Sucesso")
	end,
})
addButton(pgConfig, {
	Name = "Aplicar código", Desc = "Lê o texto da caixa e aplica.", Button = "Aplicar", Icon = "Carregar",
	Callback = function()
		local ok, data = pcall(function()
			return HttpService:JSONDecode(codeBox.Text)
		end)
		if not (ok and typeof(data) == "table") then
			notify("Código inválido", "Erro")
			return
		end
		local n = 0
		for key, v in pairs(data) do
			local c = registry[key]
			if c and typeof(v) == c.Type then
				c.Set(v, "user")
				n += 1
			end
		end
		notify(n .. " valores aplicados", n > 0 and "Sucesso" or "Aviso")
	end,
})

addSection(pgConfig, "Padrões")
addButton(pgConfig, {
	Name = "Restaurar padrões", Desc = "Volta todas as opções ao valor inicial.", Button = "Restaurar",
	Callback = function()
		for _, c in pairs(registry) do
			c.Set(c.Default, "reset")
		end
		notify("Padrões restaurados", "Sucesso")
	end,
})

----------------------------------------------------------------------
-- === 9. LAYOUT, TEMA, ABRIR/FECHAR
----------------------------------------------------------------------
local function applyLayout(compact)
	compactLayout = compact
	local w = compact and CONFIG.CompactWidth or CONFIG.WideWidth
	local sideW = compact and 56 or 152
	scaler.Size = UDim2.fromOffset(w, CONFIG.WindowHeight)
	sidebar.Size = UDim2.new(0, sideW, 1, -TOP_H)
	content.Position = UDim2.fromOffset(sideW, TOP_H)
	content.Size = UDim2.new(1, -sideW, 1, -TOP_H)
	for _, t in pairs(tabs) do
		t.name.Visible = not compact
		t.icon.Position = compact and UDim2.fromOffset(11, 9) or UDim2.fromOffset(12, 9)
	end
	versionBadge.Visible = not compact
	keyHint.Visible = not compact
	searchBox.Size = UDim2.fromOffset(compact and 112 or 170, 28)
end

updateScale = function()
	local vp = camera.ViewportSize
	local insetY = GuiService:GetGuiInset().Y
	local wantCompact = (vp.X * 0.94 / CONFIG.WideWidth) < 0.72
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

-- Troca de cor: recolore tudo que usa cores da paleta
local function colorKey(c)
	return math.floor(c.R * 255 + 0.5) * 65536 + math.floor(c.G * 255 + 0.5) * 256 + math.floor(c.B * 255 + 0.5)
end

local function applyTheme(hue)
	local newPal = buildPalette(hue)
	local map = {}
	for k, old in pairs(currentPalette) do
		map[colorKey(old)] = newPal[k]
	end
	local function m(c)
		return map[colorKey(c)]
	end
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("GuiObject") then
			local n = m(d.BackgroundColor3)
			if n then
				d.BackgroundColor3 = n
			end
			if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
				n = m(d.TextColor3)
				if n then
					d.TextColor3 = n
				end
			end
			if d:IsA("ScrollingFrame") then
				n = m(d.ScrollBarImageColor3)
				if n then
					d.ScrollBarImageColor3 = n
				end
			end
		elseif d:IsA("UIStroke") then
			local n = m(d.Color)
			if n then
				d.Color = n
			end
		elseif d:IsA("UIGradient") then
			local changed, kps = false, {}
			for _, kp in ipairs(d.Color.Keypoints) do
				local n = m(kp.Value)
				if n then
					changed = true
				end
				table.insert(kps, ColorSequenceKeypoint.new(kp.Time, n or kp.Value))
			end
			if changed then
				d.Color = ColorSequence.new(kps)
			end
		end
	end
	currentPalette = newPal
	for k, v in pairs(newPal) do
		THEME[k] = v
	end
end

local themeHue, themePending = CONFIG.DefaultHue, false
scheduleTheme = function(h)
	themeHue = h
	if themePending then
		return
	end
	themePending = true
	task.delay(0.06, function()
		themePending = false
		applyTheme(themeHue)
	end)
end

makeDraggable(topbar, scaler)

local function setMinimized(v)
	minimized = v
	if minIcon:IsA("TextLabel") then
		minIcon.Text = v and FALLBACK_ICONS.Expandir or FALLBACK_ICONS.Minimizar
	end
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
	BackgroundColor3 = THEME.Black,
	Text = "",
	AutoButtonColor = false,
	Visible = false,
	ZIndex = 20,
}, { round(), stroke(THEME.Red, 2.5, 0) })
local fabScale = new("UIScale", { Parent = fab, Scale = 0.001 })
createLogo(fab, 46, UDim.new(1, 0), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
local fabGlow = new("Frame", {
	Parent = fab,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, 10, 1, 10),
	BackgroundTransparency = 1,
}, { round() })
local fabGlowStroke = stroke(THEME.Red, 5, 0.6)
fabGlowStroke.Parent = fabGlow
local fabPulse = TweenService:Create(
	fabGlowStroke,
	TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Transparency = 0.9 }
)
local fabDrag = makeDraggable(fab, fab)

-- Loop de FPS/Ping: só roda quando o menu está aberto OU o FPS na tela está ligado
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
		if opened and currentTab == "Inicio" then
			fpsStat.Text = tostring(fps)
			pingStat.Text = tostring(getPing())
			playersStat.Text = tostring(#Players:GetPlayers())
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
	cancelAllGestures() -- encerra qualquer arrasto em andamento
	refreshHeartbeat()
	if v then
		scaler.Visible = true
		animScale.Scale = 0.92
		window.GroupTransparency = 1
		glowStrokeInner.Transparency = 1
		glowStrokeOuter.Transparency = 1
		tween(animScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(window, 0.25, { GroupTransparency = 0 })
		tween(glowStrokeInner, 0.3, { Transparency = 0.1 })
		tween(glowStrokeOuter, 0.3, { Transparency = 0.86 })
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
		if currentTab == "Jogadores" and playersDirty then
			refreshPlayers()
		end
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
-- === 10. ABERTURA E INÍCIO
----------------------------------------------------------------------
local splash = new("CanvasGroup", {
	Name = "Splash",
	Parent = gui,
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = THEME.Black,
	BorderSizePixel = 0,
	ZIndex = 100,
	Active = true,
})
new("Frame", {
	Parent = splash,
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = THEME.Base,
	BorderSizePixel = 0,
	ZIndex = 1,
}, { gradient(THEME.Black, THEME.SplashEnd, 90) })

-- Logo "DVD": quica nas bordas da tela, por trás do texto e da barra.
-- Posição em pixels da tela; só existe durante a abertura (a conexão é desligada ao terminar).
local dvdLayer = new("Frame", {
	Name = "DvdLayer",
	Parent = splash,
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 2,
})
local vp0 = camera.ViewportSize
local dvdSize = math.clamp(math.floor(math.min(vp0.X, vp0.Y) * 0.24), 64, 130)
local splashLogo = createLogo(dvdLayer, dvdSize, UDim.new(0, math.floor(dvdSize * 0.18)), {})
local logoScale = new("UIScale", { Parent = splashLogo, Scale = 0.5 })
local dvd = {
	x = math.random() * math.max(vp0.X - dvdSize, 1),
	y = math.random() * math.max(vp0.Y - dvdSize, 1),
	vx = ((math.random(2) == 1) and 1 or -1) * math.min(vp0.X, vp0.Y) * 0.42,
	vy = ((math.random(2) == 1) and 1 or -1) * math.min(vp0.X, vp0.Y) * 0.33,
}
splashLogo.Position = UDim2.fromOffset(dvd.x, dvd.y)

local dvdConn
local function stopDvd()
	if dvdConn then
		dvdConn:Disconnect()
		dvdConn = nil
	end
end
dvdConn = RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.05) -- evita saltos se o jogo travar por um instante
	local vp = camera.ViewportSize
	local maxX = math.max(vp.X - dvdSize, 0)
	local maxY = math.max(vp.Y - dvdSize, 0)
	dvd.x += dvd.vx * dt
	dvd.y += dvd.vy * dt
	if dvd.x <= 0 then
		dvd.x, dvd.vx = 0, math.abs(dvd.vx)
	elseif dvd.x >= maxX then
		dvd.x, dvd.vx = maxX, -math.abs(dvd.vx)
	end
	if dvd.y <= 0 then
		dvd.y, dvd.vy = 0, math.abs(dvd.vy)
	elseif dvd.y >= maxY then
		dvd.y, dvd.vy = maxY, -math.abs(dvd.vy)
	end
	splashLogo.Position = UDim2.fromOffset(dvd.x, dvd.y)
end)
splash.Destroying:Connect(stopDvd)

-- Texto e barra de progresso (centro da tela, acima da logo)
local splashInner = new("Frame", {
	Parent = splash,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ZIndex = 3,
})
local splashScale = new("UIScale", { Parent = splashInner })
splashScale.Scale = math.clamp(math.min(vp0.X / 520, vp0.Y / 330), 0.5, 1.2)

local splashTitle = label(splashInner, CONFIG.Name .. " " .. CONFIG.Version, 42, THEME.Base, Enum.Font.GothamBlack, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, -14),
	Size = UDim2.fromOffset(520, 56),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextTransparency = 1,
})
gradient(THEME.TitleA, THEME.Red, 90).Parent = splashTitle

local status = label(splashInner, "Carregando interface...", 14, THEME.SubText, Enum.Font.GothamBold, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 30),
	Size = UDim2.fromOffset(320, 20),
	TextXAlignment = Enum.TextXAlignment.Center,
})
local barBg = new("Frame", {
	Parent = splashInner,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 58),
	Size = UDim2.fromOffset(260, 6),
	BackgroundColor3 = THEME.RedDeep,
	BorderSizePixel = 0,
}, { round(), stroke(THEME.RedDark, 1, 0.2) })
local barFill = new("Frame", {
	Parent = barBg,
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = THEME.Base,
	BorderSizePixel = 0,
}, { round(), gradient(THEME.RedDark, THEME.Red, 0) })

-- Rede de segurança: a abertura nunca fica presa na tela
task.delay(CONFIG.SplashTime + 14, function()
	stopDvd()
	if splash.Parent then
		splash:Destroy()
	end
	if busy then
		busy = false
		setOpen(true)
	end
end)

Save.init()
Teleport.init()
infoTeleportLbl.Text = "Teleporte: " .. (Teleport.allowed and "permitido pelo servidor" or ("bloqueado (" .. Teleport.reason .. ")"))
updateProfileActions()
Save.refreshLabels()
updateScale()
selectTab("Inicio")

tween(logoScale, 0.9, { Scale = 1 }, Enum.EasingStyle.Back)
task.delay(0.35, function()
	tween(splashTitle, 0.7, { TextTransparency = 0 })
end)
tween(barFill, CONFIG.SplashTime, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local t0 = os.clock()
status.Text = "Carregando configurações..."
local loaded = false
if Save.permanent then
	local done = false
	task.spawn(function()
		loaded = Save.load()
		done = true
	end)
	while not done and os.clock() - t0 < 8 do
		task.wait(0.1)
	end
end
local remaining = CONFIG.SplashTime - (os.clock() - t0)
if remaining > 0 then
	task.wait(remaining)
end

status.Text = "Pronto!"
task.wait(0.3)
tween(splash, 0.45, { GroupTransparency = 1 })
task.wait(0.5)
stopDvd()
if splash.Parent then
	splash:Destroy()
end

busy = false
setOpen(true)
refreshHeartbeat()
Save.refreshLabels()
if Save.permanent and not loaded then
	notify("Não foi possível carregar as configurações", "Erro")
end

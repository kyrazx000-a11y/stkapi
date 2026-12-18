--[[
	HYRA HUB 1.0
	Tipo: LocalScript
	Local: StarterPlayer > StarterPlayerScripts

	Seções (Ctrl+F no "=== N."):
	  === 1. SERVIÇOS
	  === 2. CONFIGURAÇÃO E THEMEMANAGER (paletas, cores, ajustes)
	  === 3. UTILIDADES (componentes de base, rastreador de ponteiro)
	  === 4. ESTADO
	  === 5. SALVAMENTO (cliente + diagnóstico)
	  === 6. JANELA BASE (GUI raiz, topo, barra lateral, conteúdo)
	  === 7. COMPONENTES (seção, texto, botão, alternar, controle deslizante, campo de texto)
	  === 8. MÓDULOS (recursos ligáveis e desligáveis)
	  === 9. ABAS (Início, Progressão, Ferramentas, Módulos, Aparência, Config, Info)
	  === 10. LAYOUT, APLICAÇÃO DO TEMA, ABRIR/FECHAR
	  === 11. ABERTURA E INÍCIO

	Tema: um único hub. Escolher uma paleta (RED, WHITE/GREEN, Crimson, Ruby, Scarlet,
	Obsidian, Emerald) ou personalizar cores atualiza o menu inteiro na hora. Todos os
	componentes pegam as cores de THEME pelo nome do papel (R("Accent"), R("Bg"), ...), e
	ThemeManager.apply() recolore tudo o que foi registrado, sem comparar cores antigas.

	SALVAMENTO: o DataStore existe só no servidor. Este arquivo envia e recebe valores pelos
	RemoteFunctions "Load" e "Save" em ReplicatedStorage/HyraHubRemotes. Sem o Script de
	servidor, as preferências valem só nesta sessão.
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
-- === 2. CONFIGURAÇÃO E THEMEMANAGER
----------------------------------------------------------------------
local CONFIG = {
	Name = "HYRA HUB",
	Version = "1.0",
	Edition = "KING LEGACY",
	ToggleKey = Enum.KeyCode.RightShift,
	SplashTime = 2.2,
	WindowHeight = 380,
	WideWidth = 620, -- layout normal (barra lateral com nomes)
	CompactWidth = 440, -- layout compacto (barra lateral só com ícones)
	SaveMode = "server", -- "server" (permanente, precisa do Script de servidor) | "session"
}

-- >>> IDs DOS ÍCONES: "rbxassetid://NUMERO". Vazio = símbolo de texto. <<<
-- Se usar ID para Minimizar, também use ID para Expandir (o botão troca os dois).
local ICONS = {
	Logo = "",
	Inicio = "",
	Progressao = "",
	Ferramentas = "",
	Modulos = "",
	Aparencia = "",
	Config = "",
	Info = "",
	Fechar = "",
	Minimizar = "",
	Expandir = "",
	Aviso = "",
	Erro = "",
	Sucesso = "",
}

-- Símbolos de texto usados quando não há ID (ASCII, sem risco de quadrado).
local FALLBACK_ICONS = {
	Inicio = "I",
	Progressao = "P",
	Ferramentas = "F",
	Modulos = "M",
	Aparencia = "A",
	Config = "C",
	Info = "i",
	Fechar = "X",
	Minimizar = "-",
	Expandir = "+",
	Aviso = "!",
	Erro = "X",
	Sucesso = "+",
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
}

-- Chaves que recebem o ajuste de brilho
local SURFACE_KEYS = { "Bg", "Panel", "Sidebar", "Row", "RowHover", "Input", "Border", "Off" }

local PRESET_ORDER = { "RED", "WHITE", "CRIMSON", "RUBY", "SCARLET", "OBSIDIAN", "EMERALD" }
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
		SubText = rgb(200, 200, 206),
		Muted = rgb(130, 130, 138),
		OnAccent = rgb(255, 255, 255),
		Accent = accent,
	}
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
	preset = "RED",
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
	local base = PRESETS[st.preset] or PRESETS.RED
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
	return p
end

local THEME = {}
for k, v in pairs(ThemeManager.build(ThemeManager.state)) do
	THEME[k] = v
end

local TOP_H = 44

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

local function makeIcon(parent, key, size, role, extra)
	local id = ICONS[key]
	local obj
	if id and id ~= "" then
		obj = new("ImageLabel", {
			Parent = parent,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(size, size),
			Image = id,
			ImageColor3 = R(role or "Text"),
			ScaleType = Enum.ScaleType.Fit,
		})
	else
		obj = new("TextLabel", {
			Parent = parent,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(size, size),
			Text = FALLBACK_ICONS[key] or "•",
			TextSize = math.floor(size * 0.8),
			Font = Enum.Font.GothamBlack,
			TextColor3 = R(role or "Text"),
		})
	end
	if extra then
		for k, v in pairs(extra) do
			obj[k] = v
		end
	end
	return obj
end

local function setIconKey(obj, key)
	if obj:IsA("ImageLabel") then
		obj.Image = ICONS[key] or ""
	elseif obj:IsA("TextLabel") then
		obj.Text = FALLBACK_ICONS[key] or ""
	end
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

-- Logo: imagem (se houver ID) ou quadrado preto com "HY" na cor principal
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
			BackgroundColor3 = R("Bg"),
			BorderSizePixel = 0,
			Image = ICONS.Logo,
			ScaleType = Enum.ScaleType.Fit,
		}, { new("UICorner", { CornerRadius = radius }) })
	else
		new("Frame", {
			Parent = frame,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = R("Bg"),
			BorderSizePixel = 0,
		}, {
			new("UICorner", { CornerRadius = radius }),
			stroke("Accent", 2, 0.2),
			new("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "HY",
				Font = Enum.Font.GothamBlack,
				TextScaled = true,
				TextColor3 = R("Accent"),
			}, {
				new("UIPadding", {
					PaddingTop = UDim.new(0.2, 0),
					PaddingBottom = UDim.new(0.2, 0),
					PaddingLeft = UDim.new(0.12, 0),
					PaddingRight = UDim.new(0.12, 0),
				}),
			}),
		})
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
local registry = {} -- chave -> { Type, Set, Default, NoReset }
local searchables = {} -- página -> { { frame, key, section, dyn } }
local tabs = {}

local refreshHeartbeat
local updateScale
local selectTab

----------------------------------------------------------------------
-- === 5. SALVAMENTO (cliente)
-- Fluxo: componentes -> values -> Save.queue() -> (1,5 s) -> RemoteFunction "Save"
--        -> Script do servidor -> DataStore. Ao entrar: Save.load().
-- "Permanente" só quando o servidor respondeu.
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
		BackgroundColor3 = R("Panel"),
		ZIndex = 60,
	}, { corner(9), stroke("Accent", 1.5, 0.15) })
	currentToast = toast
	makeIcon(toast, kind or "Sucesso", 16, "AccentLight", { Position = UDim2.fromOffset(10, 11), ZIndex = 61 })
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
		"Versão: " .. CONFIG.Name .. " " .. CONFIG.Version,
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
		Save.note = "modo sessão: sem Script de servidor, nada é gravado entre sessões"
		return
	end
	local folder = ReplicatedStorage:WaitForChild("HyraHubRemotes", 6)
	if not folder then
		Save.note = "HyraHubRemotes não encontrado: o Script do servidor não está instalado ou ativo"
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
}, { corner(12) })

-- Cabeçalho
local topbar = new("Frame", {
	Name = "TopBar",
	Parent = window,
	Size = UDim2.new(1, 0, 0, TOP_H),
	BackgroundColor3 = R("Bg"),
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

local function topButton(iconKey, xOffset)
	local b = new("TextButton", {
		Parent = topbar,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, xOffset, 0.5, 0),
		Size = UDim2.fromOffset(30, 28),
		BackgroundColor3 = R("AccentDeep"),
		Text = "",
		AutoButtonColor = false,
	}, { corner(7) })
	local icon = makeIcon(b, iconKey, 14, "OnAccent", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	})
	hover(b, "AccentDeep", "Accent")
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
local tabList = new("Frame", {
	Parent = sidebar,
	Size = UDim2.new(1, 0, 1, -30),
	BackgroundTransparency = 1,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
})
local keyHint = label(sidebar, "Tecla: " .. CONFIG.ToggleKey.Name, 10, "Muted", Enum.Font.GothamBold, {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 14, 1, -8),
	Size = UDim2.new(1, -20, 0, 16),
})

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
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8) }),
})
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
	tween(t.bg, dur, { BackgroundTransparency = active and 0 or 1 })
	tween(t.indicator, dur, { BackgroundTransparency = active and 0 or 1 })
	local c = active and THEME.Text or THEME.SubText
	if t.icon:IsA("ImageLabel") then
		tween(t.icon, dur, { ImageColor3 = c })
	else
		tween(t.icon, dur, { TextColor3 = c })
	end
	tween(t.name, dur, { TextColor3 = c })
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
		BackgroundColor3 = R("RowHover"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, { corner(7) })
	local indicator = new("Frame", {
		Parent = btn,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(3, 18),
		BackgroundColor3 = R("Accent"),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, { round() })
	local icon = makeIcon(btn, iconKey, 18, "SubText", { Position = UDim2.fromOffset(12, 9), ZIndex = 3 })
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
	tabs[id] = { button = btn, bg = bg, indicator = indicator, icon = icon, name = nameLbl, page = page }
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
	label(f, string.upper(text), 11, "AccentLight", Enum.Font.GothamBlack, { Size = UDim2.new(1, 0, 1, -3) })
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
	}, { corner(9), stroke("Border", 1, 0.3) })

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
		BackgroundColor3 = R("AccentDark"),
		Text = o.Button or "Executar",
		TextColor3 = R("OnAccent"),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		AutoButtonColor = false,
	}, { corner(7) })
	hover(btn, "AccentDark", "Accent")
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
	}, { corner(9) })
	local rowStroke = stroke("Border", 1, 0.3)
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
		tween(switch, 0.2, { BackgroundColor3 = state and THEME.Accent or THEME.Off })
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
		if mode == "user" or mode == "reset" then
			Save.queue()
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
	}, { corner(9), stroke("Border", 1, 0.3) })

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
		BackgroundColor3 = R("Accent"),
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
		if mode == "user" or mode == "reset" then
			Save.queue()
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

-- Controle deslizante com chave salva (registro)
local function addSlider(page, o)
	local row, set, get = buildSlider(page, o)
	registry[o.Key] = { Type = "number", Set = set, Default = o.Default or o.Min, NoReset = o.NoReset }
	table.insert(refreshers, function()
		set(get(), "init")
	end)
	addSearchable(page, row, o.Name, false)
	return set
end

-- Campo de texto (uma linha ou várias). Salva ao sair do campo (FocusLost).
local function addTextField(page, o)
	local multi = o.Multi == true
	local maxLen = o.MaxLen or 200

	local row = new("Frame", {
		Parent = page,
		LayoutOrder = nextOrder(page),
		Size = UDim2.new(1, 0, 0, multi and 104 or 58),
		BackgroundColor3 = R("Row"),
	}, { corner(9), stroke("Border", 1, 0.3) })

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
		local changed = values[o.Key] ~= text
		values[o.Key] = text
		if box.Text ~= text then
			box.Text = text
		end
		if (mode == "user" and changed) or (mode == "reset" and changed) then
			Save.queue()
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
		warn("[HYRA HUB] módulo " .. def.Id .. " erro ao " .. (on and "ativar" or "desativar") .. ": " .. tostring(err))
		notify(def.Name .. ": erro ao " .. (on and "ativar" or "desativar"), "Erro")
	end
	if def.row then
		def.row.setVisualState(on)
	end
	if mode ~= "init" then
		values["mod_" .. def.Id] = on
	end
	if mode == "user" then
		Save.queue()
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
			Name = "HyraClock",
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
local pgHome = createTab("Inicio", "Início", 1, "Inicio")

local card = new("Frame", {
	Parent = pgHome,
	LayoutOrder = nextOrder(pgHome),
	Size = UDim2.new(1, 0, 0, 96),
	BackgroundColor3 = R("Panel"),
}, { corner(10), stroke("Accent", 1, 0.3) })
createLogo(card, 72, UDim.new(0, 12), { Position = UDim2.fromOffset(12, 12) })
label(card, "Bem-vindo, " .. player.DisplayName, 18, "Text", Enum.Font.GothamBlack, {
	Position = UDim2.fromOffset(96, 18),
	Size = UDim2.new(1, -106, 0, 24),
})
label(card, CONFIG.Name .. " " .. CONFIG.Version .. " · " .. CONFIG.Edition, 12, "AccentLight", Enum.Font.GothamBold, {
	Position = UDim2.fromOffset(96, 44),
	Size = UDim2.new(1, -106, 0, 18),
})
label(card, "Use as abas para acompanhar progresso e ajustar o menu.", 12, "SubText", Enum.Font.GothamMedium, {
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
		BackgroundColor3 = R("Row"),
	}, { corner(9), stroke("Border", 1, 0.3) })
	label(c, title, 11, "SubText", Enum.Font.GothamBold, {
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 14),
	})
	return label(c, "--", 22, "AccentLight", Enum.Font.GothamBlack, {
		Position = UDim2.fromOffset(12, 26),
		Size = UDim2.new(1, -24, 0, 28),
	})
end
local fpsStat = statCard("FPS")
local pingStat = statCard("PING (ms)")
local playersStat = statCard("JOGADORES")

addSection(pgHome, "Atalhos")
addInfo(
	pgHome,
	"• Use a aba Progressão para registrar nível, quests e materiais.\n"
		.. "• Em Ferramentas: FPS na tela e cronômetro.\n"
		.. "• Em Aparência: paleta, cores e ajustes visuais.\n"
		.. "• A busca no topo filtra a aba atual.\n"
		.. "• No PC: tecla " .. CONFIG.ToggleKey.Name .. "."
)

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
	BackgroundColor3 = R("AccentDark"),
	Text = "Adicionar",
	TextColor3 = R("OnAccent"),
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	AutoButtonColor = false,
}, { corner(7) })
hover(addBtn, "AccentDark", "Accent")
ripple(addBtn)

local itemsHolder = new("Frame", {
	Parent = pgProg,
	LayoutOrder = nextOrder(pgProg),
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1,
}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })

local progItems = {} -- { { t = "texto", d = true/false } }

local function trimText(s)
	s = string.gsub(s, "^%s+", "")
	s = string.gsub(s, "%s+$", "")
	return s
end

local function encodeItems(list)
	if #list == 0 then
		return "[]"
	end
	return HttpService:JSONEncode(list)
end

local function saveItems(silent)
	values.prog_items = encodeItems(progItems)
	if not silent then
		Save.queue()
	end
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
		}, { corner(8), stroke("Border", 1, 0.3) })

		local box = new("TextButton", {
			Parent = row,
			Position = UDim2.fromOffset(10, 9),
			Size = UDim2.fromOffset(20, 20),
			BackgroundColor3 = it.d and R("Accent") or R("Input"),
			Text = it.d and "x" or "",
			TextColor3 = R("OnAccent"),
			Font = Enum.Font.GothamBlack,
			TextSize = 13,
			AutoButtonColor = false,
		}, { corner(5), stroke("Muted", 1, 0.2) })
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
			Text = "Excluir",
			TextColor3 = R("OnAccent"),
			Font = Enum.Font.GothamBold,
			TextSize = 11,
			AutoButtonColor = false,
		}, { corner(6) })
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
	Button = "Limpar",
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
		if mode == "user" then
			Save.queue()
		end
	end,
}
values.prog_items = "[]"
renderChecklist()

-- FERRAMENTAS ---------------------------------------------------------
local pgTools = createTab("Ferramentas", "Ferramentas", 3, "Ferramentas")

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
}, { corner(9), stroke("Border", 1, 0.3) })
local swLabel = label(swRow, "00:00.00", 26, "Text", Enum.Font.GothamBlack, {
	Position = UDim2.fromOffset(14, 10),
	Size = UDim2.new(1, -28, 0, 34),
})
local swToggle = new("TextButton", {
	Parent = swRow,
	Position = UDim2.fromOffset(14, 52),
	Size = UDim2.fromOffset(120, 26),
	BackgroundColor3 = R("AccentDark"),
	Text = "Iniciar",
	TextColor3 = R("OnAccent"),
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	AutoButtonColor = false,
}, { corner(7) })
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
hover(swToggle, "AccentDark", "Accent")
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
end)

-- MÓDULOS -------------------------------------------------------------
local pgModules = createTab("Modulos", "Módulos", 4, "Modulos")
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
	"Novos recursos entram pelo registro ModuleAPI.register (veja o exemplo na seção 8 do código). A aba se atualiza sozinha."
)

-- APARÊNCIA (tema completo) -------------------------------------------
local pgLook = createTab("Aparencia", "Aparência", 5, "Aparencia")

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
	}, { corner(9) })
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
	Button = "Limpar",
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
addInfo(pgLook, "As mudanças aparecem na hora. A animação de abertura usa a paleta escolhida.")

addSection(pgLook, "Restaurar")
addButton(pgLook, {
	Name = "Restaurar tema padrão",
	Desc = "Volta à paleta RED e aos ajustes visuais.",
	Button = "Restaurar",
	Callback = function()
		for _, k in ipairs({ "theme_preset", "theme_custom", "theme_opacity", "theme_brightness", "theme_glow", "anim_on" }) do
			registry[k].Set(registry[k].Default, "user")
		end
		notify("Tema padrão restaurado", "Sucesso")
	end,
})

-- CONFIG --------------------------------------------------------------
local pgConfig = createTab("Config", "Config", 6, "Config")
addSection(pgConfig, "Salvamento no servidor")
addButton(pgConfig, {
	Name = "Salvar agora",
	Desc = "Envia as configurações ao servidor.",
	Button = "Salvar",
	Callback = function()
		Save.send(false)
	end,
})
addButton(pgConfig, {
	Name = "Carregar salvas",
	Desc = "Aplica o que está salvo no servidor.",
	Button = "Carregar",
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
	BackgroundColor3 = R("Row"),
}, { corner(9), stroke("Border", 1, 0.3) })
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
	Button = "Gerar",
	Callback = function()
		codeBox.Text = HttpService:JSONEncode(values)
		notify("Código gerado: copie o texto", "Sucesso")
	end,
})
addButton(pgConfig, {
	Name = "Aplicar código",
	Desc = "Lê o texto da caixa e aplica.",
	Button = "Aplicar",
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
	Name = "Restaurar padrões",
	Desc = "Volta as opções do menu e o tema ao padrão. A progressão não é apagada.",
	Button = "Restaurar",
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
local pgInfo = createTab("Info", "Info", 7, "Info")
addSection(pgInfo, "Sobre")
addInfo(
	pgInfo,
	CONFIG.Name .. " " .. CONFIG.Version
		.. "\nMenu organizador para jogos próprios, de teste ou ambientes autorizados. Não executa automação de combate, farm, movimento ou teleporte."
)
addSection(pgInfo, "Atalhos")
addInfo(pgInfo, "Tecla do menu: " .. CONFIG.ToggleKey.Name .. ". No celular, use o botão com o logo.")
addSection(pgInfo, "Diagnóstico de salvamento")
table.insert(Save.labels, addInfo(pgInfo, ""))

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
		t.icon.Position = compact and UDim2.fromOffset(11, 9) or UDim2.fromOffset(12, 9)
	end
	versionBadge.Visible = not compact
	editionLbl.Visible = not compact
	keyHint.Visible = not compact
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
		if e.inst:IsDescendantOf(gui) then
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

-- Grava o estado do tema em values (vai para o salvamento e para o código)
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
	if not fromEditor then
		syncEditor()
	end
	refreshRoleMarks()
	for name, mark in pairs(presetMarks) do
		mark.Transparency = (name == ThemeManager.state.preset) and 0 or 1
	end
	if mode == "user" then
		Save.queue()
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
	Default = "RED",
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
syncEditor()
refreshRoleMarks()
for name, mark in pairs(presetMarks) do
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
-- A abertura ainda usa o efeito anterior; a Fase 2 a substitui pela
-- animação Matrix, que usa a paleta atual.
----------------------------------------------------------------------
local splash = new("CanvasGroup", {
	Name = "Splash",
	Parent = gui,
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = R("Bg"),
	BorderSizePixel = 0,
	ZIndex = 100,
	Active = true,
})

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
	dt = math.min(dt, 0.05)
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

local splashTitle = label(splashInner, CONFIG.Name .. " " .. CONFIG.Version, 42, "Text", Enum.Font.GothamBlack, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, -14),
	Size = UDim2.fromOffset(520, 56),
	TextXAlignment = Enum.TextXAlignment.Center,
	TextTransparency = 1,
})

local status = label(splashInner, "Carregando interface...", 14, "SubText", Enum.Font.GothamBold, {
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
	BackgroundColor3 = R("AccentDeep"),
	BorderSizePixel = 0,
}, { round(), stroke("AccentDark", 1, 0.2) })
local barFill = new("Frame", {
	Parent = barBg,
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = R("Accent"),
	BorderSizePixel = 0,
}, { round() })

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
updateScale()
selectTab("Inicio")
Save.refreshLabels()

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

-- Travel Light — o que fica na tela com a interface escondida. O nome da área (o
-- letreiro da Blizzard ao entrar numa região) vem ligado; o resto (minimapa,
-- quadro do personagem, alvo, buffs, missões, chat, barras...) você escolhe. Os
-- efeitos do addon Atmosphere também ficam (vem ligado).
-- Dá também para apontar uma parte qualquer da interface com o seletor.
--
-- Cada parte escolhida passa a ignorar a transparência do UIParent enquanto a
-- interface está escondida, e volta ao normal quando a interface já voltou
-- inteira (sem piscar).

local _, ns = ...
local L = ns.L

-- (montada uma vez: o número de janelas de chat não muda)
local quadrosDoChat
local function QuadrosDoChat()
  if not quadrosDoChat then
    quadrosDoChat = { "GeneralDockManager", "ChatFrameMenuButton", "ChatFrameChannelButton", "QuickJoinToastButton",
      "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton" }
    for i = 1, (NUM_CHAT_WINDOWS or 10) do quadrosDoChat[#quadrosDoChat + 1] = "ChatFrame" .. i end
  end
  return quadrosDoChat
end

-- Atmosphere (chuva, neve, neblina, folhas...): tudo é desenhado dentro de um
-- quadro só, de tela cheia e sem nome, filho do UIParent (Atmosphere 2.0). A opção
-- dele "efeitos com a interface escondida" vale só para o Alt+Z.
local telaDoAtmosphere = {}
local function QuadrosDoAtmosphere()
  local a = _G.Atmosphere
  local desenho = type(a) == "table" and a.Render
  telaDoAtmosphere[1] = type(desenho) == "table" and type(desenho.root) == "table" and desenho.root or nil
  return telaDoAtmosphere
end

-- chave no TravelLightDB, nome na janela, quadros (por nome, ou o próprio quadro);
-- dono: o addon dono do quadro também mexe no "ignorar a transparência" dele.
ns.ELEMENTOS_NA_TELA = {
  { id = "area", chave = "manterArea", nome = L["Area name"],
    dica = L["The name the game shows when you enter a zone or an area. Only the name: the PvP line under it stays hidden."],
    quadros = { "ZoneTextFrame", "SubZoneTextFrame" } },
  { id = "minimapa", chave = "manterMinimapa", nome = L["Minimap"],
    dica = L["The minimap stays as it is, at full strength (the \"hide the minimap too\" option no longer applies)."],
    quadros = { "MinimapCluster", "Minimap" } },
  { id = "jogador", chave = "manterJogador", nome = L["Your character (portrait and health)"],
    quadros = { "PlayerFrame", "PetFrame" } },
  { id = "alvo", chave = "manterAlvo", nome = L["Target and focus"],
    quadros = { "TargetFrame", "FocusFrame" } },
  { id = "buffs", chave = "manterBuffs", nome = L["Buffs and debuffs"],
    quadros = { "BuffFrame", "DebuffFrame", "TemporaryEnchantFrame" } },
  { id = "missoes", chave = "manterMissoes", nome = L["Quest tracker"],
    quadros = { "ObjectiveTrackerFrame", "QuestWatchFrame", "WatchFrame", "FlareUI_ObjectiveTracker" } },
  { id = "chat", chave = "manterChat", nome = L["Chat"],
    dica = L["With the chat on screen, whispers and attacks no longer turn into alerts (the chat already shows them)."],
    quadros = QuadrosDoChat },
  { id = "barras", chave = "manterBarras", nome = L["Action bars"],
    quadros = { "MainActionBar", "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight",
      "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar",
      "MainMenuBarVehicleLeaveButton" } },
  { id = "xp", chave = "manterXP", nome = L["Experience and reputation bars"],
    quadros = { "StatusTrackingBarManager", "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer",
      "MainMenuExpBar", "ReputationWatchBar" } },
  { id = "menu", chave = "manterMenu", nome = L["Game menu and bags"],
    quadros = { "MicroMenuContainer", "MicroMenu", "BagsBar", "MicroButtonAndBagsBar", "FlareUI_BagBarToggle" } },
  { id = "atmosphere", chave = "manterAtmosphere", nome = L["Atmosphere (weather and ambience)"],
    dica = L["Rain, snow, fog, leaves and the other effects of the Atmosphere addon stay on screen with the interface hidden. Without Atmosphere installed, this option does nothing."],
    quadros = QuadrosDoAtmosphere, dono = true },
}

local PADRAO = { manterArea = true, manterAtmosphere = true }
for _, e in ipairs(ns.ELEMENTOS_NA_TELA) do
  if ns.PADRAO[e.chave] == nil then ns.PADRAO[e.chave] = PADRAO[e.chave] or false end
end

local POR_ID = {}
for _, e in ipairs(ns.ELEMENTOS_NA_TELA) do POR_ID[e.id] = e end

local function DB() return ns.DB and ns.DB() end
local Rodar = ns.Rodar or function(_, f, ...) pcall(f, ...) end   -- (protegido e medido: TravelLight.lua)
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end

-- A parte fica na tela? (o núcleo pergunta pelo minimapa; os avisos, pelo chat)
function ns.NaTelaMantem(id)
  local db, e = DB(), POR_ID[id]
  return db and e and db[e.chave] and true or false
end

---------------------------------------------------------------------------
-- Manter e soltar
---------------------------------------------------------------------------

local mantidos = {}   -- quadro → se ignorava a transparência do pai antes
local apagados = {}   -- texto → transparência de antes (a linha de PvP sob o nome da área)
local LINHAS_PVP = { "PVPInfoTextString", "PVPArenaTextString" }

local nosso = false      -- a mudança acontecendo agora é nossa
local function Ignorar(f, sim)
  nosso = true
  local ok = pcall(f.SetIgnoreParentAlpha, f, sim)
  nosso = false
  return ok
end

-- O dono do quadro mudou o "ignorar" enquanto o mantemos (a cena de AFK do
-- Atmosphere liga e desliga): fica guardado para a hora de soltar, e o quadro
-- continua na tela.
local vigiados = {}
local function Vigiar(f)
  if vigiados[f] or type(hooksecurefunc) ~= "function" then return end
  vigiados[f] = true
  pcall(hooksecurefunc, f, "SetIgnoreParentAlpha", function(quadro, sim)
    if nosso or mantidos[quadro] == nil then return end
    mantidos[quadro] = sim and true or false
    if not sim then Ignorar(quadro, true) end
  end)
end

local function Manter(f)
  if mantidos[f] ~= nil or type(f) ~= "table" or type(f.SetIgnoreParentAlpha) ~= "function" then return end
  local okF, proibido = pcall(f.IsForbidden, f)
  if okF and proibido then return end
  local ok, antes = pcall(f.IsIgnoringParentAlpha, f)
  if not Ignorar(f, true) then return end
  mantidos[f] = (ok and antes) and true or false
  ns.Excecoes[f] = true
end

local function Soltar(f)
  local antes = mantidos[f]
  if antes == nil then return end
  Ignorar(f, antes)
  ns.Excecoes[f] = nil
  mantidos[f] = nil
end

local function Apagar(sim)
  for _, nome in ipairs(LINHAS_PVP) do
    local fs = _G[nome]
    if type(fs) == "table" and fs.SetAlpha then
      if sim then
        if apagados[fs] == nil then
          local ok, a = pcall(fs.GetAlpha, fs)
          apagados[fs] = (ok and type(a) == "number") and a or 1
        end
        pcall(fs.SetAlpha, fs, 0)
      elseif apagados[fs] ~= nil then
        pcall(fs.SetAlpha, fs, apagados[fs])
        apagados[fs] = nil
      end
    end
  end
end

local function Nomes(e)
  if type(e.quadros) == "function" then return e.quadros() end
  return e.quadros
end

-- Os quadros que devem ficar na tela agora (conjunto).
local quero = {}
local function Escolhidos()
  local db = DB()
  wipe(quero)
  if not db then return quero end
  for _, e in ipairs(ns.ELEMENTOS_NA_TELA) do
    if db[e.chave] then
      for _, q in ipairs(Nomes(e)) do
        local f = type(q) == "table" and q or _G[q]
        if type(f) == "table" then
          quero[f] = true
          if e.dono then Vigiar(f) end
        end
      end
    end
  end
  for nome in pairs(db.naTelaExtras or {}) do
    local f = _G[nome]
    if type(f) == "table" then quero[f] = true end
  end
  return quero
end

local function ManterEscolhidos()
  local quero = Escolhidos()
  for f in pairs(mantidos) do
    if not quero[f] then Soltar(f) end
  end
  for f in pairs(quero) do Manter(f) end
  Apagar(ns.NaTelaMantem("area"))
end

local function SoltarTudo()
  for f in pairs(mantidos) do Soltar(f) end
  Apagar(false)
end

ns.AoEsconder(ManterEscolhidos, "natela")

-- Com a interface escondida, mantém (quadros que aparecem depois, como o do
-- alvo); com ela de volta e inteira, solta.
local relogio = CreateFrame("Frame")
local acumulado = 0
local function Conferir()
  if ns.Escondida() then
    ManterEscolhidos()
  elseif (next(mantidos) or next(apagados)) and (UIParent:GetAlpha() or 1) >= 0.99 then
    SoltarTudo()
  end
end
relogio:SetScript("OnUpdate", function(_, dt)
  acumulado = acumulado + dt
  if acumulado < 0.25 then return end
  acumulado = 0
  if not DB() then return end
  Rodar("natela", Conferir)
end)

function ns.NaTelaReaplicar()
  if not DB() then return end
  if ns.Escondida() then ManterEscolhidos() end
end

---------------------------------------------------------------------------
-- Seletor: aponte uma parte da interface e clique para ela ficar na tela.
-- A roda do mouse troca entre a parte e as partes maiores que a contêm.
-- Botão direito ou Esc cancela. (Ideia do seletor do HUD Fade, MIT.)
---------------------------------------------------------------------------

local ESTRATOS = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6,
  FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local MAX_TELA = 0.4    -- partes maiores que 40% da tela ficam de fora (fundos, contêineres)

local seletor
local candidatos = {}
local cadeia, indice = {}, 1
local aoTerminar

local function EhQuadro(v)
  if type(v) ~= "table" or type(v.IsObjectType) ~= "function" then return false end
  local ok, sim = pcall(v.IsObjectType, v, "Frame")
  return ok and sim
end

local function Area(f)
  local ok, w, h = pcall(function() return f:GetWidth() * f:GetEffectiveScale(), f:GetHeight() * f:GetEffectiveScale() end)
  if not ok or type(w) ~= "number" or type(h) ~= "number" then return math.huge end
  return w * h
end

local function AreaDaTela()
  return Area(UIParent)
end

local function DentroDe(f, pai)
  local p, n = f, 0
  while p and n < 60 do
    if p == pai then return true end
    local ok, q = pcall(p.GetParent, p)
    p = ok and q or nil
    n = n + 1
  end
  return false
end

-- Partes com nome, visíveis, dentro da interface e não grandes demais.
local function Valido(f, nome)
  if f == UIParent or f == seletor then return false end
  local okF, proibido = pcall(f.IsForbidden, f)
  if okF and proibido then return false end
  if not f:IsVisible() then return false end
  local okN, proprio = pcall(f.GetName, f)
  if not okN or proprio ~= nome then return false end
  if not DentroDe(f, UIParent) then return false end
  local janela = ns._opcoes and ns._opcoes()
  if janela and DentroDe(f, janela) then return false end
  return Area(f) <= AreaDaTela() * MAX_TELA
end

local function JuntarCandidatos()
  wipe(candidatos)
  for nome, v in pairs(_G) do
    local okQ, quadro = pcall(EhQuadro, v)
    if type(nome) == "string" and okQ and quadro then
      local ok, sim = pcall(Valido, v, nome)
      if ok and sim then candidatos[#candidatos + 1] = v end
    end
  end
end

local function Camada(f)
  local okE, estrato = pcall(f.GetFrameStrata, f)
  local okN, nivel = pcall(f.GetFrameLevel, f)
  return (okE and ESTRATOS[estrato] or 0), (okN and type(nivel) == "number" and nivel or 0)
end

-- A parte de cima, sob o mouse (a menor, entre as do estrato e nível mais altos).
local function SobOMouse()
  local melhor, mE, mN, mA
  for _, f in ipairs(candidatos) do
    local ok, sobre = pcall(f.IsMouseOver, f)
    if ok and sobre and f:IsVisible() then
      local e, n = Camada(f)
      local a = Area(f)
      if not melhor or e > mE or (e == mE and (n > mN or (n == mN and a < mA))) then
        melhor, mE, mN, mA = f, e, n, a
      end
    end
  end
  return melhor
end

-- A parte e as partes com nome que a contêm (da menor para a maior).
local function Cadeia(f)
  local t, n = {}, 0
  local limite = AreaDaTela() * MAX_TELA
  while f and f ~= UIParent and n < 30 do
    local okN, nome = pcall(f.GetName, f)
    if okN and type(nome) == "string" and _G[nome] == f and Area(f) <= limite then t[#t + 1] = f end
    local ok, pai = pcall(f.GetParent, f)
    f = ok and pai or nil
    n = n + 1
  end
  return t
end

local function Mostrar(f)
  local s = seletor
  if not f then
    s.caixa:Hide()
    s.nome:SetText("|cffaaaaaa" .. L["Point at a part of the interface"] .. "|r")
    return
  end
  s.caixa:ClearAllPoints()
  s.caixa:SetAllPoints(f)
  s.caixa:Show()
  local nome = f:GetName()
  local db = DB()
  local ja = db and db.naTelaExtras and db.naTelaExtras[nome]
  local texto = "|cffebb063" .. nome .. "|r"
  if #cadeia > 1 then texto = texto .. string.format("  |cffaaaaaa(%d/%d)|r", indice, #cadeia) end
  if ja then texto = texto .. "  |cff66ff66" .. L["already on screen"] .. "|r" end
  s.nome:SetText(texto)
end

local function Atualizar()
  local f = SobOMouse()
  local nova = Cadeia(f)
  if nova[1] ~= cadeia[1] or #nova ~= #cadeia then
    cadeia = nova
    indice = #cadeia          -- começa pela maior (o quadro inteiro, não um pedaço)
  end
  Mostrar(cadeia[indice])
end

local function Fechar()
  if seletor and seletor:IsShown() then seletor:Hide() end
end

local function Criar()
  if seletor then return end
  local s = CreateFrame("Frame", "TravelLightPicker", UIParent)
  s:SetAllPoints(UIParent)
  s:SetFrameStrata("FULLSCREEN_DIALOG")
  s:SetFrameLevel(100)
  s:EnableMouse(true)
  s:EnableMouseWheel(true)
  if s.SetIgnoreParentAlpha then s:SetIgnoreParentAlpha(true) end
  s:Hide()
  local fundo = s:CreateTexture(nil, "BACKGROUND")
  fundo:SetAllPoints()
  fundo:SetColorTexture(0, 0, 0, 0.18)

  local caixa = CreateFrame("Frame", nil, s, "BackdropTemplate")
  caixa:SetFrameLevel(110)
  caixa:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
  caixa:SetBackdropColor(0.92, 0.73, 0.51, 0.14)
  caixa:SetBackdropBorderColor(0.92, 0.73, 0.51, 0.95)
  caixa:Hide()
  s.caixa = caixa

  local painel = CreateFrame("Frame", nil, s, "BackdropTemplate")
  painel:SetSize(560, 58)
  painel:SetPoint("TOP", 0, -90)
  painel:SetFrameLevel(120)
  painel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
  painel:SetBackdropColor(0.055, 0.05, 0.045, 0.95)
  painel:SetBackdropBorderColor(0.65, 0.49, 0.27, 1)
  local nome = painel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  nome:SetPoint("TOP", 0, -10)
  s.nome = nome
  local ajuda = painel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  ajuda:SetPoint("BOTTOM", 0, 10)
  ajuda:SetText(L["Click: keep it on screen · Mouse wheel: bigger or smaller part · Right-click or Esc: cancel"])

  local acumulado2 = 0
  s:SetScript("OnUpdate", function(_, dt)
    acumulado2 = acumulado2 + dt
    if acumulado2 < 0.05 then return end
    acumulado2 = 0
    Rodar("natela", Atualizar)
  end)
  s:SetScript("OnMouseWheel", function(_, d)
    if #cadeia == 0 then return end
    indice = math.max(1, math.min(#cadeia, indice + (d > 0 and 1 or -1)))
    Mostrar(cadeia[indice])
  end)
  s:SetScript("OnMouseDown", function(_, botao)
    if botao == "LeftButton" then
      local f = cadeia[indice]
      local db = DB()
      if f and db then
        local nomeF = f:GetName()
        db.naTelaExtras = db.naTelaExtras or {}
        db.naTelaExtras[nomeF] = true
        print("|cff9fd3ffTravel Light:|r " .. string.format(L["%s stays on screen with the interface hidden."], nomeF))
      end
    end
    Fechar()
  end)
  s:SetScript("OnHide", function()
    wipe(candidatos)
    cadeia, indice = {}, 1
    local f = aoTerminar
    aoTerminar = nil
    if f then f() end
  end)
  s:RegisterEvent("PLAYER_REGEN_DISABLED")
  s:SetScript("OnEvent", Fechar)
  tinsert(UISpecialFrames, "TravelLightPicker")    -- Esc fecha; e a interface não some enquanto escolhe
  seletor = s
end

-- Abre o seletor; terminar() é chamada quando ele fecha (escolhendo ou não).
function ns.NaTelaEscolher(terminar)
  if InCombatLockdown and InCombatLockdown() then
    print("|cff9fd3ffTravel Light:|r " .. L["Not during combat."])
    return false
  end
  Criar()
  aoTerminar = terminar
  JuntarCandidatos()
  cadeia, indice = {}, 1
  seletor:Show()
  Atualizar()
  return true
end

function ns.NaTelaRemover(nome)
  local db = DB()
  if not (db and db.naTelaExtras) then return end
  local f = _G[nome]
  if f then Soltar(f) end
  db.naTelaExtras[nome] = nil
  if next(db.naTelaExtras) == nil then db.naTelaExtras = nil end
  ns.NaTelaReaplicar()
end

-- Nomes escolhidos pelo seletor, em ordem.
function ns.NaTelaExtras()
  local db, t = DB(), {}
  for nome in pairs(db and db.naTelaExtras or {}) do t[#t + 1] = nome end
  table.sort(t)
  return t
end

ns._natela = { Mantidos = function() return mantidos end, Apagados = function() return apagados end,
  Candidatos = function() return candidatos end, Cadeia = function() return cadeia, indice end,
  Seletor = function() return seletor end, Atualizar = Atualizar }

-- Travel Light — mapa da zona (Shift+M).
--
-- O mapa da zona é filho da interface, então sumia junto com ela. Com esta
-- opção ligada:
--   - no modo imersivo, Shift+M abre o mapa da zona sem trazer o resto da
--     interface, e um mapa que já estava aberto continua na tela;
--   - o mapa ganha uma moldura: o bronze pesado (arte do próprio jogo) ou as
--     bordas de bronze da pasta Media. Em "igual à do minimapa", se o FlareUI
--     estiver instalado, copia a escolha do minimapa dele; sem ele, bronze;
--   - no modo imersivo ficam só o mapa e a moldura: sem o botão de fechar.
-- Quando a interface volta, o mapa volta a ser uma janela comum.

local _, ns = ...

local MIDIA = "Interface\\AddOns\\TravelLight\\Media\\"
local BRONZE_ATLAS = "heavybronze-frame-basic"
-- quanto o bronze passa da área do mapa, por lado (as medidas do minimapa do FlareUI)
local BRONZE_FORA = { esquerda = 9, direita = 7, topo = 11, baixo = 8 }
local BORDAS = {
  grossa = { arquivo = MIDIA .. "Borda.tga", tamanho = 16, fora = 4 },
  fina = { arquivo = MIDIA .. "BordaFina.tga", tamanho = 8, fora = 3 },
}
-- peças da moldura dourada do jogo (o FlareUI já as esconde quando cuida do mapa)
local PECAS_DO_JOGO = { "TopLeft", "TopRight", "BottomLeft", "BottomRight", "Top", "Bottom", "Left", "Right",
  "CloseButtonBorder" }
local BRONZE_COR = { 0.65, 0.49, 0.27 }

local mapa            -- BattlefieldMapFrame
local moldura         -- a nossa moldura (filha do BorderFrame: segue a opacidade do mapa)
local apagadas = {}   -- peças que apagamos → alpha anterior
local imersivo = false
local fecharEscondido = false

local function DB()
  return ns.DB and ns.DB()
end

local function Chamar(f, ...)
  if type(f) ~= "function" then return nil end
  local ok, a, b = pcall(f, ...)
  if ok then return a, b end
end

local function TemFlareUI()
  return type(_G.FlareUI) == "table"
end

local function CorDaBorda()
  return BRONZE_COR[1], BRONZE_COR[2], BRONZE_COR[3]
end

local function AtlasExiste(atlas)
  if not (C_Texture and C_Texture.GetAtlasInfo) then return false end
  return Chamar(C_Texture.GetAtlasInfo, atlas) ~= nil
end

-- A moldura que o minimapa do FlareUI está usando agora (só se ele estiver
-- instalado; nada aqui é obrigatório).
local function EstiloDoMinimapa()
  if not TemFlareUI() then return "bronze" end
  local ok, mm = pcall(function() return _G.FlareUI.db.profile.minimap end)
  if not ok or type(mm) ~= "table" then return "bronze" end
  if mm.style == "round" then return "grossa" end
  if mm.squareHeader == "art" then return "bronze" end
  local borda = mm.squareBorder
  if borda == "thick" then return "grossa" end
  if borda == "thin" then return "fina" end
  return "bronze"
end

local function Estilo()
  local db = DB()
  local escolha = db and db.mapaZonaMoldura or "auto"
  if escolha == "auto" then escolha = EstiloDoMinimapa() end
  if escolha == "bronze" and not AtlasExiste(BRONZE_ATLAS) then escolha = "grossa" end
  return escolha
end

---------------------------------------------------------------------------
-- Moldura
---------------------------------------------------------------------------

local function Area()
  return mapa.ScrollContainer or mapa
end

local function CriarMoldura()
  if moldura then return moldura end
  local pai = mapa.BorderFrame or mapa
  moldura = CreateFrame("Frame", nil, pai)
  moldura:SetAllPoints(Area())
  moldura:SetFrameLevel((pai:GetFrameLevel() or 0) + 10)
  moldura.bronze = moldura:CreateTexture(nil, "OVERLAY")
  moldura.borda = CreateFrame("Frame", nil, moldura, "BackdropTemplate")
  moldura.borda:SetFrameLevel(moldura:GetFrameLevel() + 1)
  return moldura
end

local function Apagar(objeto)
  if type(objeto) ~= "table" or type(objeto.SetAlpha) ~= "function" then return end
  if apagadas[objeto] ~= nil or objeto == moldura then return end
  apagadas[objeto] = objeto:GetAlpha() or 1
  objeto:SetAlpha(0)
end

local function Reacender()
  for objeto, alpha in pairs(apagadas) do
    pcall(objeto.SetAlpha, objeto, alpha)
  end
  apagadas = {}
end

-- A moldura de outra pessoa no mapa: a dourada do jogo e a borda fina que o
-- FlareUI põe (um quadro com backdrop do FlareUI dentro do BorderFrame).
local function ApagarOutrasMolduras()
  local borda = mapa.BorderFrame
  if not borda then return end
  for _, nome in ipairs(PECAS_DO_JOGO) do Apagar(borda[nome]) end
  if borda.GetChildren then
    for _, filho in ipairs({ borda:GetChildren() }) do
      if filho ~= moldura and filho ~= borda.CloseButton and filho.GetBackdrop then
        local ok, bd = pcall(filho.GetBackdrop, filho)
        local arquivo = ok and type(bd) == "table" and bd.edgeFile
        if type(arquivo) == "string" and arquivo:find("FlareUI") then Apagar(filho) end
      end
    end
  end
end

local function PintarMoldura()
  local estilo = Estilo()
  if estilo == "jogo" then
    if moldura then moldura:Hide() end
    Reacender()
    return
  end
  CriarMoldura()
  ApagarOutrasMolduras()
  local area = Area()
  if estilo == "bronze" then
    moldura.borda:Hide()
    local t = moldura.bronze
    t:SetAtlas(BRONZE_ATLAS)
    local tingir = TemFlareUI() and type(_G.FlareUI.Minimap) == "table" and _G.FlareUI.Minimap.TintArt
    if type(tingir) == "function" then pcall(tingir, t) end
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", area, "TOPLEFT", -BRONZE_FORA.esquerda, BRONZE_FORA.topo)
    t:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", BRONZE_FORA.direita, -BRONZE_FORA.baixo)
    t:Show()
  else
    moldura.bronze:Hide()
    local spec = BORDAS[estilo] or BORDAS.grossa
    local b = moldura.borda
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", area, "TOPLEFT", -spec.fora, spec.fora)
    b:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", spec.fora, -spec.fora)
    b:SetBackdrop({ edgeFile = spec.arquivo, edgeSize = spec.tamanho })
    b:SetBackdropBorderColor(CorDaBorda())
    b:Show()
  end
  moldura:Show()
  -- botão de fechar no canto da moldura
  local fechar = mapa.BorderFrame and mapa.BorderFrame.CloseButton
  if fechar then
    fechar:ClearAllPoints()
    fechar:SetPoint("TOPRIGHT", area, "TOPRIGHT", 6, 6)
  end
end

---------------------------------------------------------------------------
-- Modo imersivo
---------------------------------------------------------------------------

local function Ligado()
  local db = DB()
  return db and db.ativo and db.mapaZona
end

local function EntrarImersivo()
  if not mapa or imersivo then return end
  imersivo = true
  ns.Excecoes[mapa] = true
  pcall(mapa.SetIgnoreParentAlpha, mapa, true)
  local fechar = mapa.BorderFrame and mapa.BorderFrame.CloseButton
  if fechar and fechar:IsShown() then
    fechar:Hide()
    fecharEscondido = true
  end
end

local function SairImersivo()
  if not imersivo then return end
  imersivo = false
  if mapa then
    pcall(mapa.SetIgnoreParentAlpha, mapa, false)
    ns.Excecoes[mapa] = nil
  end
  if fecharEscondido then
    local fechar = mapa and mapa.BorderFrame and mapa.BorderFrame.CloseButton
    if fechar then fechar:Show() end
    fecharEscondido = false
  end
end

-- Na volta, o mapa só deixa de ignorar a transparência quando a interface
-- terminou de aparecer: senão ele piscaria (sumiria e voltaria junto).
local espera = CreateFrame("Frame")
espera:Hide()
local function Esperar(self)
  if ns.Escondida and ns.Escondida() then self:Hide() return end
  if (UIParent:GetAlpha() or 1) >= 0.99 then
    self:Hide()
    SairImersivo()
  end
end
local Rodar = ns.Rodar or function(_, f, ...) pcall(f, ...) end   -- (protegido e medido: TravelLight.lua)
espera:SetScript("OnUpdate", function(self) Rodar("mapaZona", Esperar, self) end)

-- Põe tudo no lugar certo para o estado de agora.
local function Atualizar()
  if not mapa then return end
  if Ligado() then
    ns.JanelasIgnoradas.BattlefieldMapFrame = true
    pcall(PintarMoldura)
    if ns.Escondida and ns.Escondida() then
      espera:Hide()
      EntrarImersivo()
    elseif imersivo and (UIParent:GetAlpha() or 1) < 0.99 then
      espera:Show()
    else
      SairImersivo()
    end
  else
    ns.JanelasIgnoradas.BattlefieldMapFrame = nil
    espera:Hide()
    SairImersivo()
    if moldura then moldura:Hide() end
    Reacender()
  end
end

local function Preparar()
  if mapa or type(_G.BattlefieldMapFrame) ~= "table" then return end
  mapa = _G.BattlefieldMapFrame
  mapa:HookScript("OnShow", function() Atualizar() end)
  Atualizar()
end

if ns.AoEsconder then ns.AoEsconder(Atualizar, "mapaZona") end
if ns.AoAcordar then ns.AoAcordar(Atualizar, "mapaZona") end

-- O mapa da zona é um addon do jogo carregado na primeira vez que você aperta Shift+M.
local eventos = CreateFrame("Frame")
eventos:RegisterEvent("ADDON_LOADED")
eventos:RegisterEvent("PLAYER_LOGIN")
eventos:SetScript("OnEvent", function(_, evento, nome)
  if evento == "PLAYER_LOGIN" or nome == "Blizzard_BattlefieldMap" then
    Preparar()
    -- o FlareUI pinta o mapa no mesmo evento: confere de novo logo depois
    if mapa and C_Timer and C_Timer.After then C_Timer.After(0, Atualizar) end
  end
end)

-- Usado pelas opções.
function ns.MapaZonaReaplicar()
  Preparar()
  Atualizar()
end

function ns.MapaZonaEstilo()
  return Estilo()
end

ns._mapaZona = function() return mapa, moldura, apagadas, imersivo end

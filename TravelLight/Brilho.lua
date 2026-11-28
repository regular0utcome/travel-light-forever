-- Travel Light — realce na erva, no veio de minério ou no corpo para esfolar ao seu
-- alcance, só para quem tem a profissão (Herborismo, Mineração, Esfolamento).
-- Duas partes, cada uma liga e desliga:
--   * faíscas: estrelinhas que acendem e apagam sobre o objeto, como o brilho
--     que o jogo põe nos itens de missão;
--   * ícone: a figura que o jogo usa para o objeto (a flor da erva, a picareta
--     do minério) dentro de um anel, como no modo gamepad. Dourado quando dá
--     para colher, cinza quando ainda está longe.
--
-- Como funciona: o jogo escolhe o objeto mais próximo à sua frente (o "alvo
-- suave" de interação, o mesmo da tecla Interagir) e desenha um ícone sobre a
-- placa dele. O addon lê esse ícone para saber se é erva ou minério e põe o
-- realce sobre o objeto, no lugar do ícone e do nome do jogo.
-- Para o ícone existir, alguns ajustes de "interagir com o alvo" (CVars
-- SoftTarget*) ficam ligados fora de combate; os valores de antes ficam
-- guardados e voltam no combate, ao desligar o realce e ao sair do jogo.
--
-- Créditos das ideias: QuietUI (a distância do ícone até o objeto), Gamepad
-- Quest Object Fix, de Aus404 (MIT: a figura do cursor do jogo para a unidade e
-- o jeito de esconder partes do jogo por uma animação nossa, sem mexer nelas),
-- Forever Loot Sparkles (o relato de que esses ajustes atrapalham o "lançar em
-- si mesmo", por isso ficam desligados no combate). Código e arte do Travel Light.

local _, ns = ...
local L = ns.L

local MIDIA = "Interface\\AddOns\\TravelLight\\Media\\"
local CURSOR = "Interface\\Cursor\\"
local DESLOCAMENTO = -115     -- do ícone do jogo (que flutua acima) até o objeto

ns.PADRAO.brilhoErva = true
ns.PADRAO.brilhoMinerio = true
ns.PADRAO.brilhoCouro = true
ns.PADRAO.brilhoFaiscas = true
ns.PADRAO.brilhoIcone = true

local TIPOS = {
  erva = { chave = "brilhoErva", profissao = "herbalismo", cursor = "GatherHerbs",
    cor = { 0.80, 1.00, 0.68 }, padroes = { "gatherherbs" } },
  minerio = { chave = "brilhoMinerio", profissao = "mineracao", cursor = "Mine",
    cor = { 1.00, 0.86, 0.52 }, padroes = { "crosshair_mine", "crosshair_unablemine", "cursor\\mine", "unablemine" } },
  -- corpo de criatura que dá para esfolar (o ícone do jogo é a faca de esfolar)
  couro = { chave = "brilhoCouro", profissao = "esfolamento", cursor = "Skin",
    cor = { 1.00, 0.80, 0.62 }, padroes = { "skin" } },
}
local ORDEM = { "erva", "minerio", "couro" }

local function DB() return ns.DB and ns.DB() end
local Rodar = ns.Rodar or function(_, f, ...) pcall(f, ...) end   -- (protegido e medido: TravelLight.lua)

local function Chamar(f, ...)
  if type(f) ~= "function" then return nil end
  local ok, v = pcall(f, ...)
  if ok then return v end
end

local function Secreto(v) return issecretvalue and issecretvalue(v) end

---------------------------------------------------------------------------
-- Profissões
---------------------------------------------------------------------------

local LINHA = { herbalismo = 182, mineracao = 186, esfolamento = 393 }
-- Colher ervas / Mineração / Esfolar (todos os níveis) e Encontrar ervas / Encontrar minérios
local MAGIAS = { herbalismo = { 2366, 2368, 3570, 11993, 2383 }, mineracao = { 2575, 2576, 3564, 10248, 2580 },
  esfolamento = { 8613, 8617, 8618, 10768 } }
local conhecidas

local function LerProfissoes()
  local t = {}
  if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
    local ok, p1, p2 = pcall(GetProfessions)
    if ok then
      for _, i in ipairs({ p1 or false, p2 or false }) do
        if i then
          local ok2, _, _, _, _, _, _, linha = pcall(GetProfessionInfo, i)
          if ok2 then
            for prof, id in pairs(LINHA) do
              if linha == id then t[prof] = true end
            end
          end
        end
      end
    end
  end
  for prof, magias in pairs(MAGIAS) do
    if not t[prof] then
      for _, id in ipairs(magias) do
        if Chamar(IsPlayerSpell, id) or Chamar(IsSpellKnown, id) then t[prof] = true break end
      end
    end
  end
  return t
end

local function Conhece(prof)
  if not conhecidas then conhecidas = LerProfissoes() end
  return conhecidas[prof] or false
end
ns.BrilhoConhece = Conhece

-- O tipo está ligado e você tem a profissão?
local function TipoAtivo(tipo)
  local db, def = DB(), TIPOS[tipo]
  return db and def and db[def.chave] and Conhece(def.profissao) or false
end

local emCombate = false

local function Ativo()
  local db = DB()
  if not db or emCombate or not (db.brilhoFaiscas or db.brilhoIcone) then return false end
  for _, tipo in ipairs(ORDEM) do
    if TipoAtivo(tipo) then return true end
  end
  return false
end

---------------------------------------------------------------------------
-- CVars de interação
---------------------------------------------------------------------------

local CVARS = { SoftTargetInteract = "3", SoftTargetInteractRange = "15", SoftTargetInteractArc = "2",
  SoftTargetIconGameObject = "1", SoftTargetNameplateInteract = "1", SoftTargetIconInteract = "1" }
local alvoGUID
local alvoMorto = false     -- o alvo suave é um corpo (para o esfolamento)
local pendente = false

local function EhObjeto(guid)
  return type(guid) == "string" and guid:find("^GameObject") ~= nil
end

-- Objetos (erva, veio) e, com o esfolamento ligado, corpos: precisam da placa e do ícone.
local function PrecisaDoIcone()
  return EhObjeto(alvoGUID) or (alvoMorto and TipoAtivo("couro"))
end

-- Para pessoas e criaturas vivas, nada de placa ou ícone novo.
local function Valor(nome, guardado)
  if PrecisaDoIcone() then return CVARS[nome] end
  if nome == "SoftTargetNameplateInteract" then return guardado[nome] end
  if nome == "SoftTargetIconInteract" then
    if guardado.SoftTargetInteract == "0" then return "0" end
    return guardado[nome]
  end
  return CVARS[nome]
end

local function Sincronizar()
  local db = DB()
  if not db then return end
  if Chamar(InCombatLockdown) then pendente = true return end
  pendente = false
  if Ativo() then
    local guardado = db.brilhoGuardado or {}
    for nome in pairs(CVARS) do
      if guardado[nome] == nil then guardado[nome] = ns.LerCVar(nome) end
      if guardado[nome] ~= nil then
        local v = Valor(nome, guardado)
        if v then ns.GravarCVar(nome, v) end
      end
    end
    db.brilhoGuardado = next(guardado) and guardado or nil
  elseif db.brilhoGuardado then
    local guardado = db.brilhoGuardado
    for nome, antes in pairs(guardado) do
      if ns.GravarCVar(nome, antes) then guardado[nome] = nil end
    end
    if next(guardado) == nil then db.brilhoGuardado = nil end
  end
end

-- O ícone do jogo só aparece porque o addon ligou? (aí ele some também nos objetos que não são erva nem minério)
local function IconeNosso()
  local g = DB() and DB().brilhoGuardado
  if not g then return false end
  if EhObjeto(alvoGUID) then return g.SoftTargetIconGameObject == "0" or g.SoftTargetIconInteract == "0" end
  if alvoMorto then return g.SoftTargetInteract == "0" or g.SoftTargetIconInteract == "0" end
  return false
end

-- A placa só existe por causa do addon? (objetos e corpos; a de um NPC vivo é a placa normal dele)
local function PlacaNossa()
  local g = DB() and DB().brilhoGuardado
  if not g or g.SoftTargetNameplateInteract == "1" or not alvoGUID then return false end
  return EhObjeto(alvoGUID) or Chamar(UnitIsDead, "softinteract") == true
end

---------------------------------------------------------------------------
-- Esconder partes do jogo (o ícone e o nome da placa) sem mexer nelas: uma
-- animação nossa as segura em transparência 0. Mudar a placa direto a deixaria
-- "contaminada" para o jogo. (Técnica do Gamepad Quest Object Fix, MIT.)
---------------------------------------------------------------------------

local animador = CreateFrame("Frame")
local animacoes = {}
local ocultas = {}    -- parte do jogo → true enquanto escondida

local function Segurar(parte, esconder)
  if type(parte) ~= "table" then return end
  local grupo = animacoes[parte]
  if not grupo then
    if not esconder then return end
    local ok, g = pcall(function()
      local gr = animador:CreateAnimationGroup()
      local a = gr:CreateAnimation("Alpha")
      a:SetTarget(parte)
      a:SetFromAlpha(0)
      a:SetToAlpha(0)
      a:SetDuration(3600)
      gr:SetLooping("REPEAT")
      return gr
    end)
    if not ok or not g then return end
    grupo = g
    animacoes[parte] = grupo
  end
  if esconder and not grupo:IsPlaying() then
    grupo:Play()
  elseif not esconder and grupo:IsPlaying() then
    grupo:Stop()
  end
end

-- Esconde exatamente estas partes (e devolve as outras).
local function SoEstas(lista)
  local quer = {}
  for _, p in ipairs(lista) do quer[p] = true end
  for p in pairs(ocultas) do
    if not quer[p] then
      pcall(Segurar, p, false)
      ocultas[p] = nil
    end
  end
  for p in pairs(quer) do
    if not ocultas[p] then
      pcall(Segurar, p, true)
      ocultas[p] = true
    end
  end
end

local function Partes(obj, metodo)
  if type(obj) ~= "table" or type(obj[metodo]) ~= "function" then return {} end
  local t = { pcall(obj[metodo], obj) }
  if not t[1] then return {} end
  table.remove(t, 1)
  return t
end

local function Contem(pai, f)
  local p, n = f, 0
  while p and n < 20 do
    if p == pai then return true end
    p = Chamar(p.GetParent, p)
    n = n + 1
  end
  return false
end

-- O que some da placa: o nome e o resto (se a placa é nossa) e o ícone do jogo (se o realce o substitui).
local function PartesParaEsconder(placa, suave, iconeTambem)
  local lista = {}
  if PlacaNossa() then
    local uf = placa.UnitFrame
    local partes = Partes(uf, "GetRegions")
    for _, c in ipairs(Partes(uf, "GetChildren")) do partes[#partes + 1] = c end
    for _, r in ipairs(partes) do
      if type(r) == "table" and not Contem(r, suave) then lista[#lista + 1] = r end
    end
  end
  if iconeTambem and suave.Icon then lista[#lista + 1] = suave.Icon end
  return lista
end

local function TokenDaPlaca(placa)
  local uf = placa.UnitFrame
  return placa.namePlateUnitToken or (type(uf) == "table" and (uf.unit or uf.displayedUnit)) or nil
end

---------------------------------------------------------------------------
-- O realce: faíscas e o ícone num anel
---------------------------------------------------------------------------

local raiz, halo, marca, faiscas, camadaFaiscas
local tokenAtual            -- a placa do realce (as placas são recicladas para outras unidades)
local tipoAtual
local FAISCAS = 14
local DOURADO, CINZA = { 1.00, 0.82, 0.38 }, { 0.62, 0.60, 0.56 }

local ANEL_Y, ANEL_LIVRE = 14, 21     -- o anel e a folga em volta dele (faíscas fora do ícone)

local function NovaFaisca(f, agora, logo)
  local comIcone = DB() and DB().brilhoIcone
  for _ = 1, 8 do
    local ang = math.random() * 2 * math.pi
    local r = math.sqrt(math.random())
    f.x = math.cos(ang) * r * 50
    f.y = math.sin(ang) * r * 24 + 12
    if not comIcone or (f.x * f.x + (f.y - ANEL_Y) * (f.y - ANEL_Y)) > ANEL_LIVRE * ANEL_LIVRE then break end
  end
  f.tam = 12 + math.random() * 16
  f.vida = 0.8 + math.random() * 0.8
  f.inicio = agora + (logo and math.random() * 1.0 or math.random() * 0.35)
  f.sobe = 3 + math.random() * 8
  f.forca = 0.65 + math.random() * 0.35
  f.giro0 = math.random() * math.pi
  f.giro = (math.random() - 0.5) * 0.9
  f.branca = math.random() < 0.45
end

local function Construir()
  if raiz then return raiz end
  raiz = CreateFrame("Frame", nil, UIParent)
  raiz:SetSize(80, 60)
  raiz:EnableMouse(false)
  raiz:Hide()

  halo = raiz:CreateTexture(nil, "BACKGROUND")
  halo:SetTexture(MIDIA .. "BrilhoNuvem.tga")
  if halo.SetBlendMode then halo:SetBlendMode("ADD") end
  halo:SetSize(96, 56)
  halo:SetPoint("CENTER", raiz, "CENTER", 0, 8)

  marca = CreateFrame("Frame", nil, raiz)
  marca:SetSize(38, 38)
  marca:SetPoint("CENTER", raiz, "CENTER", 0, ANEL_Y)
  marca.anel = marca:CreateTexture(nil, "ARTWORK")
  marca.anel:SetTexture(MIDIA .. "BrilhoAnel.tga")
  marca.anel:SetAllPoints()
  marca.figura = marca:CreateTexture(nil, "OVERLAY")
  marca.figura:SetSize(24, 24)
  marca.figura:SetPoint("CENTER", marca, "CENTER", 1, -1)

  -- as faíscas por cima do anel
  camadaFaiscas = CreateFrame("Frame", nil, raiz)
  camadaFaiscas:SetAllPoints(raiz)
  camadaFaiscas:SetFrameLevel((marca:GetFrameLevel() or 1) + 1)
  faiscas = {}
  local agora = GetTime()
  for i = 1, FAISCAS do
    local t = camadaFaiscas:CreateTexture(nil, "OVERLAY")
    t:SetTexture(MIDIA .. "BrilhoFagulha.tga")
    if t.SetBlendMode then t:SetBlendMode("ADD") end
    t:SetSize(16, 16)
    t:SetAlpha(0)
    t:SetPoint("CENTER", raiz, "CENTER", 0, 0)
    faiscas[i] = { tex = t }
    NovaFaisca(faiscas[i], agora, true)
  end

  local function Animar()
    local agora = GetTime()
    local db = DB()
    local comFaiscas = db and db.brilhoFaiscas
    halo:SetAlpha(comFaiscas and (0.10 + 0.04 * math.sin(agora * 2.2)) or 0)
    for _, f in ipairs(faiscas) do
      local t = agora - f.inicio
      if t >= f.vida then
        NovaFaisca(f, agora)
        t = agora - f.inicio
      end
      if not comFaiscas or t < 0 then
        f.tex:SetAlpha(0)
      else
        local p = t / f.vida
        local tam, a
        if p < 0.2 then            -- acende rápido
          local q = p / 0.2
          tam = 0.35 + 0.65 * (1 - (1 - q) * (1 - q))
          a = q
        elseif p < 0.5 then        -- brilha
          tam, a = 1, 1
        else                       -- e apaga, encolhendo
          local q = (p - 0.5) / 0.5
          tam = 1 - 0.5 * q
          a = (1 - q) * (1 - q)
        end
        local s = f.tam * tam
        f.tex:SetSize(s, s)
        f.tex:SetPoint("CENTER", raiz, "CENTER", f.x, f.y + p * f.sobe)
        f.tex:SetAlpha(a * f.forca)
        if f.tex.SetRotation then pcall(f.tex.SetRotation, f.tex, f.giro0 + p * f.giro) end
      end
    end
  end
  raiz:SetScript("OnUpdate", function() Rodar("brilho", Animar) end)
  return raiz
end

local function TingirFaiscas(cor)
  for _, f in ipairs(faiscas) do
    if f.branca then
      f.tex:SetVertexColor(1, 0.97, 0.88)
    else
      f.tex:SetVertexColor(cor[1], cor[2], cor[3])
    end
  end
  halo:SetVertexColor(cor[1], cor[2], cor[3])
end

-- A figura do cursor do jogo para o objeto (a mesma do modo gamepad); sem ela, a de arquivo.
local function Figura(tipo, longe)
  local ok, tem = pcall(SetUnitCursorTexture, marca.figura, "softinteract")
  if ok and tem == true and not Secreto(tem) then return end
  pcall(marca.figura.SetTexture, marca.figura, CURSOR .. (longe and "Unable" or "") .. TIPOS[tipo].cursor)
end

local function Acender(placa, suave, tipo, longe)
  if not Construir() then return end
  local db = DB()
  if tipoAtual ~= tipo then TingirFaiscas(TIPOS[tipo].cor) end
  tipoAtual = tipo
  if db.brilhoIcone then
    local c = longe and CINZA or DOURADO
    marca.anel:SetVertexColor(c[1], c[2], c[3])
    Figura(tipo, longe)
    marca:Show()
  else
    marca:Hide()
  end
  pcall(raiz.SetParent, raiz, placa)
  raiz:ClearAllPoints()
  raiz:SetPoint("CENTER", suave, "CENTER", 0, DESLOCAMENTO)
  tokenAtual = TokenDaPlaca(placa)
  local nivel = Chamar(suave.GetFrameLevel, suave)
  if type(nivel) == "number" and not Secreto(nivel) then
    pcall(raiz.SetFrameLevel, raiz, nivel + 1)
    pcall(marca.SetFrameLevel, marca, nivel + 2)
    pcall(camadaFaiscas.SetFrameLevel, camadaFaiscas, nivel + 3)
  end
  raiz:Show()
end

local function Apagar()
  SoEstas({})
  tokenAtual = nil
  if not raiz then return end
  raiz:Hide()
  raiz:ClearAllPoints()
  pcall(raiz.SetParent, raiz, UIParent)
end

---------------------------------------------------------------------------
-- A placa do alvo suave e o ícone dela
---------------------------------------------------------------------------

local function Usavel(f)
  if type(f) ~= "table" then return false end
  local ok, proibido = pcall(f.IsForbidden, f)
  return not (ok and proibido)
end

local function MesmoAlvo(token)
  if type(token) ~= "string" then return false end
  local g = Chamar(UnitGUID, token)
  return g ~= nil and not Secreto(g) and g == alvoGUID
end

local function AcharPlaca()
  if not (alvoGUID and C_NamePlate) then return end
  local placa = Chamar(C_NamePlate.GetNamePlateForUnit, "softinteract")
  if Usavel(placa) then return placa end
  local placas = Chamar(C_NamePlate.GetNamePlates)
  if type(placas) ~= "table" then return end
  for _, p in ipairs(placas) do
    if Usavel(p) and MesmoAlvo(TokenDaPlaca(p)) then return p end
  end
end

local function TexturaDoIcone(icone)
  if type(icone) ~= "table" then return end
  local t = Chamar(icone.GetAtlas, icone)
  if type(t) ~= "string" or t == "" or Secreto(t) then t = Chamar(icone.GetTexture, icone) end
  if type(t) ~= "string" or t == "" or Secreto(t) then return end
  return t:lower()
end

local function TipoDoIcone(textura)
  if not textura then return end
  for _, tipo in ipairs(ORDEM) do
    for _, padrao in ipairs(TIPOS[tipo].padroes) do
      if textura:find(padrao, 1, true) then return tipo end
    end
  end
end

local ultimaTextura   -- para o /tl brilho
local Avaliar

function Avaliar(placa)
  if not (alvoGUID and Ativo()) then return Apagar() end
  placa = placa or AcharPlaca()
  if not Usavel(placa) then return Apagar() end
  local uf = placa.UnitFrame
  local suave = type(uf) == "table" and uf.SoftTargetFrame
  if not Usavel(suave) then return Apagar() end
  local textura = TexturaDoIcone(suave.Icon)
  ultimaTextura = textura
  local tipo = TipoDoIcone(textura)
  if tipo and TipoAtivo(tipo) then
    SoEstas(PartesParaEsconder(placa, suave, true))
    Acender(placa, suave, tipo, textura:find("unable", 1, true) ~= nil)
    return
  end
  -- Sem a profissão, ou outro objeto: sem realce; o ícone do jogo fica se você já o usava.
  if raiz then raiz:Hide() end
  tokenAtual = TokenDaPlaca(placa)
  SoEstas(PartesParaEsconder(placa, suave, IconeNosso()))
end

-- O ícone às vezes chega um quadro depois do evento: olha de novo.
local function OlharDeNovo()
  if C_Timer and C_Timer.After then
    C_Timer.After(0, function() Avaliar() end)
    C_Timer.After(0.2, function() Avaliar() end)
  end
end

local function LerAlvo(novo)
  local g = novo
  if g == nil then g = Chamar(UnitGUID, "softinteract") end
  if g == nil or Secreto(g) or type(g) ~= "string" or g == "" then return nil end
  return g
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------

local f = CreateFrame("Frame")
for _, evento in ipairs({ "PLAYER_LOGIN", "PLAYER_LOGOUT", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_SOFT_INTERACT_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "SKILL_LINES_CHANGED",
    "LEARNED_SPELL_IN_TAB", "TRADE_SKILL_LIST_UPDATE" }) do
  pcall(f.RegisterEvent, f, evento)
end
f:SetScript("OnEvent", function(_, evento, a1, a2)
  if not DB() then return end
  if evento == "PLAYER_LOGIN" then
    conhecidas = nil
    alvoGUID = LerAlvo()
    Sincronizar()
  elseif evento == "PLAYER_LOGOUT" then
    -- o jogo guarda as CVars como estiverem agora: voltam as suas
    alvoGUID = nil
    Apagar()
    local db = DB()
    if db.brilhoGuardado then
      for nome, antes in pairs(db.brilhoGuardado) do ns.GravarCVar(nome, antes) end
      db.brilhoGuardado = nil
    end
  elseif evento == "PLAYER_REGEN_DISABLED" then
    -- (ainda antes do bloqueio de combate) as suas configurações de interação voltam
    emCombate = true
    Apagar()
    Sincronizar()
  elseif evento == "PLAYER_REGEN_ENABLED" then
    emCombate = false
    Sincronizar()
    Avaliar()
  elseif evento == "PLAYER_SOFT_INTERACT_CHANGED" then
    local antes = PrecisaDoIcone()
    alvoGUID = LerAlvo(a2)
    local morto = alvoGUID and not EhObjeto(alvoGUID) and Chamar(UnitIsDead, "softinteract")
    alvoMorto = (not Secreto(morto)) and morto == true
    if PrecisaDoIcone() ~= antes then Sincronizar() end
    Avaliar()
    OlharDeNovo()
  elseif evento == "NAME_PLATE_UNIT_ADDED" then
    -- uma placa reaproveitada para outra unidade volta ao normal
    if tokenAtual and a1 == tokenAtual and not MesmoAlvo(a1) then Apagar() end
    if alvoGUID and MesmoAlvo(a1) then
      Avaliar(Chamar(C_NamePlate and C_NamePlate.GetNamePlateForUnit, a1))
      OlharDeNovo()
    end
  elseif evento == "NAME_PLATE_UNIT_REMOVED" then
    if a1 ~= nil and a1 == tokenAtual then Apagar() end
  else
    -- aprendeu ou esqueceu uma profissão
    conhecidas = nil
    Sincronizar()
    Avaliar()
  end
end)

-- Logo que o jogo desenha o ícone do alvo suave, sem esperar a próxima olhada.
local function DepoisDoIcone()
  if alvoGUID then pcall(Avaliar) end
end
local function Engatar()
  local driver = rawget(_G, "NamePlateDriverFrame")
  if f.engatado or not (driver and type(driver.UpdateSoftTargetIconInternal) == "function") then return end
  if pcall(hooksecurefunc, driver, "UpdateSoftTargetIconInternal", DepoisDoIcone) then f.engatado = true end
end
Engatar()
local placas = CreateFrame("Frame")
placas:RegisterEvent("ADDON_LOADED")
placas:SetScript("OnEvent", function(self)
  Engatar()
  if f.engatado then self:UnregisterEvent("ADDON_LOADED") end
end)

-- Confere de vez em quando se ainda é o mesmo objeto, na mesma placa (e se ficou longe ou perto).
local conferido = 0
local function TalvezAvaliar(dt)
  if not (tokenAtual or (raiz and raiz:IsShown())) then return end
  conferido = conferido + dt
  if conferido >= 0.25 then
    conferido = 0
    Avaliar()
  end
end
f:SetScript("OnUpdate", function(_, dt) Rodar("brilho", TalvezAvaliar, dt) end)

-- Depois de mudar uma opção.
function ns.BrilhoReaplicar()
  if not DB() then return end
  conhecidas = nil
  Sincronizar()
  Avaliar()
end

-- /tl brilho: o que o jogo mostra agora (para descobrir ícones de outros objetos).
ns.ComandosExtras = ns.ComandosExtras or {}
ns.ComandosExtras.brilho = function()
  local p = "|cff9fd3ffTravel Light:|r "
  local function Sim(v) return v and ("|cff66ff66" .. L["yes"] .. "|r") or ("|cffff6666" .. L["no"] .. "|r") end
  print(p .. string.format(L["gathering marker — herbalism: %s · mining: %s · skinning: %s · active: %s"],
    Sim(Conhece("herbalismo")), Sim(Conhece("mineracao")), Sim(Conhece("esfolamento")), Sim(Ativo())))
  print("  " .. string.format(L["object in reach: %s"], tostring(alvoGUID or "-")))
  Avaliar()
  print("  " .. string.format(L["its icon: %s"], tostring(ultimaTextura or "-")))
end

ns._brilho = { Avaliar = Avaliar, Sincronizar = Sincronizar, Raiz = function() return raiz end,
  Marca = function() return marca end, Faiscas = function() return faiscas end,
  Ocultas = function() return ocultas end, Alvo = function() return alvoGUID end,
  Esquecer = function() conhecidas = nil end, CVARS = CVARS }

-- Travel Light — câmera de viagem. Com a interface escondida, a câmera se afasta
-- um pouco e se inclina devagar para o horizonte; quando a interface volta, a
-- câmera volta junto.
--
-- Afastar: o zoom do jogo, um pouquinho a cada quadro (como o próprio jogo faz
-- com o zoom do controle). Na volta, desfaz exatamente o que pediu. Se você mexer
-- no zoom durante a viagem, a câmera fica onde você deixou.
--
-- Inclinar: a câmera experimental do jogo (ActionCam, "dynamic pitch"). São
-- configurações do jogo (CVars): as suas ficam guardadas no TravelLightDB e voltam
-- quando a interface volta, mesmo se o jogo fechar com ela escondida (como em
-- Mundo.lua). Quando essa câmera liga, o jogo mostra um aviso de "recurso
-- experimental"; com a interface escondida o aviso ficaria invisível. Por isso,
-- na primeira vez que a câmera de viagem inclina, o aviso deixa de aparecer até
-- o próximo /reload (o DynamicCam faz o mesmo).
--
-- Não mexe em nada com o DynamicCam ligado (ele cuida da câmera), nem na
-- inclinação se você já usa a da ActionCam. Em primeira pessoa, fica parada.
-- A tecla de espiar não traz a câmera de volta (é só uma olhada).

local _, ns = ...
local L = ns.L

for chave, v in pairs({ camera = false, cameraAfastar = 5, cameraInclinar = 50 }) do
  if ns.PADRAO[chave] == nil then ns.PADRAO[chave] = v end
end

local INCLINAR = "test_cameraDynamicPitch"
local MOLDURA = "test_cameraDynamicPitchBaseFovPad"
local MOLDURA_VOO = "test_cameraDynamicPitchBaseFovPadFlying"
local GUARDAR = { INCLINAR, MOLDURA, MOLDURA_VOO }   -- (ao devolver, a inclinação desliga antes)

-- Altura do personagem na tela (fração, de baixo para cima): 0,5 = no meio, como
-- a câmera de sempre; quanto menor, mais baixo ele fica e mais horizonte aparece.
-- 100% de inclinação = 0,1.
local NEUTRO, MAIS_INCLINADO = 0.5, 0.1
local JARDAS_POR_FATOR = 15   -- distância máxima = 15 jardas × cameraDistanceMaxZoomFactor
local TESTE = 8               -- segundos do "experimentar"
local OUTROS = { "DynamicCam" }   -- addons que já cuidam da câmera

local function DB() return ns.DB and ns.DB() end

local function Avisar(texto)
  print("|cff9fd3ffTravel Light:|r " .. texto)
end

---------------------------------------------------------------------------
-- O que o jogo oferece
---------------------------------------------------------------------------

local function LerCVar(nome)
  local f = (C_CVar and C_CVar.GetCVar) or GetCVar
  if type(f) ~= "function" then return nil end
  local ok, v = pcall(f, nome)
  if not ok or v == nil or (issecretvalue and issecretvalue(v)) then return nil end
  return tostring(v)
end

local function GravarCVar(nome, valor)
  local f = (C_CVar and C_CVar.SetCVar) or SetCVar
  if type(f) ~= "function" then return false end
  local ok, deu = pcall(f, nome, valor)
  return ok and deu ~= false
end

-- A ActionCam existe neste jogo?
local function TemActionCam()
  return LerCVar(INCLINAR) ~= nil and LerCVar(MOLDURA) ~= nil
end

-- Outro addon cuidando da câmera (o nome dele), ou nil.
local function OutroAddon()
  local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if type(f) ~= "function" then return nil end
  for _, nome in ipairs(OUTROS) do
    local ok, carregado = pcall(f, nome)
    if ok and carregado then return nome end
  end
end

local function ZoomAtual()
  if type(GetCameraZoom) ~= "function" then return nil end
  local ok, z = pcall(GetCameraZoom)
  if ok and type(z) == "number" and not (issecretvalue and issecretvalue(z)) then return z end
end

local function ZoomMaximo()
  local fator = tonumber(LerCVar("cameraDistanceMaxZoomFactor") or "")
  return JARDAS_POR_FATOR * (fator or 2)
end

-- O aviso de "recurso experimental" do jogo: deixa de aparecer até o próximo /reload.
local avisoCalado = false
local function CalarAviso()
  if avisoCalado then return end
  avisoCalado = true
  local evento = "EXPERIMENTAL_CVAR_CONFIRMATION_NEEDED"
  if type(GameEvent) == "table" and type(GameEvent.UnregisterInternalEvent) == "function" then
    pcall(GameEvent.UnregisterInternalEvent, evento)
  end
  if UIParent and UIParent.UnregisterEvent then pcall(UIParent.UnregisterEvent, UIParent, evento) end
end

---------------------------------------------------------------------------
-- Estado
---------------------------------------------------------------------------

local estado            -- nil (normal), "saindo", "fora", "voltando", "parada" (escondida, câmera como estava)
local inicio, duracao = 0, 1
local pedido, pedidoAlvo = 0, 0   -- jardas de zoom já pedidas ao jogo, e quantas queremos
local voceMexeu = false           -- você mexeu no zoom durante a viagem
local guardado                    -- seus valores das CVars (cópia em TravelLightDB.cameraGuardado)
local moldura                     -- altura do personagem que gravamos por último (nil: a sua)
local molduraDe, molduraAlvo      -- de onde a inclinação saiu e para onde vai
local testeAte                    -- até quando o "experimentar" vale com a opção desligada
local proprio = false             -- o zoom acontecendo agora é nosso

local function Zoom(afastar, jardas)
  local f = afastar and CameraZoomOut or CameraZoomIn
  if type(f) ~= "function" or jardas <= 0 then return end
  proprio = true
  pcall(f, jardas)
  proprio = false
end

-- Seu zoom (roda do mouse, teclas, controle) durante a viagem: a câmera fica onde você deixar.
local function QuandoVoceMexe()
  if proprio then return end
  if estado == "saindo" or estado == "fora" then voceMexeu = true end
end
if type(hooksecurefunc) == "function" then
  for _, nome in ipairs({ "CameraZoomIn", "CameraZoomOut", "MoveViewInStart", "MoveViewOutStart" }) do
    if type(_G[nome]) == "function" then pcall(hooksecurefunc, nome, QuandoVoceMexe) end
  end
end

-- Grava a altura do personagem (as duas: no chão e voando), sem regravar à toa.
local function Moldura(v, final)
  if moldura and not final and math.abs(v - moldura) < 0.005 then return end
  local texto = string.format("%.3f", v)
  GravarCVar(MOLDURA, texto)
  GravarCVar(MOLDURA_VOO, texto)
  moldura = v
end

-- Seus valores de volta. Devolve se conseguiu (no combate o jogo pode recusar).
local function Devolver()
  if not guardado then return true end
  local tudo = true
  for _, nome in ipairs(GUARDAR) do
    local v = guardado[nome]
    if v ~= nil and LerCVar(nome) ~= v and not GravarCVar(nome, v) then tudo = false end
  end
  if tudo then
    guardado, moldura = nil, nil
    local db = DB()
    if db then db.cameraGuardado = nil end
  end
  return tudo
end

-- Liga a inclinação (guardando os seus valores). Devolve se ela está com a gente.
local function LigarInclinacao()
  if guardado then return true end
  if not TemActionCam() or LerCVar(INCLINAR) == "1" then return false end   -- (você já usa a inclinação)
  guardado = {}
  for _, nome in ipairs(GUARDAR) do guardado[nome] = LerCVar(nome) end
  local db = DB()
  if db then
    local copia = {}
    for k, v in pairs(guardado) do copia[k] = v end
    db.cameraGuardado = copia
  end
  CalarAviso()
  moldura = nil
  Moldura(NEUTRO, true)
  GravarCVar(INCLINAR, "1")
  return true
end

---------------------------------------------------------------------------
-- Ir e voltar
---------------------------------------------------------------------------

local function Entrar()
  if estado == "saindo" or estado == "fora" or estado == "parada" then return end
  local db = DB()
  local zoom = ZoomAtual()
  if OutroAddon() or not zoom or zoom < 1 then
    -- (DynamicCam, primeira pessoa ou o jogo não diz o zoom: a câmera fica como está)
    Devolver()
    estado = "parada"
    return
  end
  voceMexeu = false
  pedido = 0
  pedidoAlvo = math.max(0, math.min(db.cameraAfastar or 0, ZoomMaximo() - zoom))
  if pedidoAlvo < 0.05 then pedidoAlvo = 0 end
  molduraAlvo = nil
  local inclinar = math.min(1, (db.cameraInclinar or 0) / 100)
  if inclinar > 0 and LigarInclinacao() then
    molduraDe = moldura or NEUTRO
    molduraAlvo = NEUTRO - (NEUTRO - MAIS_INCLINADO) * inclinar
  else
    Devolver()   -- (inclinação em 0% com a nossa ainda voltando)
  end
  if pedidoAlvo == 0 and not molduraAlvo then
    estado = "parada"
    return
  end
  estado = "saindo"
  inicio = GetTime()
  duracao = math.max(1.5, (db.saida or 2) * 1.5)
end

-- imediato: tudo de volta já (combate, saída do jogo); senão, a inclinação volta suave.
local function Sair(imediato)
  if estado == nil then return end
  if estado == "parada" then
    estado = nil
    return
  end
  if estado ~= "voltando" then
    if pedido > 0.01 and not voceMexeu then Zoom(false, pedido) end
    pedido, pedidoAlvo = 0, 0
  end
  if not guardado then
    estado = nil
    return
  end
  if imediato or not moldura then
    Devolver()
    estado = nil
    return
  end
  if estado ~= "voltando" then
    estado = "voltando"
    molduraDe = moldura
    inicio = GetTime()
    local db = DB()
    duracao = math.max(0.3, (db and db.volta) or 0.4)
  end
end

local function Suave(p) return p * p * (3 - 2 * p) end

-- A cada quadro, durante a ida e a volta.
local function Passo()
  if estado ~= "saindo" and estado ~= "voltando" then return end
  local p = math.min(1, (GetTime() - inicio) / duracao)
  local s = Suave(p)
  if estado == "saindo" then
    if not voceMexeu and pedidoAlvo > 0 then
      local quer = pedidoAlvo * s
      if quer - pedido > 0.001 or (p >= 1 and quer > pedido) then
        Zoom(true, quer - pedido)
        pedido = quer
      end
    end
    if molduraAlvo and guardado then Moldura(molduraDe + (molduraAlvo - molduraDe) * s, p >= 1) end
    if p >= 1 then estado = "fora" end
  else
    if moldura then Moldura(molduraDe + (NEUTRO - molduraDe) * s, p >= 1) end
    if p >= 1 then
      Devolver()
      estado = nil
    end
  end
end

local function Ligada()
  local db = DB()
  if not db then return false end
  return db.camera or (testeAte ~= nil and GetTime() < testeAte)
end

local function Deveria()
  if not Ligada() then return false end
  if ns.Escondida and ns.Escondida() then return true end
  -- espiando (tecla apertada): a câmera fica onde está
  if ns.Espiando and ns.Espiando() then return estado == "saindo" or estado == "fora" end
  return false
end

local function EmCombate()
  return InCombatLockdown and InCombatLockdown() and true or false
end

local function Atualizar(imediato)
  if Deveria() then
    Entrar()
  else
    Sair(imediato == true)
    -- (o que o jogo recusou no combate, ou ficou de uma sessão que fechou com a interface escondida)
    if estado == nil and guardado and not EmCombate() then Devolver() end
  end
end

ns.AoEsconder(function() Atualizar(false) end, "camera")
ns.AoAcordar(function(imediato) Atualizar(imediato) end, "camera")
ns.CameraReaplicar = function() Atualizar(false) end

local Rodar = ns.Rodar or function(_, f, ...) pcall(f, ...) end   -- (protegido e medido: TravelLight.lua)
local relogio = CreateFrame("Frame")
local desde = 0
relogio:SetScript("OnUpdate", function(_, dt)
  if not DB() then return end
  desde = desde + (dt or 0)
  if desde >= 0.2 then
    desde = 0
    Rodar("camera", Atualizar, false)
  end
  if estado == "saindo" or estado == "voltando" then Rodar("camera", Passo) end
end)

local eventos = CreateFrame("Frame")
eventos:RegisterEvent("PLAYER_LOGIN")
eventos:RegisterEvent("PLAYER_REGEN_ENABLED")
eventos:SetScript("OnEvent", function(_, evento)
  local db = DB()
  if not db then return end
  -- No login: devolve o que ficou de uma sessão que fechou com a câmera de viagem.
  if evento == "PLAYER_LOGIN" and type(db.cameraGuardado) == "table" and not guardado then
    guardado = {}
    for k, v in pairs(db.cameraGuardado) do guardado[k] = v end
  end
  if estado == nil and guardado then Devolver() end
end)

---------------------------------------------------------------------------
-- Experimentar, estado e comando
---------------------------------------------------------------------------

-- Esconde a interface por alguns segundos com a câmera de viagem (mesmo desligada).
function ns.CameraTestar()
  if not DB() then return end
  testeAte = GetTime() + TESTE + 1
  if ns.Previsualizar then ns.Previsualizar(TESTE) end
end

local function Distancia(jardas)
  local db = DB()
  if db and db.bussolaUnidade == "jd" then return string.format(L["%d yd"], math.floor(jardas + 0.5)) end
  return math.floor(jardas * 0.9144 + 0.5) .. " m"
end

local NOMES_ESTADO = {
  saindo = L["pulling back"], fora = L["pulled back"], voltando = L["coming back"],
  parada = L["left as it was (first person, or nothing to change)"],
}

-- Duas linhas: o que a câmera está fazendo e o que o jogo oferece.
function ns.CameraEstado()
  local outro = OutroAddon()
  if outro then return string.format(L["%s takes care of the camera: the travel camera stays off."], outro) end
  local linha1 = L["Camera:"] .. " " .. (NOMES_ESTADO[estado] or L["normal"])
  local zoom = ZoomAtual()
  local partes = {}
  if zoom then
    partes[#partes + 1] = string.format(L["zoom %s (farthest %s)"], Distancia(zoom), Distancia(ZoomMaximo()))
  else
    partes[#partes + 1] = L["the game doesn't tell the zoom"]
  end
  if not TemActionCam() then
    partes[#partes + 1] = L["no ActionCam here: only the pull-back"]
  elseif LerCVar(INCLINAR) == "1" and not guardado then
    partes[#partes + 1] = L["you already use the ActionCam tilt: only the pull-back"]
  else
    partes[#partes + 1] = L["ActionCam: yes"]
  end
  return linha1 .. "\n" .. table.concat(partes, " · ")
end

local function Resumo()
  local db = DB()
  if not db.camera then return L["travel camera off."] end
  return string.format(L["travel camera on: pulls back %s and tilts %d%% while the interface is hidden."],
    Distancia(db.cameraAfastar or 0), db.cameraInclinar or 0)
end

-- /tl camera: liga ou desliga (on/off também); /tl camera teste: experimenta por 8 s.
ns.ComandosExtras = ns.ComandosExtras or {}
ns.ComandosExtras.camera = function(valor)
  local db = DB()
  if not db then return end
  if valor == "test" or valor == "teste" then return ns.CameraTestar() end
  if valor == "on" or valor == "ligar" then
    db.camera = true
  elseif valor == "off" or valor == "desligar" then
    db.camera = false
  else
    db.camera = not db.camera
  end
  Atualizar(false)
  Avisar(Resumo())
  local outro = OutroAddon()
  if db.camera and outro then
    Avisar(string.format(L["%s takes care of the camera: the travel camera stays off."], outro))
  elseif db.camera and not TemActionCam() then
    Avisar(L["no ActionCam here: only the pull-back"])
  end
end

-- Exposto para testes.
ns._camera = {
  Estado = function() return estado end,
  Pedido = function() return pedido end,
  Guardado = function() return guardado end,
  VoceMexeu = function() return voceMexeu end,
  Moldura = function() return moldura end,
  AvisoCalado = function() return avisoCalado end,
  Atualizar = Atualizar,
}

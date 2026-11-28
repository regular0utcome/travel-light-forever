-- Travel Light — com a interface escondida, o mundo também fica limpo: sem nomes
-- sobre as cabeças, sem placas de vida, sem o círculo e o contorno do alvo
-- (e, se você quiser, sem balões de fala). Tudo volta junto com a interface.
--
-- São configurações do jogo (CVars). O valor de antes de cada uma fica guardado
-- no TravelLightDB: se o jogo fechar com a interface escondida, ele volta no próximo
-- login. Se o jogo recusar a mudança (em combate), tenta de novo quando o
-- combate acabar. A lista de CVars veio do HUD Fade (licença MIT).

local _, ns = ...

local GRUPOS = {
  mundoNomes = { "UnitNameOwn", "UnitNameNPC", "UnitNameInteractiveNPC", "UnitNameHostleNPC",
    "UnitNameFriendlySpecialNPCName", "UnitNameNonCombatCreatureName", "UnitNameFriendlyPlayerName",
    "UnitNameEnemyPlayerName", "UnitNameFriendlyPetName", "UnitNameEnemyPetName",
    "UnitNameFriendlyGuardianName", "UnitNameEnemyGuardianName", "UnitNameFriendlyTotemName",
    "UnitNameEnemyTotemName", "UnitNameFriendlyMinionName", "UnitNameEnemyMinionName" },
  mundoPlacas = { "nameplateShowEnemies", "nameplateShowFriends", "nameplateShowFriendlyPlayers",
    "nameplateShowFriendlyNPCs" },
  mundoAlvo = { "ObjectSelectionCircle", "Outline", "findYourselfAnywhere", "findYourselfInBG",
    "findYourselfInRaid" },
  mundoBaloes = { "chatBubbles", "chatBubblesParty" },
}
local ORDEM = { "mundoNomes", "mundoPlacas", "mundoAlvo", "mundoBaloes" }
for chave, v in pairs({ mundoNomes = true, mundoPlacas = true, mundoAlvo = true, mundoBaloes = false }) do
  if ns.PADRAO[chave] == nil then ns.PADRAO[chave] = v end
end

local function LerCVar(nome)
  local f = (C_CVar and C_CVar.GetCVar) or GetCVar
  if type(f) ~= "function" then return nil end
  local ok, v = pcall(f, nome)
  if not ok or v == nil or (issecretvalue and issecretvalue(v)) then return nil end
  return tostring(v)
end

local function GravarCVar(nome, valor)
  if LerCVar(nome) == valor then return true end
  local f = (C_CVar and C_CVar.SetCVar) or SetCVar
  if type(f) ~= "function" then return false end
  local ok, deu = pcall(f, nome, valor)
  return ok and deu ~= false and LerCVar(nome) == valor
end

ns.LerCVar, ns.GravarCVar = LerCVar, GravarCVar

-- As mudanças vão para uma fila e são gravadas aos poucos (POR_QUADRO por
-- quadro de tela): mudar dezenas de configurações do jogo de uma vez, bem no
-- começo do fade, travava a tela por um instante. No combate e ao sair do jogo,
-- tudo é gravado na hora (depois o jogo não deixaria).
local fila = {}          -- cvar → valor a gravar
local devolvendo = {}    -- cvar → true: o valor na fila é o do jogador (some do guardado ao gravar)
local POR_QUADRO = 2

local function Gravar(db, cvar, valor)
  local ok = GravarCVar(cvar, valor)
  if devolvendo[cvar] then
    devolvendo[cvar] = nil
    if ok and db.mundoGuardado then db.mundoGuardado[cvar] = nil
    elseif not ok then fila[cvar] = nil end   -- (recusado: fica guardado para depois do combate)
  end
end

local function Processar(limite)
  local db = ns.DB and ns.DB()
  if not db then return end
  local n = 0
  for cvar, valor in pairs(fila) do
    if limite and n >= limite then break end
    fila[cvar] = nil
    Gravar(db, cvar, valor)
    n = n + 1
  end
  if db.mundoGuardado and next(db.mundoGuardado) == nil then db.mundoGuardado = nil end
end

-- Esconde o que está marcado (com a interface escondida) e devolve o resto.
local function Aplicar(imediato)
  local db = ns.DB and ns.DB()
  if not db then return end
  local escondida = ns.Escondida and ns.Escondida()
  local guardado = db.mundoGuardado or {}
  for _, chave in ipairs(ORDEM) do
    local esconder = escondida and db[chave]
    for _, cvar in ipairs(GRUPOS[chave]) do
      if esconder then
        if guardado[cvar] == nil then guardado[cvar] = LerCVar(cvar) end
        if guardado[cvar] ~= nil then fila[cvar] = "0" end
        devolvendo[cvar] = nil
      elseif guardado[cvar] ~= nil then
        fila[cvar] = guardado[cvar]
        devolvendo[cvar] = true
      else
        fila[cvar] = nil
        devolvendo[cvar] = nil
      end
    end
  end
  db.mundoGuardado = next(guardado) and guardado or nil
  if imediato == true then Processar() end
end

ns.AoEsconder(Aplicar, "mundo")
ns.AoAcordar(Aplicar, "mundo")
ns.MundoReaplicar = function() Aplicar(false) end

local Rodar = ns.Rodar or function(_, f, ...) pcall(f, ...) end   -- (protegido e medido: TravelLight.lua)
local relogio = CreateFrame("Frame")
relogio:SetScript("OnUpdate", function()
  if not next(fila) then return end
  Rodar("mundo", Processar, POR_QUADRO)
end)

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function()
  -- No login: devolve o que ficou de uma sessão que fechou com a interface escondida.
  -- Depois do combate: o que o jogo recusou mudar.
  local db = ns.DB and ns.DB()
  if db and db.mundoGuardado then Aplicar(true) end
end)

ns._mundo = { GRUPOS = GRUPOS, Aplicar = Aplicar, Fila = function() return fila end }

-- Travel Light — pontos extras da bússola.
--
-- Feixe vermelho:
--   - Corpo: depois de morrer, aponta onde ficou o seu corpo.
-- Ícones pequenos sobre a linha (nome e distância aparecem quando você olha
-- para eles):
--   - Ervas e minérios, enquanto "Encontrar ervas" / "Encontrar minérios"
--     estiver ligado, com o ícone de cada planta / minério. Os lugares
--     conhecidos do Forever e os ícones vêm junto com o addon (Dados.lua e
--     Media\Coleta). Se o GatherMate2 estiver instalado (opcional), os dados
--     dele têm preferência (incluem o que ele registrou). Onde não houver
--     dados, a bússola usa os lugares onde você colheu (o jogo não conta a
--     addons onde estão os pontos do minimapa). Lugar colhido há menos de
--     5 minutos fica apagado (provavelmente vazio).
--   - Tesouros, raros e eventos: os mesmos que aparecem no minimapa, com o
--     mesmo ícone.
--   - Mestre de voo mais próximo da zona.
--   - Estalagem mais próxima (da sua facção ou neutra), com o ícone da pedra de
--     regresso, o mesmo do minimapa. As do mundo clássico vêm com o addon
--     (Dados.lua); as que faltarem o Travel Light aprende quando você fala com o
--     estalajadeiro.
--   - Serviços por perto: reparo (por padrão só com o equipamento gasto),
--     caixa de correio, banco, casa de leilões, o treinador da sua classe, os
--     das suas profissões e o mestre de estábulo (caçadores). O mais próximo de
--     cada um, do seu lado ou neutro, até a distância escolhida. Do banco do
--     cMaNGOS (Dados.lua); o que faltar o Travel Light aprende quando você usa.
--   - Membros do grupo, na cor da classe.
--
-- Tudo é lido com proteção: se o Forever esconder alguma informação, aquela
-- parte só não aparece. /tl bussola teste mostra o que o jogo está liberando.

local _, ns = ...
local L = ns.L
local U = ns.BussolaUtil
local Chamar, Numero, XY, MapasAcima, Jogador = U.Chamar, U.Numero, U.XY, U.MapasAcima, U.Jogador
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end

local RAIO_JUNTAR = 8      -- jardas: colheitas mais perto que isso são o mesmo lugar
local RECENTE = 300        -- segundos: lugar colhido há pouco fica apagado
local MAX_POR_TIPO = 6     -- ervas/minérios mais próximos mostrados de cada tipo
local MAX_RAROS = 8

local ENCONTRAR_ERVAS, ENCONTRAR_MINERIOS = 2383, 2580
local CLASSE_COMERCIO = (Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods) or 7
local SUB_ERVA = (Enum and Enum.ItemTradeGoodsSubclass and Enum.ItemTradeGoodsSubclass.Herb) or 9
local SUB_METAL = (Enum and Enum.ItemTradeGoodsSubclass and Enum.ItemTradeGoodsSubclass.MetalAndStone) or 7

local function Segredo(v)
  return issecretvalue and issecretvalue(v) or false
end

local function Sim(v)
  return not Segredo(v) and v == true
end

local function Texto(v)
  if type(v) == "string" and not Segredo(v) and v ~= "" then return v end
end

local function Agora()
  return (time and time()) or 0
end

local function DB()
  return ns.DB and ns.DB()
end

---------------------------------------------------------------------------
-- Fontes que só dependem de onde você está (mestre de voo, estalagem,
-- serviços, ervas e minérios): a bússola recalcula os alvos duas vezes por
-- segundo, mas estas só são refeitas quando você anda alguns metros, quando
-- algo muda (uma opção, um lugar aprendido, uma coleta, o equipamento) ou de
-- tempos em tempos. E no máximo uma por quadro: quando todas precisam ser
-- refeitas juntas (a bússola acabou de aparecer), cada uma vai num quadro.
---------------------------------------------------------------------------

local versaoFontes = 0
local quadroDasFontes, refeitasNoQuadro = nil, 0
local pendentes, incompleta = false, false
local REFEITAS_POR_QUADRO = 1

local servicosPorContinente = {}
function ns.BussolaFontesMudaram()
  versaoFontes = versaoFontes + 1
  wipe(servicosPorContinente)
  if ns.BussolaSujo then ns.BussolaSujo() end
end

-- Alguma ficou para o próximo quadro?
function ns.BussolaFontesPendentes() return pendentes end

local function NovoQuadro(agora)
  if quadroDasFontes ~= agora then
    quadroDasFontes, refeitasNoQuadro, pendentes = agora, 0, false
  end
end

-- passo: jardas andadas até refazer; validade: segundos até refazer de qualquer jeito.
local function Lembrada(fonte, passo, validade)
  local c = { alvos = {}, versao = -1, quando = 0 }
  local adicionarMundo
  local function Guardar(tipo, wx, wy, extra)
    local alvo = adicionarMundo(tipo, wx, wy, extra)
    if alvo then c.alvos[#c.alvos + 1] = alvo end
    return alvo
  end
  return function(db, jogador, Adicionar, AdicionarMundo)
    local agora = GetTime()
    NovoQuadro(agora)
    local velha = c.versao ~= versaoFontes or c.continente ~= jogador.continente or c.mapa ~= jogador.mapa
      or (agora - c.quando) >= validade
    if not velha then
      local dx, dy = jogador.x - c.x, jogador.y - c.y
      velha = (dx * dx + dy * dy) > passo * passo
    end
    if velha and refeitasNoQuadro < REFEITAS_POR_QUADRO then
      refeitasNoQuadro = refeitasNoQuadro + 1
      for i = #c.alvos, 1, -1 do c.alvos[i] = nil end
      c.versao, c.continente, c.mapa = versaoFontes, jogador.continente, jogador.mapa
      c.x, c.y, c.quando = jogador.x, jogador.y, agora
      adicionarMundo, incompleta = AdicionarMundo, false
      fonte(db, jogador, Adicionar, Guardar)
      adicionarMundo = nil
      if incompleta then          -- (ainda montando os lugares da zona: continua no próximo quadro)
        c.versao = -1
        pendentes = true
      end
      return
    end
    if velha then pendentes = true end
    if c.continente ~= jogador.continente then return end
    for i = 1, #c.alvos do
      local alvo = c.alvos[i]
      AdicionarMundo(alvo.tipo, alvo.wx, alvo.wy, alvo)
    end
  end
end

---------------------------------------------------------------------------
-- Corpo
---------------------------------------------------------------------------

local function Corpo(db, jogador, Adicionar)
  if not db.bussolaCorpo or not (C_DeathInfo and C_DeathInfo.GetCorpseMapPosition) then return end
  local morto = Chamar(UnitIsDeadOrGhost, "player")
  if not (not Segredo(morto) and morto) then return end
  for _, mapa in ipairs(MapasAcima(jogador.mapa)) do
    local x, y = XY(Chamar(C_DeathInfo.GetCorpseMapPosition, mapa))
    if x and y then
      Adicionar("corpo", mapa, x, y)
      return
    end
  end
end

---------------------------------------------------------------------------
-- Ervas e minérios
---------------------------------------------------------------------------

local function Banco()
  local db = DB()
  if not db then return nil end
  if type(db.coletas) ~= "table" then db.coletas = {} end
  return db.coletas
end

local function Arredondar(v)
  return math.floor(v * 10 + 0.5) / 10
end

-- Guarda (ou atualiza) o lugar de uma colheita. Lugares por continente, em
-- coordenadas do mundo (não mudam com o zoom ou o recorte do mapa).
local function Lembrar(tipo, nome, jogador, icone)
  local banco = Banco()
  if not banco then return end
  local lista = banco[jogador.continente]
  if not lista then
    lista = {}
    banco[jogador.continente] = lista
  end
  for _, p in ipairs(lista) do
    if p.t == tipo then
      local dx, dy = p.x - jogador.x, p.y - jogador.y
      if dx * dx + dy * dy <= RAIO_JUNTAR * RAIO_JUNTAR then
        p.q = (p.q or 1) + 1
        p.u = Agora()
        if nome then p.n = nome end
        if icone then p.i = icone end
        return p
      end
    end
  end
  local p = { x = Arredondar(jogador.x), y = Arredondar(jogador.y), t = tipo, n = nome, q = 1, u = Agora(), i = icone }
  lista[#lista + 1] = p
  return p
end

local function TipoDoItem(link)
  if not (Texto(link) and C_Item and C_Item.GetItemInfoInstant) then return nil end
  local ok, _, _, _, _, _, classe, sub = pcall(C_Item.GetItemInfoInstant, link)
  if not ok or Numero(classe) ~= CLASSE_COMERCIO then return nil end
  sub = Numero(sub)
  if sub == SUB_ERVA then return "erva" end
  if sub == SUB_METAL then return "minerio" end
end

-- O saque veio de um objeto do mundo (planta, veio)? Bichos e caixas não contam.
-- Sem como saber, aceita.
local function DeObjeto(slot)
  if not GetLootSourceInfo then return true end
  local ok, guid = pcall(GetLootSourceInfo, slot)
  if not ok or not Texto(guid) then return true end
  return guid:find("^GameObject") ~= nil
end

local ultimaColeta = -10
-- Colheitas desta sessão, para apagar o lugar logo depois de colhido (vale
-- também para os pontos do GatherMate2).
local recentes = {}

local function AoSaquear()
  if GetTime() - ultimaColeta < 1.5 then return end      -- LOOT_READY e LOOT_OPENED da mesma colheita
  local emInstancia = Chamar(IsInInstance)
  if not Segredo(emInstancia) and emInstancia then return end
  local total = Numero(Chamar(GetNumLootItems)) or 0
  for slot = 1, total do
    local tipo = TipoDoItem(Chamar(GetLootSlotLink, slot))
    if tipo and DeObjeto(slot) then
      local jogador = Jogador()
      if not jogador then return end
      local icone, nome = Chamar(GetLootSlotInfo, slot)
      if Segredo(icone) or (type(icone) ~= "number" and type(icone) ~= "string") then icone = nil end
      ultimaColeta = GetTime()
      Lembrar(tipo, Texto(nome), jogador, icone)
      table.insert(recentes, { t = tipo, c = jogador.continente, x = jogador.x, y = jogador.y, tempo = GetTime() })
      if #recentes > 60 then table.remove(recentes, 1) end
      ns.BussolaFontesMudaram()
      return
    end
  end
end

-- Quais rastreamentos do minimapa estão ligados. Sem como saber, mostra tudo.
local function Rastreando()
  if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo) then
    return { erva = true, minerio = true }, false
  end
  local ativo = { erva = false, minerio = false }
  local nomeErva = C_Spell and C_Spell.GetSpellName and Texto(Chamar(C_Spell.GetSpellName, ENCONTRAR_ERVAS))
  local nomeMinerio = C_Spell and C_Spell.GetSpellName and Texto(Chamar(C_Spell.GetSpellName, ENCONTRAR_MINERIOS))
  local total = Numero(Chamar(C_Minimap.GetNumTrackingTypes)) or 0
  for i = 1, total do
    local r = { Chamar(C_Minimap.GetTrackingInfo, i) }
    local nome, magia, ligado
    if type(r[1]) == "table" then
      nome, magia, ligado = r[1].name, r[1].spellID, r[1].active
    else
      nome, ligado, magia = r[1], r[3], r[6]
    end
    nome, magia = Texto(nome), Numero(magia)
    if not Segredo(ligado) and ligado then
      if magia == ENCONTRAR_ERVAS or (nome and nome == nomeErva) then ativo.erva = true end
      if magia == ENCONTRAR_MINERIOS or (nome and nome == nomeMinerio) then ativo.minerio = true end
    end
  end
  return ativo, true
end

local function Recente(tipo, continente, wx, wy, p)
  if p and p.u and (Agora() - p.u) < RECENTE then return true end
  local agora = GetTime()
  for i = #recentes, 1, -1 do
    local r = recentes[i]
    if agora - r.tempo >= RECENTE then
      table.remove(recentes, i)
    elseif r.t == tipo and r.c == continente then
      local dx, dy = r.x - wx, r.y - wy
      if dx * dx + dy * dy <= 144 then return true end
    end
  end
  return false
end

-- GatherMate2 -------------------------------------------------------------

local GM_TIPO = { erva = "Herb Gathering", minerio = "Mining" }

local function GatherMate()
  local gm = _G.GatherMate2
  if type(gm) == "table" and type(gm.GetNodesForZone) == "function" and type(gm.DecodeLoc) == "function"
    and type(gm.gmdbs) == "table" then
    return gm
  end
end

-- Mapa → mundo é uma conta simples (o mapa é um retângulo no mundo): três
-- pontos de cada mapa bastam, e os milhares de pontos do GatherMate2 não
-- precisam passar um a um pelo jogo.
local transformacoes = {}
local function Transformacao(mapa)
  local t = transformacoes[mapa]
  if t == nil then
    local c0, ax, ay = U.PosicaoNoMundo(mapa, 0, 0)
    local c1, bx, by = U.PosicaoNoMundo(mapa, 1, 0)
    local c2, cx, cy = U.PosicaoNoMundo(mapa, 0, 1)
    if c0 and c0 == c1 and c0 == c2 then
      t = { c = c0, ox = ax, oy = ay, uxx = bx - ax, uxy = by - ay, uyx = cx - ax, uyy = cy - ay }
    else
      t = false
    end
    transformacoes[mapa] = t
  end
  return t or nil
end

-- O mapa onde você está e os de cima até a zona (cavernas e cidades têm mapa próprio).
local function MapasDaZona(mapa)
  local lista = {}
  for _, m in ipairs(MapasAcima(mapa)) do
    local info = C_Map and C_Map.GetMapInfo and Chamar(C_Map.GetMapInfo, m)
    local tipo = type(info) == "table" and Numero(info.mapType)
    if tipo and tipo < 3 then break end      -- continente pra cima: para
    lista[#lista + 1] = m
  end
  return lista
end

local function DecodificarCoordenada(c)
  return math.floor(c / 1000000) / 10000, math.floor(c % 1000000 / 100) / 10000
end

-- Os lugares de cada zona já em coordenadas do mundo, numa grade de quadrados
-- de 100 jardas: montados uma vez (aos poucos, 250 por quadro: o GatherMate2
-- tem milhares por zona) e guardados enquanto você anda por ela. A cada busca,
-- só os quadrados em volta de você são conferidos.
local zonas = {}
local MONTAR_POR_QUADRO = 250
local VALIDADE_ZONA = 600      -- s: remonta de vez em quando (o GatherMate2 aprende lugares novos)
local ESQUECER_ZONA = 120      -- s sem passar por ela: sai da memória
local CELULA = 100             -- jardas de cada quadrado da grade
local montarAinda = 0          -- quantos ainda dá para montar nesta busca

local function Celula(v) return math.floor(v / CELULA) end
local function ChaveDaCelula(cx, cy) return (cx + 10000) * 100000 + (cy + 10000) end

local function Guardar(z, wx, wy, no)
  local n = z.n + 1
  z.n = n
  z.x[n], z.y[n], z.no[n] = wx, wy, no
  local k = ChaveDaCelula(Celula(wx), Celula(wy))
  local celula = z.grade[k]
  if not celula then
    celula = {}
    z.grade[k] = celula
  end
  celula[#celula + 1] = n
end

local function MontarUmPouco(z)
  local t = z.t
  if z.gm then
    local gm, iter, estado, chave = z.gm, z.iter, z.estado, z.chave
    while montarAinda > 0 do
      local ok, coord, no = pcall(iter, estado, chave)
      if not ok or coord == nil then z.pronto = true break end
      chave = coord
      montarAinda = montarAinda - 1
      local okD, mx, my = pcall(gm.DecodeLoc, gm, coord)
      if okD and type(mx) == "number" and type(my) == "number" then
        Guardar(z, t.ox + t.uxx * mx + t.uyx * my, t.oy + t.uxy * mx + t.uyy * my, no)
      end
    end
    z.chave = chave
  else
    local lista, i, fim = z.lista, z.i, #z.lista - 1
    while montarAinda > 0 and i <= fim do
      local mx, my = DecodificarCoordenada(lista[i])
      Guardar(z, t.ox + t.uxx * mx + t.uyx * my, t.oy + t.uxy * mx + t.uyy * my, lista[i + 1])
      i = i + 2
      montarAinda = montarAinda - 1
    end
    z.i = i
    if i > fim then z.pronto = true end
  end
  if z.pronto then z.iter, z.estado, z.chave, z.lista = nil, nil, nil, nil end
end

-- fonte: "gm" (GatherMate2) ou "addon" (Dados.lua)
local function Zona(fonte, tipo, mapa, gm, agora)
  local chave = fonte .. tipo .. mapa
  local z = zonas[chave]
  if z and z.pronto and agora - z.criada > VALIDADE_ZONA then z = nil end
  if not z then
    local t = Transformacao(mapa)
    if not t then return nil end
    z = { x = {}, y = {}, no = {}, grade = {}, n = 0, t = t, criada = agora }
    if fonte == "gm" then
      local ok, iter, estado, inicio = pcall(gm.GetNodesForZone, gm, mapa, GM_TIPO[tipo], false)
      if not (ok and type(iter) == "function") then return nil end
      z.gm, z.iter, z.estado, z.chave = gm, iter, estado, inicio
    else
      local porMapa = ns.DadosColeta and ns.DadosColeta[tipo]
      local lista = type(porMapa) == "table" and porMapa[mapa]
      if type(lista) ~= "table" then return nil end
      z.lista, z.i = lista, 1
    end
    zonas[chave] = z
  end
  z.usada = agora
  if not z.pronto then
    MontarUmPouco(z)
    if not z.pronto then incompleta = true end
  end
  return z
end

local function EsquecerZonasVelhas(agora)
  for chave, z in pairs(zonas) do
    if agora - (z.usada or 0) > ESQUECER_ZONA then zonas[chave] = nil end
  end
end

-- Os lugares da zona (GatherMate2 ou incluídos) a até "alcance" de você.
-- Devolve se há dados desta zona.
local function PontosDaZona(fonte, tipo, jogador, alcance, perto, gm)
  local temDados = false
  local agora = GetTime()
  local alcance2 = alcance * alcance
  local px, py = jogador.x, jogador.y
  local cx0, cx1 = Celula(px - alcance), Celula(px + alcance)
  local cy0, cy1 = Celula(py - alcance), Celula(py + alcance)
  for _, mapa in ipairs(MapasDaZona(jogador.mapa)) do
    local z = Zona(fonte, tipo, mapa, gm, agora)
    if z and z.t.c == jogador.continente then
      if z.n > 0 or not z.pronto then temDados = true end
      local x, y, nos, grade = z.x, z.y, z.no, z.grade
      for cx = cx0, cx1 do
        for cy = cy0, cy1 do
          local celula = grade[ChaveDaCelula(cx, cy)]
          if celula then
            for k = 1, #celula do
              local i = celula[k]
              local dx, dy = x[i] - px, y[i] - py
              local d2 = dx * dx + dy * dy
              if d2 <= alcance2 and d2 > 9 then
                perto[#perto + 1] = { x = x[i], y = y[i], d2 = d2, no = nos[i] }
              end
            end
          end
        end
      end
    end
  end
  return temDados
end

-- Pontos do GatherMate2 por perto. Devolve se ele tem dados desta zona.
local function PontosDoGatherMate(gm, tipo, jogador, alcance, perto)
  if not gm.gmdbs[GM_TIPO[tipo]] then return false end
  return PontosDaZona("gm", tipo, jogador, alcance, perto, gm)
end

local function NomeNoGatherMate(gm, tipo, no)
  local ok, nome = pcall(gm.GetNameForNode, gm, GM_TIPO[tipo], no)
  return ok and Texto(nome) or nil
end

local function IconeNoGatherMate(gm, tipo, no)
  local t = type(gm.nodeTextures) == "table" and gm.nodeTextures[GM_TIPO[tipo]]
  return type(t) == "table" and Texto(t[no]) or nil
end

-- Lugares e ícones incluídos no próprio Travel Light (Dados.lua, Media\\Coleta) ----

local MIDIA_COLETA = "Interface\\AddOns\\TravelLight\\Media\\Coleta\\"

local function NoIncluido(no)
  local D = ns.DadosColeta
  return no and D and D.nos and D.nos[no]
end

local function EmPortugues()
  local idioma = GetLocale and Chamar(GetLocale)
  return idioma == "ptBR" or idioma == "ptPT"
end

local function NomeDoNo(no)
  local n = NoIncluido(no)
  if not n then return nil end
  return EmPortugues() and n[2] or n[3]
end

local function IconeDoNo(no)
  local n = NoIncluido(no)
  return n and (MIDIA_COLETA .. n[4]) or nil
end

-- Nome (da erva colhida, por exemplo) → nó incluído, para dar ícone aos lugares aprendidos.
local porNome
local function NoPeloNome(tipo, nome)
  if not nome then return nil end
  if not porNome then
    porNome = {}
    for no, n in pairs((ns.DadosColeta and ns.DadosColeta.nos) or {}) do
      porNome[n[1] .. "|" .. n[2]:lower()] = no
      porNome[n[1] .. "|" .. n[3]:lower()] = no
    end
  end
  return porNome[tipo .. "|" .. nome:lower()]
end

-- Pontos dos dados incluídos por perto. Devolve se há dados desta zona.
local function PontosIncluidos(tipo, jogador, alcance, perto)
  local porMapa = ns.DadosColeta and ns.DadosColeta[tipo]
  if type(porMapa) ~= "table" then return false end
  return PontosDaZona("addon", tipo, jogador, alcance, perto)
end

-- Ícone genérico: o ícone da magia de rastreamento.
local function IconeDaMagia(tipo)
  local magia = (tipo == "erva") and ENCONTRAR_ERVAS or ENCONTRAR_MINERIOS
  if C_Spell and C_Spell.GetSpellTexture then
    local icone = Chamar(C_Spell.GetSpellTexture, magia)
    if not Segredo(icone) and icone then return icone end
  end
end

-- De onde vêm os lugares desta zona: GatherMate2 (se instalado e com dados),
-- os dados incluídos no Travel Light ou, sem nenhum dos dois, os que você colheu.
local function PontosPorPerto(tipo, jogador, alcance, gm, proprios)
  local alcance2 = alcance * alcance
  local perto = {}
  if gm and PontosDoGatherMate(gm, tipo, jogador, alcance, perto) then return perto, "gm" end
  perto = {}
  if PontosIncluidos(tipo, jogador, alcance, perto) then return perto, "addon" end
  perto = {}
  for _, p in ipairs(proprios or {}) do
    if p.t == tipo then
      local dx, dy = p.x - jogador.x, p.y - jogador.y
      local d2 = dx * dx + dy * dy
      if d2 <= alcance2 and d2 > 9 then
        perto[#perto + 1] = { x = p.x, y = p.y, d2 = d2, p = p, no = NoPeloNome(tipo, p.n) }
      end
    end
  end
  return perto, "proprios"
end

local function PorDistancia(a, b) return a.d2 < b.d2 end
local TIPOS_COLETA = { "erva", "minerio" }

local function Coletas(db, jogador, _, AdicionarMundo)
  EsquecerZonasVelhas(GetTime())
  montarAinda = MONTAR_POR_QUADRO
  if not db.bussolaColetas then return end
  local ativo = Rastreando()
  if not (ativo.erva or ativo.minerio) then return end

  local alcance = tonumber(db.bussolaAlcance) or 150
  local gm = GatherMate()
  local banco = Banco()
  local proprios = banco and banco[jogador.continente]

  for _, tipo in ipairs(TIPOS_COLETA) do
    if ativo[tipo] then
      local perto, fonte = PontosPorPerto(tipo, jogador, alcance, gm, proprios)
      table.sort(perto, PorDistancia)
      for i = 1, math.min(#perto, MAX_POR_TIPO) do
        local ponto = perto[i]
        local alvo = {
          alcance = alcance,
          apagado = Recente(tipo, jogador.continente, ponto.x, ponto.y, ponto.p),
        }
        -- ícone: o incluído no Travel Light; senão o do GatherMate2; senão o do item colhido / da magia
        alvo.textura = IconeDoNo(ponto.no) or (fonte == "gm" and IconeNoGatherMate(gm, tipo, ponto.no)) or nil
        alvo.nome = NomeDoNo(ponto.no) or (fonte == "gm" and NomeNoGatherMate(gm, tipo, ponto.no))
          or (ponto.p and ponto.p.n)
        if not alvo.textura then
          alvo.textura = (ponto.p and ponto.p.i) or IconeDaMagia(tipo)
          alvo.redondo = alvo.textura ~= nil
        end
        AdicionarMundo(tipo, ponto.x, ponto.y, alvo)
      end
    end
  end
end

-- Quantos lugares a zona atual tem, e de onde (para as opções e /tl bussola teste).
local function ContarZona(fonte, tipo, jogador, gm)
  local n = 0
  for _, mapa in ipairs(MapasDaZona(jogador.mapa)) do
    if fonte == "gm" then
      local ok, iter, estado, inicio = pcall(gm.GetNodesForZone, gm, mapa, GM_TIPO[tipo], false)
      if ok and type(iter) == "function" then
        for _ in iter, estado, inicio do n = n + 1 end
      end
    else
      local lista = ns.DadosColeta and ns.DadosColeta[tipo] and ns.DadosColeta[tipo][mapa]
      if lista then n = n + math.floor(#lista / 2) end
    end
  end
  return n
end

function ns.BussolaColetaZona()
  local jogador = Jogador()
  if not jogador then return nil end
  local gm = GatherMate()
  if gm then
    local e, m = ContarZona("gm", "erva", jogador, gm), ContarZona("gm", "minerio", jogador, gm)
    if e + m > 0 then return "GatherMate2", e, m end
  end
  return "Travel Light", ContarZona("addon", "erva", jogador), ContarZona("addon", "minerio", jogador)
end

---------------------------------------------------------------------------
-- Tesouros, raros e eventos (os pontos especiais do minimapa)
---------------------------------------------------------------------------

local function Raros(db, jogador, Adicionar)
  if not db.bussolaRaros or not (C_VignetteInfo and C_VignetteInfo.GetVignettes) then return end
  local lista = Chamar(C_VignetteInfo.GetVignettes)
  if type(lista) ~= "table" then return end
  local n = 0
  for _, guid in ipairs(lista) do
    local info = Chamar(C_VignetteInfo.GetVignetteInfo, guid)
    if type(info) == "table" and Sim(info.onMinimap) and not Sim(info.isDead) then
      local x, y = XY(Chamar(C_VignetteInfo.GetVignettePosition, guid, jogador.mapa))
      if x and y then
        Adicionar("raro", jogador.mapa, x, y, { nome = Texto(info.name), atlas = Texto(info.atlasName) })
        n = n + 1
        if n >= MAX_RAROS then return end
      end
    end
  end
end

---------------------------------------------------------------------------
-- Mestre de voo mais próximo
---------------------------------------------------------------------------

local function Encurtar(nome)
  if not nome then return nil end
  return (nome:match("^([^,]+)")) or nome
end

local function Voo(db, jogador, _, AdicionarMundo)
  if not db.bussolaVoo or not (C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap) then return end
  local faccao = Texto(Chamar(UnitFactionGroup, "player"))
  local minha = (faccao == "Horde" and 1) or (faccao == "Alliance" and 2) or nil
  local melhor
  for _, mapa in ipairs(MapasAcima(jogador.mapa)) do
    local nos = Chamar(C_TaxiMap.GetTaxiNodesForMap, mapa)
    if type(nos) == "table" and #nos > 0 then
      for _, no in ipairs(nos) do
        local f = Numero(no.faction)
        if (not f or f == 0 or f == minha) and not Sim(no.isMapLayerTransition) then
          local x, y = XY(no.position)
          local continente, wx, wy = U.PosicaoNoMundo(mapa, x, y)
          if continente and continente == jogador.continente then
            local dx, dy = wx - jogador.x, wy - jogador.y
            local d2 = dx * dx + dy * dy
            if not melhor or d2 < melhor.d2 then
              melhor = { d2 = d2, wx = wx, wy = wy, nome = Encurtar(Texto(no.name)), atlas = Texto(no.atlasName) }
            end
          end
        end
      end
      break   -- o primeiro mapa (subindo) que tem pontos de voo é a zona
    end
  end
  if melhor then
    AdicionarMundo("voo", melhor.wx, melhor.wy, { nome = melhor.nome, atlas = "FlightMaster", atlasReserva = melhor.atlas })
  end
end

---------------------------------------------------------------------------
-- Estalagem mais próxima
---------------------------------------------------------------------------

local ICONE_ESTALAGEM = "Interface\\Minimap\\Tracking\\Innkeeper"   -- a pedra de regresso do minimapa
local ICONE_FALA_ESTALAGEM = 132052   -- "Faça desta estalagem o seu lar" (BinderGossipIcon)
local RAIO_ESTALAGEM = 20             -- jardas: mais perto que isso é o mesmo estalajadeiro

local function MeuLado()
  local f = Texto(Chamar(UnitFactionGroup, "player"))
  return (f == "Alliance" and "A") or (f == "Horde" and "H") or nil
end

local function EstalagensAprendidas()
  local db = DB()
  if not db then return nil end
  if type(db.estalagens) ~= "table" then db.estalagens = {} end
  return db.estalagens
end

local function EstalagensDoAddon()
  return ns.DadosColeta and ns.DadosColeta.estalagens or {}
end

-- Passa por todas as estalagens conhecidas do continente que atendem você:
-- fn(x, y) para as do addon e as aprendidas.
local function CadaEstalagem(continente, lado, fn)
  for _, e in ipairs(EstalagensDoAddon()) do
    if e[1] == continente and (e[4] == "N" or not lado or e[4] == lado) then fn(e[2], e[3]) end
  end
  local banco = EstalagensAprendidas()
  for _, e in ipairs(banco and banco[continente] or {}) do
    if type(e) == "table" and Numero(e.x) and Numero(e.y) then
      local l = e.l
      if not lado or type(l) ~= "table" or l[lado] or l.N then fn(e.x, e.y) end
    end
  end
end

local function Estalagem(db, jogador, _, AdicionarMundo)
  if not db.bussolaEstalagem then return end
  local melhor
  CadaEstalagem(jogador.continente, MeuLado(), function(x, y)
    local dx, dy = x - jogador.x, y - jogador.y
    local d2 = dx * dx + dy * dy
    if not melhor or d2 < melhor.d2 then melhor = { d2 = d2, x = x, y = y } end
  end)
  if melhor then
    AdicionarMundo("estalagem", melhor.x, melhor.y, { nome = L["Inn"], textura = ICONE_ESTALAGEM })
  end
end

-- Aprende estalagens que não estão nos dados (ex.: lugares novos do Forever).
local idsConhecidos
local function IdDoNPC()
  local guid = Texto(Chamar(UnitGUID, "npc"))
  local id = guid and guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)")
  return id and tonumber(id)
end

local function EhEstalajadeiro(id)
  if not idsConhecidos then
    idsConhecidos = {}
    for _, e in ipairs(EstalagensDoAddon()) do idsConhecidos[e[5]] = true end
  end
  if id and idsConhecidos[id] then return true end
  local nome = Texto(Chamar(UnitName, "npc"))
  if nome and (nome:find("^Innkeeper ") or nome:find("^Estalajadeir")) then return true end
  if C_GossipInfo and C_GossipInfo.GetOptions then
    local opcoes = Chamar(C_GossipInfo.GetOptions)
    for _, o in ipairs(type(opcoes) == "table" and opcoes or {}) do
      if type(o) == "table" and Numero(o.icon) == ICONE_FALA_ESTALAGEM then return true end
    end
  end
  return false
end

local function AoFalarComNPC()
  local emInstancia = Chamar(IsInInstance)
  if not Segredo(emInstancia) and emInstancia then return end
  if not EhEstalajadeiro(IdDoNPC()) then return end
  local jogador = Jogador()
  if not jogador then return end
  local perto = false
  for _, e in ipairs(EstalagensDoAddon()) do
    if e[1] == jogador.continente then
      local dx, dy = e[2] - jogador.x, e[3] - jogador.y
      if dx * dx + dy * dy <= RAIO_ESTALAGEM * RAIO_ESTALAGEM then perto = true break end
    end
  end
  if perto then return end   -- já vem com o addon
  local banco = EstalagensAprendidas()
  if not banco then return end
  local lista = banco[jogador.continente]
  if type(lista) ~= "table" then
    lista = {}
    banco[jogador.continente] = lista
  end
  local lado = MeuLado() or "N"
  local nome = Texto(Chamar(UnitName, "npc"))
  for _, e in ipairs(lista) do
    local dx, dy = e.x - jogador.x, e.y - jogador.y
    if dx * dx + dy * dy <= RAIO_ESTALAGEM * RAIO_ESTALAGEM then
      if type(e.l) ~= "table" then e.l = {} end
      e.l[lado] = true
      e.n = nome or e.n
      return
    end
  end
  lista[#lista + 1] = { x = Arredondar(jogador.x), y = Arredondar(jogador.y), n = nome, l = { [lado] = true } }
  ns.BussolaFontesMudaram()
end

function ns.BussolaEstalagensResumo()
  local jogador = Jogador()
  local doAddon, aprendidas = 0, 0
  for _, e in ipairs(EstalagensDoAddon()) do
    if jogador and e[1] == jogador.continente then doAddon = doAddon + 1 end
  end
  local banco = EstalagensAprendidas()
  for _, lista in pairs(banco or {}) do
    if type(lista) == "table" then aprendidas = aprendidas + #lista end
  end
  return doAddon, aprendidas
end

---------------------------------------------------------------------------
-- Serviços por perto
---------------------------------------------------------------------------

local TRACKING = "Interface\\Minimap\\Tracking\\"
local SERVICOS = {
  { tipo = "reparo", chave = "bussolaReparo", nome = L["Repair"], textura = TRACKING .. "Repair" },
  { tipo = "correio", chave = "bussolaCorreio", nome = L["Mailbox"], textura = TRACKING .. "Mailbox", raio = 8 },
  { tipo = "banco", chave = "bussolaBanco", nome = L["Bank"], textura = TRACKING .. "Banker" },
  { tipo = "leilao", chave = "bussolaLeilao", nome = L["Auction House"], textura = TRACKING .. "Auctioneer" },
  { tipo = "classe", chave = "bussolaClasse", textura = TRACKING .. "Class" },
  { tipo = "profissao", chave = "bussolaProfissao", textura = TRACKING .. "Profession" },
  { tipo = "estabulo", chave = "bussolaEstabulo", nome = L["Stable master"], textura = TRACKING .. "StableMaster" },
}
local SERVICO = {}
for _, s in ipairs(SERVICOS) do SERVICO[s.tipo] = s end
ns.BussolaServicos = SERVICOS

-- Profissões secundárias: cada uma liga e desliga (o treinador aparece mesmo antes de aprender).
local SECUNDARIAS = {
  { chave = "bussolaCulinaria", linha = 185, nome = L["Cooking"] },
  { chave = "bussolaPesca", linha = 356, nome = L["Fishing"] },
  { chave = "bussolaSocorros", linha = 129, nome = L["First Aid"] },
}
ns.BussolaSecundarias = SECUNDARIAS
local RAIO_SERVICO = 25          -- jardas: mais perto que isso é o mesmo lugar
local GASTO = 0.5                -- reparo "gasto": alguma peça com metade da durabilidade ou menos

local function ServicosDoAddon(tipo)
  local d = ns.DadosColeta and ns.DadosColeta.servicos
  return d and d[tipo] or {}
end

local function ServicosAprendidos()
  local db = DB()
  if not db then return nil end
  if type(db.servicosAprendidos) ~= "table" then db.servicosAprendidos = {} end
  return db.servicosAprendidos
end

local function MinhaClasse()
  local ok, nome, _, id = pcall(UnitClass, "player")
  if not ok then return nil end
  return Numero(id), Texto(nome)
end

-- As suas profissões principais: { [linha de perícia] = nome }
local function MinhasProfissoes()
  local t = {}
  if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return t end
  local ok, p1, p2 = pcall(GetProfessions)
  if not ok then return t end
  for _, i in ipairs({ p1 or false, p2 or false }) do
    if i then
      local ok2, nome, _, _, _, _, _, linha = pcall(GetProfessionInfo, i)
      linha = ok2 and Numero(linha)
      if linha then t[linha] = Texto(nome) or "?" end
    end
  end
  return t
end

-- A peça mais gasta do equipamento (0 a 1; 1 sem nada gasto).
local function Durabilidade()
  if type(GetInventoryItemDurability) ~= "function" then return 1 end
  local menor = 1
  for slot = 1, 18 do
    local ok, atual, maximo = pcall(GetInventoryItemDurability, slot)
    atual, maximo = ok and Numero(atual), ok and Numero(maximo)
    if atual and maximo and maximo > 0 then menor = math.min(menor, atual / maximo) end
  end
  return menor
end
ns.BussolaDurabilidade = Durabilidade

-- Os do addon separados por continente uma vez (os dados não mudam).
local function ServicosDoContinente(tipo, continente)
  local porTipo = servicosPorContinente[tipo]
  if not porTipo then
    porTipo = {}
    servicosPorContinente[tipo] = porTipo
  end
  local lista = porTipo[continente]
  if not lista then
    lista = {}
    for _, e in ipairs(ServicosDoAddon(tipo)) do
      if e[1] == continente then lista[#lista + 1] = e end
    end
    porTipo[continente] = lista
  end
  return lista
end

local function DaClasse(e, id) return (e[6] or e.c) == id end
local function DaProfissao(e, linha) return (e[6] or e.p) == linha end

-- O mais próximo de um serviço (do addon e aprendidos), do seu lado ou neutro.
-- filtro(e, valor): só os que servem (classe, profissão).
local function MaisPerto(tipo, jogador, lado, limite2, filtro, valor)
  local px, py = jogador.x, jogador.y
  local melhor, mx, my
  for _, e in ipairs(ServicosDoContinente(tipo, jogador.continente)) do
    local l = e[4]
    if (l == nil or l == "N" or not lado or l == lado) and (not filtro or filtro(e, valor)) then
      local dx, dy = e[2] - px, e[3] - py
      local d2 = dx * dx + dy * dy
      if (not limite2 or d2 <= limite2) and (not melhor or d2 < melhor) then melhor, mx, my = d2, e[2], e[3] end
    end
  end
  local banco = ServicosAprendidos()
  local lista = banco and type(banco[tipo]) == "table" and banco[tipo][jogador.continente]
  if type(lista) == "table" then
    for _, e in ipairs(lista) do
      if type(e) == "table" and Numero(e.x) and Numero(e.y) then
        local l = e.l
        if (not lado or type(l) ~= "table" or l[lado] or l.N) and (not filtro or filtro(e, valor)) then
          local dx, dy = e.x - px, e.y - py
          local d2 = dx * dx + dy * dy
          if (not limite2 or d2 <= limite2) and (not melhor or d2 < melhor) then melhor, mx, my = d2, e.x, e.y end
        end
      end
    end
  end
  if melhor then return { d2 = melhor, x = mx, y = my } end
end

local function Servicos(db, jogador, _, AdicionarMundo)
  local lado = MeuLado()
  local raio = Numero(db.bussolaServicosRaio) or 600
  local limite2 = raio * raio
  local function Por(tipo, nome, limite, filtro, valor)
    local m = MaisPerto(tipo, jogador, lado, limite, filtro, valor)
    if m then AdicionarMundo(tipo, m.x, m.y, { nome = nome, textura = SERVICO[tipo].textura }) end
  end
  -- reparo: "gasto" procura o mais próximo, esteja onde estiver
  if db.bussolaReparo == "sempre" then
    Por("reparo", L["Repair"], limite2)
  elseif db.bussolaReparo == "gasto" and Durabilidade() <= GASTO then
    Por("reparo", L["Repair"], nil)
  end
  if db.bussolaCorreio then Por("correio", L["Mailbox"], limite2) end
  if db.bussolaBanco then Por("banco", L["Bank"], limite2) end
  if db.bussolaLeilao then Por("leilao", L["Auction House"], limite2) end
  if db.bussolaClasse then
    local id, nome = MinhaClasse()
    if id then Por("classe", string.format(L["%s trainer"], nome or "?"), limite2, DaClasse, id) end
  end
  if db.bussolaProfissao then
    for linha, nome in pairs(MinhasProfissoes()) do
      Por("profissao", string.format(L["%s trainer"], nome), limite2, DaProfissao, linha)
    end
  end
  for _, sec in ipairs(SECUNDARIAS) do
    if db[sec.chave] then
      Por("profissao", string.format(L["%s trainer"], sec.nome), limite2, DaProfissao, sec.linha)
    end
  end
  if db.bussolaEstabulo then
    local ok, _, classe = pcall(UnitClass, "player")
    if ok and Texto(classe) == "HUNTER" then Por("estabulo", L["Stable master"], limite2) end
  end
end

-- Aprende os lugares que não estão nos dados (onde você estava ao usar o serviço).
local function Aprender(tipo, extra)
  local emInstancia = Chamar(IsInInstance)
  if not Segredo(emInstancia) and emInstancia then return end
  local jogador = Jogador()
  if not jogador then return end
  local raio = (SERVICO[tipo] and SERVICO[tipo].raio) or RAIO_SERVICO
  local r2 = raio * raio
  local lado = MeuLado() or "N"
  local ja = false
  for _, e in ipairs(ServicosDoAddon(tipo)) do
    if e[1] == jogador.continente then
      local dx, dy = e[2] - jogador.x, e[3] - jogador.y
      if dx * dx + dy * dy <= r2 then ja = true break end
    end
  end
  if ja then return end
  local banco = ServicosAprendidos()
  if not banco then return end
  banco[tipo] = type(banco[tipo]) == "table" and banco[tipo] or {}
  local lista = banco[tipo][jogador.continente]
  if type(lista) ~= "table" then
    lista = {}
    banco[tipo][jogador.continente] = lista
  end
  for _, e in ipairs(lista) do
    local dx, dy = e.x - jogador.x, e.y - jogador.y
    if dx * dx + dy * dy <= r2 then
      if type(e.l) ~= "table" then e.l = {} end
      e.l[lado] = true
      return
    end
  end
  local novo = { x = Arredondar(jogador.x), y = Arredondar(jogador.y), l = { [lado] = true } }
  for k, v in pairs(extra or {}) do novo[k] = v end
  lista[#lista + 1] = novo
  ns.BussolaFontesMudaram()
end

local function AprenderTreinador()
  local tradeskill = Chamar(IsTradeskillTrainer)
  if Segredo(tradeskill) or tradeskill then return end   -- (profissão: o jogo não diz qual de um jeito simples)
  local id = MinhaClasse()
  if id then Aprender("classe", { c = id }) end
end

local function AoUsarServico(evento, tipoInteracao)
  if evento == "MERCHANT_SHOW" then
    local conserta = Chamar(CanMerchantRepair)
    if not Segredo(conserta) and conserta then Aprender("reparo") end
  elseif evento == "BANKFRAME_OPENED" then
    Aprender("banco")
  elseif evento == "AUCTION_HOUSE_SHOW" then
    Aprender("leilao")
  elseif evento == "MAIL_SHOW" then
    Aprender("correio")
  elseif evento == "PET_STABLE_SHOW" then
    Aprender("estabulo")
  elseif evento == "TRAINER_SHOW" then
    AprenderTreinador()
  elseif evento == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
    local T = Enum and Enum.PlayerInteractionType
    if not T or Segredo(tipoInteracao) then return end
    if tipoInteracao == T.Merchant then AoUsarServico("MERCHANT_SHOW")
    elseif tipoInteracao == T.Banker then Aprender("banco")
    elseif tipoInteracao == T.Auctioneer then Aprender("leilao")
    elseif tipoInteracao == T.MailInfo then Aprender("correio")
    elseif tipoInteracao == T.StableMaster then Aprender("estabulo")
    elseif tipoInteracao == T.Trainer then AprenderTreinador()
    end
  end
end

function ns.BussolaServicosResumo()
  local jogador = Jogador()
  local doAddon, aprendidos = 0, 0
  for _, s in ipairs(SERVICOS) do
    for _, e in ipairs(ServicosDoAddon(s.tipo)) do
      if jogador and e[1] == jogador.continente then doAddon = doAddon + 1 end
    end
  end
  for _, porContinente in pairs(ServicosAprendidos() or {}) do
    for _, lista in pairs(type(porContinente) == "table" and porContinente or {}) do
      if type(lista) == "table" then aprendidos = aprendidos + #lista end
    end
  end
  return doAddon, aprendidos
end

---------------------------------------------------------------------------
-- Grupo
---------------------------------------------------------------------------

local function CorDaClasse(classe)
  classe = Texto(classe)
  if not classe then return nil end
  local c = C_ClassColor and C_ClassColor.GetClassColor and Chamar(C_ClassColor.GetClassColor, classe)
  if type(c) ~= "table" then c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classe] end
  if type(c) == "table" and Numero(c.r) then return { c.r, c.g, c.b } end
end

-- Ícone da classe: atlas do jogo, ou o recorte da textura clássica de classes.
local TEXTURA_CLASSES = "Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES"
local function IconeDaClasse(alvo, classe)
  classe = Texto(classe)
  if not classe then return alvo end
  local minusculo = classe:lower()
  alvo.anel = true      -- redondo, num aro (como os bônus no FlareUI), um pouco menor
  alvo.atlas = "classicon-" .. minusculo
  alvo.atlasReserva = "groupfinder-icon-class-" .. minusculo
  local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classe]
  if type(c) == "table" and Numero(c[1]) then
    alvo.textura, alvo.coords = TEXTURA_CLASSES, { c[1], c[2], c[3], c[4] }
  end
  return alvo
end

local function Grupo(db, jogador, Adicionar)
  if not db.bussolaGrupo or not (C_Map and C_Map.GetPlayerMapPosition) then return end
  for i = 1, 4 do
    local unidade = "party" .. i
    local existe = Chamar(UnitExists, unidade)
    if not Segredo(existe) and existe then
      for _, mapa in ipairs(MapasAcima(jogador.mapa)) do
        local x, y = XY(Chamar(C_Map.GetPlayerMapPosition, mapa, unidade))
        if x and y then
          local _, classe = Chamar(UnitClass, unidade)
          Adicionar("grupo", mapa, x, y, IconeDaClasse({ nome = Texto(Chamar(UnitName, unidade)), cor = CorDaClasse(classe) }, classe))
          break
        end
      end
    end
  end
end

-- Ordem: o corpo logo depois da missão e do alfinete; depois os ícones.
-- (as que só dependem de onde você está são lembradas: veja Lembrada)
table.insert(ns.BussolaFontes, Corpo)
table.insert(ns.BussolaFontes, Grupo)
table.insert(ns.BussolaFontes, Lembrada(Voo, 15, 30))
table.insert(ns.BussolaFontes, Lembrada(Estalagem, 15, 30))
table.insert(ns.BussolaFontes, Lembrada(Servicos, 15, 10))
table.insert(ns.BussolaFontes, Raros)
table.insert(ns.BussolaFontes, Lembrada(Coletas, 8, 5))

local eventos = CreateFrame("Frame")
for _, evento in ipairs({ "LOOT_READY", "LOOT_OPENED", "GOSSIP_SHOW", "MERCHANT_SHOW", "BANKFRAME_OPENED",
    "AUCTION_HOUSE_SHOW", "MAIL_SHOW", "PET_STABLE_SHOW", "TRAINER_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW",
    "UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED", "SKILL_LINES_CHANGED", "MINIMAP_UPDATE_TRACKING" }) do
  pcall(eventos.RegisterEvent, eventos, evento)
end
-- O que muda o resultado das fontes lembradas (reparo pelo desgaste, treinadores
-- das profissões, rastreamento de ervas e minérios).
local MUDAM_FONTES = { UPDATE_INVENTORY_DURABILITY = true, PLAYER_EQUIPMENT_CHANGED = true,
  SKILL_LINES_CHANGED = true, MINIMAP_UPDATE_TRACKING = true }
eventos:SetScript("OnEvent", function(_, evento, arg1)
  if MUDAM_FONTES[evento] then
    ns.BussolaFontesMudaram()
  elseif evento == "GOSSIP_SHOW" then
    pcall(AoFalarComNPC)
  elseif evento ~= "LOOT_READY" and evento ~= "LOOT_OPENED" then
    pcall(AoUsarServico, evento, arg1)
  else
    pcall(AoSaquear)
  end
end)

---------------------------------------------------------------------------
-- Usado pelas opções e por /tl bussola teste
---------------------------------------------------------------------------

function ns.BussolaColetasResumo()
  local banco = Banco()
  local ervas, minerios = 0, 0
  for _, lista in pairs(banco or {}) do
    if type(lista) == "table" then
      for _, p in ipairs(lista) do
        if p.t == "erva" then ervas = ervas + 1 elseif p.t == "minerio" then minerios = minerios + 1 end
      end
    end
  end
  return ervas, minerios
end

function ns.BussolaEsquecerColetas()
  local db = DB()
  if db then db.coletas = {} end
  ns.BussolaFontesMudaram()
end

function ns.BussolaDiagnostico()
  local linhas = {}
  local function Linha(nome, ok, detalhe)
    linhas[#linhas + 1] = (ok and ("|cff66ff66" .. L["ok"] .. "|r ") or ("|cffff6666" .. L["no"] .. "|r "))
      .. nome .. (detalhe and (": " .. detalhe) or "")
  end
  local jogador = Jogador()
  Linha(L["character position"], jogador ~= nil,
    jogador and string.format(L["map %s"], jogador.mapa) or L["unavailable here"])
  Linha(L["corpse"], C_DeathInfo and C_DeathInfo.GetCorpseMapPosition and true or false)

  if C_VignetteInfo and C_VignetteInfo.GetVignettes then
    local lista = Chamar(C_VignetteInfo.GetVignettes)
    local total, perto = 0, 0
    for _, guid in ipairs(type(lista) == "table" and lista or {}) do
      total = total + 1
      local info = Chamar(C_VignetteInfo.GetVignetteInfo, guid)
      if type(info) == "table" and Sim(info.onMinimap) then perto = perto + 1 end
    end
    Linha(L["treasures and rares"], true, string.format(L["%d in the zone, %d nearby"], total, perto))
  else
    Linha(L["treasures and rares"], false)
  end

  if C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap and jogador then
    local achados = 0
    for _, mapa in ipairs(MapasAcima(jogador.mapa)) do
      local nos = Chamar(C_TaxiMap.GetTaxiNodesForMap, mapa)
      if type(nos) == "table" and #nos > 0 then achados = #nos break end
    end
    Linha(L["flight masters"], true, string.format(L["%d in the zone"], achados))
  else
    Linha(L["flight masters"], C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap and true or false)
  end

  local doAddon, aprendidas = ns.BussolaEstalagensResumo()
  Linha(L["inns"], true, string.format(L["%d known on this continent, %d learned by you"], doAddon, aprendidas))

  local ativo, sabe = Rastreando()
  Linha(L["minimap tracking"], sabe,
    string.format(L["herbs %s, ores %s"], ativo.erva and L["on"] or L["off"], ativo.minerio and L["on"] or L["off"]))
  local fonte, zErvas, zMinerios = ns.BussolaColetaZona()
  if fonte then
    Linha(L["herb and ore spots in this zone"], zErvas + zMinerios > 0,
      string.format(L["%d herbs and %d ores (%s data)"], zErvas, zMinerios, fonte))
  end
  Linha(L["GatherMate2 (optional)"], true,
    GatherMate() and L["installed"] or L["not installed — not needed"])
  local ervas, minerios = ns.BussolaColetasResumo()
  Linha(L["gathering spots learned"], true,
    string.format(L["%d for herbs, %d for ores"], ervas, minerios))

  local membros, comPosicao = 0, 0
  for i = 1, 4 do
    local unidade = "party" .. i
    local existe = Chamar(UnitExists, unidade)
    if not Segredo(existe) and existe then
      membros = membros + 1
      if jogador and XY(Chamar(C_Map.GetPlayerMapPosition, jogador.mapa, unidade)) then comPosicao = comPosicao + 1 end
    end
  end
  Linha(L["party"], membros == 0 or comPosicao > 0, membros == 0 and L["not in a party right now"]
    or string.format(L["%d of %d with a position"], comPosicao, membros))

  -- O que mais o minimapa rastreia aqui, e o que mais o jogo conta a addons
  -- (para saber o que a bússola ainda poderia mostrar).
  if C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo then
    local total = Numero(Chamar(C_Minimap.GetNumTrackingTypes)) or 0
    local nomes = {}
    for i = 1, total do
      local r = { Chamar(C_Minimap.GetTrackingInfo, i) }
      local nome, ligado, tipo, magia
      if type(r[1]) == "table" then
        nome, ligado, tipo, magia = r[1].name, r[1].active, r[1].type, r[1].spellID
      else
        nome, ligado, tipo, magia = r[1], r[3], r[4], r[6]
      end
      nome, magia = Texto(nome), Numero(magia)
      if nome then
        local extra = (magia and magia > 0) and ("#" .. magia) or Texto(tipo)
        nomes[#nomes + 1] = ((not Segredo(ligado) and ligado) and "|cff66ff66+|r" or "|cff888888-|r") .. nome
          .. (extra and (" |cff888888(" .. extra .. ")|r") or "")
      end
    end
    Linha(L["minimap tracking menu"], total > 0, string.format(L["%d options"], total))
    for i = 1, #nomes, 4 do
      linhas[#linhas + 1] = "      " .. table.concat(nomes, ", ", i, math.min(i + 3, #nomes))
    end
  end
  if jogador then
    local naMapa, temApi = 0, C_QuestLog and C_QuestLog.GetQuestsOnMap and true or false
    for _, mapa in ipairs(MapasAcima(jogador.mapa)) do
      local l = temApi and Chamar(C_QuestLog.GetQuestsOnMap, mapa)
      if type(l) == "table" then naMapa = naMapa + #l end
    end
    Linha(L["quests with a place on this map"], temApi, tostring(naMapa))
    if C_QuestLine and C_QuestLine.GetAvailableQuestLines then
      if C_QuestLine.RequestQuestLinesForMap then Chamar(C_QuestLine.RequestQuestLinesForMap, jogador.mapa) end
      local l = Chamar(C_QuestLine.GetAvailableQuestLines, jogador.mapa)
      Linha(L["quests to pick up on this map"], type(l) == "table", type(l) == "table" and tostring(#l) or nil)
    else
      Linha(L["quests to pick up on this map"], false)
    end
    if C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIForMap then
      local l = Chamar(C_AreaPoiInfo.GetAreaPOIForMap, jogador.mapa)
      Linha(L["points of interest on the map"], type(l) == "table", type(l) == "table" and tostring(#l) or nil)
    else
      Linha(L["points of interest on the map"], false)
    end
    if C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap then
      local l = Chamar(C_EncounterJournal.GetDungeonEntrancesForMap, jogador.mapa)
      Linha(L["dungeon entrances"], type(l) == "table", type(l) == "table" and tostring(#l) or nil)
    else
      Linha(L["dungeon entrances"], false)
    end
    local alvo = Chamar(UnitExists, "target")
    if not Segredo(alvo) and alvo then
      local x = XY(Chamar(C_Map.GetPlayerMapPosition, jogador.mapa, "target"))
      Linha(L["your target's position"], x ~= nil)
    end
  end
  return linhas
end

ns._pontos = { Lembrar = Lembrar, AoSaquear = AoSaquear, Rastreando = Rastreando,
  Zonas = function() return zonas end, Versao = function() return versaoFontes end }

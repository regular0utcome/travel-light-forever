-- Travel Light — bússola.
-- Uma barra discreta no topo da tela com os pontos cardeais e a direção da
-- missão ativa (a que você selecionou no rastreador ou no registro de missões),
-- com a distância. Mostra também o alfinete do mapa, o corpo quando você
-- morre e, em ícones pequenos sobre a linha, ervas e minérios já colhidos,
-- tesouros e raros, o mestre de voo mais próximo e o grupo (Pontos.lua).
--
-- A barra fica fora do UIParent: continua visível com a interface escondida.
-- Some sozinha onde o jogo não informa a direção do personagem (a maioria das
-- masmorras), com Alt+Z, em cinemáticas e nas conversas do DialogueUI.
--
-- Visual: linha dourada com brilho, letras serifadas (N em ouro), missão como
-- um feixe de luz dourado que desce até a linha e o alfinete como um feixe azul.
--
-- Opcionais (desligados por padrão): as outras missões por perto (áreas e
-- entregas), o nome da área embaixo da barra e a interação com o mouse
-- (passar por cima mostra detalhes; clicar numa missão passa a segui-la).
-- /way (e /tl way) põe o alfinete do mapa em coordenadas.
-- A fonte (Marcellus) e os desenhos (brilho, losango, seta, ponto) ficam na
-- pasta Media do próprio addon.

local _, ns = ...
local L = ns.L

local PI, DOIS_PI = math.pi, 2 * math.pi

ns.PADRAO_BUSSOLA = {
  bussola = true,
  bussolaSoEscondida = false,  -- só aparece com a interface escondida
  bussolaLargura = 520,
  bussolaFov = 180,            -- graus mostrados de uma ponta à outra
  bussolaAltura = 18,          -- distância do topo da tela
  bussolaOpacidade = 85,
  bussolaUnidade = "m",        -- m | jd
  bussolaPino = true,          -- alfinete do mapa
  bussolaNome = false,         -- nome da missão acima da barra
  bussolaMarcas = true,        -- risquinhos entre as letras
  bussolaFundo = 0,            -- % da sombra oval atrás da bússola (para céu claro)
  bussolaCentro = true,        -- losango no centro ("para frente")
  bussolaFonte = 13,           -- tamanho de N/L/S/O; o resto acompanha na proporção
  bussolaCorpo = true,         -- corpo quando você morre (feixe vermelho)
  bussolaColetas = true,       -- ervas e minérios já colhidos (com o rastreamento ligado)
  bussolaRaros = true,         -- tesouros, raros e eventos por perto (os do minimapa)
  bussolaVoo = true,           -- mestre de voo mais próximo
  bussolaEstalagem = true,     -- estalagem mais próxima (ícone da pedra de regresso)
  bussolaGrupo = true,         -- membros do grupo
  bussolaAlcance = 150,        -- jardas: até onde mostrar ervas e minérios
  -- serviços por perto (Pontos.lua)
  bussolaReparo = "gasto",     -- reparo: sempre | gasto (equipamento pela metade) | nunca
  bussolaCorreio = true,
  bussolaBanco = true,
  bussolaLeilao = true,
  bussolaClasse = true,        -- treinador da sua classe
  bussolaProfissao = true,     -- treinadores das suas profissões
  bussolaCulinaria = false,    -- treinador de culinária
  bussolaPesca = false,        -- treinador de pesca
  bussolaSocorros = false,     -- treinador de primeiros socorros
  bussolaEstabulo = true,      -- mestre de estábulo (só caçadores)
  bussolaServicosRaio = 600,   -- jardas: até onde mostrar os serviços
  -- 1.25
  bussolaMissoes = false,      -- outras missões por perto (áreas e entregas)
  bussolaArea = false,         -- nome da área embaixo da bússola
  bussolaInteragir = false,    -- passar o mouse mostra detalhes; clicar numa missão passa a segui-la
}

-- Bronze: #CC9957 é o destaque e #D9AD78 o destaque claro (os mesmos tons
-- que o FlareUI usa, mas fixos aqui: a bússola não lê nada de outro addon).
local BRONZE_DESTAQUE = { 0.80, 0.60, 0.34 }
local BRONZE_CLARO = { 0.85, 0.68, 0.47 }
local BRANCO = { 1, 1, 1 }
local AZUL_FEIXE = { 0.55, 0.80, 1 }
local VERMELHO_FEIXE = { 0.95, 0.32, 0.26 }

-- Feixe de luz (alvos principais) ou ícone pequeno sobre a linha.
local FEIXE = { missao = true, pino = true, corpo = true }
local COR_ICONE = {
  erva = { 0.50, 0.92, 0.42 },
  minerio = { 0.80, 0.86, 0.95 },
  raro = { 1, 0.62, 0.30 },
  voo = { 0.98, 0.86, 0.52 },
  estalagem = { 0.62, 0.84, 1 },
  grupo = { 0.85, 0.85, 0.85 },
  reparo = { 0.90, 0.82, 0.70 }, correio = { 0.90, 0.82, 0.70 }, banco = { 0.90, 0.82, 0.70 },
  leilao = { 0.90, 0.82, 0.70 }, classe = { 0.90, 0.82, 0.70 }, profissao = { 0.90, 0.82, 0.70 },
  estabulo = { 0.90, 0.82, 0.70 },
  missaoOutra = { 1, 0.80, 0.38 },
}
local FOCO = 34   -- px do centro: ícones mostram nome e distância quando você olha para eles

-- Tudo o que a bússola desenha vem da própria pasta: não depende de outro addon.
local MIDIA = "Interface\\AddOns\\TravelLight\\Media\\"

local ALTURA = 64
local Y_LINHA = -40             -- linha da bússola (a partir do topo da barra)
local ALTURA_FEIXE = 30         -- feixe de luz dos marcadores, acima da linha

-- Rumos em radianos, contados do norte no sentido anti-horário (como GetPlayerFacing).
local DIRECOES = {
  { L["N"], 0, true }, { L["NW"], PI / 4 }, { L["W"], PI / 2, true }, { L["SW"], 3 * PI / 4 },
  { L["S"], PI, true }, { L["SE"], 5 * PI / 4 }, { L["E"], 3 * PI / 2, true }, { L["NE"], 7 * PI / 4 },
}

---------------------------------------------------------------------------
-- Configuração
---------------------------------------------------------------------------

-- (os padrões que faltarem são preenchidos uma vez, não a cada quadro)
local preenchido
local function DB()
  local db = ns.DB and ns.DB()
  if not db then return nil end
  if preenchido ~= db or db.bussola == nil then
    for k, v in pairs(ns.PADRAO_BUSSOLA) do
      if db[k] == nil then db[k] = v end
    end
    preenchido = db
  end
  return db
end

local Rodar = ns.Rodar or function(_, f, ...) pcall(f, ...) end   -- (protegido e medido: TravelLight.lua)

-- Mede a parte (/tl desempenho), se estiver medindo.
local function Medido(parte, f, ...)
  if ns.medindo and ns.Medido then return ns.Medido(parte, f, ...) end
  return f(...)
end

---------------------------------------------------------------------------
-- Matemática
---------------------------------------------------------------------------

-- Ângulo em (-pi, pi].
local function Normalizar(a)
  a = a % DOIS_PI
  if a > PI then a = a - DOIS_PI end
  return a
end
ns.BussolaNormalizar = Normalizar

-- Coordenadas do mundo: x cresce para o norte, y cresce para o oeste.
local function Rumo(px, py, tx, ty)
  return math.atan2(ty - py, tx - px)
end
ns.BussolaRumo = Rumo

-- Posição horizontal na barra para um rumo (0 = centro; esquerda negativa).
local function PosicaoNaBarra(rumo, olhar, largura, fov)
  local relativo = Normalizar(rumo - olhar)
  return -relativo * (largura / fov), relativo
end
ns.BussolaPosicao = PosicaoNaBarra

local function SuaveBorda(x, metade)
  local t = math.abs(x) / metade
  if t <= 0.6 then return 1 end
  if t >= 1 then return 0 end
  t = (t - 0.6) / 0.4
  return 1 - t * t * (3 - 2 * t)
end

local function FormatarDistancia(jardas, unidade)
  if not jardas then return "" end
  if unidade == "jd" then
    if jardas >= 1000 then
      return string.format(L["%sk yd"], ns.Decimal(math.floor(jardas / 100 + 0.5) / 10))
    end
    return string.format(L["%d yd"], math.floor(jardas + 0.5))
  end
  local metros = jardas * 0.9144
  if metros >= 1000 then
    return (string.format("%.1f km", metros / 1000):gsub("%.", ns.DECIMAL))
  end
  return string.format("%d m", math.floor(metros + 0.5))
end
ns.BussolaDistancia = FormatarDistancia

---------------------------------------------------------------------------
-- Onde está o jogador e para onde ir
---------------------------------------------------------------------------

local function Devolver(ok, ...)
  if ok then return ... end
end
local function Chamar(f, ...)
  if not f then return nil end
  return Devolver(pcall(f, ...))
end

local function Numero(v)
  if v == nil or (issecretvalue and issecretvalue(v)) or type(v) ~= "number" then return nil end
  return v
end

-- true de verdade (um valor secreto nunca conta).
local function Verdade(v)
  if issecretvalue and issecretvalue(v) then return false end
  return v == true
end

local function Texto(v)
  if type(v) ~= "string" or (issecretvalue and issecretvalue(v)) or v == "" then return nil end
  return v
end

local function XY(vetor)
  if type(vetor) ~= "table" then return nil end
  local x, y
  if vetor.GetXY then x, y = Chamar(vetor.GetXY, vetor) else x, y = vetor.x, vetor.y end
  return Numero(x), Numero(y)
end

local function PosicaoNoMundo(mapa, x, y)
  if not (mapa and x and y and C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
  local continente, pos = Chamar(C_Map.GetWorldPosFromMapPos, mapa, CreateVector2D(x, y))
  local wx, wy = XY(pos)
  if not (continente and wx and wy) then return nil end
  return continente, wx, wy
end

local function Jogador()
  local mapa = C_Map and Chamar(C_Map.GetBestMapForUnit, "player")
  if not mapa then return nil end
  local x, y = XY(Chamar(C_Map.GetPlayerMapPosition, mapa, "player"))
  if not (x and y) then return nil end
  local continente, wx, wy = PosicaoNoMundo(mapa, x, y)
  if not continente then return nil end
  return { mapa = mapa, continente = continente, x = wx, y = wy }
end

local function MissaoAtiva()
  local id = C_SuperTrack and Numero(Chamar(C_SuperTrack.GetSuperTrackedQuestID))
  if id and id > 0 then return id, true end
  local total = C_QuestLog and Numero(Chamar(C_QuestLog.GetNumQuestWatches)) or 0
  for i = 1, total do
    local q = Numero(Chamar(C_QuestLog.GetQuestIDForQuestWatchIndex, i))
    if q and q > 0 then return q, false end
  end
end

local function MapasAcima(mapa)
  local lista, n = {}, 0
  while mapa and n < 6 do
    lista[#lista + 1] = mapa
    local info = C_Map and Chamar(C_Map.GetMapInfo, mapa)
    if not info or not info.parentMapID or info.parentMapID == 0 or (info.mapType and info.mapType <= 2) then break end
    mapa = info.parentMapID
    n = n + 1
  end
  return lista
end

-- Mapa e coordenadas do próximo ponto de uma missão.
local function LocalDaMissao(q, mapaJogador)
  if not (q and C_QuestLog) then return nil end
  -- 1) Caminho guiado do jogo (portais, cavernas) no mapa atual.
  local x, y = Chamar(C_QuestLog.GetNextWaypointForMap, q, mapaJogador)
  x, y = Numero(x), Numero(y)
  if x and y then return mapaJogador, x, y end
  -- 2) Área da missão no mapa atual ou nos mapas "pais" (zona, por exemplo).
  for _, mapa in ipairs(MapasAcima(mapaJogador)) do
    local lista = Chamar(C_QuestLog.GetQuestsOnMap, mapa)
    if type(lista) == "table" then
      for _, info in ipairs(lista) do
        if info.questID == q and Numero(info.x) and Numero(info.y) then return mapa, info.x, info.y end
      end
    end
  end
  -- 3) Próximo ponto em outra zona.
  local mapa, wx, wy = Chamar(C_QuestLog.GetNextWaypoint, q)
  mapa, wx, wy = Numero(mapa), Numero(wx), Numero(wy)
  if mapa and wx and wy then return mapa, wx, wy end
end

local function Alfinete()
  if not (C_Map and Chamar(C_Map.HasUserWaypoint)) then return nil end
  local ponto = Chamar(C_Map.GetUserWaypoint)
  if type(ponto) ~= "table" then return nil end
  local x, y = XY(ponto.position)
  if not (ponto.uiMapID and x and y) then return nil end
  return ponto.uiMapID, x, y
end

-- Selos de missão: os mesmos do mapa e do minimapa do jogo (fundo redondo e,
-- por cima, "..." para fazer ou "?" para entregar). A missão seguida usa o fundo
-- de "seguida" do jogo. Cada tipo de missão (campanha, diária...) tem o seu fundo;
-- se o jogo não tiver algum desenho, fica o normal; sem nenhum, o ponto dourado.
local ESTILO_MISSAO = {}   -- id -> prefixo do fundo, "?" da entrega
local function EstiloDaMissao(id)
  local e = ESTILO_MISSAO[id]
  if e then return e[1], e[2] end
  local prefixo, entrega = "UI-QuestPoi", "UI-QuestIcon-TurnIn-Normal"
  local E = Enum and Enum.QuestClassification
  local c = E and C_QuestInfoSystem and C_QuestInfoSystem.GetQuestClassification
    and Numero(Chamar(C_QuestInfoSystem.GetQuestClassification, id))
  if c then
    if c == E.Campaign then prefixo, entrega = "UI-QuestPoiCampaign", "UI-QuestPoiCampaign-QuestBangTurnIn"
    elseif c == E.Calling then prefixo, entrega = "UI-QuestPoiCampaign", "UI-DailyQuestPoiCampaign-QuestBangTurnIn"
    elseif c == E.Recurring then prefixo, entrega = "UI-QuestPoiRecurring", "UI-QuestPoiRecurring-QuestBangTurnIn"
    elseif c == E.Important then prefixo, entrega = "UI-QuestPoiImportant", "UI-QuestPoiImportant-QuestBangTurnIn"
    elseif c == E.Legendary then prefixo, entrega = "UI-QuestPoiLegendary", "UI-QuestPoiLegendary-QuestBangTurnIn"
    elseif c == E.Meta then prefixo, entrega = "UI-QuestPoiWrapper", "UI-QuestPoiWrapper-QuestBangTurnIn"
    end
  end
  ESTILO_MISSAO[id] = { prefixo, entrega }
  return prefixo, entrega
end

-- Fundo e sinal do selo de uma missão (seguida: o fundo "SuperTracked" do jogo).
local function SeloDaMissao(id, pronta, seguida)
  local prefixo, entrega = EstiloDaMissao(id)
  local fundo = prefixo .. "-QuestNumber" .. (seguida and "-SuperTracked" or "")
  local sinal = pronta and entrega or (seguida and "Quest-In-Progress-Icon-Brown" or "Quest-In-Progress-Icon-yellow")
  local normal = "UI-QuestPoi-QuestNumber" .. (seguida and "-SuperTracked" or "")
  return fundo, sinal, normal, pronta and "UI-QuestIcon-TurnIn-Normal" or "Quest-In-Progress-Icon-yellow"
end
ns.BussolaSeloDaMissao = SeloDaMissao

-- O nome dado pelo /way vale enquanto o alfinete estiver no mesmo lugar.
local function NomeDoAlfinete(db, mapa, x, y)
  local salvo = db.bussolaPinoNome
  if type(salvo) ~= "table" or salvo.mapa ~= mapa then return nil end
  if math.abs((salvo.x or -1) - x) > 0.0005 or math.abs((salvo.y or -1) - y) > 0.0005 then return nil end
  return Texto(salvo.nome)
end

-- Rumo e distância de um alvo a partir da posição atual do jogador.
local function Medir(alvo, jogador)
  local dx, dy = alvo.wx - jogador.x, alvo.wy - jogador.y
  alvo.rumo = Rumo(jogador.x, jogador.y, alvo.wx, alvo.wy)
  alvo.distancia = math.sqrt(dx * dx + dy * dy)
end

-- Outras fontes de pontos (Pontos.lua): function(db, jogador, Adicionar, AdicionarMundo)
ns.BussolaFontes = {}
ns.BussolaUtil = {
  Chamar = Chamar, Numero = Numero, XY = XY, PosicaoNoMundo = PosicaoNoMundo,
  MapasAcima = MapasAcima, Jogador = Jogador, Medir = Medir, MissaoAtiva = MissaoAtiva,
}

-- Outras missões do registro com lugar neste mapa: a área de cada uma ou, já
-- cumprida, onde entregar. As mais próximas, como ícones pequenos.
local MAX_MISSOES = 6
local ALCANCE_MISSOES = 1500   -- jardas: o ícone diminui com a distância até aqui
local function PorPerto(a, b) return a.d2 < b.d2 end
local function OutrasMissoes(db, jogador, ativa, AdicionarMundo)
  if not (C_QuestLog and C_QuestLog.GetQuestsOnMap) then return end
  local vistas, lista = {}, {}
  if ativa then vistas[ativa] = true end
  for _, mapa in ipairs(MapasAcima(jogador.mapa)) do
    local naMapa = Chamar(C_QuestLog.GetQuestsOnMap, mapa)
    if type(naMapa) == "table" then
      for _, info in ipairs(naMapa) do
        local q = type(info) == "table" and Numero(info.questID) or nil
        if q and q > 0 and not vistas[q] then
          vistas[q] = true
          local continente, wx, wy = PosicaoNoMundo(mapa, Numero(info.x), Numero(info.y))
          if continente and continente == jogador.continente then
            local dx, dy = wx - jogador.x, wy - jogador.y
            lista[#lista + 1] = { q = q, wx = wx, wy = wy, d2 = dx * dx + dy * dy }
          end
        end
      end
    end
  end
  table.sort(lista, PorPerto)
  for i = 1, math.min(#lista, MAX_MISSOES) do
    local m = lista[i]
    local pronta = Verdade(Chamar(C_QuestLog.ReadyForTurnIn, m.q)) or Verdade(Chamar(C_QuestLog.IsComplete, m.q))
    local fundo, sinal, fundoNormal, sinalNormal = SeloDaMissao(m.q, pronta, false)
    AdicionarMundo("missaoOutra", m.wx, m.wy, {
      id = m.q, pronta = pronta, nome = Texto(Chamar(C_QuestLog.GetTitleForQuestID, m.q)),
      selo = fundo, sinal = sinal, seloReserva = fundoNormal, sinalReserva = sinalNormal,
      atlas = pronta and "QuestTurnin" or nil, alcance = ALCANCE_MISSOES,
    })
  end
end

-- Monta a lista de alvos: { tipo, wx, wy, rumo, distancia, pronta, nome, ... }
local function CalcularAlvos(db, jogador)
  local alvos = {}
  local function AdicionarMundo(tipo, wx, wy, extra)
    local alvo = extra or {}
    alvo.tipo, alvo.wx, alvo.wy = tipo, wx, wy
    Medir(alvo, jogador)
    alvos[#alvos + 1] = alvo
    return alvo
  end
  local function Adicionar(tipo, mapa, x, y, extra)
    local continente, wx, wy = PosicaoNoMundo(mapa, x, y)
    if not continente or continente ~= jogador.continente then return end
    return AdicionarMundo(tipo, wx, wy, extra)
  end

  local q = MissaoAtiva()
  if q then
    local mapa, x, y = LocalDaMissao(q, jogador.mapa)
    if mapa then
      local pronta = Chamar(C_QuestLog.ReadyForTurnIn, q) or Chamar(C_QuestLog.IsComplete, q)
      pronta = pronta and true or false
      local nome = Chamar(C_QuestLog.GetTitleForQuestID, q)
      local fundo, sinal, fundoNormal, sinalNormal = SeloDaMissao(q, pronta, true)
      Adicionar("missao", mapa, x, y, { pronta = pronta, nome = type(nome) == "string" and nome or nil, id = q,
        selo = fundo, sinal = sinal, seloReserva = fundoNormal, sinalReserva = sinalNormal })
    end
  end
  if db.bussolaPino then
    local mapa, x, y = Alfinete()
    if mapa then Adicionar("pino", mapa, x, y, { nome = NomeDoAlfinete(db, mapa, x, y), mx = x, my = y }) end
  end
  if db.bussolaMissoes then
    local ok, erro = pcall(OutrasMissoes, db, jogador, q, AdicionarMundo)
    if not ok and ns.BussolaErro then ns.BussolaErro(erro) end
  end
  for _, fonte in ipairs(ns.BussolaFontes) do
    local ok, erro = pcall(fonte, db, jogador, Adicionar, AdicionarMundo)
    if not ok and ns.BussolaErro then ns.BussolaErro(erro) end
  end
  return alvos, q
end
ns.BussolaCalcular = function()
  local db, jogador = DB(), Jogador()
  if not (db and jogador) then return nil end
  return CalcularAlvos(db, jogador)
end

---------------------------------------------------------------------------
-- Desenho
-- Linha dourada com brilho (como o modelo 2) e marcadores em feixe de luz
-- que desce até a linha (como o modelo 4).
---------------------------------------------------------------------------

local barra, brilho, sombra, linhaMeio, linhaEsq, linhaDir, centro, nomeMissao, camadaNome, nomeArea
local marcas, letras, marcadores, icones = {}, {}, {}, {}
local alvos = {}
local estadoTexto = ""

-- Surgir e sumir com fade (o mesmo da interface): a bússola entra enquanto a
-- interface sai, no mesmo tempo, e sai enquanto ela volta.
local fator = 0                 -- 0 = invisível, 1 = opacidade escolhida
local fade                      -- { de, para, inicio, dur }

local alfaDaBarra
local function AplicarAlfa(db)
  if not barra then return end
  local a = (db.bussolaOpacidade / 100) * fator
  if a ~= alfaDaBarra then
    barra:SetAlpha(a)
    alfaDaBarra = a
  end
end

local function FadePara(para, duracao)
  if fade and fade.para == para then return end
  if not fade and fator == para then return end
  fade = { de = fator, para = para, inicio = GetTime(), dur = math.max(0.01, duracao * math.abs(para - fator)) }
end

local function PassoDoFade()
  if not fade then return end
  local p = (GetTime() - fade.inicio) / fade.dur
  if p >= 1 then
    fator = fade.para
    fade = nil
    return
  end
  p = p * p * (3 - 2 * p)    -- suave no começo e no fim, como o da interface
  fator = fade.de + (fade.para - fade.de) * p
end

-- Mesmo tom, mais aceso: a linha e o feixe são "luz", então ficam um pouco
-- mais vivos que as bordas para não sumirem no céu.
local function Acender(c, f)
  return { math.min(1, c[1] * f), math.min(1, c[2] * f), math.min(1, c[3] * f) }
end

local cores
local function Cores()
  if not cores then
    local destaque, claro = BRONZE_DESTAQUE, BRONZE_CLARO
    local aceso = Acender(destaque, 1.15)
    cores = {
      brilho = destaque,                 -- halo em volta da linha
      linha = Acender(claro, 1.08),      -- o fio da linha
      norte = aceso,                     -- a letra N e o nome da missão
      feixe = aceso,                     -- feixe, seta e distância da missão
    }
  end
  return cores
end

-- Fontes de addon só carregam quando um texto visível pede por elas: até lá
-- o jogo recusa a troca. Então cada texto começa com a fonte
-- do jogo e pede a Marcellus de novo até o jogo aceitar.
local FONTE_BASE = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local FONTE_SERIFADA = ns.SERIFA and (MIDIA .. "Marcellus-Regular.ttf") or FONTE_BASE
local fontesPendentes = setmetatable({}, { __mode = "k" })

local versaoDesenho = 0          -- muda quando algo além da posição pede um novo desenho

local function TentarFonte(fs)
  local ok, aceitou = pcall(fs.SetFont, fs, FONTE_SERIFADA, fs.tamanho, "")
  if ok and aceitou then
    -- Redesenha (texto desenhado antes de a fonte carregar pode ficar em branco).
    pcall(fs.SetFont, fs, FONTE_SERIFADA, fs.tamanho + 1, "")
    pcall(fs.SetFont, fs, FONTE_SERIFADA, fs.tamanho, "")
    fontesPendentes[fs] = nil
    fs.serifada = true
    fs.largura = nil
    versaoDesenho = versaoDesenho + 1
    return true
  end
  fontesPendentes[fs] = true
  return false
end

local function Fonte(fs, tamanho)
  fs.tamanho = tamanho
  fs.largura = nil
  pcall(fs.SetFont, fs, FONTE_BASE, tamanho, "")
  fs:SetShadowColor(0, 0, 0, 0.9)
  fs:SetShadowOffset(1, -1)
  fontesPendentes[fs] = true
end

-- Troca o tamanho mantendo a fonte que o texto já usa.
local function MudarTamanho(fs, tamanho)
  if fs.tamanho == tamanho then return end
  fs.largura = nil
  if fs.serifada then
    fs.tamanho = tamanho
    local ok, aceitou = pcall(fs.SetFont, fs, FONTE_SERIFADA, tamanho, "")
    if ok and aceitou then return end
    fs.serifada = nil
  end
  Fonte(fs, tamanho)
  if fontesPendentes[fs] and fs:IsVisible() and (fs:GetText() or "") ~= "" then TentarFonte(fs) end
end

-- Tamanho das letras grandes (N/L/S/O) e das pequenas (NE, distâncias, nome).
local tamanhoGrande, tamanhoPequeno = 13, 10
local function CalcularTamanhos(db)
  local grande = math.floor((tonumber(db.bussolaFonte) or 13) + 0.5)
  grande = math.max(8, math.min(30, grande))
  tamanhoGrande = grande
  tamanhoPequeno = math.max(7, math.floor(grande * 10 / 13 + 0.5))
end

local function PedirFontes()
  for fs in pairs(fontesPendentes) do
    if fs:IsVisible() and (fs:GetText() or "") ~= "" then TentarFonte(fs) end
  end
end

-- Uma textura da pasta Media, tingida.
local function Midia(tex, arquivo, r, g, b, a)
  tex:SetTexture(MIDIA .. arquivo)
  tex:SetVertexColor(r, g, b, a or 1)
  return true
end

local function Gradiente(tex, orientacao, r, g, b, deA, paraA)
  tex:SetColorTexture(1, 1, 1, 1)
  if tex.SetGradient and CreateColor then
    local ok = pcall(tex.SetGradient, tex, orientacao, CreateColor(r, g, b, deA), CreateColor(r, g, b, paraA))
    if ok then return end
  end
  tex:SetColorTexture(r, g, b, math.max(deA, paraA) * 0.7)
end

---------------------------------------------------------------------------
-- Interação (opção "Passar o mouse e clicar nos marcadores", desligada por
-- padrão): passar o mouse por um marcador mostra uma dica com os detalhes; um
-- clique numa das outras missões passa a seguir aquela missão. O botão direito
-- continua abrindo o menu, e o resto do mouse continua passando para o mundo.
-- A dica fica fora do UIParent, como a bússola: aparece com a interface escondida.
---------------------------------------------------------------------------

local NOME_DO_TIPO = {
  missao = L["Active quest"], missaoOutra = L["Quest"], pino = L["Map pin"], corpo = L["Your corpse"],
  erva = L["Herb"], minerio = L["Ore"], raro = L["Treasure, rare or event"], voo = L["Flight master"],
  grupo = L["Party member"],
}
local LARGURA_DICA = 250
local dica, dicaDono
local interagir = false

local function EsconderDica()
  dicaDono = nil
  if dica then dica:Hide() end
end

local function Objetivos(id, linhas)
  local lista = C_QuestLog and Chamar(C_QuestLog.GetQuestObjectives, id)
  if type(lista) ~= "table" then return end
  for _, o in ipairs(lista) do
    local texto = type(o) == "table" and Texto(o.text)
    if texto then
      local feito = Verdade(o.finished)
      linhas[#linhas + 1] = { "- " .. texto, feito and 0.55 or 0.92, feito and 0.55 or 0.90, feito and 0.55 or 0.86 }
    end
  end
end

local function Coordenadas(x, y)
  local function Um(v) return ns.Decimal(math.floor(v * 1000 + 0.5) / 10) end
  return Um(x) .. "  " .. Um(y)
end

-- Título e linhas da dica de um alvo.
local function ConteudoDaDica(alvo, db)
  local linhas = {}
  local tipo = alvo.tipo
  local titulo = alvo.nome or NOME_DO_TIPO[tipo] or ""
  local sub = NOME_DO_TIPO[tipo]
  if sub and sub ~= titulo then linhas[#linhas + 1] = { sub, 0.85, 0.68, 0.47 } end
  if (tipo == "missao" or tipo == "missaoOutra") and alvo.id then
    if alvo.pronta then
      linhas[#linhas + 1] = { L["Ready to turn in"], 0.45, 0.90, 0.45 }
    else
      Objetivos(alvo.id, linhas)
    end
  elseif tipo == "pino" and alvo.mx and alvo.my then
    linhas[#linhas + 1] = { Coordenadas(alvo.mx, alvo.my), 0.80, 0.80, 0.80 }
  elseif alvo.apagado then
    linhas[#linhas + 1] = { L["Gathered a few minutes ago"], 0.60, 0.60, 0.60 }
  end
  linhas[#linhas + 1] = { FormatarDistancia(alvo.distancia, db.bussolaUnidade), 1, 1, 1 }
  if tipo == "missaoOutra" and alvo.id then
    linhas[#linhas + 1] = { L["Click to follow this quest"], 0.98, 0.78, 0.45 }
  end
  return titulo, linhas
end

local function LinhaDaDica(i)
  local fs = dica.linhas[i]
  if not fs then
    fs = dica:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    dica.linhas[i] = fs
  end
  return fs
end

local function LarguraLivre(fs)
  local f = fs.GetUnboundedStringWidth or fs.GetStringWidth
  local ok, w = pcall(f, fs)
  return ok and type(w) == "number" and w or 0
end

local function MontarDica(db)
  local alvo = dicaDono and dicaDono.alvo
  if not alvo then return false end
  local titulo, linhas = ConteudoDaDica(alvo, db)
  dica.titulo:SetText(titulo)
  local largura = math.max(120, LarguraLivre(dica.titulo))
  for i, l in ipairs(linhas) do
    local fs = LinhaDaDica(i)
    fs:SetWidth(0)
    fs:SetText(l[1])
    fs:SetTextColor(l[2], l[3], l[4])
    largura = math.max(largura, LarguraLivre(fs))
  end
  largura = math.min(largura, LARGURA_DICA)
  local y = -9
  dica.titulo:ClearAllPoints()
  dica.titulo:SetPoint("TOPLEFT", 10, y)
  dica.titulo:SetWidth(largura)
  y = y - (dica.titulo:GetStringHeight() or 14) - 3
  for i, l in ipairs(linhas) do
    local fs = dica.linhas[i]
    fs:ClearAllPoints()
    fs:SetPoint("TOPLEFT", 10, y)
    fs:SetWidth(largura)
    fs:Show()
    y = y - (fs:GetStringHeight() or 12) - 2
  end
  for i = #linhas + 1, #dica.linhas do dica.linhas[i]:Hide() end
  dica:SetSize(largura + 20, -y + 7)
  return true
end

local function AtualizarDica(self, dt)
  self.relogio = (self.relogio or 0) + dt
  if self.relogio < 0.25 then return end
  self.relogio = 0
  local db = DB()
  local dono = dicaDono
  if not (db and dono and interagir and dono:IsVisible() and (not dono.IsMouseOver or dono:IsMouseOver())) then
    EsconderDica()
    return
  end
  if not MontarDica(db) then EsconderDica() end
end

local function CriarDica()
  if dica then return dica end
  dica = CreateFrame("Frame", "TravelLightCompassTip", nil, "BackdropTemplate")   -- sem pai, como a bússola
  dica:SetFrameStrata("TOOLTIP")
  dica:SetClampedToScreen(true)
  dica:EnableMouse(false)
  if dica.SetBackdrop then
    dica:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = MIDIA .. "BordaFina.tga", edgeSize = 8,
      insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    dica:SetBackdropColor(0.055, 0.05, 0.045, 0.95)
    dica:SetBackdropBorderColor(0.65, 0.49, 0.27, 1)
  end
  dica.titulo = dica:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  dica.titulo:SetJustifyH("LEFT")
  dica.titulo:SetTextColor(1, 0.86, 0.60)
  dica.linhas = {}
  dica:Hide()
  dica:SetScript("OnUpdate", function(self, dt) Rodar("bussola", AtualizarDica, self, dt) end)
  return dica
end

local function MostrarDica(m)
  local db = DB()
  if not (db and interagir and m.alvo and barra) then return end
  CriarDica()
  dicaDono = m
  dica:SetScale(barra:GetScale())
  if not MontarDica(db) then return EsconderDica() end
  dica:ClearAllPoints()
  dica:SetPoint("TOP", m, "BOTTOM", 0, -16)
  dica.relogio = 0
  dica:Show()
end

local function SeguirMissao(id)
  if not (id and C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID) then return end
  pcall(C_SuperTrack.SetSuperTrackedQuestID, id)
  EsconderDica()
  if ns.BussolaSujo then ns.BussolaSujo() end
end

-- Liga ou desliga o mouse num marcador, conforme a opção.
local function Interativo(m)
  if m.interativo == interagir then return end
  m.interativo = interagir
  if interagir then
    if m.EnableMouseMotion and m.EnableMouseClicks then
      m:EnableMouseMotion(true)
      m:EnableMouseClicks(true)
    else
      m:EnableMouse(true)
    end
    -- o botão direito segue para a barra (menu); o do meio e os laterais, para o mundo
    if m.SetPassThroughButtons then pcall(m.SetPassThroughButtons, m, "RightButton", "MiddleButton", "Button4", "Button5") end
  else
    m:EnableMouse(false)
    if dicaDono == m then EsconderDica() end
  end
end

local function PrepararMouse(m)
  m:SetScript("OnEnter", function(self) Rodar("bussola", MostrarDica, self) end)
  m:SetScript("OnLeave", function(self) if dicaDono == self then EsconderDica() end end)
  m:SetScript("OnMouseUp", function(self, botao)
    if botao == "RightButton" then
      if ns.BussolaMenu then ns.BussolaMenu() end
    elseif botao == "LeftButton" and interagir and self.alvo and self.alvo.tipo == "missaoOutra" then
      SeguirMissao(self.alvo.id)
    end
  end)
  m:EnableMouse(false)
  m.interativo = false
  Interativo(m)
end

local function NovoMarcador()
  local m = CreateFrame("Frame", nil, barra)
  m:SetSize(20, 20)
  -- feixe: transparente no alto, forte embaixo
  m.feixe = m:CreateTexture(nil, "ARTWORK")
  m.feixe:SetSize(2, ALTURA_FEIXE)
  m.feixe:SetPoint("BOTTOM", m, "CENTER", 0, 0)
  m.halo = m:CreateTexture(nil, "BACKGROUND")
  m.halo:SetSize(12, ALTURA_FEIXE + 6)
  m.halo:SetPoint("CENTER", m, "CENTER", 0, ALTURA_FEIXE / 2 - 1)
  m.seta = m:CreateTexture(nil, "OVERLAY")
  m.seta:SetSize(11, 11)
  m.seta:SetPoint("CENTER", m, "CENTER", 0, -4)
  -- missão seguida: o selo do jogo, maior, na base do feixe (no lugar da seta)
  m.selo = m:CreateTexture(nil, "OVERLAY", nil, 1)
  m.selo:SetPoint("CENTER", m, "CENTER", 0, 0)
  m.selo:Hide()
  m.sinal = m:CreateTexture(nil, "OVERLAY", nil, 2)
  m.sinal:SetPoint("CENTER", m, "CENTER", 0, 0)
  m.sinal:Hide()
  m.rotulo = m:CreateFontString(nil, "OVERLAY")
  Fonte(m.rotulo, tamanhoPequeno)
  m.rotulo:SetPoint("TOPLEFT", m, "CENTER", 6, -5)
  m.rotulo.topo = -5
  PrepararMouse(m)
  return m
end

local function CorDoAlvo(alvo)
  if alvo.tipo == "missao" then return Cores().feixe end
  if alvo.tipo == "corpo" then return VERMELHO_FEIXE end
  return AZUL_FEIXE
end

-- Ícone pequeno sobre a linha: o mesmo ícone do minimapa quando o jogo tem um
-- (raros, tesouros, mestre de voo); senão um pontinho colorido com brilho.
local function AtlasExiste(atlas)
  if type(atlas) ~= "string" or atlas == "" or (issecretvalue and issecretvalue(atlas)) then return false end
  if C_Texture and C_Texture.GetAtlasInfo then
    local ok, info = pcall(C_Texture.GetAtlasInfo, atlas)
    return ok and info ~= nil
  end
  return false
end

-- Tamanho nativo de um desenho do jogo (para manter a proporção do selo).
local function TamanhoDoAtlas(atlas)
  if not (C_Texture and C_Texture.GetAtlasInfo) then return 32, 32 end
  local ok, info = pcall(C_Texture.GetAtlasInfo, atlas)
  if ok and type(info) == "table" then
    local w, h = Numero(info.width), Numero(info.height)
    if w and w > 0 then return w, (h and h > 0) and h or w end
  end
  return 32, 32
end

-- O par fundo + sinal que existir no jogo: o do tipo da missão, senão o normal.
local function AtlasDoSelo(alvo)
  if not alvo.selo then return nil end
  if AtlasExiste(alvo.selo) and AtlasExiste(alvo.sinal) then return alvo.selo, alvo.sinal end
  if AtlasExiste(alvo.seloReserva) and AtlasExiste(alvo.sinalReserva) then return alvo.seloReserva, alvo.sinalReserva end
end

-- Pinta o selo (fundo + sinal) em duas texturas; guarda a proporção do sinal.
local function PintarSelo(m, fundo, sinal)
  m.selo:SetAtlas(fundo)
  m.selo:Show()
  m.sinal:SetAtlas(sinal)
  m.sinal:Show()
  local fw = TamanhoDoAtlas(fundo)
  local sw, sh = TamanhoDoAtlas(sinal)
  m.relW, m.relH = sw / fw, sh / fw
end

local function TamanhoDoSelo(m, t)
  if m.ts == t then return end
  m.ts = t
  m:SetSize(t, t)                 -- (o mouse pega o selo inteiro)
  m.selo:SetSize(t, t)
  m.sinal:SetSize(math.floor(t * m.relW * 10 + 0.5) / 10, math.floor(t * m.relH * 10 + 0.5) / 10)
end

local function NovoIcone()
  local m = CreateFrame("Frame", nil, barra)
  m:SetSize(18, 18)
  -- sombra redonda atrás do ícone: separa o desenho da linha e do céu
  m.sombra = m:CreateTexture(nil, "BACKGROUND")
  m.sombra:SetPoint("CENTER", m, "CENTER", 0, 0)
  m.icone = m:CreateTexture(nil, "ARTWORK")
  m.icone:SetPoint("CENTER", m, "CENTER", 0, 0)
  -- ícones quadrados do jogo (magias) ganham recorte redondo
  m.redondo = m:CreateTexture(nil, "ARTWORK")
  m.redondo:SetPoint("CENTER", m, "CENTER", 0, 0)
  if m.redondo.SetMask then pcall(m.redondo.SetMask, m.redondo, "Interface\\CharacterFrame\\TempPortraitAlphaMask") end
  -- aro dos ícones redondos (classes do grupo): fica atrás do ícone
  m.anel = m:CreateTexture(nil, "ARTWORK", nil, -1)
  m.anel:SetPoint("CENTER", m, "CENTER", 0, 0)
  m.anel:Hide()
  -- selo de missão: o fundo redondo do jogo e o sinal ("...", "?") por cima
  m.selo = m:CreateTexture(nil, "ARTWORK", nil, 1)
  m.selo:SetPoint("CENTER", m, "CENTER", 0, 0)
  m.selo:Hide()
  m.sinal = m:CreateTexture(nil, "ARTWORK", nil, 2)
  m.sinal:SetPoint("CENTER", m, "CENTER", 0, 0)
  m.sinal:Hide()
  m.rotulo = m:CreateFontString(nil, "OVERLAY")
  Fonte(m.rotulo, tamanhoPequeno)
  m.rotulo:SetPoint("TOP", m, "CENTER", 0, -11)
  m.rotulo.topo = -11
  PrepararMouse(m)
  return m
end

-- O desenho do ícone, nesta ordem: atlas do jogo (o mesmo do minimapa), uma
-- textura (ícones do GatherMate2, da classe, da magia) ou um ponto colorido.
local function PintarIcone(m, alvo)
  local cor = alvo.cor or COR_ICONE[alvo.tipo] or BRANCO
  local atlas = (AtlasExiste(alvo.atlas) and alvo.atlas) or (AtlasExiste(alvo.atlasReserva) and alvo.atlasReserva)
  local fundo, sinal = AtlasDoSelo(alvo)
  m.icone:Show()
  m.redondo:Hide()
  m.selo:Hide()
  m.sinal:Hide()
  m.anel:Hide()
  m.anelado = false
  m.ts = nil
  m:SetSize(18, 18)
  m.icone:SetTexCoord(0, 1, 0, 1)
  m.icone:SetVertexColor(1, 1, 1, 1)
  if fundo then
    m.icone:Hide()
    PintarSelo(m, fundo, sinal)
    m.desenho = "selo"
  elseif atlas and alvo.anel then
    -- recorte redondo e aro (classes do grupo)
    m.icone:Hide()
    m.redondo:SetAtlas(atlas)
    m.redondo:Show()
    m.desenho, m.anelado = "imagem", true
  elseif alvo.textura and alvo.anel then
    m.icone:Hide()
    m.redondo:SetTexture(alvo.textura)
    local c = alvo.coords
    if c then
      -- tira um pouco da borda do desenho quadrado
      local mx, my = (c[2] - c[1]) * 0.08, (c[4] - c[3]) * 0.08
      m.redondo:SetTexCoord(c[1] + mx, c[2] - mx, c[3] + my, c[4] - my)
    else
      m.redondo:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
    m.redondo:Show()
    m.desenho, m.anelado = "imagem", true
  elseif atlas then
    m.icone:SetAtlas(atlas)
    m.desenho = "imagem"
  elseif alvo.textura and alvo.redondo then
    m.icone:Hide()
    m.redondo:SetTexture(alvo.textura)
    m.redondo:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    m.redondo:Show()
    m.desenho = "imagem"
  elseif alvo.textura then
    m.icone:SetTexture(alvo.textura)
    if alvo.coords then m.icone:SetTexCoord(alvo.coords[1], alvo.coords[2], alvo.coords[3], alvo.coords[4]) end
    m.desenho = "imagem"
  else
    Midia(m.icone, "Ponto.tga", cor[1], cor[2], cor[3], 1)
    m.desenho = "ponto"
  end
  if m.anelado then Midia(m.anel, "BrilhoAnel.tga", 0.78, 0.66, 0.48, 1); m.anel:Show() end
  if m.desenho == "imagem" or m.desenho == "selo" then
    if Midia(m.sombra, "Brilho.tga", 0, 0, 0, 0.7) then m.sombra:Show() else m.sombra:Hide() end
  else
    if Midia(m.sombra, "Brilho.tga", cor[1], cor[2], cor[3], 0.6) then m.sombra:Show() else m.sombra:Hide() end
  end
  m.rotulo:SetTextColor(cor[1], cor[2], cor[3])
end

-- Tamanho do ícone: maior perto, menor longe (dá profundidade), e acompanha
-- o tamanho da fonte.
local SELO_PEQUENO, SELO_GRANDE = 24, 32   -- px do fundo do selo (o círculo é um pouco menor)
local REDONDO = 14                          -- px dos ícones redondos com aro (classes do grupo)
local ARO = 0.74                            -- o ícone ocupa 74% do aro (o aro claro fica em volta)

local function TamanhoDoIcone(m, alvo, db)
  local escala = tamanhoGrande / 13
  local base = (m.desenho == "ponto") and 8 or (m.desenho == "selo" and SELO_PEQUENO) or (m.anelado and REDONDO) or 18
  local longe = 0
  if alvo.alcance and alvo.alcance > 0 then longe = math.min(1, (alvo.distancia or 0) / alvo.alcance) end
  local t = math.floor(base * escala * (1 - 0.3 * longe) * 10 + 0.5) / 10
  if m.t ~= t then
    m.icone:SetSize(t, t)
    m.redondo:SetSize(t, t)
    if m.desenho == "selo" then
      TamanhoDoSelo(m, t)
      m.sombra:SetSize(t * 1.3, t * 1.3)
    elseif m.anelado then
      local aro = math.floor(t / ARO * 10 + 0.5) / 10
      m.anel:SetSize(aro, aro)
      m.sombra:SetSize(aro * 1.3, aro * 1.3)
    else
      m.sombra:SetSize(t * 1.9, t * 1.9)
    end
    m.t = t
  end
  return 1 - 0.35 * longe
end

local function PintarMarcador(m, alvo)
  local c = CorDoAlvo(alvo)
  Gradiente(m.feixe, "VERTICAL", c[1], c[2], c[3], 1, 0)          -- embaixo forte, em cima some
  if not Midia(m.halo, "Brilho.tga", c[1], c[2], c[3], 0.45) then m.halo:Hide() else m.halo:Show() end
  if Midia(m.seta, "Seta.tga", c[1], c[2], c[3], 1) then
    m.seta:SetSize(11, 11)
  else
    m.seta:SetSize(5, 5)
  end
  m.rotulo:SetTextColor(c[1], c[2], c[3])
end

local function CriarBarra()
  if barra then return barra end
  barra = CreateFrame("Frame", "TravelLightCompass", nil)   -- sem pai: visível com a interface escondida
  barra:SetFrameStrata("MEDIUM")
  -- Botão direito: o menu do que aparece (como o do minimapa). O resto do mouse
  -- passa para o mundo (girar a câmera, clicar em alguém).
  barra:EnableMouse(true)
  if barra.SetPassThroughButtons then pcall(barra.SetPassThroughButtons, barra, "LeftButton", "MiddleButton", "Button4", "Button5") end
  if barra.SetHitRectInsets then barra:SetHitRectInsets(0, 0, 8, 10) end
  barra:SetScript("OnMouseUp", function(_, botao)
    if botao == "RightButton" and ns.BussolaMenu then ns.BussolaMenu() end
  end)
  barra:SetSize(520, ALTURA)

  -- Sombra oval bem suave (opção "Sombra atrás"), para céu claro ou neblina.
  sombra = barra:CreateTexture(nil, "BACKGROUND", nil, -2)
  sombra:SetPoint("CENTER", barra, "TOP", 0, Y_LINHA + 6)

  -- Brilho bronze em volta da linha.
  brilho = barra:CreateTexture(nil, "BACKGROUND", nil, 1)
  brilho:SetPoint("CENTER", barra, "TOP", 0, Y_LINHA)

  -- Linha fina e clara: cheia no meio, sumindo nas pontas.
  linhaMeio = barra:CreateTexture(nil, "ARTWORK")
  local cor = Cores()
  local fio = cor.linha
  linhaMeio:SetColorTexture(fio[1], fio[2], fio[3], 0.95)
  linhaEsq = barra:CreateTexture(nil, "ARTWORK")
  Gradiente(linhaEsq, "HORIZONTAL", fio[1], fio[2], fio[3], 0, 0.95)
  linhaDir = barra:CreateTexture(nil, "ARTWORK")
  Gradiente(linhaDir, "HORIZONTAL", fio[1], fio[2], fio[3], 0.95, 0)

  -- "Para frente": um losango pequeno no centro da linha.
  centro = barra:CreateTexture(nil, "OVERLAY")
  Midia(centro, "Losango.tga", 0.95, 0.93, 0.88, 1)
  centro:SetSize(12, 12)
  centro:SetPoint("CENTER", barra, "TOP", 0, Y_LINHA)

  -- Risquinhos brancos entre as letras (a cada 22,5°, nos intervalos).
  for i = 0, 15 do
    if i % 2 == 1 then
      local t = barra:CreateTexture(nil, "ARTWORK", nil, 1)
      t:SetColorTexture(1, 1, 1, 0.85)
      t:SetSize(1, 6)
      t.rumo = i * PI / 8
      marcas[#marcas + 1] = t
    end
  end

  for _, d in ipairs(DIRECOES) do
    local fs = barra:CreateFontString(nil, "OVERLAY")
    Fonte(fs, d[3] and tamanhoGrande or tamanhoPequeno)
    fs.grande = d[3]
    fs:SetText(d[1])
    local c = (d[2] == 0) and cor.norte or BRANCO
    fs:SetTextColor(c[1], c[2], c[3])
    fs.rumo = d[2]
    letras[#letras + 1] = fs
  end

  -- Nome da missão acima das letras, numa camada própria: os feixes de luz
  -- passam por trás dele, e embaixo da linha ficam só as distâncias.
  camadaNome = CreateFrame("Frame", nil, barra)
  camadaNome:SetAllPoints(barra)
  camadaNome:EnableMouse(false)
  nomeMissao = camadaNome:CreateFontString(nil, "OVERLAY")
  Fonte(nomeMissao, tamanhoPequeno)
  nomeMissao:SetPoint("BOTTOM", barra, "TOP", 0, Y_LINHA + 30)
  nomeMissao:SetTextColor(cor.norte[1], cor.norte[2], cor.norte[3])

  -- Nome da área embaixo da barra (opção), abaixo das fileiras de rótulos.
  nomeArea = camadaNome:CreateFontString(nil, "OVERLAY")
  Fonte(nomeArea, tamanhoPequeno)
  nomeArea:SetTextColor(0.93, 0.89, 0.80)
  nomeArea:SetAlpha(0.9)
  nomeArea:Hide()
  nomeArea.visivel = false

  barra:Hide()
  return barra
end

local aparenciaFeita = false
local function AplicarAparencia(db)
  aparenciaFeita = true
  versaoDesenho = versaoDesenho + 1
  CalcularTamanhos(db)
  CriarBarra()
  for _, fs in ipairs(letras) do
    MudarTamanho(fs, fs.grande and tamanhoGrande or tamanhoPequeno)
  end
  for _, m in ipairs(marcadores) do MudarTamanho(m.rotulo, tamanhoPequeno) end
  for _, m in ipairs(icones) do MudarTamanho(m.rotulo, tamanhoPequeno) end
  MudarTamanho(nomeMissao, tamanhoPequeno)
  MudarTamanho(nomeArea, tamanhoPequeno)
  -- abaixo da segunda fileira de rótulos dos ícones (que começa 11 px abaixo da linha)
  nomeArea:ClearAllPoints()
  nomeArea:SetPoint("TOP", barra, "TOP", 0, Y_LINHA - 11 - 2 * (tamanhoPequeno + 3) - 1 - 5)
  -- mouse nos marcadores
  interagir = db.bussolaInteragir and true or false
  for _, m in ipairs(marcadores) do Interativo(m) end
  for _, m in ipairs(icones) do Interativo(m) end
  if not interagir then EsconderDica() end
  -- o nome fica logo acima das letras (N, NE...), que crescem junto
  nomeMissao:ClearAllPoints()
  nomeMissao:SetPoint("BOTTOM", barra, "TOP", 0, Y_LINHA + 4 + tamanhoGrande + 4)
  camadaNome:SetFrameLevel(barra:GetFrameLevel() + 6)

  local largura = db.bussolaLargura
  barra:SetScale(UIParent:GetEffectiveScale())
  barra:SetSize(largura, ALTURA)
  barra:ClearAllPoints()
  barra:SetPoint("TOP", UIParent, "TOP", 0, -db.bussolaAltura)
  AplicarAlfa(db)

  local metade = largura / 2
  linhaMeio:ClearAllPoints()
  linhaMeio:SetSize(metade, 1)
  linhaMeio:SetPoint("CENTER", barra, "TOP", 0, Y_LINHA)
  linhaEsq:ClearAllPoints()
  linhaEsq:SetSize(metade / 2, 1)
  linhaEsq:SetPoint("RIGHT", linhaMeio, "LEFT", 0, 0)
  linhaDir:ClearAllPoints()
  linhaDir:SetSize(metade / 2, 1)
  linhaDir:SetPoint("LEFT", linhaMeio, "RIGHT", 0, 0)

  local halo = Cores().brilho
  if Midia(brilho, "Brilho.tga", halo[1], halo[2], halo[3], 0.6) then
    brilho:SetSize(largura * 1.1, 16)
    brilho:Show()
  else
    brilho:Hide()
  end

  local fundo = (db.bussolaFundo or 0) / 100
  if fundo > 0 and Midia(sombra, "Brilho.tga", 0, 0, 0, fundo) then
    sombra:SetSize(largura * 1.05, 44)
    sombra:Show()
  elseif fundo > 0 then
    sombra:SetColorTexture(0, 0, 0, fundo * 0.5)
    sombra:SetSize(largura * 0.8, 30)
    sombra:Show()
  else
    sombra:Hide()
  end

  if db.bussolaCentro then centro:Show() else centro:Hide() end
end

---------------------------------------------------------------------------
-- Mudar só o que mudou: a bússola desenha a cada quadro, e cada chamada ao
-- jogo (posição, transparência, texto, tamanho) tem custo. Parado e sem virar,
-- nada é refeito.
---------------------------------------------------------------------------

local function Px(v) return math.floor(v * 10 + 0.5) / 10 end      -- décimo de pixel
local function Opaco(v) return math.floor(v * 100 + 0.5) / 100 end  -- centésimo de opacidade

local function Ancorar(r, ponto, x, y)
  if r.ax ~= x or r.ay ~= y then
    r:SetPoint(ponto, barra, "TOP", x, y)
    r.ax, r.ay = x, y
  end
end

local function Alfa(r, a)
  if r.alfa ~= a then
    r:SetAlpha(a)
    r.alfa = a
  end
end

local function Mostrar(r)
  if r.visivel ~= true then
    r:Show()
    r.visivel = true
  end
end

local function Ocultar(r)
  if r.visivel ~= false then
    r:Hide()
    r.visivel = false
  end
end

local function Escrever(fs, texto)
  if fs.texto ~= texto then
    fs:SetText(texto)
    fs.texto = texto
    fs.largura = nil
  end
end

local function Nivel(m, n)
  if m.nivel ~= n then
    m:SetFrameLevel(n)
    m.nivel = n
  end
end

-- A distância como texto, refeita só quando o número mostrado muda.
local function Distancia(alvo, unidade)
  local j = alvo.distancia
  if not j then return "" end
  local v = (unidade == "jd") and j or j * 0.9144
  local q = (v >= 1000) and -math.floor(v / 100 + 0.5) or math.floor(v + 0.5)
  if alvo.dq ~= q or alvo.du ~= unidade then
    alvo.dq, alvo.du, alvo.dt, alvo.rt = q, unidade, FormatarDistancia(j, unidade), nil
  end
  return alvo.dt
end

local function RotuloDoIcone(alvo, unidade)
  local d = Distancia(alvo, unidade)
  local rt = alvo.rt
  if not rt then
    rt = alvo.nome and (alvo.nome .. "  " .. d) or d
    if alvo.tipo == "missaoOutra" and alvo.pronta and not alvo.comSelo then rt = "? " .. rt end
    alvo.rt = rt
  end
  return rt
end

local function RotuloDoFeixe(alvo, unidade)
  local d = Distancia(alvo, unidade)
  local rt = alvo.rt
  if not rt then
    if alvo.tipo == "missao" then
      rt = alvo.comSelo and d or ((alvo.pronta and "? " or "! ") .. d)
    elseif alvo.tipo == "corpo" then
      rt = L["corpse"] .. "  " .. d
    elseif alvo.tipo == "pino" and alvo.nome then
      rt = alvo.nome .. "  " .. d
    else
      rt = d
    end
    alvo.rt = rt
  end
  return rt
end

-- Rótulos embaixo da linha não se sobrepõem. Ordem: missão, corpo, pino e, dos
-- ícones, só o que está mais perto do centro (o que você está olhando). Cada um
-- tenta a primeira fileira; se encostar num já colocado, desce para a segunda;
-- se nem assim couber, fica escondido até você virar um pouco.
local PRIORIDADE = { missao = 1, corpo = 2, pino = 3 }
local FOLGA_ROTULO = 6
local FILEIRAS = 2
local candidatos, reserva = {}, {}

local function LarguraDoTexto(fs)
  if fs.largura then return fs.largura end
  local ok, w = pcall(fs.GetStringWidth, fs)
  if ok and type(w) == "number" and w > 0 then
    fs.largura = w
    return w
  end
  local texto = fs.texto or fs:GetText()
  return (type(texto) == "string" and #texto or 0) * (fs.tamanho or tamanhoPequeno) * 0.55
end

-- de/ate: faixa horizontal do texto; y0: topo do texto na primeira fileira
-- (relativo ao centro do marcador, que fica na linha).
local function Candidato(m, ancora, dx, y0, de, ate, ordem, desempate)
  local n = #candidatos + 1
  local c = reserva[n] or {}
  reserva[n] = c
  c.m, c.fs, c.ancora, c.dx, c.y0 = m, m.rotulo, ancora, dx, y0
  c.de, c.ate, c.ordem, c.desempate, c.colocado = de, ate, ordem, desempate, false
  candidatos[n] = c
end

local function PorPrioridade(a, b)
  if a.ordem ~= b.ordem then return a.ordem < b.ordem end
  return a.desempate < b.desempate
end

local function Livre(c, i, topo, base)
  for j = 1, i - 1 do
    local o = candidatos[j]
    if o.colocado and c.de < o.ate + FOLGA_ROTULO and o.de < c.ate + FOLGA_ROTULO
      and topo > o.base and o.topo > base then
      return false
    end
  end
  return true
end

local function SepararRotulos(nFeixes, nIcones)
  for i = #candidatos, 1, -1 do candidatos[i] = nil end
  for i = 1, nFeixes do
    local m = marcadores[i]
    local w = LarguraDoTexto(m.rotulo)
    local dx = m.dxRotulo or 6
    Candidato(m, "TOPLEFT", dx, -5, m.x + dx, m.x + dx + w, PRIORIDADE[m.alvo and m.alvo.tipo] or 4, i)
  end
  -- dos ícones em foco, só o mais perto do centro leva nome
  local olhado
  for i = 1, nIcones do
    local m = icones[i]
    if m.rotulo.visivel then
      if olhado and math.abs(m.x) < math.abs(olhado.x) then
        Ocultar(olhado.rotulo)
        olhado = m
      elseif olhado then
        Ocultar(m.rotulo)
      else
        olhado = m
      end
    end
  end
  if olhado then
    local w = LarguraDoTexto(olhado.rotulo)
    Candidato(olhado, "TOP", 0, -11, olhado.x - w / 2, olhado.x + w / 2, 10, 100)
  end
  table.sort(candidatos, PorPrioridade)
  local altura = tamanhoPequeno + 3
  for i, c in ipairs(candidatos) do
    for fileira = 1, FILEIRAS do
      local topo = c.y0 - (fileira - 1) * (altura + 1)
      local base = topo - altura
      if Livre(c, i, topo, base) then
        c.colocado, c.topo, c.base = true, topo, base
        break
      end
    end
    local fs = c.fs
    if c.colocado then
      if fs.topo ~= c.topo or fs.dx ~= c.dx then
        fs:ClearAllPoints()
        fs:SetPoint(c.ancora, c.m, "CENTER", c.dx, c.topo)
        fs.topo, fs.dx = c.topo, c.dx
      end
      Mostrar(fs)
    else
      Ocultar(fs)
    end
  end
end

local ultimo = {}   -- o que foi desenhado por último: direção, posição, alvos, versão

local function Desenhar(db, olhar, jogador)
  local px, py = jogador and jogador.x, jogador and jogador.y
  if ultimo.olhar == olhar and ultimo.px == px and ultimo.py == py and ultimo.alvos == alvos
    and ultimo.versao == versaoDesenho then
    return
  end
  ultimo.olhar, ultimo.px, ultimo.py, ultimo.alvos, ultimo.versao = olhar, px, py, alvos, versaoDesenho

  local largura, fov = db.bussolaLargura, math.rad(db.bussolaFov)
  local metade = largura / 2
  local unidade = db.bussolaUnidade
  local nivelBase = barra:GetFrameLevel()

  for _, t in ipairs(marcas) do
    local x = Px(PosicaoNaBarra(t.rumo, olhar, largura, fov))
    local a = SuaveBorda(x, metade)
    if db.bussolaMarcas and a > 0 then
      Ancorar(t, "CENTER", x, Y_LINHA)
      Alfa(t, Opaco(a))
      Mostrar(t)
    else
      Ocultar(t)
    end
  end

  for _, fs in ipairs(letras) do
    local x = Px(PosicaoNaBarra(fs.rumo, olhar, largura, fov))
    local a = SuaveBorda(x, metade)
    if a > 0 then
      Ancorar(fs, "BOTTOM", x, Y_LINHA + 4)
      Alfa(fs, Opaco(a))
      Mostrar(fs)
    else
      Ocultar(fs)
    end
  end

  local nFeixes, nIcones = 0, 0
  for _, alvo in ipairs(alvos) do
    if not FEIXE[alvo.tipo] then
      -- Ícone sobre a linha: some nas bordas como as letras; nome e distância
      -- só quando você olha para ele.
      local x = Px(PosicaoNaBarra(alvo.rumo, olhar, largura, fov))
      local a = SuaveBorda(x, metade)
      if a > 0 then
        nIcones = nIcones + 1
        local m = icones[nIcones] or NovoIcone()
        icones[nIcones] = m
        local chave = alvo.chave
        if not chave then
          chave = alvo.tipo .. "|" .. tostring(alvo.atlas) .. "|" .. tostring(alvo.textura) .. "|"
            .. tostring(alvo.cor and alvo.cor[1]) .. "|" .. tostring(alvo.sinal)
          alvo.chave = chave
        end
        if m.chave ~= chave then
          PintarIcone(m, alvo)
          m.chave, m.t = chave, nil
        end
        alvo.comSelo = m.desenho == "selo"
        local perto = TamanhoDoIcone(m, alvo, db)
        Ancorar(m, "CENTER", x, Y_LINHA)
        Alfa(m, Opaco(a * perto * (alvo.apagado and 0.35 or 1)))
        Nivel(m, nivelBase + 1)
        if math.abs(x) <= FOCO then
          Escrever(m.rotulo, RotuloDoIcone(alvo, unidade))
          Mostrar(m.rotulo)
        else
          Ocultar(m.rotulo)
        end
        m.x, m.alvo = x, alvo
        Mostrar(m)
      end
    elseif not (alvo.tipo == "corpo" and alvo.distancia < 8) then
      nFeixes = nFeixes + 1
      local m = marcadores[nFeixes] or NovoMarcador()
      marcadores[nFeixes] = m
      local x = Px(PosicaoNaBarra(alvo.rumo, olhar, largura, fov))
      local limite = metade - 10
      local fora = math.abs(x) > limite
      if fora then x = (x > 0) and limite or -limite end
      Ancorar(m, "CENTER", x, Y_LINHA)
      Alfa(m, fora and 0.45 or 1)
      Nivel(m, nivelBase + (alvo.tipo == "missao" and 3 or 2))
      if m.tipo ~= alvo.tipo then
        PintarMarcador(m, alvo)
        m.tipo = alvo.tipo
      end
      -- selo do jogo na base do feixe da missão (feito ou para entregar)
      local fundo, sinal = AtlasDoSelo(alvo)
      local chaveSelo = fundo and (fundo .. "|" .. sinal) or false
      if m.chaveSelo ~= chaveSelo then
        m.chaveSelo, m.ts = chaveSelo, nil
        if fundo then
          PintarSelo(m, fundo, sinal)
          m.seta:Hide()
        else
          m.selo:Hide()
          m.sinal:Hide()
          m.seta:Show()
          m:SetSize(20, 20)
        end
      end
      if fundo then
        local t = Px(SELO_GRANDE * tamanhoGrande / 13)
        TamanhoDoSelo(m, t)
        m.dxRotulo = Px(t * 0.42 + 3)
      else
        m.dxRotulo = 6
      end
      alvo.comSelo = fundo and true or false
      Escrever(m.rotulo, RotuloDoFeixe(alvo, unidade))
      Mostrar(m.rotulo)
      m.distancia = m.rotulo
      m.x, m.fora, m.alvo = x, fora, alvo
      Mostrar(m)
    end
  end
  for i = nFeixes + 1, #marcadores do Ocultar(marcadores[i]) end
  for i = nIcones + 1, #icones do Ocultar(icones[i]) end
  SepararRotulos(nFeixes, nIcones)

  local missao = alvos[1] and alvos[1].tipo == "missao" and alvos[1] or nil
  if db.bussolaNome and missao and missao.nome then
    Escrever(nomeMissao, missao.nome)
    Mostrar(nomeMissao)
  else
    Ocultar(nomeMissao)
  end
end

---------------------------------------------------------------------------
-- Motor
---------------------------------------------------------------------------

-- A janela de configurações deixa a bússola visível enquanto as guias dela
-- estão abertas, para cada ajuste aparecer na hora.
local forcada = false
function ns.BussolaForcar(sim) forcada = sim and true or false end

local function MotivoParaEsconder(db)
  if not db.bussola then return L["turned off"] end
  if not UIParent:IsShown() then return L["interface hidden (Alt+Z, cinematic or conversation)"] end
  if db.bussolaSoEscondida and not forcada and not (ns.Escondida and ns.Escondida()) then
    return L["waiting for the interface to fade"]
  end
end

local jogador
local relogioPosicao, relogioAlvos = 0, 0

-- Surgir: neste quadro a barra só aparece (transparente, o fade começa do zero);
-- os pontos e o desenho vêm a partir do próximo. Assim o começo do esconder da
-- interface e a bússola não pesam no mesmo quadro.
local function Surgir(db)
  fade, fator = nil, 0
  if not aparenciaFeita then AplicarAparencia(db) end
  AplicarAlfa(db)
  barra:Show()
  ultimo.versao = nil                                   -- desenha tudo de novo
  if relogioAlvos < 0.5 then relogioAlvos = 0.5 end     -- pontos novos já no próximo quadro
end

local function Atualizar(dt)
  local db = DB()
  if not db then return end
  CriarBarra()

  local motivo = MotivoParaEsconder(db)
  local olhar = not motivo and Numero(Chamar(GetPlayerFacing)) or nil
  if not motivo and not olhar then motivo = L["no direction here (dungeon or restricted area)"] end
  if motivo then
    estadoTexto = motivo
    if barra:IsShown() then
      -- sai junto com a volta da interface (desligada ou sem direção: na hora)
      local instantaneo = not db.bussola or not olhar and not db.bussolaSoEscondida
      if instantaneo then
        fade, fator = nil, 0
      else
        FadePara(0, db.volta or 0.4)
        PassoDoFade()
      end
      AplicarAlfa(db)
      if fator <= 0 then barra:Hide() end
    end
    if dicaDono then EsconderDica() end
    return
  end

  if not barra:IsShown() then
    Medido("bussolaSurgir", Surgir, db)
    return
  end

  relogioPosicao = relogioPosicao + dt
  relogioAlvos = relogioAlvos + dt
  if relogioPosicao >= 0.1 or not jogador then
    relogioPosicao = 0
    jogador = Jogador()
  end
  if relogioAlvos >= 0.5 then
    relogioAlvos = 0
    if next(fontesPendentes) then PedirFontes() end
    local q
    if jogador then
      alvos, q = Medido("bussolaPontos", CalcularAlvos, db, jogador)
      -- uma fonte ficou para o próximo quadro (no máximo uma é refeita por quadro)
      if ns.BussolaFontesPendentes and ns.BussolaFontesPendentes() then relogioAlvos = 0.5 end
    else
      alvos = {}
    end
    if db.bussolaArea then
      local area = Texto(Chamar(GetMinimapZoneText)) or Texto(Chamar(GetZoneText))
      if area then
        Escrever(nomeArea, area)
        Mostrar(nomeArea)
      else
        Ocultar(nomeArea)
      end
    else
      Ocultar(nomeArea)
    end
    local missao = alvos[1] and alvos[1].tipo == "missao" and alvos[1]
    if missao then
      estadoTexto = string.format(L["following %s (%s)"], missao.nome or L["the quest"],
        FormatarDistancia(missao.distancia, db.bussolaUnidade))
    elseif q then
      estadoTexto = L["the active quest has no place on the map"]
    else
      estadoTexto = L["no active quest: pick one in the tracker or the quest log"]
    end
  end
  -- Rumo e distância acompanham o jogador entre os recálculos.
  if jogador then
    for _, alvo in ipairs(alvos) do Medir(alvo, jogador) end
  end

  -- entra junto com a saída da interface (sempre visível: no tempo da volta; na janela de opções, mais rápido)
  local entrada = db.bussolaSoEscondida and (db.saida or 2) or (db.volta or 0.4)
  FadePara(1, forcada and 0.25 or entrada)
  PassoDoFade()
  AplicarAlfa(db)
  Medido("bussolaDesenho", Desenhar, db, olhar, jogador)
end

local motor = CreateFrame("Frame")
motor:SetScript("OnUpdate", function(_, dt) Rodar("bussola", Atualizar, dt) end)

-- Recalcula já quando a missão ou o alfinete mudam.
local function Sujo() relogioAlvos = 1 end
for _, evento in ipairs({ "SUPER_TRACKING_CHANGED", "QUEST_WATCH_LIST_CHANGED", "QUEST_LOG_UPDATE",
    "USER_WAYPOINT_UPDATED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "PLAYER_ENTERING_WORLD",
    "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "VIGNETTES_UPDATED", "VIGNETTE_MINIMAP_UPDATED",
    "MINIMAP_UPDATE_TRACKING", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "GROUP_ROSTER_UPDATE" }) do
  pcall(motor.RegisterEvent, motor, evento)
end
motor:SetScript("OnEvent", function(_, evento)
  Sujo()
  if barra and (evento == "UI_SCALE_CHANGED" or evento == "DISPLAY_SIZE_CHANGED") then
    local db = DB()
    if db then AplicarAparencia(db) end
  end
end)

-- Depois de mudar uma opção.
function ns.BussolaReaplicar()
  local db = DB()
  if not db then return end
  if barra then AplicarAparencia(db) end
  versaoDesenho = versaoDesenho + 1
  if ns.BussolaFontesMudaram then ns.BussolaFontesMudaram() end
  Sujo()
end

function ns.BussolaEstado() return estadoTexto end

---------------------------------------------------------------------------
-- Menu do botão direito: liga e desliga o que aparece na bússola, como o menu
-- de rastreamento do minimapa. Fica visível com a interface escondida e não a
-- traz de volta.
---------------------------------------------------------------------------

local TRACK = "Interface\\Minimap\\Tracking\\"
local menu
local REPARO_CICLO = { "gasto", "sempre", "nunca" }
local REPARO_NOME = { gasto = L["When gear is worn"], sempre = L["Always"], nunca = L["Never"] }

local function ItensDoMenu()
  local itens = {
    { titulo = L["On the compass"] },
    { chave = "bussolaPino", nome = L["Map pin"], cor = AZUL_FEIXE },
    { chave = "bussolaNome", nome = L["Quest name above the compass"], cor = BRONZE_CLARO },
    { chave = "bussolaMissoes", nome = L["Other quests nearby"], atlas = "Quest-In-Progress-Icon-yellow", cor = COR_ICONE.missaoOutra },
    { chave = "bussolaCorpo", nome = L["Your corpse, when you die"], cor = VERMELHO_FEIXE },
    { chave = "bussolaColetas", nome = L["Herbs and ores"], textura = MIDIA .. "Coleta\\Erva\\peacebloom.tga" },
    { chave = "bussolaRaros", nome = L["Treasures, rares and events nearby"], atlas = "VignetteKill" },
    { chave = "bussolaVoo", nome = L["Nearest flight master"], atlas = "FlightMaster" },
    { chave = "bussolaEstalagem", nome = L["Nearest inn"], textura = TRACK .. "Innkeeper" },
    { chave = "bussolaGrupo", nome = L["Party members"], cor = COR_ICONE.grupo },
    { titulo = L["Services"] },
    { chave = "bussolaReparo", nome = L["Repair"], textura = TRACK .. "Repair", ciclo = true },
    { chave = "bussolaCorreio", nome = L["Mailbox"], textura = TRACK .. "Mailbox" },
    { chave = "bussolaBanco", nome = L["Bank"], textura = TRACK .. "Banker" },
    { chave = "bussolaLeilao", nome = L["Auction House"], textura = TRACK .. "Auctioneer" },
    { chave = "bussolaClasse", nome = L["Your class trainer"], textura = TRACK .. "Class" },
    { chave = "bussolaProfissao", nome = L["Your profession trainers"], textura = TRACK .. "Profession" },
  }
  for _, sec in ipairs(ns.BussolaSecundarias or {}) do
    itens[#itens + 1] = { chave = sec.chave, nome = string.format(L["%s trainer"], sec.nome), textura = TRACK .. "Profession" }
  end
  itens[#itens + 1] = { chave = "bussolaEstabulo", nome = L["Stable master (hunters)"], textura = TRACK .. "StableMaster" }
  itens[#itens + 1] = { opcoes = true, nome = L["Compass settings..."] }
  return itens
end

local function Ligado(db, it)
  if it.ciclo then return db[it.chave] ~= "nunca" end
  return db[it.chave] and true or false
end

local function TextoDoItem(db, it)
  if it.ciclo then return it.nome .. ":  |cffd9ad78" .. (REPARO_NOME[db[it.chave]] or "") .. "|r" end
  return it.nome
end

local function AtualizarMenu()
  local db = DB()
  if not (menu and db) then return end
  for _, linha in ipairs(menu.linhas) do
    local it = linha.item
    if it.chave then
      if Ligado(db, it) then linha.marca:Show() else linha.marca:Hide() end
      linha.texto:SetText(TextoDoItem(db, it))
      linha.texto:SetAlpha(Ligado(db, it) and 1 or 0.55)
    end
  end
end

local function Alternar(it)
  local db = DB()
  if not db then return end
  if it.ciclo then
    local atual = db[it.chave]
    local i = 1
    for k, v in ipairs(REPARO_CICLO) do if v == atual then i = k end end
    db[it.chave] = REPARO_CICLO[i % #REPARO_CICLO + 1]
  else
    db[it.chave] = not db[it.chave]
  end
  ns.BussolaReaplicar()
  AtualizarMenu()
  local janela = ns._opcoes and ns._opcoes()
  if janela and janela:IsShown() and ns.UI then ns.UI.Atualizar(janela) end
end

local function FecharMenu()
  if menu and menu:IsShown() then menu:Hide() end
end

local LARGURA_MENU, ALTURA_LINHA = 250, 18

local function CriarMenu()
  if menu then return menu end
  menu = CreateFrame("Frame", "TravelLightCompassMenu", nil, "BackdropTemplate")   -- sem pai, como a bússola
  menu:SetFrameStrata("DIALOG")
  menu:EnableMouse(true)
  menu:SetClampedToScreen(true)
  if menu.SetBackdrop then
    menu:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = MIDIA .. "BordaFina.tga", edgeSize = 8,
      insets = { left = 2, right = 2, top = 2, bottom = 2 } })
    menu:SetBackdropColor(0.055, 0.05, 0.045, 0.95)
    menu:SetBackdropBorderColor(0.65, 0.49, 0.27, 1)
  end
  menu:Hide()
  menu.linhas = {}
  local y = -8
  for _, it in ipairs(ItensDoMenu()) do
    if it.titulo then
      local fs = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      fs:SetPoint("TOPLEFT", 12, y - 4)
      fs:SetText(it.titulo)
      fs:SetTextColor(0.92, 0.73, 0.51)
      y = y - 20
    else
      local b = CreateFrame("Button", nil, menu)
      b:SetSize(LARGURA_MENU - 12, ALTURA_LINHA)
      b:SetPoint("TOPLEFT", 6, y)
      local luz = b:CreateTexture(nil, "HIGHLIGHT")
      luz:SetAllPoints()
      luz:SetColorTexture(1, 1, 1, 0.08)
      b.item = it
      if it.opcoes then
        b.texto = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.texto:SetPoint("LEFT", 26, 0)
        b.texto:SetText("|cffaaaaaa" .. it.nome .. "|r")
        b:SetScript("OnClick", function()
          FecharMenu()
          if ns.AbrirOpcoes then ns.AbrirOpcoes("marcadores") end
        end)
        y = y - 4
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 6, y)
      else
        b.marca = b:CreateTexture(nil, "ARTWORK")
        b.marca:SetSize(16, 16)
        b.marca:SetPoint("LEFT", 2, 0)
        b.marca:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        local ic = b:CreateTexture(nil, "ARTWORK")
        ic:SetSize(14, 14)
        ic:SetPoint("LEFT", 22, 0)
        if it.atlas and C_Texture and C_Texture.GetAtlasInfo and pcall(C_Texture.GetAtlasInfo, it.atlas) and C_Texture.GetAtlasInfo(it.atlas) then
          ic:SetAtlas(it.atlas)
        elseif it.textura then
          ic:SetTexture(it.textura)
        else
          ic:SetTexture(MIDIA .. "Ponto.tga")
          ic:SetSize(8, 8)
          local c = it.cor or BRANCO
          ic:SetVertexColor(c[1], c[2], c[3], 1)
        end
        b.texto = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.texto:SetPoint("LEFT", 42, 0)
        b.texto:SetPoint("RIGHT", -4, 0)
        b.texto:SetJustifyH("LEFT")
        b:SetScript("OnClick", function() Alternar(it) end)
      end
      table.insert(menu.linhas, b)
      y = y - ALTURA_LINHA
    end
  end
  menu:SetSize(LARGURA_MENU, -y + 8)
  -- fecha sozinho: com a bússola escondida, ou depois de uns segundos com o mouse longe
  local longe = 0
  local function Vigiar(self, dt)
    if not (barra and barra:IsShown()) then self:Hide() return end
    local sobre = self:IsMouseOver() or (barra.IsMouseOver and barra:IsMouseOver())
    longe = sobre and 0 or (longe + dt)
    if longe > 2.5 then self:Hide() end
  end
  menu:SetScript("OnUpdate", function(self, dt) Rodar("bussola", Vigiar, self, dt) end)
  menu:SetScript("OnShow", function() longe = 0 end)
  -- clicar fora fecha
  if pcall(menu.RegisterEvent, menu, "GLOBAL_MOUSE_DOWN") then
    menu:SetScript("OnEvent", function(self)
      if self:IsShown() and not self:IsMouseOver() and not (barra and barra:IsMouseOver()) then self:Hide() end
    end)
  end
  return menu
end

-- Abre (ou fecha) o menu logo abaixo da bússola.
function ns.BussolaMenu()
  if not (barra and barra:IsShown()) then return end
  CriarMenu()
  if menu:IsShown() then menu:Hide() return end
  menu:SetScale(barra:GetScale())
  menu:ClearAllPoints()
  menu:SetPoint("TOP", barra, "BOTTOM", 0, 6)
  AtualizarMenu()
  menu:Show()
end

---------------------------------------------------------------------------
-- /way (e /tl way): põe o alfinete do mapa em coordenadas, e a bússola aponta
-- para ele com o feixe azul.
--   /way 45.3 67.8 [nome]               no mapa onde você está
--   /way Elwynn Forest 45 67 [nome]     numa zona, pelo nome (no idioma do jogo)
--   /way #1429 45 67 [nome]             num mapa, pelo número
--   /way clear                          tira o alfinete
-- O /way só é registrado se nenhum outro addon (TomTom, por exemplo) já usa.
---------------------------------------------------------------------------

local function Avisar(texto)
  print("|cff9fd3ffTravel Light:|r " .. texto)
end

local ACENTOS = {
  ["á"] = "a", ["à"] = "a", ["â"] = "a", ["ã"] = "a", ["ä"] = "a", ["Á"] = "a", ["À"] = "a", ["Â"] = "a", ["Ã"] = "a", ["Ä"] = "a",
  ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e", ["É"] = "e", ["È"] = "e", ["Ê"] = "e", ["Ë"] = "e",
  ["í"] = "i", ["ì"] = "i", ["î"] = "i", ["ï"] = "i", ["Í"] = "i", ["Ì"] = "i", ["Î"] = "i", ["Ï"] = "i",
  ["ó"] = "o", ["ò"] = "o", ["ô"] = "o", ["õ"] = "o", ["ö"] = "o", ["Ó"] = "o", ["Ò"] = "o", ["Ô"] = "o", ["Õ"] = "o", ["Ö"] = "o",
  ["ú"] = "u", ["ù"] = "u", ["û"] = "u", ["ü"] = "u", ["Ú"] = "u", ["Ù"] = "u", ["Û"] = "u", ["Ü"] = "u",
  ["ç"] = "c", ["Ç"] = "c", ["ñ"] = "n", ["Ñ"] = "n",
}
local function Simples(t)
  t = t:lower()
  for de, para in pairs(ACENTOS) do t = t:gsub(de, para) end
  t = t:gsub("[%s%-']+", " ")
  return (t:gsub("^ +", ""):gsub(" +$", ""))
end

-- Todos os mapas do mundo em que você está (zonas primeiro).
local function MapasDoMundo()
  local topo = C_Map and Chamar(C_Map.GetBestMapForUnit, "player")
  for _ = 1, 8 do
    local info = topo and Chamar(C_Map.GetMapInfo, topo)
    if not (info and info.parentMapID and info.parentMapID ~= 0) then break end
    topo = info.parentMapID
  end
  local lista = topo and C_Map.GetMapChildrenInfo and Chamar(C_Map.GetMapChildrenInfo, topo, nil, true)
  return type(lista) == "table" and lista or {}
end

local function MapaPeloNome(nome)
  local alvo = Simples(nome)
  if alvo == "" then return nil end
  local ZONA = (Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3
  local exato, comeco
  for _, info in ipairs(MapasDoMundo()) do
    local n = type(info) == "table" and Texto(info.name)
    local id = type(info) == "table" and Numero(info.mapID)
    if n and id then
      local s = Simples(n)
      local zona = info.mapType == ZONA
      if s == alvo and (not exato or (zona and not exato.zona)) then exato = { id = id, nome = n, zona = zona } end
      if not comeco and s:sub(1, #alvo) == alvo then comeco = { id = id, nome = n, zona = zona } end
    end
  end
  local achou = exato or comeco
  if achou then return achou.id, achou.nome end
end

local function NomeDoMapa(mapa)
  local info = C_Map and Chamar(C_Map.GetMapInfo, mapa)
  return type(info) == "table" and Texto(info.name) or ("#" .. mapa)
end

-- "45,3" (vírgula decimal) e "45," (vírgula separando x e y) viram números.
local function ComoNumero(p)
  p = p:gsub(",$", "")
  p = p:gsub("^(%-?%d+),(%d+)$", "%1.%2")
  if p:match("^%-?%d+%.?%d*$") or p:match("^%-?%.%d+$") then return tonumber(p) end
end

local function Uso()
  Avisar(L["usage: /way 45.3 67.8 [name] · /way zone name 45 67 [name] · /way clear"])
end

function ns.BussolaCaminho(texto)
  texto = (texto or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local db = DB()
  if not db then return end
  local comando = Simples(texto)
  if comando == "clear" or comando == "reset" or comando == "limpar" or comando == "apagar" then
    if C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
    db.bussolaPinoNome = nil
    Sujo()
    return Avisar(L["map pin removed."])
  end
  local palavras = {}
  for p in texto:gmatch("%S+") do palavras[#palavras + 1] = p end
  local i, x, y
  for k = 1, #palavras - 1 do
    local a, b = ComoNumero(palavras[k]), ComoNumero(palavras[k + 1])
    if a and b then i, x, y = k, a, b break end
  end
  if not i then
    -- "45,67" junto (sem espaço): x e y
    for k = 1, #palavras do
      local a, b = palavras[k]:match("^(%d+%.?%d*),(%d+%.?%d*)$")
      if a and tonumber(a) and tonumber(b) and not palavras[k]:match("^%d+,%d$") then
        i, x, y = k, tonumber(a), tonumber(b)
        table.insert(palavras, k + 1, "")
        break
      end
    end
  end
  if not i then return Uso() end
  if x < 0 or x > 100 or y < 0 or y > 100 then
    return Avisar(L["coordinates go from 0 to 100."])
  end
  local antes = table.concat(palavras, " ", 1, i - 1)
  local nome = table.concat(palavras, " ", i + 2):gsub("^%s+", ""):gsub("%s+$", "")
  if nome == "" then nome = nil end

  local mapa, nomeMapa
  if antes:match("^#%d+$") then
    mapa = tonumber(antes:sub(2))
    nomeMapa = NomeDoMapa(mapa)
  elseif antes ~= "" then
    mapa, nomeMapa = MapaPeloNome(antes)
    if not mapa then return Avisar(string.format(L["no zone called \"%s\" found."], antes)) end
  else
    mapa = C_Map and Numero(Chamar(C_Map.GetBestMapForUnit, "player"))
    if not mapa then return Avisar(L["the game isn't saying where you are right now."]) end
    nomeMapa = NomeDoMapa(mapa)
  end
  if C_Map.CanSetUserWaypointOnMap and Chamar(C_Map.CanSetUserWaypointOnMap, mapa) == false then
    return Avisar(string.format(L["the game doesn't allow a map pin on %s."], nomeMapa))
  end
  local ponto
  if UiMapPoint and UiMapPoint.CreateFromCoordinates then
    ponto = Chamar(UiMapPoint.CreateFromCoordinates, mapa, x / 100, y / 100)
  end
  ponto = ponto or { uiMapID = mapa, position = CreateVector2D(x / 100, y / 100) }
  if not (C_Map.SetUserWaypoint and pcall(C_Map.SetUserWaypoint, ponto)) then
    return Avisar(L["the game didn't accept the map pin."])
  end
  db.bussolaPinoNome = nome and { mapa = mapa, x = x / 100, y = y / 100, nome = nome } or nil
  Sujo()
  local onde = string.format("%s, %s (%s)", ns.Decimal(x), ns.Decimal(y), nomeMapa)
  Avisar(string.format(nome and L["map pin at %s: %s."] or L["map pin at %s."], onde, nome))
  if not db.bussolaPino then Avisar(L["the map pin is off on the compass (Markers tab)."]) end
end

-- /way só se estiver livre (o TomTom, por exemplo, tem o dele).
local function SlashLivre(cmd)
  for chave in pairs(SlashCmdList) do
    for i = 1, 9 do
      local v = _G["SLASH_" .. chave .. i]
      if type(v) == "string" and v:lower() == cmd then return false end
    end
  end
  return true
end
local registro = CreateFrame("Frame")
registro:RegisterEvent("PLAYER_LOGIN")
registro:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  if SlashLivre("/way") then
    SLASH_TRAVELLIGHTWAY1 = "/way"
    SlashCmdList.TRAVELLIGHTWAY = function(msg) Rodar("bussola", ns.BussolaCaminho, msg) end
    ns.wayProprio = true
  end
end)
ns.ComandosExtras = ns.ComandosExtras or {}
ns.ComandosExtras.caminho = function(_, bruto) ns.BussolaCaminho(bruto) end

ns._bussola = function() return barra, marcadores, letras, marcas, alvos, icones end
ns._bussolaFade = function() return fator, fade end
ns._bussolaMenu = function() return menu end
ns._bussolaDica = function() return dica, dicaDono end
ns._bussolaArea = function() return nomeArea end
ns.BussolaDB = DB   -- (preenche os padrões que faltarem)
ns.BussolaSujo = Sujo

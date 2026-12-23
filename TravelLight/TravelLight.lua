-- Travel Light — a interface some com um fade quando você anda por um tempo e
-- só volta quando algo pede: falar com um NPC, combate, abrir uma janela,
-- digitar... ou depois de você ficar alguns segundos parado (ajustável;
-- 0 = parar nunca traz de volta).
--
-- Funciona mudando a transparência do UIParent, a "mãe" de quase toda a
-- interface. Por isso pega também os addons (FlareUI, DialogueUI etc.).
-- Placas de nome, balões de fala e números de dano ficam fora do UIParent
-- e continuam aparecendo.
--
-- O addon só mexe na interface quando ela muda de estado (escondida <->
-- visível). Enquanto ela está visível, outros addons podem mexer à vontade
-- (o DialogueUI, por exemplo, esconde a interface durante as conversas).
--
-- Dois casos especiais:
--   - Quadros que ignoram a transparência do pai (o FlareUI faz isso com os
--     grifos da barra de ação): enquanto a interface está escondida, passam
--     a seguir o pai; quando ela volta, ficam como estavam.
--   - Ícones do minimapa (seta, missões, pontos) e áreas de missão: o jogo os
--     desenha sempre com força total. Eles se apagam e encolhem junto com o
--     fade (Minimapa.lua), e o minimapa é escondido quando o fade termina.
--
-- Fica desligado em masmorras, raides, campos de batalha e arenas.

local ADDON, ns = ...
local L = ns.L

local PADRAO = {
  ativo = true,
  tempo = 10,             -- segundos andando antes de esconder
  opacidade = 0,          -- % de opacidade da interface escondida (0 = some)
  saida = 2.0,            -- duração do fade de saída (s)
  volta = 0.4,            -- duração do fade de volta (s)
  voo = true,             -- esconder também em voo de grifo/táxi
  mapa = true,            -- o minimapa some junto (com os ícones) e é escondido quando o fade termina
  voltarParado = 5,       -- segundos parado até a interface voltar (0 = nunca)
  pesca = true,           -- pescando não conta como "parado" (e a janela do peixe aparece sozinha)
  spoken = true,          -- o Spoken (player, legendas, transcrição) continua na tela
  combate = true,         -- mostrar em combate
  digitando = true,       -- mostrar enquanto digita
  janelas = true,         -- mostrar ao abrir janelas
  npc = true,             -- mostrar ao falar com NPCs
  alvo = false,           -- mostrar ao selecionar um alvo
  instancias = true,      -- desligado em masmorras, raides, campos de batalha e arenas
  sussurro = true,        -- aviso de sussurro no lugar do chat
  ataque = true,          -- aviso de ataque à região (Defesa Local) no lugar do chat
  coleta = true,          -- aviso do que veio da erva, do minério ou do peixe no lugar do chat
  mapaZona = true,        -- mapa da zona (Shift+M) continua visível no modo imersivo
  mapaZonaMoldura = "auto", -- moldura do mapa da zona: auto (a do minimapa, se houver FlareUI), bronze, grossa, fina, jogo
  ocioso = 60,            -- segundos parado, sem mexer em nada, até a interface sumir (0 = nunca)
}

-- Conversas e serviços de NPC (eventos que talvez não existam no Forever são ignorados).
local EVENTOS_NPC = {
  "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE",
  "MERCHANT_SHOW", "TRAINER_SHOW", "TAXIMAP_OPENED", "BANKFRAME_OPENED", "MAIL_SHOW",
  "AUCTION_HOUSE_SHOW", "ITEM_TEXT_BEGIN", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW",
}

local DB
local escondida = false   -- estado: a interface está escondida pelo addon
local movendoDesde        -- GetTime() de quando começou a andar (sem interrupção)
local paradoDesde         -- GetTime() de quando parou, com a interface escondida
local alvo = 1            -- opacidade para onde estamos indo
local animacao            -- { de, para, inicio, dur }
local motivoAtual = ""    -- o que está acontecendo (linha "Agora:" das opções e /tl porque)
local rebeldes = {}       -- quadros que ignoravam a transparência do pai: [quadro] = true
local mapaEscondido = false
local pendenteCombate = false
local previaAte           -- GetTime() até quando a pré-visualização segura a interface escondida
local aoAcordar = {}      -- funções chamadas quando a interface volta
local espiando = false    -- a tecla de espiar está apertada
local espiouComo          -- como estava escondida quando a tecla foi apertada
local pelaTecla = false   -- escondida pela tecla: parar não traz de volta (o resto traz)
local ociosa = false      -- escondida por inatividade: mexer o mouse ou a câmera traz de volta
local ultimaAtividade = 0 -- GetTime() da última vez que você mexeu em algo
local ultimaVolta         -- { motivo, quando }: o que trouxe a interface de volta da última vez
local ultimoSaque = 0     -- GetTime() do último evento de saque

local function Avisar(texto)
  print("|cff9fd3ffTravel Light:|r " .. texto)
end

---------------------------------------------------------------------------
-- Desempenho (/tl desempenho): por alguns segundos, passando por um
-- esconder da interface, mede quanto cada parte do addon gasta e quanto durou
-- cada quadro do jogo; no fim, mostra no chat. Desligado, custa só um teste
-- de "ns.medindo" por quadro em cada parte.
---------------------------------------------------------------------------

ns.medindo = false
local medicao
local Cronometro = debugprofilestop

-- aninhado: parte de outra já medida (não soma de novo no total do quadro)
function ns.Medir(parte, ms, aninhado)
  local m = medicao
  if not (m and parte and type(ms) == "number") then return end
  local p = m.partes[parte]
  if not p then
    p = { total = 0, maximo = 0, vezes = 0 }
    m.partes[parte] = p
  end
  p.total = p.total + ms
  p.vezes = p.vezes + 1
  if ms > p.maximo then p.maximo = ms end
  if not aninhado then m.noQuadro = m.noQuadro + ms end
end

-- Chama f(...) medindo (se estiver medindo) e devolve o que ela devolver.
local profundidade = 0
local function FimDaMedida(parte, t0, ...)
  local ms = Cronometro() - t0
  profundidade = profundidade - 1
  ns.Medir(parte, ms, profundidade > 0)
  return ...
end
local function Medido(parte, f, ...)
  if not (ns.medindo and Cronometro and parte) then return f(...) end
  profundidade = profundidade + 1
  return FimDaMedida(parte, Cronometro(), f(...))
end
ns.Medido = Medido

---------------------------------------------------------------------------
-- Rede de segurança: o que roda a cada quadro passa por ns.Rodar. Um erro ali
-- não se repete a cada quadro (o jogo avisaria de "muitos erros" e ficaria
-- lento): aparece uma vez no chat, com o texto, e o resto segue funcionando.
---------------------------------------------------------------------------

local NOMES_PARTES          -- (nomes das partes: preenchida mais abaixo)
local avisados, quantosAvisos = {}, 0

local function Falhou(parte, erro)
  local texto = tostring(erro)
  if avisados[texto] or quantosAvisos >= 5 then return end
  avisados[texto] = true
  quantosAvisos = quantosAvisos + 1
  local nome = (NOMES_PARTES and NOMES_PARTES[parte]) or tostring(parte or "?")
  Avisar(string.format(L["error in %s (shown only once; please send this line to the author): %s"], nome, texto))
  local manipulador = geterrorhandler and geterrorhandler()
  if manipulador then pcall(manipulador, texto) end
end
ns.Falhou = Falhou
ns.BussolaErro = function(erro) Falhou("bussolaPontos", erro) end

local function DepoisDeRodar(parte, t0, ok, erro)
  if t0 then
    local ms = Cronometro() - t0
    profundidade = profundidade - 1
    ns.Medir(parte, ms, profundidade > 0)
  end
  if not ok then Falhou(parte, erro) end
end

-- Chama f(...) protegida (e medida, se estiver medindo).
local function Rodar(parte, f, ...)
  local t0
  if ns.medindo and Cronometro and parte then
    profundidade = profundidade + 1
    t0 = Cronometro()
  end
  DepoisDeRodar(parte, t0, pcall(f, ...))
end
ns.Rodar = Rodar

---------------------------------------------------------------------------
-- Situação do personagem
---------------------------------------------------------------------------

local function Chamar(f, ...)
  if not f then return nil end
  local ok, v = pcall(f, ...)
  if ok then return v end
end

local function EmTaxi()
  return Chamar(UnitOnTaxi, "player") and true or false
end

local function EstaMovendo()
  if EmTaxi() then return DB.voo end
  local v = Chamar(IsPlayerMoving)
  if v ~= nil then return v and true or false end
  local velocidade = Chamar(GetUnitSpeed, "player")
  if type(velocidade) == "number" then
    local ok, andando = pcall(function() return velocidade > 0 end)
    if ok then return andando end
  end
  return false
end

local function Aberta(nome)
  local f = _G[nome]
  return type(f) == "table" and f.IsShown and f:IsShown()
end

-- Mapa, bolsas, janelas do jogo (personagem, livro, missões, vendedor...)
-- e janelas de addons que fecham com Esc.
---------------------------------------------------------------------------
-- Pesca: enquanto você pesca, ficar parado não traz a interface de volta.
-- A sessão vai do lançamento da linha até 30 s depois de ela voltar (tempo de
-- pegar o peixe e lançar de novo); andar encerra na hora.
---------------------------------------------------------------------------

local PESCA_MAGIA = 7620       -- Pescar (pelo nome, no idioma do jogo)
local PESCA_FOLGA = 30
local linhaNaAgua = false
local pescaAte = 0

local function NomeDaPesca()
  if C_Spell and C_Spell.GetSpellName then
    local ok, nome = pcall(C_Spell.GetSpellName, PESCA_MAGIA)
    if ok and type(nome) == "string" then return nome end
  end
end

local function EhPesca(magia)
  if magia == nil or (issecretvalue and issecretvalue(magia)) then return false end
  if magia == PESCA_MAGIA then return true end
  local pesca = NomeDaPesca()
  if not (pesca and C_Spell and C_Spell.GetSpellName) then return false end
  local ok, nome = pcall(C_Spell.GetSpellName, magia)
  return ok and nome == pesca
end

local function Pescando()
  return linhaNaAgua or GetTime() < pescaAte
end

ns.Pescando = function() return Pescando() end

local function FimDaPesca()
  linhaNaAgua = false
  pescaAte = 0
end

-- Conjurando (colher uma erva, minerar, a pedra de regresso...) ou com o saque
-- de uma coleta aberto: ficar parado assim não traz a interface de volta.
local function TipoDaMagia(f) return type(f("player")) end
local function Conjurando()
  if type(UnitCastingInfo) == "function" then
    local ok, tipo = pcall(TipoDaMagia, UnitCastingInfo)
    if ok and tipo ~= "nil" then return true end
  end
  if type(UnitChannelInfo) == "function" then
    local ok, tipo = pcall(TipoDaMagia, UnitChannelInfo)
    if ok and tipo ~= "nil" then return true end
  end
  return false
end

local saqueAbertoAgora     -- (definida mais abaixo: há uma janela de saque aberta?)
local function Ocupado()
  if Conjurando() then return true end
  if saqueAbertoAgora and saqueAbertoAgora() then return true end
  return (ns.SaqueDeColeta and ns.SaqueDeColeta() ~= nil) or false
end

-- Janelas que não trazem a interface de volta (ex.: o mapa da zona no modo imersivo).
ns.JanelasIgnoradas = ns.JanelasIgnoradas or {}

-- Janela de saque com a interface escondida: pescando, ou colhendo erva ou
-- minério, ela não traz o resto de volta. Com o aviso de coletas e saque
-- automático, nem aparece (o aviso mostra o que veio); com saque manual, aparece
-- sozinha para você clicar nos itens.
local JANELAS_DE_SAQUE = { "LootFrame", "FlareUI_LootWindow" }
local leves = {}   -- quadro → se ignorava a transparência do pai antes

local function EhJanelaDeSaque(nome)
  return type(nome) == "string" and nome:find("Loot") ~= nil
end

local function MostrarSozinha(f)
  if leves[f] ~= nil or type(f) ~= "table" or not f.SetIgnoreParentAlpha then return end
  local ok, antes = pcall(f.IsIgnoringParentAlpha, f)
  leves[f] = ok and antes or false
  ns.Excecoes[f] = true
  pcall(f.SetIgnoreParentAlpha, f, true)
end

local function DevolverLeves(todas)
  for f, antes in pairs(leves) do
    local ok, visivel = pcall(f.IsShown, f)
    if todas or not (ok and visivel) then
      pcall(f.SetIgnoreParentAlpha, f, antes)
      ns.Excecoes[f] = nil
      leves[f] = nil
    end
  end
end

-- Saque automático agora? (a opção do jogo, invertida pela tecla que a troca)
local function SaqueAutomatico()
  local auto = GetCVarBool and Chamar(GetCVarBool, "autoLootDefault")
  if issecretvalue and issecretvalue(auto) then auto = nil end
  local trocar = IsModifiedClick and Chamar(IsModifiedClick, "AUTOLOOTTOGGLE")
  if issecretvalue and issecretvalue(trocar) then trocar = nil end
  return (auto and true or false) ~= (trocar and true or false)
end

-- Com a interface escondida, nenhuma janela de saque traz o resto de volta
-- (erva, minério, peixe, baú...): com saque automático ela nem aparece; com
-- saque manual, aparece sozinha para você pegar os itens.
-- nil: janela comum; "sozinha": aparece sem a interface; "silencio": nem aparece.
local function ModoDoSaque()
  if not escondida then return nil end
  local coleta = ns.SaqueDeColeta and ns.SaqueDeColeta()
  if coleta == "auto" then return "silencio" end
  if coleta == "manual" then return "sozinha" end
  if DB.pesca and Pescando() then return "sozinha" end
  return SaqueAutomatico() and "silencio" or "sozinha"
end

-- Desde quando há uma janela de saque aberta (nil: nenhuma). Um saque automático
-- que não esvaziou (bolsa cheia) mostra a janela sozinha depois de um instante.
local saqueAbertoDesde
local SAQUE_TRAVADO = 1.2

local saquesAbertos = {}
local function JanelasDeSaqueAbertas()
  local t = saquesAbertos
  for i = #t, 1, -1 do t[i] = nil end
  for _, nome in ipairs(JANELAS_DE_SAQUE) do
    if Aberta(nome) then t[#t + 1] = nome end
  end
  return t
end
local BOLSAS = {}
for i = 1, 13 do BOLSAS[i] = "ContainerFrame" .. i end

local function JanelaAberta()
  local ignorar = ns.JanelasIgnoradas
  local modo = ModoDoSaque()
  local abertas = JanelasDeSaqueAbertas()
  if #abertas > 0 then
    saqueAbertoDesde = saqueAbertoDesde or GetTime()
  else
    saqueAbertoDesde = nil
  end
  if modo == "silencio" and saqueAbertoDesde and GetTime() - saqueAbertoDesde > SAQUE_TRAVADO then
    modo = "sozinha"
  end
  if modo == "sozinha" then
    for _, nome in ipairs(abertas) do MostrarSozinha(_G[nome]) end
  end
  if Aberta("WorldMapFrame") then return "WorldMapFrame" end
  if Aberta("ContainerFrameCombinedBags") then return L["bags"] end
  for i = 1, #BOLSAS do
    if Aberta(BOLSAS[i]) then return L["bags"] end
  end
  for nome in pairs(UIPanelWindows or {}) do
    if type(nome) == "string" and not ignorar[nome] and Aberta(nome) then
      if not (modo and EhJanelaDeSaque(nome)) then return nome end
      if modo == "sozinha" then MostrarSozinha(_G[nome]) end
    end
  end
  for _, nome in ipairs(UISpecialFrames or {}) do
    if type(nome) == "string" and not ignorar[nome] and Aberta(nome) then
      if not (modo and EhJanelaDeSaque(nome)) then return nome end
      if modo == "sozinha" then MostrarSozinha(_G[nome]) end
    end
  end
end

saqueAbertoAgora = function() return saqueAbertoDesde ~= nil end

local NOMES_INSTANCIA = { party = L["dungeon"], raid = L["raid"],
  pvp = L["battleground"], arena = L["arena"], scenario = L["scenario"] }

-- Quando o addon não deve agir de jeito nenhum.
local function ForaDeAcao()
  if not DB.ativo then return L["addon turned off"] end
  if DB.instancias and IsInInstance then
    local ok, dentro, tipo = pcall(IsInInstance)
    if ok and dentro then
      return string.format(L["off inside instances (%s)"], NOMES_INSTANCIA[tipo] or L["instance"])
    end
  end
end

-- Situações que trazem a interface de volta e a seguram na tela.
local function MotivoParaMostrar()
  if espiando then return L["peeking (key held)"] end
  if DB.combate and (Chamar(InCombatLockdown) or Chamar(UnitAffectingCombat, "player")) then return L["in combat"] end
  if DB.digitando and Chamar(GetCurrentKeyBoardFocus) then return L["typing"] end
  if Chamar(UnitIsDeadOrGhost, "player") then return L["dead"] end
  if DB.janelas then
    local janela = JanelaAberta()
    if janela then return string.format(L["window open (%s)"], janela) end
  end
  if DB.alvo and Chamar(UnitExists, "target") then return L["target selected"] end
end

---------------------------------------------------------------------------
-- Inatividade: o mouse, a direção do personagem, cliques e magias. Andar,
-- janelas, digitar e combate já são vistos à parte.
---------------------------------------------------------------------------

local cursorX, cursorY, direcao
local atividadeNova = false

local function MarcarAtividade()
  atividadeNova = true
  ultimaAtividade = GetTime()
end

local function HouveAtividade()
  local mexeu = atividadeNova
  atividadeNova = false
  local ok, x, y = pcall(GetCursorPosition)
  if ok and type(x) == "number" and type(y) == "number" then
    if cursorX and (math.abs(x - cursorX) > 6 or math.abs(y - cursorY) > 6) then mexeu = true end
    cursorX, cursorY = x, y
  end
  local d = Chamar(GetPlayerFacing)
  if type(d) == "number" and not (issecretvalue and issecretvalue(d)) then
    if direcao and math.abs(d - direcao) > 0.02 then mexeu = true end
    direcao = d
  end
  if Chamar(IsMouseButtonDown, "LeftButton") or Chamar(IsMouseButtonDown, "RightButton") then mexeu = true end
  if mexeu then ultimaAtividade = GetTime() end
  return mexeu
end

---------------------------------------------------------------------------
-- Casos especiais: quadros "rebeldes" e o minimapa
---------------------------------------------------------------------------

local function DescendeDoUIParent(f)
  local p, n = f, 0
  while p and n < 60 do
    if p == UIParent then return true end
    p = p:GetParent()
    n = n + 1
  end
  return false
end

-- Quadros que outro módulo deixa visíveis de propósito (o mapa da zona, o Spoken).
ns.Excecoes = ns.Excecoes or {}

-- Está dentro de um quadro que fica visível? Então não mexemos nele (o Spoken,
-- por exemplo, usa "ignorar a transparência" nas próprias transições).
local function SobExcecao(f)
  local p, n = f, 0
  while p and n < 60 do
    if ns.Excecoes[p] then return true end
    p = p:GetParent()
    n = n + 1
  end
  return false
end

-- (o teste mais barato primeiro: quase nenhum quadro ignora a transparência do pai)
-- (chamada sempre protegida: quadro proibido ou com valor secreto dá erro)
local function Rebelde(f)
  if not f or not f.IsIgnoringParentAlpha then return false end
  if f.IsForbidden and f:IsForbidden() then return false end
  if f:IsIgnoringParentAlpha() ~= true then return false end
  if not f:IsVisible() then return false end
  if SobExcecao(f) then return false end
  return DescendeDoUIParent(f)
end

---------------------------------------------------------------------------
-- Achar os rebeldes é percorrer todos os quadros do jogo (dezenas de milhares,
-- com os addons). Isso já foi feito de uma vez, no quadro em que a interface
-- começava a sumir, e travava a tela. Agora é feito aos poucos, em segundo
-- plano (algumas centenas por quadro, uma volta a cada 15 s), guardando só os
-- que ignoram a transparência do pai; na hora do fade, só essa lista curta é
-- conferida. Um achado com a interface já escondida é solto na hora.
---------------------------------------------------------------------------

local candidatos = {}        -- quadro → true: ignorava a transparência do pai quando foi visto
local varrendo               -- último quadro visto na volta atual (nil: começa do início)
local proximaVolta = 0
local POR_QUADRO = 300
local INTERVALO_VOLTAS = 15

-- Tudo que mexe num quadro qualquer do jogo roda protegido: alguns são
-- proibidos para addons (até ler um campo deles dá erro) e outros devolvem
-- valores secretos. Um erro aqui não pode escapar.
local function IgnoraSemProtecao(f)
  if f.IsForbidden and f:IsForbidden() then return false end
  return f:IsIgnoringParentAlpha() == true
end

local function Ignora(f)
  local ok, sim = pcall(IgnoraSemProtecao, f)
  return ok and sim == true
end

local function MudarIgnorarSemProtecao(f, sim)
  f:SetIgnoreParentAlpha(sim)
  return true
end

local function MudarIgnorar(f, sim)
  local ok = pcall(MudarIgnorarSemProtecao, f, sim)
  return ok
end

local function Considerar(f)
  local ok, sim = pcall(Rebelde, f)
  if ok and sim == true and MudarIgnorar(f, false) then rebeldes[f] = true end
end

local function Examinar(f)
  if not candidatos[f] and Ignora(f) then
    candidatos[f] = true
    if escondida then Considerar(f) end
  end
end

local function VarrerUmPouco()
  if not EnumerateFrames then return end
  if not varrendo and GetTime() < proximaVolta then return end
  local ok, f
  if varrendo then ok, f = pcall(EnumerateFrames, varrendo) else ok, f = pcall(EnumerateFrames) end
  local n = 0
  while ok and f and n < POR_QUADRO do
    varrendo = f              -- (avança antes: um quadro problemático não prende a volta nele)
    pcall(Examinar, f)
    n = n + 1
    ok, f = pcall(EnumerateFrames, f)
  end
  if not (ok and f) then
    varrendo = nil
    proximaVolta = GetTime() + INTERVALO_VOLTAS
  end
end

-- Faz os quadros que ignoram a transparência do pai seguirem o UIParent.
local function SoltarRebeldes()
  local barra = _G.MainActionBar
  local caps = barra and barra.EndCaps
  if caps then
    if caps.LeftEndCap then Considerar(caps.LeftEndCap) end
    if caps.RightEndCap then Considerar(caps.RightEndCap) end
  end
  for f in pairs(candidatos) do
    if rebeldes[f] or Ignora(f) then
      if not rebeldes[f] then Considerar(f) end
    else
      candidatos[f] = nil      -- deixou de ignorar: sai da lista
    end
  end
end

-- Se outro addon devolver o "ignorar" no meio do caminho, solta de novo.
local function ManterRebeldesSoltos()
  for f in pairs(rebeldes) do
    local ok, excecao = pcall(SobExcecao, f)
    if not ok or excecao then
      rebeldes[f] = nil
    elseif Ignora(f) then
      MudarIgnorar(f, false)
    end
  end
end

local function DevolverRebeldes()
  for f in pairs(rebeldes) do
    if MudarIgnorar(f, true) then
      rebeldes[f] = nil
    else
      pendenteCombate = true
    end
  end
end

local function MapaTravado(mapa)
  return Chamar(InCombatLockdown) and mapa.IsProtected and mapa:IsProtected()
end

local function EsconderMapa()
  local mapa = _G.Minimap
  if mapaEscondido or not mapa or not mapa:IsShown() or MapaTravado(mapa) then return end
  mapaEscondido = true
  mapa:Hide()
end

local function ManterMapaEscondido()
  local mapa = _G.Minimap
  if mapaEscondido and mapa and mapa:IsShown() and not MapaTravado(mapa) then mapa:Hide() end
end

local function MostrarMapa()
  if not mapaEscondido then return end
  local mapa = _G.Minimap
  if not mapa then mapaEscondido = false return end
  if MapaTravado(mapa) then pendenteCombate = true return end
  mapaEscondido = false
  mapa:Show()
end

local function DevolverTudo()
  MostrarMapa()
  DevolverRebeldes()
end

-- Minimapa escuro em lugares fechados: no Forever, o minimapa de dentro de uma
-- casa ou caverna que é montado com a interface transparente fica preto até o
-- zoom mudar. Quando a interface volta inteira (antes não adianta: ele seria
-- redesenhado ainda transparente), o zoom vai um passo e volta na mesma hora,
-- antes da próxima imagem: o jogo o redesenha sem ele aparecer se mexendo.
local function RenovarMinimapa()
  local mapa = _G.Minimap
  if not (mapa and mapa.GetZoom and mapa.SetZoom) or not mapa:IsShown() then return end
  local dentro = Chamar(IsIndoors)
  if dentro == false then return end        -- ao ar livre ele não escurece
  if MapaTravado(mapa) then return end
  local ok, z = pcall(mapa.GetZoom, mapa)
  if not ok or type(z) ~= "number" then return end
  local niveis = Chamar(mapa.GetZoomLevels, mapa)
  niveis = type(niveis) == "number" and niveis or 6
  local passo = (z < niveis - 1) and (z + 1) or (z - 1)
  if passo < 0 then return end
  pcall(mapa.SetZoom, mapa, passo)
  pcall(mapa.SetZoom, mapa, z)
end
ns.RenovarMinimapa = RenovarMinimapa

---------------------------------------------------------------------------
-- Fade
---------------------------------------------------------------------------

-- O minimapa fica na tela quando o jogador escolheu mantê-lo (NaTela.lua).
local function MinimapaMantido()
  return ns.NaTelaMantem and ns.NaTelaMantem("minimapa") or false
end

-- Chamado quando um fade termina. O minimapa se apaga durante o fade (os
-- ícones e as áreas de missão junto: Minimapa.lua) e é escondido no fim.
local function Chegou(para)
  if para < 1 then
    if DB.mapa and not MinimapaMantido() then EsconderMapa() end
  else
    DevolverRebeldes()
    if ns.MinimapaRestaurar then pcall(ns.MinimapaRestaurar) end
    RenovarMinimapa()
  end
end

local function IrPara(para, duracao)
  local de = UIParent:GetAlpha()
  if alvo == para and (animacao or math.abs(de - para) < 0.005) then return end
  alvo = para
  if para < 1 then
    SoltarRebeldes()      -- os grifos somem junto desde o começo
  else
    MostrarMapa()         -- o mapa volta já no começo do fade de volta (ainda apagado)
  end
  if duracao <= 0 or math.abs(de - para) < 0.005 then
    animacao = nil
    UIParent:SetAlpha(para)
    Chegou(para)
    return
  end
  animacao = { de = de, para = para, inicio = GetTime(), dur = duracao * math.abs(para - de) }
end

local function Animar()
  if not animacao then return end
  local p = (GetTime() - animacao.inicio) / animacao.dur
  if p >= 1 then
    UIParent:SetAlpha(animacao.para)
    local para = animacao.para
    animacao = nil
    Chegou(para)
    return
  end
  p = p * p * (3 - 2 * p) -- suave no começo e no fim
  UIParent:SetAlpha(animacao.de + (animacao.para - animacao.de) * p)
end

-- imediato: a interface voltou de uma vez (combate, saída do jogo): quem tiver
-- trabalho a fazer aos poucos faz tudo já.
local nomeAoAcordar, nomeAoEsconder = {}, {}
local function AvisarQueAcordou(imediato)
  DevolverLeves(true)
  for i, f in ipairs(aoAcordar) do Rodar(nomeAoAcordar[i] or "acordar", f, imediato) end
end

local aoEsconder = {}
local function AvisarQueEscondeu()
  for i, f in ipairs(aoEsconder) do Rodar(nomeAoEsconder[i] or "esconder", f) end
end

---------------------------------------------------------------------------
-- Outros addons que continuam na tela com a interface escondida.
-- Spoken: o player (com a transcrição), o player mínimo, o player do
-- DialogueUI e as legendas. Quando o Spoken muda o player para dentro da
-- janela do DialogueUI, ele já não depende da interface: aí não mexemos.
---------------------------------------------------------------------------

local QUADROS_SPOKEN = { "SpokenPlayerFrame", "SpokenMinimalPlayerFrame", "SpokenSubtitleFrame",
  "SpokenDialogueUIPlayerFrame" }
local mantidos = {}   -- quadro → se ignorava a transparência do pai antes

local function Soltar(f)
  local antes = mantidos[f]
  if antes == nil then return end
  pcall(f.SetIgnoreParentAlpha, f, antes)
  ns.Excecoes[f] = nil
  mantidos[f] = nil
end

local function ManterVisiveis()
  if not (DB and DB.spoken) then return end
  for _, nome in ipairs(QUADROS_SPOKEN) do
    local f = _G[nome]
    if type(f) == "table" and type(f.SetIgnoreParentAlpha) == "function" then
      local ok, pai = pcall(f.GetParent, f)
      local naInterface = ok and pai == UIParent
      if naInterface and mantidos[f] == nil then
        local ok2, antes = pcall(f.IsIgnoringParentAlpha, f)
        mantidos[f] = (ok2 and antes) and true or false
        ns.Excecoes[f] = true
        pcall(f.SetIgnoreParentAlpha, f, true)
      elseif not naInterface and mantidos[f] ~= nil then
        Soltar(f)
      end
    end
  end
end

local function SoltarMantidos()
  for f in pairs(mantidos) do Soltar(f) end
end

local QuandoEscondeu   -- (medição: definida mais abaixo)
local function EsconderAgora(rapido)
  escondida = true
  paradoDesde = nil
  pelaTecla = false
  ociosa = false
  ManterVisiveis()
  AvisarQueEscondeu()
  IrPara(DB.opacidade / 100, rapido and 0.3 or DB.saida)
end
local function Esconder(rapido)
  Medido("esconder", EsconderAgora, rapido)
  if medicao then QuandoEscondeu() end
end

local function AcordarAgora()
  IrPara(1, DB.volta)
  AvisarQueAcordou()
end

-- Interface de volta com fade.
local function Acordar(motivo)
  movendoDesde = nil
  paradoDesde = nil
  pelaTecla = false
  ociosa = false
  ultimaAtividade = GetTime()
  if motivo then motivoAtual = motivo end
  if not escondida then return end
  ultimaVolta = { motivo = motivoAtual, quando = GetTime() }
  escondida = false
  Medido("acordar", AcordarAgora)
end

-- Interface de volta na hora (combate, tela de carregamento, addon desligado).
local function MostrarAgora()
  local estava = escondida or alvo < 1 or animacao ~= nil
  escondida = false
  pelaTecla = false
  ociosa = false
  ultimaAtividade = GetTime()
  movendoDesde = nil
  if estava then
    animacao = nil
    alvo = 1
    UIParent:SetAlpha(1)
    ultimaVolta = { motivo = motivoAtual, quando = GetTime() }
  end
  DevolverTudo()
  if ns.MinimapaRestaurar then pcall(ns.MinimapaRestaurar) end
  if estava then RenovarMinimapa() end
  AvisarQueAcordou(true)
end

local function FormatarSegundos(v)
  return ns.Decimal(v) .. "s"
end

local function Avaliar()
  local agora = GetTime()

  if previaAte then
    if agora < previaAte then
      motivoAtual = L["preview"]
      if not escondida then Esconder() end
      return
    end
    previaAte = nil
    Acordar(L["end of preview"])
  end

  local fora = ForaDeAcao()
  if fora then
    motivoAtual = fora
    if escondida or alvo < 1 then MostrarAgora() end
    movendoDesde = nil
    ultimaAtividade = agora
    return
  end

  local motivo = MotivoParaMostrar()
  if motivo then
    -- Combate, janela etc.: interface de volta, e a contagem recomeça depois.
    Acordar(motivo)
    return
  end

  local andando = EstaMovendo()
  local mexeu = HouveAtividade()
  if andando then ultimaAtividade = agora end

  if escondida then
    local espera = DB.voltarParado or 0
    DevolverLeves(false)
    if ociosa then
      if andando then
        ociosa = false            -- andando: segue como o esconder de sempre
        motivoAtual = L["hidden (walking)"]
      elseif mexeu then
        Acordar(L["you moved the mouse or the camera"])
      else
        motivoAtual = L["hidden (idle; the mouse or the camera brings it back)"]
      end
      return
    end
    if pelaTecla then
      paradoDesde = nil
      motivoAtual = L["hidden by the key (stopping doesn't bring it back)"]
    elseif andando then
      paradoDesde = nil
      motivoAtual = L["hidden (walking)"]
    elseif DB.pesca and Pescando() then
      paradoDesde = nil
      motivoAtual = L["hidden (fishing)"]
    elseif Ocupado() then
      paradoDesde = nil      -- a contagem recomeça quando terminar
      motivoAtual = L["hidden (gathering or casting)"]
    elseif espera <= 0 then
      motivoAtual = L["hidden (comes back with an NPC, combat, a window...)"]
    else
      paradoDesde = paradoDesde or agora
      local parado = agora - paradoDesde
      if parado >= espera then
        Acordar(string.format(L["stood still for %s"], FormatarSegundos(espera)))
      else
        motivoAtual = string.format(L["hidden, standing still for %ds (comes back at %s)"],
          math.floor(parado), FormatarSegundos(espera))
      end
    end
    return
  end

  if andando then
    movendoDesde = movendoDesde or agora
  else
    movendoDesde = nil
  end

  if not movendoDesde then
    local limite = DB.ocioso or 0
    local quieto = agora - ultimaAtividade
    if limite > 0 and quieto >= limite and UIParent:IsShown() then
      Esconder()
      ociosa = true
      motivoAtual = L["hidden (idle; the mouse or the camera brings it back)"]
    elseif limite > 0 and quieto >= 5 then
      motivoAtual = string.format(L["visible · idle for %ds (hides at %ss)"], math.floor(quieto), limite)
    else
      motivoAtual = L["visible"]
    end
  elseif agora - movendoDesde >= DB.tempo then
    -- (com a interface escondida por outro motivo, como Alt+Z ou o DialogueUI, espera)
    if UIParent:IsShown() then
      Esconder()
      motivoAtual = L["hiding"]
    end
  else
    motivoAtual = string.format(L["walking for %ds (hides at %ss)"], math.floor(agora - movendoDesde), DB.tempo)
  end
end

---------------------------------------------------------------------------
-- Motor
---------------------------------------------------------------------------

local motor = CreateFrame("Frame")
local acumulado = 0

local QuadroDaMedicao   -- (medição: definida mais abaixo)
local function PassoDoMotor(dt)
  acumulado = acumulado + dt
  if acumulado >= 0.1 then
    acumulado = 0
    Avaliar()
    if escondida then
      if DB.spoken then ManterVisiveis() else SoltarMantidos() end
      ManterRebeldesSoltos()
      if not DB.mapa or MinimapaMantido() then
        MostrarMapa()
      elseif not animacao then
        EsconderMapa()          -- (opção ligada com a interface já escondida)
        ManterMapaEscondido()
      end
    elseif next(mantidos) and (UIParent:GetAlpha() or 1) >= 0.99 then
      -- a interface já voltou inteira: o Spoken volta a seguir a interface (sem piscar)
      SoltarMantidos()
    end
  end
  Animar()
  if not animacao then VarrerUmPouco() end   -- (durante o fade, nada a mais por quadro)
end

motor:SetScript("OnUpdate", function(_, dt)
  if not DB then return end
  if medicao then
    local ok, erro = pcall(QuadroDaMedicao, dt)
    if not ok then Falhou("nucleo", erro) end
  end
  Rodar("nucleo", PassoDoMotor, dt)
end)

for _, evento in ipairs({ "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED", "PLAYER_STOPPED_MOVING", "PLAYER_LOGOUT" }) do
  motor:RegisterEvent(evento)
end
for _, evento in ipairs({ "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "PLAYER_STARTED_MOVING",
    "UNIT_SPELLCAST_SENT", "PLAYER_TARGET_CHANGED", "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED" }) do
  pcall(motor.RegisterEvent, motor, evento)
end
-- 1.24: o addon se chamava Imersão (pasta Imersao, configurações no ImersaoDB).
-- Na primeira vez, as configurações de lá vêm junto; a pasta antiga, enquanto
-- estiver instalada, só carrega o ImersaoDB (e passa as teclas).
local novoNestaSessao = false

local function Copiar(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = Copiar(x) end
  return t
end

-- destino: a tabela que recebe (nil: cria o TravelLightDB). Devolve se migrou.
local function MigrarDoImersao(destino)
  local antigo = rawget(_G, "ImersaoDB")
  if type(antigo) ~= "table" then return false end
  if destino then
    for k, v in pairs(antigo) do destino[k] = Copiar(v) end
  else
    destino = Copiar(antigo)
    TravelLightDB = destino
  end
  destino.migradoDoImersao = true
  return true
end

local ehEventoNPC = {}
for _, evento in ipairs(EVENTOS_NPC) do
  if pcall(motor.RegisterEvent, motor, evento) then ehEventoNPC[evento] = true end
end

motor:SetScript("OnEvent", function(_, evento, arg1, _, arg3)
  if evento == "UNIT_SPELLCAST_CHANNEL_START" or evento == "UNIT_SPELLCAST_CHANNEL_STOP" then
    if arg1 ~= "player" or not EhPesca(arg3) then return end
    if evento == "UNIT_SPELLCAST_CHANNEL_START" then
      linhaNaAgua = true
    else
      linhaNaAgua = false
    end
    pescaAte = GetTime() + PESCA_FOLGA
    return
  elseif evento == "PLAYER_STARTED_MOVING" then
    FimDaPesca()
    return
  elseif evento == "UNIT_SPELLCAST_SENT" then
    if arg1 == "player" then MarcarAtividade() end
    return
  elseif evento == "PLAYER_TARGET_CHANGED" then
    MarcarAtividade()
    return
  elseif evento == "LOOT_READY" or evento == "LOOT_OPENED" or evento == "LOOT_CLOSED" then
    ultimoSaque = GetTime()
    return
  end
  if evento == "ADDON_LOADED" then
    if arg1 ~= ADDON then return end
    if TravelLightDB == nil then
      novoNestaSessao = true
      MigrarDoImersao()
    end
    TravelLightDB = TravelLightDB or {}
    DB = TravelLightDB
    -- 1.6: "voltar ao parar" (liga/desliga) virou "voltar depois de X s parado".
    if DB.voltarAoParar ~= nil then
      if DB.voltarAoParar == true and DB.voltarParado == nil then DB.voltarParado = 1 end
      DB.voltarAoParar = nil
    end
    for k, v in pairs(PADRAO) do
      if DB[k] == nil then DB[k] = v end
    end
    ultimaAtividade = GetTime()
    return
  end
  if not DB then return end

  if evento == "PLAYER_ENTERING_WORLD" and novoNestaSessao then
    novoNestaSessao = false
    if not DB.migradoDoImersao and MigrarDoImersao(DB) then
      for k, v in pairs(PADRAO) do
        if DB[k] == nil then DB[k] = v end
      end
    end
  end
  if evento == "PLAYER_ENTERING_WORLD" or evento == "PLAYER_LOGOUT" then
    previaAte = nil
    MostrarAgora()
  elseif evento == "PLAYER_REGEN_DISABLED" then
    FimDaPesca()
    -- Combate: tudo de volta na hora (o jogo ainda deixa mexer no minimapa aqui).
    if DB.combate and escondida and not ForaDeAcao() then
      previaAte = nil
      motivoAtual = L["in combat"]
      MostrarAgora()
    end
  elseif evento == "PLAYER_REGEN_ENABLED" then
    if pendenteCombate and not escondida then
      pendenteCombate = false
      DevolverTudo()
    end
  elseif ehEventoNPC[evento] then
    -- (abrir um objeto do mundo, como uma erva ou um baú, não é conversa)
    local saqueRecente = GetTime() - ultimoSaque < 2 or Ocupado()
    if evento == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and saqueRecente then return end
    if DB.npc and not ForaDeAcao() then Acordar(L["talking to an NPC"]) end
  elseif evento == "PLAYER_STOPPED_MOVING" then
    Avaliar()
  end
end)

---------------------------------------------------------------------------
-- Teclas (Bindings.xml): espiar enquanto segura, esconder/mostrar já, ligar/desligar
---------------------------------------------------------------------------

-- Segurando a tecla, a interface aparece rápido; soltando, volta a sumir se estava escondida.
function ns.Espiar(apertou)
  if not DB then return end
  if apertou then
    if espiando then return end
    espiando = true
    if escondida or alvo < 1 then
      espiouComo = pelaTecla and "tecla" or ociosa and "ociosa" or "andando"
      escondida = false
      pelaTecla, ociosa = false, false
      motivoAtual = L["peeking (key held)"]
      IrPara(1, 0.15)
      AvisarQueAcordou()
    else
      espiouComo = nil
    end
    return
  end
  if not espiando then return end
  espiando = false
  local como = espiouComo
  espiouComo = nil
  if como and DB.ativo and not ForaDeAcao() and not MotivoParaMostrar() then
    Esconder(true)
    pelaTecla = como == "tecla"
    ociosa = como == "ociosa"
    HouveAtividade()          -- o mouse que mexeu durante a espiada não conta
    Avaliar()
  else
    ultimaAtividade = GetTime()
  end
end

-- Esconde já (e fica escondida até algo trazer de volta: NPC, combate, janela...), ou mostra.
function ns.AlternarAgora()
  if not DB then return end
  if escondida or alvo < 1 then
    Acordar(L["shown by the key"])
    return
  end
  if not DB.ativo or ForaDeAcao() or MotivoParaMostrar() then return end
  previaAte = nil
  movendoDesde = nil
  Esconder()
  pelaTecla = true
  motivoAtual = L["hidden by the key (stopping doesn't bring it back)"]
end

-- Nomes das teclas em Opções > Atalhos > AddOns.
BINDING_HEADER_TRAVELLIGHT = "Travel Light"
BINDING_NAME_TRAVELLIGHT_PEEK = L["Show the interface while held"]
BINDING_NAME_TRAVELLIGHT_TOGGLE = L["Hide or show the interface now"]
BINDING_NAME_TRAVELLIGHT_ONOFF = L["Turn Travel Light on or off"]
function TravelLight_Peek(estado) ns.Espiar(estado ~= "up") end
function TravelLight_Toggle() ns.AlternarAgora() end
function TravelLight_OnOff() ns.LigarDesligar() end

---------------------------------------------------------------------------
-- Relatório de desempenho
---------------------------------------------------------------------------

NOMES_PARTES = {
  nucleo = L["core (every frame)"],
  esconder = L["start of hiding"],
  acordar = L["start of coming back"],
  bussola = L["compass (every frame)"],
  bussolaPontos = L["compass: finding the points"],
  bussolaDesenho = L["compass: drawing"],
  bussolaSurgir = L["compass: appearing"],
  mundo = L["names and plates (game settings)"],
  camera = L["travel camera"],
  natela = L["parts kept on screen"],
  brilho = L["gathering marker"],
  avisos = L["alerts"],
  minimapa = L["minimap fade"],
  mapaZona = L["zone map"],
  opcoes = L["options window"],
}

local function Ms(v)
  return (string.format("%.2f", v or 0):gsub("%.", ns.DECIMAL or "."))
end

local function MemoriaDoAddon()
  local atualizar = (C_AddOns and C_AddOns.UpdateAddOnMemoryUsage) or UpdateAddOnMemoryUsage
  local ler = (C_AddOns and C_AddOns.GetAddOnMemoryUsage) or GetAddOnMemoryUsage
  if type(atualizar) ~= "function" or type(ler) ~= "function" then return nil end
  pcall(atualizar)
  local ok, kb = pcall(ler, ADDON)
  if ok and type(kb) == "number" then return kb end
end

local function FecharMedicao()
  local m = medicao
  if not m then return end
  medicao = nil
  ns.medindo = false
  profundidade = 0
  local fps = (m.tempo and m.tempo > 0) and (m.quadros / m.tempo) or 0
  Avisar(string.format(L["performance over %ss (%d frames, %d fps on average):"],
    ns.Decimal(GetTime() - m.inicio), m.quadros, math.floor(fps + 0.5)))
  print(string.format(L["  worst frame: %s ms (Travel Light used %s ms of it)"], Ms(m.piorQuadro), Ms(m.nossoNoPior)))
  print(string.format(L["  frames over 25 ms (a visible hitch): %d · Travel Light's heaviest frame: %s ms"],
    m.longos, Ms(m.nossoMaximo)))
  local lista = {}
  for parte, p in pairs(m.partes) do lista[#lista + 1] = { nome = NOMES_PARTES[parte] or parte, p = p } end
  table.sort(lista, function(a, b) return a.p.maximo > b.p.maximo end)
  for i = 1, math.min(#lista, 12) do
    local p = lista[i].p
    print(string.format(L["  %s: at most %s ms · %s ms on average · %d×"], lista[i].nome,
      Ms(p.maximo), Ms(p.total / math.max(1, p.vezes)), p.vezes))
  end
  local depois = MemoriaDoAddon()
  if m.memoria and depois then
    print(string.format(L["  Travel Light's memory: %d KB at the start, %d KB now"], math.floor(m.memoria + 0.5),
      math.floor(depois + 0.5)))
  end
end

QuandoEscondeu = function()
  if medicao then medicao.ate = math.min(medicao.ate, GetTime() + 4) end
end

-- A cada quadro (no motor): fecha a conta do quadro anterior.
QuadroDaMedicao = function(dt)
  local m = medicao
  profundidade = 0
  if m.contando then
    local ms = (dt or 0) * 1000
    m.quadros = m.quadros + 1
    m.tempo = m.tempo + (dt or 0)
    if ms > m.piorQuadro then m.piorQuadro, m.nossoNoPior = ms, m.noQuadro end
    if ms > 25 then m.longos = m.longos + 1 end
    if m.noQuadro > m.nossoMaximo then m.nossoMaximo = m.noQuadro end
  end
  m.contando = true      -- (o primeiro intervalo é de antes da medição)
  m.noQuadro = 0
  if GetTime() >= m.ate then FecharMedicao() end
end

local function IniciarMedicao()
  if not Cronometro then return Avisar(L["this game client can't measure time precisely."]) end
  medicao = { partes = {}, inicio = GetTime(), ate = GetTime() + 30, noQuadro = 0, quadros = 0, tempo = 0,
    piorQuadro = 0, nossoNoPior = 0, nossoMaximo = 0, longos = 0, memoria = MemoriaDoAddon() }
  ns.medindo = true
  Avisar(L["measuring for up to 30 s: walk until the interface hides; the report comes 4 s after it starts fading."])
end

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------

local function Numero(texto, minimo, maximo)
  local n = tonumber(((texto or ""):gsub(",", ".")))
  if not n then return nil end
  if n < minimo then n = minimo elseif n > maximo then n = maximo end
  return n
end

local function Resumo()
  local volta = (DB.voltarParado or 0) > 0
    and string.format(L["comes back after %s standing still"], FormatarSegundos(DB.voltarParado))
    or L["standing still doesn't bring it back"]
  local texto = string.format(L["%s · hides after %ss walking · %s · hidden opacity %d%%"],
    DB.ativo and ("|cff66ff66" .. L["on"] .. "|r") or ("|cffff6666" .. L["off"] .. "|r"),
    DB.tempo, volta, DB.opacidade)
  if (DB.ocioso or 0) > 0 then
    texto = texto .. " · " .. string.format(L["hides after %ss idle"], DB.ocioso)
  end
  return texto
end

function ns.LigarDesligar()
  if not DB then return end
  DB.ativo = not DB.ativo
  if not DB.ativo then MostrarAgora() end
  Avisar(Resumo())
end

-- /tl (ou /travellight). Cada comando tem o nome em inglês e em português
-- (e alguns nomes antigos continuam valendo: time, idle).
local SINONIMOS = {
  options = "opcoes", config = "opcoes",
  compass = "bussola", ["bússola"] = "bussola",
  toggle = "alternar", show = "mostrar", on = "ligar", off = "desligar",
  walk = "andar", time = "andar", tempo = "andar",
  still = "parado", idle = "parado",
  afk = "ocioso", inactive = "ocioso",
  opacity = "opacidade", why = "porque", status = "porque",
  glow = "brilho", perf = "desempenho", performance = "desempenho",
  minimap = "minimapa", help = "ajuda", way = "caminho",
  ["câmera"] = "camera", cam = "camera",
}

local function Ajuda()
  Avisar(L["commands (/tl or /travellight):"])
  print(L["  /tl  opens the options window"])
  print(L["  /tl compass  the compass options (/tl compass test: what the game shares with it here)"])
  print(L["  /tl toggle  turns it on or off (good for a macro)"])
  print(L["  /tl show  brings the interface back (good for a macro)"])
  print(L["  /tl walk 10  seconds walking before it hides"])
  print(L["  /tl still 5  seconds standing still before the interface comes back (0 = never)"])
  print(L["  /tl afk 60  seconds without touching anything before it hides (0 = never)"])
  print(L["  /tl opacity 0  how much of the interface stays visible (0 to 90%)"])
  print(L["  /tl why  shows what is happening right now"])
  print(L["  /tl glow  what the gathering marker sees right now"])
  print(L["  /tl perf  measures how heavy the addon is (walk until the interface hides)"])
  print(L["  /tl way 45.3 67.8 name  puts the map pin there (also /way, if no other addon uses it)"])
  print(L["  /tl camera  turns the travel camera on or off (/tl camera test: try it for 8 s)"])
end

SLASH_TRAVELLIGHT1 = "/tl"
SLASH_TRAVELLIGHT2 = "/travellight"
SlashCmdList["TRAVELLIGHT"] = function(msg)
  if not DB then return end
  local comando, valor = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
  local _, bruto = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")   -- (com maiúsculas: nomes no /tl way)

  comando = SINONIMOS[comando] or comando

  if comando == "" or comando == "opcoes" then
    if ns.AbrirOpcoes then ns.AbrirOpcoes() end
  elseif comando == "bussola" then
    if valor == "test" or valor == "teste" then
      if ns.BussolaTeste then ns.BussolaTeste() end
    elseif ns.AbrirOpcoesBussola then
      ns.AbrirOpcoesBussola()
    end
  elseif comando == "alternar" then
    ns.LigarDesligar()
  elseif comando == "ligar" then
    DB.ativo = true
    Avisar(Resumo())
  elseif comando == "desligar" then
    DB.ativo = false
    MostrarAgora()
    Avisar(Resumo())
  elseif comando == "mostrar" then
    Acordar(L["shown by command"])
  elseif comando == "andar" then
    local n = Numero(valor, 1, 120)
    if not n then return Avisar(L["usage: /tl walk 10 (seconds walking, 1 to 120)"]) end
    DB.tempo = n
    Avisar(Resumo())
  elseif comando == "parado" then
    local n = (valor == "nunca" or valor == "never" or valor == "off") and 0 or Numero(valor, 0, 60)
    if not n then return Avisar(L["usage: /tl still 5 (seconds standing still before it comes back, 1 to 60; 0 = never)"]) end
    DB.voltarParado = math.floor(n + 0.5)
    Avisar(Resumo())
  elseif comando == "ocioso" then
    local n = (valor == "nunca" or valor == "never" or valor == "off") and 0 or Numero(valor, 0, 600)
    if not n then return Avisar(L["usage: /tl afk 60 (seconds without touching anything before it hides; 0 = never)"]) end
    DB.ocioso = math.floor(n + 0.5)
    ultimaAtividade = GetTime()
    Avisar(Resumo())
  elseif comando == "opacidade" then
    local n = Numero(valor, 0, 90)
    if not n then return Avisar(L["usage: /tl opacity 0 (0 to 90%)"]) end
    DB.opacidade = math.floor(n + 0.5)
    Avisar(Resumo())
  elseif comando == "desempenho" then
    if medicao then FecharMedicao() else IniciarMedicao() end
  elseif ns.ComandosExtras and ns.ComandosExtras[comando] then
    ns.ComandosExtras[comando](valor, bruto)
  elseif comando == "porque" then
    Avisar(Resumo())
    Avisar(string.format(L["now: %s · current opacity %d%%"], motivoAtual, math.floor(UIParent:GetAlpha() * 100 + 0.5)))
    if ultimaVolta then
      Avisar(string.format(L["last time it came back: %s (%ds ago)"], ultimaVolta.motivo or "-",
        math.floor(GetTime() - ultimaVolta.quando + 0.5)))
    end
  else
    Ajuda()
  end
end

---------------------------------------------------------------------------
-- Usado pela janela de opções (Opcoes.lua) e pelo aviso de sussurro (Sussurro.lua)
---------------------------------------------------------------------------

ns.PADRAO = PADRAO
function ns.DB() return DB end
function ns.Motivo() return motivoAtual end
function ns.MostrarAgora() MostrarAgora() end
function ns.Escondida() return escondida end
function ns.Espiando() return espiando end
function ns.AoAcordar(f, nome) table.insert(aoAcordar, f); nomeAoAcordar[#aoAcordar] = nome end
function ns.AoEsconder(f, nome) table.insert(aoEsconder, f); nomeAoEsconder[#aoEsconder] = nome end

-- Esconde a interface por alguns segundos para ver como fica.
function ns.Previsualizar(segundos)
  if not DB then return end
  movendoDesde = nil
  previaAte = GetTime() + (tonumber(segundos) or (DB.saida + 1.5))
end

-- Depois de mudar uma opção: aplica já.
function ns.Reaplicar()
  if not DB then return end
  if not DB.ativo then MostrarAgora() end
  if not DB.mapa or MinimapaMantido() then MostrarMapa() end
  if ns.MinimapaReaplicar then pcall(ns.MinimapaReaplicar) end
  Avaliar()
  if ns.MundoReaplicar then pcall(ns.MundoReaplicar) end
  if ns.NaTelaReaplicar then pcall(ns.NaTelaReaplicar) end
  if ns.BrilhoReaplicar then pcall(ns.BrilhoReaplicar) end
  if ns.MapaZonaReaplicar then pcall(ns.MapaZonaReaplicar) end
  if ns.CameraReaplicar then pcall(ns.CameraReaplicar) end
end

-- Exposto para testes.
ns._interno = {
  Avaliar = Avaliar,
  Animar = Animar,
  Motivo = function() return motivoAtual end,
  DB = function() return DB end,
  Rebeldes = function() return rebeldes end,
  MapaEscondido = function() return mapaEscondido end,
  Escondida = function() return escondida end,
  Pescando = function() return Pescando() end,
  PelaTecla = function() return pelaTecla end,
  Ociosa = function() return ociosa end,
  Ociosidade = function() return GetTime() - ultimaAtividade end,
  UltimaVolta = function() return ultimaVolta end,
  Mantidos = function() return mantidos end,
  Leves = function() return leves end,
  Medicao = function() return medicao end,
  FecharMedicao = function() FecharMedicao() end,
}

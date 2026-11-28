-- Travel Light — avisos no lugar do chat.
-- Com a interface escondida, um sussurro recebido, um ataque à região onde
-- você está (canal Defesa Local: "Ventobravo está sob ataque!") ou o que veio
-- de uma erva, de um minério ou de um peixe aparece num aviso pequeno no lugar
-- do chat, no visual da bússola: um filete fino no topo que some para a
-- direita, com brilho leve e um losango na ponta, título na fonte serifada,
-- um ícone antes do texto e um fundo escuro que se dissolve. Cada tipo tem a
-- sua cor: roxo no sussurro, azul-piscina no Battle.net, vermelho no ataque e
-- bronze nas coletas. Tudo da pasta Media do próprio addon. O aviso fica fora
-- do UIParent, por isso aparece mesmo com a interface transparente. Some
-- sozinho, com um clique, ou quando a interface volta.

local _, ns = ...
local L = ns.L

local MAX_AVISOS = 3
local DURACAO = 8          -- segundos na tela
local DURACAO_ATAQUE = 12
local DURACAO_COLETA = 6
local REPETIDO = 30        -- segundos: o mesmo ataque repetido no canal não vira outro aviso
local DEFESA_LOCAL = 22    -- zoneChannelID fixo do canal Defesa Local
local ENTRADA, SAIDA = 0.2, 0.6

local MIDIA = "Interface\\AddOns\\TravelLight\\Media\\"
local SERIFADA = ns.SERIFA and (MIDIA .. "Marcellus-Regular.ttf") or (STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF")
-- os mesmos tons da bússola: o fio da linha e o bronze aceso
local FIO = { 0.92, 0.73, 0.51 }
local BRONZE = { 0.92, 0.69, 0.39 }
local BRONZE_CLARO = "|cffebb063"
local VERMELHO = "|cfffa6b4d"
local FIO_ATAQUE = { 0.98, 0.42, 0.30 }
local PERGAMINHO = { 0.93, 0.85, 0.68 }
local PERGAMINHO_HEX = "|cffedd9ad"

local container
local livres, ativos = {}, {}   -- ativos[1] = o mais novo (embaixo)

-- Gradiente de cor/transparência (API nova com CreateColor; a antiga como reserva).
local function Gradiente(tex, orientacao, r, g, b, deA, paraA)
  tex:SetColorTexture(1, 1, 1, 1)
  if CreateColor and tex.SetGradient then
    local ok = pcall(tex.SetGradient, tex, orientacao, CreateColor(r, g, b, deA), CreateColor(r, g, b, paraA))
    if ok then return end
  end
  if tex.SetGradientAlpha then
    tex:SetGradientAlpha(orientacao, r, g, b, deA, r, g, b, paraA)
  else
    tex:SetColorTexture(r, g, b, (deA + paraA) / 2)
  end
end

-- A fonte serifada só carrega quando um texto visível pede por ela.
local function TentarSerifa(fs)
  local ok, aceitou = pcall(fs.SetFont, fs, SERIFADA, 14, "")
  if ok and aceitou then
    fs.serifaPendente = nil
    return true
  end
  fs.serifaPendente = true
  return false
end

local function Hex(r, g, b)
  return string.format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5),
    math.floor(b * 255 + 0.5))
end

-- Cor de cada aviso (filete, brilho, losango, título e ícone): roxo do
-- sussurro, azul-piscina do Battle.net (as cores do seu chat, quando ele tem),
-- vermelho do ataque e bronze das coletas.
local COR_SUSSURRO = { 1, 0.5, 1 }
local COR_BNET = { 0, 0.98, 0.96 }

local function CorDoTipo(tipo)
  local info = ChatTypeInfo and ChatTypeInfo[tipo]
  if info and type(info.r) == "number" then return { info.r, info.g, info.b } end
  return tipo == "BN_WHISPER" and COR_BNET or COR_SUSSURRO
end

-- Ícone dentro do texto, tingido na cor do aviso (os desenhos são brancos).
local function IconeEmLinha(arquivo, cor)
  local function c(v) return math.floor(v * 255 + 0.5) end
  return string.format("|T%s%s:16:16:0:0:64:64:0:64:0:64:%d:%d:%d|t ", MIDIA, arquivo, c(cor[1]), c(cor[2]), c(cor[3]))
end

local function Container()
  if container then return container end
  -- Sem pai: não herda a transparência da interface escondida.
  container = CreateFrame("Frame", "TravelLightAlerts", nil)
  container:SetFrameStrata("HIGH")
  container:SetSize(320, 10)
  return container
end

-- No lugar da janela de chat (se o FlareUI estiver instalado, no quadro que
-- ele desenha em volta do chat; sem ele, na própria janela).
local function Posicionar()
  local c = Container()
  local escala = UIParent:GetEffectiveScale()
  c:SetScale(escala)
  c:ClearAllPoints()
  local chat = _G.DEFAULT_CHAT_FRAME or _G.ChatFrame1
  local skin = chat and chat.FlareUI_Skin
  local ancora = (type(skin) == "table" and skin) or chat
  if ancora and ancora.GetWidth then
    c:SetPoint("BOTTOMLEFT", ancora, "BOTTOMLEFT", 0, 0)
    local largura = (ancora:GetWidth() or 0) * ancora:GetEffectiveScale() / escala
    c:SetWidth(math.max(260, math.min(largura, 460)))
  else
    c:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 32, 110)
    c:SetWidth(360)
  end
end

local function Reempilhar()
  for i, f in ipairs(ativos) do
    f:ClearAllPoints()
    if i == 1 then
      f:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 0, 0)
      f:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
    else
      f:SetPoint("BOTTOMLEFT", ativos[i - 1], "TOPLEFT", 0, 4)
      f:SetPoint("BOTTOMRIGHT", ativos[i - 1], "TOPRIGHT", 0, 4)
    end
  end
end

local function Liberar(f)
  f:Hide()
  f:SetScript("OnUpdate", nil)
  for i, a in ipairs(ativos) do
    if a == f then table.remove(ativos, i) break end
  end
  table.insert(livres, f)
  Reempilhar()
end

local function AoAtualizar(f)
  if f.titulo.serifaPendente then TentarSerifa(f.titulo) end
  local t = GetTime() - f.nasceu
  if f.saindo then
    local p = (GetTime() - f.saindo) / SAIDA
    if p >= 1 then Liberar(f) return end
    f:SetAlpha(f.alphaSaida * (1 - p))
  elseif t < ENTRADA then
    f:SetAlpha(t / ENTRADA)
  elseif t >= (f.duracao or DURACAO) and not f:IsMouseOver() then
    f.saindo = GetTime()
    f.alphaSaida = f:GetAlpha()
  else
    f:SetAlpha(1)
  end
end

local Rodar = ns.Rodar or function(_, f, ...) pcall(f, ...) end   -- (protegido e medido: TravelLight.lua)
local function AoAtualizarMedido(f) Rodar("avisos", AoAtualizar, f) end

local function Fechar(f, rapido)
  if not f.saindo then
    f.saindo = GetTime() - (rapido and SAIDA * 0.6 or 0)
    f.alphaSaida = f:GetAlpha()
  end
end

local function NovoAviso()
  local f = table.remove(livres)
  if f then return f end
  f = CreateFrame("Button", nil, Container())
  f:SetHeight(56)
  f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  f:SetScript("OnClick", function(self) Fechar(self) end)

  -- fundo escuro: firme na esquerda (onde está o texto), dissolvendo à direita
  f.fundo = f:CreateTexture(nil, "BACKGROUND")
  f.fundo:SetPoint("TOPLEFT", 0, 0)
  f.fundo:SetPoint("BOTTOMLEFT", 0, 0)
  f.fundo:SetPoint("RIGHT", f, "CENTER", 40, 0)
  f.fundo:SetColorTexture(0, 0, 0, 0.62)
  f.esmaecer = f:CreateTexture(nil, "BACKGROUND")
  f.esmaecer:SetPoint("TOPLEFT", f.fundo, "TOPRIGHT", 0, 0)
  f.esmaecer:SetPoint("BOTTOMRIGHT", 0, 0)
  Gradiente(f.esmaecer, "HORIZONTAL", 0, 0, 0, 0.62, 0)

  -- o filete no topo, como a linha da bússola: brilho, fio e losango na ponta
  f.brilho = f:CreateTexture(nil, "BORDER")
  f.brilho:SetTexture(MIDIA .. "Brilho.tga")
  f.brilho:SetPoint("LEFT", f, "TOPLEFT", -6, 0)
  f.brilho:SetPoint("RIGHT", f, "TOPRIGHT", -40, 0)
  f.brilho:SetHeight(12)
  f.fio = f:CreateTexture(nil, "ARTWORK")
  f.fio:SetPoint("TOPLEFT", 8, 0)
  f.fio:SetPoint("TOPRIGHT", 0, 0)
  f.fio:SetHeight(1)
  f.losango = f:CreateTexture(nil, "OVERLAY")
  f.losango:SetTexture(MIDIA .. "Losango.tga")
  f.losango:SetSize(11, 11)
  f.losango:SetPoint("CENTER", f, "TOPLEFT", 4, 0)

  f.titulo = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  f.titulo:SetShadowColor(0, 0, 0, 0.9)
  f.titulo:SetShadowOffset(1, -1)
  f.titulo:SetPoint("TOPLEFT", 12, -9)
  f.titulo:SetPoint("RIGHT", -12, 0)
  f.titulo:SetJustifyH("LEFT")
  f.titulo:SetWordWrap(false)

  f.texto = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  f.texto:SetPoint("TOPLEFT", f.titulo, "BOTTOMLEFT", 0, -4)
  f.texto:SetPoint("RIGHT", -12, 0)
  f.texto:SetJustifyH("LEFT")
  f.texto:SetJustifyV("TOP")
  f.texto:SetTextColor(PERGAMINHO[1], PERGAMINHO[2], PERGAMINHO[3])
  if f.texto.SetMaxLines then f.texto:SetMaxLines(3) end

  f.dica = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  f.dica:SetPoint("TOPRIGHT", -12, -11)
  return f
end

-- Pinta o filete, o brilho e o losango na cor do aviso (bronze, ou vermelho no ataque).
local function Visual(f, cor)
  cor = cor or FIO
  f.cor = cor
  Gradiente(f.fio, "HORIZONTAL", cor[1], cor[2], cor[3], 0.95, 0)
  f.brilho:SetVertexColor(cor[1], cor[2], cor[3], 0.35)
  f.losango:SetVertexColor(cor[1], cor[2], cor[3], 1)
  TentarSerifa(f.titulo)
end

local function TeclaResponder()
  local tecla = GetBindingKey and GetBindingKey("REPLY")
  if type(tecla) == "string" and tecla ~= "" then
    return (GetBindingText and GetBindingText(tecla)) or tecla
  end
end

local function AjustarAltura(f)
  local altura = 10 + (f.titulo:GetStringHeight() or 14) + 4 + (f.texto:GetStringHeight() or 14) + 12
  f:SetHeight(math.max(52, math.min(altura, 110)))
end

-- Monta e mostra um aviso.
local function Mostrar(titulo, texto, dica, corBorda, duracao)
  Posicionar()
  local f = NovoAviso()
  Visual(f, corBorda)
  f.titulo:SetText(titulo)
  f.texto:SetText(texto)
  f.dica:SetText(dica or "")
  f.titulo:SetPoint("RIGHT", f.dica, "LEFT", -8, 0)
  f.duracao = duracao or DURACAO
  f.coleta, f.lista = nil, nil
  AjustarAltura(f)

  f.nasceu = GetTime()
  f.saindo = nil
  f:SetAlpha(0)
  f:SetScript("OnUpdate", AoAtualizarMedido)
  f:Show()

  table.insert(ativos, 1, f)
  while #ativos > MAX_AVISOS do Liberar(ativos[#ativos]) end
  Reempilhar()
  return f
end

-- Sussurro. nome e texto podem ser nil (mensagem protegida pelo jogo).
function ns.MostrarSussurro(nome, texto, tipo)
  tipo = tipo or "WHISPER"
  local cor = CorDoTipo(tipo)
  local hex = Hex(cor[1], cor[2], cor[3])
  local titulo
  if nome and nome ~= "" then
    titulo = hex .. string.format(L["Whisper from %s"], nome) .. "|r"
  else
    titulo = hex .. L["Whisper received"] .. "|r"
  end
  local icone = IconeEmLinha(tipo == "BN_WHISPER" and "Conversa.tga" or "Sussurro.tga", cor)
  local tecla = TeclaResponder()
  return Mostrar(titulo, icone .. (texto or L["Open the chat to read the message."]),
    tecla and string.format(L["%s to reply"], tecla),
    cor, DURACAO)
end

-- Ataque à região. lugar e texto podem ser nil.
function ns.MostrarAtaque(lugar, texto)
  -- "Ventobravo" + "Ventobravo está sob ataque!": não repete o lugar no título
  if lugar and texto and texto:find(lugar, 1, true) then lugar = nil end
  local titulo = L["Under attack"]
  if lugar and lugar ~= "" then titulo = titulo .. "  ·  " .. lugar end
  local corpo = IconeEmLinha("Ataque.tga", FIO_ATAQUE) .. (texto or L["The area you are in is under attack."])
  return Mostrar(VERMELHO .. titulo .. "|r", corpo, nil, FIO_ATAQUE, DURACAO_ATAQUE)
end

-- Coleta: tipo = "erva" | "minerio" | "couro" | "pesca"; itens = { { icone, nome, qtd, qualidade }, ... }.
-- Colher de novo enquanto o aviso do mesmo tipo está na tela soma no mesmo aviso.
local TITULO_COLETA = { erva = L["Herbalism"], minerio = L["Mining"], couro = L["Skinning"], pesca = L["Fishing"] }
local LINHAS_COLETA = 3

local function CorDaQualidade(q)
  if type(q) ~= "number" or q == 1 then return PERGAMINHO_HEX end   -- comum: no tom do aviso
  if C_Item and C_Item.GetItemQualityColor then
    local ok, r, g, b = pcall(C_Item.GetItemQualityColor, q)
    if ok and type(r) == "number" then return Hex(r, g, b) end
  end
  local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  if type(c) == "table" and c.r then return Hex(c.r, c.g, c.b) end
  return PERGAMINHO_HEX
end

local function LinhaDoItem(it)
  local icone = it.icone and ("|T" .. it.icone .. ":16:16:0:0:64:64:5:59:5:59|t ") or ""
  local qtd = (it.qtd or 1) > 1 and ("  " .. BRONZE_CLARO .. "×" .. it.qtd .. "|r") or ""
  return icone .. CorDaQualidade(it.qualidade) .. it.nome .. "|r" .. qtd
end

local function TextoDaColeta(lista)
  local linhas = {}
  for i, it in ipairs(lista) do
    if i == LINHAS_COLETA and #lista > LINHAS_COLETA then
      linhas[i] = "|cffaaaaaa" .. string.format(L["and %d more items"], #lista - i + 1) .. "|r"
      break
    end
    linhas[i] = LinhaDoItem(it)
  end
  return table.concat(linhas, "\n")
end

local function Somar(lista, itens)
  for _, novo in ipairs(itens) do
    local junto
    for _, it in ipairs(lista) do
      if it.nome == novo.nome then junto = it break end
    end
    if junto then
      junto.qtd = (junto.qtd or 1) + (novo.qtd or 1)
    else
      lista[#lista + 1] = { icone = novo.icone, nome = novo.nome, qtd = novo.qtd or 1, qualidade = novo.qualidade }
    end
  end
end

function ns.MostrarColeta(tipo, itens)
  if type(itens) ~= "table" or #itens == 0 then return end
  local f = ativos[1]
  if f and f.coleta == tipo and not f.saindo then
    Somar(f.lista, itens)
    f.texto:SetText(TextoDaColeta(f.lista))
    AjustarAltura(f)
    f.nasceu = GetTime() - ENTRADA      -- recomeça a contagem, sem piscar
    return f
  end
  local lista = {}
  Somar(lista, itens)
  f = Mostrar(BRONZE_CLARO .. (TITULO_COLETA[tipo] or L["Gathering"]) .. "|r", TextoDaColeta(lista), nil, nil, DURACAO_COLETA)
  f.coleta, f.lista = tipo, lista
  return f
end

function ns.EsconderSussurros()
  for _, f in ipairs(ativos) do Fechar(f, true) end
end

local function Valor(v)
  if v == nil then return nil end
  if issecretvalue and issecretvalue(v) then return nil end
  if type(v) ~= "string" then return nil end
  return v
end

local function NomeCurto(nome)
  if not nome then return nil end
  if Ambiguate then
    local ok, curto = pcall(Ambiguate, nome, "short")
    if ok and type(curto) == "string" then return curto end
  end
  return nome
end

-- "LocalDefense - Stormwind City" / "DefesaLocal - Ventobravo" → "Ventobravo"
local function LugarDoCanal(canal)
  canal = Valor(canal)
  if not canal then return nil end
  local lugar = canal:match("%s+%-%s+(.+)$")
  if lugar and lugar ~= "" then return lugar end
end

-- Mensagens de ataque que o jogo às vezes manda como mensagem de sistema.
local PADROES_ATAQUE = { "under attack", "sob ataque", "sendo atacad" }
local function PareceAtaque(texto)
  local t = texto and texto:lower()
  if not t then return false end
  for _, p in ipairs(PADROES_ATAQUE) do
    if t:find(p, 1, true) then return true end
  end
  return false
end

local ultimos = {}   -- texto do ataque → GetTime() do último aviso
local function AvisarAtaque(lugar, texto)
  local chave = texto or lugar or "?"
  local agora = GetTime()
  if ultimos[chave] and agora - ultimos[chave] < REPETIDO then return end
  ultimos[chave] = agora
  pcall(ns.MostrarAtaque, lugar, texto)
end

-- (com o chat na tela, sussurros e ataques já aparecem nele)
local function PodeAvisar(db, chave)
  if ns.NaTelaMantem and ns.NaTelaMantem("chat") then return false end
  return db and db.ativo and db[chave] and ns.Escondida and ns.Escondida()
end

local eventos = CreateFrame("Frame")
eventos:RegisterEvent("CHAT_MSG_WHISPER")
for _, evento in ipairs({ "CHAT_MSG_BN_WHISPER", "CHAT_MSG_CHANNEL", "CHAT_MSG_SYSTEM" }) do
  pcall(eventos.RegisterEvent, eventos, evento)
end
eventos:SetScript("OnEvent", function(_, evento, texto, nome, _, canal, _, _, idCanal, _, nomeBase)
  local db = ns.DB and ns.DB()
  if evento == "CHAT_MSG_CHANNEL" then
    -- Só o canal Defesa Local (o da região onde você está). O id e o nome do
    -- canal nunca são protegidos; o texto pode ser, aí o aviso fica genérico.
    if (issecretvalue and issecretvalue(idCanal)) or idCanal ~= DEFESA_LOCAL then return end
    if not PodeAvisar(db, "ataque") then return end
    AvisarAtaque(LugarDoCanal(nomeBase) or LugarDoCanal(canal), Valor(texto))
    return
  elseif evento == "CHAT_MSG_SYSTEM" then
    local t = Valor(texto)
    if t and PareceAtaque(t) and PodeAvisar(db, "ataque") then AvisarAtaque(nil, t) end
    return
  end
  if not PodeAvisar(db, "sussurro") then return end
  local t, n = Valor(texto), Valor(nome)
  if not t then n = nil end   -- protegido: só avisa que chegou
  local tipo = evento == "CHAT_MSG_BN_WHISPER" and "BN_WHISPER" or "WHISPER"
  pcall(ns.MostrarSussurro, tipo == "WHISPER" and NomeCurto(n) or n, t, tipo)
end)

---------------------------------------------------------------------------
-- Coletas. Quando o saque abre, vê se veio de uma erva, de um minério (item de
-- comércio tirado de um objeto do mundo) ou da pesca, e guarda os itens. Ao
-- fechar, avisa o que você pegou de fato. Enquanto esse saque está aberto, a
-- janela dele não traz a interface de volta (ns.SaqueDeColeta, lido pelo
-- TravelLight.lua).
---------------------------------------------------------------------------

local CLASSE_COMERCIO = (Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods) or 7
local SUB_ERVA = (Enum and Enum.ItemTradeGoodsSubclass and Enum.ItemTradeGoodsSubclass.Herb) or 9
local SUB_METAL = (Enum and Enum.ItemTradeGoodsSubclass and Enum.ItemTradeGoodsSubclass.MetalAndStone) or 7

local saque   -- { tipo, auto, itens = { [slot] = item }, tirados = { [slot] = true } }
local esfolouAte = 0   -- GetTime() até quando um saque é do esfolamento (logo depois de esfolar)
local ESFOLAR = { [8613] = true, [8617] = true, [8618] = true, [10768] = true }

local function NomeDeEsfolar()
  if C_Spell and C_Spell.GetSpellName then
    local ok, nome = pcall(C_Spell.GetSpellName, 8613)
    if ok and type(nome) == "string" then return nome end
  end
end

local function EhEsfolar(magia)
  if magia == nil or (issecretvalue and issecretvalue(magia)) then return false end
  if ESFOLAR[magia] then return true end
  local nome = NomeDeEsfolar()
  if not (nome and C_Spell and C_Spell.GetSpellName) then return false end
  local ok, outro = pcall(C_Spell.GetSpellName, magia)
  return ok and outro == nome
end

local function Segredo(v) return issecretvalue and issecretvalue(v) end

local function Numero(v)
  if v == nil or Segredo(v) or type(v) ~= "number" then return nil end
  return v
end

local function Chamar(f, ...)
  if type(f) ~= "function" then return nil end
  local r = { pcall(f, ...) }
  if not r[1] then return nil end
  return unpack(r, 2)
end

local function TipoDoItem(link)
  if not (Valor(link) and C_Item and C_Item.GetItemInfoInstant) then return nil end
  local ok, _, _, _, _, _, classe, sub = pcall(C_Item.GetItemInfoInstant, link)
  if not ok or Numero(classe) ~= CLASSE_COMERCIO then return nil end
  sub = Numero(sub)
  if sub == SUB_ERVA then return "erva" end
  if sub == SUB_METAL then return "minerio" end
end

-- Planta e veio são objetos do mundo; bichos e caixas não contam. Sem como saber, aceita.
local function DeObjeto(slot)
  if not GetLootSourceInfo then return true end
  local guid = Valor(Chamar(GetLootSourceInfo, slot))
  if not guid then return true end
  return guid:find("^GameObject") ~= nil
end

local function EhPesca()
  if IsFishingLoot then
    local sim = Chamar(IsFishingLoot)
    return not Segredo(sim) and sim == true
  end
  return ns.Pescando and ns.Pescando() or false
end

local function SaqueAutomatico(arg)
  if type(arg) == "boolean" and not Segredo(arg) then return arg end
  local auto = GetCVarBool and Chamar(GetCVarBool, "autoLootDefault")
  if Segredo(auto) then auto = nil end
  local trocar = IsModifiedClick and Chamar(IsModifiedClick, "AUTOLOOTTOGGLE")
  if Segredo(trocar) then trocar = nil end
  return (auto and true or false) ~= (trocar and true or false)
end

local function IconeValido(icone)
  if Segredo(icone) then return nil end
  if type(icone) == "number" or (type(icone) == "string" and icone ~= "") then return icone end
end

-- O saque de uma coleta é reconhecido com a interface escondida, com ou sem o
-- aviso ligado: é isso que impede a janela de trazer a interface de volta.
local function Escondida(db)
  return db and db.ativo and ns.Escondida and ns.Escondida()
end

-- O aviso da coleta (o chat na tela não muda isso: ele não mostra o saque desse jeito).
local function AvisarColeta(db)
  return Escondida(db) and db.coleta
end

local function AoAbrirSaque(arg)
  if saque and GetTime() - saque.quando < 60 then return end   -- LOOT_READY e LOOT_OPENED do mesmo saque
  saque = nil
  local db = ns.DB and ns.DB()
  if not Escondida(db) then return end
  local total = Numero(Chamar(GetNumLootItems)) or 0
  if total == 0 then return end
  local tipo
  for slot = 1, total do
    local t = TipoDoItem(Chamar(GetLootSlotLink, slot))
    if t and DeObjeto(slot) then tipo = t break end
  end
  if not tipo and GetTime() < esfolouAte then
    tipo = "couro"
    esfolouAte = 0
  end
  if not tipo and EhPesca() then tipo = "pesca" end
  if not tipo then return end
  saque = { tipo = tipo, auto = SaqueAutomatico(arg), itens = {}, tirados = {}, quando = GetTime() }
  for slot = 1, total do
    local icone, nome, qtd, _, qualidade = Chamar(GetLootSlotInfo, slot)
    nome = Valor(nome)
    if nome then nome = nome:gsub("\n", " ") end
    if nome and nome ~= "" then
      saque.itens[slot] = { icone = IconeValido(icone), nome = nome, qtd = Numero(qtd) or 1, qualidade = Numero(qualidade) }
    end
  end
end

local function AoFecharSaque()
  local s = saque
  saque = nil
  if not s then return end
  local pegos = {}
  for slot, it in pairs(s.itens) do
    if s.tirados[slot] then pegos[#pegos + 1] = { slot = slot, item = it } end
  end
  if #pegos == 0 or not AvisarColeta(ns.DB and ns.DB()) then return end
  table.sort(pegos, function(a, b) return a.slot < b.slot end)
  local itens = {}
  for i, p in ipairs(pegos) do itens[i] = p.item end
  pcall(ns.MostrarColeta, s.tipo, itens)
end

-- "auto" (a janela nem precisa aparecer) ou "manual" (aparece sozinha); nil fora de uma coleta.
function ns.SaqueDeColeta()
  if saque then return saque.auto and "auto" or "manual" end
end

local saques = CreateFrame("Frame")
for _, evento in ipairs({ "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_CLOSED", "UNIT_SPELLCAST_SUCCEEDED" }) do
  pcall(saques.RegisterEvent, saques, evento)
end
saques:SetScript("OnEvent", function(_, evento, arg1, _, arg3)
  if evento == "UNIT_SPELLCAST_SUCCEEDED" then
    -- esfolou: o saque que abrir logo em seguida é couro
    if arg1 == "player" and EhEsfolar(arg3) then esfolouAte = GetTime() + 4 end
    return
  elseif evento == "LOOT_SLOT_CLEARED" then
    local slot = Numero(arg1)
    if saque and slot then saque.tirados[slot] = true end
  elseif evento == "LOOT_CLOSED" then
    AoFecharSaque()
  else
    local ok = pcall(AoAbrirSaque, arg1)
    if not ok then saque = nil end
  end
end)

-- A interface voltou: o chat já mostra o sussurro.
if ns.AoAcordar then ns.AoAcordar(ns.EsconderSussurros, "avisos") end

ns._sussurros = function() return ativos, container, saque end

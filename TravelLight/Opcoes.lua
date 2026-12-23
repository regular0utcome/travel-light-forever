-- Travel Light — janela de configurações: uma janela só, com guias na barra
-- lateral (Geral, Esconder, Voltar, Na tela, No mundo, Câmera, Avisos, Bússola,
-- Marcadores, Serviços, Mapa e addons). Abre por /tl (ou /tl bussola, já na guia da bússola), pelo menu
-- Opções > AddOns do jogo ou pelo botão de addons do minimapa.

local _, ns = ...
local L = ns.L
local UI = ns.UI

local MIDIA = "Interface\\AddOns\\TravelLight\\Media\\"
local LARGURA, ALTURA = 840, 580
local COL_A, COL_B, COL_LARGURA = 0, 322, 290

local janela

local function DB() return ns.DB() end

local function Segundos(v)
  return ns.Decimal(v) .. " s"
end

local function Porcento(v) return v .. "%" end

local function Versao()
  local f = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  if type(f) ~= "function" then return "" end
  local ok, v = pcall(f, "TravelLight", "Version")
  return ok and type(v) == "string" and ("v" .. v) or ""
end

local function AtlasExiste(atlas)
  if not (C_Texture and C_Texture.GetAtlasInfo) then return false end
  local ok, info = pcall(C_Texture.GetAtlasInfo, atlas)
  return ok and info ~= nil
end

---------------------------------------------------------------------------
-- Ler e mudar opções. Cada guia guarda as chaves que usa, para o
-- "Restaurar padrões" mexer só nelas.
---------------------------------------------------------------------------

local chavesDaAba = {}
local abaSendoMontada

local function Ler(chave)
  if abaSendoMontada then
    chavesDaAba[abaSendoMontada] = chavesDaAba[abaSendoMontada] or {}
    chavesDaAba[abaSendoMontada][chave] = true
  end
  return function() return DB()[chave] end
end

local function Mudar(chave)
  return function(v)
    DB()[chave] = v
    ns.Reaplicar()
    if ns.BussolaReaplicar then ns.BussolaReaplicar() end
  end
end

local function MudarMapaZona(chave)
  return function(v)
    DB()[chave] = v
    if ns.MapaZonaReaplicar then ns.MapaZonaReaplicar() end
    if janela then UI.Atualizar(janela) end
  end
end

local function Distancia(jardas)
  if DB().bussolaUnidade == "jd" then return string.format(L["%d yd"], jardas) end
  return math.floor(jardas * 0.9144 + 0.5) .. " m"
end

local function RestaurarAba(id)
  local db = DB()
  for chave in pairs(chavesDaAba[id] or {}) do
    local padrao = ns.PADRAO[chave]
    if padrao == nil and ns.PADRAO_BUSSOLA then padrao = ns.PADRAO_BUSSOLA[chave] end
    if padrao ~= nil then db[chave] = padrao end
  end
  ns.Reaplicar()
  if ns.BussolaReaplicar then ns.BussolaReaplicar() end
  if ns.MapaZonaReaplicar then ns.MapaZonaReaplicar() end
  UI.Atualizar(janela)
end

---------------------------------------------------------------------------
-- Guias
---------------------------------------------------------------------------

local ABAS = {
  { id = "geral", nome = L["General"], titulo = "Travel Light",
    descricao = L["The interface fades out while you explore and comes back when you need it, with a discreet compass at the top of the screen."] },
  { id = "esconder", nome = L["Hiding"], titulo = L["Hiding the interface"],
    descricao = L["How long you walk before the interface leaves, and how it leaves."] },
  { id = "voltar", nome = L["Bringing it back"], titulo = L["Bringing the interface back"],
    descricao = L["What brings the interface back while it is hidden, and where the addon stays off."] },
  { id = "natela", nome = L["On screen"], titulo = L["What stays on screen"],
    descricao = L["With the interface hidden, these parts stay visible. You can also point at any other part of the interface."] },
  { id = "mundo", nome = L["In the world"], titulo = L["Names, plates and gathering"],
    descricao = L["With the interface hidden, the world gets cleaner too. And what you can gather within reach can sparkle."] },
  { id = "camera", nome = L["Camera"], titulo = L["Travel camera"],
    descricao = L["While the interface is hidden, the camera pulls back a little and slowly tilts toward the horizon. It comes back with the interface."] },
  { id = "avisos", nome = L["Alerts"], titulo = L["Alerts where the chat is"],
    descricao = L["With the interface hidden, what matters shows up in a small alert and fades on its own."] },
  { id = "bussola", nome = L["Compass"], titulo = L["Compass"],
    descricao = L["The bar at the top of the screen. While this tab is open, the compass stays visible so you can see each change."] },
  { id = "marcadores", nome = L["Markers"], titulo = L["What shows on the compass"],
    descricao = L["Beams point to what matters most; the small icons show their name and distance when you look at them."] },
  { id = "servicos", nome = L["Services"], titulo = L["Services nearby"],
    descricao = L["The nearest of each service shows up on the compass with the minimap's icon: look at it to see the name and the distance."] },
  { id = "mapa", nome = L["Map and addons"], titulo = L["Zone map and other addons"],
    descricao = L["The zone map (Shift+M) in immersive mode, and other addons that stay on screen."] },
}

local function Previa(coluna)
  coluna:Botao(L["Preview"], function() ns.Previsualizar() end, 160,
    L["Hides the interface for a few seconds so you can see how it looks."])
end

local function MontarGeral(p)
  UI.Ilustracao(p, 0, p.y + 4, "IlustraGeral.tga", 512, 128, {
    { texto = L["You walk with the whole interface"], x = 6, y = 92, largura = 150 },
    { texto = L["After a few seconds, only the world and the compass"], x = 181, y = 92, largura = 150 },
    { texto = L["Talk, fight or stop: it comes back"], x = 356, y = 92, largura = 150 },
  })
  local a = UI.Coluna(p, COL_A, p.y + 146, COL_LARGURA)
  a:Caixa(L["Enabled"], Ler("ativo"), Mudar("ativo"), L["When off, the interface always stays visible."])
  a:Espaco(4)
  Previa(a)
  a:Espaco(8)
  a:Texto("|cffaaaaaa" .. L["Credits"] .. "|r", "GameFontNormalSmall", 16)
  a:Texto(L["Marcellus font by Astigmatic (SIL OFL). Herb and ore spots from GatherMate2 (GPL). Inns from the cMaNGOS database (GPL)."],
    "GameFontDisableSmall", 44)

  local b = UI.Coluna(p, COL_B, p.y + 146, COL_LARGURA)
  b:Secao(L["Commands"])
  local function Comando(cmd, texto)
    b:Texto("|cffebb063" .. cmd .. "|r  " .. texto, "GameFontHighlightSmall", 17)
  end
  Comando("/tl", L["this window"])
  Comando("/tl " .. L["compass"], L["the compass tab"])
  Comando("/tl " .. L["toggle"], L["turns it on or off (good for a macro)"])
  Comando("/tl " .. L["show"], L["brings the interface back"])
  Comando("/tl " .. L["why"], L["what is happening right now"])
  Comando("/tl " .. L["camera"], L["the travel camera, on or off"])
  Comando("/tl " .. L["compass"] .. " " .. L["test"], L["what the game shares with the compass here"])

  b:Secao(L["Keys"])
  local function Tecla(acao, texto)
    b:TextoVivo(function()
      local ok, tecla = pcall(GetBindingKey, acao)
      local nome = (ok and type(tecla) == "string" and tecla ~= "") and tecla or L["not set"]
      return "|cffebb063" .. nome .. "|r  " .. texto
    end, "GameFontHighlightSmall", 17)
  end
  Tecla("TRAVELLIGHT_PEEK", L["shows the interface while held"])
  Tecla("TRAVELLIGHT_TOGGLE", L["hides or shows it now"])
  Tecla("TRAVELLIGHT_ONOFF", L["turns Travel Light on or off"])
  b:Texto(L["Set them in Options > Keybindings > AddOns."], "GameFontDisableSmall", 16)
end

local function MontarEsconder(p)
  UI.Ilustracao(p, 0, p.y + 4, "IlustraEsconder.tga", 512, 128, {
    { texto = L["Walking"], x = 6, y = 86, largura = 122 },
    { texto = L["Fade-out"], x = 128, y = 86, largura = 256 },
    { texto = L["Hidden"], x = 384, y = 86, largura = 116 },
  })
  local y = p.y + 118
  local a = UI.Coluna(p, COL_A, y, COL_LARGURA)
  a:Secao(L["When to hide"])
  a:Deslizante(L["Hide after walking for"], 1, 60, 1, Ler("tempo"), Mudar("tempo"),
    function(v) return v .. " s" end,
    L["How long you walk without stopping before the interface starts to fade."])
  a:Caixa(L["Also hide on taxi flights"], Ler("voo"), Mudar("voo"))
  a:Deslizante(L["Hide when idle for"], 0, 300, 10, Ler("ocioso"), Mudar("ocioso"),
    function(v) return v == 0 and L["never"] or (v .. " s") end,
    L["Standing still without using the mouse or turning the camera, the interface fades out after this long. Moving the mouse or the camera brings it back. 0 = never."])
  a:Espaco(6)
  Previa(a)

  local b = UI.Coluna(p, COL_B, y, COL_LARGURA)
  b:Secao(L["How to hide"])
  b:Deslizante(L["Opacity of the hidden interface"], 0, 90, 5, Ler("opacidade"), Mudar("opacidade"), Porcento,
    L["0% = gone completely. Higher values only make the interface fainter."])
  b:Deslizante(L["Fade-out duration"], 0.2, 5, 0.1, Ler("saida"), Mudar("saida"), Segundos)
  b:Deslizante(L["Fade-in duration"], 0.1, 3, 0.1, Ler("volta"), Mudar("volta"), Segundos)
  b:Caixa(L["Hide the minimap too"], Ler("mapa"), Mudar("mapa"),
    L["The minimap fades out with the rest. Its icons and quest areas, which the game never makes transparent, fade and shrink along with it, and the minimap is hidden once the fade ends."])
end

local function MontarVoltar(p)
  local legendas = {}
  for i, texto in ipairs({ L["NPCs"], L["Combat"], L["Windows"], L["Typing"], L["Target"], L["Standing still"] }) do
    legendas[i] = { texto = texto, x = 43 + (i - 1) * 85 - 42, y = 58, largura = 84 }
  end
  UI.Ilustracao(p, 0, p.y + 4, "IlustraVoltar.tga", 512, 128, legendas)
  local y = p.y + 96
  local a = UI.Coluna(p, COL_A, y, COL_LARGURA)
  a:Secao(L["The interface comes back when you"])
  a:Caixa(L["Talk to an NPC (quests, vendors...)"], Ler("npc"), Mudar("npc"))
  a:Caixa(L["Enter combat"], Ler("combate"), Mudar("combate"))
  a:Caixa(L["Open a window (map, bags, character...)"], Ler("janelas"), Mudar("janelas"))
  a:Caixa(L["Type (chat or another text box)"], Ler("digitando"), Mudar("digitando"))
  a:Caixa(L["Select a target"], Ler("alvo"), Mudar("alvo"))

  local b = UI.Coluna(p, COL_B, y, COL_LARGURA)
  b:Secao(L["Standing still"])
  b:Deslizante(L["Stand still for"], 0, 60, 1, Ler("voltarParado"), Mudar("voltarParado"),
    function(v) return v == 0 and L["never"] or (v .. " s") end,
    L["How long you stand still before the interface comes back. Stopping for a moment doesn't bring it back: the count starts over if you walk again. 0 = never (it only comes back in the situations above)."])
  b:Caixa(L["Fishing doesn't count as standing still"], Ler("pesca"), Mudar("pesca"),
    L["While you fish (and up to 30 s after the line comes back, so you can cast again), the interface stays hidden. The fish window doesn't bring the rest back."])
  b:Secao(L["Where it works"])
  b:Caixa(L["Turn off in dungeons, raids, battlegrounds and arenas"], Ler("instancias"), Mudar("instancias"))
end

local function MontarAvisos(p)
  UI.Ilustracao(p, 0, p.y + 4, "IlustraAvisos.tga", 512, 128, {
    { texto = L["Whispers, attacks on your area and what you gather show up where the chat is."],
      x = 250, y = 80, largura = 250, alinhamento = "LEFT" },
  })
  local y = p.y + 146
  local a = UI.Coluna(p, COL_A, y, COL_LARGURA)
  a:Secao(L["Show as alerts"])
  a:Caixa(L["Whispers"], Ler("sussurro"), Mudar("sussurro"),
    L["With the interface hidden, a whisper shows up in a small alert where the chat is."])
  a:Caixa(L["Attacks on the area you are in"], Ler("ataque"), Mudar("ataque"),
    L["Local Defense channel messages, like \"Stormwind is under attack!\". The game puts you in that channel by itself; if you left it, join it again to get them."])
  a:Caixa(L["Gathering (herbs, ores, leather and fish)"], Ler("coleta"), Mudar("coleta"),
    L["What you got shows up in an alert, and the loot window doesn't bring the interface back. With auto loot on, the window doesn't even appear; with it off, it appears by itself so you can take the items. Gathering again while the alert is on screen adds to the same alert."])

  local b = UI.Coluna(p, COL_B, y, COL_LARGURA)
  b:Secao(L["Try it"])
  b:Botao(L["Test the alerts"], function()
    ns.MostrarSussurro("Thrall", L["Lok'tar! This is a test alert from Travel Light."], "WHISPER")
    ns.MostrarAtaque(L["Stormwind"], L["Stormwind is under attack!"])
    local erva = MIDIA .. "Coleta\\Erva\\"
    ns.MostrarColeta("erva", {
      { icone = erva .. "mageroyal.tga", nome = L["Mageroyal"], qtd = 2, qualidade = 1 },
      { icone = erva .. "earthroot.tga", nome = L["Earthroot"], qtd = 1, qualidade = 1 },
    })
  end, 170)
  b:Texto(L["Alerts only appear while the interface is hidden: with it visible, the chat already shows everything. Click an alert to close it."],
    "GameFontHighlightSmall", 48)
end

-- Letras e legendas por cima da ilustração da bússola (posições da imagem).
local function MontarBussola(p)
  local ilustra = UI.Ilustracao(p, 0, p.y + 4, "IlustraBussola.tga", 512, 128, {
    { texto = L["Map pin"], x = 50, y = 84, largura = 80 },
    { texto = L["Herbs and ores"], x = 130, y = 84, largura = 80 },
    { texto = L["Where you face"], x = 216, y = 84, largura = 80 },
    { texto = L["Active quest"], x = 300, y = 84, largura = 80 },
    { texto = L["Your corpse"], x = 390, y = 84, largura = 80 },
  })
  ilustra.letras = {}
  for _, letra in ipairs({ { L["W"], 16, 0.35 }, { L["NW"], 136, 1 }, { L["N"], 256, 1, true }, { L["NE"], 376, 1 }, { L["E"], 496, 0.35 } }) do
    local fs = UI.Serifa(ilustra:CreateFontString(nil, "OVERLAY", "GameFontHighlight"), letra[4] and 15 or 12)
    fs:SetPoint("BOTTOM", ilustra, "TOPLEFT", letra[2], -34)
    fs:SetText(letra[1])
    if letra[4] then fs:SetTextColor(1, 0.84, 0.55) end
    fs:SetAlpha(letra[3])
    table.insert(ilustra.letras, fs)
  end

  local y = p.y + 146
  local a = UI.Coluna(p, COL_A, y, COL_LARGURA)
  a:Caixa(L["Show the compass"], Ler("bussola"), Mudar("bussola"))
  a:Caixa(L["Only while the interface is hidden"], Ler("bussolaSoEscondida"), Mudar("bussolaSoEscondida"),
    L["Unchecked, the compass always stays at the top of the screen."])
  a:Deslizante(L["Width"], 300, 1000, 20, Ler("bussolaLargura"), Mudar("bussolaLargura"),
    function(v) return v .. " px" end)
  a:Deslizante(L["Field of view"], 90, 240, 10, Ler("bussolaFov"), Mudar("bussolaFov"),
    function(v) return v .. "°" end, L["How many degrees fit from one end of the bar to the other."])
  a:Deslizante(L["Distance from the top"], 0, 400, 2, Ler("bussolaAltura"), Mudar("bussolaAltura"),
    function(v) return v .. " px" end)
  a:Caixa(L["Hover and click the markers"], Ler("bussolaInteragir"), Mudar("bussolaInteragir"),
    L["Hovering a marker shows its details: a quest's objectives, a place's name, the distance. Clicking one of the other quests on the compass makes it the one you follow. The right button still opens the menu."])

  local b = UI.Coluna(p, COL_B, y, COL_LARGURA)
  b:Deslizante(L["Font size"], 8, 24, 1, Ler("bussolaFonte"), Mudar("bussolaFonte"),
    function(v) return v == 13 and string.format(L["%d (default)"], 13) or tostring(v) end,
    L["Size of N, E, S and W. The other directions, distances and names follow in the same proportion."])
  b:Deslizante(L["Opacity"], 30, 100, 5, Ler("bussolaOpacidade"), Mudar("bussolaOpacidade"), Porcento)
  b:Deslizante(L["Shadow behind"], 0, 80, 5, Ler("bussolaFundo"), Mudar("bussolaFundo"), Porcento,
    L["A very soft oval shadow that helps read the compass against a bright sky or fog. 0% = no shadow."])
  b:Caixa(L["Tick marks on the line"], Ler("bussolaMarcas"), Mudar("bussolaMarcas"))
  b:Caixa(L["Diamond in the center (where you are facing)"], Ler("bussolaCentro"), Mudar("bussolaCentro"))
  b:Ciclo(L["Distance in"], { { valor = "m", nome = L["Meters"] }, { valor = "jd", nome = L["Yards (the game's)"] } },
    Ler("bussolaUnidade"), function(v)
      DB().bussolaUnidade = v
      ns.BussolaReaplicar()
      UI.Atualizar(janela)   -- o alcance também muda de unidade
    end)
end

-- Legenda feita dos próprios desenhos da bússola.
local function Legenda(p, y)
  local quadro = CreateFrame("Frame", nil, p)
  quadro:SetPoint("TOPLEFT", 0, -y)
  quadro:SetSize(612, 64)
  local fundo = quadro:CreateTexture(nil, "BACKGROUND")
  fundo:SetAllPoints()
  UI.Gradiente(fundo, "HORIZONTAL", 0, 0, 0, 0.35, 0.05)
  local linha = UI.Filete(quadro, 612, 0.5)
  linha:SetPoint("TOPLEFT", 0, -26)

  local classe
  if UnitClass then
    local ok, _, c = pcall(UnitClass, "player")
    if ok and type(c) == "string" then classe = c:lower() end
  end
  local itens = {
    { L["Quest"], feixe = { 0.98, 0.78, 0.45 } },
    { L["Map pin"], feixe = { 0.55, 0.80, 1 } },
    { L["Corpse"], feixe = { 0.95, 0.32, 0.26 } },
    { L["Herbs"], textura = MIDIA .. "Coleta\\Erva\\peacebloom.tga" },
    { L["Ores"], textura = MIDIA .. "Coleta\\Minerio\\copper.tga" },
    { L["Inn"], textura = "Interface\\Minimap\\Tracking\\Innkeeper" },
    { L["Flight master"], atlas = "FlightMaster", cor = { 0.98, 0.86, 0.52 } },
    { L["Rares"], atlas = "VignetteKill", cor = { 1, 0.62, 0.30 } },
    { L["Party"], atlas = classe and ("classicon-" .. classe), cor = { 0.85, 0.85, 0.85 } },
  }
  local passo = 612 / #itens
  quadro.itens = {}
  for i, it in ipairs(itens) do
    local cx = (i - 0.5) * passo
    if it.feixe then
      local c = it.feixe
      local f = quadro:CreateTexture(nil, "ARTWORK")
      f:SetSize(2, 20)
      f:SetPoint("BOTTOM", quadro, "TOPLEFT", cx, -26)
      UI.Gradiente(f, "VERTICAL", c[1], c[2], c[3], 1, 0)
      local s = quadro:CreateTexture(nil, "OVERLAY")
      s:SetTexture(MIDIA .. "Seta.tga")
      s:SetSize(10, 10)
      s:SetPoint("CENTER", quadro, "TOPLEFT", cx, -29)
      s:SetVertexColor(c[1], c[2], c[3], 1)
    else
      local t = quadro:CreateTexture(nil, "ARTWORK")
      t:SetSize(18, 18)
      t:SetPoint("CENTER", quadro, "TOPLEFT", cx, -26)
      if it.atlas and AtlasExiste(it.atlas) then
        t:SetAtlas(it.atlas)
      elseif it.cor then
        t:SetTexture(MIDIA .. "Ponto.tga")
        t:SetSize(9, 9)
        t:SetVertexColor(it.cor[1], it.cor[2], it.cor[3], 1)
      else
        t:SetTexture(it.textura)
      end
    end
    local fs = quadro:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOP", quadro, "TOPLEFT", cx, -42)
    fs:SetWidth(passo - 2)
    fs:SetText(it[1])
    table.insert(quadro.itens, fs)
  end
  return quadro
end

local function MontarMarcadores(p)
  p.legenda = Legenda(p, p.y + 4)
  local y = p.y + 78
  local a = UI.Coluna(p, COL_A, y, COL_LARGURA)
  a:Secao(L["On the compass"])
  a:Caixa(L["Map pin"], Ler("bussolaPino"), Mudar("bussolaPino"),
    L["The point you mark on the map (Ctrl+click on the world map)."])
  a:Caixa(L["Quest name above the compass"], Ler("bussolaNome"), Mudar("bussolaNome"))
  a:Caixa(L["Area name below the compass"], Ler("bussolaArea"), Mudar("bussolaArea"),
    L["The name of the place where you are, as on the minimap."])
  a:Caixa(L["Your corpse, when you die"], Ler("bussolaCorpo"), Mudar("bussolaCorpo"),
    L["A red beam pointing where your corpse is. Gone when you resurrect."])
  a:Caixa(L["Treasures, rares and events nearby"], Ler("bussolaRaros"), Mudar("bussolaRaros"),
    L["The same ones shown on the minimap, with the same icon."])
  a:Caixa(L["Nearest flight master"], Ler("bussolaVoo"), Mudar("bussolaVoo"))
  a:Caixa(L["Nearest inn"], Ler("bussolaEstalagem"), Mudar("bussolaEstalagem"),
    L["Of your faction or neutral, with the hearthstone icon. The classic world's inns come with Travel Light; a missing one is learned when you talk to the innkeeper."])
  a:Caixa(L["Party members"], Ler("bussolaGrupo"), Mudar("bussolaGrupo"), L["In each one's class color."])
  a:Caixa(L["Other quests nearby"], Ler("bussolaMissoes"), Mudar("bussolaMissoes"),
    L["The other quests in your log, as small icons: where to do each one or, once done, where to turn it in. The 6 nearest."])
  a:Espaco(4)
  a:Texto("|cffd9ad78" .. L["Tip:"] .. "|r " .. L["right-click the compass to turn what it shows on and off, like the minimap's menu."],
    "GameFontHighlightSmall", 30)

  local b = UI.Coluna(p, COL_B, y, COL_LARGURA)
  b:Secao(L["Herbs and ores"])
  b:Caixa(L["Show gathering spots"], Ler("bussolaColetas"), Mudar("bussolaColetas"),
    L["They show up while \"Find Herbs\" or \"Find Minerals\" is on in the minimap, with each plant's and ore's icon. Forever's known spots come with Travel Light; where there is no data, the spots where you gathered are used. A spot gathered less than 5 minutes ago is dimmed."])
  b:Deslizante(L["Show up to"], 50, 400, 10, Ler("bussolaAlcance"), Mudar("bussolaAlcance"), Distancia,
    L["Maximum distance of the gathering spots shown."])
  b:TextoVivo(function()
    local fonte, zErvas, zMinerios
    if ns.BussolaColetaZona then fonte, zErvas, zMinerios = ns.BussolaColetaZona() end
    if fonte and zErvas + zMinerios > 0 then
      return "|cffaaaaaa" .. L["In this zone:"] .. "|r " .. string.format(L["%d herbs, %d ores"], zErvas, zMinerios)
        .. (fonte == "GatherMate2" and " |cffaaaaaa(GatherMate2)|r" or "")
    end
    local ervas, minerios = 0, 0
    if ns.BussolaColetasResumo then ervas, minerios = ns.BussolaColetasResumo() end
    return "|cffaaaaaa" .. L["Learned:"] .. "|r "
      .. string.format(ervas == 1 and L["%d herb spot, %d ore spots"] or L["%d herb spots, %d ore spots"], ervas, minerios)
  end, "GameFontHighlightSmall", 20)
  local apagar = b:Botao(L["Forget spots"], function() end, 150,
    L["Erases every learned gathering spot (for all characters)."])
  UI.Confirmar(apagar, L["Forget spots"], function()
    if ns.BussolaEsquecerColetas then ns.BussolaEsquecerColetas() end
    UI.Atualizar(janela)
  end)
end

-- Amostras das molduras do mapa da zona (clicar escolhe).
local AMOSTRAS = {
  { valor = "bronze", nome = L["Bronze"] },
  { valor = "grossa", nome = L["Thick border"], arquivo = MIDIA .. "Borda.tga", tamanho = 16 },
  { valor = "fina", nome = L["Thin border"], arquivo = MIDIA .. "BordaFina.tga", tamanho = 8 },
  { valor = "jogo", nome = L["No new frame"] },
}

local function Amostras(p, y)
  local lista = {}
  local largura, gap = 112, 20
  for i, am in ipairs(AMOSTRAS) do
    local b = CreateFrame("Button", nil, p, "BackdropTemplate")
    b:SetSize(largura, 70)
    b:SetPoint("TOPLEFT", (i - 1) * (largura + gap), -y)
    local mapa = b:CreateTexture(nil, "BACKGROUND")
    mapa:SetPoint("TOPLEFT", 6, -6)
    mapa:SetPoint("BOTTOMRIGHT", -6, 6)
    mapa:SetColorTexture(0.21, 0.27, 0.20, 1)
    local agua = b:CreateTexture(nil, "BACKGROUND", nil, 1)
    agua:SetPoint("TOPLEFT", mapa, "TOPLEFT", 0, 0)
    agua:SetPoint("BOTTOMRIGHT", mapa, "TOPRIGHT", 0, -18)
    agua:SetColorTexture(0.18, 0.28, 0.36, 1)
    if am.arquivo then
      b:SetBackdrop({ edgeFile = am.arquivo, edgeSize = am.tamanho })
      b:SetBackdropBorderColor(UI.BRONZE_ESCURO[1], UI.BRONZE_ESCURO[2], UI.BRONZE_ESCURO[3], 1)
    elseif am.valor == "bronze" then
      if AtlasExiste("heavybronze-frame-basic") then
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetPoint("TOPLEFT", -2, 2)
        t:SetPoint("BOTTOMRIGHT", 2, -2)
        t:SetAtlas("heavybronze-frame-basic")
      else
        b:SetBackdrop({ edgeFile = MIDIA .. "Borda.tga", edgeSize = 16 })
        b:SetBackdropBorderColor(UI.BRONZE_ESCURO[1], UI.BRONZE_ESCURO[2], UI.BRONZE_ESCURO[3], 1)
      end
    end
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOP", b, "BOTTOM", 0, -5)
    fs:SetWidth(largura + gap)
    fs:SetText(am.nome)
    b.nome = fs
    b.marca = UI.Losango(b, 9)
    b.marca:SetPoint("TOP", fs, "BOTTOM", 0, -3)
    b.valor = am.valor
    b:SetScript("OnClick", function() MudarMapaZona("mapaZonaMoldura")(am.valor) end)
    b.Atualizar = function()
      local escolha = DB().mapaZonaMoldura
      -- em "igual à do minimapa", marca (mais apagada) a que está valendo
      local auto = escolha == "auto" and ns.MapaZonaEstilo and ns.MapaZonaEstilo() == am.valor
      if escolha == am.valor or auto then
        b.marca:Show()
        b.marca:SetAlpha(auto and 0.5 or 1)
        fs:SetTextColor(UI.BRONZE[1], UI.BRONZE[2], UI.BRONZE[3])
      else
        b.marca:Hide()
        fs:SetTextColor(0.85, 0.85, 0.85)
      end
    end
    table.insert(p.raiz.widgets, b)
    table.insert(p.widgets, b)
    table.insert(lista, b)
  end
  return lista
end

local function MontarMapa(p)
  p.amostras = Amostras(p, p.y + 6)
  local y = p.y + 124
  local a = UI.Coluna(p, COL_A, y, COL_LARGURA)
  a:Secao(L["Zone map (Shift+M)"])
  a:Caixa(L["Use in immersive mode"], Ler("mapaZona"), MudarMapaZona("mapaZona"),
    L["With the interface hidden, Shift+M opens the zone map without bringing back the rest, and a map that was already open stays on screen. Opening the map doesn't count as \"opening a window\"."])
  a:Ciclo(L["Frame"], {
      { valor = "auto", nome = L["Same as the minimap"] },
      { valor = "bronze", nome = L["Bronze"] },
      { valor = "grossa", nome = L["Thick border"] },
      { valor = "fina", nome = L["Thin border"] },
      { valor = "jogo", nome = L["No new frame"] },
    }, Ler("mapaZonaMoldura"), MudarMapaZona("mapaZonaMoldura"),
    L["\"Same as the minimap\": with FlareUI installed, uses the border chosen for its minimap; without it, bronze."])

  local b = UI.Coluna(p, COL_B, y, COL_LARGURA)
  b:Secao(L["Other addons"])
  b:Texto(L["Travel Light needs no other addon. FlareUI, GatherMate2, Spoken and Atmosphere are used when installed."],
    "GameFontHighlightSmall", 32)
  b:Texto(L["Spoken and Atmosphere on screen: see the On screen tab."], "GameFontDisableSmall", 16)
end

---------------------------------------------------------------------------
-- Na tela: o que fica visível com a interface escondida
---------------------------------------------------------------------------

local EXTRAS_VISIVEIS = 5

local function ListaExtras(c)
  for i = 1, EXTRAS_VISIVEIS do
    local fs = c.janela:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", c.janela, "TOPLEFT", c.x + 4, -(c.y + 4))
    fs:SetWidth(c.largura - 96)
    fs:SetJustifyH("LEFT")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    local b = CreateFrame("Button", nil, c.janela, "UIPanelButtonTemplate")
    b:SetSize(84, 20)
    b:SetPoint("TOPRIGHT", c.janela, "TOPLEFT", c.x + c.largura, -c.y)
    b:SetText(L["Remove"])
    local linha = { texto = fs, botao = b }
    b:SetScript("OnClick", function()
      if linha.nome then
        ns.NaTelaRemover(linha.nome)
        UI.Atualizar(janela)
      end
    end)
    function linha:Atualizar()
      local nome = ns.NaTelaExtras()[i]
      self.nome = nome
      if nome then
        self.texto:SetText("|cffebb063" .. nome .. "|r")
        self.texto:Show()
        self.botao:Show()
      else
        self.texto:Hide()
        self.botao:Hide()
      end
    end
    c:Registrar(linha)
    c.y = c.y + 24
  end
end

local function MontarNaTela(p)
  UI.Ilustracao(p, 0, p.y + 4, "IlustraNaTela.tga", 512, 128, {
    { texto = L["The whole interface"], x = 6, y = 92, largura = 150 },
    { texto = L["Hidden, the area name still shows"], x = 181, y = 92, largura = 150 },
    { texto = L["Or keep what you choose"], x = 356, y = 92, largura = 150 },
  })
  local y = p.y + 136
  local a = UI.Coluna(p, COL_A, y, COL_LARGURA)
  a:Secao(L["Stays visible"])
  for _, e in ipairs(ns.ELEMENTOS_NA_TELA) do
    a:Caixa(e.nome, Ler(e.chave), Mudar(e.chave), e.dica)
    a.y = a.y - 6
  end
  a:Caixa(L["Spoken (player, transcript, subtitles)"], Ler("spoken"), Mudar("spoken"),
    L["With the interface hidden, Spoken's player, transcript and subtitles stay visible. Without Spoken installed, this option does nothing."])

  local b = UI.Coluna(p, COL_B, y, COL_LARGURA)
  b:Secao(L["Your own picks"])
  b:Texto(L["Point at any part of the interface (another addon's window, a bar, a button...) and click it."],
    "GameFontHighlightSmall", 30)
  b:Botao(L["Pick on screen..."], function()
    janela:Hide()
    ns.NaTelaEscolher(function() ns.AbrirOpcoes("natela") end)
  end, 180, L["The mouse wheel switches between the part under the mouse and the bigger parts that hold it. Right-click or Esc cancels."])
  b:TextoVivo(function()
    local n = #ns.NaTelaExtras()
    if n == 0 then return "|cffaaaaaa" .. L["Nothing picked yet."] .. "|r" end
    if n > EXTRAS_VISIVEIS then return "|cffaaaaaa" .. string.format(L["%d picked (showing the first %d)"], n, EXTRAS_VISIVEIS) .. "|r" end
    return ""
  end, "GameFontHighlightSmall", 18)
  ListaExtras(b)
  b:Espaco(4)
  Previa(b)
end

---------------------------------------------------------------------------
-- No mundo: nomes, placas, círculo do alvo e o brilho de coleta
---------------------------------------------------------------------------

local function MontarMundo(p)
  UI.Ilustracao(p, 0, p.y + 4, "IlustraMundo.tga", 512, 128, {
    { texto = L["Names, health bars and the target circle..."], x = 20, y = 84, largura = 200 },
    { texto = L["...leave with the interface. Herbs and veins within reach sparkle."], x = 270, y = 84, largura = 230 },
  })
  local y = p.y + 128
  local a = UI.Coluna(p, COL_A, y, COL_LARGURA)
  a:Secao(L["Also hide, with the interface"])
  a:Caixa(L["Names over heads"], Ler("mundoNomes"), Mudar("mundoNomes"))
  a:Caixa(L["Health bars (nameplates)"], Ler("mundoPlacas"), Mudar("mundoPlacas"))
  a:Caixa(L["Target circle and outline"], Ler("mundoAlvo"), Mudar("mundoAlvo"))
  a:Caixa(L["Speech bubbles"], Ler("mundoBaloes"), Mudar("mundoBaloes"))
  a:Texto(L["They come back with the interface (in combat too). These are game settings: Travel Light keeps yours and puts them back, even if the game closes with the interface hidden."],
    "GameFontDisableSmall", 44)

  local b = UI.Coluna(p, COL_B, y, COL_LARGURA)
  b:Secao(L["Gathering within reach"])
  b:Caixa(L["Herbs"], Ler("brilhoErva"), Mudar("brilhoErva"), L["Only with Herbalism."])
  b:Caixa(L["Ore veins"], Ler("brilhoMinerio"), Mudar("brilhoMinerio"), L["Only with Mining."])
  b:Caixa(L["Corpses to skin"], Ler("brilhoCouro"), Mudar("brilhoCouro"), L["Only with Skinning."])
  b:Caixa(L["Sparkles"], Ler("brilhoFaiscas"), Mudar("brilhoFaiscas"),
    L["Little stars that light up and fade over the herb or vein, like the sparkle the game puts on quest items."])
  b:Caixa(L["Icon in a ring"], Ler("brilhoIcone"), Mudar("brilhoIcone"),
    L["The game's own picture for the object (the flower, the pick) in a ring, as in gamepad mode: gold when you can gather it, grey while it is still too far."])
  b:TextoVivo(function()
    local function Sim(v) return v and ("|cff66ff66" .. L["yes"] .. "|r") or ("|cff888888" .. L["no"] .. "|r") end
    local tem = ns.BrilhoConhece or function() return false end
    return string.format(L["Herbalism: %s · Mining: %s · Skinning: %s"], Sim(tem("herbalismo")), Sim(tem("mineracao")),
      Sim(tem("esfolamento")))
  end, "GameFontHighlightSmall", 20)
  b:Texto(L["It marks the nearest herb, vein or corpse in front of you (the one the Interact key uses), in place of the game's small icon and name. For that, Travel Light turns on the game's \"interact with target\" settings outside combat, and puts yours back in combat and when you turn it off."],
    "GameFontDisableSmall", 58)
end

---------------------------------------------------------------------------
-- Câmera de viagem (Camera.lua)
---------------------------------------------------------------------------

local function MontarCamera(p)
  local y = p.y + 4
  local a = UI.Coluna(p, COL_A, y, COL_LARGURA)
  a:Secao(L["With the interface hidden"])
  a:Caixa(L["Travel camera"], Ler("camera"), Mudar("camera"),
    L["The camera pulls back and tilts toward the horizon while the interface is hidden, and comes back with it. Experimental."])
  a:Deslizante(L["Pull back"], 0, 10, 1, Ler("cameraAfastar"), Mudar("cameraAfastar"),
    Distancia,
    L["How much farther the camera goes. If it is already as far as the game allows, only the tilt changes."])
  a:Deslizante(L["Tilt toward the horizon"], 0, 100, 10, Ler("cameraInclinar"), Mudar("cameraInclinar"), Porcento,
    L["How much the camera looks up toward the horizon, with your character lower on the screen. 0% = no tilt."])
  a:Espaco(6)
  a:Botao(L["Try it"], function() if ns.CameraTestar then ns.CameraTestar() end end, 160,
    L["Hides the interface for 8 seconds with the travel camera, even while it is off."])
  a:Espaco(8)
  a:TextoVivo(function() return ns.CameraEstado and ns.CameraEstado() or "" end, "GameFontHighlightSmall", 34)

  local b = UI.Coluna(p, COL_B, y, COL_LARGURA)
  b:Secao(L["How it works"])
  b:Texto(L["If you zoom in or out during the trip, the camera stays where you left it. The peek key doesn't bring it back; combat brings it back at once."],
    "GameFontDisableSmall", 50)
  b:Texto(L["The tilt uses the game's experimental camera (ActionCam). Travel Light keeps your camera settings and puts them back when the interface returns, even if the game closes with it hidden."],
    "GameFontDisableSmall", 66)
  b:Texto(L["When that camera turns on, the game shows an \"experimental features\" warning, which would be invisible with the interface hidden. So the first time the travel camera tilts, the warning stops showing until the next /reload."],
    "GameFontDisableSmall", 80)
  b:Texto(L["With DynamicCam on, the travel camera stays off: it takes care of the camera."],
    "GameFontDisableSmall", 30)
end

---------------------------------------------------------------------------
-- Serviços por perto
---------------------------------------------------------------------------

local function LegendaServicos(p, y)
  local quadro = CreateFrame("Frame", nil, p)
  quadro:SetPoint("TOPLEFT", 0, -y)
  quadro:SetSize(612, 64)
  local fundo = quadro:CreateTexture(nil, "BACKGROUND")
  fundo:SetAllPoints()
  UI.Gradiente(fundo, "HORIZONTAL", 0, 0, 0, 0.35, 0.05)
  local linha = UI.Filete(quadro, 612, 0.5)
  linha:SetPoint("TOPLEFT", 0, -26)
  local T = "Interface\\Minimap\\Tracking\\"
  local itens = {
    { L["Repair"], T .. "Repair" }, { L["Mailbox"], T .. "Mailbox" }, { L["Bank"], T .. "Banker" },
    { L["Auction House"], T .. "Auctioneer" }, { L["Class trainer"], T .. "Class" },
    { L["Profession trainer"], T .. "Profession" }, { L["Stable master"], T .. "StableMaster" },
  }
  local passo = 612 / #itens
  quadro.itens = {}
  for i, it in ipairs(itens) do
    local cx = (i - 0.5) * passo
    local t = quadro:CreateTexture(nil, "ARTWORK")
    t:SetSize(18, 18)
    t:SetPoint("CENTER", quadro, "TOPLEFT", cx, -26)
    t:SetTexture(it[2])
    local fs = quadro:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOP", quadro, "TOPLEFT", cx, -42)
    fs:SetWidth(passo - 2)
    fs:SetText(it[1])
    table.insert(quadro.itens, fs)
  end
  return quadro
end

local function MontarServicos(p)
  p.legenda = LegendaServicos(p, p.y + 4)
  local y = p.y + 78
  local a = UI.Coluna(p, COL_A, y, COL_LARGURA)
  a:Secao(L["On the compass"])
  a:Ciclo(L["Repair"], {
      { valor = "gasto", nome = L["When gear is worn"] },
      { valor = "sempre", nome = L["Always"] },
      { valor = "nunca", nome = L["Never"] },
    }, Ler("bussolaReparo"), Mudar("bussolaReparo"),
    L["\"When gear is worn\": once any piece of your gear is at half durability or less, the nearest repair shows up, however far it is."])
  a:Caixa(L["Mailbox"], Ler("bussolaCorreio"), Mudar("bussolaCorreio"))
  a:Caixa(L["Bank"], Ler("bussolaBanco"), Mudar("bussolaBanco"))
  a:Caixa(L["Auction House"], Ler("bussolaLeilao"), Mudar("bussolaLeilao"))
  a:Caixa(L["Your class trainer"], Ler("bussolaClasse"), Mudar("bussolaClasse"))
  a:Caixa(L["Your profession trainers"], Ler("bussolaProfissao"), Mudar("bussolaProfissao"),
    L["The trainers of your two main professions."])
  a.y = a.y - 4
  for _, sec in ipairs(ns.BussolaSecundarias or {}) do
    a:Caixa(string.format(L["%s trainer"], sec.nome), Ler(sec.chave), Mudar(sec.chave))
    a.y = a.y - 4
  end
  a:Caixa(L["Stable master (hunters)"], Ler("bussolaEstabulo"), Mudar("bussolaEstabulo"))

  local b = UI.Coluna(p, COL_B, y, COL_LARGURA)
  b:Secao(L["How far"])
  b:Deslizante(L["Show up to"], 100, 2000, 50, Ler("bussolaServicosRaio"), Mudar("bussolaServicosRaio"), Distancia,
    L["Services farther than this don't show up (except repair when your gear is worn)."])
  b:TextoVivo(function()
    local d = ns.BussolaDurabilidade and ns.BussolaDurabilidade() or 1
    local pct = math.floor(d * 100 + 0.5)
    local cor = (d <= 0.5 and "|cffff8040") or "|cff66ff66"
    return "|cffaaaaaa" .. L["Most worn piece of your gear:"] .. "|r " .. cor .. pct .. "%|r"
  end, "GameFontHighlightSmall", 20)
  b:TextoVivo(function()
    local doAddon, aprendidos = 0, 0
    if ns.BussolaServicosResumo then doAddon, aprendidos = ns.BussolaServicosResumo() end
    return "|cffaaaaaa" .. string.format(L["%d places known on this continent, %d learned"], doAddon, aprendidos) .. "|r"
  end, "GameFontHighlightSmall", 20)
  b:Texto(L["Of your faction or neutral. The classic world's services come with Travel Light (cMaNGOS database); one that is missing is learned when you use it."],
    "GameFontDisableSmall", 44)
end

local MONTAR = {
  geral = MontarGeral, esconder = MontarEsconder, voltar = MontarVoltar, natela = MontarNaTela,
  mundo = MontarMundo, camera = MontarCamera, avisos = MontarAvisos, bussola = MontarBussola, marcadores = MontarMarcadores,
  servicos = MontarServicos, mapa = MontarMapa,
}

-- A bússola fica visível enquanto as guias dela estão abertas.
local function ForcarBussola(sim)
  if ns.BussolaForcar then ns.BussolaForcar(sim) end
end
local function GuiaDaBussola(id) return id == "bussola" or id == "marcadores" or id == "servicos" end
for _, def in ipairs(ABAS) do
  if GuiaDaBussola(def.id) then
    def.aoEntrar = function() if janela and janela:IsShown() then ForcarBussola(true) end end
    def.aoSair = function() ForcarBussola(false) end
  end
end

local function Criar()
  if janela then return end
  janela = UI.Janela("TravelLightOptions", "Travel Light", LARGURA, ALTURA)
  local abas = UI.Abas(janela, "Travel Light", Versao(), ABAS)
  for _, def in ipairs(ABAS) do
    abaSendoMontada = def.id
    MONTAR[def.id](abas[def.id])
  end
  abaSendoMontada = nil

  local botoes = {
    { texto = L["Close"], largura = 90, acao = function() janela:Hide() end },
    { texto = L["Restore defaults"], largura = 150, dica = L["Restores the settings on this tab."] },
  }
  UI.Rodape(janela, nil, botoes)
  janela.restaurar = botoes[2].botao
  UI.Confirmar(janela.restaurar, L["Restore defaults"], function() RestaurarAba(janela.abaAtual) end)

  -- linha de estado: o que o addon (ou a bússola) está fazendo agora
  function janela:AoAtualizar()
    local texto
    if GuiaDaBussola(self.abaAtual) then
      texto = ns.BussolaEstado and ns.BussolaEstado() or ""
    else
      texto = ns.Motivo() or ""
    end
    if texto == "" then texto = "-" end
    self.estado:SetText("|cffaaaaaa" .. L["Now:"] .. "|r " .. texto)
    for _, w in ipairs(self.widgets) do
      if w.vivo then w:Atualizar() end
    end
  end
  janela:HookScript("OnShow", function(self)
    if GuiaDaBussola(self.abaAtual) then ForcarBussola(true) end
  end)
  janela:HookScript("OnHide", function() ForcarBussola(false) end)
  janela:MostrarAba("geral")
end

function ns.AbrirOpcoes(aba)
  if not ns.DB() then return end
  if ns.BussolaDB then ns.BussolaDB() end
  Criar()
  if janela:IsShown() then
    if aba then janela:MostrarAba(aba) end
    UI.Atualizar(janela)
  else
    janela:Show()
    if aba then janela:MostrarAba(aba) end
  end
end

function ns.AbrirOpcoesBussola()
  ns.AbrirOpcoes("bussola")
end

function TravelLight_OpenOptions()
  ns.AbrirOpcoes()
end

UI.RegistrarNoMenu("Travel Light",
  L["Fades the interface out after a few seconds of walking. It comes back when you talk to an NPC, enter combat or open a window."],
  function() ns.AbrirOpcoes() end)

ns._opcoes = function() return janela end
ns._opcoesBussola = function() return janela end

-- /tl compass test: o que o jogo está passando para a bússola aqui.
function ns.BussolaTeste()
  print("|cffcc9957Travel Light|r " .. L["compass — what the game is sharing here:"])
  for _, linha in ipairs(ns.BussolaDiagnostico and ns.BussolaDiagnostico() or {}) do
    print("  " .. linha)
  end
end

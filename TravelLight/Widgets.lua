-- Peças de interface da janela de configurações: a janela com guias numa
-- barra lateral (no visual do addon: fundo escuro, filete bronze, títulos na
-- Marcellus), colunas de controles (caixas, deslizantes, botões de opção),
-- ilustrações com legendas traduzidas por cima. Os controles usam modelos
-- básicos do jogo, que existem no Forever.

local _, ns = ...
local L = ns.L
local UI = {}
ns.UI = UI

local MIDIA = "Interface\\AddOns\\TravelLight\\Media\\"
local BRANCO = "Interface\\Buttons\\WHITE8X8"
UI.BRONZE = { 0.92, 0.73, 0.51 }          -- o fio da bússola
UI.BRONZE_ESCURO = { 0.65, 0.49, 0.27 }   -- a moldura
UI.PERGAMINHO = { 0.93, 0.85, 0.68 }

local BARRA = 184        -- largura da barra lateral
UI.BARRA = BARRA

local FUNDO = {
  bgFile = BRANCO,
  edgeFile = MIDIA .. "BordaFina.tga",
  tile = false, edgeSize = 8,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local FUNDO_DESLIZANTE = {
  bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
  edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
  tile = true, tileSize = 8, edgeSize = 8,
  insets = { left = 3, right = 3, top = 6, bottom = 6 },
}

---------------------------------------------------------------------------
-- Fonte serifada: só carrega quando um texto visível pede por ela, então
-- cada texto tenta de novo até o jogo aceitar (até lá fica a fonte do modelo).
---------------------------------------------------------------------------

local SERIFA = ns.SERIFA and (MIDIA .. "Marcellus-Regular.ttf") or nil
local pendentes = setmetatable({}, { __mode = "k" })

local function TentarSerifa(fs)
  local ok, aceitou = pcall(fs.SetFont, fs, SERIFA, fs.serifa, "")
  if ok and aceitou then
    -- redesenha (texto desenhado antes de a fonte carregar pode ficar em branco)
    pcall(fs.SetFont, fs, SERIFA, fs.serifa + 1, "")
    pcall(fs.SetFont, fs, SERIFA, fs.serifa, "")
    pendentes[fs] = nil
    return true
  end
  pendentes[fs] = true
  return false
end

function UI.Serifa(fs, tamanho)
  fs.serifa = tamanho
  if SERIFA then TentarSerifa(fs) end
  return fs
end

local function PedirSerifas()
  for fs in pairs(pendentes) do
    if fs:IsVisible() and (fs:GetText() or "") ~= "" then TentarSerifa(fs) end
  end
end

---------------------------------------------------------------------------
-- Pequenos desenhos
---------------------------------------------------------------------------

local function Gradiente(tex, orientacao, r, g, b, deA, paraA)
  tex:SetColorTexture(1, 1, 1, 1)
  if CreateColor and tex.SetGradient then
    local ok = pcall(tex.SetGradient, tex, orientacao, CreateColor(r, g, b, deA), CreateColor(r, g, b, paraA))
    if ok then return end
  end
  tex:SetColorTexture(r, g, b, (deA + paraA) / 2)
end
UI.Gradiente = Gradiente

-- Filete bronze que some para a direita (o mesmo da bússola e dos avisos).
local function Filete(pai, largura, forca)
  local t = pai:CreateTexture(nil, "ARTWORK")
  t:SetSize(largura, 1)
  Gradiente(t, "HORIZONTAL", UI.BRONZE[1], UI.BRONZE[2], UI.BRONZE[3], forca or 0.6, 0)
  return t
end
UI.Filete = Filete

local function Losango(pai, tamanho, r, g, b, a)
  local t = pai:CreateTexture(nil, "OVERLAY")
  t:SetTexture(MIDIA .. "Losango.tga")
  t:SetSize(tamanho, tamanho)
  t:SetVertexColor(r or UI.BRONZE[1], g or UI.BRONZE[2], b or UI.BRONZE[3], a or 1)
  return t
end
UI.Losango = Losango

local function Dica(regiao, titulo, texto)
  if not texto then return end
  regiao:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(titulo, 1, 1, 1)
    GameTooltip:AddLine(texto, 1, 0.82, 0, true)
    GameTooltip:Show()
  end)
  regiao:SetScript("OnLeave", function() GameTooltip:Hide() end)
end
UI.Dica = Dica

function UI.Atualizar(janela)
  for _, w in ipairs(janela.widgets) do
    if w.Atualizar then w:Atualizar() end
  end
end

---------------------------------------------------------------------------
-- Janela: móvel, fecha com Esc, atualiza tudo ao abrir. Com altura fixa
-- (janela com guias) ou ajustada pelo rodapé.
---------------------------------------------------------------------------

function UI.Janela(nome, titulo, largura, altura)
  local f = CreateFrame("Frame", nome, UIParent, "BackdropTemplate")
  f:SetSize(largura, altura or 200)
  f:SetPoint("CENTER")
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetToplevel(true)
  f:SetBackdrop(FUNDO)
  f:SetBackdropColor(0.055, 0.05, 0.045, 0.97)
  f:SetBackdropBorderColor(UI.BRONZE_ESCURO[1], UI.BRONZE_ESCURO[2], UI.BRONZE_ESCURO[3], 1)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f:Hide()
  tinsert(UISpecialFrames, nome)

  local fechar = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  fechar:SetPoint("TOPRIGHT", -4, -4)
  f.fechar = fechar

  f.titulo = titulo
  f.largura, f.altura = largura, altura or 200
  f.widgets = {}
  f:SetScript("OnShow", function(self)
    UI.Atualizar(self)
    PedirSerifas()
  end)
  local acumulado = 0
  local function Atualizar(self)
    if next(pendentes) then PedirSerifas() end
    if self.AoAtualizar then self:AoAtualizar() end
  end
  f:SetScript("OnUpdate", function(self, dt)
    acumulado = acumulado + dt
    if acumulado < 0.25 then return end
    acumulado = 0
    local Rodar = ns.Rodar or function(_, g, ...) pcall(g, ...) end
    Rodar("opcoes", Atualizar, self)
  end)
  return f
end

---------------------------------------------------------------------------
-- Guias numa barra lateral. defs = { { id, nome, titulo, descricao }, ... }
-- Cada guia tem um painel (área à direita); janela:MostrarAba(id) troca.
---------------------------------------------------------------------------

local TOPO_CONTEUDO = 18
local RODAPE = 46

function UI.Abas(janela, nomeDoAddon, versao, defs)
  local largura, altura = janela.largura, janela.altura

  -- barra lateral, um pouco mais escura, com o filete na borda
  local barra = janela:CreateTexture(nil, "BACKGROUND", nil, 1)
  barra:SetPoint("TOPLEFT", 3, -3)
  barra:SetPoint("BOTTOMLEFT", 3, 3)
  barra:SetWidth(BARRA - 3)
  barra:SetColorTexture(0, 0, 0, 0.32)
  local borda = janela:CreateTexture(nil, "ARTWORK")
  borda:SetPoint("TOPLEFT", BARRA, -3)
  borda:SetPoint("BOTTOMLEFT", BARRA, 3)
  borda:SetWidth(1)
  Gradiente(borda, "VERTICAL", UI.BRONZE[1], UI.BRONZE[2], UI.BRONZE[3], 0.05, 0.45)

  local nome = UI.Serifa(janela:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"), 22)
  nome:SetPoint("TOPLEFT", 22, -20)
  nome:SetText(nomeDoAddon)
  nome:SetTextColor(UI.BRONZE[1], UI.BRONZE[2], UI.BRONZE[3])
  local filete = Filete(janela, BARRA - 40, 0.7)
  filete:SetPoint("TOPLEFT", 22, -50)
  local ponta = Losango(janela, 9)
  ponta:SetPoint("CENTER", filete, "LEFT", -2, 0)
  local ver = janela:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  ver:SetPoint("TOPLEFT", 22, -56)
  ver:SetText(versao or "")

  janela.abas, janela.ordemAbas = {}, {}
  local y = 86
  for _, def in ipairs(defs) do
    local b = CreateFrame("Button", nil, janela)
    b:SetSize(BARRA - 12, 30)
    b:SetPoint("TOPLEFT", 6, -y)
    b.fundo = b:CreateTexture(nil, "BACKGROUND")
    b.fundo:SetAllPoints()
    Gradiente(b.fundo, "HORIZONTAL", UI.BRONZE[1], UI.BRONZE[2], UI.BRONZE[3], 0.22, 0)
    b.fundo:Hide()
    b.luz = b:CreateTexture(nil, "HIGHLIGHT")
    b.luz:SetAllPoints()
    Gradiente(b.luz, "HORIZONTAL", 1, 1, 1, 0.07, 0)
    b.losango = Losango(b, 10)
    b.losango:SetPoint("LEFT", 12, 0)
    b.texto = UI.Serifa(b:CreateFontString(nil, "OVERLAY", "GameFontHighlight"), 15)
    b.texto:SetPoint("LEFT", b.losango, "RIGHT", 9, 0)
    b.texto:SetText(def.nome)
    b.id = def.id
    b:SetScript("OnClick", function() janela:MostrarAba(def.id) end)

    local p = CreateFrame("Frame", nil, janela)
    p:SetPoint("TOPLEFT", BARRA + 22, -TOPO_CONTEUDO)
    p:SetSize(largura - BARRA - 44, altura - TOPO_CONTEUDO - RODAPE)
    p:Hide()
    p.widgets = {}
    p.raiz = janela
    p.id = def.id
    p.botao = b
    p.def = def

    -- título e descrição da guia
    local t = UI.Serifa(p:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"), 20)
    t:SetPoint("TOPLEFT", 0, -2)
    t:SetText(def.titulo or def.nome)
    t:SetTextColor(UI.BRONZE[1], UI.BRONZE[2], UI.BRONZE[3])
    p.tituloFS = t
    local d = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d:SetPoint("TOPLEFT", 0, -30)
    d:SetWidth(largura - BARRA - 74)
    d:SetJustifyH("LEFT")
    d:SetTextColor(UI.PERGAMINHO[1], UI.PERGAMINHO[2], UI.PERGAMINHO[3])
    d:SetText(def.descricao or "")
    p.descricaoFS = d
    p.y = (def.descricao and def.descricao ~= "") and 66 or 40

    janela.abas[def.id] = p
    table.insert(janela.ordemAbas, def.id)
    y = y + 32
  end

  -- rodapé: linha, estado à esquerda, botões à direita
  local linha = janela:CreateTexture(nil, "ARTWORK")
  linha:SetPoint("BOTTOMLEFT", BARRA + 12, RODAPE - 6)
  linha:SetPoint("BOTTOMRIGHT", -12, RODAPE - 6)
  linha:SetHeight(1)
  Gradiente(linha, "HORIZONTAL", UI.BRONZE[1], UI.BRONZE[2], UI.BRONZE[3], 0.35, 0.05)
  local estado = janela:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  estado:SetPoint("BOTTOMLEFT", BARRA + 22, 20)
  estado:SetPoint("RIGHT", janela, "BOTTOMRIGHT", -250, 0)
  estado:SetJustifyH("LEFT")
  if estado.SetWordWrap then estado:SetWordWrap(false) end
  janela.estado = estado

  function janela:MostrarAba(id)
    if not self.abas[id] then id = self.ordemAbas[1] end
    local anterior = self.abaAtual
    for _, outro in ipairs(self.ordemAbas) do
      local p = self.abas[outro]
      local sim = outro == id
      if sim then p:Show() else p:Hide() end
      p.botao.fundo:SetShown(sim)
      if sim then
        p.botao.texto:SetTextColor(UI.BRONZE[1], UI.BRONZE[2], UI.BRONZE[3])
        p.botao.losango:SetVertexColor(UI.BRONZE[1], UI.BRONZE[2], UI.BRONZE[3], 1)
      else
        p.botao.texto:SetTextColor(0.82, 0.80, 0.76)
        p.botao.losango:SetVertexColor(0.55, 0.50, 0.44, 0.7)
      end
    end
    self.abaAtual = id
    if anterior and anterior ~= id and self.abas[anterior].def.aoSair then self.abas[anterior].def.aoSair() end
    if self.abas[id].def.aoEntrar then self.abas[id].def.aoEntrar() end
    UI.Atualizar(self)
    if self.AoAtualizar then self:AoAtualizar() end
    PedirSerifas()
  end
  return janela.abas
end

---------------------------------------------------------------------------
-- Ilustração (sem texto) com legendas traduzidas por cima.
-- legendas = { { texto, x, y, largura, alinhamento }, ... } em px da imagem.
---------------------------------------------------------------------------

function UI.Ilustracao(pai, x, y, arquivo, largura, altura, legendas)
  local quadro = CreateFrame("Frame", nil, pai)
  quadro:SetPoint("TOPLEFT", x, -y)
  quadro:SetSize(largura, altura)
  local t = quadro:CreateTexture(nil, "ARTWORK")
  t:SetAllPoints()
  t:SetTexture(MIDIA .. arquivo)
  quadro.imagem = t
  quadro.legendas = {}
  for _, l in ipairs(legendas or {}) do
    local fs = quadro:CreateFontString(nil, "OVERLAY", l.fonte or "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", quadro, "TOPLEFT", l.x, -l.y)
    fs:SetWidth(l.largura or 140)
    fs:SetJustifyH(l.alinhamento or "CENTER")
    fs:SetJustifyV("TOP")
    fs:SetText(l.texto)
    if l.cor then fs:SetTextColor(l.cor[1], l.cor[2], l.cor[3]) end
    table.insert(quadro.legendas, fs)
  end
  return quadro
end

---------------------------------------------------------------------------
-- Coluna: empilha os controles de cima para baixo dentro de um painel.
-- Os controles entram na lista do painel e na da janela (raiz).
---------------------------------------------------------------------------

local Coluna = {}
Coluna.__index = Coluna

function UI.Coluna(pai, x, y, largura, raiz)
  return setmetatable({ janela = pai, raiz = raiz or pai.raiz or pai, x = x, y = y, largura = largura }, Coluna)
end

function Coluna:Registrar(w)
  table.insert(self.raiz.widgets, w)
  if self.janela ~= self.raiz and self.janela.widgets then table.insert(self.janela.widgets, w) end
  return w
end

function Coluna:Espaco(px)
  self.y = self.y + px
end

function Coluna:Secao(texto)
  self.y = self.y + 6
  local fs = UI.Serifa(self.janela:CreateFontString(nil, "OVERLAY", "GameFontNormal"), 15)
  fs:SetPoint("TOPLEFT", self.janela, "TOPLEFT", self.x, -self.y)
  fs:SetText(texto)
  fs:SetTextColor(UI.BRONZE[1], UI.BRONZE[2], UI.BRONZE[3])
  local linha = Filete(self.janela, self.largura, 0.45)
  linha:SetPoint("TOPLEFT", self.janela, "TOPLEFT", self.x, -(self.y + 19))
  self.y = self.y + 28
  return fs
end

function Coluna:Texto(texto, fonte, altura)
  local fs = self.janela:CreateFontString(nil, "OVERLAY", fonte or "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", self.janela, "TOPLEFT", self.x, -self.y)
  fs:SetWidth(self.largura)
  fs:SetJustifyH("LEFT")
  fs:SetText(texto or "")
  self.y = self.y + (altura or 16)
  return fs
end

-- Texto que se refaz sempre que a janela atualiza.
function Coluna:TextoVivo(obterTexto, fonte, altura)
  local fs = self:Texto("", fonte, altura)
  fs.vivo = true
  fs.Atualizar = function(self2) self2:SetText(obterTexto() or "") end
  return self:Registrar(fs)
end

function Coluna:Caixa(texto, obter, definir, dica)
  local c = CreateFrame("CheckButton", nil, self.janela, "UICheckButtonTemplate")
  c:SetSize(24, 24)
  c:SetPoint("TOPLEFT", self.janela, "TOPLEFT", self.x - 3, -(self.y - 2))
  c:SetHitRectInsets(0, -(self.largura - 30), 0, 0)   -- clicar no texto também marca
  local fs = self.janela:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  fs:SetPoint("LEFT", c, "RIGHT", 4, 1)
  fs:SetWidth(self.largura - 30)
  fs:SetJustifyH("LEFT")
  fs:SetText(texto)
  local raiz = self.raiz
  c:SetScript("OnClick", function(b)
    definir(b:GetChecked() and true or false)
    UI.Atualizar(raiz)
  end)
  Dica(c, texto, dica)
  c.Atualizar = function(b) b:SetChecked(obter() and true or false) end
  c.rotulo = fs
  self.y = self.y + 28
  return self:Registrar(c)
end

function Coluna:Deslizante(texto, minimo, maximo, passo, obter, definir, formatar, dica)
  formatar = formatar or tostring
  local rotulo = self.janela:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  rotulo:SetPoint("TOPLEFT", self.janela, "TOPLEFT", self.x, -self.y)
  rotulo:SetJustifyH("LEFT")
  self.y = self.y + 20

  local menos = CreateFrame("Button", nil, self.janela, "UIPanelButtonTemplate")
  menos:SetSize(24, 20)
  menos:SetText("-")
  menos:SetPoint("TOPLEFT", self.janela, "TOPLEFT", self.x, -self.y)

  local s = CreateFrame("Slider", nil, self.janela, "BackdropTemplate")
  s:SetOrientation("HORIZONTAL")
  s:SetSize(self.largura - 64, 17)
  s:SetPoint("LEFT", menos, "RIGHT", 8, 0)
  s:SetBackdrop(FUNDO_DESLIZANTE)
  s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  s:SetMinMaxValues(minimo, maximo)
  s:SetValueStep(passo)
  if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
  s:EnableMouseWheel(true)

  local mais = CreateFrame("Button", nil, self.janela, "UIPanelButtonTemplate")
  mais:SetSize(24, 20)
  mais:SetText("+")
  mais:SetPoint("LEFT", s, "RIGHT", 8, 0)
  self.y = self.y + 30

  local function Arredondar(v)
    local n = math.floor((v - minimo) / passo + 0.5)
    v = minimo + n * passo
    if v < minimo then v = minimo elseif v > maximo then v = maximo end
    return tonumber(string.format("%.2f", v))
  end
  local function Rotulo(v)
    rotulo:SetText(texto .. ": |cffffffff" .. formatar(v) .. "|r")
  end

  local programando = false
  s:SetScript("OnValueChanged", function(_, v)
    v = Arredondar(v)
    Rotulo(v)
    if not programando then definir(v) end
  end)
  local function Passo(direcao)
    s:SetValue(Arredondar(s:GetValue() + direcao * passo))
  end
  menos:SetScript("OnClick", function() Passo(-1) end)
  mais:SetScript("OnClick", function() Passo(1) end)
  s:SetScript("OnMouseWheel", function(_, d) Passo(d > 0 and 1 or -1) end)
  Dica(s, texto, dica)

  s.Atualizar = function()
    local valor = obter()
    if type(valor) ~= "number" then return end
    programando = true
    local v = Arredondar(valor)
    s:SetValue(v)
    Rotulo(v)
    programando = false
  end
  s.menos, s.mais, s.rotulo = menos, mais, rotulo
  return self:Registrar(s)
end

-- Botão que alterna entre opções (clique direito volta). opcoes = { { valor, nome }, ... }
function Coluna:Ciclo(texto, opcoes, obter, definir, dica)
  local rotulo = self.janela:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  rotulo:SetPoint("TOPLEFT", self.janela, "TOPLEFT", self.x, -(self.y + 4))
  rotulo:SetText(texto)
  local b = CreateFrame("Button", nil, self.janela, "UIPanelButtonTemplate")
  b:SetSize(math.min(190, self.largura - 110), 22)
  b:SetPoint("TOPRIGHT", self.janela, "TOPLEFT", self.x + self.largura, -self.y)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local function Indice()
    local atual = obter()
    for i, o in ipairs(opcoes) do
      if o.valor == atual then return i end
    end
    return 1
  end
  local raiz = self.raiz
  b:SetScript("OnClick", function(_, botao)
    local i = Indice() + (botao == "RightButton" and -1 or 1)
    if i > #opcoes then i = 1 elseif i < 1 then i = #opcoes end
    definir(opcoes[i].valor)
    UI.Atualizar(raiz)
  end)
  Dica(b, texto, dica or L["Click: next option. Right-click: previous."])
  b.Atualizar = function() b:SetText(opcoes[Indice()].nome) end
  self.y = self.y + 30
  return self:Registrar(b)
end

function Coluna:Botao(texto, aoClicar, largura, dica)
  local b = CreateFrame("Button", nil, self.janela, "UIPanelButtonTemplate")
  b:SetSize(largura or 180, 22)
  b:SetPoint("TOPLEFT", self.janela, "TOPLEFT", self.x, -self.y)
  b:SetText(texto)
  b:SetScript("OnClick", aoClicar)
  Dica(b, texto, dica)
  self.y = self.y + 30
  return b
end

-- Botão que pede um segundo clique para confirmar (para ações sem volta).
function UI.Confirmar(botao, textoNormal, acao)
  local armado = false
  botao:SetText(textoNormal)
  botao:SetScript("OnClick", function(self)
    if armado then
      armado = false
      self:SetText(textoNormal)
      acao()
      return
    end
    armado = true
    self:SetText("|cffff6666" .. L["Click again"] .. "|r")
    C_Timer.After(3, function()
      if armado then
        armado = false
        self:SetText(textoNormal)
      end
    end)
  end)
end

-- Botões no rodapé, da direita para a esquerda. Com uma coluna, ajusta a altura da janela.
function UI.Rodape(janela, coluna, botoes)
  local anterior
  for _, def in ipairs(botoes) do
    local b = CreateFrame("Button", nil, janela, "UIPanelButtonTemplate")
    b:SetSize(def.largura or 110, 22)
    if anterior then
      b:SetPoint("RIGHT", anterior, "LEFT", -6, 0)
    else
      b:SetPoint("BOTTOMRIGHT", -16, 14)
    end
    b:SetText(def.texto)
    b:SetScript("OnClick", def.acao)
    Dica(b, def.texto, def.dica)
    anterior = b
    def.botao = b
  end
  if coluna then janela:SetHeight(coluna.y + 56) end
end

-- Entrada em Opções > AddOns do jogo, com um botão que abre a janela.
function UI.RegistrarNoMenu(titulo, descricao, abrir)
  if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
    return nil
  end
  local painel = CreateFrame("Frame")
  painel:Hide()
  local t = painel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  t:SetPoint("TOPLEFT", 16, -16)
  t:SetText(titulo)
  local d = painel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -10)
  d:SetWidth(520)
  d:SetJustifyH("LEFT")
  d:SetText(descricao)
  local b = CreateFrame("Button", nil, painel, "UIPanelButtonTemplate")
  b:SetSize(200, 24)
  b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -14)
  b:SetText(L["Open settings"])
  b:SetScript("OnClick", function() abrir() end)
  local ok, categoria = pcall(function()
    local c = Settings.RegisterCanvasLayoutCategory(painel, titulo)
    Settings.RegisterAddOnCategory(c)
    return c
  end)
  return ok and categoria or nil
end

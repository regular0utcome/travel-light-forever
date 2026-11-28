-- Travel Light — o minimapa some e volta junto com o resto, sem emendas.
--
-- O jogo desenha os ícones do minimapa (a seta, as marcas de missão, os pontos
-- de coleta, o grupo) e as áreas de missão sempre com força total: a
-- transparência da interface não chega neles. Então, durante o fade:
--   - o mapa recebe máscaras cada vez mais transparentes (Media\Minimapa, 32
--     degraus, redondas ou quadradas como o mapa), que apagam o terreno e as
--     áreas de missão junto com o resto da interface;
--   - os ícones encolhem na mesma medida (Minimap:SetIconScale), até sumir.
-- No fim do fade o núcleo esconde o minimapa (como sempre); na volta ele
-- reaparece ainda apagado e vai acendendo até a máscara e o tamanho dos ícones
-- de antes voltarem.
--
-- A máscara e a escala são trocadas pelo método do próprio quadro, sem passar
-- pelos ganchos de outros addons (o FlareUI e o Lucid recolocam a máscara deles
-- quando alguém a troca); para devolver, usamos o caminho normal, e cada um
-- recoloca a sua. A técnica dos ícones (escala 0, pelo método do quadro) e o
-- nome da máscara redonda do Forever vêm do FlareUI (licença MIT).

local _, ns = ...
local L = ns.L

local NIVEIS = 32                    -- degraus da máscara (0 = vazia, NIVEIS = a de antes)
local PASTA = "Interface\\AddOns\\TravelLight\\Media\\Minimapa\\"
local MASCARA_REDONDA = "ui-hud-minimap-frame-generic-mask"    -- a do Forever (um atlas)
local MASCARA_QUADRADA = "Interface\\ChatFrame\\ChatFrameBackground"

local ARQUIVOS = { Redondo = {}, Quadrado = {} }
for forma, lista in pairs(ARQUIVOS) do
  lista[0] = PASTA .. "Vazio"
  for n = 1, NIVEIS - 1 do lista[n] = string.format("%s%s%02d", PASTA, forma, n) end
end

local mapa                     -- o minimapa (Minimap)
local PorMascara, PorEscala    -- métodos do próprio quadro (sem os ganchos de outros addons)
local original                 -- a última máscara que outro código pôs (a que volta no fim)
local nivel = NIVEIS           -- degrau aplicado agora
local forma                    -- forma da máscara aplicada ("Redondo" | "Quadrado")
local escala                   -- escala dos ícones aplicada por nós (nil: a de sempre)
local base = 1                 -- a escala de sempre, lida quando o fade começa
local suja = false             -- alguém trocou a máscara no meio do fade: a nossa volta
local devolvendo = false
local falhou = { mascara = 0, escala = 0 }   -- até quando não tentar de novo (o jogo recusou)
local teste                    -- /tl minimapa N: { fracao, ate }

local function DB() return ns.DB and ns.DB() end
local Rodar = ns.Rodar or function(_, f, ...) pcall(f, ...) end   -- (protegido e medido: TravelLight.lua)

local function Forma()
  if type(GetMinimapShape) == "function" then
    local ok, f = pcall(GetMinimapShape)
    if ok and f == "SQUARE" then return "Quadrado" end
  end
  return "Redondo"
end

local function Preparar()
  if mapa then return true end
  local m = _G.Minimap
  if type(m) ~= "table" then return false end
  mapa = m
  local meta = getmetatable(m)
  local metodos = type(meta) == "table" and type(meta.__index) == "table" and meta.__index or nil
  PorMascara = (metodos and metodos.SetMaskTexture) or m.SetMaskTexture
  PorEscala = (metodos and metodos.SetIconScale) or m.SetIconScale
  if type(m.SetMaskTexture) == "function" and hooksecurefunc then
    hooksecurefunc(m, "SetMaskTexture", function(_, textura)
      if type(textura) == "string" and textura:find(PASTA, 1, true) == 1 then return end
      original = textura
      if nivel < NIVEIS and not devolvendo then suja = true end
    end)
  end
  return true
end

-- O tamanho dos ícones escolhido no Modo de Edição (o mesmo jeito do FlareUI).
local function EscalaDeSempre()
  local c = _G.MinimapCluster
  local s = Enum and Enum.EditModeMinimapSetting and Enum.EditModeMinimapSetting.IconScale
  if s and type(c) == "table" and c.HasSetting and c.GetSettingValue then
    local ok, tem = pcall(c.HasSetting, c, s)
    if ok and tem then
      local ok2, v = pcall(c.GetSettingValue, c, s)
      if ok2 and type(v) == "number" and v > 0 then return v / 100 end
    end
  end
  return 1
end

-- fracao: 0 a 1 (do tamanho de sempre)
local function AplicarEscala(fracao)
  if not PorEscala or GetTime() < falhou.escala then return end
  if escala == nil then base = EscalaDeSempre() end
  local e = base * fracao
  if escala == e then return end
  if pcall(PorEscala, mapa, e) then
    escala = e
  elseif e == 0 and pcall(PorEscala, mapa, 0.001) then   -- (se o jogo recusar o zero, o menor que ele aceitar)
    escala = e
  else
    falhou.escala = GetTime() + 10
  end
end

-- Devolve a máscara de antes (pelo caminho normal: quem cuida da máscara, como
-- o FlareUI, recoloca a dele).
local function RestaurarMascara()
  if nivel >= NIVEIS then return end
  local volta = original or (Forma() == "Quadrado" and MASCARA_QUADRADA or MASCARA_REDONDA)
  devolvendo = true
  if not pcall(mapa.SetMaskTexture, mapa, volta) and PorMascara then pcall(PorMascara, mapa, volta) end
  devolvendo = false
  nivel, forma, suja = NIVEIS, nil, false
end

local function AplicarNivel(n)
  if n >= NIVEIS then return RestaurarMascara() end
  if n == nivel and not suja then return end
  if not PorMascara or GetTime() < falhou.mascara then return end
  local f = Forma()
  suja = false
  if pcall(PorMascara, mapa, ARQUIVOS[f][n]) then
    nivel, forma = n, f
  else
    falhou.mascara = GetTime() + 10
  end
end

local function Restaurar()
  if not mapa then return end
  RestaurarMascara()
  if escala ~= nil then
    if PorEscala then pcall(PorEscala, mapa, base) end
    escala = nil
  end
end
ns.MinimapaRestaurar = Restaurar

-- Quanto do minimapa aparece agora: 1 inteiro, 0 sumido (acompanha o fade).
local function Fracao()
  if teste then
    if GetTime() < teste.ate then return teste.fracao end
    teste = nil
  end
  local db = DB()
  if not (db and db.ativo and db.mapa) then return 1 end
  if ns.NaTelaMantem and ns.NaTelaMantem("minimapa") then return 1 end
  local op = (db.opacidade or 0) / 100
  if op >= 0.99 then return 1 end
  local f = ((UIParent:GetAlpha() or 1) - op) / (1 - op)
  if f <= 0 then return 0 end
  if f >= 1 then return 1 end
  return f
end

local function Passo()
  if not Preparar() then return end
  local f = Fracao()
  if f >= 1 then
    if nivel < NIVEIS or escala ~= nil then Restaurar() end
    return
  end
  AplicarNivel(math.floor(f * NIVEIS + 0.5))
  AplicarEscala(math.floor(f * 32 + 0.5) / 32)
end

function ns.MinimapaReaplicar()
  if not Preparar() then return end
  if Fracao() >= 1 then Restaurar() else Passo() end
end

-- A cada quadro, só enquanto a interface não está inteira (ou falta devolver).
local relogio = CreateFrame("Frame")
local function TalvezPasso()
  if nivel == NIVEIS and escala == nil and not teste and (UIParent:GetAlpha() or 1) >= 1 then return end
  Passo()
end
relogio:SetScript("OnUpdate", function() Rodar("minimapa", TalvezPasso) end)

---------------------------------------------------------------------------
-- As máscaras ficam carregadas desde o começo (uma por quadro, alguns
-- segundos depois de entrar no jogo): a primeira troca no meio de um fade não
-- espera o arquivo.
---------------------------------------------------------------------------

local carregadas = {}
local cache, fila, esperar
local carregador = CreateFrame("Frame")
carregador:Hide()
local function CarregarUma(self)
  local arquivo = table.remove(fila)
  if not arquivo then self:Hide() return end
  if not carregadas[arquivo] then
    local t = cache:CreateTexture(nil, "BACKGROUND")
    t:SetTexture(arquivo)
    t:Hide()
    carregadas[arquivo] = t
  end
end
carregador:SetScript("OnUpdate", function(self, dt)
  if esperar and esperar > 0 then esperar = esperar - dt return end
  Rodar("minimapa", CarregarUma, self)
end)

local function Carregar(f)
  cache = cache or CreateFrame("Frame")
  fila = fila or {}
  for n = NIVEIS - 1, 0, -1 do
    local arquivo = ARQUIVOS[f][n]
    if not carregadas[arquivo] then fila[#fila + 1] = arquivo end
  end
  if #fila > 0 then carregador:Show() end
end

local eventos = CreateFrame("Frame")
eventos:RegisterEvent("PLAYER_ENTERING_WORLD")
eventos:SetScript("OnEvent", function()
  Preparar()
  esperar = 3
  Carregar(Forma())
end)

---------------------------------------------------------------------------
-- /tl minimapa [0-100]: sem número, o estado; com número, deixa o
-- minimapa nesse ponto do fade por 6 segundos (para ver o que o jogo apaga).
---------------------------------------------------------------------------

ns.ComandosExtras = ns.ComandosExtras or {}
ns.ComandosExtras.minimapa = function(valor)
  local p = "|cff9fd3ffTravel Light:|r "
  if not Preparar() then return print(p .. L["minimap not found."]) end
  local n = tonumber(valor)
  if n then
    n = math.max(0, math.min(100, n))
    teste = { fracao = n / 100, ate = GetTime() + 6 }
    return print(p .. string.format(L["minimap at %d%% of the fade for 6 s."], n))
  end
  local function Sim(v) return v and ("|cff66ff66" .. L["yes"] .. "|r") or ("|cffff6666" .. L["no"] .. "|r") end
  print(p .. string.format(L["minimap — shape: %s · mask step: %d of %d · icon size: %s"],
    Forma() == "Quadrado" and L["square"] or L["round"], nivel, NIVEIS,
    ns.Decimal(escala or EscalaDeSempre())))
  print("  " .. string.format(L["masks work: %s · icon size works: %s · mask to restore: %s"],
    Sim(PorMascara and GetTime() >= falhou.mascara), Sim(PorEscala and GetTime() >= falhou.escala), tostring(original or "-")))
end

ns._minimapa = {
  Passo = Passo, Restaurar = Restaurar, Fracao = Fracao, NIVEIS = NIVEIS, ARQUIVOS = ARQUIVOS,
  Estado = function() return nivel, escala, forma, original end,
  Carregadas = function() return carregadas end,
}

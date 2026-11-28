-- Travel Light — idiomas.
-- O texto do addon é escrito em inglês: cada frase em inglês é a chave, e cada
-- arquivo desta pasta traz a tradução de um idioma (ptBR.lua etc.). Frase sem
-- tradução aparece em inglês. Nomes que vêm do jogo (itens, zonas, NPCs,
-- mensagens do chat) já chegam no idioma do cliente.

local _, ns = ...

local idioma = (GetLocale and GetLocale()) or "enUS"
if idioma == "enGB" then idioma = "enUS" end
ns.IDIOMA = idioma

local L = setmetatable({}, { __index = function(_, frase) return frase end })
ns.L = L

-- Cada arquivo de idioma pede a tabela; só o idioma do jogo recebe.
function ns.NovoIdioma(codigo)
  if codigo == idioma then return L end
end

-- Separador decimal: "1,5 s" em português, "1.5 s" em inglês.
local VIRGULA = { ptBR = true, deDE = true, frFR = true, esES = true, esMX = false, itIT = true, ruRU = true }
ns.DECIMAL = VIRGULA[idioma] and "," or "."

-- A fonte serifada (Marcellus) só tem letras latinas: nos outros alfabetos,
-- títulos e bússola ficam na fonte do jogo.
local SEM_LATIM = { ruRU = true, koKR = true, zhCN = true, zhTW = true }
ns.SERIFA = not SEM_LATIM[idioma]

-- Número com uma casa decimal no formato do idioma (sem ",0").
function ns.Decimal(v)
  if v == math.floor(v) then return tostring(v) end
  return (string.format("%.1f", v):gsub("%.", ns.DECIMAL))
end

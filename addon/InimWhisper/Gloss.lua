-- InimWhisper: in-game slang hints (works without the desktop app).
-- When someone uses a common WoW word in another language, a short grey hint
-- is added after their message, for example
--   "alguien para dg? falta tanque  (anyone, dungeon, need, tank)".
-- Hints are in English or Turkish (/iw lang). Only words from the fixed list
-- below are matched, as plain text; nothing in a message is ever run.

local G = {}
InimWhisperGloss = G

-- word = { English, Turkish }
local FOREIGN = {
  -- Spanish
  dg = { "dungeon", "zindan" }, tanque = { "tank", "tank" },
  sanador = { "healer", "healer" }, curandero = { "healer", "healer" },
  mazmorra = { "dungeon", "zindan" }, banda = { "raid", "raid" }, grupo = { "group", "grup" },
  busco = { "looking for", "arıyorum" }, buscando = { "looking for", "arıyor" },
  falta = { "need", "lazım" }, faltan = { "need", "lazım" }, necesito = { "I need", "lazım" },
  alguien = { "anyone", "biri" }, quien = { "who", "kim" }, ["quién"] = { "who", "kim" },
  ayuda = { "help", "yardım" }, gracias = { "thanks", "teşekkürler" }, hola = { "hi", "selam" },
  adios = { "bye", "görüşürüz" }, ["adiós"] = { "bye", "görüşürüz" },
  oro = { "gold", "altın" }, vendo = { "selling", "satıyorum" }, compro = { "buying", "alıyorum" },
  mision = { "quest", "görev" }, ["misión"] = { "quest", "görev" }, jefe = { "boss", "boss" },
  nivel = { "level", "seviye" }, espera = { "wait", "bekle" }, vamos = { "let's go", "hadi" },
  perdon = { "sorry", "pardon" }, ["perdón"] = { "sorry", "pardon" },
  porfa = { "please", "lütfen" }, jaja = { "haha", "haha" }, jajaja = { "haha", "haha" },
  donde = { "where", "nerede" }, ["dónde"] = { "where", "nerede" }, montura = { "mount", "binek" },
  -- Portuguese
  curandeiro = { "healer", "healer" }, masmorra = { "dungeon", "zindan" },
  procuro = { "looking for", "arıyorum" }, preciso = { "I need", "lazım" },
  precisa = { "need", "lazım" }, alguem = { "anyone", "biri" }, ["alguém"] = { "anyone", "biri" },
  ajuda = { "help", "yardım" }, obrigado = { "thanks", "teşekkürler" },
  obrigada = { "thanks", "teşekkürler" }, valeu = { "thanks", "sağ ol" }, vlw = { "thanks", "sağ ol" },
  oi = { "hi", "selam" }, ouro = { "gold", "altın" }, missao = { "quest", "görev" },
  ["missão"] = { "quest", "görev" }, chefe = { "boss", "boss" }, desculpa = { "sorry", "pardon" },
  kkk = { "haha", "haha" }, kkkk = { "haha", "haha" }, onde = { "where", "nerede" },
  vc = { "you", "sen" }, ["você"] = { "you", "sen" }, vcs = { "you all", "siz" },
  -- Russian
  ["танк"] = { "tank", "tank" }, ["хил"] = { "healer", "healer" }, ["хилер"] = { "healer", "healer" },
  ["дд"] = { "dps", "dps" }, ["рейд"] = { "raid", "raid" }, ["данж"] = { "dungeon", "zindan" },
  ["группа"] = { "group", "grup" }, ["пати"] = { "group", "grup" }, ["ищу"] = { "looking for", "arıyorum" },
  ["нужен"] = { "need", "lazım" }, ["нужна"] = { "need", "lazım" }, ["кто"] = { "who", "kim" },
  ["помогите"] = { "help", "yardım" }, ["спасибо"] = { "thanks", "teşekkürler" },
  ["спс"] = { "thanks", "sağ ol" }, ["привет"] = { "hi", "selam" }, ["пока"] = { "bye", "görüşürüz" },
  ["золото"] = { "gold", "altın" }, ["голд"] = { "gold", "altın" }, ["продам"] = { "selling", "satıyorum" },
  ["куплю"] = { "buying", "alıyorum" }, ["квест"] = { "quest", "görev" }, ["босс"] = { "boss", "boss" },
  ["жди"] = { "wait", "bekle" }, ["го"] = { "let's go", "hadi" }, ["плз"] = { "please", "lütfen" },
  ["да"] = { "yes", "evet" }, ["нет"] = { "no", "hayır" }, ["где"] = { "where", "nerede" },
  -- German
  suche = { "looking for", "arıyorum" }, brauche = { "I need", "lazım" },
  heiler = { "healer", "healer" }, gruppe = { "group", "grup" }, schlachtzug = { "raid", "raid" },
  jemand = { "anyone", "biri" }, hilfe = { "help", "yardım" }, danke = { "thanks", "teşekkürler" },
  hallo = { "hi", "selam" }, verkaufe = { "selling", "satıyorum" }, kaufe = { "buying", "alıyorum" },
  warte = { "wait", "bekle" }, bitte = { "please", "lütfen" }, heute = { "today", "bugün" },
  -- French
  cherche = { "looking for", "arıyorum" }, besoin = { "need", "lazım" },
  soigneur = { "healer", "healer" }, groupe = { "group", "grup" }, donjon = { "dungeon", "zindan" },
  aide = { "help", "yardım" }, merci = { "thanks", "teşekkürler" }, salut = { "hi", "selam" },
  bonjour = { "hi", "selam" }, vends = { "selling", "satıyorum" }, svp = { "please", "lütfen" },
  stp = { "please", "lütfen" }, oui = { "yes", "evet" },
}

-- English WoW shorthand, explained only when hints are in Turkish.
local ENGLISH_SHORTHAND = {
  lf = "arıyor", lfg = "grup arıyor", lfm = "eleman arıyor",
  wts = "satıyorum", wtb = "satın alıyorum", wtt = "takas",
  inv = "davet et", pst = "fısılda", afk = "klavye başında değil", brb = "hemen dönerim",
  ty = "teşekkürler", thx = "teşekkürler", np = "sorun değil", gz = "tebrikler",
  grats = "tebrikler", oom = "mana bitti", ress = "dirilt", rez = "dirilt", gtg = "gitmem lazım",
  omw = "geliyorum", idk = "bilmiyorum", nvm = "boşver", mb = "benim hatam", sry = "pardon",
  ofc = "tabii ki", tho = "ama", rn = "şu an", plz = "lütfen", pls = "lütfen",
  dps = "hasar", aoe = "alan hasarı", cc = "kitle kontrol", pat = "devriye", add = "ek düşman",
  pull = "çek", wipe = "grup öldü", summ = "çağır", port = "ışınla", boe = "giyince bağlanan",
  bop = "alınca bağlanan", mats = "malzeme", tip = "bahşiş", ench = "büyü (enchant)",
}

local MAX_HINTS = 5

-- Lower-case ASCII and Cyrillic capitals (other letters are left as they are).
local function Lower(s)
  s = s:lower()
  s = s:gsub("\208([\144-\159])", function(c) return "\208" .. string.char(c:byte() + 32) end)
  s = s:gsub("\208([\160-\175])", function(c) return "\209" .. string.char(c:byte() - 32) end)
  s = s:gsub("\208\129", "\209\145") -- Ё -> ё
  return s
end

-- Returns the hint for a message, or nil. lang is "en" or "tr".
function G.Hint(text, lang)
  if type(text) ~= "string" or text == "" or #text > 600 then return nil end
  local turkish = lang == "tr"
  local clean = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
  local seen, hints = {}, {}
  for word in Lower(clean):gmatch("[^%s%p%d]+") do
    local entry = FOREIGN[word]
    local meaning = entry and (turkish and entry[2] or entry[1])
    if not meaning and turkish then meaning = ENGLISH_SHORTHAND[word] end
    if meaning and not seen[meaning] then
      seen[meaning] = true
      hints[#hints + 1] = meaning
      if #hints >= MAX_HINTS then break end
    end
  end
  if #hints == 0 then return nil end
  return "(" .. table.concat(hints, ", ") .. ")"
end

return G

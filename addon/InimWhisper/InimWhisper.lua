-- InimWhisper: catches chat, filters spam, adds slang hints, and shows each
-- chat line to the desktop app as a small strip of coloured blocks.
--
-- What this addon never does: it doesn't send addon messages and doesn't run
-- anything it reads in chat. It can't receive anything from the app either:
-- a translated reply only comes in when you paste it yourself (Ctrl+V) into
-- the InimWhisper window (Window.lua).
-- The desktop app only reads the strip from the screen; it never touches the
-- game's files or memory and never types or clicks in the game.

local ADDON_NAME = ...
local E = InimWhisperEncoder
local F = InimWhisperFilter
local G = InimWhisperGloss

local VERSION = "1.4.3"
-- size of one block on screen, in real pixels. A Mac may draw the game
-- smaller and scale it up, which blurs small blocks: bigger ones there.
local BLOCK_PIXELS = (IsMacClient and IsMacClient()) and 6 or 3
local HOLD_SECONDS = 0.15  -- how long each line stays on screen
local HELLO_SECONDS = 20   -- re-announce ourselves when chat is quiet
local LINGER_SECONDS = 4   -- with autohide: the strip disappears this long after the last line
local MAX_QUEUE = 80
local REPEAT_SECONDS = 30  -- the same public line from the same player is sent once

local DEFAULTS = {
  enabled = true,
  autohide = true, -- draw the strip only while there is something to send
  gloss = true,
  lang = "en",
  point = { "BOTTOMLEFT", "BOTTOMLEFT", 0, 0 },
  channels = {
    say = true, yell = true, whisper = true, party = true, raid = true,
    guild = true, officer = true, instance = true, channel = true,
  },
}

-- event -> chat type, label, flags
local EVENTS = {
  CHAT_MSG_SAY = { "say", "Say" },
  CHAT_MSG_YELL = { "yell", "Yell" },
  CHAT_MSG_WHISPER = { "whisper", "Whisper" },
  CHAT_MSG_WHISPER_INFORM = { "whisper", "Whisper", "O" },
  CHAT_MSG_BN_WHISPER = { "whisper", "BNet", "B" },
  CHAT_MSG_BN_WHISPER_INFORM = { "whisper", "BNet", "BO" },
  CHAT_MSG_PARTY = { "party", "Party" },
  CHAT_MSG_PARTY_LEADER = { "party", "Party", "L" },
  CHAT_MSG_RAID = { "raid", "Raid" },
  CHAT_MSG_RAID_LEADER = { "raid", "Raid", "L" },
  CHAT_MSG_RAID_WARNING = { "raid", "Raid", "W" },
  CHAT_MSG_GUILD = { "guild", "Guild" },
  CHAT_MSG_OFFICER = { "officer", "Officer" },
  CHAT_MSG_INSTANCE_CHAT = { "instance", "Instance" },
  CHAT_MSG_INSTANCE_CHAT_LEADER = { "instance", "Instance", "L" },
  CHAT_MSG_CHANNEL = { "channel", nil },
}

local TEXT = {
  en = {
    loaded = "loaded. Type /iw for options.",
    on = "on.", off = "off. The corner strip is hidden.",
    moving = "drag the strip, then type /iw move again to lock it.",
    locked = "strip locked.", reset = "strip moved back to the bottom-left corner.",
    gloss = "slang hints are now %s.", test = "sent 4 sample messages to the app.",
    channel = "%s is now %s.", lang = "language set to English.",
    blocked = "%s is blocked%s.", unblocked = "%s is unblocked.", notblocked = "%s wasn't blocked.",
    blocklist = "blocked players:", noblocks = "no blocked players.",
    kwadded = "rule added: %s", kwremoved = "rule removed: %s", kwnone = "no such rule.",
    kwlist = "your rules: %s", preset = "spam rule group '%s' is now %s.",
    status = "sending %s, %d waiting, %d lines hidden by filters, strip %s.",
    autohide = "the strip now shows only while lines are being sent: %s.",
    screen = "screen %dx%d, strip blocks %d px, RenderScale %s, DynamicRenderScale %s (%s).",
    size = "strip blocks are now %d pixels.", sizeHelp = "/iw size 2-12 (now %d; default %d)",
    engine = "asked the app to switch to: %s. The translation box shows the engine in use.",
    shown = "visible", hidden = "hidden",
    forever = "", forday = " for a day", forweek = " for a week",
    yes = "on", no = "off",
    help = {
      "/iw w - open or close the InimWhisper window (whispers and Battle.net, reply in any language)",
      "/iw find <text> - open the window and search names and messages",
      "/iw settings - open the settings window (/iw settings features: straight to Features)",
      "/iw saved - pinned and tagged messages",
      "/iw on / off - turn sending to the app on or off",
      "/iw test - send sample messages to the app",
      "/iw gloss - slang hints on or off",
      "/iw lang en / tr - language of messages and hints",
      "/iw move / reset - move the strip / put it back",
      "/iw size <2-12> - size of the strip's blocks in pixels (bigger if the app can't read it)",
      "/iw engine [next / gemini / google / groq ...] [model] - switch the app's translation engine",
      "/iw autohide - show the strip only while sending (default on)",
      "/iw channel <name> - toggle: say, yell, whisper, party, raid, guild, officer, instance, channel",
      "/iw block <name> [day / week] - hide a player everywhere; /iw unblock <name>; /iw blocks",
      "/iw filter add / remove <text> - hide public lines with that text; /iw filter list",
      "/iw spam <sellers / gold / recruit> - toggle a ready-made spam rule group",
      "/iw status - what is happening",
    },
  },
  tr = {
    loaded = "yüklendi. Seçenekler için /iw yazın.",
    on = "açık.", off = "kapalı. Köşedeki şerit gizlendi.",
    moving = "şeridi sürükleyin, kilitlemek için tekrar /iw move yazın.",
    locked = "şerit kilitlendi.", reset = "şerit sol alt köşeye geri alındı.",
    gloss = "argo ipuçları artık %s.", test = "uygulamaya 4 örnek mesaj gönderildi.",
    channel = "%s artık %s.", lang = "dil Türkçe olarak ayarlandı.",
    blocked = "%s engellendi%s.", unblocked = "%s engeli kaldırıldı.", notblocked = "%s engelli değildi.",
    blocklist = "engellenen oyuncular:", noblocks = "engellenen oyuncu yok.",
    kwadded = "kural eklendi: %s", kwremoved = "kural silindi: %s", kwnone = "böyle bir kural yok.",
    kwlist = "kurallarınız: %s", preset = "'%s' spam kural grubu artık %s.",
    status = "gönderim %s, %d bekleyen, filtrelerle %d satır gizlendi, şerit %s.",
    autohide = "şerit artık yalnızca mesaj gönderilirken görünür: %s.",
    screen = "ekran %dx%d, şerit blokları %d px, RenderScale %s, DynamicRenderScale %s (%s).",
    size = "şerit blokları artık %d piksel.", sizeHelp = "/iw size 2-12 (şu an %d; varsayılan %d)",
    engine = "programdan şu motora geçmesi istendi: %s. Çeviri kutusu kullanılan motoru gösterir.",
    shown = "görünür", hidden = "gizli",
    forever = "", forday = " (1 gün)", forweek = " (1 hafta)",
    yes = "açık", no = "kapalı",
    help = {
      "/iw w - InimWhisper penceresini aç/kapat (fısıltılar ve Battle.net, her dilde yanıt)",
      "/iw find <metin> - pencereyi aç, isimlerde ve mesajlarda ara",
      "/iw ayarlar - ayarlar penceresini aç (/iw ayarlar features: doğrudan Özellikler)",
      "/iw kaydedilenler - sabitlenen ve etiketlenen mesajlar",
      "/iw on / off - uygulamaya gönderimi aç/kapat",
      "/iw test - uygulamaya örnek mesajlar gönder",
      "/iw gloss - argo ipuçlarını aç/kapat",
      "/iw lang en / tr - mesajların ve ipuçlarının dili",
      "/iw move / reset - şeridi taşı / yerine koy",
      "/iw size <2-12> - şerit bloklarının piksel boyu (program okuyamıyorsa büyüt)",
      "/iw motor [next / gemini / google / groq ...] [model] - programın çeviri motorunu değiştir",
      "/iw autohide - şeridi yalnızca gönderirken göster (varsayılan açık)",
      "/iw channel <ad> - aç/kapat: say, yell, whisper, party, raid, guild, officer, instance, channel",
      "/iw block <isim> [day / week] - oyuncuyu her yerde gizle; /iw unblock <isim>; /iw blocks",
      "/iw filter add / remove <metin> - bu metni içeren genel satırları gizle; /iw filter list",
      "/iw spam <sellers / gold / recruit> - hazır spam kural grubunu aç/kapat",
      "/iw status - durum bilgisi",
    },
  },
}

local db
local playerName, playerLower
local urgent, normal = {}, {}
local seq, shownAt, lastHello = 0, 0, 0
local recent = {}
local bridge, textures = nil, {}

local function L(key, ...)
  local t = TEXT[db and db.lang or "en"] or TEXT.en
  local s = t[key] or TEXT.en[key] or key
  if select("#", ...) > 0 then return s:format(...) end
  return s
end

-- The game's chat font has no ş, ğ, İ and shows a box for them.
local PLAIN = { ["ş"] = "s", ["Ş"] = "S", ["ğ"] = "g", ["Ğ"] = "G", ["İ"] = "I" }
local function Print(msg)
  msg = tostring(msg):gsub("[\196\197][\128-\191]", PLAIN)
  DEFAULT_CHAT_FRAME:AddMessage("|cff8fd3ffInimWhisper:|r " .. msg)
end

local function CopyDefaults(src, dst)
  for k, v in pairs(src) do
    if type(v) == "table" then
      if type(dst[k]) ~= "table" then dst[k] = {} end
      CopyDefaults(v, dst[k])
    elseif dst[k] == nil then
      dst[k] = v
    end
  end
end

local function IsSecret(v)
  return issecretvalue and issecretvalue(v) or false
end

-- Remove colour codes, textures and link wrappers so only readable text is sent.
local function CleanText(text)
  text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
  text = text:gsub("|cn[^:|]*:", "")   -- colours by name, as in |cnIQ4:
  text = text:gsub("|r", "")
  text = text:gsub("|T.-|t", "")
  text = text:gsub("|A.-|a", "")
  text = text:gsub("|H.-|h(.-)|h", "%1")
  text = text:gsub("|K.-|k", "")
  text = text:gsub("[\t\r\n]", " ")
  return text
end

local function ShortName(name)
  if type(name) ~= "string" then return "?" end
  return (name:gsub("%-.*$", ""))
end

-- A plain field: no tabs or control characters, kept short.
local function Field(s, max)
  s = tostring(s or ""):gsub("[%c]", " ")
  return E.TruncateUTF8(s, max or 48)
end

------------------------------------------------------------------------
-- The on-screen bridge
------------------------------------------------------------------------

local function ScreenPixelHeight()
  if GetPhysicalScreenSize then
    local _, h = GetPhysicalScreenSize()
    if h and h > 0 then return h end
  end
  for _, cvar in ipairs({ "gxWindowedResolution", "gxFullscreenResolution", "gxResolution" }) do
    local value = GetCVar and GetCVar(cvar)
    local h = value and tonumber(value:match("%d+x(%d+)"))
    if h and h > 0 then return h end
  end
  return 1080
end

local function SetBlockColor(tex, r, g, b)
  if tex.SetColorTexture then
    tex:SetColorTexture(r / 255, g / 255, b / 255, 1)
  else
    tex:SetTexture(r / 255, g / 255, b / 255, 1)
  end
end

-- Screen height in the units of a frame with scale 1. The game uses 768
-- (whatever the UI scale), but measure it instead of assuming.
local function ScreenUnits()
  local ok, h, scale = pcall(function() return UIParent:GetHeight(), UIParent:GetEffectiveScale() end)
  if ok and h and scale and h > 0 and scale > 0 then return h * scale end
  return 768
end

-- Size every block to exactly BLOCK_PIXELS (or /iw size) real pixels.
local function Layout()
  if not bridge then return end
  local px = tonumber(db and db.blockPixels) or BLOCK_PIXELS
  local unit = px * ScreenUnits() / ScreenPixelHeight()
  bridge:SetSize(unit * E.COLS, unit * E.ROWS)
  for i, tex in ipairs(textures) do
    local col = (i - 1) % E.COLS
    local row = math.floor((i - 1) / E.COLS)
    tex:ClearAllPoints()
    tex:SetSize(unit, unit)
    tex:SetPoint("TOPLEFT", bridge, "TOPLEFT", col * unit, -row * unit)
  end
end

local function BuildBridge()
  -- No parent: scale is always 1, and it stays visible when the UI is hidden
  -- with Alt+Z.
  bridge = CreateFrame("Frame", "InimWhisperBridge", nil)
  bridge:SetFrameStrata("TOOLTIP")
  bridge:SetScale(1)
  local p = db.point
  bridge:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  bridge:SetMovable(true)
  bridge:SetClampedToScreen(true)
  bridge:EnableMouse(false)
  bridge:RegisterForDrag("LeftButton")
  bridge:SetScript("OnDragStart", bridge.StartMoving)
  bridge:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint(1)
    db.point = { point, relPoint, x, y }
  end)

  for i = 1, E.BLOCKS do
    local tex = bridge:CreateTexture(nil, "OVERLAY")
    if tex.SetSnapToPixelGrid then pcall(tex.SetSnapToPixelGrid, tex, false) end
    if tex.SetTexelSnappingBias then pcall(tex.SetTexelSnappingBias, tex, 0) end
    textures[i] = tex
  end
  Layout()
end

local function Show(payload)
  seq = (seq + 1) % 4096
  local blocks = E.Encode(seq, payload)
  for i = 1, E.BLOCKS do
    local c = blocks[i]
    SetBlockColor(textures[i], c[1], c[2], c[3])
  end
end

local Enqueue

-- Ask the app for another translation engine: "next", "prev", or an engine
-- id ("gemini") and maybe a model ("gemini gemini-2.5-flash").
local function ChooseEngine(spec)
  local id, model = tostring(spec or ""):match("^%s*(%S*)%s*(.-)%s*$")
  id = (id ~= "" and id or "next"):lower()
  if not id:match("^[a-z]+$") or #id > 20 then id = "next" end
  model = Field(model, 100)
  Enqueue("E\t" .. id .. "\t" .. model, true)
  Print(L("engine", model ~= "" and (id .. " · " .. model) or id))
end

function Enqueue(payload, isUrgent)
  if isUrgent then
    if #urgent >= MAX_QUEUE then table.remove(urgent, 1) end
    urgent[#urgent + 1] = payload
  else
    -- busy public chat is the first thing to drop
    if #normal >= MAX_QUEUE then table.remove(normal, 1) end
    normal[#normal + 1] = payload
  end
end

local function HelloPayload()
  local locale = (GetLocale and GetLocale()) or "enUS"
  local realm = (GetRealmName and GetRealmName()) or ""
  lastHello = GetTime()
  return table.concat({ "H", VERSION, locale, Field(playerName), Field(realm) }, "\t")
end

local function Hello()
  Enqueue(HelloPayload(), true)
end

local function OnUpdate()
  if not db.enabled then return end
  local now = GetTime()
  local busy = #urgent > 0 or #normal > 0
  if now - shownAt < HOLD_SECONDS then return end
  if not db.autohide then
    -- always visible: keep telling the app we are here
    if not busy and now - lastHello >= HELLO_SECONDS then Hello() end
  elseif busy and not bridge:IsShown() and now - lastHello >= HELLO_SECONDS then
    -- coming back after a quiet spell: say who we are before the first line
    table.insert(urgent, 1, HelloPayload())
  end
  local payload = table.remove(urgent, 1) or table.remove(normal, 1)
  if payload then
    if not bridge:IsShown() then bridge:Show() end
    Show(payload)
    shownAt = now
  elseif db.autohide and bridge:IsShown() and not bridge:IsMouseEnabled()
      and now - shownAt >= LINGER_SECONDS then
    -- nothing left to send: take the strip off the screen
    bridge:Hide()
  end
end

-- Shared with Window.lua (the messenger window).
InimWhisper = {
  Enqueue = function(payload, isUrgent) Enqueue(payload, isUrgent) end,
  Field = Field,
  CleanText = CleanText,
  ShortName = ShortName,
  IsSecret = IsSecret,
  Print = Print,
  ChooseEngine = ChooseEngine,
  DB = function() return db end,
}

------------------------------------------------------------------------
-- Chat events
------------------------------------------------------------------------

local function ClassOf(guid)
  if type(guid) ~= "string" or guid == "" or IsSecret(guid) or not GetPlayerInfoByGUID then
    return ""
  end
  local ok, _, classFile = pcall(GetPlayerInfoByGUID, guid)
  return ok and classFile or ""
end

local function BattleNetName(presenceID)
  if not presenceID or IsSecret(presenceID) then return "BNet" end
  if C_BattleNet and C_BattleNet.GetAccountInfoByID then
    local ok, info = pcall(C_BattleNet.GetAccountInfoByID, presenceID)
    if ok and info and type(info.battleTag) == "string" then
      return (info.battleTag:gsub("#.*$", ""))
    end
  end
  return "BNet"
end

InimWhisper.ClassOf = ClassOf
InimWhisper.BattleNetName = BattleNetName

local function ChannelLabel(channelString, channelBaseName)
  local label = channelBaseName
  if type(label) ~= "string" or label == "" then
    label = (channelString or "Channel"):gsub("^%d+%.%s*", "")
  end
  return (label:gsub("%s*%-.*$", "")) -- "Trade - City" -> "Trade"
end

InimWhisper.ChannelLabel = ChannelLabel

local function OnChat(event, text, sender, _, channelString, _, _, _, channelNumber,
                      channelBaseName, _, _, guid, presenceID)
  local info = EVENTS[event]
  if not info or not db.enabled then return end
  if type(text) ~= "string" or IsSecret(text) or IsSecret(sender) then return end
  local chatType, label, flags = info[1], info[2], info[3] or ""
  if not db.channels[chatType] then return end
  local outgoing = flags:find("O", 1, true) ~= nil
  local bnet = flags:find("B", 1, true) ~= nil
  if not outgoing and not bnet and ShortName(sender) == playerName then return end
  if not bnet and F.ShouldHide(event, text, sender) then
    db.hiddenCount = (db.hiddenCount or 0) + 1
    return
  end

  text = CleanText(text)
  if not text:find("%S") then return end

  local who = bnet and BattleNetName(presenceID) or ShortName(sender)
  local number = ""
  if chatType == "channel" then
    label = ChannelLabel(channelString, channelBaseName)
    number = tostring(tonumber(channelNumber) or "")
    local key = who .. "\1" .. text
    local now = GetTime()
    if recent[key] and now - recent[key] < REPEAT_SECONDS then return end
    recent[key] = now
  end
  if playerLower and not outgoing and text:lower():find(playerLower, 1, true) then
    flags = flags .. "M"
  end

  local payload = table.concat({
    "M", chatType, Field(label, 32), number, Field(who), ClassOf(guid), flags, text,
  }, "\t")
  local isUrgent = chatType == "whisper" or chatType == "party" or chatType == "raid"
    or chatType == "instance" or chatType == "guild" or chatType == "officer"
  Enqueue(payload, isUrgent)
end

local function ForgetOldRepeats()
  local now = GetTime()
  for key, t in pairs(recent) do
    if now - t > REPEAT_SECONDS then recent[key] = nil end
  end
end

------------------------------------------------------------------------
-- Chat frame filters: hide blocked players / spam, add slang hints
------------------------------------------------------------------------

local function MessageFilter(self, event, msg, author, ...)
  if not db then return false end
  if type(msg) ~= "string" or IsSecret(msg) or IsSecret(author) then return false end
  if F.ShouldHide(event, msg, author) then return true end
  if db.gloss and ShortName(author) ~= playerName then
    local hint = G.Hint(msg, db.lang)
    if hint then
      return false, msg .. "  |cff9d9d9d" .. hint .. "|r", author, ...
    end
  end
  return false
end

local function AddFilters()
  local add = ChatFrame_AddMessageEventFilter
    or (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter)
  if not add then return end
  for chatEvent in pairs(EVENTS) do
    if not chatEvent:find("INFORM", 1, true) and not chatEvent:find("BN_", 1, true) then
      pcall(add, chatEvent, MessageFilter)
    end
  end
end

------------------------------------------------------------------------
-- Start-up
------------------------------------------------------------------------

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event, ...)
  if event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" then
    Layout()
  elseif event == "PLAYER_LOGIN" then
    InimWhisperDB = InimWhisperDB or {}
    db = InimWhisperDB
    CopyDefaults(DEFAULTS, db)
    F.Init(db)
    playerName = UnitName("player")
    playerLower = playerName and playerName:lower()
    BuildBridge()
    AddFilters()
    if db.enabled then bridge:Show() else bridge:Hide() end
    Hello()
    for chatEvent in pairs(EVENTS) do
      pcall(self.RegisterEvent, self, chatEvent)
    end
    pcall(self.RegisterEvent, self, "DISPLAY_SIZE_CHANGED")
    pcall(self.RegisterEvent, self, "UI_SCALE_CHANGED")
    self:SetScript("OnUpdate", OnUpdate)
    if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(60, ForgetOldRepeats) end
    Print(L("loaded"))
  else
    OnChat(event, ...)
  end
end)

------------------------------------------------------------------------
-- Slash commands
------------------------------------------------------------------------

local function OnOff(v) return v and L("yes") or L("no") end

local function Test()
  Enqueue("M\twhisper\tWhisper\t\tPedro\tPALADIN\t\thola! vienes a la mazmorra? falta tanque", true)
  Enqueue("M\tparty\tParty\t\tMaria\tPRIEST\tL\tvoce tem bandagem? obrigada", true)
  Enqueue("M\tchannel\tTrade\t2\tIvan\tWARRIOR\t\tкто идёт в рейд сегодня?", false)
  Enqueue("M\tguild\tGuild\t\tKlaus\tMAGE\t\tHat jemand Lust auf Gnomeregan heute Abend?", true)
end

SLASH_INIMWHISPER1 = "/iw"
SLASH_INIMWHISPER2 = "/inimwhisper"
SlashCmdList.INIMWHISPER = function(input)
  local cmd, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = (cmd or ""):lower()
  if (cmd == "w" or cmd == "window") and InimWhisperWindow then
    InimWhisperWindow.Toggle()
  elseif (cmd == "settings" or cmd == "ayarlar" or cmd == "options") and InimWhisperWindow then
    InimWhisperWindow.ToggleSettings(rest ~= "" and rest:lower() or nil)
  elseif (cmd == "saved" or cmd == "kaydedilenler" or cmd == "pins") and InimWhisperWindow then
    InimWhisperWindow.Show()
    InimWhisperWindow.ToggleSaved()
  elseif (cmd == "find" or cmd == "ara") and InimWhisperWindow then
    InimWhisperWindow.Show()
    InimWhisperWindow.Search(rest)
  elseif cmd == "on" or cmd == "off" then
    db.enabled = (cmd == "on")
    if db.enabled then bridge:Show() else bridge:Hide() end
    Print(L(cmd))
  elseif cmd == "move" then
    local moving = not bridge:IsMouseEnabled()
    bridge:EnableMouse(moving)
    if moving and db.enabled then bridge:Show() end
    Print(moving and L("moving") or L("locked"))
  elseif cmd == "reset" then
    db.point = { "BOTTOMLEFT", "BOTTOMLEFT", 0, 0 }
    bridge:ClearAllPoints()
    bridge:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
    Print(L("reset"))
  elseif cmd == "size" then
    local n = tonumber(rest)
    if n and n >= 2 and n <= 12 then
      db.blockPixels = math.floor(n)
      Layout()
      if db.enabled then bridge:Show() end
      Print(L("size", db.blockPixels))
    else
      Print(L("sizeHelp", tonumber(db.blockPixels) or BLOCK_PIXELS, BLOCK_PIXELS))
    end
  elseif cmd == "engine" or cmd == "motor" then
    ChooseEngine(rest)
  elseif cmd == "autohide" then
    db.autohide = not db.autohide
    if db.enabled then bridge:Show() end
    Print(L("autohide", OnOff(db.autohide)))
  elseif cmd == "gloss" then
    db.gloss = not db.gloss
    Print(L("gloss", OnOff(db.gloss)))
  elseif cmd == "lang" and (rest == "en" or rest == "tr") then
    db.lang = rest
    Print(L("lang"))
  elseif cmd == "test" then
    Test()
    Print(L("test"))
  elseif cmd == "channel" and db.channels[rest:lower()] ~= nil then
    local name = rest:lower()
    db.channels[name] = not db.channels[name]
    Print(L("channel", name, OnOff(db.channels[name])))
  elseif cmd == "block" and rest ~= "" then
    local name, duration = rest:match("^(%S+)%s*(%S*)")
    duration = duration:lower()
    if F.Block(name, duration) then
      local suffix = duration == "day" and L("forday") or duration == "week" and L("forweek") or L("forever")
      Print(L("blocked", ShortName(name), suffix))
    end
  elseif cmd == "unblock" and rest ~= "" then
    Print(F.Unblock(rest) and L("unblocked", rest) or L("notblocked", rest))
  elseif cmd == "blocks" then
    local list = F.BlockList()
    if #list == 0 then Print(L("noblocks")) return end
    Print(L("blocklist"))
    for _, e in ipairs(list) do
      local until_ = e.untilTime == 0 and "" or (" - " .. date("%Y-%m-%d %H:%M", e.untilTime))
      Print("  " .. e.name .. until_)
    end
  elseif cmd == "filter" then
    local sub, text = rest:match("^(%S*)%s*(.-)$")
    sub = (sub or ""):lower()
    if sub == "add" and F.AddKeyword(text) then
      Print(L("kwadded", text:lower()))
    elseif sub == "remove" then
      Print(F.RemoveKeyword(text) and L("kwremoved", text:lower()) or L("kwnone"))
    else
      Print(L("kwlist", #db.keywords > 0 and table.concat(db.keywords, ", ") or "-"))
    end
  elseif cmd == "spam" and F.PRESETS[rest:lower()] then
    local name = rest:lower()
    db.presets[name] = not db.presets[name]
    Print(L("preset", name, OnOff(db.presets[name])))
  elseif cmd == "status" then
    Print(L("status", OnOff(db.enabled), #urgent + #normal, db.hiddenCount or 0,
      bridge:IsShown() and L("shown") or L("hidden")))
    -- for "the app can't find the strip": what the game draws it at
    local w, h = 0, 0
    if GetPhysicalScreenSize then w, h = GetPhysicalScreenSize() end
    local function cvar(name)
      local get = (C_CVar and C_CVar.GetCVar) or GetCVar
      local ok, v = pcall(get or function() end, name)
      return ok and v or "?"
    end
    Print(L("screen", tonumber(w) or 0, tonumber(h) or 0, tonumber(db.blockPixels) or BLOCK_PIXELS,
      cvar("RenderScale"), cvar("DynamicRenderScale"), (IsMacClient and IsMacClient()) and "Mac" or "Windows"))
  else
    for _, line in ipairs(L("help")) do Print(line) end
  end
end

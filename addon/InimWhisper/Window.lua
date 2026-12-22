-- InimWhisper window: your whispers and Battle.net whispers in one small
-- messenger window.
--
-- Replying in another language:
--   1. Type in your own language and press Enter. The text goes to the
--      desktop app through the corner strip, like every chat line does.
--   2. The app translates it, puts it on the clipboard and shows
--      "Translation ready - Ctrl+V" next to this window.
--   3. You press Ctrl+V here. This window sees the translation you pasted and
--      sends it to the person the conversation is with.
--
-- The app can't put anything into the game: a translation only comes in when
-- you paste it yourself, and only your own key press sends it.

local IW = InimWhisper
local strsplit = strsplit or function(sep, str)
  local out = {}
  for part in (str .. sep):gmatch("(.-)" .. sep) do out[#out + 1] = part end
  return unpack(out)
end
local E = InimWhisperEncoder
local G = InimWhisperGloss
local W = {}
InimWhisperWindow = W

local MAX_CONVERSATIONS = 60
local MAX_GROUP_MESSAGES = 100   -- group chats and channels
local PREFIX = "InimWhisper"     -- addon messages: "do you use InimWhisper too?"
local MIN_W, MIN_H, MAX_W, MAX_H = 520, 330, 1400, 1000
local LIST_WIDTH, TITLE_HEIGHT, ROW_HEIGHT, SEARCH_HEIGHT, TAB_HEIGHT = 210, 30, 44, 34, 30
local ROUND_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local MEDIA = "Interface\\AddOns\\InimWhisper\\Media\\"

-- Reactions (Twemoji, CC-BY 4.0), 64-px cells in one 512x64 atlas.
local REACTIONS = { "heart", "thumbsup", "laugh", "smile", "wow", "sad", "clap", "gg" }
local REACTION_INDEX = {}
for i, k in ipairs(REACTIONS) do REACTION_INDEX[k] = i end

local function ReactionIcon(key, size)
  local i = REACTION_INDEX[key]
  if not i then return "" end
  size = size or 14
  return string.format("|T%sreactions:%d:%d:0:0:512:64:%d:%d:0:64|t", MEDIA, size, size, (i - 1) * 64, i * 64)
end

-- A short fingerprint of a message, so both sides can name it.
local function Hash(text)
  local h = 5381
  text = (text or ""):sub(1, 120)
  for i = 1, #text do h = (h * 33 + text:byte(i)) % 16777216 end
  return string.format("%06x", h)
end
W.Hash = Hash
local TOAST_SECONDS = 6
-- WoW's default font (Friz Quadrata) has no ş, ğ, ı and other Latin
-- Extended letters; Arial Narrow, the chat font of western clients, has them.
local WESTERN_FACE = "Fonts\\ARIALN.TTF"
local POSITION_SECONDS = 10   -- remind the app where the window is
local MARKER = "%[iw:(%d+)%]%s?"
local ACCENT = { 0.56, 0.83, 1 }
local BNET_COLOR = "82c5ff"
local DEFAULT_COLOR = "d6dbe5"

-- code, Turkish name, English name
local LANGS = {
  { "en", "İngilizce", "English" }, { "de", "Almanca", "German" },
  { "es", "İspanyolca", "Spanish" }, { "fr", "Fransızca", "French" },
  { "ru", "Rusça", "Russian" }, { "pt", "Portekizce", "Portuguese" },
  { "it", "İtalyanca", "Italian" }, { "pl", "Lehçe", "Polish" },
  { "uk", "Ukraynaca", "Ukrainian" }, { "nl", "Felemenkçe", "Dutch" },
  { "sv", "İsveççe", "Swedish" }, { "da", "Danca", "Danish" },
  { "nb", "Norveççe", "Norwegian" }, { "fi", "Fince", "Finnish" },
  { "ro", "Romence", "Romanian" }, { "cs", "Çekçe", "Czech" },
  { "hu", "Macarca", "Hungarian" }, { "bg", "Bulgarca", "Bulgarian" },
  { "el", "Yunanca", "Greek" }, { "az", "Azerbaycanca", "Azerbaijani" },
  { "ar", "Arapça", "Arabic" }, { "zh-CN", "Çince (basit)", "Chinese (Simplified)" },
  { "zh-TW", "Çince (geleneksel)", "Chinese (Traditional)" }, { "ko", "Korece", "Korean" },
  { "ja", "Japonca", "Japanese" }, { "tr", "Türkçe", "Turkish" },
}
local LANG_INDEX = {}
for i, l in ipairs(LANGS) do LANG_INDEX[l[1]] = i end

local TEXT = {
  en = {
    placeholder = "Type in your language · Enter translates",
    placeholderRaw = "Type · Enter sends",
    auto = "Auto", raw = "As typed",
    autoTip = "The app picks the language this person writes in.",
    rawTip = "Send what you type, without translating.",
    langTip = "Translate into %s. Right-click: remove from the bar.",
    addTip = "Add a language",
    pick = "Pick a conversation on the left.",
    empty = "No whispers yet. Whispers and Battle.net whispers show up here.",
    waiting = "Translating… press Ctrl+V when the app says \"Translation ready\".",
    sent = "Sent.",
    stale = "This translation was for another message. Press Enter to send it as it is.",
    bnetOffline = "%s isn't online on Battle.net.",
    failed = "Couldn't send: %s",
    you = "You", bnet = "Battle.net",
    keys = "Enter: translate · Ctrl+V: send",
    launcher = "InimWhisper - click to open, drag to move",
    markRead = "Mark all as read", settings = "Settings", close = "Close",
    pin = "Pin to top", unpin = "Unpin", read = "Mark as read", delete = "Delete conversation",
    online = "Online", away = "Away", busy = "Busy", offline = "Offline", level = "Level %d",
    today = "Today", yesterday = "Yesterday",
    sendTip = "Same as Enter: translate, or send when \"As typed\" is on.",
    resize = "Drag to resize",
    sWindow = "Window", sFont = "Text size", sChatFont = "Chat text size", sAlpha = "Background opacity",
    sBox = "Translation box (desktop app)", sBoxWidth = "Width", sBoxText = "Text size",
    sBoxNote = "Its height follows this window. Resize the window to change it.",
    sNotify = "Notifications", sLauncher = "Show the InimWhisper button",
    sPulse = "Make the button glow on new messages", sToast = "Show a preview next to the button",
    sSound = "Play a sound on new messages",
    sChat = "Chat", sHideChat = "Hide whispers in the normal chat window",
    sFooter = "Saved for this character. Key: Options > Keybindings > AddOns.",
    tabW = "Whispers", tabG = "Group", tabC = "Channels",
    gParty = "Party", gRaid = "Raid", gInstance = "Instance", gGuild = "Guild", gOfficer = "Officer",
    cNearby = "Nearby (say, yell)",
    usesIW = "uses InimWhisper",
    copyText = "Copy message", copyName = "Copy name", whisper = "Whisper", invite = "Invite to group", invited = "Invited %s to the group", requested = "Asked to join %s's group", inviteMenu = "Click \"Invite\" in the game's menu", leftGroup = "You left this group at %s", waitingLong = "No translation yet. Is the InimWhisper app running? It shows \"Translation ready\" when you can press Ctrl+V.", groupOver = "This group is over: messages here reach no one. Write in the newest group conversation.",
    copyHint = "Ctrl+C copies · Esc closes",
    trashTip = "Delete this conversation and its history (here and in the app)",
    trashAgain = "Click again to delete",
    lockdown = "The game doesn't let add-ons send chat right now. The text is in the chat box: press Enter.",
    noChannel = "You aren't in this channel.",
    sLang = "Language", sUi = "Window language", sUiAuto = "Auto",
    sReload = "Reload to apply", sFavs = "Languages on the bar",
    sKeep = "Messages kept per conversation",
    sRecordGroups = "Show group chats (party, raid, guild)", sRecordChannels = "Show channels (General, Trade…)",
    sTabs = "Tabs", sTabsIn = "In the list", sTabsBelow = "Below (WoW)",
    note = "Note", addNote = "Add a note", editNote = "Edit the note", noteTitle = "Note about %s",
    save = "Save", cancel = "Cancel", react = "React",
    typing = "typing…", missed = "%d messages came while you were busy",
    sNotifyFrom = "Notify me for", sFromAll = "Everyone", sFromKnown = "Friends and guild",
    sQuietCombat = "Stay quiet in combat (show what came afterwards)",
    sQuietInstance = "Stay quiet in dungeons and raids",
    sOpenOnWhisper = "Open whispers here (Friends list, names in chat, R, /w)",
    sMergeBNet = "A Battle.net friend's character whispers go into their Battle.net conversation",
    search = "Search names and messages · Enter: new chat",
    market = "Market board", marketSell = "Selling", marketBuy = "Buying",
    marketHelp = "WTS / WTB lines from your channels in the last hour, by item",
    marketEmpty = "No WTS or WTB lines in your channels in the last hour.",
    whisperTo = "Whisper %s", block = "Block", unblock = "Unblock", blocked = "%s is blocked",
    sBlock = "Blocking and spam", sSellers = "Hide boost and carry sellers in channels",
    sGold = "Hide gold sellers", sRecruit = "Hide guild recruiting", sRepeats = "Hide the same line repeated within 5 minutes",
    sBlockedList = "Blocked players (%d) – click to unblock", noneBlocked = "Nobody is blocked.",
    sQuick = "Quick replies (separate with ;) – they are translated",
    sTemplates = "Group and trade templates (separate with ;) – sent as written",
    templates = "Templates", templateRaw = "Template: sent as written, without translating",
    templateList = { "LFM [dungeon], need tank and healer, whisper me", "LF1M healer for [dungeon], then go",
      "WTS [item], whisper me", "WTB [item], paying well", "LFG [dungeon], [class] [level]" },
    sKeywords = "Alert me when a channel mentions (comma-separated)",
    sKeywordSound = "Play a sound for these words",
    sShare = "Share reactions and \"typing…\" with InimWhisper users",
    keywordHit = "%s mentioned your word",
    r_heart = "Heart", r_thumbsup = "Thumbs up", r_laugh = "Laugh", r_smile = "Smile",
    r_wow = "Wow", r_sad = "Sad", r_clap = "Clap", r_gg = "GG",
    sIcon = "Button icon", iconLogo = "Logo", iconBubble = "Bubbles", iconBubbleGold = "Gold bubbles",
    iconLetter = "Letter", iconScroll = "Scroll",
    sTheme = "Theme", newChat = "New chat: type a name in the search box and press Enter",
    quick = "Quick replies", newMessages = "New messages",
    notOnline = "%s isn't online. Your message wasn't sent; it is back in the box.",
    now = "now", agoM = "%dm", agoH = "%dh", agoD = "%dd",
    quickList = { "On my way!", "One minute, please.", "Thanks!", "I'm busy right now, I'll write later.",
      "OK", "Can you invite me?", "Sorry, not now." },
    catLook = "Look", catLang = "Language", catBox = "Translation box", catNotify = "Notifications",
    catChat = "Chat", catReplies = "Quick replies", catFeatures = "Features", catBlock = "Blocking",
    sFeaturesIntro = "Optional extras. Turning one off only hides it: your pins and tags stay saved.",
    sPins = "Message pinning: keep important messages in Saved",
    sTags = "Message tags: label messages and filter by label",
    sCustomTags = "Your own tags (separate with ;)",
    sCustomTagsNote = "Up to 10, besides Important, Friend, Guild, Trade, Dungeon, Raid, Quest, PvP, Follow up and Ignore.",
    sAppFeatures = "In the desktop app",
    sAppFeaturesNote = "Tone of incoming messages, comparing translation engines and live statistics are in the InimWhisper app. Turn them on or off there: Settings > Features.",
    pinMsg = "Pin message", unpinMsg = "Unpin message", msgPinned = "Message pinned: see Saved (pin button at the top)", msgUnpinned = "Message unpinned", tagMsg = "Tags…",
    engineBtn = "Engine", engineNext = "Next engine in the app", engineTip = "Translation engine of the desktop app. Engines that need a key are set up in the app (Settings > Engines).",
    saved = "Saved messages", savedAll = "All", savedPinned = "Pinned",
    savedEmpty = "Nothing saved yet. Right-click a message and pick \"Pin message\" or \"Tags…\". Saved messages stay even when their conversation is deleted.",
    removeSaved = "Remove from Saved", openConv = "Open the conversation",
    t_important = "Important", t_friend = "Friend", t_guild = "Guild", t_trade = "Trade", t_dungeon = "Dungeon",
    t_raid = "Raid", t_quest = "Quest", t_pvp = "PvP", t_followup = "Follow up", t_ignore = "Ignore",
  },
  tr = {
    placeholder = "Kendi dilinde yaz · Enter çevirir",
    placeholderRaw = "Yaz · Enter gönderir",
    auto = "Oto", raw = "Çevirme",
    autoTip = "Program bu kişinin yazdığı dili seçer.",
    rawTip = "Yazdığını çevirmeden gönder.",
    langTip = "%s diline çevir. Sağ tık: çubuktan kaldır.",
    addTip = "Dil ekle",
    pick = "Soldan bir konuşma seç.",
    empty = "Henüz fısıltı yok. Fısıltılar ve Battle.net mesajları burada görünür.",
    waiting = "Çevriliyor… program \"Çeviri hazır\" deyince Ctrl+V'ye bas.",
    sent = "Gönderildi.",
    stale = "Bu çeviri başka bir mesaja ait. Olduğu gibi göndermek için Enter'a bas.",
    bnetOffline = "%s Battle.net'te çevrimiçi değil.",
    failed = "Gönderilemedi: %s",
    you = "Sen", bnet = "Battle.net",
    keys = "Enter: çevir · Ctrl+V: gönder",
    launcher = "InimWhisper - açmak için tıkla, taşımak için sürükle",
    markRead = "Tümünü okundu işaretle", settings = "Ayarlar", close = "Kapat",
    pin = "Üste sabitle", unpin = "Sabitlemeyi kaldır", read = "Okundu işaretle",
    delete = "Konuşmayı sil",
    online = "Çevrimiçi", away = "Uzakta", busy = "Meşgul", offline = "Çevrimdışı",
    level = "Seviye %d", today = "Bugün", yesterday = "Dün",
    sendTip = "Enter ile aynı: çevirir, \"Çevirme\" seçiliyse gönderir.",
    resize = "Boyutlandırmak için sürükle",
    sWindow = "Pencere", sFont = "Yazı boyutu", sChatFont = "Sohbet yazı boyutu", sAlpha = "Arka plan opaklığı",
    sBox = "Çeviri kutusu (masaüstü programı)", sBoxWidth = "Genişlik", sBoxText = "Yazı boyutu",
    sBoxNote = "Yüksekliği bu pencereyi izler; pencereyi boyutlandırınca değişir.",
    sNotify = "Bildirimler", sLauncher = "InimWhisper düğmesini göster",
    sPulse = "Yeni mesajda düğme parlasın", sToast = "Düğmenin yanında önizleme göster",
    sSound = "Yeni mesajda ses çal",
    sChat = "Sohbet", sHideChat = "Fısıltıları normal sohbet penceresinde gizle",
    sFooter = "Bu karakter için saklanır. Kısayol: Seçenekler > Tuş Atamaları > AddOns.",
    tabW = "Fısıltılar", tabG = "Grup", tabC = "Kanallar",
    gParty = "Grup", gRaid = "Baskın", gInstance = "Zindan grubu", gGuild = "Lonca", gOfficer = "Subay",
    cNearby = "Yakındakiler (söyle, bağır)",
    usesIW = "InimWhisper kullanıyor",
    copyText = "Mesajı kopyala", copyName = "İsmi kopyala", whisper = "Fısılda", invite = "Gruba davet et", invited = "%s gruba davet edildi", requested = "%s grubuna katılma isteği gönderildi", inviteMenu = "Oyunun menüsünde \"Davet et\"e tıkla", leftGroup = "Bu gruptan %s'de ayrıldın", waitingLong = "Çeviri henüz gelmedi. InimWhisper programı açık mı? Ctrl+V'ye basabileceğin an program \"Çeviri hazır\" der.", groupOver = "Bu grup bitti, buraya yazılanlar kimseye gitmez. En yeni grup sohbetine yaz.",
    copyHint = "Ctrl+C kopyalar · Esc kapatır",
    trashTip = "Bu konuşmayı ve geçmişini sil (burada ve programda)",
    trashAgain = "Silmek için tekrar tıkla",
    lockdown = "Oyun şu an addon'ların mesaj göndermesine izin vermiyor. Metin sohbet kutusunda: Enter'a bas.",
    noChannel = "Bu kanalda değilsin.",
    sLang = "Dil", sUi = "Pencerenin dili", sUiAuto = "Oto",
    sReload = "Uygulamak için yeniden yükle", sFavs = "Çubuktaki çeviri dilleri",
    sKeep = "Konuşma başına saklanan mesaj",
    sRecordGroups = "Grup sohbetlerini göster (grup, baskın, lonca)", sRecordChannels = "Kanalları göster (Genel, Ticaret…)",
    sTabs = "Sekmeler", sTabsIn = "Listenin içinde", sTabsBelow = "Altta (WoW)",
    note = "Not", addNote = "Not ekle", editNote = "Notu düzenle", noteTitle = "%s hakkında not",
    save = "Kaydet", cancel = "Vazgeç", react = "Tepki ver",
    typing = "yazıyor…", missed = "Meşgulken %d mesaj geldi",
    sNotifyFrom = "Bildirim gelsin", sFromAll = "Herkesten", sFromKnown = "Arkadaş ve loncadan",
    sQuietCombat = "Dövüşte sessiz kal (sonra gelenleri göster)",
    sQuietInstance = "Zindan ve baskında sessiz kal",
    sOpenOnWhisper = "Fısıldarken bu pencere açılsın (arkadaş listesi, isimler, R, /w)",
    sMergeBNet = "Battle.net arkadaşının karakteriyle yazışma, Battle.net sohbetinde dursun",
    search = "İsim veya mesaj ara · Enter: yeni sohbet",
    market = "İlan özeti", marketSell = "Satan", marketBuy = "Arayan",
    marketHelp = "Kanallarındaki son bir saatin WTS / WTB ilanları, eşyaya göre",
    marketEmpty = "Son bir saatte kanallarında WTS ya da WTB ilanı yok.",
    whisperTo = "%s kişisine fısılda", block = "Engelle", unblock = "Engeli kaldır", blocked = "%s engellendi",
    sBlock = "Engelleme ve spam", sSellers = "Kanallarda boost / carry satanları gizle",
    sGold = "Gold satıcılarını gizle", sRecruit = "Lonca alım ilanlarını gizle",
    sRepeats = "5 dakika içinde tekrarlanan aynı mesajı gizle",
    sBlockedList = "Engellenenler (%d) – kaldırmak için tıkla", noneBlocked = "Engellenen kimse yok.",
    sQuick = "Hazır yanıtlar (; ile ayır) – çevrilir",
    sTemplates = "Grup ve ticaret şablonları (; ile ayır) – yazıldığı gibi gider",
    templates = "Şablonlar", templateRaw = "Şablon: çevrilmeden, yazıldığı gibi gönderilecek",
    templateList = { "LFM [dungeon], need tank and healer, whisper me", "LF1M healer for [dungeon], then go",
      "WTS [item], whisper me", "WTB [item], paying well", "LFG [dungeon], [class] [level]" },
    sKeywords = "Kanallarda geçince uyar (virgülle ayır)",
    sKeywordSound = "Bu kelimelerde ses çal",
    sShare = "InimWhisper kullananlarla tepki ve \"yazıyor…\" paylaş",
    keywordHit = "%s kelimeni yazdı",
    r_heart = "Kalp", r_thumbsup = "Beğen", r_laugh = "Gül", r_smile = "Gülümse",
    r_wow = "Şaşır", r_sad = "Üzül", r_clap = "Alkış", r_gg = "GG",
    sIcon = "Düğme simgesi", iconLogo = "Logo", iconBubble = "Baloncuk", iconBubbleGold = "Altın baloncuk",
    iconLetter = "Mektup", iconScroll = "Parşömen",
    sTheme = "Tema", newChat = "Yeni sohbet: arama kutusuna bir isim yaz ve Enter'a bas",
    quick = "Hazır yanıtlar", newMessages = "Yeni mesajlar",
    notOnline = "%s şu an oyunda değil. Mesajın gitmedi; kutuya geri kondu.",
    now = "şimdi", agoM = "%ddk", agoH = "%dsa", agoD = "%dg",
    quickList = { "Geliyorum!", "Bir dakika lütfen.", "Teşekkürler!", "Şu an meşgulüm, sonra yazarım.",
      "Tamam", "Davet eder misin?", "Kusura bakma, şu an olmaz." },
    catLook = "Görünüm", catLang = "Dil", catBox = "Çeviri kutusu", catNotify = "Bildirimler",
    catChat = "Sohbet", catReplies = "Hazır yanıtlar", catFeatures = "Özellikler", catBlock = "Engelleme",
    sFeaturesIntro = "İsteğe bağlı ekler. Kapatmak yalnızca gizler: sabitlediğin ve etiketlediğin mesajlar silinmez.",
    sPins = "Mesaj sabitleme: önemli mesajlar Kaydedilenler'de dursun",
    sTags = "Mesaj etiketleri: mesajlara etiket ver, etikete göre süz",
    sCustomTags = "Kendi etiketlerin (; ile ayır)",
    sCustomTagsNote = "En fazla 10 tane; Önemli, Arkadaş, Lonca, Ticaret, Zindan, Baskın, Görev, PvP, Takip ve Yoksay'a ek olarak.",
    sAppFeatures = "Masaüstü programında",
    sAppFeaturesNote = "Gelen mesajın tonu, çeviri motorlarını karşılaştırma ve canlı istatistikler InimWhisper programında. Oradan açıp kapatılır: Ayarlar > Özellikler.",
    pinMsg = "Mesajı sabitle", unpinMsg = "Sabitlemeyi kaldır", msgPinned = "Mesaj sabitlendi: Kaydedilenler'de (üstteki raptiye)", msgUnpinned = "Sabitleme kaldırıldı", tagMsg = "Etiketler…",
    engineBtn = "Motor", engineNext = "Programdaki sonraki motor", engineTip = "Masaüstü programının çeviri motoru. Anahtar isteyen motorlar programda kurulur (Ayarlar > Çeviri motorları).",
    saved = "Kaydedilen mesajlar", savedAll = "Tümü", savedPinned = "Sabitli",
    savedEmpty = "Henüz kaydedilen yok. Bir mesaja sağ tıkla, \"Mesajı sabitle\" ya da \"Etiketler…\" seç. Kaydedilenler, konuşma silinse de kalır.",
    removeSaved = "Kaydedilenlerden çıkar", openConv = "Konuşmayı aç",
    t_important = "Önemli", t_friend = "Arkadaş", t_guild = "Lonca", t_trade = "Ticaret", t_dungeon = "Zindan",
    t_raid = "Baskın", t_quest = "Görev", t_pvp = "PvP", t_followup = "Takip", t_ignore = "Yoksay",
  },
}

local cdb                       -- per-character saved data
local current                   -- key of the open conversation
local pending                   -- { id, key } of the translation we wait for
local requestSeq = 0
local sendAsTyped = false       -- the box holds a pasted translation for another message
local bnIDs = {}                -- Battle.net name -> account id (this session only)
local probed, answered = {}, {} -- name -> time() of the last hello sent / answered
local roster = {}               -- name -> { zone, level, guild } from the guild and group lists
local typingSent = {}           -- name -> GetTime() of the last "typing" sent
local missed = 0                -- notifications held back while busy
local lastPosition
local frame, ui = nil, {}

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------

local function L(key, ...)
  local db = IW.DB()
  local t = TEXT[db and db.lang or "en"] or TEXT.en
  local s = t[key] or TEXT.en[key] or key
  if IsMacClient and IsMacClient() then s = s:gsub("Ctrl%+", "Cmd+") end   -- a Mac copies and pastes with Cmd
  if select("#", ...) > 0 then return s:format(...) end
  return s
end

local function LangName(code)
  local l = LANGS[LANG_INDEX[code] or 0]
  if not l then return code end
  local db = IW.DB()
  return (db and db.lang == "tr") and l[2] or l[3]
end

local function LangLabel(code)
  if code == "zh-TW" then return "TW" end
  return (code:gsub("%-.*$", "")):upper()
end

local function N(v) return tonumber(v) or 0 end

local function Trim(s)
  return (s or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function ClassColor(cls)
  local colors = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
  local c = colors and cls and colors[cls]
  if c and c.r then
    return string.format("%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
  end
  return DEFAULT_COLOR
end

-- "Şaman" -> "SHAMAN"
local function ClassToken(name)
  if type(name) ~= "string" or name == "" then return nil end
  if RAID_CLASS_COLORS and RAID_CLASS_COLORS[name] then return name end
  for _, t in ipairs({ LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE }) do
    if type(t) == "table" then
      for token, localized in pairs(t) do
        if localized == name then return token end
      end
    end
  end
  return nil
end

local function NameColor(conv)
  if conv.kind == "g" or conv.kind == "c" then return "e8e2c8" end
  if conv.bnet then return BNET_COLOR end
  return ClassColor(conv.cls)
end

-- Text from chat shown in our own frames: "|" must not start an escape code.
local function Plain(s)
  return (s or ""):gsub("|", "||")
end

-- Text with its item/spell/quest links kept clickable; everything else
-- shown as plain text. nil when there is no link.
function W.Rich(raw)
  if type(raw) ~= "string" or not raw:find("|H", 1, true) then return nil end
  raw = raw:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", ""):gsub("[\t\r\n]", " ")
  local links = {}
  local function keep(l)
    links[#links + 1] = l
    return "\001" .. #links .. "\002"
  end
  raw = raw:gsub("|c[^|]*|H[^|]*|h[^|]*|h|r", keep)
  raw = raw:gsub("|H[^|]*|h[^|]*|h", keep)
  if #links == 0 then return nil end
  raw = raw:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
  raw = Plain(raw)
  return (raw:gsub("\001(%d+)\002", function(i) return links[tonumber(i)] end))
end

local handOverUntil = 0   -- my own "/w Name text" hand-over must stay in the game's box
local MARKET = "c:*market"
W.MARKET = MARKET

local function IsBlocked(name)
  local F = InimWhisperFilter
  return F and F.IsBlocked and name and F.IsBlocked(name) or false
end


local function AccentHex()
  return string.format("%02x%02x%02x", ACCENT[1] * 255, ACCENT[2] * 255, ACCENT[3] * 255)
end

-- WTS / WTB lines in my channels over the last hour, by item.
local SELL = { " wts ", " wts:", " selling ", " sell ", " vendo ", " verkaufe ", " vends " }
local BUY = { " wtb ", " wtb:", " buying ", " buy ", " compro ", " kaufe ", " achete " }
local STOP = { pst = true, pm = true, msg = true, whisper = true, ["for"] = true, ["and"] = true,
  w = true, me = true, cheap = true, each = true, ea = true, all = true }

local function Side(lower)
  for _, w in ipairs(SELL) do if lower:find(w, 1, true) then return "s", w end end
  for _, w in ipairs(BUY) do if lower:find(w, 1, true) then return "b", w end end
  return nil
end

local function Title(s)
  return (s:gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end))
end

-- What is sold or wanted: the [links] in the line, or the words after WTS.
local function MarketItems(text, lower, word)
  local items = {}
  for name in (text or ""):gmatch("%[([^%]]+)%]") do items[#items + 1] = name end
  if #items > 0 then return items end
  local s, e = lower:find(word, 1, true)
  local rest = lower:sub(e + 1):gsub("^[%s:%-]+", "")
  local out = {}
  for w in (rest:match("^([%a' ]+)") or ""):gmatch("%S+") do
    if STOP[w] or #out >= 3 then break end
    out[#out + 1] = w
  end
  if #out > 0 then items[1] = Title(table.concat(out, " ")) end
  return items
end

function W.MarketLines(now)
  now = now or time()
  local groups, list = {}, {}
  for key, conv in pairs(cdb.convs) do
    if conv.kind == "c" and key ~= MARKET then
      for i = #conv.msgs, 1, -1 do
        local m = conv.msgs[i]
        if now - (m.t or 0) > 3600 then break end
        if not m.o and m.s then
          local lower = " " .. (m.x or ""):lower():gsub("[%c]", " ") .. " "
          local side, word = Side(lower)
          if side then
            for _, item in ipairs(MarketItems(m.x, lower, word)) do
              local id = side .. item:lower()
              local g = groups[id]
              if not g then
                g = { side = side, item = item, people = {}, seen = {}, t = m.t }
                groups[id] = g
                list[#list + 1] = g
              end
              if not g.link and m.l then
                g.link = m.l:match("(|c[^|]*|H[^|]*|h%[" .. item:gsub("%p", "%%%0") .. "%]|h|r)")
              end
              if (m.t or 0) > g.t then g.t = m.t end
              if not g.seen[m.s] then
                g.seen[m.s] = true
                g.people[#g.people + 1] = { name = m.s, full = m.f or m.s, cls = m.c }
              end
            end
          end
        end
      end
    end
  end
  table.sort(list, function(a, b) return a.t < b.t end)
  while #list > 40 do table.remove(list, 1) end
  local msgs = {}
  for _, g in ipairs(list) do
    local names = {}
    for k, p in ipairs(g.people) do
      if k > 6 then names[#names + 1] = "+" .. (#g.people - 6); break end
      names[#names + 1] = p.name
    end
    local who = table.concat(names, ", ")
    local x = "[" .. g.item .. "]   " .. who
    msgs[#msgs + 1] = { t = g.t, x = x, s = L(g.side == "s" and "marketSell" or "marketBuy") .. " · "
      .. #g.people, l = g.link and (g.link .. "   " .. Plain(who)) or nil, people = g.people,
      c = g.side == "s" and "HUNTER" or "ROGUE" }
  end
  return msgs
end

function W.MarketConv()
  if not cdb.recordChannels then return nil end
  local c = cdb.convs[MARKET] or W.Conversation(L("market"), false, nil, "c", MARKET)
  c.name, c.pin, c.unread = L("market"), true, 0
  c.msgs = W.MarketLines()
  c.last = c.msgs[#c.msgs] and c.msgs[#c.msgs].t or 0
  return c
end

-- Links I put in the reply box, by their [Name], to put back after translating.
local myLinks = {}
function W.RememberLinks(text)
  for link, name in (text or ""):gmatch("(|c[^|]*|H[^|]*|h(%[[^|]*%])|h|r)") do myLinks[name] = link end
  for link, name in (text or ""):gmatch("(|H[^|]*|h(%[[^|]*%])|h)") do
    if not myLinks[name] then myLinks[name] = link end
  end
end

function W.Relink(text)
  if type(text) ~= "string" or text:find("|H", 1, true) then return text end
  return (text:gsub("%[[^%[%]|]+%]", function(name) return myLinks[name] end))
end

local function Clock(t)
  if not t then return "" end
  if date("%Y%m%d", t) == date("%Y%m%d") then return date("%H:%M", t) end
  return date("%d.%m", t)
end

local function Status(text, kind)
  W.status = { text = text, kind = kind }
  if ui.status then
    local colors = { ok = { 0.45, 0.85, 0.55 }, wait = { 1, 0.82, 0.35 }, warn = { 1, 0.45, 0.4 } }
    local c = colors[kind] or { 0.6, 0.64, 0.7 }
    ui.status:SetTextColor(c[1], c[2], c[3])
    ui.status:SetText(text or "")
  end
end

------------------------------------------------------------------------
-- Conversations
------------------------------------------------------------------------

local function Keep(conv)
  if conv.kind == "g" or conv.kind == "c" then return MAX_GROUP_MESSAGES end
  return cdb.keep or 150
end

-- A whisper conversation ("w:Name"), or with kind "g"/"c" a group chat or a
-- channel. Keys match the desktop app's conversation ids.
function W.Conversation(name, bnet, target, kind, key)
  key = key or ("w:" .. name)
  local conv = cdb.convs[key]
  if not conv then
    conv = { key = key, name = name, bnet = bnet or nil, msgs = {}, unread = 0, last = 0,
      kind = kind }
    cdb.convs[key] = conv
    -- forget the quietest conversation when there are too many
    local count, oldest = 0, nil
    for k, c in pairs(cdb.convs) do
      count = count + 1
      if k ~= key and not c.pin and (not oldest or (c.order or 0) < (oldest.order or 0)) then oldest = c end
    end
    if count > MAX_CONVERSATIONS and oldest then cdb.convs[oldest.key] = nil end
  end
  if target then conv.target = target end
  return conv
end

function W.Current()
  return current and cdb and cdb.convs[current] or nil
end

-- Conversations newest first, pinned ones on top; filter: part of a name.
function W.Sorted(filter, kind)
  local list = {}
  filter = filter and filter ~= "" and filter:lower() or nil
  kind = kind or "w"
  for _, conv in pairs(cdb.convs) do
    conv.hit = nil
    if (conv.kind or "w") == kind then
      if not filter or conv.name:lower():find(filter, 1, true) then
        list[#list + 1] = conv
      elseif #filter >= 3 then
        -- the newest message that has the words
        for i = #conv.msgs, 1, -1 do
          local m = conv.msgs[i]
          if (m.x or ""):lower():find(filter, 1, true) then
            conv.hit = m
            list[#list + 1] = conv
            break
          end
        end
      end
    end
  end
  table.sort(list, function(a, b)
    if (a.pin and 1 or 0) ~= (b.pin and 1 or 0) then return a.pin and true or false end
    return (a.order or 0) > (b.order or 0)
  end)
  return list
end

-- Online state and character details: "online", "away", "busy", "offline"
-- or nil (unknown: not a friend), and a details table.
function W.Presence(conv)
  local d = {}
  if conv.bnet then
    local id = bnIDs[conv.name] or W.FindBNetID(conv.name)
    if not (id and C_BattleNet and C_BattleNet.GetAccountInfoByID) then return nil, d end
    local ok, info = pcall(C_BattleNet.GetAccountInfoByID, id)
    if not ok or type(info) ~= "table" then return nil, d end
    local g = type(info.gameAccountInfo) == "table" and info.gameAccountInfo or {}
    if g.characterName and g.clientProgram == (BNET_CLIENT_WOW or "WoW") then
      d.level, d.race, d.class, d.area = g.characterLevel, g.raceName, g.className, g.areaName
      d.char, d.token = g.characterName, ClassToken(g.className)
      d.realm, d.project, d.gameID, d.guid = g.realmName, g.wowProjectID, g.gameAccountID, g.playerGuid
    end
    if not g.isOnline then return "offline", d end
    return (info.isDND and "busy") or (info.isAFK and "away") or "online", d
  end
  if conv.kind then return nil, d end
  d.race, d.class, d.level, d.token = conv.race, conv.className, conv.level, conv.cls
  local r = roster[conv.name]
  if r then d.area, d.level = r.zone, r.level or d.level end
  if not d.area and conv.zone and conv.zoneAt and time() - conv.zoneAt < 3600 then d.area = conv.zone end
  if UnitExists and UnitLevel then   -- in my group: the game knows the level
    local ok, exists = pcall(UnitExists, conv.name)
    if ok and exists then
      local okLevel, level = pcall(UnitLevel, conv.name)
      if okLevel and type(level) == "number" and level > 0 then d.level = level end
    end
  end
  if not (C_FriendList and C_FriendList.GetFriendInfo) then return nil, d end
  local ok, info = pcall(C_FriendList.GetFriendInfo, conv.name)
  if not ok or type(info) ~= "table" then
    if r and r.online ~= nil then return r.online and "online" or "offline", d end
    return nil, d
  end
  if not info.connected then return "offline", d end
  d.level, d.area = info.level or d.level, info.area or d.area
  d.class = d.class or info.className
  return (info.dnd and "busy") or (info.afk and "away") or "online", d
end

-- Zones from the guild list and my group (the game gives them to add-ons).
function W.UpdateRoster()
  local fresh = {}
  local function put(full, level, zone, online, guild)
    if type(full) ~= "string" or full == "" or IW.IsSecret(full) then return end
    local name = IW.ShortName(full)
    local r = fresh[name] or {}
    if type(zone) == "string" and zone ~= "" and not IW.IsSecret(zone) then r.zone = zone end
    if type(level) == "number" and level > 0 then r.level = level end
    if online ~= nil then r.online = online and true or false end
    r.guild = r.guild or guild
    fresh[name] = r
  end
  if IsInGuild and GetNumGuildMembers and GetGuildRosterInfo then
    local okIn, inGuild = pcall(IsInGuild)
    local okN, count = pcall(GetNumGuildMembers)
    if okIn and inGuild and okN and type(count) == "number" then
      for i = 1, math.min(count, 1000) do
        local ok, name, _, _, level, _, zone, _, _, online = pcall(GetGuildRosterInfo, i)
        if ok then put(name, level, zone, online, true) end
      end
    end
  end
  if GetNumGroupMembers and GetRaidRosterInfo then
    local okN, count = pcall(GetNumGroupMembers)
    if okN and type(count) == "number" then
      for i = 1, math.min(count, 40) do
        local ok, name, _, _, level, _, _, zone, online = pcall(GetRaidRosterInfo, i)
        if ok then put(name, level, zone, online) end
      end
    end
  end
  roster = fresh
end

-- Friends, Battle.net friends and guild members count as "known".
function W.Known(conv)
  if conv.bnet then return true end
  if roster[conv.name] and roster[conv.name].guild then return true end
  if C_FriendList and C_FriendList.GetFriendInfo then
    local ok, info = pcall(C_FriendList.GetFriendInfo, conv.name)
    if ok and type(info) == "table" then return true end
  end
  return false
end

function W.Busy()
  if cdb.quietCombat then
    local ok, on = pcall(InCombatLockdown or function() return false end)
    if ok and on then return true end
    if UnitAffectingCombat then
      local okC, c = pcall(UnitAffectingCombat, "player")
      if okC and c then return true end
    end
  end
  if cdb.quietInstance and IsInInstance then
    local ok, inside, kind = pcall(IsInInstance)
    if ok and inside and (kind == "party" or kind == "raid") then return true end
  end
  return false
end

-- A channel line with one of my words in it?
function W.KeywordHit(text)
  local words = cdb.keywords
  if type(words) ~= "string" or words == "" or type(text) ~= "string" then return false end
  local lower = text:lower()
  for word in words:gmatch("[^,]+") do
    word = Trim(word):lower()
    if #word >= 2 and lower:find(word, 1, true) then return true end
  end
  return false
end

function W.AddMessage(conv, text, outgoing, sender, cls, full, hit, rich)
  conv.msgs[#conv.msgs + 1] = { t = time(), o = outgoing or nil, x = text,
    s = sender, c = cls ~= "" and cls or nil, f = (full ~= sender) and full or nil, h = hit or nil,
    l = rich or nil }
  while #conv.msgs > Keep(conv) do table.remove(conv.msgs, 1) end
  conv.last = time()
  cdb.counter = (cdb.counter or 0) + 1
  conv.order = cdb.counter
  local visible = frame and frame:IsShown() and current == conv.key
  if not outgoing and not visible then conv.unread = (conv.unread or 0) + 1 end
  if outgoing and pending and pending.key == conv.key then pending = nil end
  W.Refresh(conv.key)
  if not outgoing then conv.typingUntil = nil end
  if not outgoing and not visible and (not conv.kind or hit) and W.Notify then W.Notify(conv, text, hit) end
end

function W.FindBNetID(name)
  if not (BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo) then return nil end
  local ok, count = pcall(BNGetNumFriends)
  if not ok or type(count) ~= "number" then return nil end
  for i = 1, count do
    local okInfo, info = pcall(C_BattleNet.GetFriendAccountInfo, i)
    if okInfo and info and type(info.battleTag) == "string"
        and info.battleTag:gsub("#.*$", "") == name then
      return info.bnetAccountID
    end
  end
  return nil
end

-- The Battle.net friend who plays this character right now, if any.
function W.BNetFriendPlaying(guid, name)
  if not (cdb and cdb.mergeBNet ~= false) then return nil end
  if not (BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo) then return nil end
  if IW.IsSecret(guid) or IW.IsSecret(name) then return nil end
  local short = type(name) == "string" and IW.ShortName(name) or nil
  local ok, count = pcall(BNGetNumFriends)
  for i = 1, (ok and type(count) == "number") and count or 0 do
    local okInfo, info = pcall(C_BattleNet.GetFriendAccountInfo, i)
    local g = okInfo and type(info) == "table" and type(info.gameAccountInfo) == "table" and info.gameAccountInfo
    if g and g.isOnline ~= false and g.clientProgram == (BNET_CLIENT_WOW or "WoW") then
      if (type(guid) == "string" and guid ~= "" and g.playerGuid == guid)
          or (short and g.characterName == short and (not guid or guid == "" or not g.playerGuid)) then
        return info.bnetAccountID
      end
    end
  end
  return nil
end

-- One conversation per person: what I wrote with their character goes into
-- their Battle.net conversation.
local function MergeInto(conv, oldKey)
  local old = cdb.convs[oldKey]
  if not old or old == conv or old.bnet or old.kind then return end
  for _, m in ipairs(old.msgs or {}) do conv.msgs[#conv.msgs + 1] = m end
  table.sort(conv.msgs, function(a, b) return (a.t or 0) < (b.t or 0) end)
  conv.unread = (conv.unread or 0) + (old.unread or 0)
  conv.last = math.max(conv.last or 0, old.last or 0)
  conv.order = math.max(conv.order or 0, old.order or 0)
  if old.pin then conv.pin = true end
  if old.note and not conv.note then conv.note = old.note end
  cdb.convs[oldKey] = nil
  if current == oldKey then current = conv.key end
end

local function FriendConversation(id, charName)
  local name = IW.BattleNetName(id)
  bnIDs[name] = id
  local conv = W.Conversation(name, true)
  if charName then MergeInto(conv, "w:" .. IW.ShortName(charName)) end
  return conv
end
W.FriendConversation = FriendConversation

-- CHAT_MSG_(BN_)WHISPER(_INFORM)
function W.OnWhisper(event, text, sender, _, _, _, _, _, _, _, _, _, guid, presenceID)
  if not cdb or type(text) ~= "string" or IW.IsSecret(text) or IW.IsSecret(sender) then return end
  local bnet = event:find("BN_", 1, true) ~= nil
  local outgoing = event:find("INFORM", 1, true) ~= nil
  local conv
  if bnet then
    if not presenceID or IW.IsSecret(presenceID) then return end
    local name = IW.BattleNetName(presenceID)
    bnIDs[name] = presenceID
    conv = W.Conversation(name, true)
  else
    if type(sender) ~= "string" or sender == "" then return end
    if not outgoing and IsBlocked(sender) then return end
    local friend = W.BNetFriendPlaying(guid, sender)
    if friend then
      conv = FriendConversation(friend, sender)
      bnet = true
    else
      conv = W.Conversation(IW.ShortName(sender), false, sender)
    end
  end
  if conv.bnet then
    -- nothing more to learn about a Battle.net friend here
  else
    if type(guid) == "string" and guid ~= "" and not IW.IsSecret(guid) then conv.guid = guid end
    local cls = IW.ClassOf(guid)
    if cls ~= "" then conv.cls = cls end
    if GetPlayerInfoByGUID and type(guid) == "string" and guid ~= "" and not IW.IsSecret(guid) then
      local ok, className, _, race = pcall(GetPlayerInfoByGUID, guid)
      if ok and type(className) == "string" and not IW.IsSecret(className) then
        conv.className, conv.race = className, (type(race) == "string" and not IW.IsSecret(race)) and race or nil
      end
    end
  end
  local rich = W.Rich(text)
  text = IW.CleanText(text)
  if text:find("%S") then W.AddMessage(conv, text, outgoing, nil, nil, nil, nil, rich) end
  if not bnet then W.Probe(conv) end
end

-- Group chats and channels: one conversation each.
local GROUP_EVENTS = {
  CHAT_MSG_PARTY = "party", CHAT_MSG_PARTY_LEADER = "party",
  CHAT_MSG_RAID = "raid", CHAT_MSG_RAID_LEADER = "raid", CHAT_MSG_RAID_WARNING = "raid",
  CHAT_MSG_INSTANCE_CHAT = "instance", CHAT_MSG_INSTANCE_CHAT_LEADER = "instance",
  CHAT_MSG_GUILD = "guild", CHAT_MSG_OFFICER = "officer",
  CHAT_MSG_SAY = "nearby", CHAT_MSG_YELL = "nearby", CHAT_MSG_CHANNEL = "channel",
}
W.GROUP_EVENTS = GROUP_EVENTS
local GROUP_TITLES = { party = "gParty", raid = "gRaid", instance = "gInstance", guild = "gGuild",
  officer = "gOfficer", nearby = "cNearby" }

-- Every group I join gets a conversation of its own: party, raid and
-- instance chat go to "Group · 23:24" for the group that formed at 23:24.
local SESSION_CHATS = { party = true, raid = true, instance = true }

local function InGroup()
  if not IsInGroup then return nil end
  local ok, yes = pcall(IsInGroup)
  if not ok then return nil end
  return yes and true or false
end

-- A group conversation whose group is over (I left it, or I'm in another
-- one now): a message to it would go nowhere, or to the wrong people.
function W.GroupOver(conv)
  if not conv or conv.kind ~= "g" or not SESSION_CHATS[conv.chat or ""] then return false end
  if conv.left then return true end
  local stamp = tonumber((conv.key or ""):match("^g:%a+:(%d+)$"))
  if stamp and cdb.groupSession and stamp ~= cdb.groupSession then return true end
  if InGroup() == false then return true end
  return false
end

-- Called on login and whenever the group changes: joining starts a new
-- session, leaving ends it. A /reload inside the same group keeps it.
function W.UpdateGroupSession()
  if not cdb then return end
  local inGroup = InGroup()
  if inGroup == nil then return end
  if inGroup and not cdb.groupSession then
    cdb.groupSession = time()
  elseif not inGroup then
    cdb.groupSession = nil
  end
end

-- The game names each group (partyGUID, given with GROUP_JOINED and
-- GROUP_LEFT): a new name means a new group, so a new conversation. Only my
-- normal group counts here, not the separate instance group.
local HOME_GROUP = 1
function W.OnGroupChange(event, category, partyGUID)
  if not cdb then return end
  category = (type(category) == "number" and not IW.IsSecret(category)) and category
    or (LE_PARTY_CATEGORY_HOME or HOME_GROUP)
  if category ~= (LE_PARTY_CATEGORY_HOME or HOME_GROUP) then return end
  if type(partyGUID) ~= "string" or IW.IsSecret(partyGUID) or partyGUID == "" then partyGUID = nil end
  if event == "GROUP_LEFT" then
    if cdb.groupSession then
      for _, t in ipairs({ "party", "raid" }) do   -- "Left the group, 23:40" in the old one
        local conv = cdb.convs["g:" .. t .. ":" .. cdb.groupSession]
        if conv then conv.left = time() end
      end
    end
    cdb.groupSession, cdb.groupGUID = nil, nil
  elseif partyGUID and partyGUID ~= cdb.groupGUID then
    cdb.groupSession, cdb.groupGUID = time(), partyGUID
  end
  W.UpdateGroupSession()
  if frame and frame:IsShown() then W.Refresh() end
end

local function GroupConversation(t)
  local title = L(GROUP_TITLES[t])
  if not SESSION_CHATS[t] then
    local conv = W.Conversation(title, false, nil, "g", "g:" .. t)
    conv.name = title
    return conv
  end
  cdb.groupSession = cdb.groupSession or time()
  local stamp = cdb.groupSession
  local key = "g:" .. t .. ":" .. stamp
  local fresh = not cdb.convs[key]
  local conv = W.Conversation(title, false, nil, "g", key)
  if fresh or not conv.started then
    conv.started = stamp
    conv.name = title .. " · " .. date("%d.%m %H:%M", stamp)
  end
  return conv
end
W.GroupConversation = GroupConversation

function W.OnGroup(event, text, sender, _, channelString, _, _, _, channelNumber, channelBaseName,
                   _, _, guid)
  local t = GROUP_EVENTS[event]
  if not cdb or not t or type(text) ~= "string" or IW.IsSecret(text) or IW.IsSecret(sender) then return end
  if type(sender) ~= "string" or sender == "" then return end
  local channel = t == "channel" or t == "nearby"
  if channel and not cdb.recordChannels then return end
  if not channel and not cdb.recordGroups then return end
  if t == "channel" and (IW.IsSecret(channelString) or IW.IsSecret(channelBaseName)) then return end
  local F = InimWhisperFilter
  if F and F.ShouldHide and F.ShouldHide(event, text, sender) then return end
  local conv
  if t == "channel" then
    local label = IW.ChannelLabel(channelString, channelBaseName)
    conv = W.Conversation(label, false, nil, "c", "c:" .. label:lower())
    if type(channelNumber) == "number" and not IW.IsSecret(channelNumber) then conv.num = channelNumber end
  else
    if t == "nearby" then
      conv = W.Conversation(L(GROUP_TITLES[t]), false, nil, "c", "c:nearby")
      conv.name = L(GROUP_TITLES[t])
    else
      conv = GroupConversation(t)
    end
    conv.chat = t
  end
  local short = IW.ShortName(sender)
  local me = UnitName and UnitName("player")
  local rich = W.Rich(text)
  text = IW.CleanText(text)
  if text:find("%S") then
    local hit = channel and short ~= me and W.KeywordHit(text) or nil
    W.AddMessage(conv, text, short == me, short, IW.ClassOf(guid), sender, hit, rich)
  end
end

------------------------------------------------------------------------
-- "Do you use InimWhisper too?" One small addon message per person per
-- session, only to people you whisper with; it carries level, class and
-- race so the window can show them.
------------------------------------------------------------------------

local function MyDetails()
  local level = UnitLevel and UnitLevel("player") or 0
  local cls = UnitClass and select(2, UnitClass("player"))
  local race = UnitRace and UnitRace("player")
  local zone = GetRealZoneText and GetRealZoneText() or ""
  if type(zone) ~= "string" then zone = "" end
  return table.concat({ tostring(level or 0), cls or "", IW.Field(race or "", 24),
    IW.Field(zone:gsub("|", ""), 40) }, "\t")
end

local function SendRaw(body, target)
  local send = C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
  if not send or not target then return end
  pcall(send, PREFIX, body, "WHISPER", target)
end

local function SendAddon(kind, target)
  SendRaw(kind .. "\t1\t" .. MyDetails(), target)
end

local HELLO_AGAIN = 300   -- a new hello (with my zone) at most every 5 minutes

function W.Probe(conv)
  if conv.bnet or conv.kind or not conv.target then return end
  if probed[conv.name] and time() - probed[conv.name] < HELLO_AGAIN then return end
  probed[conv.name] = time()
  SendAddon("HI", conv.target)
end

-- "typing…": at most once every 5 seconds, only to InimWhisper users.
function W.SendTyping()
  local conv = W.Current()
  if not conv or conv.kind or conv.bnet or not conv.iw or not cdb.share or not conv.target then return end
  local now = GetTime and GetTime() or 0
  if typingSent[conv.name] and now - typingSent[conv.name] < 5 then return end
  typingSent[conv.name] = now
  SendRaw("TY\t1", conv.target)
end

-- My reaction to a message in a whisper with an InimWhisper user.
function W.React(conv, m, key)
  if not conv or not m or not REACTION_INDEX[key] then return end
  m.mr = (m.mr ~= key) and key or nil
  if conv.iw and cdb.share and conv.target and not conv.bnet then
    SendRaw("RE\t1\t" .. Hash(m.x) .. "\t" .. (m.mr or "-"), conv.target)
  end
  W.RefreshLog()
end

function W.OnAddonMessage(prefix, msg, channel, sender)
  if IW.IsSecret(prefix) or IW.IsSecret(channel) or IW.IsSecret(msg) or IW.IsSecret(sender) then return end
  if prefix ~= PREFIX or channel ~= "WHISPER" or type(msg) ~= "string" or type(sender) ~= "string" then return end
  local kind, _, level, cls, race, zone = strsplit("\t", msg)
  local name = IW.ShortName(sender)
  local conv = cdb and cdb.convs["w:" .. name]
  if kind == "TY" then
    if conv then
      conv.iw = true
      conv.typingUntil = (GetTime and GetTime() or 0) + 6
      if conv.key == current then W.RefreshLog() end
    end
    return
  end
  if kind == "RE" then
    -- here the fields are: hash, reaction
    local hash, key = level, cls
    if conv and type(hash) == "string" and #hash == 6 then
      for i = #conv.msgs, math.max(1, #conv.msgs - 60), -1 do
        local m = conv.msgs[i]
        if m.o and Hash(m.x) == hash then
          m.r = REACTION_INDEX[key or ""] and key or nil
          break
        end
      end
      if conv.key == current then W.RefreshLog() end
    end
    return
  end
  if kind ~= "HI" and kind ~= "HO" then return end
  if conv then
    conv.iw = true
    level = tonumber(level)
    if level and level >= 1 and level <= 100 then conv.level = math.floor(level) end
    if cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls] then conv.cls = cls end
    if race and race ~= "" and #race <= 24 and not race:find("|", 1, true) then conv.race = race end
    if zone and zone ~= "" and #zone <= 40 and not zone:find("|", 1, true) then
      conv.zone, conv.zoneAt = zone, time()
    end
    W.Refresh(conv.key)
  end
  if kind == "HI" and not (answered[name] and time() - answered[name] < HELLO_AGAIN) then
    answered[name] = time()
    probed[name] = time()
    SendAddon("HO", sender)
  end
end

------------------------------------------------------------------------
-- Translate, paste, send
------------------------------------------------------------------------

-- Ask the app to translate what I typed. Returns the request id.
function W.Request(text)
  local conv = W.Current()
  text = Trim(text)
  if not conv or text == "" then return nil end
  if W.GroupOver(conv) then Status(L("groupOver"), "warn"); return nil end
  W.RememberLinks(text)
  text = IW.CleanText(text)
  requestSeq = requestSeq % 999 + 1
  pending = { id = requestSeq, key = conv.key }
  IW.Enqueue(table.concat({ "T", tostring(requestSeq), IW.Field(conv.key, 60),
    conv.lang or "auto", IW.Field(text, 255) }, "\t"), true)
  Status(L("waiting"), "wait")
  -- The addon can't see the app: only what I paste comes back. If nothing
  -- has come back for a while, the app may not be running.
  local id = requestSeq
  if C_Timer and C_Timer.After then
    C_Timer.After(20, function()
      if pending and pending.id == id and W.status and W.status.kind == "wait" then
        Status(L("waitingLong"), "warn")
      end
    end)
  end
  return requestSeq
end

local GROUP_CHAT = { party = "PARTY", raid = "RAID", instance = "INSTANCE_CHAT", guild = "GUILD",
  officer = "OFFICER", nearby = "SAY" }
local GROUP_SLASH = { party = "/p", raid = "/ra", instance = "/i", guild = "/g", officer = "/o", nearby = "/s" }

local function Lockdown()
  if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
    local ok, on = pcall(C_ChatInfo.InChatMessagingLockdown)
    return ok and on == true
  end
  return false
end

-- When the game won't let add-ons send: put "/w Name text" into the game's
-- own chat box; you press Enter.
local function HandOver(conv, text)
  local slash
  if conv.kind == "c" and conv.num then slash = "/" .. conv.num
  elseif conv.chat then slash = GROUP_SLASH[conv.chat]
  elseif not conv.bnet then slash = "/w " .. (conv.target or conv.name) end
  local open = ChatFrame_OpenChat or (ChatFrameUtil and ChatFrameUtil.OpenChat)
  if not slash or not open then return false end
  handOverUntil = (GetTime and GetTime() or 0) + 3   -- don't pull this one back into the window
  pcall(open, slash .. " " .. text)
  Status(L("lockdown"), "warn")
  return true
end

local function ChannelIndex(conv)
  if not GetChannelName then return nil end
  for _, which in ipairs({ conv.num, conv.name }) do
    if which then
      local ok, id = pcall(GetChannelName, which)
      if ok and type(id) == "number" and id > 0 then return id end
    end
  end
  return nil
end

local lastSent   -- { key, text, at }: to give a failed whisper back

-- Pieces of at most 255 bytes, cut between words where it can be.
function W.Split(text, limit)
  limit = limit or 255
  local out = {}
  text = Trim(text)
  while #text > limit do
    local piece = E.TruncateUTF8(text, limit)
    local cut = piece:match("^.*()%s")
    if cut and cut > limit / 2 then piece = piece:sub(1, cut - 1) end
    out[#out + 1] = Trim(piece)
    text = Trim(text:sub(#piece + 1))
  end
  if text ~= "" then out[#out + 1] = text end
  return out
end

function W.SendText(text)
  local conv = W.Current()
  text = Trim(W.Relink(text))
  if not conv or text == "" then return false end
  if W.GroupOver(conv) then Status(L("groupOver"), "warn"); return false end
  local pieces = W.Split(text, 255)
  local ok, err
  if Lockdown() then
    if HandOver(conv, pieces[1]) then
      pending, sendAsTyped = nil, false
      if ui.box then ui.box:SetText("") end
      return true
    end
    Status(L("failed", "lockdown"), "warn")
    return false
  end
  local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
  local deliver
  if conv.kind == "c" and not conv.chat then
    local id = ChannelIndex(conv)
    if not id then
      Status(L("noChannel"), "warn")
      return false
    end
    deliver = function(piece) return pcall(send, piece, "CHANNEL", nil, id) end
  elseif conv.chat then
    deliver = function(piece) return pcall(send, piece, GROUP_CHAT[conv.chat] or "SAY") end
  elseif conv.bnet then
    local id = bnIDs[conv.name] or W.FindBNetID(conv.name)
    if not id or not BNSendWhisper then
      Status(L("bnetOffline", conv.name), "warn")
      return false
    end
    deliver = function(piece) return pcall(BNSendWhisper, id, piece) end
  else
    deliver = function(piece) return pcall(send, piece, "WHISPER", nil, conv.target or conv.name) end
  end
  local sentCount = 0
  for _, piece in ipairs(pieces) do
    ok, err = deliver(piece)
    if not ok then break end
    sentCount = sentCount + 1
  end
  if ok then lastSent = { key = conv.key, text = text, at = GetTime and GetTime() or 0 } end
  if not ok and sentCount == 0 then
    if HandOver(conv, pieces[1]) then
      pending, sendAsTyped = nil, false
      if ui.box then ui.box:SetText("") end
      return true
    end
    Status(L("failed", tostring(err)), "warn")
    return false
  end
  pending, sendAsTyped = nil, false
  if ui.box then ui.box:SetText("") end
  Status(L("sent"), "ok")
  return true
end

-- The reply box changed because I typed or pasted. A pasted translation
-- starts with the app's marker "[iw:<id>]": if it is the one we asked for in
-- this conversation, send it; otherwise keep it in the box to check first.
-- Returns "sent", "kept" or nil (nothing pasted).
function W.HandlePaste(text)
  local s, e, id = (text or ""):find(MARKER)
  if not s then return nil end
  local translation = Trim(text:sub(e + 1))
  local conv = W.Current()
  if pending and conv and pending.key == conv.key and tonumber(id) == pending.id
      and translation ~= "" then
    if W.SendText(translation) then return "sent" end
  end
  sendAsTyped = true
  if ui.box then ui.box:SetText(translation) end
  if s and not (pending and tonumber(id) == pending.id) then Status(L("stale"), "warn") end
  return "kept"
end

-- Enter in the reply box.
function W.Submit(text)
  local conv = W.Current()
  if not conv then return end
  text = Trim(text)
  if text == "" then
    if ui.box then ui.box:ClearFocus() end
    return
  end
  local hist = cdb.sentHistory
  if hist and hist[#hist] ~= text then
    hist[#hist + 1] = text
    while #hist > 30 do table.remove(hist, 1) end
  end
  ui.histPos = nil
  if sendAsTyped or conv.lang == "raw" then
    W.SendText(text)
  elseif W.Request(text) and ui.box then
    ui.box:HighlightText()   -- so Ctrl+V replaces it
  end
end

-- The server said the whisper did not reach anyone.
function W.OnSystem(msg)
  if not lastSent or type(msg) ~= "string" or IW.IsSecret(msg) then return end   -- in combat the game hides system lines
  local fmt = ERR_CHAT_PLAYER_NOT_FOUND_S or "No player named '%s' is currently playing."
  local pattern = "^" .. fmt:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%s", "(.+)") .. "$"
  local who = msg:match(pattern)
  if not who then return end
  local conv = cdb.convs[lastSent.key]
  if not conv or conv.kind or conv.bnet then return end
  if IW.ShortName(who):lower() ~= IW.ShortName(conv.target or conv.name):lower() then return end
  if GetTime and GetTime() - (lastSent.at or 0) > 10 then return end
  conv.offlineAt = time()
  if lastSent.key == current and ui.box and Trim(ui.box:GetText()) == "" then
    ui.box:SetText(lastSent.text)
  end
  Status(L("notOnline", Plain(conv.name)), "warn")
  lastSent = nil
end

function W.Delete(key)
  if not cdb.convs[key] then return end
  cdb.convs[key] = nil
  IW.Enqueue("D\t" .. IW.Field(key, 60), true)
  if current == key then
    current = nil
    local first = W.Sorted(nil, ui.tab)[1]
    current = first and first.key
  end
  W.Refresh()
end

------------------------------------------------------------------------
-- Telling the app where the window is
------------------------------------------------------------------------

-- Position as parts of the screen (0..1 from the top-left), so the app can
-- put its "translation ready" box right next to the window.
function W.ReportPosition(force)
  local payload = "P\t0\t0\t0\t0\t0\t"
  if frame and frame:IsShown() then
    local ok, l, t, w, h, es, sw, sh = pcall(function()
      local ues = UIParent:GetEffectiveScale()
      return frame:GetLeft(), frame:GetTop(), frame:GetWidth(), frame:GetHeight(),
        frame:GetEffectiveScale(), UIParent:GetWidth() * ues, UIParent:GetHeight() * ues
    end)
    if not ok or not (l and t and w and h and es and sw and sh) or sw <= 0 or sh <= 0 then return end
    payload = string.format("P\t1\t%.4f\t%.4f\t%.4f\t%.4f\t%s\t%.4f\t%d", l * es / sw, 1 - t * es / sh,
      w * es / sw, h * es / sh, IW.Field(current or "", 60),
      (cdb.boxWidth or 300) * es / sw, cdb.boxText or 100)
  end
  if force or payload ~= lastPosition then
    lastPosition = payload
    IW.Enqueue(payload, true)
  end
end

------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------

local FONTS = {   -- name, size relative to the text size
  { "InimWhisperFontText", 0 }, { "InimWhisperFontSmall", -2 }, { "InimWhisperFontTiny", -3 },
  { "InimWhisperFontName", 1 }, { "InimWhisperFontHeader", 4 },
}

local function Face()
  local locale = GetLocale and GetLocale() or "enUS"
  if locale == "koKR" or locale == "zhCN" or locale == "zhTW" or locale == "ruRU" then
    local face = ChatFontNormal and ChatFontNormal.GetFont and ChatFontNormal:GetFont()
    if type(face) == "string" and face ~= "" then return face end
  end
  return WESTERN_FACE
end

function W.ApplyFonts()
  if not CreateFont then return end
  local face, size = Face(), cdb and cdb.fontSize or 14
  for _, f in ipairs(FONTS) do
    local font = _G[f[1]] or CreateFont(f[1])
    font:SetFont(face, size + f[2], "")
    font:SetShadowColor(0, 0, 0, 0.75)
    font:SetShadowOffset(1, -1)
  end
  -- the text of messages has a size of its own
  local chat = _G.InimWhisperFontChat or CreateFont("InimWhisperFontChat")
  chat:SetFont(face, cdb and cdb.chatSize or size, "")
  chat:SetShadowColor(0, 0, 0, 0.75)
  chat:SetShadowOffset(1, -1)
  local tab = _G.InimWhisperFontTab or CreateFont("InimWhisperFontTab")
  tab:SetFont(face, size - 1, "")
  tab:SetShadowColor(0, 0, 0, 1)
  tab:SetShadowOffset(1, -1)
end

local function Tex(parent, layer, r, g, b, a)
  local t = parent:CreateTexture(nil, layer or "BACKGROUND")
  t:SetColorTexture(r, g, b, a or 1)
  return t
end

local function Label(parent, font, r, g, b)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  fs:SetFontObject(_G[font or "InimWhisperFontText"] or GameFontHighlight)
  fs:SetTextColor(r or 0.88, g or 0.9, b or 0.94)
  fs:SetJustifyH("LEFT")
  return fs
end

local function Border(f, r, g, b, a)
  local edges = {
    { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
    { "TOPLEFT", "BOTTOMLEFT", 1, nil }, { "TOPRIGHT", "BOTTOMRIGHT", 1, nil },
  }
  for _, e in ipairs(edges) do
    local t = Tex(f, "BORDER", r or 0.2, g or 0.24, b or 0.32, a or 1)
    t:SetPoint(e[1]); t:SetPoint(e[2])
    if e[3] then t:SetWidth(e[3]) else t:SetHeight(e[4]) end
  end
end


-- Colour themes; the WoW, ElvUI, Jade and Warm palettes follow
-- WhisperMessenger's presets (MIT).
local THEMES = {
  { key = "inim", name = "InimWhisper", bg = { 0.055, 0.063, 0.086 }, panel = { 0, 0, 0, 0.22 },
    chrome = { 1, 1, 1, 0.035 }, bin = { 0.16, 0.18, 0.23, 0.96 }, bout = { 0.15, 0.32, 0.45, 0.96 },
    input = { 1, 1, 1, 0.06 }, accent = { 0.56, 0.83, 1 }, text = { 0.9, 0.92, 0.95 } },
  { key = "wow", name = "WoW", bg = { 0.07, 0.07, 0.10 }, panel = { 0.10, 0.10, 0.14, 0.60 },
    chrome = { 0.09, 0.09, 0.13, 0.60 }, bin = { 0.20, 0.24, 0.34, 0.95 }, bout = { 0.05, 0.30, 0.40, 0.90 },
    input = { 0.17, 0.19, 0.26, 1 }, accent = { 0.12, 0.72, 0.96 }, text = { 0.92, 0.92, 0.95 } },
  { key = "gold", name = "WoW Gold", bg = { 0.06, 0.06, 0.07 }, panel = { 0.10, 0.09, 0.08, 0.60 },
    chrome = { 0.10, 0.09, 0.08, 0.60 }, bin = { 0.18, 0.20, 0.26, 0.95 }, bout = { 0.24, 0.19, 0.09, 0.92 },
    input = { 0.16, 0.14, 0.10, 1 }, accent = { 1, 0.82, 0 }, text = { 1, 1, 1 } },
  { key = "elvui", name = "ElvUI", bg = { 0.03, 0.03, 0.03 }, panel = { 0.06, 0.06, 0.07, 0.80 },
    chrome = { 0.06, 0.06, 0.07, 0.80 }, bin = { 0.16, 0.17, 0.20, 0.95 }, bout = { 0.13, 0.16, 0.20, 0.88 },
    input = { 0.09, 0.10, 0.12, 1 }, accent = { 0.34, 0.51, 0.90 }, text = { 0.96, 0.96, 0.96 } },
  { key = "jade", name = "Jade", bg = { 0.067, 0.067, 0.067 }, panel = { 0.09, 0.09, 0.09, 0.82 },
    chrome = { 0.09, 0.09, 0.09, 0.82 }, bin = { 0.14, 0.14, 0.14, 0.95 }, bout = { 0.09, 0.22, 0.19, 0.90 },
    input = { 0.10, 0.10, 0.10, 1 }, accent = { 0.047, 0.824, 0.616 }, text = { 0.96, 0.96, 0.96 } },
  { key = "warm", name = "Warm", bg = { 0.12, 0.10, 0.08 }, panel = { 0.18, 0.14, 0.10, 0.72 },
    chrome = { 0.18, 0.14, 0.10, 0.72 }, bin = { 0.24, 0.18, 0.14, 0.90 }, bout = { 0.55, 0.30, 0.18, 0.84 },
    input = { 0.31, 0.22, 0.16, 0.98 }, accent = { 0.88, 0.56, 0.22 }, text = { 0.95, 0.90, 0.84 } },
}
local TH = THEMES[1]

function W.ApplyTheme()
  TH = THEMES[1]
  for _, t in ipairs(THEMES) do if t.key == (cdb and cdb.theme) then TH = t end end
  ACCENT[1], ACCENT[2], ACCENT[3] = TH.accent[1], TH.accent[2], TH.accent[3]
end

local function C(t, a) return t[1], t[2], t[3], a or t[4] or 1 end

local function Hex(hex, a)
  return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255,
    tonumber(hex:sub(5, 6), 16) / 255, a or 1
end

-- A rectangle with rounded corners, coloured like a texture:
-- obj:SetColorTexture(r, g, b, a), obj:SetShown(on).
local function Round(parent, layer, radius, sub)
  radius = radius or 6
  local o, parts, flat = {}, {}, {}
  local function piece(isFlat)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
    parts[#parts + 1] = t
    if isFlat then flat[t] = true end
    return t
  end
  local corners = { { "TOPLEFT", 0, 0.5, 0, 0.5 }, { "TOPRIGHT", 0.5, 1, 0, 0.5 },
    { "BOTTOMLEFT", 0, 0.5, 0.5, 1 }, { "BOTTOMRIGHT", 0.5, 1, 0.5, 1 } }
  for _, c in ipairs(corners) do
    local t = piece()
    t:SetTexture(MEDIA .. "circle")
    t:SetTexCoord(c[2], c[3], c[4], c[5])
    t:SetSize(radius, radius)
    t:SetPoint(c[1])
  end
  local mid = piece(true)
  mid:SetPoint("TOPLEFT", radius, 0)
  mid:SetPoint("BOTTOMRIGHT", -radius, 0)
  local l = piece(true)
  l:SetPoint("TOPLEFT", 0, -radius)
  l:SetPoint("BOTTOMRIGHT", parent, "BOTTOMLEFT", radius, radius)
  local r = piece(true)
  r:SetPoint("TOPRIGHT", 0, -radius)
  r:SetPoint("BOTTOMLEFT", parent, "BOTTOMRIGHT", -radius, radius)
  function o:SetColorTexture(cr, cg, cb, ca)
    for _, t in ipairs(parts) do
      if flat[t] then t:SetColorTexture(cr, cg, cb, ca or 1) else t:SetVertexColor(cr, cg, cb, ca or 1) end
    end
  end
  function o:SetShown(on) for _, t in ipairs(parts) do t:SetShown(on) end end
  function o:Show() self:SetShown(true) end
  function o:Hide() self:SetShown(false) end
  function o:SetAlpha(a) for _, t in ipairs(parts) do t:SetAlpha(a) end end
  return o
end

-- The launcher's look. "bubble" follows WhisperMessenger's chat icon (MIT).
local LAUNCHER_ICONS = {
  { "logo", "iconLogo", "Interface\\AddOns\\InimWhisper\\logo" },
  { "bubble", "iconBubble" },
  { "bubbleGold", "iconBubbleGold" },
  { "letter", "iconLetter", "Interface\\Icons\\INV_Letter_15" },
  { "scroll", "iconScroll", "Interface\\Icons\\INV_Scroll_03" },
}

local function LauncherArt(parent, style, size)
  local h = CreateFrame("Frame", nil, parent)
  h:SetSize(size, size)
  h:SetPoint("CENTER")
  if h.EnableMouse then h:EnableMouse(false) end
  local def = LAUNCHER_ICONS[1]
  for _, d in ipairs(LAUNCHER_ICONS) do if d[1] == style then def = d end end
  local disc = h:CreateTexture(nil, "BACKGROUND")
  disc:SetTexture(MEDIA .. "circle")
  disc:SetVertexColor(0.04, 0.07, 0.12, 1)
  disc:SetSize(size * 0.8, size * 0.8)
  disc:SetPoint("CENTER")
  if def[3] then
    local icon = h:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(def[3])
    icon:SetSize(size * 0.72, size * 0.72)
    icon:SetPoint("CENTER")
    if def[1] ~= "logo" then pcall(icon.SetTexCoord, icon, 0.08, 0.92, 0.08, 0.92) end
    local m = h.CreateMaskTexture and h:CreateMaskTexture()
    if m and icon.AddMaskTexture then
      m:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
      m:SetAllPoints(icon)
      pcall(icon.AddMaskTexture, icon, m)
    end
  else
    local back = h:CreateTexture(nil, "ARTWORK")
    back:SetTexture(MEDIA .. "glyph_back")
    back:SetSize(size * 0.62, size * 0.62)
    back:SetPoint("CENTER", -1, 1)
    back:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local front = h:CreateTexture(nil, "ARTWORK", nil, 1)
    front:SetTexture(MEDIA .. "glyph_front")
    front:SetSize(size * 0.62, size * 0.62)
    front:SetPoint("CENTER", -1, 1)
  end
  local ring = h:CreateTexture(nil, "OVERLAY")
  ring:SetTexture(MEDIA .. "ring_gold")
  ring:SetAllPoints()
  if def[1] == "bubble" then
    ring:SetTexture(MEDIA .. "ring_tint")
    ring:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3])
  end
  return h
end


-- "5m", "2h": how long ago, for the list.
local function Ago(t)
  if not t or t == 0 then return "" end
  local d = time() - t
  if d < 60 then return L("now") end
  if d < 3600 then return L("agoM", math.floor(d / 60)) end
  if d < 86400 then return L("agoH", math.floor(d / 3600)) end
  return L("agoD", math.floor(d / 86400))
end

local function SavePoint(f, key)
  local point, _, relPoint, x, y = f:GetPoint(1)
  if point then cdb[key] = { point, relPoint, x, y } end
end

-- Tooltips use the game's font, which lacks Turkish letters: borrow ours
-- while our tooltip is up.
local function Tooltip(owner, text)
  owner:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(type(text) == "function" and text() or text, 1, 1, 1, 1, true)
    local line = _G.GameTooltipTextLeft1
    if line and line.GetFont and line.SetFont then
      self.savedFont = { line:GetFont() }
      pcall(line.SetFont, line, Face(), 13, "")
    end
    GameTooltip:Show()
  end)
  owner:SetScript("OnLeave", function(self)
    local line, saved = _G.GameTooltipTextLeft1, self.savedFont
    if line and saved and saved[1] then pcall(line.SetFont, line, saved[1], saved[2], saved[3] or "") end
    self.savedFont = nil
    GameTooltip:Hide()
  end)
end

local function IconButton(parent, texture, size, tip)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(size, size)
  local t = b:CreateTexture(nil, "ARTWORK")
  t:SetTexture(texture)
  t:SetAllPoints()
  t:SetVertexColor(0.62, 0.66, 0.74)
  b.icon = t
  if tip then Tooltip(b, tip) end
  b:HookScript("OnEnter", function() t:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3]) end)
  b:HookScript("OnLeave", function() if not b.active then t:SetVertexColor(0.62, 0.66, 0.74) end end)
  return b
end

-- Is the mouse over this frame? WoW: Forever has no MouseIsOver any more,
-- only the frame's own IsMouseOver.
local function MouseOver(f)
  if not f then return false end
  if f.IsMouseOver then return f:IsMouseOver() and true or false end
  if MouseIsOver then return MouseIsOver(f) and true or false end
  return false
end

local MENU_WIDTH = 230

-- Where a menu starts, counted from the middle of what was clicked, so that it
-- stays inside my window: the app's translation box lies next to the window,
-- on top of the game, and would cover it.
local function MenuShift(anchor)
  local x = anchor.GetCenter and anchor:GetCenter()
  local right, left = frame and frame:GetRight(), frame and frame:GetLeft()
  if type(x) ~= "number" or type(right) ~= "number" or type(left) ~= "number" then return 0 end
  return math.max(left + 6, math.min(x, right - MENU_WIDTH - 6)) - x
end
W.MenuShift = MenuShift

-- A small right-click menu: items = { { text, func }, ... }
local function Menu(anchor, items, up)
  local m = ui.popup
  if not m then
    m = CreateFrame("Frame", nil, UIParent)
    m:SetFrameStrata("DIALOG")
    m:SetClampedToScreen(true)
    m:EnableMouse(true)
    Round(m, "BACKGROUND", 8):SetColorTexture(1, 1, 1, 0.12)
    local inner = CreateFrame("Frame", nil, m)
    inner:SetPoint("TOPLEFT", 1, -1); inner:SetPoint("BOTTOMRIGHT", -1, 1)
    Round(inner, "BACKGROUND", 7):SetColorTexture(TH.bg[1] + 0.03, TH.bg[2] + 0.03, TH.bg[3] + 0.04, 0.99)
    m.buttons = {}
    ui.popup = m
  end
  for i, item in ipairs(items) do
    local b = m.buttons[i]
    if not b then
      b = CreateFrame("Button", nil, m)
      b:SetHeight(20)
      b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 20)
      b:SetPoint("TOPRIGHT", -4, -4 - (i - 1) * 20)
      b.text = Label(b, "InimWhisperFontSmall")
      b.text:SetPoint("LEFT", 8, 0)
      Round(b, "HIGHLIGHT", 5):SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.2)
      m.buttons[i] = b
    end
    b.text:SetText(item[1])
    b:SetScript("OnClick", function() m:Hide(); item[2]() end)
    b:Show()
  end
  for i = #items + 1, #m.buttons do m.buttons[i]:Hide() end
  m:SetSize(MENU_WIDTH, #items * 20 + 8)
  m.anchor = anchor
  m:ClearAllPoints()
  if up then
    m:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 0, 6)
  else
    m:SetPoint("TOPLEFT", anchor, "CENTER", MenuShift(anchor), 0)
  end
  m:Show()
end

local GROUP_ICONS = {
  party = "Interface\\Icons\\INV_Misc_GroupLooking", raid = "Interface\\Icons\\INV_Misc_GroupNeedMore",
  instance = "Interface\\Icons\\INV_Misc_GroupLooking", guild = "Interface\\Icons\\INV_Shirt_GuildTabard_01",
  officer = "Interface\\Icons\\INV_Shirt_GuildTabard_01", nearby = "Interface\\Icons\\INV_Misc_Note_01",
}

-- Round icons. The game refuses tex coords on a texture that has
-- SetMask, so the mask is a separate MaskTexture (which allows them).
local function RoundMask(tex)
  if tex.roundMask ~= nil then return end
  tex.roundMask = false
  local parent = tex.GetParent and tex:GetParent()
  if parent and parent.CreateMaskTexture and tex.AddMaskTexture then
    local ok, m = pcall(parent.CreateMaskTexture, parent)
    if ok and m then
      m:SetTexture(ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
      m:SetAllPoints(tex)
      tex.roundMask = pcall(tex.AddMaskTexture, tex, m)
    end
  end
end

local function Coords(tex, a, b, c, d)
  pcall(tex.SetTexCoord, tex, a, b, c, d)
end

-- The class icon (MesajKutusu style); Battle.net friends get the class of
-- the character they are playing, or the Battle.net logo.
local function ClassIcon(tex, conv, token)
  RoundMask(tex)
  if conv.kind then
    tex:SetTexture(GROUP_ICONS[conv.chat or ""] or "Interface\\Icons\\INV_Letter_15")
    Coords(tex, 0.08, 0.92, 0.08, 0.92)
    return
  end
  local cls = token or conv.cls
  if conv.bnet and not token then
    tex:SetTexture("Interface\\FriendsFrame\\Battlenet-Battleneticon")
    Coords(tex, 0.1, 0.9, 0.1, 0.9)
    return
  end
  local coords = CLASS_ICON_TCOORDS and cls and CLASS_ICON_TCOORDS[cls]
  if coords then
    tex:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
    Coords(tex, coords[1] + 0.02, coords[2] - 0.02, coords[3] + 0.02, coords[4] - 0.02)
  else
    tex:SetTexture("Interface\\AddOns\\InimWhisper\\logo")
    Coords(tex, 0, 1, 0, 1)
  end
end

local STATUS_ICONS = {
  online = "Interface\\FriendsFrame\\StatusIcon-Online",
  away = "Interface\\FriendsFrame\\StatusIcon-Away",
  busy = "Interface\\FriendsFrame\\StatusIcon-DnD",
  offline = "Interface\\FriendsFrame\\StatusIcon-Offline",
}

local function DayLabel(t)
  local day = date("%Y%m%d", t)
  if day == date("%Y%m%d") then return L("today") end
  if day == date("%Y%m%d", time() - 86400) then return L("yesterday") end
  return date("%d.%m.%Y", t)
end

function W.Select(key)
  current = key
  local conv = W.Current()
  if conv then
    local unread = conv.unread or 0
    ui.divider = unread > 0 and { key = key, index = #conv.msgs - unread + 1 } or nil
    conv.unread = 0
    if (conv.kind or "w") ~= ui.tab then W.SetTab(conv.kind or "w", true) end
    if not conv.kind then W.Probe(conv) end
  end
  sendAsTyped = false
  if ui.box then ui.box:SetText("") end
  Status("", nil)
  W.Refresh()
  W.ReportPosition()
end

-- WoW add-ons can't write to the clipboard: show the text selected, you
-- press Ctrl+C.
function W.Copy(text)
  local c = ui.copy
  if not c then
    c = CreateFrame("Frame", nil, UIParent)
    c:SetSize(420, 74)
    c:SetFrameStrata("DIALOG")
    c:SetPoint("CENTER", 0, 120)
    c:EnableMouse(true)
    Tex(c, "BACKGROUND", 0.055, 0.063, 0.086, 0.98):SetAllPoints()
    Border(c, ACCENT[1], ACCENT[2], ACCENT[3], 0.6)
    local box = CreateFrame("EditBox", nil, c)
    box:SetPoint("TOPLEFT", 12, -12)
    box:SetPoint("TOPRIGHT", -12, -12)
    box:SetHeight(26)
    box:SetFontObject(InimWhisperFontText or ChatFontNormal)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetAutoFocus(false)
    Tex(box, "BACKGROUND", 1, 1, 1, 0.08):SetAllPoints()
    local hint = Label(c, "InimWhisperFontTiny", 0.5, 0.54, 0.6)
    hint:SetPoint("BOTTOMLEFT", 14, 12)
    hint:SetText(L("copyHint"))
    box:SetScript("OnEscapePressed", function() c:Hide() end)
    box:SetScript("OnEnterPressed", function() c:Hide() end)
    box:SetScript("OnTextChanged", function(self, userInput)
      if userInput then self:SetText(c.text or ""); self:HighlightText() end
    end)
    box:SetScript("OnKeyUp", function(_, key)
      -- Ctrl+C, or Cmd+C on a Mac (the game calls Cmd "Meta")
      if key == "C" and ((IsControlKeyDown and IsControlKeyDown()) or (IsMetaKeyDown and IsMetaKeyDown())) then c:Hide() end
    end)
    c:SetScript("OnHide", function() box:ClearFocus() end)
    c.box = box
    ui.copy = c
  end
  c.text = text or ""
  c:Show()
  c.box:SetText(c.text)
  c.box:SetFocus()
  c.box:HighlightText()
end

-- A small box to type a line (the note about a person).
function W.Prompt(title, text, accept)
  local c = ui.prompt
  if not c then
    c = CreateFrame("Frame", nil, UIParent)
    c:SetSize(380, 104)
    c:SetFrameStrata("DIALOG")
    c:SetPoint("CENTER", 0, 140)
    c:EnableMouse(true)
    Round(c, "BACKGROUND", 10):SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.5)
    local inner = CreateFrame("Frame", nil, c)
    inner:SetPoint("TOPLEFT", 1, -1); inner:SetPoint("BOTTOMRIGHT", -1, 1)
    Round(inner, "BACKGROUND", 9):SetColorTexture(TH.bg[1] + 0.02, TH.bg[2] + 0.02, TH.bg[3] + 0.03, 0.98)
    c.title = Label(inner, "InimWhisperFontName", ACCENT[1], ACCENT[2], ACCENT[3])
    c.title:SetPoint("TOPLEFT", 14, -12)
    local box = CreateFrame("EditBox", nil, inner)
    box:SetPoint("TOPLEFT", 12, -36)
    box:SetPoint("TOPRIGHT", -12, -36)
    box:SetHeight(26)
    box:SetFontObject(InimWhisperFontText or ChatFontNormal)
    box:SetTextInsets(9, 9, 0, 0)
    box:SetAutoFocus(false)
    box:SetMaxLetters(80)
    Round(box, "BACKGROUND", 6):SetColorTexture(1, 1, 1, 0.07)
    local function Button(label, x, primary)
      local b = CreateFrame("Button", nil, inner)
      b:SetSize(84, 22)
      b:SetPoint("BOTTOMRIGHT", x, 10)
      Round(b, "BACKGROUND", 6):SetColorTexture(primary and ACCENT[1] or 1, primary and ACCENT[2] or 1,
        primary and ACCENT[3] or 1, primary and 0.9 or 0.08)
      local t = Label(b, "InimWhisperFontSmall", primary and 0.05 or 0.85, primary and 0.07 or 0.87,
        primary and 0.1 or 0.9)
      t:SetPoint("CENTER")
      t:SetText(label)
      return b
    end
    local ok = Button(L("save"), -12, true)
    local no = Button(L("cancel"), -102)
    local function Accept()
      local value = Trim(box:GetText())
      c:Hide()
      if c.accept then c.accept(value) end
    end
    ok:SetScript("OnClick", Accept)
    no:SetScript("OnClick", function() c:Hide() end)
    box:SetScript("OnEnterPressed", Accept)
    box:SetScript("OnEscapePressed", function() c:Hide() end)
    c:SetScript("OnHide", function() box:ClearFocus() end)
    c.box = box
    ui.prompt = c
  end
  c.title:SetText(title)
  c.accept = accept
  c:Show()
  c.box:SetText(text or "")
  c.box:SetFocus()
  c.box:HighlightText()
end

-- WoW: Forever (interface 16xxx) hands out names as "Name-Realm" in chat,
-- but an invite only finds the player by the bare name.
local function IsForever()
  local build = GetBuildInfo and select(4, GetBuildInfo())
  return type(build) == "number" and build >= 16000 and build < 17000
end

local function InviteName(name)
  if type(name) ~= "string" or name == "" or IW.IsSecret(name) then return nil end
  if IsForever() then return name:match("^(.+)%-[^%-]+$") or name end
  return name
end

-- Anyone I can see a name for: a whisper, someone in Trade or General, a
-- party member. If they lead another group, ask to join it instead.
local function Invite(name, guid)
  local target = InviteName(name)
  if not target then return false end
  local kind = "INVITE"
  if guid and GetDisplayedInviteType then
    local ok, k = pcall(GetDisplayedInviteType, guid)
    if ok and type(k) == "string" and not IW.IsSecret(k) then kind = k end
  end
  local party = type(C_PartyInfo) == "table" and C_PartyInfo or {}
  local send = kind == "REQUEST_INVITE" and party.RequestInviteFromUnit
    or party.InviteUnit or InviteUnit
  if send and pcall(send, target) then
    Status(L(kind == "REQUEST_INVITE" and "requested" or "invited", Plain(target)), "ok")
    return true
  end
  -- The game keeps the invite to itself here: open its own player menu (the
  -- one a right-click on a name in chat opens), whose "Invite" it runs itself.
  if UnitPopup_OpenMenu and pcall(UnitPopup_OpenMenu, "FRIEND",
      { name = target, chatTarget = target, guid = guid }) then
    Status(L("inviteMenu"), "ok")
    return true
  end
  return false
end

-- The character a Battle.net friend plays now, if it is in this game.
local function BNetCharacter(conv)
  local _, d = W.Presence(conv)
  if not d.char or d.char == "" then return nil end
  local realm = (d.realm or ""):gsub("[%s%-']", "")
  local mine = GetRealmName and (GetRealmName() or ""):gsub("[%s%-']", "") or ""
  local same = realm == "" or realm:lower() == mine:lower()
  local name = same and d.char or (d.char .. "-" .. realm)
  return name, d.gameID, same, d.guid
end

-- Invite a Battle.net friend's character the way the Friends list does: ask
-- the game what kind of invite fits ("invite", or "request to join" when
-- they lead another group), then send it through their game account. If
-- that isn't possible, invite the character by name.
local function InviteBNet(conv)
  local char, gameID, _, guid = BNetCharacter(conv)   -- fresh: they may have switched characters
  if not char then return end
  local kind = "INVITE"
  if guid and GetDisplayedInviteType then
    local ok, k = pcall(GetDisplayedInviteType, guid)
    if ok and type(k) == "string" and not IW.IsSecret(k) then kind = k end
  end
  local done = false
  if gameID then
    local send
    if kind == "REQUEST_INVITE" then
      send = BNRequestInviteFriend
    else
      send = (C_BattleNet and C_BattleNet.InviteFriend) or BNInviteFriend
    end
    if send then done = pcall(send, gameID) end
  end
  if done then
    Status(L(kind == "REQUEST_INVITE" and "requested" or "invited", Plain(char)), "ok")
  else
    Invite(char, guid)
  end
end

W.InviteBNet = InviteBNet
W.Invite = Invite

-- The game's own player menu (the one a right-click on a name in chat
-- opens) with my items added under it. Its "Invite", "Whisper" and so on
-- are run by the game itself, which an addon's own button can't always do.
local gameMenuHooked = false
local function AddMyItems(_, root, ctx)
  if type(ctx) ~= "table" or type(ctx.inimWhisper) ~= "table" or not root or not root.CreateButton then return end
  if root.CreateDivider then pcall(root.CreateDivider, root) end
  if root.CreateTitle then pcall(root.CreateTitle, root, "InimWhisper") end
  for _, item in ipairs(ctx.inimWhisper) do
    local ok, button = pcall(root.CreateButton, root, item[1], function() item[2]() end)
    -- The game's menu font has no ş, ğ, İ. The menu forbids SetFont on its
    -- buttons (even looking it up raises an error) but allows SetFontObject,
    -- and puts its own font back when it reuses the button.
    if ok and type(button) == "table" and button.AddInitializer then
      pcall(button.AddInitializer, button, function(b)
        local fs = b and b.fontString
        if fs then
          local font = W.MenuFont(fs:GetFontObject())
          if font then fs:SetFontObject(font) end
        end
      end)
    end
  end
end

-- A copy of the menu's font object, with a face that has ş, ğ, ı, İ.
local menuFonts = {}
function W.MenuFont(base)
  if not (base and CreateFont) then return nil end
  if menuFonts[base] then return menuFonts[base] end
  local ok, font = pcall(function()
    local f = CreateFont("InimWhisperMenuFont" .. (#menuFonts + 1))
    menuFonts[#menuFonts + 1] = f
    f:CopyFontObject(base)
    local _, size, flags = base:GetFont()
    -- GetFont may say 11.999 for a 12-point font
    f:SetFont(WESTERN_FACE, math.floor((tonumber(size) or 12) + 0.5), flags or "")
    return f
  end)
  menuFonts[base] = ok and font or nil
  return menuFonts[base]
end

local function GameMenu(which, ctx, items)
  local game = _G.Menu   -- the game's menu system ("Menu" in here is my own menu)
  if not (UnitPopup_OpenMenu and type(game) == "table" and game.ModifyMenu) then return false end
  if not gameMenuHooked then
    local a = pcall(game.ModifyMenu, "MENU_UNIT_FRIEND", AddMyItems)
    local b = pcall(game.ModifyMenu, "MENU_UNIT_BN_FRIEND", AddMyItems)
    if not (a and b) then return false end
    gameMenuHooked = true
  end
  ctx.inimWhisper = items
  return pcall(UnitPopup_OpenMenu, which, ctx)
end

-- The game's menu for a Battle.net friend or a character.
local function PlayerMenu(conv, items, name, guid)
  if conv and conv.bnet then
    local id = bnIDs[conv.name] or W.FindBNetID(conv.name)
    if not (id and C_BattleNet and C_BattleNet.GetAccountInfoByID) then return false end
    local ok, info = pcall(C_BattleNet.GetAccountInfoByID, id)
    if not ok or type(info) ~= "table" then return false end
    local g = type(info.gameAccountInfo) == "table" and info.gameAccountInfo or {}
    return GameMenu("BN_FRIEND", { name = info.accountName, bnetIDAccount = id, battleTag = info.battleTag,
      guid = g.playerGuid, chatType = "BN_WHISPER" }, items)
  end
  if type(name) ~= "string" or name == "" or IW.IsSecret(name) then return false end
  return GameMenu("FRIEND", { name = name, chatTarget = name, guid = guid, chatType = "WHISPER" }, items)
end
W.PlayerMenu = PlayerMenu

local function ConvMenu(anchor, conv)
  if not conv then return end
  local items = {
    { conv.pin and L("unpin") or L("pin"), function() conv.pin = not conv.pin or nil; W.Refresh() end },
    { L("read"), function() conv.unread = 0; W.Refresh() end },
  }
  if not conv.kind then
    items[#items + 1] = { conv.note and L("editNote") or L("addNote"), function()
      W.Prompt(L("noteTitle", Plain(conv.name)), conv.note, function(value)
        conv.note = value ~= "" and value or nil
        W.Refresh()
      end)
    end }
    items[#items + 1] = { L("copyName"), function() W.Copy(conv.target or conv.name) end }
    if conv.bnet then
      local char = BNetCharacter(conv)
      if char then
        items[#items + 1] = { L("invite") .. " (" .. Plain(char) .. ")", function() InviteBNet(conv) end, invite = true }
      end
    else
      items[#items + 1] = { L("invite"), function() Invite(conv.target or conv.name, conv.guid) end, invite = true }
      local who = conv.target or conv.name
      items[#items + 1] = { IsBlocked(who) and L("unblock") or L("block"),
        function() W.SetBlocked(who, not IsBlocked(who)) end }
    end
  end
  items[#items + 1] = { L("delete"), function() W.Delete(conv.key) end }
  if not conv.kind then
    local mine = {}
    for _, item in ipairs(items) do
      if not item.invite then mine[#mine + 1] = item end
    end
    if PlayerMenu(conv, mine, conv.target or conv.name, conv.guid) then return end
  end
  Menu(anchor, items)
end

local function RowMenu(row)
  ConvMenu(row, row.key and cdb.convs[row.key])
end

-- Right-click on a message.
local function OpenWith(name, full, cls)
  local c = W.Conversation(name, false, full or name)
  if cls then c.cls = cls end
  cdb.counter = (cdb.counter or 0) + 1
  c.order = cdb.counter
  W.Select(c.key)
  if ui.box then ui.box:SetFocus() end
end

-- Block a player: nothing from them shows here, in the app or in chat.
function W.SetBlocked(name, on)
  local F = InimWhisperFilter
  if not F or not name then return end
  if on then
    F.Block(name)
    local short = IW.ShortName(name)
    for _, conv in pairs(cdb.convs) do
      if conv.kind == "c" then
        for i = #conv.msgs, 1, -1 do
          if conv.msgs[i].s == short then table.remove(conv.msgs, i) end
        end
      end
    end
    Status(L("blocked", Plain(short)), "warn")
  else
    F.Unblock(name)
  end
  W.Refresh()
end

------------------------------------------------------------------------
-- Pinned and tagged messages ("Saved")
------------------------------------------------------------------------
-- A pinned or tagged message is copied into cdb.marks, so it stays when its
-- conversation is trimmed, deleted or cleared. The message itself only
-- carries the mark's id (m.mk).

local TAGS = {
  { "important", "ff6b6b" }, { "friend", "5fd38d" }, { "guild", "40d27a" }, { "trade", "ffcf5a" },
  { "dungeon", "5fb8ff" }, { "raid", "ff9a52" }, { "quest", "f2e15c" }, { "pvp", "c98bff" },
  { "followup", "8fd3ff" }, { "ignore", "8a8f99" },
}
local TAG_PALETTE = { "e88bd1", "7fe0d0", "f5a97f", "a3be8c", "b48ead", "88c0d0", "ebcb8b" }
local MAX_CUSTOM_TAGS = 10
local MAX_MARKS = 500

local function PinsOn() return cdb and cdb.featPins ~= false end
local function TagsOn() return cdb and cdb.featTags ~= false end
W.PinsOn, W.TagsOn = PinsOn, TagsOn

-- The built-in tags, then my own ("a; b" in the settings).
function W.Tags()
  local out, seen = {}, {}
  for _, t in ipairs(TAGS) do
    out[#out + 1] = { id = t[1], name = L("t_" .. t[1]), color = t[2] }
    seen[t[1]] = true
  end
  local custom = 0
  for part in ((cdb and cdb.customTags) or ""):gmatch("[^;]+") do
    part = Trim(part):sub(1, 24)
    local id = "c:" .. part:lower()
    if part ~= "" and not seen[id] and custom < MAX_CUSTOM_TAGS then
      seen[id] = true
      custom = custom + 1
      local n = tonumber(Hash(id):sub(1, 4), 16) % #TAG_PALETTE + 1
      out[#out + 1] = { id = id, name = part, color = TAG_PALETTE[n] }
    end
  end
  return out
end

function W.TagInfo(id)
  for _, t in ipairs(W.Tags()) do if t.id == id then return t end end
  if type(id) == "string" and id:sub(1, 2) == "c:" then   -- my tag, since taken off the list
    return { id = id, name = id:sub(3), color = "aab0bb" }
  end
  return nil
end

-- "#Important #Trade" in the tags' colours.
function W.TagText(e)
  if not (e and e.tags and TagsOn()) then return "" end
  local parts = {}
  for _, t in ipairs(W.Tags()) do
    if e.tags[t.id] then parts[#parts + 1] = "|cff" .. t.color .. "#" .. Plain(t.name) .. "|r" end
  end
  for id in pairs(e.tags) do   -- my own tags no longer in the list
    if type(id) == "string" and id:sub(1, 2) == "c:" then
      local known = false
      for _, t in ipairs(W.Tags()) do if t.id == id then known = true end end
      if not known then parts[#parts + 1] = "|cffaab0bb#" .. Plain(id:sub(3)) .. "|r" end
    end
  end
  return table.concat(parts, " ")
end

local PIN_ICON = "|T" .. MEDIA .. "pinned:14:14:0:0:64:64:0:64:0:64:255:205:70|t"   -- gold, so it shows

function W.MarkID(conv, m)
  return tostring(m.t or 0) .. ":" .. Hash((conv.key or "") .. "|" .. (m.x or ""))
end

function W.Marked(m)
  return m and m.mk and cdb and cdb.marks and cdb.marks[m.mk] or nil
end

local function Mark(conv, m)
  cdb.marks = cdb.marks or {}
  local id = m.mk or W.MarkID(conv, m)
  local e = cdb.marks[id]
  if not e then
    e = { id = id, k = conv.key, n = conv.name, kind = conv.kind, o = m.o, t = m.t, x = m.x,
      s = (not m.o) and (m.s or (not conv.kind and conv.name)) or nil, c = m.c or conv.cls, tags = {} }
    cdb.marks[id] = e
    -- too many: forget the oldest that isn't pinned
    local count, oldest = 0, nil
    for _, other in pairs(cdb.marks) do
      count = count + 1
      if not other.pin and (not oldest or (other.t or 0) < (oldest.t or 0)) then oldest = other end
    end
    if count > MAX_MARKS and oldest and oldest ~= e then cdb.marks[oldest.id] = nil end
  end
  m.mk = id
  return e
end

-- The message a mark was made from, if its conversation still has it.
local function MarkedMessage(e)
  local conv = cdb.convs[e.k]
  if not conv then return nil end
  for _, m in ipairs(conv.msgs) do
    if m.mk == e.id then return m end
  end
  return nil
end

local function Tidy(e)
  if e.pin or next(e.tags or {}) then return end
  cdb.marks[e.id] = nil
  local m = MarkedMessage(e)
  if m then m.mk = nil end
end

local function Changed(key)
  W.Refresh(key)
  if W.RefreshSaved then W.RefreshSaved() end
end

-- Pin or unpin a message; true when it is pinned now.
function W.TogglePin(conv, m)
  local e = Mark(conv, m)
  e.pin = (not e.pin) and time() or nil
  local pinned = e.pin and true or false
  Tidy(e)
  Changed(conv.key)
  Status(L(pinned and "msgPinned" or "msgUnpinned"), "ok")
  return pinned
end

function W.ToggleTag(conv, m, tag)
  local e = Mark(conv, m)
  e.tags = e.tags or {}
  e.tags[tag] = (not e.tags[tag]) and true or nil
  Tidy(e)
  Changed(conv.key)
end

-- The same, from the Saved list (the message may be gone from its conversation).
function W.SavedPin(id)
  local e = cdb.marks and cdb.marks[id]
  if not e then return end
  e.pin = (not e.pin) and time() or nil
  Tidy(e)
  Changed(e.k)
end

function W.SavedTag(id, tag)
  local e = cdb.marks and cdb.marks[id]
  if not e then return end
  e.tags = e.tags or {}
  e.tags[tag] = (not e.tags[tag]) and true or nil
  Tidy(e)
  Changed(e.k)
end

function W.Unsave(id)
  local e = cdb.marks and cdb.marks[id]
  if not e then return end
  e.pin, e.tags = nil, {}
  Tidy(e)
  Changed(e.k)
end

-- Saved messages, pinned first, then newest. filter: nil/"all", "pin" or a tag id.
function W.Saved(filter)
  local list = {}
  for _, e in pairs(cdb.marks or {}) do
    local show
    if filter == "pin" then
      show = e.pin and PinsOn()
    elseif filter and filter ~= "all" then
      show = e.tags and e.tags[filter] and TagsOn()
    else
      show = (e.pin and PinsOn()) or (next(e.tags or {}) and TagsOn())
    end
    if show then list[#list + 1] = e end
  end
  table.sort(list, function(a, b)
    local pa, pb = (a.pin and PinsOn()) and 1 or 0, (b.pin and PinsOn()) and 1 or 0
    if pa ~= pb then return pa > pb end
    return (a.t or 0) > (b.t or 0)
  end)
  return list
end

-- What a bubble shows of its mark: the pin and the tags.
function W.MarkText(m)
  local e = W.Marked(m)
  if not e then return "" end
  local out = (e.pin and PinsOn()) and PIN_ICON or ""
  local tags = W.TagText(e)
  if tags ~= "" then out = (out ~= "" and (out .. " ") or "") .. tags end
  return out
end

-- Tags with a tick on the ones this message has.
local function TagMenu(anchor, has, toggle)
  local items = {}
  for _, t in ipairs(W.Tags()) do
    items[#items + 1] = { "|cff" .. t.color .. Plain(t.name) .. "|r" .. (has(t.id) and "  |cff8fd3ff✓|r" or ""),
      function() toggle(t.id) end }
  end
  Menu(anchor, items)
end

-- Pin and Tags items for a message's right-click menu.
local function MarkItems(items, conv, m, anchor)
  if conv.key == MARKET then return end
  if PinsOn() then
    local e = W.Marked(m)
    items[#items + 1] = { (e and e.pin) and L("unpinMsg") or L("pinMsg"), function() W.TogglePin(conv, m) end }
  end
  if TagsOn() then
    items[#items + 1] = { L("tagMsg"), function()
      TagMenu(anchor, function(tag)
        local e = W.Marked(m)
        return e and e.tags and e.tags[tag]
      end, function(tag) W.ToggleTag(conv, m, tag) end)
    end }
  end
end

local function MessageMenu(bubble)
  local m, conv = bubble.msg, W.Current()
  if not m or not conv then return end
  if m.people then   -- a market board line: whisper the people in it
    local items = {}
    for k, p in ipairs(m.people) do
      if k > 10 then break end
      items[#items + 1] = { L("whisperTo", "|cff" .. ClassColor(p.cls) .. Plain(p.name) .. "|r"),
        function() OpenWith(p.name, p.full, p.cls) end }
    end
    items[#items + 1] = { L("copyText"), function() W.Copy(m.x) end }
    Menu(bubble, items)
    return
  end
  local items = { { L("copyText"), function() W.Copy(m.x) end } }
  MarkItems(items, conv, m, bubble)
  if not conv.kind and not m.o then
    for _, key in ipairs(REACTIONS) do
      items[#items + 1] = { ReactionIcon(key, 14) .. "  " .. L("r_" .. key)
        .. (m.mr == key and "  |cff8fd3ff✓|r" or ""), function() W.React(conv, m, key) end }
    end
  end
  local who = m.o and (UnitName and UnitName("player")) or m.s or (not conv.kind and conv.name)
  if who then items[#items + 1] = { L("copyName"), function() W.Copy(m.f or who) end } end
  if conv.kind and m.s and not m.o then
    items[#items + 1] = { L("whisper"), function()
      local target = m.f or m.s
      local c = W.Conversation(m.s, false, target)
      if m.c then c.cls = m.c end
      cdb.counter = (cdb.counter or 0) + 1
      c.order = cdb.counter
      W.Select(c.key)
      if ui.box then ui.box:SetFocus() end
    end, gameHas = true }
    items[#items + 1] = { L("invite"), function() Invite(m.f or m.s, m.g) end, invite = true }
    local who = m.f or m.s
    items[#items + 1] = { IsBlocked(who) and L("unblock") or L("block"),
      function() W.SetBlocked(who, not IsBlocked(who)) end }
    -- someone in a group or channel: the game's own menu (its Invite works)
    local mine = {}
    for _, item in ipairs(items) do
      if not item.invite and not item.gameHas then mine[#mine + 1] = item end
    end
    if PlayerMenu(nil, mine, m.f or m.s, m.g) then return end
  end
  Menu(bubble, items)
end

local function Row(parent, i)
  local b = CreateFrame("Button", nil, parent)
  b:SetHeight(ROW_HEIGHT)
  b:SetPoint("TOPLEFT", 0, -SEARCH_HEIGHT - (i - 1) * ROW_HEIGHT)
  b:SetPoint("TOPRIGHT", 0, -SEARCH_HEIGHT - (i - 1) * ROW_HEIGHT)
  b:SetScript("OnEnter", function() end)
  b:SetScript("OnLeave", function() end)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local plate = CreateFrame("Frame", nil, b)
  plate:SetPoint("TOPLEFT", 6, -2); plate:SetPoint("BOTTOMRIGHT", -6, 2)
  b.selected = Round(plate, "BACKGROUND", 8)
  b.selected:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.13)
  b.hover = Round(plate, "BACKGROUND", 8, -1)
  b.hover:SetColorTexture(1, 1, 1, 0.045)
  b.hover:Hide()
  b.bar = Tex(plate, "ARTWORK", ACCENT[1], ACCENT[2], ACCENT[3], 1)
  b.bar:SetPoint("TOPLEFT", 0, -8); b.bar:SetPoint("BOTTOMLEFT", 0, 8); b.bar:SetWidth(2)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(30, 30)
  b.icon:SetPoint("LEFT", 14, 0)
  b.ring = b:CreateTexture(nil, "OVERLAY")
  b.ring:SetTexture(MEDIA .. "ring")
  b.ring:SetSize(36, 36)
  b.ring:SetPoint("CENTER", b.icon, "CENTER")
  b.dot = b:CreateTexture(nil, "OVERLAY", nil, 2)
  b.dot:SetSize(12, 12)
  b.dot:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", 4, -3)
  b.pinned = b:CreateTexture(nil, "OVERLAY")
  b.pinned:SetTexture(MEDIA .. "pinned")
  b.pinned:SetSize(11, 11)
  b.pinned:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3])
  b.name = Label(b, "InimWhisperFontName")
  b.name:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 10, 1)
  b.name:SetPoint("RIGHT", -62, 0)
  b.name:SetWordWrap(false)
  b.mark = b:CreateTexture(nil, "OVERLAY")   -- Battle.net or InimWhisper user
  b.mark:SetSize(13, 13)
  b.trash = CreateFrame("Button", nil, b)
  b.trash:SetSize(16, 16)
  b.trash:SetPoint("TOPRIGHT", -12, -6)
  b.trash.icon = b.trash:CreateTexture(nil, "ARTWORK")
  b.trash.icon:SetTexture(MEDIA .. "remove")
  b.trash.icon:SetAllPoints()
  b.trash.icon:SetVertexColor(0.6, 0.64, 0.7)
  b.trash:Hide()
  Tooltip(b.trash, function() return b.trash.armed and L("trashAgain") or L("trashTip") end)
  b.trash:HookScript("OnEnter", function(self) b.trash:Show(); b.time:Hide(); self.icon:SetVertexColor(1, 0.45, 0.4) end)
  b.trash:HookScript("OnLeave", function(self)
    if not self.armed then self.icon:SetVertexColor(0.6, 0.64, 0.7) end
    if not b:IsMouseOver() then b.trash:Hide(); b.time:Show() end
  end)
  b.trash:SetScript("OnClick", function(self)
    if self.armed and GetTime and GetTime() - self.armed < 3 then
      self.armed = nil
      self:Hide()
      if b.key then W.Delete(b.key) end
      return
    end
    self.armed = GetTime and GetTime() or 0
    self.icon:SetVertexColor(1, 0.3, 0.3)
    if GameTooltip:IsOwned(self) then GameTooltip:SetText(L("trashAgain")) end
  end)
  b:HookScript("OnEnter", function() b.trash:Show(); b.time:Hide(); b.hover:Show() end)
  b:HookScript("OnLeave", function()
    b.hover:Hide()
    if not b.trash:IsMouseOver() then
      b.trash:Hide(); b.time:Show()
      b.trash.armed = nil
      b.trash.icon:SetVertexColor(0.6, 0.64, 0.7)
    end
  end)
  b.time = Label(b, "InimWhisperFontTiny", 0.5, 0.54, 0.6)
  b.time:SetPoint("TOPRIGHT", -14, -8)
  b.pinned:SetPoint("RIGHT", b.time, "LEFT", -4, 0)
  b.preview = Label(b, "InimWhisperFontSmall", 0.55, 0.59, 0.66)
  b.preview:SetPoint("BOTTOMLEFT", b.icon, "BOTTOMRIGHT", 10, -1)
  b.preview:SetPoint("RIGHT", -36, 0)
  b.preview:SetWordWrap(false)
  b.badge = CreateFrame("Frame", nil, b)
  ui.launcherBadge = b.badge
  b.badge:SetSize(20, 15)
  b.badge:SetPoint("BOTTOMRIGHT", -12, 7)
  Round(b.badge, "BACKGROUND", 7):SetColorTexture(0.92, 0.3, 0.3, 1)
  b.badge.text = Label(b.badge, "InimWhisperFontTiny", 1, 1, 1)
  b.badge.text:SetPoint("CENTER", 0, 0)
  b:SetScript("OnClick", function(self, button)
    if button == "RightButton" then RowMenu(self) elseif self.key then W.Select(self.key) end
  end)
  return b
end

local function LangButton(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetHeight(20)
  b.bg = Round(b, "BACKGROUND", 10)
  b.bg:SetColorTexture(1, 1, 1, 0.06)
  b.text = Label(b, "InimWhisperFontSmall")
  b.text:SetPoint("CENTER")
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  Round(b, "HIGHLIGHT", 10):SetColorTexture(1, 1, 1, 0.08)
  return b
end

function W.RefreshLangs()
  if not ui.langbar then return end
  local conv = W.Current()
  local chosen = conv and conv.lang or "auto"
  local items = { { "auto", L("auto"), L("autoTip") } }
  for _, code in ipairs(cdb.favs) do
    items[#items + 1] = { code, LangLabel(code), L("langTip", LangName(code)) }
  end
  items[#items + 1] = { "+", "+", L("addTip") }
  items[#items + 1] = { "raw", L("raw"), L("rawTip") }
  ui.langButtons = ui.langButtons or {}
  local x = 0
  for i, item in ipairs(items) do
    local b = ui.langButtons[i] or LangButton(ui.langbar)
    ui.langButtons[i] = b
    b.code = item[1]
    b.text:SetText(item[2])
    b:SetWidth(math.max(28, N(b.text:GetStringWidth()) + 16))
    b:ClearAllPoints()
    b:SetPoint("LEFT", x, 0)
    x = x + N(b:GetWidth()) + 4
    if item[1] == chosen then
      b.bg:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.85)
      b.text:SetTextColor(0.05, 0.07, 0.1)
    else
      b.bg:SetColorTexture(1, 1, 1, 0.06)
      b.text:SetTextColor(0.78, 0.81, 0.86)
    end
    Tooltip(b, item[3])
    b:SetScript("OnClick", function(self, button)
      local c = W.Current()
      if self.code == "+" then
        W.ToggleLangMenu(self)
        return
      end
      if button == "RightButton" then
        for j, code in ipairs(cdb.favs) do
          if code == self.code then table.remove(cdb.favs, j) end
        end
        if c and c.lang == self.code then c.lang = nil end
      elseif c then
        c.lang = (self.code ~= "auto") and self.code or nil
        sendAsTyped = false
      end
      W.RefreshLangs()
      W.RefreshBox()
    end)
    b:Show()
  end
  for i = #items + 1, #ui.langButtons do ui.langButtons[i]:Hide() end
end

function W.ToggleLangMenu(anchor)
  if not ui.menu then
    local m = CreateFrame("Frame", nil, frame)
    m:SetFrameStrata("DIALOG")
    m:SetSize(320, 100)
    Tex(m, "BACKGROUND", 0.08, 0.09, 0.12, 0.98):SetAllPoints()
    Border(m)
    m:EnableMouse(true)
    m.buttons = {}
    ui.menu = m
  end
  local m = ui.menu
  m.anchor = anchor
  if m:IsShown() then m:Hide() return end
  local shown = 0
  for _, l in ipairs(LANGS) do
    local fav = false
    for _, code in ipairs(cdb.favs) do if code == l[1] then fav = true end end
    if not fav then
      shown = shown + 1
      local b = m.buttons[shown]
      if not b then
        b = CreateFrame("Button", nil, m)
        b:SetSize(152, 18)
        b.text = Label(b, "InimWhisperFontSmall", 0.85, 0.87, 0.9)
        b.text:SetPoint("LEFT", 6, 0)
        Tex(b, "HIGHLIGHT", ACCENT[1], ACCENT[2], ACCENT[3], 0.2):SetAllPoints()
        m.buttons[shown] = b
      end
      local col, row = (shown - 1) % 2, math.floor((shown - 1) / 2)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", 6 + col * 156, -6 - row * 18)
      b.text:SetText(LangLabel(l[1]) .. "  " .. LangName(l[1]))
      b.code = l[1]
      b:SetScript("OnClick", function(self)
        table.insert(cdb.favs, self.code)
        local c = W.Current()
        if c then c.lang = self.code end
        m:Hide()
        W.RefreshLangs()
        W.RefreshBox()
      end)
      b:Show()
    end
  end
  for i = shown + 1, #m.buttons do m.buttons[i]:Hide() end
  m:SetHeight(math.ceil(shown / 2) * 18 + 12)
  m:ClearAllPoints()
  m:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 4)
  m:Show()
end

function W.RefreshBox()
  if not ui.box then return end
  local conv = W.Current()
  local hint = (conv and conv.lang == "raw") and L("placeholderRaw") or L("placeholder")
  ui.placeholder:SetText(hint)
  ui.placeholder:SetShown(ui.box:GetText() == "" and not ui.box:HasFocus())
end

-- Tabs under the list: whispers, group chats, channels.
local TABS = { { "w", "tabW" }, { "g", "tabG" }, { "c", "tabC" } }

function W.SetTab(kind, keepCurrent)
  ui.tab = kind
  cdb.tab = kind
  ui.offset = 0
  if not keepCurrent then
    local conv = W.Current()
    if not conv or (conv.kind or "w") ~= kind then
      local first = W.Sorted(nil, kind)[1]
      current = first and first.key
      local c = W.Current()
      if c then c.unread = 0 end
      sendAsTyped = false
      if ui.box then ui.box:SetText("") end
      W.ReportPosition()
    end
  end
  W.Refresh()
end

local function TabsInside() return cdb.tabStyle ~= "below" end

-- WoW-style tabs hanging under the window (an idea from WhisperMessenger).
local GOLD = { 1, 0.82, 0 }
local function BottomTab(f, def)
  local t = CreateFrame("Button", nil, f)
  t:SetHeight(28)
  t.kind, t.label, t.below = def[1], def[2], true
  t.edge = Round(t, "BACKGROUND", 6, -1)
  t.inner = CreateFrame("Frame", nil, t)
  t.inner:SetPoint("TOPLEFT", 1, -1); t.inner:SetPoint("BOTTOMRIGHT", -1, 1)
  t.fill = Round(t.inner, "BACKGROUND", 5)
  t.shine = t.inner:CreateTexture(nil, "ARTWORK")
  t.shine:SetColorTexture(1, 0.85, 0.3, 0.18)
  t.shine:SetPoint("TOPLEFT", 4, -1); t.shine:SetPoint("TOPRIGHT", -4, -1)
  t.shine:SetHeight(1)
  Round(t, "HIGHLIGHT", 6):SetColorTexture(1, 0.82, 0, 0.1)
  t.text = t.inner:CreateFontString(nil, "OVERLAY")
  t.text:SetFontObject(_G.InimWhisperFontTab or InimWhisperFontSmall or GameFontNormalSmall)
  t.text:SetPoint("CENTER", 0, 0)
  t.text:SetText(L(def[2]))
  t:SetWidth(math.max(84, math.ceil(N(t.text:GetStringWidth())) + 34))
  t.badge = CreateFrame("Frame", nil, t)
  t.badge:SetSize(18, 18)
  t.badge:SetPoint("CENTER", t, "TOPRIGHT", -6, -1)
  t.badge:SetFrameLevel(N(t:GetFrameLevel()) + 5)
  Round(t.badge, "BACKGROUND", 9, -1):SetColorTexture(0.25, 0.15, 0, 1)
  local core = CreateFrame("Frame", nil, t.badge)
  core:SetPoint("TOPLEFT", 1, -1); core:SetPoint("BOTTOMRIGHT", -1, 1)
  Round(core, "BACKGROUND", 8):SetColorTexture(1, 0.78, 0.1, 1)
  t.badge.text = Label(core, "InimWhisperFontTiny", 0.12, 0.08, 0)
  t.badge.text:SetPoint("CENTER", 0, 0)
  t.badge:Hide()
  t:SetScript("OnClick", function(self) W.SetTab(self.kind) end)
  return t
end

function W.RefreshTabs()
  if not ui.tabs then return end
  local unread = { w = 0, g = 0, c = 0 }
  for _, conv in pairs(cdb.convs) do
    local k = conv.kind or "w"
    unread[k] = unread[k] + (conv.unread or 0)
  end
  for _, t in ipairs(ui.tabs) do
    local on = t.kind == ui.tab
    local n = unread[t.kind]
    if t.below then
      t.edge:SetColorTexture(on and 1 or 0.62, on and 0.82 or 0.48, on and 0 or 0.14, on and 1 or 0.9)
      t.fill:SetColorTexture(on and 0.36 or 0.09, on and 0.26 or 0.075, on and 0.04 or 0.05, 0.97)
      t.shine:SetShown(on)
      t.text:SetTextColor(on and 1 or GOLD[1], on and 0.96 or GOLD[2], on and 0.85 or GOLD[3])
      t.badge:SetShown(n > 0)
      t.badge.text:SetText(tostring(math.min(n, 99)))
      t:SetHeight(on and 30 or 28)
    else
    t.text:SetTextColor(on and ACCENT[1] or 0.6, on and ACCENT[2] or 0.64, on and ACCENT[3] or 0.7)
    t.text:SetText(L(t.label) .. (n > 0 and ("  |cffff7070" .. math.min(n, 99) .. "|r") or ""))
    t.line:SetShown(on)
    t.bg:SetShown(on)
    end
  end
end

-- Make enough rows for the list's height.
local function LayoutRows()
  local h = N(ui.list:GetHeight())
  local count = math.max(1, math.floor((h - SEARCH_HEIGHT - (TabsInside() and TAB_HEIGHT or 0)) / ROW_HEIGHT))
  for i = #ui.rows + 1, count do ui.rows[i] = Row(ui.list, i) end
  ui.rowCount = count
  for i = count + 1, #ui.rows do ui.rows[i]:Hide() end
end

function W.RefreshList()
  if not ui.rows then return end
  if ui.tab == "c" then W.MarketConv() end
  local list = W.Sorted(ui.filter, ui.tab)
  local count = ui.rowCount or #ui.rows
  ui.offset = math.min(ui.offset or 0, math.max(0, #list - count))
  for i = 1, count do
    local b = ui.rows[i]
    local conv = list[i + ui.offset]
    b.key = conv and conv.key
    if conv then
      local state, d = W.Presence(conv)
      ClassIcon(b.icon, conv, d.token)
      local hex = conv.kind and "5f6b7a" or (conv.bnet and not d.token) and BNET_COLOR or ClassColor(d.token or conv.cls)
      b.ring:SetVertexColor(Hex(hex, 0.9))
      b.pinned:SetShown(conv.pin and true or false)
      b.dot:SetTexture(state and STATUS_ICONS[state] or nil)
      b.dot:SetShown(state ~= nil)
      b.icon:SetDesaturated(state == "offline")
      b.name:SetText("|cff" .. NameColor(conv) .. Plain(conv.name) .. "|r")
      local mark = conv.bnet and "Interface\\FriendsFrame\\Battlenet-Battleneticon"
        or conv.iw and "Interface\\AddOns\\InimWhisper\\logo" or nil
      b.mark:ClearAllPoints()
      b.mark:SetPoint("LEFT", b.name, "LEFT", math.min(N(b.name:GetStringWidth()), 110) + 4, 0)
      b.mark:SetTexture(mark)
      b.mark:SetShown(mark ~= nil)
      local last = conv.hit or conv.msgs[#conv.msgs]
      local prefix = last and (last.o and (L("you") .. ": ") or (conv.kind and last.s and (last.s .. ": "))) or ""
      local line = last and (prefix .. Plain(last.x)) or ""
      if conv.key == MARKET then line = L("marketHelp") end
      if conv.hit then line = "|cff" .. AccentHex() .. line .. "|r" end
      b.preview:SetText(line)
      b.time:SetText(Ago(conv.last))
      b.badge:SetShown((conv.unread or 0) > 0)
      b.badge.text:SetText(tostring(math.min(conv.unread or 0, 99)))
      b.selected:SetShown(conv.key == current)
      b.bar:SetShown(conv.key == current)
      b:Show()
    else
      b:Hide()
    end
  end
  ui.listEmpty:SetShown(#list == 0)
end

-- A message bubble; bubbles are reused.
local function Bubble(i)
  local b = ui.bubbles[i]
  if b then return b end
  b = CreateFrame("Frame", nil, ui.content)
  b:EnableMouse(true)
  b:SetScript("OnMouseUp", function(self, button) if button == "RightButton" then MessageMenu(self) end end)
  -- item, spell and quest links open like in the chat window
  if b.SetHyperlinksEnabled then pcall(b.SetHyperlinksEnabled, b, true) end
  pcall(b.SetScript, b, "OnHyperlinkClick", function(self, link, text, button)
    if SetItemRef then pcall(SetItemRef, link, text, button, DEFAULT_CHAT_FRAME) end
  end)
  pcall(b.SetScript, b, "OnHyperlinkEnter", function(self, link)
    if not GameTooltip or type(link) ~= "string" then return end
    local kind = link:match("^(%a+):")
    if kind == "item" or kind == "spell" or kind == "enchant" or kind == "quest" or kind == "talent" then
      GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
      if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then GameTooltip:Show() else GameTooltip:Hide() end
    end
  end)
  pcall(b.SetScript, b, "OnHyperlinkLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  b.bg = Round(b, "BACKGROUND", 9)
  b.who = Label(b, "InimWhisperFontSmall")
  b.who:SetPoint("TOPLEFT", 10, -5)
  b.who:SetWordWrap(false)
  b.text = Label(b, "InimWhisperFontChat")
  b.text:SetPoint("TOPLEFT", 10, -6)
  b.text:SetWordWrap(true)
  if b.text.SetNonSpaceWrap then b.text:SetNonSpaceWrap(true) end
  b.meta = Label(ui.content, "InimWhisperFontTiny", 0.5, 0.54, 0.6)
  b.meta:SetWordWrap(false)
  -- reactions sit on the bubble's lower corner
  b.rx = {}
  for k = 1, 2 do
    local holder = CreateFrame("Frame", nil, b)
    holder:SetSize(20, 20)
    holder:SetFrameLevel(N(b:GetFrameLevel()) + 3)
    local ring = holder:CreateTexture(nil, "BACKGROUND")
    ring:SetTexture(MEDIA .. "circle")
    ring:SetAllPoints()
    ring:SetVertexColor(TH.bg[1] + 0.06, TH.bg[2] + 0.07, TH.bg[3] + 0.09, 1)
    local icon = holder:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(MEDIA .. "reactions")
    icon:SetSize(15, 15)
    icon:SetPoint("CENTER")
    holder.icon = icon
    holder:Hide()
    b.rx[k] = holder
  end
  ui.bubbles[i] = b
  return b
end

local function Separator(i)
  local s = ui.seps[i]
  if s then return s end
  s = Label(ui.content, "InimWhisperFontTiny", 0.5, 0.54, 0.6)
  s:SetJustifyH("CENTER")
  ui.seps[i] = s
  return s
end

function W.RefreshLog()
  if not ui.scroll then return end
  local conv = W.Current()
  if conv and conv.key == MARKET then
    W.MarketConv()
    if #conv.msgs == 0 then
      for _, b in ipairs(ui.bubbles) do b:Hide(); b.meta:Hide() end
      for _, sep in ipairs(ui.seps) do sep:Hide() end
      ui.header:SetText(Plain(conv.name))
      ui.sub:SetText(L("marketHelp"))
      ui.logEmpty:SetText(L("marketEmpty"))
      ui.logEmpty:Show()
      return
    end
  end
  for _, b in ipairs(ui.bubbles) do b:Hide(); b.meta:Hide() end
  for _, s in ipairs(ui.seps) do s:Hide() end
  if not conv then
    ui.header:SetText("")
    ui.sub:SetText("")
    ui.headerIcon:Hide()
    if ui.headerRing then ui.headerRing:Hide() end
    if ui.note then ui.note:SetText("") end
    ui.logEmpty:SetText(next(cdb.convs) and L("pick") or L("empty"))
    ui.logEmpty:Show()
    return
  end
  ui.logEmpty:Hide()
  ui.headerIcon:Show()
  local state, d = W.Presence(conv)
  ClassIcon(ui.headerIcon, conv, d.token)
  local hex = conv.kind and "5f6b7a" or (conv.bnet and not d.token) and BNET_COLOR or ClassColor(d.token or conv.cls)
  ui.headerRing:SetVertexColor(Hex(hex, 0.95))
  ui.headerRing:Show()
  ui.header:SetText("|cff" .. NameColor(conv) .. Plain(conv.name) .. "|r"
    .. (conv.iw and ("  |cff8fd3ff(" .. L("usesIW") .. ")|r") or ""))
  local parts = {}
  if d.char and d.char ~= conv.name then parts[#parts + 1] = d.char end
  if conv.bnet then parts[#parts + 1] = L("bnet") end
  if d.level and N(d.level) > 0 then
    local text = L("level", d.level)
    local ok, c = pcall(GetQuestDifficultyColor or function() end, N(d.level))
    if ok and type(c) == "table" and c.r then
      text = string.format("|cff%02x%02x%02x%s|r", c.r * 255, c.g * 255, c.b * 255, text)
    end
    parts[#parts + 1] = text
  end
  if d.race then parts[#parts + 1] = d.race end
  if d.class then parts[#parts + 1] = d.class end
  if d.area and d.area ~= "" then parts[#parts + 1] = d.area end
  if state then parts[#parts + 1] = L(state) end
  if conv.typingUntil and (GetTime and GetTime() or 0) < conv.typingUntil then
    parts[#parts + 1] = string.format("|cff%02x%02x%02x%s|r", ACCENT[1] * 255, ACCENT[2] * 255, ACCENT[3] * 255,
      L("typing"))
  end
  if ui.note then ui.note:SetText(conv.note and Plain(conv.note) or "") end
  for i, part in ipairs(parts) do
    if not part:find("^|c") then parts[i] = Plain(part) end
  end
  ui.sub:SetText(table.concat(parts, "  ·  "))

  local width = N(ui.scroll:GetWidth())
  if width < 100 then width = 360 end
  ui.content:SetWidth(width)
  local maxText = math.floor(width * 0.74) - 20
  local db = IW.DB()
  local y, lastDay, lastMine, nb, ns = 8, nil, nil, 0, 0
  local divider = ui.divider and ui.divider.key == conv.key and ui.divider.index or nil
  for index, m in ipairs(conv.msgs) do
    if index == divider and index > 1 then
      -- where the messages I haven't seen yet start
      ns = ns + 1
      local s = Separator(ns)
      s:ClearAllPoints()
      s:SetPoint("TOP", ui.content, "TOP", 0, -y - 4)
      s:SetText("|cff" .. string.format("%02x%02x%02x", ACCENT[1] * 255, ACCENT[2] * 255, ACCENT[3] * 255)
        .. "— " .. L("newMessages") .. " —|r")
      s:Show()
      y = y + 24
      lastMine = nil
    end
    local day = date("%Y%m%d", m.t)
    if day ~= lastDay then
      ns = ns + 1
      local s = Separator(ns)
      s:ClearAllPoints()
      s:SetPoint("TOP", ui.content, "TOP", 0, -y)
      s:SetText(DayLabel(m.t))
      s:Show()
      y = y + 22
      lastDay, lastMine = day, nil
    end
    local mine = m.o and true or false
    if lastMine ~= nil then y = y + ((lastMine == mine) and 2 or 8) end
    nb = nb + 1
    local b = Bubble(nb)
    b.msg = m
    b.text:SetWidth(maxText)
    local function Measure()
      return N(b.text.GetUnboundedStringWidth and b.text:GetUnboundedStringWidth() or b.text:GetStringWidth())
    end
    b.text:SetText(m.l or Plain(m.x))
    local full, top = Measure(), 0
    if conv.kind and not mine and m.s then
      -- group chats: who said it, in class colour, above the text
      local hex = ClassColor(m.c)
      b.who:SetTextColor(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255,
        tonumber(hex:sub(5, 6), 16) / 255)
      b.who:SetText(Plain(m.s))
      b.who:Show()
      full = math.max(full, N(b.who:GetStringWidth()))
      top = math.ceil(N(b.who:GetStringHeight())) + 2
      if top < 4 then top = 14 end
    else
      b.who:Hide()
    end
    b.text:ClearAllPoints()
    b.text:SetPoint("TOPLEFT", 10, -6 - top)
    local w = math.min(math.ceil(full) + 2, maxText)
    b.text:SetWidth(w)
    local h = math.ceil(N(b.text:GetStringHeight()))
    if h < 1 then h = 14 end
    h = h + top
    b:SetSize(w + 20, h + 12)
    b:ClearAllPoints()
    b.meta:ClearAllPoints()
    local meta = Clock(m.t)
    if mine then
      b:SetPoint("TOPRIGHT", ui.content, "TOPRIGHT", -8, -y)
      b.bg:SetColorTexture(C(TH.bout))
      b.text:SetTextColor(1, 1, 1)
      b.meta:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", -2, -2)
      b.meta:SetJustifyH("RIGHT")
    else
      b:SetPoint("TOPLEFT", ui.content, "TOPLEFT", 8, -y)
      b.bg:SetColorTexture(C(TH.bin))
      b.text:SetTextColor(C(TH.text))
      b.meta:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 2, -2)
      b.meta:SetJustifyH("LEFT")
      if db and db.gloss and G and G.Hint then
        local hint = G.Hint(m.x, db.lang)
        if hint then meta = meta .. "   " .. Plain(hint) end
      end
    end
    local shown = 0
    for n = 1, 2 do
      local key
      if n == 1 then key = m.r else key = m.mr end
      local i = REACTION_INDEX[key or ""]
      if i then
        shown = shown + 1
        local holder = b.rx[shown]
        holder.icon:SetTexCoord((i - 1) / 8, i / 8, 0, 1)
        holder:ClearAllPoints()
        if mine then
          holder:SetPoint("CENTER", b, "BOTTOMLEFT", 2 - (shown - 1) * 18, -2)
        else
          holder:SetPoint("CENTER", b, "BOTTOMRIGHT", -2 + (shown - 1) * 18, -2)
        end
        holder:Show()
      end
    end
    for k = shown + 1, 2 do b.rx[k]:Hide() end
    local found = ui.filter and #ui.filter >= 3 and (m.x or ""):lower():find(ui.filter:lower(), 1, true)
    if m.h or found then b.bg:SetColorTexture(ACCENT[1] * 0.45, ACCENT[2] * 0.45, ACCENT[3] * 0.45, 0.95) end
    local marks = W.MarkText(m)
    if marks ~= "" then meta = mine and (marks .. "   " .. meta) or (meta .. "   " .. marks) end
    b.meta:SetWidth(maxText + 20)
    b.meta:SetText(meta)
    b:Show()
    b.meta:Show()
    y = y + h + 12 + 15
    lastMine = mine
  end
  if conv.left then   -- this group is over: later ones get their own conversation
    ns = ns + 1
    local s = Separator(ns)
    s:ClearAllPoints()
    s:SetPoint("TOP", ui.content, "TOP", 0, -y - 4)
    s:SetText("— " .. L("leftGroup", date("%H:%M", conv.left)) .. " —")
    s:Show()
    y = y + 24
  end
  y = y + 6
  ui.content:SetHeight(y)
  ui.scrollMax = math.max(0, y - N(ui.scroll:GetHeight()))
  ui.scroll:SetVerticalScroll(ui.scrollMax)
end

function W.Refresh(key)
  if not cdb then return end
  W.RefreshLauncher()
  if not frame or not frame:IsShown() then return end
  W.RefreshTabs()
  if key and key == current then
    local conv = W.Current()
    if conv then conv.unread = 0 end
  end
  W.RefreshList()
  if not key or key == current then W.RefreshLog() end
  W.RefreshLangs()
  W.RefreshBox()
end

local function ApplyAlpha()
  if ui.bg then ui.bg:SetColorTexture(TH.bg[1], TH.bg[2], TH.bg[3], (cdb.alpha or 96) / 100) end
end

local function Layout()
  if not frame then return end
  LayoutRows()
  W.RefreshList()
  W.RefreshLog()
end

------------------------------------------------------------------------
-- Settings
------------------------------------------------------------------------

local function Slider(parent, y, label, lo, hi, step, key, fmt, changed)
  local text = Label(parent, "InimWhisperFontSmall", 0.78, 0.81, 0.86)
  text:SetPoint("TOPLEFT", 16, -y)
  text:SetText(label)
  local value = Label(parent, "InimWhisperFontSmall", ACCENT[1], ACCENT[2], ACCENT[3])
  value:SetPoint("TOPRIGHT", -16, -y)
  local s = CreateFrame("Slider", nil, parent)
  s:SetOrientation("HORIZONTAL")
  s:SetHeight(16)
  s:SetPoint("TOPLEFT", 16, -y - 18)
  s:SetPoint("TOPRIGHT", -16, -y - 18)
  local track = Tex(s, "BACKGROUND", 1, 1, 1, 0.12)
  track:SetPoint("LEFT"); track:SetPoint("RIGHT"); track:SetHeight(4)
  local thumb = s:CreateTexture(nil, "OVERLAY")
  thumb:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
  thumb:SetSize(8, 16)
  s:SetThumbTexture(thumb)
  s:SetMinMaxValues(lo, hi)
  s:SetValueStep(step)
  if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
  s:SetValue(cdb[key])
  value:SetText(fmt(cdb[key]))
  s:SetScript("OnValueChanged", function(_, v)
    v = math.floor(v / step + 0.5) * step
    if v == cdb[key] then return end
    cdb[key] = v
    value:SetText(fmt(v))
    changed(v)
  end)
  s:EnableMouseWheel(true)
  s:SetScript("OnMouseWheel", function(self, delta) self:SetValue(N(self:GetValue()) + delta * step) end)
  return y + 44
end

local function Toggle(parent, y, label, key, changed)
  local b = CreateFrame("Button", nil, parent)
  b:SetHeight(20)
  b:SetPoint("TOPLEFT", 16, -y)
  b:SetPoint("TOPRIGHT", -16, -y)
  local box = Tex(b, "ARTWORK", 1, 1, 1, 0.1)
  box:SetSize(14, 14)
  box:SetPoint("LEFT", 0, 0)
  local check = b:CreateTexture(nil, "OVERLAY")
  check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  check:SetSize(20, 20)
  check:SetPoint("CENTER", box, "CENTER", 1, 0)
  check:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3])
  local text = Label(b, "InimWhisperFontSmall", 0.85, 0.87, 0.9)
  text:SetPoint("LEFT", box, "RIGHT", 8, 0)
  text:SetPoint("RIGHT", 0, 0)
  text:SetText(label)
  local get = type(key) == "table" and key.get or function() return cdb[key] end
  local set = type(key) == "table" and key.set or function(v) cdb[key] = v end
  check:SetShown(get() and true or false)
  b:SetScript("OnClick", function()
    set(not get())
    check:SetShown(get() and true or false)
    if changed then changed(get()) end
  end)
  return y + 26
end

-- A row of pill buttons; picks one value of cdb[key].
local function Choice(parent, y, label, choices, key, changed)
  local text = Label(parent, "InimWhisperFontSmall", 0.78, 0.81, 0.86)
  text:SetPoint("TOPLEFT", 16, -y)
  text:SetText(label)
  local buttons = {}
  local function Paint()
    for _, b in ipairs(buttons) do
      local on = cdb[key] == b.code
      b.bg:SetColorTexture(on and ACCENT[1] or 1, on and ACCENT[2] or 1, on and ACCENT[3] or 1, on and 0.85 or 0.06)
      b.text:SetTextColor(on and 0.05 or 0.85, on and 0.07 or 0.87, on and 0.1 or 0.9)
    end
  end
  local x = 140
  for _, ch in ipairs(choices) do
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(20)
    b.bg = Round(b, "BACKGROUND", 10)
    b.text = Label(b, "InimWhisperFontSmall")
    b.text:SetPoint("CENTER")
    b.text:SetText(ch[2])
    Round(b, "HIGHLIGHT", 10):SetColorTexture(1, 1, 1, 0.08)
    b.code = ch[1]
    local w = math.max(70, math.ceil(N(b.text:GetStringWidth())) + 22)
    b:SetWidth(w)
    b:SetPoint("TOPLEFT", x, -y + 2)
    x = x + w + 4
    b:SetScript("OnClick", function(self)
      cdb[key] = self.code
      Paint()
      if changed then changed(self.code) end
    end)
    buttons[#buttons + 1] = b
  end
  Paint()
  return y + 28
end

-- "a; b; c" from the settings, or the built-in list.
function W.Phrases(key, default)
  local out = {}
  for part in ((cdb and cdb[key]) or ""):gmatch("[^;]+") do
    part = Trim(part)
    if part ~= "" then out[#out + 1] = part end
  end
  if #out == 0 then return L(default) end
  return out
end

-- A one-line text setting.
local function TextSetting(parent, y, label, key, max)
  local t = Label(parent, "InimWhisperFontSmall", 0.78, 0.81, 0.86)
  t:SetPoint("TOPLEFT", 16, -y - 4)
  t:SetPoint("RIGHT", -16, 0)
  t:SetText(label)
  y = y + 24
  local e = CreateFrame("EditBox", nil, parent)
  e:SetPoint("TOPLEFT", 16, -y)
  e:SetPoint("TOPRIGHT", -16, -y)
  e:SetHeight(24)
  e:SetFontObject(InimWhisperFontSmall or ChatFontNormal)
  e:SetTextInsets(9, 9, 0, 0)
  e:SetAutoFocus(false)
  e:SetMaxLetters(max or 200)
  Round(e, "BACKGROUND", 6):SetColorTexture(C(TH.input))
  e:SetText(cdb[key] or "")
  e:SetCursorPosition(0)
  e:SetScript("OnTextChanged", function(self) cdb[key] = self:GetText() end)
  e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  return y + 32
end

local function Section(parent, y, text)
  local fs = Label(parent, "InimWhisperFontName", ACCENT[1], ACCENT[2], ACCENT[3])
  fs:SetPoint("TOPLEFT", 16, -y)
  fs:SetText(text)
  local line = Tex(parent, "ARTWORK", 1, 1, 1, 0.08)
  line:SetHeight(1)
  line:SetPoint("TOPLEFT", 16, -y - 20)
  line:SetPoint("TOPRIGHT", -16, -y - 20)
  return y + 30
end

-- A short wrapped note under a setting.
local function Note(parent, y, text)
  local note = Label(parent, "InimWhisperFontTiny", 0.5, 0.54, 0.6)
  note:SetPoint("TOPLEFT", 16, -y)
  note:SetPoint("RIGHT", -16, 0)
  note:SetJustifyH("LEFT")
  note:SetWordWrap(true)
  note:SetText(text)
  local h = N(note:GetStringHeight())
  if h < 10 then h = math.ceil(#text / 62) * 12 end
  return y + math.ceil(h) + 10
end

local function ReloadButton(parent, y)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(220, 22)
  b:SetPoint("TOPLEFT", 16, -y)
  Round(b, "BACKGROUND", 6):SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.9)
  local text = Label(b, "InimWhisperFontSmall", 0.05, 0.07, 0.1)
  text:SetPoint("CENTER")
  text:SetText(L("sReload"))
  b:SetScript("OnClick", function() if ReloadUI then ReloadUI() end end)
  b:Hide()
  return b
end

-- Each settings category is one page; a page builds its controls into c
-- from the top and returns how tall it got.
local PAGES = {}

PAGES.look = function(c)
  local y = Section(c, 10, L("sTheme"))
  local themeButtons, reload = {}, nil
  for i, t in ipairs(THEMES) do
    local b = CreateFrame("Button", nil, c)
    b:SetSize(112, 34)
    b:SetPoint("TOPLEFT", 16 + ((i - 1) % 3) * 118, -y - math.floor((i - 1) / 3) * 40)
    local edge = Round(b, "BACKGROUND", 8, -1)
    local inner = CreateFrame("Frame", nil, b)
    inner:SetPoint("TOPLEFT", 1, -1); inner:SetPoint("BOTTOMRIGHT", -1, 1)
    Round(inner, "BACKGROUND", 7):SetColorTexture(t.bg[1] + 0.02, t.bg[2] + 0.02, t.bg[3] + 0.02, 1)
    local s1 = CreateFrame("Frame", nil, inner)
    s1:SetSize(22, 9); s1:SetPoint("LEFT", 8, 5)
    Round(s1, "ARTWORK", 4):SetColorTexture(C(t.bin, 1))
    local s2 = CreateFrame("Frame", nil, inner)
    s2:SetSize(22, 9); s2:SetPoint("LEFT", 14, -5)
    Round(s2, "ARTWORK", 4):SetColorTexture(C(t.bout, 1))
    local name = Label(inner, "InimWhisperFontSmall", t.accent[1], t.accent[2], t.accent[3])
    name:SetPoint("LEFT", 44, 0)
    name:SetText(t.name)
    b.key, b.edge = t.key, edge
    b:SetScript("OnClick", function(self)
      cdb.theme = self.key
      for _, other in ipairs(themeButtons) do
        other.edge:SetColorTexture(1, 1, 1, other.key == cdb.theme and 0.7 or 0.1)
      end
      reload:Show()
    end)
    edge:SetColorTexture(1, 1, 1, t.key == (cdb.theme or "inim") and 0.7 or 0.1)
    themeButtons[#themeButtons + 1] = b
  end
  y = y + math.ceil(#THEMES / 3) * 40 + 4
  y = Choice(c, y, L("sTabs"), { { "inside", L("sTabsIn") }, { "below", L("sTabsBelow") } }, "tabStyle",
    function() reload:Show() end)
  reload = ReloadButton(c, y)
  y = y + 30
  y = Section(c, y + 4, L("sWindow"))
  y = Slider(c, y, L("sFont"), 10, 20, 1, "fontSize", tostring, function()
    W.ApplyFonts(); if frame then Layout() end; W.RefreshLangs()
  end)
  y = Slider(c, y, L("sChatFont"), 10, 24, 1, "chatSize", tostring, function()
    W.ApplyFonts(); W.RefreshLog()
  end)
  y = Slider(c, y, L("sAlpha"), 40, 100, 5, "alpha", function(v) return v .. "%" end, ApplyAlpha)
  return y
end

PAGES.lang = function(c)
  local y = Section(c, 10, L("sLang"))
  local uiLabel = Label(c, "InimWhisperFontSmall", 0.78, 0.81, 0.86)
  uiLabel:SetPoint("TOPLEFT", 16, -y)
  uiLabel:SetText(L("sUi"))
  local db = IW.DB()
  local choices = { { "auto", L("sUiAuto") }, { "tr", "Türkçe" }, { "en", "English" } }
  local buttons, reload = {}, nil
  local function Paint()
    for _, b in ipairs(buttons) do
      local on = (cdb.uiLang or "auto") == b.code
      b.bg:SetColorTexture(on and ACCENT[1] or 1, on and ACCENT[2] or 1, on and ACCENT[3] or 1, on and 0.85 or 0.06)
      b.text:SetTextColor(on and 0.05 or 0.85, on and 0.07 or 0.87, on and 0.1 or 0.9)
    end
  end
  local x = 140
  for _, ch in ipairs(choices) do
    local b = LangButton(c)
    b.code = ch[1]
    b.text:SetText(ch[2])
    b:SetWidth(70)
    b:SetPoint("TOPLEFT", x, -y + 2)
    x = x + 74
    b:SetScript("OnClick", function(self)
      cdb.uiLang = self.code
      if db then
        local locale = GetLocale and GetLocale() or "enUS"
        db.lang = self.code == "auto" and (locale == "trTR" and "tr" or "en") or self.code
      end
      Paint()
      reload:Show()
    end)
    buttons[#buttons + 1] = b
  end
  Paint()
  y = y + 28
  reload = ReloadButton(c, y)
  y = y + 30
  local favLabel = Label(c, "InimWhisperFontSmall", 0.78, 0.81, 0.86)
  favLabel:SetPoint("TOPLEFT", 16, -y)
  favLabel:SetText(L("sFavs"))
  y = y + 20
  local favButtons = {}
  local function PaintFavs()
    for _, b in ipairs(favButtons) do
      local on = false
      for _, code in ipairs(cdb.favs) do if code == b.code then on = true end end
      b.check:SetShown(on)
    end
  end
  for i, l in ipairs(LANGS) do
    local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
    local b = CreateFrame("Button", nil, c)
    b:SetSize(120, 18)
    b:SetPoint("TOPLEFT", 16 + col * 124, -y - row * 20)
    local box = Tex(b, "ARTWORK", 1, 1, 1, 0.1)
    box:SetSize(12, 12)
    box:SetPoint("LEFT")
    b.check = b:CreateTexture(nil, "OVERLAY")
    b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    b.check:SetSize(18, 18)
    b.check:SetPoint("CENTER", box, "CENTER", 1, 0)
    b.check:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local text = Label(b, "InimWhisperFontTiny", 0.85, 0.87, 0.9)
    text:SetPoint("LEFT", box, "RIGHT", 6, 0)
    text:SetText(LangLabel(l[1]) .. " " .. LangName(l[1]))
    b.code = l[1]
    b:SetScript("OnClick", function(self)
      for j, code in ipairs(cdb.favs) do
        if code == self.code then table.remove(cdb.favs, j); PaintFavs(); W.RefreshLangs(); return end
      end
      if #cdb.favs < 10 then table.insert(cdb.favs, self.code) end
      PaintFavs()
      W.RefreshLangs()
    end)
    favButtons[#favButtons + 1] = b
  end
  PaintFavs()
  return y + math.ceil(#LANGS / 3) * 20 + 6
end

PAGES.box = function(c)
  local y = Section(c, 10, L("sBox"))
  y = Slider(c, y, L("sBoxWidth"), 200, 600, 10, "boxWidth", tostring, function() W.ReportPosition(true) end)
  y = Slider(c, y, L("sBoxText"), 80, 160, 10, "boxText", function(v) return v .. "%" end,
    function() W.ReportPosition(true) end)
  return Note(c, y, L("sBoxNote"))
end

PAGES.notify = function(c)
  local y = Section(c, 10, L("sNotify"))
  y = Toggle(c, y, L("sLauncher"), "launcherShown", function(on) W.ShowLauncher(on) end)
  local iconLabel = Label(c, "InimWhisperFontSmall", 0.78, 0.81, 0.86)
  iconLabel:SetPoint("TOPLEFT", 16, -y)
  iconLabel:SetText(L("sIcon"))
  y = y + 20
  local iconButtons = {}
  local function PaintIcons()
    for _, b in ipairs(iconButtons) do
      local on = (cdb.launcherIcon or "logo") == b.code
      b.edge:SetColorTexture(on and ACCENT[1] or 1, on and ACCENT[2] or 1, on and ACCENT[3] or 1, on and 0.95 or 0.08)
      b.name:SetTextColor(on and ACCENT[1] or 0.6, on and ACCENT[2] or 0.64, on and ACCENT[3] or 0.7)
    end
  end
  for i, d in ipairs(LAUNCHER_ICONS) do
    local b = CreateFrame("Button", nil, c)
    b:SetSize(64, 66)
    b:SetPoint("TOPLEFT", 16 + (i - 1) * 68, -y)
    b.code = d[1]
    b.edge = Round(b, "BACKGROUND", 8, -1)
    local inner = CreateFrame("Frame", nil, b)
    inner:SetPoint("TOPLEFT", 1, -1); inner:SetPoint("BOTTOMRIGHT", -1, 1)
    Round(inner, "BACKGROUND", 7):SetColorTexture(TH.bg[1] + 0.04, TH.bg[2] + 0.045, TH.bg[3] + 0.055, 1)
    Round(b, "HIGHLIGHT", 8):SetColorTexture(1, 1, 1, 0.06)
    local holder = CreateFrame("Frame", nil, b)
    holder:SetSize(40, 40)
    holder:SetPoint("TOP", 0, -4)
    LauncherArt(holder, d[1], 36)
    b.name = Label(b, "InimWhisperFontTiny")
    b.name:SetPoint("BOTTOM", 0, 5)
    b.name:SetJustifyH("CENTER")
    b.name:SetText(L(d[2]))
    b:SetScript("OnClick", function(self)
      cdb.launcherIcon = self.code
      PaintIcons()
      W.LauncherLook()
    end)
    iconButtons[#iconButtons + 1] = b
  end
  PaintIcons()
  y = y + 74
  y = Toggle(c, y, L("sPulse"), "pulse", function() W.RefreshLauncher() end)
  y = Toggle(c, y, L("sToast"), "toast")
  y = Toggle(c, y, L("sSound"), "sound")
  y = Choice(c, y + 2, L("sNotifyFrom"), { { "all", L("sFromAll") }, { "known", L("sFromKnown") } }, "notifyFrom")
  y = Toggle(c, y, L("sQuietCombat"), "quietCombat")
  y = Toggle(c, y, L("sQuietInstance"), "quietInstance")
  y = TextSetting(c, y + 4, L("sKeywords"), "keywords", 200)
  return Toggle(c, y, L("sKeywordSound"), "keywordSound")
end

PAGES.chat = function(c)
  local y = Section(c, 10, L("sChat"))
  y = Toggle(c, y, L("sOpenOnWhisper"), "openOnWhisper")
  y = Toggle(c, y, L("sMergeBNet"), "mergeBNet")
  y = Toggle(c, y, L("sHideChat"), "hideChat")
  y = Toggle(c, y, L("sRecordGroups"), "recordGroups", function() W.Refresh() end)
  y = Toggle(c, y, L("sRecordChannels"), "recordChannels", function() W.Refresh() end)
  y = Slider(c, y + 4, L("sKeep"), 50, 500, 50, "keep", tostring, function() end)
  return Toggle(c, y + 4, L("sShare"), "share")
end

PAGES.replies = function(c)
  local y = Section(c, 10, L("catReplies"))
  y = TextSetting(c, y, L("sQuick"), "quick", 400)
  return TextSetting(c, y, L("sTemplates"), "templates", 600)
end

PAGES.features = function(c)
  local y = Section(c, 10, L("catFeatures"))
  y = Note(c, y, L("sFeaturesIntro"))
  y = Toggle(c, y, L("sPins"), "featPins", function() W.ShowSavedButton(); W.Refresh() end)
  y = Toggle(c, y, L("sTags"), "featTags", function() W.ShowSavedButton(); W.Refresh() end)
  y = TextSetting(c, y + 2, L("sCustomTags"), "customTags", 300)
  y = Note(c, y, L("sCustomTagsNote"))
  y = Section(c, y + 6, L("sAppFeatures"))
  return Note(c, y, L("sAppFeaturesNote"))
end

PAGES.block = function(c)
  local y = Section(c, 10, L("sBlock"))
  local adb = IW.DB and IW.DB()
  if adb and adb.presets then
    for _, row in ipairs({ { "sellers", "sSellers" }, { "gold", "sGold" }, { "recruit", "sRecruit" },
        { "repeats", "sRepeats" } }) do
      y = Toggle(c, y, L(row[2]), { get = function() return adb.presets[row[1]] end,
        set = function(v) adb.presets[row[1]] = v end })
    end
  end
  local bl = CreateFrame("Button", nil, c)
  bl:SetPoint("TOPLEFT", 16, -y)
  bl:SetSize(300, 22)
  Round(bl, "BACKGROUND", 6):SetColorTexture(C(TH.input))
  Round(bl, "HIGHLIGHT", 6):SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.15)
  bl.text = Label(bl, "InimWhisperFontSmall")
  bl.text:SetPoint("LEFT", 10, 0)
  local F = InimWhisperFilter
  local function BlockLabel()
    local n = F and F.BlockList and #F.BlockList() or 0
    bl.text:SetText(L("sBlockedList", n))
  end
  BlockLabel()
  bl:SetScript("OnShow", BlockLabel)
  bl:SetScript("OnClick", function(self)
    local items = {}
    for _, e in ipairs(F and F.BlockList and F.BlockList() or {}) do
      items[#items + 1] = { Plain(e.name), function() W.SetBlocked(e.name, false); BlockLabel() end }
    end
    if #items == 0 then items[1] = { L("noneBlocked"), function() end } end
    Menu(self, items)
  end)
  return y + 30
end

local PAGE_ORDER = {
  { "look", "catLook" }, { "lang", "catLang" }, { "box", "catBox" }, { "notify", "catNotify" },
  { "chat", "catChat" }, { "replies", "catReplies" }, { "features", "catFeatures" }, { "block", "catBlock" },
}
W.SETTINGS_PAGES = PAGE_ORDER

local function SelectPage(id)
  local p = ui.settings
  if not p then return end
  if not p.pages[id] then id = "look" end
  p.page = id
  cdb.settingsPage = id
  for key, scroll in pairs(p.pages) do scroll:SetShown(key == id) end
  for _, b in ipairs(p.navButtons) do
    local on = b.id == id
    b.bg:SetColorTexture(on and ACCENT[1] or 1, on and ACCENT[2] or 1, on and ACCENT[3] or 1, on and 0.18 or 0)
    b.text:SetTextColor(on and ACCENT[1] or 0.8, on and ACCENT[2] or 0.83, on and ACCENT[3] or 0.88)
  end
end

-- The settings: their own window, one page per category.
local function BuildSettings()
  local p = CreateFrame("Frame", "InimWhisperSettingsFrame", UIParent)
  p:SetSize(620, 500)
  p:SetFrameStrata("DIALOG")
  p:SetToplevel(true)
  p:SetClampedToScreen(true)
  p:SetMovable(true)
  p:EnableMouse(true)
  local sp = cdb.settingsPoint
  if type(sp) == "table" and sp[1] then
    p:SetPoint(sp[1], UIParent, sp[2], sp[3], sp[4])
  else
    p:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  end
  if UISpecialFrames then table.insert(UISpecialFrames, "InimWhisperSettingsFrame") end
  local shadow = p:CreateTexture(nil, "BACKGROUND", nil, -8)
  shadow:SetTexture(MEDIA .. "shadow")
  shadow:SetPoint("TOPLEFT", -18, 18)
  shadow:SetPoint("BOTTOMRIGHT", 18, -18)
  shadow:SetVertexColor(0, 0, 0, 0.85)
  Tex(p, "BACKGROUND", TH.bg[1], TH.bg[2], TH.bg[3], 0.98):SetAllPoints()
  Border(p, 1, 1, 1, 0.1)

  local bar = CreateFrame("Frame", nil, p)
  bar:SetPoint("TOPLEFT", 1, -1); bar:SetPoint("TOPRIGHT", -1, -1)
  bar:SetHeight(TITLE_HEIGHT - 1)
  Tex(bar, "ARTWORK", C(TH.chrome)):SetAllPoints()
  bar:EnableMouse(true)
  bar:RegisterForDrag("LeftButton")
  bar:SetScript("OnDragStart", function() p:StartMoving() end)
  bar:SetScript("OnDragStop", function() p:StopMovingOrSizing(); SavePoint(p, "settingsPoint") end)
  local logo = bar:CreateTexture(nil, "OVERLAY")
  logo:SetTexture("Interface\\AddOns\\InimWhisper\\logo")
  logo:SetSize(18, 18)
  logo:SetPoint("LEFT", 7, 0)
  local title = Label(bar, "InimWhisperFontName", ACCENT[1], ACCENT[2], ACCENT[3])
  title:SetPoint("LEFT", logo, "RIGHT", 7, 0)
  title:SetText("InimWhisper · " .. L("settings"))
  local close = IconButton(bar, MEDIA .. "close", 14, L("close"))
  close:SetPoint("RIGHT", -10, 0)
  close:SetScript("OnClick", function() p:Hide() end)

  local nav = CreateFrame("Frame", nil, p)
  nav:SetPoint("TOPLEFT", 1, -TITLE_HEIGHT)
  nav:SetPoint("BOTTOMLEFT", 1, 1)
  nav:SetWidth(150)
  Tex(nav, "BACKGROUND", C(TH.panel)):SetAllPoints()
  local line = Tex(p, "BORDER", 1, 1, 1, 0.07)
  line:SetPoint("TOPLEFT", nav, "TOPRIGHT")
  line:SetPoint("BOTTOMLEFT", nav, "BOTTOMRIGHT")
  line:SetWidth(1)

  local host = CreateFrame("Frame", nil, p)
  host:SetPoint("TOPLEFT", nav, "TOPRIGHT", 1, -6)
  host:SetPoint("BOTTOMRIGHT", -1, 6)

  p.pages, p.navButtons = {}, {}
  for i, entry in ipairs(PAGE_ORDER) do
    local id = entry[1]
    local b = CreateFrame("Button", nil, nav)
    b:SetHeight(26)
    b:SetPoint("TOPLEFT", 8, -10 - (i - 1) * 30)
    b:SetPoint("TOPRIGHT", -8, -10 - (i - 1) * 30)
    b.bg = Round(b, "BACKGROUND", 6)
    Round(b, "HIGHLIGHT", 6):SetColorTexture(1, 1, 1, 0.06)
    b.text = Label(b, "InimWhisperFontSmall")
    b.text:SetPoint("LEFT", 10, 0)
    b.text:SetText(L(entry[2]))
    b.id = id
    b:SetScript("OnClick", function(self) SelectPage(self.id) end)
    p.navButtons[i] = b

    local scroll = CreateFrame("ScrollFrame", nil, host)
    scroll:SetAllPoints()
    local c = CreateFrame("Frame", nil, scroll)
    c:SetSize(440, 600)
    scroll:SetScrollChild(c)
    scroll:SetScript("OnSizeChanged", function(_, w) c:SetWidth(N(w)) end)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
      local max = math.max(0, N(c:GetHeight()) - N(self:GetHeight()))
      self:SetVerticalScroll(math.min(max, math.max(0, N(self:GetVerticalScroll()) - delta * 40)))
    end)
    c:SetHeight(PAGES[id](c) + 30)
    scroll:Hide()
    p.pages[id] = scroll
  end
  local footer = Label(nav, "InimWhisperFontTiny", 0.5, 0.54, 0.6)
  footer:SetPoint("BOTTOMLEFT", 10, 10)
  footer:SetPoint("RIGHT", -10, 0)
  footer:SetJustifyH("LEFT")
  footer:SetWordWrap(true)
  footer:SetText(L("sFooter"))
  p:SetScript("OnHide", function()
    if ui.gear then ui.gear.active = nil; ui.gear.icon:SetVertexColor(0.62, 0.66, 0.74) end
  end)
  p:SetScript("OnShow", function()
    if ui.gear then ui.gear.active = true; ui.gear.icon:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3]) end
  end)
  p:Hide()
  ui.settings = p
  SelectPage(cdb.settingsPage or "look")
end

-- Type into the search box (the /iw find command and the screenshots use it).
function W.Search(text)
  if ui.search then ui.search:SetText(text or "") end
end

-- Open the quick replies / templates menu.
function W.OpenQuick()
  local q = ui.quick
  if q and q:GetScript("OnClick") then q:GetScript("OnClick")(q) end
end

function W.ScrollSettings(v)
  local p = ui.settings
  if p and p.page and p.pages[p.page] then p.pages[p.page]:SetVerticalScroll(v) end
end

-- page: open that category ("look", "features"...); without it, open or close.
function W.ToggleSettings(page)
  if not cdb then return end
  if not ui.settings then BuildSettings() end
  if page then
    SelectPage(page)
    ui.settings:Show()
  elseif ui.settings:IsShown() then
    ui.settings:Hide()
  else
    ui.settings:Show()
  end
end

function W.SettingsPage()
  return ui.settings and ui.settings:IsShown() and ui.settings.page or nil
end

------------------------------------------------------------------------
-- The Saved panel: pinned and tagged messages from every conversation
------------------------------------------------------------------------

local function SavedRowMenu(row)
  local e = row.entry
  if not (e and cdb.marks[e.id]) then return end
  local items = {}
  if cdb.convs[e.k] then
    items[#items + 1] = { L("openConv"), function() W.OpenSaved(e.id) end }
  end
  items[#items + 1] = { L("copyText"), function() W.Copy(e.x) end }
  if PinsOn() then
    items[#items + 1] = { e.pin and L("unpinMsg") or L("pinMsg"), function() W.SavedPin(e.id) end }
  end
  if TagsOn() then
    items[#items + 1] = { L("tagMsg"), function()
      TagMenu(row, function(tag) return e.tags and e.tags[tag] end, function(tag) W.SavedTag(e.id, tag) end)
    end }
  end
  items[#items + 1] = { L("removeSaved"), function() W.Unsave(e.id) end }
  Menu(row, items)
end

function W.OpenSaved(id)
  local e = cdb.marks and cdb.marks[id]
  if not (e and cdb.convs[e.k]) then return false end
  if ui.saved then ui.saved:Hide() end
  W.Select(e.k)
  return true
end

local function SavedRow(p, i)
  local r = p.rows[i]
  if r then return r end
  r = CreateFrame("Button", nil, p.content)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  r.bg = Round(r, "BACKGROUND", 8)
  r.bg:SetColorTexture(C(TH.bin))
  Round(r, "HIGHLIGHT", 8):SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.08)
  r.head = Label(r, "InimWhisperFontTiny", 0.6, 0.64, 0.7)
  r.head:SetPoint("TOPLEFT", 10, -6)
  r.head:SetPoint("RIGHT", -10, 0)
  r.head:SetJustifyH("LEFT")
  r.head:SetWordWrap(false)
  r.text = Label(r, "InimWhisperFontChat")
  r.text:SetPoint("TOPLEFT", 10, -22)
  r.text:SetPoint("RIGHT", -10, 0)
  r.text:SetJustifyH("LEFT")
  r.text:SetWordWrap(true)
  r:SetScript("OnClick", function(self, button)
    if button == "RightButton" then SavedRowMenu(self)
    elseif self.entry then W.OpenSaved(self.entry.id) end
  end)
  p.rows[i] = r
  return r
end

local function SavedChip(p, i)
  local b = p.chips[i]
  if b then return b end
  b = CreateFrame("Button", nil, p)
  b:SetHeight(20)
  b.bg = Round(b, "BACKGROUND", 10)
  Round(b, "HIGHLIGHT", 10):SetColorTexture(1, 1, 1, 0.08)
  b.text = Label(b, "InimWhisperFontSmall")
  b.text:SetPoint("CENTER")
  b:SetScript("OnClick", function(self)
    ui.savedFilter = self.code
    W.RefreshSaved()
  end)
  p.chips[i] = b
  return b
end

local function BuildSaved()
  local p = CreateFrame("Frame", nil, frame)
  p:SetPoint("TOPLEFT", ui.list, "TOPRIGHT", 1, 0)
  p:SetPoint("BOTTOMRIGHT", -1, 1)
  p:SetFrameLevel(N(frame:GetFrameLevel()) + 20)
  p:EnableMouse(true)
  Tex(p, "BACKGROUND", TH.bg[1] + 0.005, TH.bg[2] + 0.007, TH.bg[3] + 0.009, 1):SetAllPoints()
  local head = Label(p, "InimWhisperFontName", ACCENT[1], ACCENT[2], ACCENT[3])
  head:SetPoint("TOPLEFT", 16, -12)
  head:SetText(L("saved"))
  local close = IconButton(p, MEDIA .. "close", 12, L("close"))
  close:SetPoint("TOPRIGHT", -14, -14)
  close:SetScript("OnClick", function() p:Hide() end)
  local scroll = CreateFrame("ScrollFrame", nil, p)
  scroll:SetPoint("TOPLEFT", 0, -66)
  scroll:SetPoint("BOTTOMRIGHT", 0, 6)
  local c = CreateFrame("Frame", nil, scroll)
  c:SetSize(380, 400)
  scroll:SetScrollChild(c)
  scroll:SetScript("OnSizeChanged", function(_, w) c:SetWidth(N(w)) end)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(self, delta)
    local max = math.max(0, N(c:GetHeight()) - N(self:GetHeight()))
    self:SetVerticalScroll(math.min(max, math.max(0, N(self:GetVerticalScroll()) - delta * 40)))
  end)
  p.empty = Label(p, "InimWhisperFontSmall", 0.55, 0.59, 0.65)
  p.empty:SetPoint("TOPLEFT", 20, -80)
  p.empty:SetPoint("RIGHT", -20, 0)
  p.empty:SetJustifyH("LEFT")
  p.empty:SetWordWrap(true)
  p.scroll, p.content, p.rows, p.chips = scroll, c, {}, {}
  p:SetScript("OnShow", function() W.RefreshSaved() end)
  p:Hide()
  ui.saved = p
end

function W.RefreshSaved()
  local p = ui.saved
  if not (p and p:IsShown()) then return end
  -- filters: all, pinned, then every tag in use
  local chips = { { "all", L("savedAll") } }
  if PinsOn() then chips[#chips + 1] = { "pin", L("savedPinned") } end
  if TagsOn() then
    local used = {}
    for _, e in pairs(cdb.marks or {}) do
      for tag in pairs(e.tags or {}) do used[tag] = true end
    end
    for _, t in ipairs(W.Tags()) do
      if used[t.id] then chips[#chips + 1] = { t.id, "|cff" .. t.color .. Plain(t.name) .. "|r" } end
    end
  end
  local valid = false
  for _, ch in ipairs(chips) do if ch[1] == ui.savedFilter then valid = true end end
  if not valid then ui.savedFilter = "all" end
  local width = N(p:GetWidth())
  if width < 200 then width = 460 end
  local x, row = 16, 0
  for i, ch in ipairs(chips) do
    local b = SavedChip(p, i)
    b.code = ch[1]
    b.text:SetText(ch[2])
    local w = math.max(56, math.ceil(N(b.text:GetStringWidth())) + 22)
    if x + w > width - 12 and x > 16 then x, row = 16, row + 1 end
    b:SetWidth(w)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", x, -38 - row * 24)
    local on = ch[1] == ui.savedFilter
    b.bg:SetColorTexture(on and ACCENT[1] or 1, on and ACCENT[2] or 1, on and ACCENT[3] or 1, on and 0.3 or 0.06)
    b:Show()
    x = x + w + 4
  end
  for i = #chips + 1, #p.chips do p.chips[i]:Hide() end
  p.scroll:ClearAllPoints()
  p.scroll:SetPoint("TOPLEFT", 0, -66 - row * 24)
  p.scroll:SetPoint("BOTTOMRIGHT", 0, 6)

  local list = W.Saved(ui.savedFilter)
  local cw = N(p.scroll:GetWidth())
  if cw < 200 then cw = width end
  p.content:SetWidth(cw)
  local y = 4
  for i, e in ipairs(list) do
    if i > 150 then break end
    local r = SavedRow(p, i)
    r.entry = e
    local who = e.o and L("you") or (e.s and ("|cff" .. ClassColor(e.c) .. Plain(e.s) .. "|r")) or ""
    local where = (e.kind and e.n and e.n ~= e.s) and ("  ·  " .. Plain(e.n)) or ""
    local head = ((e.pin and PinsOn()) and (PIN_ICON .. " ") or "") .. who .. where .. "  ·  "
      .. date("%d.%m.%Y %H:%M", e.t or 0)
    local tags = W.TagText(e)
    if tags ~= "" then head = head .. "   " .. tags end
    r.head:SetText(head)
    r.text:SetWidth(cw - 52)
    r.text:SetText(Plain(e.x))
    local h = math.ceil(N(r.text:GetStringHeight()))
    if h < 12 then h = 14 * math.max(1, math.ceil(#(e.x or "") / 70)) end
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", p.content, "TOPLEFT", 12, -y)
    r:SetPoint("TOPRIGHT", p.content, "TOPRIGHT", -12, -y)
    r:SetHeight(h + 30)
    r:Show()
    y = y + h + 36
  end
  for i = math.min(#list, 150) + 1, #p.rows do p.rows[i]:Hide() end
  p.content:SetHeight(y + 10)
  p.empty:SetShown(#list == 0)
  p.empty:SetText(L("savedEmpty"))
end

function W.ToggleSaved()
  if not frame then return end
  if not ui.saved then BuildSaved() end
  ui.saved:SetShown(not ui.saved:IsShown())
end

function W.ShowSavedButton()
  if ui.savedBtn then ui.savedBtn:SetShown(PinsOn() or TagsOn()) end
  if ui.saved and not (PinsOn() or TagsOn()) then ui.saved:Hide() end
  if W.RefreshSaved then W.RefreshSaved() end
end

------------------------------------------------------------------------
-- Building the window
------------------------------------------------------------------------

local function BuildWindow()
  W.ApplyFonts()
  local f = CreateFrame("Frame", "InimWhisperWindowFrame", UIParent)
  frame = f
  f:SetSize(cdb.size[1], cdb.size[2])
  f:SetFrameStrata("HIGH")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:SetResizable(true)
  if f.SetResizeBounds then
    f:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
  elseif f.SetMinResize then
    f:SetMinResize(MIN_W, MIN_H)
    f:SetMaxResize(MAX_W, MAX_H)
  end
  f:EnableMouse(true)
  local p = cdb.point
  f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  f:Hide()
  if UISpecialFrames then table.insert(UISpecialFrames, "InimWhisperWindowFrame") end

  local shadow = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  shadow:SetTexture(MEDIA .. "shadow")
  shadow:SetPoint("TOPLEFT", -18, 18)
  shadow:SetPoint("BOTTOMRIGHT", 18, -18)
  shadow:SetVertexColor(0, 0, 0, 0.85)
  ui.bg = Tex(f, "BACKGROUND", C(TH.bg))
  ui.bg:SetAllPoints()
  ApplyAlpha()
  Border(f, 1, 1, 1, 0.09)

  -- title bar
  local bar = CreateFrame("Frame", nil, f)
  bar:SetPoint("TOPLEFT", 1, -1); bar:SetPoint("TOPRIGHT", -1, -1)
  bar:SetHeight(TITLE_HEIGHT - 1)
  Tex(bar, "ARTWORK", C(TH.chrome)):SetAllPoints()
  local barLine = Tex(bar, "ARTWORK", 1, 1, 1, 0.06)
  barLine:SetPoint("BOTTOMLEFT"); barLine:SetPoint("BOTTOMRIGHT"); barLine:SetHeight(1)
  bar:EnableMouse(true)
  bar:RegisterForDrag("LeftButton")
  bar:SetScript("OnDragStart", function() f:StartMoving() end)
  bar:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    SavePoint(f, "point")
    W.ReportPosition()
  end)
  local logo = bar:CreateTexture(nil, "OVERLAY")
  logo:SetTexture("Interface\\AddOns\\InimWhisper\\logo")
  logo:SetSize(20, 20)
  logo:SetPoint("LEFT", 6, 0)
  local title = Label(bar, "InimWhisperFontName", ACCENT[1], ACCENT[2], ACCENT[3])
  title:SetPoint("LEFT", logo, "RIGHT", 7, 0)
  title:SetText("InimWhisper")
  local close = IconButton(bar, MEDIA .. "close", 14, L("close"))
  close:SetPoint("RIGHT", -10, 0)
  close:SetScript("OnClick", function() W.Hide() end)
  ui.gear = IconButton(bar, MEDIA .. "settings", 16, L("settings"))
  ui.gear:SetPoint("RIGHT", close, "LEFT", -12, 0)
  ui.gear:SetScript("OnClick", function() W.ToggleSettings() end)
  local readAll = IconButton(bar, MEDIA .. "mark_read", 17, L("markRead"))
  readAll:SetPoint("RIGHT", ui.gear, "LEFT", -12, 0)
  readAll:SetScript("OnClick", function()
    for _, c in pairs(cdb.convs) do c.unread = 0 end
    W.Refresh()
  end)
  local newChat = IconButton(bar, MEDIA .. "new_whisper", 17, L("newChat"))
  newChat:SetPoint("RIGHT", readAll, "LEFT", -12, 0)
  newChat:SetScript("OnClick", function()
    if ui.settings then ui.settings:Hide() end
    W.SetTab("w")
    if ui.search then ui.search:SetFocus() end
  end)
  ui.savedBtn = IconButton(bar, MEDIA .. "pinned", 16, L("saved"))
  ui.savedBtn:SetPoint("RIGHT", newChat, "LEFT", -12, 0)
  ui.savedBtn:SetScript("OnClick", function() W.ToggleSaved() end)
  ui.savedBtn:SetShown(W.PinsOn() or W.TagsOn())
  -- the app's translation engine: the app shows which one is in use in its
  -- translation box; the addon can only ask for a change, not see the list
  local engine = CreateFrame("Button", nil, bar)
  engine.text = Label(engine, "InimWhisperFontSmall", 0.62, 0.66, 0.74)
  engine.text:SetPoint("CENTER")
  engine.text:SetText(L("engineBtn"))
  engine:SetSize((tonumber(engine.text:GetStringWidth()) or 40) + 12, 20)
  engine:SetPoint("RIGHT", ui.savedBtn, "LEFT", -12, 0)
  Round(engine, "HIGHLIGHT", 5):SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.15)
  Tooltip(engine, L("engineTip"))
  engine:SetScript("OnClick", function(self)
    local pick = function(spec) return function() if IW.ChooseEngine then IW.ChooseEngine(spec) end end end
    Menu(self, {
      { L("engineNext"), pick("next") },
      { "Google", pick("google") },
      { "Gemini · flash-lite", pick("gemini gemini-flash-lite-latest") },
      { "Gemini · flash", pick("gemini gemini-flash-latest") },
      { "Groq · llama-3.3-70b", pick("groq llama-3.3-70b-versatile") },
      { "OpenRouter · free", pick("openrouter openrouter/free") },
      { "Cerebras", pick("cerebras") },
      { "Mistral", pick("mistral") },
      { "DeepL", pick("deepl") },
      { "Claude", pick("claude") },
      { "MyMemory", pick("mymemory") },
    })
  end)
  local keys = Label(bar, "InimWhisperFontTiny", 0.5, 0.54, 0.6)
  keys:SetPoint("RIGHT", engine, "LEFT", -14, 0)
  keys:SetText(L("keys"))

  -- conversation list
  local list = CreateFrame("Frame", nil, f)
  list:SetPoint("TOPLEFT", 1, -TITLE_HEIGHT)
  list:SetPoint("BOTTOMLEFT", 1, 1)
  list:SetWidth(LIST_WIDTH)
  Tex(list, "BACKGROUND", C(TH.panel)):SetAllPoints()
  ui.list = list
  local divider = Tex(f, "BORDER", 1, 1, 1, 0.07)
  divider:SetPoint("TOPLEFT", list, "TOPRIGHT")
  divider:SetPoint("BOTTOMLEFT", list, "BOTTOMRIGHT")
  divider:SetWidth(1)

  local search = CreateFrame("EditBox", nil, list)
  ui.search = search
  search:SetPoint("TOPLEFT", 10, -7)
  search:SetPoint("TOPRIGHT", -10, -7)
  search:SetHeight(22)
  search:SetFontObject(InimWhisperFontSmall or ChatFontNormal)
  search:SetTextInsets(10, 8, 0, 0)
  search:SetAutoFocus(false)
  search:SetMaxLetters(40)
  Round(search, "BACKGROUND", 11):SetColorTexture(C(TH.input))
  local searchHint = Label(search, "InimWhisperFontTiny", 0.5, 0.54, 0.6)
  searchHint:SetPoint("LEFT", 11, 0)
  searchHint:SetPoint("RIGHT", -4, 0)
  searchHint:SetWordWrap(false)
  searchHint:SetText(L("search"))
  local function SearchHint() searchHint:SetShown(search:GetText() == "" and not search:HasFocus()) end
  search:SetScript("OnEditFocusGained", SearchHint)
  search:SetScript("OnEditFocusLost", SearchHint)
  search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
  search:SetScript("OnTextChanged", function(self)
    ui.filter = Trim(self:GetText())
    ui.offset = 0
    SearchHint()
    W.RefreshList()
  end)
  search:SetScript("OnEnterPressed", function(self)
    local text = Trim(self:GetText())
    local found = W.Sorted(text)[1]
    if not found and text ~= "" and not text:find("[%s%d%p]") then
      local name = text:sub(1, 1):upper() .. text:sub(2)
      found = W.Conversation(name, false, name)
      cdb.counter = (cdb.counter or 0) + 1
      found.order = cdb.counter
    end
    self:SetText("")
    self:ClearFocus()
    if found then
      W.Select(found.key)
      if ui.box then ui.box:SetFocus() end
    end
  end)
  ui.search = search

  ui.rows = {}
  ui.offset = 0
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta)
    ui.offset = math.max(0, (ui.offset or 0) - delta)
    W.RefreshList()
  end)
  ui.tabs = {}
  local tabWidth = LIST_WIDTH / #TABS
  if not TabsInside() then
    local x = 14
    for i, def in ipairs(TABS) do
      local t = BottomTab(f, def)
      t:SetPoint("TOPLEFT", f, "BOTTOMLEFT", x, -3)
      x = x + N(t:GetWidth()) + 4
      ui.tabs[i] = t
    end
  end
  for i, def in ipairs(TabsInside() and TABS or {}) do
    local t = CreateFrame("Button", nil, list)
    t:SetSize(tabWidth, TAB_HEIGHT)
    t:SetPoint("BOTTOMLEFT", (i - 1) * tabWidth, 0)
    t.kind, t.label = def[1], def[2]
    t.bg = Tex(t, "BACKGROUND", ACCENT[1], ACCENT[2], ACCENT[3], 0.08)
    t.bg:SetAllPoints()
    t.line = Tex(t, "ARTWORK", ACCENT[1], ACCENT[2], ACCENT[3], 1)
    t.line:SetPoint("TOPLEFT"); t.line:SetPoint("TOPRIGHT"); t.line:SetHeight(2)
    Tex(t, "HIGHLIGHT", 1, 1, 1, 0.05):SetAllPoints()
    t.text = Label(t, "InimWhisperFontSmall")
    t.text:SetPoint("CENTER")
    t:SetScript("OnClick", function(self) W.SetTab(self.kind) end)
    ui.tabs[i] = t
  end
  local tabLine = Tex(list, "BORDER", 1, 1, 1, TabsInside() and 0.07 or 0)
  tabLine:SetHeight(1)
  tabLine:SetPoint("BOTTOMLEFT", 0, TAB_HEIGHT)
  tabLine:SetPoint("BOTTOMRIGHT", 0, TAB_HEIGHT)

  ui.listEmpty = Label(list, "InimWhisperFontSmall", 0.5, 0.54, 0.6)
  ui.listEmpty:SetPoint("TOPLEFT", 12, -SEARCH_HEIGHT - 8)
  ui.listEmpty:SetPoint("RIGHT", -12, 0)
  ui.listEmpty:SetText(L("empty"))
  ui.listEmpty:SetWordWrap(true)

  -- the open conversation
  local left = LIST_WIDTH + 1
  ui.headerIcon = f:CreateTexture(nil, "ARTWORK")
  ui.headerIcon:SetSize(32, 32)
  ui.headerIcon:SetPoint("TOPLEFT", left + 16, -TITLE_HEIGHT - 9)
  ui.headerRing = f:CreateTexture(nil, "OVERLAY")
  ui.headerRing:SetTexture(MEDIA .. "ring")
  ui.headerRing:SetSize(39, 39)
  ui.headerRing:SetPoint("CENTER", ui.headerIcon, "CENTER")
  ui.header = Label(f, "InimWhisperFontHeader")
  ui.header:SetPoint("TOPLEFT", ui.headerIcon, "TOPRIGHT", 10, 1)
  local headerButton = CreateFrame("Button", nil, f)
  headerButton:SetPoint("TOPLEFT", ui.headerIcon, "TOPLEFT")
  headerButton:SetPoint("BOTTOMRIGHT", ui.headerIcon, "BOTTOMRIGHT", 260, 0)
  headerButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  headerButton:SetScript("OnClick", function(self) ConvMenu(self, W.Current()) end)
  ui.sub = Label(f, "InimWhisperFontSmall", 0.55, 0.59, 0.66)
  ui.sub:SetPoint("BOTTOMLEFT", ui.headerIcon, "BOTTOMRIGHT", 10, 0)
  ui.sub:SetPoint("RIGHT", -14, 0)
  ui.note = Label(f, "InimWhisperFontSmall", 1, 0.86, 0.45)
  ui.note:SetPoint("TOPRIGHT", -16, -TITLE_HEIGHT - 10)
  ui.note:SetWidth(220)
  ui.note:SetJustifyH("RIGHT")
  ui.note:SetWordWrap(false)
  ui.sub:SetWordWrap(false)
  local headLine = Tex(f, "BORDER", 1, 1, 1, 0.06)
  headLine:SetHeight(1)
  headLine:SetPoint("TOPLEFT", left, -TITLE_HEIGHT - 50)
  headLine:SetPoint("TOPRIGHT", -1, -TITLE_HEIGHT - 50)

  local scroll = CreateFrame("ScrollFrame", nil, f)
  scroll:SetPoint("TOPLEFT", left + 4, -TITLE_HEIGHT - 52)
  scroll:SetPoint("BOTTOMRIGHT", -6, 104)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(360, 10)
  scroll:SetScrollChild(content)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(self, delta)
    local v = N(self:GetVerticalScroll()) - delta * 48
    self:SetVerticalScroll(math.min(ui.scrollMax or 0, math.max(0, v)))
  end)
  ui.scroll, ui.content, ui.bubbles, ui.seps = scroll, content, {}, {}
  ui.logEmpty = Label(f, "InimWhisperFontText", 0.5, 0.54, 0.6)
  ui.logEmpty:SetPoint("TOPLEFT", left + 16, -TITLE_HEIGHT - 16)
  ui.logEmpty:SetPoint("RIGHT", -16, 0)
  ui.logEmpty:SetWordWrap(true)

  -- languages
  -- the composer: languages on top, then the reply box, quick replies and send
  local card = CreateFrame("Frame", nil, f)
  card:SetPoint("BOTTOMLEFT", left + 10, 26)
  card:SetPoint("BOTTOMRIGHT", -10, 26)
  card:SetHeight(72)
  ui.cardEdge = Round(card, "BACKGROUND", 10, -1)
  ui.cardEdge:SetColorTexture(1, 1, 1, 0.07)
  local cardInner = CreateFrame("Frame", nil, card)
  cardInner:SetPoint("TOPLEFT", 1, -1); cardInner:SetPoint("BOTTOMRIGHT", -1, 1)
  Round(cardInner, "BACKGROUND", 9):SetColorTexture(TH.bg[1] + 0.045, TH.bg[2] + 0.05, TH.bg[3] + 0.06, 1)

  ui.langbar = CreateFrame("Frame", nil, card)
  ui.langbar:SetPoint("TOPLEFT", 8, -7)
  ui.langbar:SetPoint("TOPRIGHT", -8, -7)
  ui.langbar:SetHeight(20)

  local send = CreateFrame("Button", nil, card)
  send:SetSize(32, 32)
  send:SetPoint("BOTTOMRIGHT", -6, 6)
  Round(send, "BACKGROUND", 16):SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.95)
  local arrow = send:CreateTexture(nil, "ARTWORK")
  arrow:SetTexture(MEDIA .. "send")
  arrow:SetSize(16, 16)
  arrow:SetPoint("CENTER", 1, 0)
  arrow:SetVertexColor(0.05, 0.07, 0.1)
  Round(send, "HIGHLIGHT", 16):SetColorTexture(1, 1, 1, 0.2)
  Tooltip(send, function() return L("sendTip") end)

  local quick = IconButton(card, MEDIA .. "quick_reply", 18, L("quick"))
  ui.quick = quick
  quick:SetPoint("RIGHT", send, "LEFT", -8, 0)

  local box = CreateFrame("EditBox", nil, card)
  box:SetPoint("BOTTOMLEFT", 4, 6)
  box:SetPoint("RIGHT", quick, "LEFT", -6, 0)
  box:SetHeight(32)
  box:SetFontObject(InimWhisperFontText or ChatFontNormal)
  box:SetTextInsets(8, 8, 0, 0)
  box:SetAutoFocus(false)
  box:SetMaxLetters(600)
  if box.SetAltArrowKeyMode then box:SetAltArrowKeyMode(false) end
  ui.placeholder = Label(box, "InimWhisperFontSmall", 0.5, 0.54, 0.6)
  ui.placeholder:SetPoint("LEFT", 9, 0)
  quick:SetScript("OnClick", function(self)
    local items = {}
    local conv = W.Current()
    if conv and conv.kind then   -- group chats and channels: my templates, sent as written
      for _, t in ipairs(W.Phrases("templates", "templateList")) do
        items[#items + 1] = { "|cff" .. AccentHex() .. Plain(t) .. "|r", function()
          box:SetText(t); box:SetFocus(); box:SetCursorPosition(#t)
          sendAsTyped = true
          Status(L("templateRaw"), "ok")
        end }
      end
    end
    for _, phrase in ipairs(W.Phrases("quick", "quickList")) do
      items[#items + 1] = { Plain(phrase), function()
        box:SetText(phrase); box:SetFocus(); box:SetCursorPosition(#phrase)
      end }
    end
    while #items > 16 do table.remove(items) end
    Menu(self, items, true)
  end)
  -- Up / Down: the messages I sent before
  box:SetScript("OnArrowPressed", function(self, key)
    local hist = cdb.sentHistory
    if not hist or #hist == 0 or (key ~= "UP" and key ~= "DOWN") then return end
    ui.histPos = (ui.histPos or (#hist + 1)) + (key == "UP" and -1 or 1)
    ui.histPos = math.max(1, math.min(#hist + 1, ui.histPos))
    self:SetText(hist[ui.histPos] or "")
  end)
  box:SetScript("OnEnterPressed", function(self) W.Submit(self:GetText()) end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEditFocusGained", function()
    ui.cardEdge:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.45)
    W.RefreshBox()
  end)
  box:SetScript("OnEditFocusLost", function()
    W.SetBoxLost()
    ui.cardEdge:SetColorTexture(1, 1, 1, 0.07)
    W.RefreshBox()
  end)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      if W.HandlePaste(self:GetText()) == nil and Trim(self:GetText()) ~= "" then W.SendTyping() end
    end
    W.RefreshBox()
  end)
  send:SetScript("OnClick", function() W.Submit(box:GetText()) end)
  ui.box = box

  ui.status = Label(f, "InimWhisperFontSmall")
  ui.status:SetPoint("BOTTOMLEFT", left + 14, 8)
  ui.status:SetPoint("RIGHT", -28, 0)
  ui.status:SetWordWrap(false)
  if W.status then Status(W.status.text, W.status.kind) end

  -- resize grip
  local grip = CreateFrame("Button", nil, f)
  grip:SetSize(16, 16)
  grip:SetPoint("BOTTOMRIGHT", -2, 2)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  Tooltip(grip, function() return L("resize") end)
  grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function()
    f:StopMovingOrSizing()
    cdb.size = { math.floor(N(f:GetWidth())), math.floor(N(f:GetHeight())) }
    SavePoint(f, "point")
    Layout()
    W.ReportPosition()
  end)

  f:SetScript("OnSizeChanged", function() Layout() end)
  f:SetScript("OnShow", function()
    cdb.open = true
    LayoutRows()
    W.Refresh()
    W.ReportPosition()
  end)
  f:SetScript("OnHide", function()
    cdb.open = false
    if ui.menu then ui.menu:Hide() end
    if ui.popup then ui.popup:Hide() end
    W.ReportPosition()
    W.RefreshLauncher()
  end)
  LayoutRows()
end

------------------------------------------------------------------------
-- The round InimWhisper button and new-message notices
------------------------------------------------------------------------

function W.LauncherLook()
  local b = ui.launcher
  if not b then return end
  if ui.launcherArt then ui.launcherArt:Hide() end
  ui.launcherArt = LauncherArt(b, cdb.launcherIcon or "logo", 44)
  if ui.launcherBadge then ui.launcherBadge:SetFrameLevel(N(ui.launcherArt:GetFrameLevel()) + 5) end
end

local function BuildLauncher()
  local b = CreateFrame("Button", "InimWhisperLauncher", UIParent)
  ui.launcher = b
  b:SetSize(44, 44)
  b:SetFrameStrata("MEDIUM")
  b:SetClampedToScreen(true)
  b:SetMovable(true)
  local p = cdb.launcher
  b:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  -- glow while there are unread messages
  local glow = b:CreateTexture(nil, "BACKGROUND", nil, -2)
  glow:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  glow:SetBlendMode("ADD")
  glow:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3])
  glow:SetSize(76, 76)
  glow:SetPoint("CENTER")
  glow:Hide()
  b.glow = glow
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetTexture(MEDIA .. "circle")
  hl:SetSize(36, 36)
  hl:SetPoint("CENTER")
  hl:SetVertexColor(1, 1, 1, 0.12)
  b.badge = CreateFrame("Frame", nil, b)
  ui.launcherBadge = b.badge
  b.badge:SetSize(20, 15)
  b.badge:SetPoint("TOPRIGHT", 5, 3)
  Round(b.badge, "BACKGROUND", 7):SetColorTexture(0.92, 0.25, 0.25, 1)
  b.badge.text = Label(b.badge, "InimWhisperFontTiny", 1, 1, 1)
  b.badge.text:SetPoint("CENTER")
  b.badge:Hide()
  b:RegisterForDrag("LeftButton")
  b:SetScript("OnDragStart", function(self) self:StartMoving() end)
  b:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    SavePoint(self, "launcher")
  end)
  b:SetScript("OnClick", function()
    if ui.toast then ui.toast:Hide() end
    W.Toggle()
  end)
  b:SetScript("OnUpdate", function(self)
    if self.pulsing then
      self.glow:SetAlpha(0.25 + 0.75 * math.abs(math.sin((GetTime and GetTime() or 0) * 3)))
    end
  end)
  Tooltip(b, function() return L("launcher") end)
  W.LauncherLook()
end

function W.ShowLauncher(on)
  if on and not ui.launcher then BuildLauncher() end
  if ui.launcher then ui.launcher:SetShown(on and true or false) end
  W.RefreshLauncher()
end

function W.RefreshLauncher()
  local b = ui.launcher
  if not b then return end
  local unread = 0
  for _, conv in pairs(cdb.convs) do
    if not conv.kind then unread = unread + (conv.unread or 0) end
  end
  b.badge:SetShown(unread > 0)
  b.badge.text:SetText(tostring(math.min(unread, 99)))
  b.pulsing = unread > 0 and cdb.pulse and not (frame and frame:IsShown()) or false
  b.glow:SetShown(b.pulsing)
end

local function BuildToast()
  local t = CreateFrame("Button", nil, UIParent)
  t:SetSize(260, 48)
  t:SetFrameStrata("DIALOG")
  t:SetClampedToScreen(true)
  Round(t, "BACKGROUND", 10):SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.55)
  local inner = CreateFrame("Frame", nil, t)
  inner:SetPoint("TOPLEFT", 1, -1); inner:SetPoint("BOTTOMRIGHT", -1, 1)
  Round(inner, "BACKGROUND", 9):SetColorTexture(TH.bg[1], TH.bg[2], TH.bg[3], 0.97)
  -- on the inner frame: a child frame is drawn over its parent, so anything
  -- of t's own would sit under that background
  t.icon = inner:CreateTexture(nil, "ARTWORK")
  t.icon:SetSize(30, 30)
  t.icon:SetPoint("LEFT", 9, 0)
  t.name = Label(inner, "InimWhisperFontName")
  t.name:SetPoint("TOPLEFT", t.icon, "TOPRIGHT", 8, 1)
  t.name:SetPoint("RIGHT", -7, 0)
  t.name:SetWordWrap(false)
  t.text = Label(inner, "InimWhisperFontSmall", 0.78, 0.81, 0.86)
  t.text:SetPoint("BOTTOMLEFT", t.icon, "BOTTOMRIGHT", 8, -1)
  t.text:SetPoint("RIGHT", -7, 0)
  t.text:SetWordWrap(false)
  t:SetScript("OnClick", function(self)
    self:Hide()
    W.Show()
    if self.key and cdb.convs[self.key] then W.Select(self.key) end
  end)
  t:SetScript("OnUpdate", function(self)
    if GetTime and GetTime() > (self.hideAt or 0) then self:Hide() end
  end)
  t:Hide()
  ui.toast = t
end

-- A message came in that I haven't seen yet.
function W.Notify(conv, text, hit, summary)
  if not summary then
    if not hit and cdb.notifyFrom == "known" and not W.Known(conv) then return end
    if W.Busy() then
      missed = missed + 1
      ui.missedConv = conv.key
      return
    end
  end
  if hit then
    if cdb.keywordSound and PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959) end
  elseif cdb.sound and PlaySound then
    pcall(PlaySound, (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081)
  end
  if not cdb.toast or (frame and frame:IsShown()) then return end
  if not ui.toast then BuildToast() end
  local t = ui.toast
  t.key = conv.key
  ClassIcon(t.icon, conv)
  t.name:SetText("|cff" .. NameColor(conv) .. Plain(conv.name) .. "|r")
  t.text:SetText(summary and text or Plain(text))
  t:ClearAllPoints()
  local b = ui.launcher
  if b and b:IsShown() then
    local x = N(b:GetCenter())
    if x * N(b:GetEffectiveScale()) > N(UIParent:GetWidth()) * N(UIParent:GetEffectiveScale()) / 2 then
      t:SetPoint("TOPRIGHT", b, "TOPLEFT", -6, 0)
    else
      t:SetPoint("TOPLEFT", b, "TOPRIGHT", 6, 0)
    end
  else
    t:SetPoint("TOP", UIParent, "TOP", 0, -120)
  end
  t.hideAt = (GetTime and GetTime() or 0) + TOAST_SECONDS
  t:Show()
end

function W.FlushMissed()
  if missed == 0 or W.Busy() then return end
  local n = missed
  missed = 0
  local conv = ui.missedConv and cdb.convs[ui.missedConv]
  if conv then W.Notify(conv, L("missed", n), nil, true) end
end

function W.Show()
  if not cdb then return end
  if not frame then BuildWindow() end
  ui.tab = ui.tab or cdb.tab or "w"
  local c = W.Current()
  if not c or (c.kind or "w") ~= ui.tab then
    local first = W.Sorted(nil, ui.tab)[1]
    current = first and first.key
  end
  local conv = W.Current()
  if conv then conv.unread = 0 end
  if ui.toast then ui.toast:Hide() end
  frame:Show()
  W.RefreshLauncher()
end

function W.Hide()
  if frame then frame:Hide() end
end

function W.Toggle()
  if frame and frame:IsShown() then W.Hide() else W.Show() end
end

------------------------------------------------------------------------
-- Start-up
------------------------------------------------------------------------

local DEFAULTS = {
  convs = {},
  favs = { "en", "de", "es", "fr", "ru" },
  point = { "CENTER", "CENTER", 0, 60 },
  size = { 680, 440 },
  launcher = { "TOPRIGHT", "TOPRIGHT", -190, -18 },
  launcherShown = true,
  fontSize = 14, alpha = 96, boxWidth = 300, boxText = 100,
  pulse = true, toast = true, sound = false, hideChat = false, openOnWhisper = true, mergeBNet = true,
  keep = 150, recordGroups = true, recordChannels = true, tab = "w", theme = "inim", sentHistory = {}, tabStyle = "inside", launcherIcon = "logo",
  notifyFrom = "all", quietCombat = true, quietInstance = false, keywords = "", keywordSound = true, share = true,
  featPins = true, featTags = true, customTags = "", marks = {},
}

local function Copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = Copy(x) end
  return out
end

local WHISPER_EVENTS = { "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
  "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM" }

-- "Hide whispers in the normal chat window": only hides them from the chat
-- frames; this window and the app still get every whisper.
local function ChatFilter()
  return cdb and cdb.hideChat and true or false
end

-- Shift+click on an item, spell or quest while my reply box has the cursor:
-- put the link there (the game puts it into its own chat box otherwise).
local boxLostAt = -1
function W.InsertLink(link)
  local box = ui.box
  if not box or type(link) ~= "string" or link == "" then return false end
  local now = GetTime and GetTime() or 0
  local mine = box:HasFocus() or boxLostAt == now
  if not mine then return false end
  local active = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
  if active and active ~= box and active.GetText and active:GetText() == link then
    -- the game opened its chat box just for this link: give it back
    active:SetText("")
    if ChatEdit_DeactivateChat then pcall(ChatEdit_DeactivateChat, active) end
  end
  box:SetFocus()
  box:Insert(link)
  return true
end
W.SetBoxLost = function() boxLostAt = GetTime and GetTime() or 0 end

-- "Whisper" in the Friends list, a click on a name in chat, R to reply, /w:
-- open the conversation here instead of the game's chat box.
--
-- The game opens its chat box in whisper mode for all of these (chatType
-- WHISPER or BN_WHISPER, tellTarget = who). So besides hooking the whisper
-- functions, the window looks at that box whenever it gets the focus, and a
-- moment later (the game finishes opening it first) closes it again.


local function EditState(box, key)
  if type(box) ~= "table" then return nil end
  local value
  if box.GetAttribute then
    local ok, v = pcall(box.GetAttribute, box, key)
    if ok then value = v end
  end
  if (value == nil or value == "") then value = rawget(box, key) end
  if value == "" or IW.IsSecret(value) then return nil end
  return value
end

-- A Battle.net friend by whatever the game calls them: the account token,
-- the BattleTag with or without #1234, or the character they play.
local function FindBNetFriend(who)
  if type(who) ~= "string" or who == "" or IW.IsSecret(who) then return nil end
  if not (BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo) then return nil end
  local ok, count = pcall(BNGetNumFriends)
  for i = 1, (ok and type(count) == "number") and count or 0 do
    local okInfo, info = pcall(C_BattleNet.GetFriendAccountInfo, i)
    if okInfo and type(info) == "table" then
      local tag = type(info.battleTag) == "string" and info.battleTag or nil
      local char = type(info.gameAccountInfo) == "table" and info.gameAccountInfo.characterName or nil
      if info.accountName == who or tag == who or (tag and tag:gsub("#.*$", "") == who) or char == who then
        return info.bnetAccountID
      end
    end
  end
  return nil
end

local function ActiveEditBox()
  local util = type(ChatFrameUtil) == "table" and ChatFrameUtil or {}
  local getActive = ChatEdit_GetActiveWindow or util.GetActiveWindow
  if getActive then
    local ok, box = pcall(getActive)
    if ok and box then return box end
  end
  for i = 1, NUM_CHAT_WINDOWS or 10 do
    local box = _G["ChatFrame" .. i .. "EditBox"]
    if box and box.HasFocus then
      local ok, focused = pcall(box.HasFocus, box)
      if ok and focused then return box end
    end
  end
  return nil
end

-- Close the game's chat box and take it out of whisper mode, so the next
-- Enter in the game talks normally again.
local function CloseGameChat(box)
  if not box then return end
  local sticky = EditState(box, "stickyType")
  if box.SetAttribute then
    if sticky == "WHISPER" or sticky == "BN_WHISPER" then
      pcall(box.SetAttribute, box, "chatType", "SAY")
      pcall(box.SetAttribute, box, "stickyType", "SAY")
    elseif sticky then
      pcall(box.SetAttribute, box, "chatType", sticky)
    end
    pcall(box.SetAttribute, box, "tellTarget", nil)
  end
  pcall(box.SetText, box, "")
  local util = type(ChatFrameUtil) == "table" and ChatFrameUtil or {}
  local deactivate = ChatEdit_DeactivateChat or util.DeactivateChat
  if not (deactivate and pcall(deactivate, box)) then
    pcall(box.ClearFocus, box)
    if box.Hide then pcall(box.Hide, box) end
  end
end

local function Later(fn)
  if C_Timer and C_Timer.After then C_Timer.After(0, fn) else fn() end
end

-- Should a whisper go to this window now? Not in combat while the window is
-- closed (you may be typing in the game's box on purpose then).
local function TakeWhispers()
  if not cdb or not cdb.openOnWhisper then return false end
  if InCombatLockdown and InCombatLockdown() and not (frame and frame:IsShown()) then return false end
  return true
end

-- Open the conversation (no box closing). name: a character; bnetWho: how
-- the game names a Battle.net friend.
local function OpenConversation(name, bnetWho)
  local conv
  if bnetWho then
    local id = FindBNetFriend(bnetWho)
    if not id then return nil end
    local short = IW.BattleNetName(id)
    bnIDs[short] = id
    conv = W.Conversation(short, true)
  else
    if type(name) ~= "string" or name == "" or IW.IsSecret(name) then return nil end
    local friend = W.BNetFriendPlaying(nil, name)
    if friend then conv = FriendConversation(friend, name)
    else conv = W.Conversation(IW.ShortName(name), false, name) end
  end
  W.Show()
  W.Select(conv.key)
  if ui.box then ui.box:SetFocus() end
  return conv
end

function W.OpenWhisper(name, bnetName)
  if not TakeWhispers() then return end
  local conv = OpenConversation(name, bnetName)
  if conv then
    local box = ActiveEditBox()
    if box then CloseGameChat(box) end
    Later(function()   -- if the game opened it again after me
      local again = ActiveEditBox()
      if again and again.IsShown and select(2, pcall(again.IsShown, again)) == true then CloseGameChat(again) end
    end)
  end
end

-- The game's chat box got the focus: is it in whisper mode?
function W.CheckEditBox(box)
  if not TakeWhispers() or not box then return false end
  if (GetTime and GetTime() or 0) < handOverUntil then return false end
  local kind, who = EditState(box, "chatType"), EditState(box, "tellTarget")
  if (kind ~= "WHISPER" and kind ~= "BN_WHISPER") or type(who) ~= "string" or who == "" then return false end
  local text = box.GetText and select(2, pcall(box.GetText, box)) or ""
  local conv
  if kind == "BN_WHISPER" then conv = OpenConversation(nil, who) else conv = OpenConversation(who) end
  if not conv then return false end
  if type(text) == "string" and text ~= "" and not IW.IsSecret(text) and ui.box then
    ui.box:SetText(text)   -- keep what was typed so far
  end
  CloseGameChat(box)
  return true
end

local lastWhisperAt, lastWhisperWho
local function WhisperHook(bnet)
  return function(name)
    local now = GetTime and GetTime() or 0
    local who = (bnet and "b:" or "w:") .. tostring(name)
    if lastWhisperWho == who and now - (lastWhisperAt or 0) < 0.3 then return end
    lastWhisperAt, lastWhisperWho = now, who
    if not TakeWhispers() then return end
    -- the game is still opening its box: look at it a moment later
    Later(function()
      local box = ActiveEditBox()
      if box and W.CheckEditBox(box) then return end
      if type(name) == "string" and name ~= "" then
        if bnet then W.OpenWhisper(nil, name) else W.OpenWhisper(name) end
      end
    end)
  end
end

function W.HookWhispers()
  if not hooksecurefunc then return end
  local util = ChatFrameUtil
  if type(util) == "table" then
    for _, fn in ipairs({ "SendTell", "SendTellWithMessage" }) do
      if type(util[fn]) == "function" then pcall(hooksecurefunc, util, fn, WhisperHook(false)) end
    end
    if type(util.SendBNetTell) == "function" then pcall(hooksecurefunc, util, "SendBNetTell", WhisperHook(true)) end
  end
  if type(ChatFrame_SendTell) == "function" and not (util and ChatFrame_SendTell == util.SendTell) then
    pcall(hooksecurefunc, "ChatFrame_SendTell", WhisperHook(false))
  end
  if type(ChatFrame_SendBNetTell) == "function" and not (util and ChatFrame_SendBNetTell == util.SendBNetTell) then
    pcall(hooksecurefunc, "ChatFrame_SendBNetTell", WhisperHook(true))
  end
  -- every other way into whisper mode (R to reply, /w typed in the box)
  for i = 1, NUM_CHAT_WINDOWS or 10 do
    local box = _G["ChatFrame" .. i .. "EditBox"]
    if box and box.HookScript then
      pcall(box.HookScript, box, "OnEditFocusGained", function(self) Later(function() W.CheckEditBox(self) end) end)
    end
  end
end

-- A click anywhere else closes my small menus.
function W.CloseMenus()
  for _, m in ipairs({ ui.popup, ui.menu }) do
    if m and m:IsShown() and not (MouseOver(m) or (m.anchor and m.anchor.IsShown
        and m.anchor:IsShown() and MouseOver(m.anchor))) then
      m:Hide()
    end
  end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, ...)
  if event == "PLAYER_LOGIN" then
    InimWhisperCharDB = InimWhisperCharDB or {}
    cdb = InimWhisperCharDB
    for k, v in pairs(DEFAULTS) do
      if cdb[k] == nil then cdb[k] = Copy(v) end
    end
    cdb.chatSize = cdb.chatSize or cdb.fontSize or 14   -- first time: as big as the rest
    for _, e in ipairs(WHISPER_EVENTS) do
      pcall(self.RegisterEvent, self, e)
      if ChatFrame_AddMessageEventFilter then pcall(ChatFrame_AddMessageEventFilter, e, ChatFilter) end
    end
    for e in pairs(GROUP_EVENTS) do pcall(self.RegisterEvent, self, e) end
    for _, e in ipairs({ "FRIENDLIST_UPDATE", "BN_FRIEND_INFO_CHANGED", "CHAT_MSG_ADDON", "CHAT_MSG_SYSTEM",
        "GUILD_ROSTER_UPDATE", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "ZONE_CHANGED_NEW_AREA",
        "GROUP_JOINED", "GROUP_FORMED", "GROUP_LEFT" }) do
      pcall(self.RegisterEvent, self, e)
    end
    pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN")
    if hooksecurefunc then
      if ChatEdit_InsertLink then pcall(hooksecurefunc, "ChatEdit_InsertLink", W.InsertLink) end
      if ChatFrameUtil and ChatFrameUtil.InsertLink then
        pcall(hooksecurefunc, ChatFrameUtil, "InsertLink", W.InsertLink)
      end
      W.HookWhispers()
    end
    local register = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
    if register then pcall(register, PREFIX) end
    W.ApplyFonts()
    W.ApplyTheme()
    if cdb.launcherShown then BuildLauncher() end
    W.RefreshLauncher()
    if C_Timer and C_Timer.NewTicker then
      C_Timer.NewTicker(POSITION_SECONDS, function()
        if frame and frame:IsShown() then W.ReportPosition(true) end
      end)
    end
    W.UpdateRoster()
    W.UpdateGroupSession()
    local ask = C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster
    if ask then pcall(ask) end
    if C_Timer and C_Timer.NewTicker then
      -- "typing…" fades by itself
      C_Timer.NewTicker(2, function()
        local conv = W.Current and W.Current()
        if conv and conv.typingUntil and frame and frame:IsShown() then
          if (GetTime and GetTime() or 0) >= conv.typingUntil then conv.typingUntil = nil end
          W.RefreshLog()
        end
      end)
    end
    if cdb.open then W.Show() end
  elseif event == "FRIENDLIST_UPDATE" or event == "BN_FRIEND_INFO_CHANGED" then
    -- online dots; at most twice a second
    local now = GetTime and GetTime() or 0
    if frame and frame:IsShown() and now - (self.lastPresence or 0) > 0.5 then
      self.lastPresence = now
      W.RefreshList()
    end
  elseif event == "CHAT_MSG_ADDON" then
    W.OnAddonMessage(...)
  elseif event == "CHAT_MSG_SYSTEM" then
    W.OnSystem(...)
  elseif event == "GROUP_JOINED" or event == "GROUP_FORMED" or event == "GROUP_LEFT" then
    W.OnGroupChange(event, ...)
  elseif event == "GUILD_ROSTER_UPDATE" or event == "GROUP_ROSTER_UPDATE" then
    if event == "GROUP_ROSTER_UPDATE" then W.UpdateGroupSession() end
    local now = GetTime and GetTime() or 0
    if now - (self.lastRoster or -10) > 2 then
      self.lastRoster = now
      W.UpdateRoster()
      if frame and frame:IsShown() then W.RefreshLog() end
    end
  elseif event == "GLOBAL_MOUSE_DOWN" then
    W.CloseMenus()
  elseif event == "PLAYER_REGEN_ENABLED" or event == "ZONE_CHANGED_NEW_AREA" then
    W.FlushMissed()
  elseif GROUP_EVENTS[event] then
    W.OnGroup(event, ...)
  else
    W.OnWhisper(event, ...)
  end
end)

BINDING_HEADER_INIMWHISPER = "InimWhisper"
BINDING_NAME_INIMWHISPER_TOGGLE = "Open or close the InimWhisper window"

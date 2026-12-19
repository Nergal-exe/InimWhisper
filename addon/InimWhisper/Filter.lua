-- InimWhisper: block list and spam rules.
-- Blocked players are hidden everywhere (chat frames and the desktop app).
-- Spam rules only look at public chat (channels, say, yell), never at
-- whispers, party, raid or guild. Rules are plain text, matched without
-- patterns, so a rule can never run anything.

local F = {}
InimWhisperFilter = F

local db -- set by F.Init

-- Ready-made rule groups. Each rule is a list of words that must all appear.
F.PRESETS = {
  sellers = {
    { "wts", "boost" }, { "selling", "boost" }, { "selling", "carry" }, { "wts", "carry" },
    { "power", "level" }, { "powerlevel" }, { "selling", "runs" }, { "wts", "runs" },
  },
  gold = {
    { "gold", "www." }, { "gold", ".com" }, { "cheap", "gold" }, { "gold", "delivery" },
    { "buy", "gold", "%" },
  },
  recruit = {
    { "recruiting" }, { "is recruiting" }, { "guild", "recruit" }, { "discord.gg" },
  },
}
F.PRESET_DEFAULTS = { sellers = true, gold = true, recruit = false, repeats = true }

local PUBLIC = { CHAT_MSG_CHANNEL = true, CHAT_MSG_SAY = true, CHAT_MSG_YELL = true }

function F.Init(savedDb)
  db = savedDb
  db.blocked = db.blocked or {}
  db.keywords = db.keywords or {}
  db.presets = db.presets or {}
  for name, on in pairs(F.PRESET_DEFAULTS) do
    if db.presets[name] == nil then db.presets[name] = on end
  end
  db.hiddenCount = db.hiddenCount or 0
end

local function Key(name)
  if type(name) ~= "string" or name == "" then return nil end
  return (name:gsub("%-.*$", "")):lower()
end

local function Now()
  return (time and time()) or os.time()
end

-- duration: "day", "week" or "forever" (default)
function F.Block(name, duration, note)
  local key = Key(name)
  if not key then return false end
  local seconds = ({ day = 86400, week = 7 * 86400 })[duration or ""]
  db.blocked[key] = { untilTime = seconds and (Now() + seconds) or 0, note = note or "" }
  return true
end

function F.Unblock(name)
  local key = Key(name)
  if key and db.blocked[key] then
    db.blocked[key] = nil
    return true
  end
  return false
end

function F.IsBlocked(name)
  local key = Key(name)
  local entry = key and db.blocked[key]
  if not entry then return false end
  if entry.untilTime ~= 0 and entry.untilTime < Now() then
    db.blocked[key] = nil -- expired
    return false
  end
  return true
end

-- Sorted list of { name, untilTime, note } for display.
function F.BlockList()
  local list = {}
  for key in pairs(db.blocked) do
    if F.IsBlocked(key) then
      local e = db.blocked[key]
      list[#list + 1] = { name = key, untilTime = e.untilTime, note = e.note }
    end
  end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

function F.AddKeyword(word)
  word = (word or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if word == "" or #word > 60 then return false end
  for _, w in ipairs(db.keywords) do
    if w == word then return false end
  end
  db.keywords[#db.keywords + 1] = word
  return true
end

function F.RemoveKeyword(word)
  word = (word or ""):lower()
  for i, w in ipairs(db.keywords) do
    if w == word then
      table.remove(db.keywords, i)
      return true
    end
  end
  return false
end

-- The same line from the same person again within 5 minutes. The game asks
-- once per chat window for the same line, so asks within half a second get
-- the first answer.
local seen, seenCount = {}, 0
local function Repeated(sender, lower)
  local key = tostring(sender or "") .. "\001" .. lower
  local now = (GetTime and GetTime()) or Now()
  local e = seen[key]
  if e and now - e.at < 0.5 then return e.hide end
  local hide = e ~= nil and now - e.at < 300
  if not e then
    seenCount = seenCount + 1
    if seenCount > 600 then seen, seenCount = {}, 1 end
  end
  seen[key] = { at = now, hide = hide }
  return hide
end

local function HasAll(lower, words)
  for _, w in ipairs(words) do
    if not lower:find(w, 1, true) then return false end
  end
  return true
end

-- Returns true (and a reason) when a chat line should be hidden.
function F.ShouldHide(event, text, sender)
  if type(text) ~= "string" then return false end
  if issecretvalue and (issecretvalue(text) or issecretvalue(sender)) then return false end
  if F.IsBlocked(sender) then return true, "blocked" end
  if not PUBLIC[event] then return false end
  local lower = text:lower()
  for _, w in ipairs(db.keywords) do
    if lower:find(w, 1, true) then return true, "keyword" end
  end
  if db.presets.repeats and Repeated(sender, lower) then return true, "repeat" end
  for name, rules in pairs(F.PRESETS) do
    if db.presets[name] then
      for _, words in ipairs(rules) do
        if HasAll(lower, words) then return true, "spam" end
      end
    end
  end
  return false
end

return F

-- InimWhisper: pixel bridge encoder (protocol IWB1).
-- Pure Lua 5.1, no WoW API calls, so it can be tested outside the game.
--
-- Addons cannot reach the network or write files while the game runs, so the
-- addon shows each chat line as a small grid of coloured blocks and the
-- desktop app reads that grid from the screen. Nothing else crosses over.
--
-- The grid is COLS x ROWS blocks. Each block carries three 4-bit nibbles in
-- its red, green and blue channels, drawn as nibble * 17 (0, 17 ... 255).
-- Block order is left to right, top to bottom (1-based here):
--   1-4     finder: magenta, green, magenta, green
--   5-20    calibration: grey level k for k = 0..15 (undoes gamma / filters)
--   21      protocol version (12 bits)
--   22      sequence number (12 bits)
--   23      payload length in bytes (12 bits)
--   24, 25  Fletcher checksum, sums A and B (12 bits each)
--   26..    payload bytes, high nibble then low nibble, 3 nibbles per block
--   last 2  end markers: green, magenta (lets the app measure block size)

local E = {}
InimWhisperEncoder = E

E.VERSION = 1
E.COLS = 64
E.ROWS = 8
E.BLOCKS = E.COLS * E.ROWS
E.HEADER_BLOCKS = 25
E.MAX_BYTES = math.floor(((E.BLOCKS - E.HEADER_BLOCKS - 2) * 3) / 2) -- 727

local MAGENTA = { 255, 0, 255 }
local GREEN = { 0, 255, 0 }

local function nibbles12(v)
  v = v % 4096
  return math.floor(v / 256), math.floor(v / 16) % 16, v % 16
end

-- Fletcher-style checksum with two 12-bit sums. Position-sensitive, so a
-- swapped or shifted byte is caught, and it needs no bit operations.
function E.Checksum(payload)
  local a, b = 0, 0
  for i = 1, #payload do
    a = (a + string.byte(payload, i)) % 4093
    b = (b + a) % 4093
  end
  return a, b
end

-- Cut a string to at most maxBytes without splitting a UTF-8 character.
function E.TruncateUTF8(s, maxBytes)
  if #s <= maxBytes then return s end
  local cut = maxBytes
  while cut > 0 do
    local nextByte = string.byte(s, cut + 1)
    if nextByte == nil or nextByte < 128 or nextByte >= 192 then break end
    cut = cut - 1
  end
  return string.sub(s, 1, cut)
end

-- Returns a list of BLOCKS colours, each { r, g, b } with 0-255 values.
function E.Encode(seq, payload)
  payload = E.TruncateUTF8(payload, E.MAX_BYTES)
  local blocks = {}
  blocks[1], blocks[2], blocks[3], blocks[4] = MAGENTA, GREEN, MAGENTA, GREEN
  for k = 0, 15 do
    local v = k * 17
    blocks[5 + k] = { v, v, v }
  end

  local function put12(index, value)
    local x, y, z = nibbles12(value)
    blocks[index] = { x * 17, y * 17, z * 17 }
  end
  local sumA, sumB = E.Checksum(payload)
  put12(21, E.VERSION)
  put12(22, seq)
  put12(23, #payload)
  put12(24, sumA)
  put12(25, sumB)

  local nib = {}
  for i = 1, #payload do
    local byte = string.byte(payload, i)
    nib[#nib + 1] = math.floor(byte / 16)
    nib[#nib + 1] = byte % 16
  end

  local n = 1
  for index = E.HEADER_BLOCKS + 1, E.BLOCKS - 2 do
    local r, g, b = nib[n] or 0, nib[n + 1] or 0, nib[n + 2] or 0
    blocks[index] = { r * 17, g * 17, b * 17 }
    n = n + 3
  end
  blocks[E.BLOCKS - 1] = GREEN
  blocks[E.BLOCKS] = MAGENTA
  return blocks
end

return E

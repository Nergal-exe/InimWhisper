-- InimWhisper tests for the WoW UI Simulator (wow-sim run-tests InimWhisper).
-- They run against the real game UI code, so they check what the unit tests
-- (which use a fake API) can't: real frames, real sizes, real chat filters.
-- This folder is not listed in the TOC and is left out of the release zip.

local E = InimWhisperEncoder

test("addon loaded and slash command registered", function()
  assertNotNil(InimWhisperEncoder)
  assertNotNil(InimWhisperBridge)
  assertNotNil(SlashCmdList.INIMWHISPER)
  assertEquals("table", type(InimWhisperDB))
end)

test("strip blocks are exactly 3 screen pixels", function()
  local _, physH = GetPhysicalScreenSize()
  local units = UIParent:GetHeight() * UIParent:GetEffectiveScale()
  local pixelsPerUnit = physH / units
  assertAlmostEquals(E.COLS * 3, InimWhisperBridge:GetWidth() * pixelsPerUnit, 0.01)
  assertAlmostEquals(E.ROWS * 3, InimWhisperBridge:GetHeight() * pixelsPerUnit, 0.01)
end)

test("encoder layout matches the protocol", function()
  local blocks = E.Encode(5, "M\twhisper\tWhisper\t\tPedro\t\t\thola")
  assertEquals(E.BLOCKS, #blocks)
  assertTableEquals({ 255, 0, 255 }, blocks[1])
  assertTableEquals({ 0, 255, 0 }, blocks[E.BLOCKS - 1])
  assertTableEquals({ 255, 255, 255 }, blocks[20]) -- calibration level 15
end)

test("block list hides a player everywhere", function()
  SlashCmdList.INIMWHISPER("block SimPest week")
  assertTrue(InimWhisperFilter.IsBlocked("SimPest-SomeRealm"))
  assertTrue((InimWhisperFilter.ShouldHide("CHAT_MSG_WHISPER", "hi", "SimPest")))
  SlashCmdList.INIMWHISPER("unblock SimPest")
  assertFalse(InimWhisperFilter.IsBlocked("SimPest"))
end)

test("spam rules only touch public chat", function()
  assertTrue((InimWhisperFilter.ShouldHide("CHAT_MSG_CHANNEL", "WTS mythic boost cheap", "Seller")))
  assertFalse((InimWhisperFilter.ShouldHide("CHAT_MSG_WHISPER", "WTS mythic boost cheap", "Friend")))
  assertFalse((InimWhisperFilter.ShouldHide("CHAT_MSG_GUILD", "WTS mythic boost cheap", "Guildie")))
end)

test("slang hints in Turkish", function()
  assertEquals("(biri, zindan, lazım, tank)",
    InimWhisperGloss.Hint("alguien para dg? falta tanque", "tr"))
  assertEquals("(anyone, dungeon, need, tank)",
    InimWhisperGloss.Hint("alguien para dg? falta tanque", "en"))
  assertNil(InimWhisperGloss.Hint("selam nasılsın", "tr"))
end)

test("whisper event is accepted without Lua errors", function()
  local ok, err = pcall(FireEvent, "CHAT_MSG_WHISPER", "hola amigo", "Pedro-Realm", "", "", "",
    "", 0, 0, "", 0, 1, "Player-1-00000001", 0)
  assertTrue(ok)
end)

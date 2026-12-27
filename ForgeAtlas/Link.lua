-- Forge Atlas: what it shares with the rest of the Forge UI suite (see Forge Library's Suite.lua)
local ADDON, ns = ...
local U = ForgeUI
if not (U and U.Register) then return end

U.Register("atlas", {
  version = ns.VERSION,
  name = "Forge Atlas",
  OpenSettings = function() ns.OpenSettings() end,
  Show = function() if WorldMapFrame and not WorldMapFrame:IsShown() then ns.ToggleMap() end end,
  Toggle = function() ns.ToggleMap() end,
  IsShown = function() return WorldMapFrame and WorldMapFrame:IsShown() end,
  -- what a saved Forge UI layout keeps
  settings = { db = function() return ForgeAtlasDB end,
    keys = ns.SETTING_KEYS,
    apply = function() ns.InitDB(); if ns.Apply then ns.Apply() end end },
})

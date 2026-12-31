-- Luacheck configuration for Honey Ledger.
-- Run:  luacheck HoneyLedger
-- WoW runs Lua 5.1. Every game function the addon uses must be listed below:
-- an unknown name is reported, which catches typos and forgotten "local".
std = "lua51"
max_line_length = 140
exclude_files = { "tests/**" }

-- Globals the addon is allowed to write
globals = {
    "HoneyLedgerDB",                 -- saved data (SavedVariables in the .toc)
    "SlashCmdList", "SLASH_HONEYLEDGER1", "SLASH_HONEYLEDGER2", "SLASH_HONEYLEDGER3",
}

-- "function obj:Method()" without using self is fine
self = false

-- Translations are long one-line strings, easier to compare side by side
files["HoneyLedger/Locale.lua"] = { max_line_length = false }

-- Game globals the addon only reads
read_globals = {
    -- frames and UI
    "CreateFrame", "UIParent", "GameTooltip", "UISpecialFrames", "STANDARD_TEXT_FONT",
    -- game API
    "C_AddOns", "GetAddOnMetadata", "C_Item", "GetItemInfo", "C_Timer", "PlaySoundFile", "CreateColor", "GetTime",
    "GetLocale", "GetNumLootItems", "GetLootSourceInfo", "GetLootSlotLink", "GetLootSlotType", "UnitGUID",
    "TooltipDataProcessor", "Enum", "GetRealZoneText", "UnitOnTaxi", "Minimap", "GetMinimapShape", "GetCursorPosition", "UnitIsAFK", "GetUnitSpeed", "UnitAffectingCombat", "UnitCastingInfo", "UnitChannelInfo", "IsInInstance", "GetInstanceInfo", "UnitIsDeadOrGhost", "GetZoneText", "IsResting", "geterrorhandler", "issecretvalue",
    -- WoW extras to standard Lua
    "time", "date", "tinsert",
    -- loot and money message templates (the client translates them)
    "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_PUSHED_SELF_MULTIPLE",
    "YOU_LOOT_MONEY", "LOOT_MONEY_SPLIT", "GOLD_AMOUNT", "SILVER_AMOUNT", "COPPER_AMOUNT",
    -- optional price addons
    "Auctionator", "TSM_API",
}

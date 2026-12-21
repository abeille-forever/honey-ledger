-- Honey Ledger : lecture automatique du butin (messages de loot et de pièces du chat)
local _, ns = ...

-- Transforme une phrase du jeu ("Vous recevez le butin : %s.") en motif de recherche.
-- On part des textes du client, donc ça marche dans toutes les langues.
local function ToPattern(fmt)
    if not fmt then return nil end
    fmt = fmt:gsub("([%(%)%.%[%]%*%+%-%?%^%$])", "%%%1")
    fmt = fmt:gsub("%%%d%$s", "(.+)")
    fmt = fmt:gsub("%%s", "(.+)")
    fmt = fmt:gsub("%%d", "(%%d+)")
    return "^" .. fmt .. "$"
end

local function List(...)
    local out = {}
    for i = 1, select("#", ...) do
        local p = ToPattern((select(i, ...)))
        if p then out[#out + 1] = p end
    end
    return out
end

-- Objets ramassés (le motif "xN" doit passer avant le motif simple)
local lootMulti  = List(LOOT_ITEM_SELF_MULTIPLE)
local lootSingle = List(LOOT_ITEM_SELF)
local pushMulti  = List(LOOT_ITEM_PUSHED_SELF_MULTIPLE)
local pushSingle = List(LOOT_ITEM_PUSHED_SELF)
local moneyPats  = List(YOU_LOOT_MONEY, LOOT_MONEY_SPLIT)

local goldP   = GOLD_AMOUNT   and GOLD_AMOUNT:gsub("%%d", "(%%d+)")
local silverP = SILVER_AMOUNT and SILVER_AMOUNT:gsub("%%d", "(%%d+)")
local copperP = COPPER_AMOUNT and COPPER_AMOUNT:gsub("%%d", "(%%d+)")

local function Match(list, msg)
    for i = 1, #list do
        local a, b = msg:match(list[i])
        if a then return a, b end
    end
end

local function ParseCoins(text)
    local g = goldP and tonumber(text:match(goldP)) or 0
    local s = silverP and tonumber(text:match(silverP)) or 0
    local c = copperP and tonumber(text:match(copperP)) or 0
    return g * 10000 + s * 100 + c
end

local function IsSafe(msg)
    if type(msg) ~= "string" then return false end
    -- restrictions "valeurs secrètes" du client moderne : on ne touche pas à ces textes
    if issecretvalue and issecretvalue(msg) then return false end
    return true
end

local function Record(link, n)
    local id = tonumber(link:match("item:(%d+)"))
    if id then ns.Session.Record("i", id, tonumber(n) or 1) end
end

-- Fenêtres où ce qu'on reçoit ne vient pas du farm : courrier, échange, marchand,
-- banque, banque de guilde, hôtel des ventes. Tant que l'une d'elles est ouverte,
-- le butin et l'argent ne sont pas comptés.
local openWindows = {}
local WINDOWS = {
    mail     = { "MAIL_SHOW", "MAIL_CLOSED" },
    trade    = { "TRADE_SHOW", "TRADE_CLOSED" },
    merchant = { "MERCHANT_SHOW", "MERCHANT_CLOSED" },
    bank     = { "BANKFRAME_OPENED", "BANKFRAME_CLOSED" },
    guild    = { "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED" },
    auction  = { "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" },
}
for name, evs in pairs(WINDOWS) do
    ns.RegisterEvent(evs[1], function() openWindows[name] = true end, true)
    ns.RegisterEvent(evs[2], function() openWindows[name] = nil end, true)
end
-- un écran de chargement ferme toutes ces fenêtres, même si l'évènement de fermeture s'est perdu
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function()
    for k in pairs(openWindows) do openWindows[k] = nil end
end)

local Loot = {}
ns.Loot = Loot
function Loot.Blocked()
    return next(openWindows) ~= nil
end

ns.RegisterEvent("CHAT_MSG_LOOT", function(_, msg)
    if not ns.DB or not IsSafe(msg) or Loot.Blocked() then return end
    local link, n = Match(lootMulti, msg)
    if not link then link = Match(lootSingle, msg) end
    if not link and ns.DB.settings.countPushed then
        link, n = Match(pushMulti, msg)
        if not link then link = Match(pushSingle, msg) end
    end
    if link then Record(link, n or 1) end
end)

ns.RegisterEvent("CHAT_MSG_MONEY", function(_, msg)
    if not ns.DB or not IsSafe(msg) or Loot.Blocked() then return end
    local text = Match(moneyPats, msg)
    if not text then return end
    local amount = ParseCoins(text)
    if amount > 0 then ns.Session.Record("c", nil, nil, amount) end
end)

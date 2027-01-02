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
    if not id then return end
    n = tonumber(n) or 1
    if not ns.Loot.FromContainer(id) then ns.Session.Record("i", id, n) end
    ns.Mobs.Item(id, n)
    ns.Sounds.Loot(link, id, n)
end

-- Fenêtres où ce qu'on reçoit ne vient pas du farm : courrier, échange, marchand,
-- banque, banque de guilde, hôtel des ventes. On regarde si la fenêtre est vraiment
-- affichée au moment du butin, plutôt que de suivre des évènements d'ouverture et de
-- fermeture : un évènement de fermeture perdu ne peut donc plus tout bloquer.
local WINDOW_FRAMES = { "MailFrame", "TradeFrame", "MerchantFrame", "BankFrame", "GuildBankFrame", "AuctionHouseFrame" }

local Loot = {}
ns.Loot = Loot
function Loot.Blocked()
    for i = 1, #WINDOW_FRAMES do
        local f = rawget(_G, WINDOW_FRAMES[i])
        if type(f) == "table" and f.IsShown and f:IsShown() == true then return WINDOW_FRAMES[i] end
    end
    return nil
end

---------------------------------------------------------------------------
-- Objets ouverts dans les sacs (caisses achetées avec des Réaux, coffrets, coquillages...) :
-- leur contenu n'est pas du farm de la zone. La fenêtre de butin dit d'où vient chaque objet ;
-- on retient ceux qui sortent d'un objet, puis on ignore le message du chat correspondant.
---------------------------------------------------------------------------
local AFTER_CLOSE = 5          -- le chat peut arriver un peu après la fermeture de la fenêtre
local COIN_SLOT = 2            -- GetLootSlotType : emplacement de pièces
local opened = {}              -- [id ou "coins"] = heure de fermeture (math.huge tant que la fenêtre est ouverte)

local function Plain(v)
    if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
    return v
end

local function CloseWindow()
    local now = GetTime()
    for key, t in pairs(opened) do
        if t == math.huge then opened[key] = now elseif now - t > AFTER_CLOSE then opened[key] = nil end
    end
end

-- fromItem : vrai si le jeu dit lui-même que la fenêtre vient d'un objet (LOOT_OPENED)
local function ReadWindow(fromItem)
    if not GetNumLootItems or not GetLootSourceInfo then return end
    for slot = 1, Plain(GetNumLootItems()) or 0 do
        local link = Plain(GetLootSlotLink(slot))
        local key = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        if Plain(GetLootSlotType(slot)) == COIN_SLOT then key = "coins" end
        if key then
            local guid = Plain((GetLootSourceInfo(slot)))
            local isItem = fromItem or (type(guid) == "string" and guid:find("^Item%-") ~= nil)
            opened[key] = isItem and math.huge or nil
        end
    end
end

ns.RegisterEvent("LOOT_READY", function() CloseWindow(); ReadWindow(false) end)
ns.RegisterEvent("LOOT_OPENED", function(_, _, isFromItem) if Plain(isFromItem) == true then ReadWindow(true) end end)
ns.RegisterEvent("LOOT_CLOSED", CloseWindow)

-- Ce butin sort-il d'un objet ouvert dans les sacs, alors qu'on ne veut pas le compter ?
function Loot.FromContainer(key)
    local t = opened[key]
    return not ns.DB.settings.countOpened and t ~= nil and GetTime() - t <= AFTER_CLOSE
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
    if amount > 0 and not Loot.FromContainer("coins") then
        ns.Session.Record("c", nil, nil, amount)
        ns.Mobs.Coins(amount)
    end
end)

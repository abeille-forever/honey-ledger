-- Honey Ledger : prix HV (pattern "stratégie" : un fournisseur par source, interchangeables)
local _, ns = ...
local Prices = {}
ns.Prices = Prices

local providers = {}

-- Dernier scan Auctionator (prix en cuivre)
providers.auctionator = function(id)
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if not api or not api.GetAuctionPriceByItemID then return nil end
    local ok, v = pcall(api.GetAuctionPriceByItemID, "HoneyLedger", id)
    if ok then return v end
end

-- TradeSkillMaster : n'importe quelle source ou formule perso (ex : prixjuste)
providers.tsm = function(id)
    if not (TSM_API and TSM_API.GetCustomPriceValue) then return nil end
    local ok, v = pcall(TSM_API.GetCustomPriceValue, ns.DB.settings.tsmString or "dbmarket", "i:" .. id)
    if ok then return v end
end

local order = { auctionator = { "auctionator", "tsm" }, tsm = { "tsm", "auctionator" } }
local cache = {}
local TTL = 30

local function Query(id)
    local list = order[ns.DB.settings.ahSource] or order.auctionator
    for i = 1, #list do
        local v = providers[list[i]](id)
        if v and v > 0 then return v end
    end
end

-- Prix HV unitaire (cuivre) ou nil s'il n'y en a pas. Mémorisé 30 s.
function Prices.GetAH(id)
    local now = GetTime()
    local c = cache[id]
    if c and now - c.t < TTL then return c.v end
    local v = Query(id)
    cache[id] = { t = now, v = v }
    return v
end

function Prices.Flush() cache = {} end

function Prices.Status()
    return {
        auctionator = (Auctionator and Auctionator.API and Auctionator.API.v1) and true or false,
        tsm = (TSM_API and TSM_API.GetCustomPriceValue) and true or false,
    }
end

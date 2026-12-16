-- Honey Ledger : infos objets (nom, qualité, prix PNJ) avec cache sauvegardé
local _, ns = ...
local Items = {}
ns.Items = Items

local pending = {}

-- Catégories affichées dans le tableau de bord (l'ordre est celui de l'écran)
Items.CATS = {
    { key = "coin",  lk = "cat_coin",          color = { 1.00, 0.82, 0.20 } },
    { key = "grey",  lk = "cat_grey",         color = { 0.62, 0.62, 0.66 } },
    { key = "mats",  lk = "cat_mats",           color = { 0.30, 0.76, 0.92 } },
    { key = "food",  lk = "cat_food", color = { 0.96, 0.62, 0.30 } },
    { key = "green", lk = "cat_green",               color = { 0.30, 0.90, 0.35 } },
    { key = "blue",  lk = "cat_blue",       color = { 0.38, 0.62, 1.00 } },
    { key = "other", lk = "cat_other",              color = { 0.72, 0.55, 0.92 } },
}

local function Fetch(id)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local name, _, quality, _, _, _, _, _, _, icon, sell, classID, subID = getInfo(id)
    return name, quality, icon, sell, classID, subID
end

-- Renvoie la fiche de l'objet, ou nil si le jeu ne la connaît pas encore
-- (on la demande, et elle arrive par GET_ITEM_INFO_RECEIVED).
function Items.Get(id)
    local DB = ns.DB
    local rec = DB.items[id]
    if rec and rec.vendor ~= nil then return rec end
    local name, quality, icon, sell, classID, subID = Fetch(id)
    if name then
        rec = { name = name, q = quality or 1, class = classID, sub = subID, vendor = sell or 0, icon = icon }
        DB.items[id] = rec
        return rec
    end
    if not pending[id] then
        pending[id] = true
        if C_Item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(id)
        end
    end
    return nil
end

function Items.Category(rec)
    if rec.q == 0 then return "grey" end
    if rec.class == 7 then return "mats" end
    if rec.class == 0 then return "food" end
    if rec.q >= 3 then return "blue" end
    if rec.q == 2 then return "green" end
    return "other"
end

ns.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, id, success)
    pending[id] = nil
    if success and ns.DB and Items.Get(id) then
        ns.Stats.Invalidate()
        ns.Bus:Fire("ITEMS")
    end
end)

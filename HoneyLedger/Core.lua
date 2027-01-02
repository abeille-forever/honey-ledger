-- Honey Ledger : socle (bus d'évènements, outils, données sauvegardées)
local ADDON, ns = ...
local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.version = (getMeta and getMeta(ADDON, "Version")) or "?"
ns.zone = "?"

---------------------------------------------------------------------------
-- Bus d'évènements interne (pattern "observateur") :
-- les modules s'abonnent avec On(), et sont prévenus avec Fire().
---------------------------------------------------------------------------
local handlers = {}
ns.Bus = {}

function ns.Bus:On(evt, fn)
    handlers[evt] = handlers[evt] or {}
    table.insert(handlers[evt], fn)
end

function ns.Bus:Fire(evt, ...)
    local list = handlers[evt]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], ...)
        if not ok then geterrorhandler()(err) end
    end
end

---------------------------------------------------------------------------
-- Outils
---------------------------------------------------------------------------
local Util = {}
ns.Util = Util

function Util.Print(msg)
    print("|cffffd133Honey Ledger|r " .. tostring(msg))
end

function Util.Thousands(n)
    n = math.floor(math.abs(n) + 0.5)
    local out = tostring(n):reverse():gsub("(%d%d%d)", "%1 "):reverse()
    return (out:gsub("^%s+", ""))
end

-- Montant en cuivre -> "1 234g 56s" (coloré). Les petites sommes montrent s/c.
function Util.Money(copper)
    copper = math.floor((copper or 0) + 0.5)
    local neg = copper < 0
    if neg then copper = -copper end
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local G, S, C = "|cffffd700g|r", "|cffc7c7cfs|r", "|cffeda55fc|r"
    local out
    if g >= 100 then
        out = Util.Thousands(g) .. G
    elseif g > 0 then
        out = Util.Thousands(g) .. G .. (s > 0 and (" " .. s .. S) or "")
    elseif s > 0 then
        out = s .. S .. " " .. c .. C
    else
        out = c .. C
    end
    return (neg and "-" or "") .. out
end

function Util.Duration(sec)
    sec = math.floor(sec or 0)
    return string.format("%d:%02d:%02d", math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60)
end

---------------------------------------------------------------------------
-- Données sauvegardées (valeurs par défaut fusionnées au chargement)
---------------------------------------------------------------------------
local defaults = {
    settings = {
        autostart = true,          -- démarre tout seul au premier butin
        ahSource = "auctionator",  -- "auctionator" ou "tsm"
        tsmString = "dbmarket",    -- source de prix TSM (ex : prixjuste)
        ahCut = 0,                 -- commission HV à retirer (0.05 = 5 %)
        metric = "best",           -- "pnj", "hv" ou "best" (mixte)
        pauseResting = false,      -- pause auto en zone de repos (ville, auberge)
        pauseTaxi = true,          -- pause auto pendant les trajets en vol (maître de vol)
        pauseAFK = true,           -- pause auto quand le joueur est AFK (inactivité qui précède retirée)
        pauseDry = true,           -- pause auto en extérieur quand on ne ramasse rien
        dryMinutes = 5,            -- au bout de combien de minutes sans butin
        splitInstance = true,      -- nouvelle session à chaque entrée ou sortie d'instance
        countOpened = false,       -- compter le contenu des objets ouverts dans les sacs (caisses, coffrets)
        countPushed = false,       -- compter aussi les objets "reçus" (quêtes, achats)
        mobTooltip = true,         -- valeur du monstre dans son infobulle
        lang = "auto",             -- "auto" (langue du jeu), "fr" ou "en"
        theme = "night",           -- voir UI/Theme.lua
        sound = "off",             -- sons de butin : "off", "kawaii", "arcade" ou "anime"
        soundMin = 5,              -- petit son à partir de cette valeur (en or)
        soundBig = 20,             -- son plus enjoué à partir de cette valeur (en or)
        scale = 1,                 -- taille de la fenêtre (0.8 à 1.5)
    },
    ui = { compactShown = true, minimapShown = true },
    history = {},
    mobs = {},                     -- butin par monstre : [id] = { kills, coin, items = { [objet] = nombre } }
    items = {},
}

ns.defaults = defaults

local function Merge(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            Merge(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

---------------------------------------------------------------------------
-- Évènements du jeu
---------------------------------------------------------------------------
local frame = CreateFrame("Frame")
ns.frame = frame
local evtHandlers = {}

function ns.RegisterEvent(evt, fn)
    evtHandlers[evt] = evtHandlers[evt] or {}
    table.insert(evtHandlers[evt], fn)
    frame:RegisterEvent(evt)
end

frame:SetScript("OnEvent", function(_, evt, ...)
    local list = evtHandlers[evt]
    if not list then return end
    for i = 1, #list do list[i](evt, ...) end
end)

ns.RegisterEvent("ADDON_LOADED", function(_, name)
    if name ~= ADDON then return end
    HoneyLedgerDB = HoneyLedgerDB or {}
    ns.Migrations.Run(HoneyLedgerDB)                 -- 1. convertit les anciennes données
    Merge(HoneyLedgerDB, defaults)                   -- 2. ajoute les réglages manquants
    ns.Migrations.Sanitize(HoneyLedgerDB, defaults)  -- 3. répare les valeurs invalides
    ns.DB = HoneyLedgerDB
    ns.Bus:Fire("LOADED")
end)

local function UpdateZone()
    local z = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText())
    if z and z ~= "" then ns.zone = z end
end
ns.RegisterEvent("ZONE_CHANGED_NEW_AREA", UpdateZone)
ns.RegisterEvent("PLAYER_ENTERING_WORLD", UpdateZone)

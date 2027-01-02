-- Honey Ledger : version des données sauvegardées (HoneyLedgerDB).
--
-- Les données gardent le numéro du format dans lequel elles ont été écrites (DB.schema).
-- Quand le format change, on ajoute une étape de conversion ci-dessous et on monte SCHEMA :
-- au chargement, les données d'un joueur passent par toutes les étapes qui leur manquent,
-- dans l'ordre, au lieu de casser son historique.
--
-- Pour ajouter une étape :
--   1. monter SCHEMA de 1 ;
--   2. écrire steps[SCHEMA] = function(db) ... end, qui convertit du format SCHEMA - 1 vers SCHEMA ;
--   3. l'étape doit pouvoir être rejouée sans dégât (si elle plante à mi-chemin, elle sera relancée) ;
--   4. ajouter un test dans tests/scenario.lua avec des données à l'ancien format.
local _, ns = ...
local Migrations = {}
ns.Migrations = Migrations

local SCHEMA = 1
Migrations.SCHEMA = SCHEMA

local steps = {}
Migrations.steps = steps

-- 0 -> 1 : données écrites avant la 0.4.4, sans numéro de format.
-- Le thème "light" a été retiré en 0.4.2 ; le nom d'objectif n'est plus utilisé depuis la 0.4.1.
steps[1] = function(db)
    if db.settings and db.settings.theme == "light" then db.settings.theme = "night" end
    if type(db.goal) == "table" then db.goal.name = nil end
end

-- Met les données au format actuel. Renvoie "new", "ok", "migrated", "newer" ou "error".
function Migrations.Run(db)
    if db.schema == nil and next(db) == nil then   -- première installation
        db.schema = SCHEMA
        return "new"
    end
    local from = tonumber(db.schema) or 0
    if from > SCHEMA then
        -- données écrites par une version plus récente de l'addon : on n'y touche pas
        ns.Util.Print(ns.L.c_db_newer)
        return "newer"
    end
    if from == SCHEMA then return "ok" end
    for v = from + 1, SCHEMA do
        local ok, err = pcall(steps[v], db)
        if not ok then
            -- on s'arrête à la dernière étape réussie : la suivante sera retentée au prochain chargement
            ns.Util.Print(ns.Lf("c_db_error", v, tostring(err)))
            return "error"
        end
        db.schema = v
    end
    return "migrated"
end

-- Répare les réglages abîmés ou inconnus (valeur tapée à la main, ancienne version...).
-- Lancé à chaque chargement, après la fusion des valeurs par défaut.
local VALID = {
    metric = { pnj = true, hv = true, best = true },
    ahSource = { auctionator = true, tsm = true },
    lang = { auto = true, fr = true, en = true },
    theme = { night = true, honey = true, slate = true, cyber = true, kawaii = true, rainbow = true },
    sound = { off = true, kawaii = true, arcade = true, anime = true },
}
function Migrations.Sanitize(db, defaults)
    local s, d = db.settings, defaults.settings
    for key, allowed in pairs(VALID) do
        if not allowed[s[key]] then s[key] = d[key] end
    end
    local scale = tonumber(s.scale)
    s.scale = (scale and scale >= 0.8 and scale <= 1.5) and scale or d.scale
    local cut = tonumber(s.ahCut)
    s.ahCut = (cut and cut >= 0 and cut < 1) and cut or d.ahCut
    local dry = tonumber(s.dryMinutes)
    s.dryMinutes = (dry and dry >= 1 and dry <= 60) and dry or d.dryMinutes
    if not ns.Sounds.ValidLevels(s.soundMin, s.soundBig) then s.soundMin, s.soundBig = d.soundMin, d.soundBig end
    if type(s.tsmString) ~= "string" or s.tsmString == "" then s.tsmString = d.tsmString end
    for _, key in ipairs({ "autostart", "pauseResting", "pauseTaxi", "pauseAFK", "pauseDry", "splitInstance",
        "countPushed", "countOpened", "mobTooltip" }) do
        if type(s[key]) ~= "boolean" then s[key] = d[key] end
    end
    if type(db.goal) == "table" and not (tonumber(db.goal.copper) and db.goal.copper > 0) then db.goal = nil end
    if type(db.mobs) ~= "table" then db.mobs = {} end
    for npc, m in pairs(db.mobs) do
        if type(m) ~= "table" or type(m.kills) ~= "number" or type(m.coin) ~= "number" or type(m.items) ~= "table" then
            db.mobs[npc] = nil
        end
    end
    if type(db.history) ~= "table" then db.history = {} end
end

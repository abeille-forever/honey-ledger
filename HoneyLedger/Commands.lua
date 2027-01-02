-- Honey Ledger : commandes /hl (aussi /goldtracker et /fg), en français ET en anglais
local _, ns = ...
local Util, Session, L = ns.Util, ns.Session, ns.L

-- Tous les mots acceptés pour chaque commande (accents et majuscules ignorés)
local ALIASES = {
    bar      = { "barre", "bar", "compact" },
    minimap  = { "minimap", "minicarte", "carte", "bouton", "button", "icon", "icone" },
    start    = { "demarrer", "start", "begin", "commencer", "lancer" },
    pause    = { "pause", "reprendre", "resume", "continuer" },
    stop     = { "terminer", "stop", "end", "finish", "fin", "finir" },
    discard  = { "annuler", "cancel", "discard", "abandon", "abandonner" },
    reset    = { "reset", "reinit", "reinitialiser", "raz", "restart", "recommencer" },
    goal     = { "objectif", "goal", "but", "target" },
    source   = { "source" },
    cut      = { "commission", "cut", "fee", "tax", "taxe", "frais" },
    auto     = { "auto", "automatique" },
    rest     = { "repos", "rest", "resting" },
    dry      = { "sansbutin", "noloot", "dry" },
    mobs     = { "monstre", "monstres", "mob", "mobs", "monster", "monsters" },
    opened   = { "caisses", "caisse", "crates", "crate", "opened", "ouverts" },
    received = { "recus", "recu", "received", "pushed" },
    status   = { "etat", "status", "state", "info" },
    lang     = { "lang", "langue", "language" },
    version  = { "version", "ver", "v" },
    theme    = { "theme", "themes", "skin", "apparence" },
    sound    = { "sound", "sounds", "son", "sons" },
    size     = { "size", "scale", "taille", "echelle" },
    help     = { "aide", "help", "?", "h" },
}

local lookup = {}
for canon, words in pairs(ALIASES) do
    lookup[canon] = canon
    for _, w in ipairs(words) do lookup[w] = canon end
end

local function Normalize(s)
    s = (s or ""):lower()
    local map = {
        ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e",
        ["à"] = "a", ["â"] = "a", ["ä"] = "a",
        ["î"] = "i", ["ï"] = "i", ["ô"] = "o", ["ö"] = "o",
        ["ù"] = "u", ["û"] = "u", ["ü"] = "u", ["ç"] = "c",
    }
    for from, to in pairs(map) do s = s:gsub(from, to) end
    return s
end

local function Is(word, list)
    for i = 1, #list do if word == list[i] then return true end end
    return false
end

local YES  = { "on", "oui", "yes", "y", "o", "1", "true", "activer", "enable" }
local NO   = { "off", "non", "no", "n", "0", "false", "desactiver", "disable" }
local GOAL_OFF  = { "stop", "off", "retirer", "remove", "supprimer", "delete", "clear", "arreter", "enlever" }
local GOAL_ZERO = { "zero", "reset", "reinit", "restart", "raz" }
local ALL_WORDS = { "all", "tout", "tous", "everything", "history", "historique" }

local function OnOff(word)
    if Is(word, YES) then return true end
    if Is(word, NO) then return false end
    return nil
end

local function Handle(msg)
    local DB = ns.DB
    if not DB then return end
    local rawCmd, rest = (msg or ""):match("^(%S*)%s*(.-)%s*$")
    local word = Normalize(rawCmd)
    local cmd = (word == "") and "toggle" or lookup[word]
    local restN = Normalize(rest)

    if cmd == "toggle" then
        ns.UI.Toggle()
    elseif cmd == "bar" then
        ns.UI.ToggleCompact()
    elseif cmd == "minimap" then
        ns.UI.ToggleMinimap()
    elseif cmd == "start" then
        if DB.current then Util.Print(L.c_already) else Session.Start() end
    elseif cmd == "pause" then
        if DB.current then Session.Toggle() else Util.Print(L.c_nosession) end
    elseif cmd == "stop" then
        if DB.current then Session.Stop(); Util.Print(L.c_stopped) else Util.Print(L.c_nosession) end
    elseif cmd == "discard" then
        if DB.current then Session.Discard(); Util.Print(L.c_discarded) else Util.Print(L.c_nosession) end
    elseif cmd == "reset" then
        if Is(restN, ALL_WORDS) then
            Session.Discard()
            Session.ClearHistory()
            Util.Print(L.c_reset_all)
        elseif Session.Reset() then
            Util.Print(L.c_reset)
        else
            Util.Print(L.c_nosession)
        end
    elseif cmd == "goal" then
        if Is(restN, GOAL_OFF) then
            DB.goal = nil
            Util.Print(L.c_goal_removed)
        elseif Is(restN, GOAL_ZERO) then
            if DB.goal then DB.goal.since = time(); DB.goal.done = nil end
            Util.Print(L.c_goal_zero)
        else
            local amount = rest:match("^(%d+%.?%d*)")
            if not amount then
                Util.Print(L.c_goal_example)
            else
                DB.goal = { copper = math.floor(tonumber(amount) * 10000), name = "", since = time() }
                Util.Print(ns.Lf("c_goal_set", Util.Money(DB.goal.copper)))
            end
        end
        ns.Bus:Fire("SESSION")
    elseif cmd == "source" then
        local src, extra = rest:match("^(%S*)%s*(.-)$")
        src = Normalize(src)
        if src == "auctionator" or src == "tsm" then
            DB.settings.ahSource = src
            if src == "tsm" and extra ~= "" then DB.settings.tsmString = extra end
            ns.Prices.Flush()
            ns.Stats.Invalidate()
            Util.Print(ns.Lf("c_source_set", src .. (src == "tsm" and (" (" .. DB.settings.tsmString .. ")") or "")))
            ns.Bus:Fire("ITEMS")
        else
            Util.Print(L.c_source_example)
        end
    elseif cmd == "cut" then
        local pct = tonumber((rest:gsub(",", ".")))
        if pct and pct >= 0 and pct < 100 then
            DB.settings.ahCut = pct / 100
            ns.Stats.Invalidate()
            Util.Print(ns.Lf("c_cut_set", pct))
            ns.Bus:Fire("ITEMS")
        else
            Util.Print(L.c_cut_example)
        end
    elseif cmd == "auto" or cmd == "rest" or cmd == "received" or cmd == "opened" then
        local v = OnOff(restN)
        if v == nil then
            Util.Print(ns.Lf("c_onoff", rawCmd))
        else
            local key = ({ auto = "autostart", rest = "pauseResting", received = "countPushed", opened = "countOpened" })[cmd]
            DB.settings[key] = v
            Util.Print(ns.Lf("c_toggled", rawCmd, v and L.word_on or L.word_off))
        end
    elseif cmd == "dry" then
        local v, minutes = OnOff(restN), tonumber((rest:gsub(",", ".")))
        if minutes and minutes >= 1 and minutes <= 60 then
            DB.settings.pauseDry, DB.settings.dryMinutes = true, minutes
            Util.Print(ns.Lf("c_dry_set", minutes))
        elseif v ~= nil then
            DB.settings.pauseDry = v
            Util.Print(ns.Lf("c_toggled", rawCmd, v and L.word_on or L.word_off))
        else
            Util.Print(L.c_dry_example)
        end
        ns.UI.Refresh()
    elseif cmd == "mobs" then
        local v = OnOff(restN)
        if Is(restN, GOAL_ZERO) then
            ns.Mobs.Reset()
            Util.Print(L.c_mobs_reset)
        elseif v ~= nil then
            DB.settings.mobTooltip = v
            Util.Print(ns.Lf("c_toggled", rawCmd, v and L.word_on or L.word_off))
        else
            Util.Print(L.c_mobs_example)
        end
        ns.UI.Refresh()
    elseif cmd == "status" then
        local st = ns.Prices.Status()
        Util.Print(ns.Lf("c_st_auc", st.auctionator and ("|cff55dd77" .. L.word_found .. "|r") or ("|cffee6666" .. L.word_missing .. "|r")))
        Util.Print(ns.Lf("c_st_tsm", st.tsm and ("|cff55dd77" .. L.word_found .. "|r") or ("|cffee6666" .. L.word_missing .. "|r")))
        Util.Print(ns.Lf("c_st_src", DB.settings.ahSource, DB.settings.ahCut * 100))
        Util.Print(ns.Lf("c_st_zone", ns.zone))
        Util.Print(ns.Lf("c_version", ns.version, tostring(ns.DB.schema)))
    elseif cmd == "theme" then
        local names = { night = "night", nuit = "night", honey = "honey", miel = "honey", slate = "slate", ardoise = "slate",
            cyber = "cyber", cyberpunk = "cyber", kawaii = "kawaii", manga = "kawaii",
            rainbow = "rainbow", ["arc-en-ciel"] = "rainbow", arcenciel = "rainbow" }
        local pick = names[restN]
        if pick and ns.UI.SetTheme(pick) then
            Util.Print(ns.Lf("c_theme_set", pick))
        else
            Util.Print(L.c_theme_example)
        end
    elseif cmd == "sound" then
        local min, big = rest:gsub(",", "."):match("^([%d%.]+)%s+([%d%.]+)$")
        if min and ns.Sounds.SetLevels(tonumber(min), tonumber(big)) then
            Util.Print(ns.Lf("c_sound_levels", min, big))
            ns.UI.Refresh()
            return
        end
        local pick = Is(restN, NO) and "off" or (restN == "aucun" and "off") or restN
        if ns.Sounds.Set(pick) then
            Util.Print(ns.Lf("c_sound_set", pick))
            ns.UI.Refresh()
        else
            Util.Print(L.c_sound_example)
        end
    elseif cmd == "size" then
        local v = tonumber((rest:gsub(",", ".")))
        if v and ns.UI.SetScale(v) then
            Util.Print(ns.Lf("c_size_set", v))
        else
            Util.Print(L.c_size_example)
        end
    elseif cmd == "version" then
        Util.Print(ns.Lf("c_version", ns.version, tostring(ns.DB.schema)))
    elseif cmd == "lang" then
        local pick = restN
        if pick == "fr" or pick == "francais" or pick == "french" then pick = "fr"
        elseif pick == "en" or pick == "english" or pick == "anglais" then pick = "en"
        elseif pick == "auto" then pick = "auto"
        else pick = nil end
        if pick then
            DB.settings.lang = pick
            ns.Bus:Fire("LOCALE")
            Util.Print(ns.Lf("c_lang_set", pick))
        else
            Util.Print(L.c_lang_example)
        end
    else
        for line in L.help:gmatch("[^\n]+") do print(line) end
    end
end

SLASH_HONEYLEDGER1 = "/hl"
SLASH_HONEYLEDGER2 = "/honeyledger"
SLASH_HONEYLEDGER3 = "/ledger"
SlashCmdList["HONEYLEDGER"] = Handle

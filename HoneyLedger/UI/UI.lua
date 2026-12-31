-- Honey Ledger : contrôleur de l'interface. Réglages partagés (onglet Options et commandes),
-- ouverture/fermeture, et branchement sur le bus d'événements.
-- Les fenêtres elles-mêmes sont dans Main.lua, Options.lua et Compact.lua.
local _, ns = ...
local UI = {}
ns.UI = UI

local Theme, Util, Stats, L = ns.Theme, ns.Util, ns.Stats, ns.L
local C = Theme.C

local function Settings() return ns.DB.settings end

function UI.SetCompact(on)
    ns.DB.ui.compactShown = on and true or false
    if UI.compact then
        if on then UI.compact:Show() else UI.compact:Hide() end
    end
    UI.RefreshCompact()
end

function UI.SetTheme(name)
    if not Theme.THEMES[name] then return false end
    Settings().theme = name
    UI.ApplyTheme()
    return true
end

function UI.SetScale(scale)
    scale = tonumber(scale)
    if not scale or scale < 0.8 or scale > 1.5 then return false end
    Settings().scale = scale
    UI.ApplyScale()
    return true
end

function UI.ApplyTheme()
    Settings().theme = Theme.Valid(Settings().theme)
    Theme.Set(Settings().theme)
    Theme.Paint()
    if UI.main then
        UI.main.reset:Rearm(false)
        UI.main.opt.clearHist:Rearm(false)
    end
    UI.Refresh()
    UI.RefreshCompact()
end

function UI.ApplyScale()
    local s = Settings().scale or 1
    if UI.main then UI.main:SetScale(s) end
    if UI.compact then UI.compact:SetScale(s) end
end

function UI.PricesChanged()
    ns.Prices.Flush()
    ns.Stats.Invalidate()
    ns.Bus:Fire("ITEMS")
end


UI.Settings = Settings

-- Couleur et texte de l'état de la session (utilisés par la fenêtre et la mini-barre)
function UI.StateColor()
    local s = ns.DB.current
    if not s then return C.muted, L.state_none end
    if s.running then
        local why = ns.Session.AutoPause()
        if why == "afk" then return C.warn, L.state_afk end
        if why == "taxi" then return C.warn, L.state_taxi end
        if why == "dry" then return C.warn, L.state_dry end
        if why == "rest" then return C.warn, L.state_rest end
        return C.good, L.state_run
    end
    return C.warn, L.state_paused
end

-- Prévient une seule fois dans le chat quand l'objectif est atteint (même fenêtre fermée)
local function CheckGoal()
    local goal = ns.DB.goal
    if not goal or goal.done then return end
    local prog = Stats.GoalProgress(ns.DB.settings.metric)
    if prog and prog >= goal.copper then
        goal.done = true
        Util.Print(L.goal_msg)
        ns.Sounds.Play("goal")
    end
end

function UI.Toggle()
    if not UI.main then return end
    if UI.main:IsShown() then UI.main:Hide() else UI.main:Show() end
end

function UI.ToggleCompact()
    UI.SetCompact(not ns.DB.ui.compactShown)
end

ns.Bus:On("LOADED", function()
    ns.DB.settings.theme = Theme.Valid(ns.DB.settings.theme)  -- un ancien thème supprimé retombe sur "night"
    Theme.Set(ns.DB.settings.theme)
    UI.BuildMain()
    UI.BuildCompact()
    UI.BuildMinimap()
    UI.ApplyScale()
    Theme.Paint()
    UI.ApplyLocale()
end)

local function RefreshAll() CheckGoal(); UI.Refresh(); UI.RefreshCompact() end
ns.Bus:On("TICK", RefreshAll)
ns.Bus:On("LOOT", RefreshAll)
ns.Bus:On("SESSION", RefreshAll)
ns.Bus:On("ITEMS", RefreshAll)
ns.Bus:On("LOCALE", function() UI.ApplyLocale() end)

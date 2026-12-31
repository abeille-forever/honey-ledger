-- Honey Ledger : cycle de vie d'une session (démarrer, pause, terminer) + chrono
local _, ns = ...
local Session = {}
ns.Session = Session

local Stats, Bus = ns.Stats, ns.Bus

function Session.Start()
    local DB = ns.DB
    if DB.current then return end
    DB.current = { start = time(), elapsed = 0, running = true, events = {}, zoneSec = {} }
    Session.ResetDry()
    Stats.Invalidate()
    Bus:Fire("SESSION")
end

-- Démarrer s'il n'y a rien, sinon basculer pause / reprise
function Session.Toggle()
    local s = ns.DB.current
    if not s then
        Session.Start()
    else
        s.running = not s.running
        Session.ResetDry()
        Bus:Fire("SESSION")
    end
end

-- Termine la session : elle part dans l'historique (sauf si elle est vide)
function Session.Stop()
    local DB = ns.DB
    local s = DB.current
    if not s then return end
    local st = Stats.Compute(s)
    if #s.events > 0 or s.elapsed > 60 then
        table.insert(DB.history, 1, Stats.Summarize(s, st))
        while #DB.history > 60 do table.remove(DB.history) end
    end
    DB.current = nil
    Stats.Invalidate()
    Bus:Fire("SESSION")
end

-- Abandonne la session en cours sans la garder
function Session.Discard()
    ns.DB.current = nil
    Stats.Invalidate()
    Bus:Fire("SESSION")
end

-- Remet la session en cours à zéro (elle continue de tourner si elle tournait)
function Session.Reset()
    local DB = ns.DB
    local s = DB.current
    if not s then return false end
    DB.current = { start = time(), elapsed = 0, running = s.running, events = {}, zoneSec = {} }
    Session.ResetDry()
    Stats.Invalidate()
    Bus:Fire("SESSION")
    return true
end

function Session.ClearHistory()
    ns.DB.history = {}
    Stats.Invalidate()
    Bus:Fire("SESSION")
end

-- Ajoute un butin au journal. kind : "i" (objet : id, n) ou "c" (pièces : amount)
function Session.Record(kind, id, n, amount)
    local DB = ns.DB
    if not DB.current then
        if not DB.settings.autostart then return end
        Session.Start()
    end
    Session.idle = 0
    Session.ResetDry()
    local evs = DB.current.events
    evs[#evs + 1] = { k = kind, id = id, n = n, a = amount, z = ns.zone }
    Stats.Invalidate()
    Bus:Fire("LOOT")
end

-- Lit une fonction du jeu sans risque. En instance, le client moderne peut rendre des
-- valeurs "secrètes" que les addons n'ont pas le droit de tester ni de comparer :
-- dans ce cas (ou si la fonction n'existe pas), on renvoie nil = "on ne sait pas".
local function Safe(fn, ...)
    if not fn then return nil end
    local v = fn(...)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
Session.Safe = Safe

-- Temps écoulé sans rien ramasser ni combattre, et sa répartition par zone (pour pouvoir le retirer)
local dry, dryZones = 0, {}
function Session.ResetDry() dry, dryZones = 0, {} end
local function DryLimit() return ns.DB.settings.dryMinutes * 60 end

-- Pause automatique : renvoie la raison ("afk", "taxi", "rest" ou "dry"), ou nil si le chrono doit tourner
function Session.AutoPause()
    local set = ns.DB.settings
    if set.pauseAFK and Safe(UnitIsAFK, "player") == true then return "afk" end
    if set.pauseTaxi and Safe(UnitOnTaxi, "player") == true then return "taxi" end
    if set.pauseResting and Safe(IsResting) == true then return "rest" end
    if set.pauseDry and dry >= DryLimit() then return "dry" end
end

-- Une instance = une session : en entrant dans un donjon ou en en sortant, la session en cours
-- part dans l'historique. Une nouvelle commence au premier butin (ou tout de suite sans démarrage auto).
-- Les allers-retours d'un fantôme (mort, course jusqu'au corps) ne coupent rien.
local function InstanceKey()
    if Safe(IsInInstance) ~= true then return "world" end
    local id = select(8, GetInstanceInfo())
    if issecretvalue and issecretvalue(id) then id = "?" end
    return "instance:" .. tostring(id)
end

local lastKey
function Session.OnWorldChange()
    local DB = ns.DB
    if not DB then return end
    local key = InstanceKey()
    local changed = lastKey ~= nil and key ~= lastKey
    lastKey = key
    if not changed or not DB.settings.splitInstance or not DB.current then return end
    if Safe(UnitIsDeadOrGhost, "player") == true then return end
    local wasRunning = DB.current.running
    Session.Stop()
    ns.Util.Print(ns.L.c_split)
    if wasRunning and not DB.settings.autostart then Session.Start() end
end
ns.RegisterEvent("PLAYER_ENTERING_WORLD", function() Session.OnWorldChange() end)

-- Chrono : une fois par seconde, le temps est ajouté à la session et à la zone courante
-- Temps sans rien faire : le jeu ne passe un joueur AFK qu'après 5 minutes d'inactivité.
-- On compte ces secondes "immobiles" pour les retirer quand le statut AFK arrive.
Session.idle = 0
local IDLE_MAX = 330   -- au plus 5 min 30 retirées d'un coup
local wasAFK = false

-- Valeur illisible (secrète) = on considère le joueur actif : on ne retire jamais du temps à tort
local function IsActive()
    local speed = Safe(GetUnitSpeed, "player")
    if type(speed) ~= "number" or speed > 0 then return true end
    local combat = Safe(UnitAffectingCombat, "player")
    if combat == nil or combat == true then return true end
    if Safe(UnitCastingInfo, "player") ~= nil or Safe(UnitChannelInfo, "player") ~= nil then return true end
    return false
end

-- Au passage en AFK, retire de la session les minutes d'inactivité qui l'ont précédé
local function OnAFK(s)
    local cut = math.min(Session.idle, IDLE_MAX, s.elapsed)
    if cut > 0 then
        s.elapsed = s.elapsed - cut
        Session.ResetDry()   -- ces minutes sont déjà retirées
        local z = s.zoneSec[ns.zone]
        if z then s.zoneSec[ns.zone] = math.max(0, z - cut) end
    end
    Session.idle = 0
end

-- Pause sans butin : seulement en extérieur. En donjon ou en raid, on passe souvent plus de
-- cinq minutes sans rien ramasser et ce temps fait partie du run. Un combat relance le compteur.
-- Valeur illisible (secrète) = on ne met pas en pause.
local function DryApplies()
    return ns.DB.settings.pauseDry and Safe(IsInInstance) == false and Safe(UnitAffectingCombat, "player") == false
end

-- Ajoute du temps sans butin ; une fois la limite atteinte, retire ces minutes de la session
local function CountDry(s, delta)
    dry = dry + delta
    dryZones[ns.zone] = (dryZones[ns.zone] or 0) + delta
    if dry < DryLimit() then return end
    s.elapsed = math.max(0, s.elapsed - dry)
    for zone, sec in pairs(dryZones) do
        s.zoneSec[zone] = math.max(0, (s.zoneSec[zone] or 0) - sec)
    end
    dryZones = {}
end

local driver = CreateFrame("Frame")
local acc, last = 0, nil
driver:SetScript("OnUpdate", function(_, dt)
    acc = acc + dt
    if acc < 1 then return end
    local now = GetTime()
    local delta = last and (now - last) or acc
    last, acc = now, 0
    local DB = ns.DB
    if not DB then return end
    local s = DB.current
    if dry > 0 and not DryApplies() then Session.ResetDry() end
    local why = s and Session.AutoPause()
    local afk = why == "afk"
    if s and afk and not wasAFK and s.running then OnAFK(s) end
    wasAFK = afk
    if s and s.running and not why then
        if delta > 5 then delta = 1 end -- gros saut (écran de chargement) : on ne gonfle pas le temps
        s.elapsed = s.elapsed + delta
        s.zoneSec[ns.zone] = (s.zoneSec[ns.zone] or 0) + delta
        if IsActive() then Session.idle = 0 else Session.idle = Session.idle + delta end
        if DryApplies() then CountDry(s, delta) end
    else
        Session.idle = 0
    end
    Bus:Fire("TICK")
end)

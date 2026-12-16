-- Honey Ledger : cycle de vie d'une session (démarrer, pause, terminer) + chrono
local _, ns = ...
local Session = {}
ns.Session = Session

local Stats, Bus = ns.Stats, ns.Bus

function Session.Start()
    local DB = ns.DB
    if DB.current then return end
    DB.current = { start = time(), elapsed = 0, running = true, events = {}, zoneSec = {} }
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
    local evs = DB.current.events
    evs[#evs + 1] = { k = kind, id = id, n = n, a = amount, z = ns.zone }
    Stats.Invalidate()
    Bus:Fire("LOOT")
end

-- Chrono : une fois par seconde, le temps est ajouté à la session et à la zone courante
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
    if s and s.running and not (DB.settings.pauseResting and IsResting and IsResting()) then
        if delta > 5 then delta = 1 end -- gros saut (écran de chargement) : on ne gonfle pas le temps
        s.elapsed = s.elapsed + delta
        s.zoneSec[ns.zone] = (s.zoneSec[ns.zone] or 0) + delta
    end
    Bus:Fire("TICK")
end)

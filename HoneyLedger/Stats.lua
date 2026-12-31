-- Honey Ledger : calculs (valeurs, catégories, spots, objectif). Aucun affichage ici.
local _, ns = ...
local Stats = {}
ns.Stats = Stats

local Items = ns.Items

-- Valeur d'un ensemble selon la métrique choisie : "pnj", "hv" ou "best".
-- t = {coin, pnj, hv, best} (les catégories n'ont pas de champ coin).
function Stats.Pick(t, metric)
    return (t.coin or 0) + (t[metric] or 0)
end

-- Valeur d'un seul objet (cuivre) : la meilleure entre le marchand et l'HV, taxe retirée
function Stats.UnitValue(id)
    local rec = Items.Get(id)
    local ah = ns.Prices.GetAH(id) or 0
    return math.max(rec and rec.vendor or 0, ah * (1 - (ns.DB.settings.ahCut or 0)))
end

-- Or par heure (nil tant que la session est trop courte pour être parlante)
function Stats.Rate(total, sec)
    if not sec or sec < 10 then return nil end
    return total / (sec / 3600)
end

-- Calcule tout depuis le journal d'évènements d'une session.
function Stats.Compute(sess)
    local DB = ns.DB
    local cut = DB.settings.ahCut or 0
    local r = { coin = 0, pnj = 0, hv = 0, best = 0, count = 0, missing = 0, cats = {}, zones = {}, items = {} }
    for _, c in ipairs(Items.CATS) do
        r.cats[c.key] = { n = 0, pnj = 0, hv = 0, best = 0 }
    end

    local function Zone(name)
        local z = r.zones[name]
        if not z then
            z = { sec = (sess.zoneSec and sess.zoneSec[name]) or 0, coin = 0, pnj = 0, hv = 0, best = 0 }
            r.zones[name] = z
        end
        return z
    end

    local tally = {}
    for _, ev in ipairs(sess.events) do
        local zn = ev.z or "?"
        if ev.k == "c" then
            r.coin = r.coin + ev.a
            Zone(zn).coin = Zone(zn).coin + ev.a
            local c = r.cats.coin
            c.n = c.n + 1
            c.pnj, c.hv, c.best = c.pnj + ev.a, c.hv + ev.a, c.best + ev.a
        else
            local t = tally[ev.id]
            if not t then t = { n = 0, zones = {} }; tally[ev.id] = t end
            t.n = t.n + ev.n
            t.zones[zn] = (t.zones[zn] or 0) + ev.n
        end
    end

    for id, t in pairs(tally) do
        local rec = Items.Get(id)
        if not rec then
            r.missing = r.missing + t.n
        else
            local v = rec.vendor or 0
            local ah = ns.Prices.GetAH(id)
            local hvU = ah and (ah * (1 - cut)) or v
            local bestU = math.max(v, hvU)
            r.pnj, r.hv, r.best = r.pnj + v * t.n, r.hv + hvU * t.n, r.best + bestU * t.n
            r.count = r.count + t.n
            local c = r.cats[Items.Category(rec)]
            c.n = c.n + t.n
            c.pnj, c.hv, c.best = c.pnj + v * t.n, c.hv + hvU * t.n, c.best + bestU * t.n
            for zn, cnt in pairs(t.zones) do
                local z = Zone(zn)
                z.pnj, z.hv, z.best = z.pnj + v * cnt, z.hv + hvU * cnt, z.best + bestU * cnt
            end
            r.items[#r.items + 1] = { id = id, n = t.n, pnj = v * t.n, hv = hvU * t.n, best = bestU * t.n, hasAH = ah ~= nil }
        end
    end

    for name in pairs(sess.zoneSec or {}) do Zone(name) end
    return r
end

-- Résultat mis en cache : recalculé après un butin, et au plus toutes les 5 s sinon.
local cache, dirty, stamp = nil, true, 0

function Stats.Invalidate() dirty = true end

function Stats.Empty()
    return Stats.Compute({ events = {}, zoneSec = {} })
end

function Stats.GetCurrent()
    local s = ns.DB and ns.DB.current
    if not s then return Stats.Empty() end
    local now = GetTime()
    if dirty or not cache or now - stamp > 5 then
        cache = Stats.Compute(s)
        dirty, stamp = false, now
    end
    return cache
end

-- Résumé figé d'une session terminée (c'est ce qui va dans l'historique)
function Stats.Summarize(sess, st)
    table.sort(st.items, function(a, b) return a.best > b.best end)
    local top = {}
    for i = 1, math.min(8, #st.items) do
        top[i] = { id = st.items[i].id, n = st.items[i].n, best = st.items[i].best }
    end
    local mainZone, mainSec = "?", -1
    for name, z in pairs(st.zones) do
        if z.sec > mainSec then mainZone, mainSec = name, z.sec end
    end
    return {
        start = sess.start, stop = time(), elapsed = sess.elapsed,
        coin = st.coin, pnj = st.pnj, hv = st.hv, best = st.best, count = st.count,
        zones = st.zones, top = top, mainZone = mainZone,
    }
end

-- Comparaison des spots : toutes les sessions passées + la session en cours
-- Spots : une zone apparaît après SPOT_MIN_SHOW secondes de farm, mais elle n'est classée
-- qu'après SPOT_MIN_RANK secondes. En dessous, un seul gros loot chanceux fausserait l'or par heure.
Stats.SPOT_MIN_SHOW = 120
Stats.SPOT_MIN_RANK = 600

-- Renvoie les zones triées : d'abord celles qui ont assez de données (reliable = true),
-- de la plus rentable à la moins rentable, puis les autres. Les zones où rien n'a de valeur sont omises.
function Stats.Spots(metric)
    local DB = ns.DB
    local agg = {}
    local function Add(zones)
        for name, z in pairs(zones) do
            local a = agg[name]
            if not a then a = { sec = 0, coin = 0, pnj = 0, hv = 0, best = 0, n = 0 }; agg[name] = a end
            a.sec, a.coin = a.sec + z.sec, a.coin + z.coin
            a.pnj, a.hv, a.best = a.pnj + z.pnj, a.hv + z.hv, a.best + z.best
            a.n = a.n + 1
        end
    end
    for _, h in ipairs(DB.history) do Add(h.zones or {}) end
    if DB.current then Add(Stats.GetCurrent().zones) end

    local list = {}
    for name, a in pairs(agg) do
        if a.sec >= Stats.SPOT_MIN_SHOW and name ~= "?" then
            a.name = name
            a.total = Stats.Pick(a, metric)
            a.gph = a.total / (a.sec / 3600)
            a.reliable = a.sec >= Stats.SPOT_MIN_RANK
            if a.total > 0 then list[#list + 1] = a end
        end
    end
    table.sort(list, function(x, y)
        if x.reliable ~= y.reliable then return x.reliable end
        return x.gph > y.gph
    end)
    return list
end

-- Progression vers l'objectif : tout ce qui a été farmé depuis sa création
function Stats.GoalProgress(metric)
    local DB = ns.DB
    local g = DB.goal
    if not g then return nil end
    local sum = 0
    for _, h in ipairs(DB.history) do
        if h.start >= g.since then sum = sum + Stats.Pick(h, metric) end
    end
    if DB.current then sum = sum + Stats.Pick(Stats.GetCurrent(), metric) end
    return sum, g
end

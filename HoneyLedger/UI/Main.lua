-- Honey Ledger : fenêtre principale (carte or/heure, onglets Session, Spots, Historique, Options, objectif).
-- Elle n'affiche que ce que Stats calcule.
local _, ns = ...
local UI, Util, Stats, Session, Items, L = ns.UI, ns.Util, ns.Stats, ns.Session, ns.Items, ns.L
local C = ns.Theme.C
local W, H, PAD, ROW_W = ns.Widgets.W, ns.Widgets.H, ns.Widgets.PAD, ns.Widgets.ROW_W
local Wd = ns.Widgets
local Backdrop, Tex, Text, Button, ConfirmButton = Wd.Backdrop, Wd.Tex, Wd.Text, Wd.Button, Wd.ConfirmButton
local Row, SetBar, SavePos, RestorePos = Wd.Row, Wd.SetBar, Wd.SavePos, Wd.RestorePos

local METRICS = {
    { key = "pnj",  lk = "m_pnj",  dk = "m_pnj_d",  w = 58 },
    { key = "hv",   lk = "m_hv",   dk = "m_hv_d",   w = 40 },
    { key = "best", lk = "m_best", dk = "m_best_d", w = 56 },
}
local TABS = {
    { "session", "tab_session" }, { "spots", "tab_spots" },
    { "history", "tab_history" }, { "options", "tab_options" },
}

function UI.BuildMain()
    local f = CreateFrame("Frame", "HoneyLedgerMain", UIParent, "BackdropTemplate")
    UI.main = f
    f:SetSize(W, H)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    Backdrop(f, "bg", "line")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SavePos(self, "main") end)
    f:Hide()
    tinsert(UISpecialFrames, "HoneyLedgerMain")
    f:SetScript("OnShow", function() UI.Refresh() end)

    local accent = f:CreateTexture(nil, "ARTWORK")
    accent:SetPoint("TOPLEFT", 1, -1)
    accent:SetPoint("TOPRIGHT", -1, -1)
    accent:SetHeight(2)
    ns.Theme.reg.grad[#ns.Theme.reg.grad + 1] = accent

    -- Dessin de fond des thèmes fantaisie (caché dans les thèmes sobres)
    f.art = f:CreateTexture(nil, "BACKGROUND", nil, 2)
    f.art:SetPoint("TOPLEFT", 1, -1)
    f.art:SetPoint("BOTTOMRIGHT", -1, 1)
    ns.Theme.reg.art[#ns.Theme.reg.art + 1] = f.art
    f:SetScript("OnUpdate", ns.Theme.Cycle)

    -- En-tête : titre et boutons de session
    local title = Text(f, 14, "text", "LEFT", true)
    title:SetPoint("TOPLEFT", PAD, -14)
    title:SetText("Honey")
    local title2 = Text(f, 14, "title", "LEFT", true)
    title2:SetPoint("LEFT", title, "RIGHT", 4, 0)
    title2:SetText("Ledger")

    f.close = Button(f, "×", 24, 22, function() f:Hide() end)
    f.close:SetPoint("TOPRIGHT", -10, -10)
    f.reset = ConfirmButton(f, "btn_reset", 62, 22, function()
        if not Session.Reset() then ns.Util.Print(L.c_nosession) end
    end)
    f.reset:SetPoint("RIGHT", f.close, "LEFT", -6, 0)
    f.stop = Button(f, L.btn_stop, 74, 22, function() Session.Stop() end)
    f.stop:SetPoint("RIGHT", f.reset, "LEFT", -6, 0)
    f.pause = Button(f, L.btn_start, 84, 22, function() Session.Toggle() end)
    f.pause:SetPoint("RIGHT", f.stop, "LEFT", -6, 0)

    -- Carte principale : or par heure
    local hero = CreateFrame("Frame", nil, f, "BackdropTemplate")
    f.hero = hero
    hero:SetSize(ROW_W, 96)
    hero:SetPoint("TOPLEFT", PAD, -46)
    Backdrop(hero, "panel", "line")

    hero.cap = Text(hero, 10, "muted", "LEFT")
    hero.cap:SetPoint("TOPLEFT", 14, -12)

    f.dot = hero:CreateTexture(nil, "OVERLAY")
    f.dot:SetSize(8, 8)
    f.dot:SetPoint("LEFT", hero.cap, "RIGHT", 14, 0)
    f.status = Text(hero, 10, "muted", "LEFT")
    f.status:SetPoint("LEFT", f.dot, "RIGHT", 5, 0)

    hero.rate = Text(hero, 30, "accent", "LEFT", true)
    hero.rate:SetPoint("TOPLEFT", 14, -28)
    hero.suffix = Text(hero, 13, "muted", "LEFT")
    hero.suffix:SetPoint("BOTTOMLEFT", hero.rate, "BOTTOMRIGHT", 5, 5)
    hero.suffix:SetText("/h")
    hero.desc = Text(hero, 10, "muted", "LEFT")
    hero.desc:SetPoint("BOTTOMLEFT", 14, 10)

    hero.chips = {}
    local prev
    for i = #METRICS, 1, -1 do
        local m = METRICS[i]
        local b = Button(hero, L[m.lk], m.w, 18, function()
            ns.DB.settings.metric = m.key
            UI.Refresh()
            UI.RefreshCompact()
        end)
        if prev then b:SetPoint("RIGHT", prev, "LEFT", -4, 0) else b:SetPoint("TOPRIGHT", -12, -10) end
        hero.chips[m.key] = b
        prev = b
    end

    hero.totalCap = Text(hero, 10, "muted", "RIGHT")
    hero.totalCap:SetPoint("TOPRIGHT", -14, -42)
    hero.total = Text(hero, 14, "text", "RIGHT")
    hero.total:SetPoint("TOPRIGHT", -14, -55)
    hero.time = Text(hero, 10, "muted", "RIGHT")
    hero.time:SetPoint("BOTTOMRIGHT", -14, 10)

    -- Onglets (4 onglets : 4 x 108 + 3 x 6 = 450)
    f.tabs = {}
    for i, def in ipairs(TABS) do
        local b = Button(f, L[def[2]], 108, 24, function() UI.SetTab(def[1]) end)
        b:SetPoint("TOPLEFT", PAD + (i - 1) * 114, -150)
        f.tabs[def[1]] = b
    end

    -- Contenu
    local content = CreateFrame("Frame", nil, f)
    content:SetSize(ROW_W, 304)
    content:SetPoint("TOPLEFT", PAD, -182)
    f.content = content

    -- Onglet Session
    local p1 = CreateFrame("Frame", nil, content)
    p1:SetAllPoints()
    f.pSession = p1
    p1.cats = {}
    for i, cat in ipairs(Items.CATS) do
        local r = Row(p1, 20)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * 20)
        r.icon:SetSize(8, 8)
        r.icon:SetColorTexture(cat.color[1], cat.color[2], cat.color[3], 1)
        p1.cats[i] = r
    end
    p1.topTitle = Text(p1, 10, "muted", "LEFT")
    p1.topTitle:SetPoint("TOPLEFT", 6, -146)
    p1.top = {}
    for i = 1, 4 do
        local r = Row(p1, 20)
        r:SetPoint("TOPLEFT", 0, -160 - (i - 1) * 20)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(self)
            if not self.itemID then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetHyperlink("item:" .. self.itemID)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        p1.top[i] = r
    end

    -- Onglet Spots
    local p2 = CreateFrame("Frame", nil, content)
    p2:SetAllPoints()
    f.pSpots = p2
    p2.hint = Text(p2, 11, "muted", "LEFT")
    p2.hint:SetPoint("TOPLEFT", 6, -6)
    p2.hint:SetWidth(ROW_W - 12)
    p2.hint:SetWordWrap(true)
    p2.rows = {}
    for i = 1, 9 do
        local r = Row(p2, 26)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * 26)
        p2.rows[i] = r
    end

    -- Onglet Historique
    local p3 = CreateFrame("Frame", nil, content)
    p3:SetAllPoints()
    f.pHistory = p3
    p3.hint = Text(p3, 11, "muted", "LEFT")
    p3.hint:SetPoint("TOPLEFT", 6, -6)
    p3.hint:SetWidth(ROW_W - 12)
    p3.hint:SetWordWrap(true)
    p3.rows = {}
    for i = 1, 9 do
        local r = Row(p3, 26)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * 26)
        r.icon:SetSize(1, 1)
        p3.rows[i] = r
    end

    -- Onglet Options
    f.opt = UI.BuildOptions(content, f)

    -- Pied : objectif
    local goal = CreateFrame("Frame", nil, f)
    goal:SetSize(ROW_W, 44)
    goal:SetPoint("TOPLEFT", PAD, -492)
    f.goal = goal
    goal.label = Text(goal, 11, "text", "LEFT")
    goal.label:SetPoint("TOPLEFT", 0, -2)
    goal.value = Text(goal, 11, "accent", "RIGHT")
    goal.value:SetPoint("TOPRIGHT", 0, -2)
    goal.track = goal:CreateTexture(nil, "BACKGROUND")
    goal.track:SetPoint("TOPLEFT", 0, -22)
    goal.track:SetSize(ROW_W, 8)
    Tex(goal.track, "panel")
    goal.fill = goal:CreateTexture(nil, "ARTWORK")
    goal.fill:SetPoint("TOPLEFT", 0, -22)
    goal.fill:SetSize(1, 8)
    Tex(goal.fill, "accent")
    goal.check = goal:CreateTexture(nil, "OVERLAY")
    goal.check:SetSize(16, 16)
    goal.check:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    goal.check:SetPoint("RIGHT", goal.value, "LEFT", -6, 0)
    goal.check:Hide()

    UI.tab = "session"
    RestorePos(f, "main", { "CENTER", "CENTER", 0, 0 })
end

-- Pose tous les textes fixes dans la langue choisie (au chargement et quand la langue change)
function UI.ApplyLocale()
    local f = UI.main
    if not f then return end
    f.stop.text:SetText(L.btn_stop)
    f.reset:Rearm(false)
    f.hero.cap:SetText(L.hero_cap)
    f.hero.totalCap:SetText(L.hero_total)
    for _, m in ipairs(METRICS) do f.hero.chips[m.key].text:SetText(L[m.lk]) end
    for _, def in ipairs(TABS) do f.tabs[def[1]].text:SetText(L[def[2]]) end
    for i, cat in ipairs(Items.CATS) do f.pSession.cats[i].label:SetText(L[cat.lk]) end
    f.pSession.topTitle:SetText(L.top_title)
    f.opt:Relabel()
    UI.Refresh()
    UI.RefreshCompact()
end

function UI.SetTab(name)
    UI.tab = name
    UI.Refresh()
end


local function SortedItems(st, metric)
    local list = {}
    for i, it in ipairs(st.items) do list[i] = it end
    table.sort(list, function(a, b) return a[metric] > b[metric] end)
    return list
end

local function RefreshSession(f, st, metric, total)
    local p = f.pSession
    local sum = math.max(1, total)
    for i, cat in ipairs(Items.CATS) do
        local r, c = p.cats[i], st.cats[cat.key]
        local v = c[metric]
        SetBar(r, v / sum, cat.color)
        r.value:SetText(Util.Money(v))
        r.sub:SetText(cat.key == "coin" and "" or ("×" .. c.n))
    end
    local list = SortedItems(st, metric)
    local top = list[1] and list[1][metric] or 1
    for i = 1, 4 do
        local r, it = p.top[i], list[i]
        if it then
            local rec = Items.Get(it.id)
            r.itemID = it.id
            r.icon:SetSize(14, 14)
            r.icon:SetTexture(rec and rec.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            r.label:SetText(rec and rec.name or "?")
            r.sub:SetText("×" .. it.n)
            r.value:SetText(Util.Money(it[metric]))
            SetBar(r, it[metric] / math.max(1, top), C.accent, 0.12)
            r:Show()
        else
            r.itemID = nil
            r:Hide()
        end
    end
end

local function RefreshSpots(f, metric)
    local p = f.pSpots
    local list = Stats.Spots(metric)
    if #list == 0 then
        p.hint:SetText(L.spots_hint)
        p.hint:Show()
    else
        p.hint:Hide()
    end
    -- la barre de référence est le meilleur spot classé (ou le premier s'il n'y en a aucun)
    local best = list[1] and list[1].gph or 1
    for i = 1, 9 do
        local r, a = p.rows[i], list[i]
        if a then
            local top = (i == 1) and a.reliable
            local icon = top and C.accent or C.muted
            local text = a.reliable and C.text or C.muted
            r.icon:SetSize(8, 8)
            r.icon:SetColorTexture(icon[1], icon[2], icon[3], a.reliable and 1 or 0.5)
            r.label:SetText(a.name)
            r.label:SetTextColor(text[1], text[2], text[3])
            r.value:SetTextColor(text[1], text[2], text[3])
            r.sub:SetText(Util.Duration(a.sec) .. (a.reliable and "" or ("  ·  " .. L.spots_short)))
            r.value:SetText(Util.Money(a.gph) .. "/h")
            SetBar(r, a.gph / math.max(1, best), a.reliable and C.accent or C.muted, top and 0.22 or (a.reliable and 0.10 or 0.05))
            r:Show()
        else
            r:Hide()
        end
    end
end

local function RefreshHistory(f, metric)
    local p = f.pHistory
    local hist = ns.DB.history
    if #hist == 0 then
        p.hint:SetText(L.history_hint)
        p.hint:Show()
    else
        p.hint:Hide()
    end
    local best = 1
    for i = 1, math.min(9, #hist) do
        best = math.max(best, Stats.Pick(hist[i], metric))
    end
    for i = 1, 9 do
        local r, h = p.rows[i], hist[i]
        if h then
            local total = Stats.Pick(h, metric)
            local rate = Stats.Rate(total, h.elapsed)
            r.label:SetText(date("%d/%m  ", h.start) .. (h.mainZone or "?"))
            r.sub:SetText(Util.Duration(h.elapsed) .. "   " .. (rate and (Util.Money(rate) .. "/h") or ""))
            r.value:SetText(Util.Money(total))
            SetBar(r, total / best, C.accent, 0.12)
            r:Show()
        else
            r:Hide()
        end
    end
end

local function RefreshGoal(f, metric)
    local g = f.goal
    local prog, goal = Stats.GoalProgress(metric)
    g.check:Hide()
    if not prog then
        g.label:SetText(L.goal_none)
        g.label:SetTextColor(C.muted[1], C.muted[2], C.muted[3])
        g.value:SetText("")
        g.fill:SetWidth(1)
        return
    end
    local done = prog >= goal.copper
    local col = done and C.good or C.accent
    local frac = math.min(1, prog / math.max(1, goal.copper))
    g.label:SetText(done and L.goal_done or L.goal_title)
    local lc = done and C.good or C.text
    g.label:SetTextColor(lc[1], lc[2], lc[3])
    g.value:SetTextColor(col[1], col[2], col[3])
    g.value:SetText(Util.Money(prog) .. " / " .. Util.Money(goal.copper) .. "  (" .. math.floor(frac * 100) .. " %)")
    ns.Theme.Gradient(g.fill, col, done and C.good or C.accent2)
    g.fill:SetWidth(math.max(1, ROW_W * frac))
    g.check:SetShown(done)
end

function UI.Refresh()
    local f = UI.main
    if not f or not f:IsShown() then return end
    local DB = ns.DB
    local metric = DB.settings.metric
    local s = DB.current
    local st = Stats.GetCurrent()
    local elapsed = s and s.elapsed or 0
    local total = Stats.Pick(st, metric)
    local rate = Stats.Rate(total, elapsed)

    local col, label = UI.StateColor()
    f.dot:SetColorTexture(col[1], col[2], col[3], 1)
    f.status:SetText(label)
    f.pause.text:SetText(not s and L.btn_start or (s.running and L.btn_pause or L.btn_resume))

    f.hero.rate:SetText(rate and Util.Money(rate) or "—")
    f.hero.total:SetText(Util.Money(total))
    f.hero.time:SetText(Util.Duration(elapsed) .. "   ·   " .. ns.Lf("hero_items", st.count))
    for _, m in ipairs(METRICS) do
        f.hero.chips[m.key]:SetActive(m.key == metric)
        if m.key == metric then f.hero.desc:SetText(L[m.dk]) end
    end

    for name, b in pairs(f.tabs) do b:SetActive(name == UI.tab) end
    f.pSession:SetShown(UI.tab == "session")
    f.pSpots:SetShown(UI.tab == "spots")
    f.pHistory:SetShown(UI.tab == "history")
    f.opt:SetShown(UI.tab == "options")
    if UI.tab == "session" then RefreshSession(f, st, metric, total)
    elseif UI.tab == "spots" then RefreshSpots(f, metric)
    elseif UI.tab == "history" then RefreshHistory(f, metric)
    else f.opt:Refresh() end
    RefreshGoal(f, metric)
end

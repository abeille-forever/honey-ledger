-- Honey Ledger : interface (fenêtre principale + mini-barre). Elle n'affiche que ce que Stats calcule.
local _, ns = ...
local UI = {}
ns.UI = UI

local Util, Stats, Session, Items, L = ns.Util, ns.Stats, ns.Session, ns.Items, ns.L

---------------------------------------------------------------------------
-- Style
---------------------------------------------------------------------------
local FONT = STANDARD_TEXT_FONT
local WHITE = "Interface\\Buttons\\WHITE8X8"
local C = {
    bg    = { 0.050, 0.055, 0.070, 0.97 },
    panel = { 0.090, 0.100, 0.125, 1.00 },
    line  = { 0.170, 0.190, 0.230, 1.00 },
    gold  = { 1.00, 0.82, 0.20 },
    text  = { 0.92, 0.93, 0.95 },
    muted = { 0.52, 0.56, 0.63 },
    good  = { 0.35, 0.85, 0.50 },
    warn  = { 0.96, 0.62, 0.30 },
    bad   = { 0.95, 0.40, 0.40 },
}

local W, H, PAD = 480, 486, 14
local ROW_W = W - 2 * PAD
local METRICS = {
    { key = "pnj",  lk = "m_pnj",  dk = "m_pnj_d",  w = 58 },
    { key = "hv",   lk = "m_hv",   dk = "m_hv_d",   w = 40 },
    { key = "best", lk = "m_best", dk = "m_best_d", w = 56 },
}
local TABS = { { "session", "tab_session" }, { "spots", "tab_spots" }, { "history", "tab_history" } }

local function Backdrop(f, bg, border)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
    f:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
end

local function Text(parent, size, color, justify, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, outline and "OUTLINE" or "")
    color = color or C.text
    fs:SetTextColor(color[1], color[2], color[3])
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

local function Button(parent, label, w, h, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h)
    Backdrop(b, C.panel, C.line)
    b.text = Text(b, 11, C.text, "CENTER")
    b.text:SetPoint("CENTER")
    b.text:SetText(label)
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(C.gold[1], C.gold[2], C.gold[3], 1) end)
    b:SetScript("OnLeave", function(self)
        local bc = self.active and C.gold or C.line
        self:SetBackdropBorderColor(bc[1], bc[2], bc[3], 1)
    end)
    b:SetScript("OnClick", onClick)
    function b:SetActive(on)
        self.active = on
        local col = on and C.gold or C.text
        self.text:SetTextColor(col[1], col[2], col[3])
        local bc = on and C.gold or C.line
        self:SetBackdropBorderColor(bc[1], bc[2], bc[3], 1)
    end
    return b
end

-- Bouton à double clic : le premier clic demande "Sûr ?", le second exécute (3 s pour confirmer)
local function ConfirmButton(parent, labelKey, w, h, action)
    local b = Button(parent, L[labelKey], w, h, nil)
    b.labelKey = labelKey
    b.armed = false
    function b:Rearm(on)
        self.armed = on
        self.text:SetText(on and L.btn_confirm or L[self.labelKey])
        local col = on and C.bad or C.text
        self.text:SetTextColor(col[1], col[2], col[3])
    end
    b:SetScript("OnClick", function(self)
        if self.armed then
            self:Rearm(false)
            action()
        else
            self:Rearm(true)
            C_Timer.After(3, function() if self.armed then self:Rearm(false) end end)
        end
    end)
    return b
end

-- Ligne avec barre de fond proportionnelle (catégories, spots, historique, objets)
local function Row(parent, h)
    local r = CreateFrame("Frame", nil, parent)
    r:SetSize(ROW_W, h)
    r.bar = r:CreateTexture(nil, "BACKGROUND")
    r.bar:SetPoint("LEFT", 0, 0)
    r.bar:SetHeight(h - 3)
    r.bar:SetWidth(1)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(h - 6, h - 6)
    r.icon:SetPoint("LEFT", 6, 0)
    r.label = Text(r, 11, C.text, "LEFT")
    r.label:SetPoint("LEFT", r.icon, "RIGHT", 7, 0)
    r.label:SetWidth(200)
    r.label:SetWordWrap(false)
    r.value = Text(r, 11, C.text, "RIGHT")
    r.value:SetPoint("RIGHT", -8, 0)
    r.sub = Text(r, 10, C.muted, "RIGHT")
    r.sub:SetPoint("RIGHT", r.value, "LEFT", -10, 0)
    return r
end

local function SetBar(r, frac, color, alpha)
    frac = math.max(0, math.min(1, frac or 0))
    r.bar:SetWidth(math.max(1, ROW_W * frac))
    r.bar:SetColorTexture(color[1], color[2], color[3], alpha or 0.18)
end

local function SavePos(f, key)
    local p, _, rp, x, y = f:GetPoint()
    ns.DB.ui[key] = { p, rp, x, y }
end

local function RestorePos(f, key, default)
    local p = ns.DB.ui[key]
    f:ClearAllPoints()
    if p then
        f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else
        f:SetPoint(default[1], UIParent, default[2], default[3], default[4])
    end
end

---------------------------------------------------------------------------
-- Fenêtre principale
---------------------------------------------------------------------------
function UI.BuildMain()
    local f = CreateFrame("Frame", "HoneyLedgerMain", UIParent, "BackdropTemplate")
    UI.main = f
    f:SetSize(W, H)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    Backdrop(f, C.bg, C.line)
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
    accent:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)

    -- En-tête : titre et boutons de session
    local title = Text(f, 14, C.text, "LEFT", true)
    title:SetPoint("TOPLEFT", PAD, -14)
    title:SetText("Honey |cffffd133Ledger|r")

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
    Backdrop(hero, C.panel, C.line)

    hero.cap = Text(hero, 10, C.muted, "LEFT")
    hero.cap:SetPoint("TOPLEFT", 14, -12)

    f.dot = hero:CreateTexture(nil, "OVERLAY")
    f.dot:SetSize(8, 8)
    f.dot:SetPoint("LEFT", hero.cap, "RIGHT", 14, 0)
    f.status = Text(hero, 10, C.muted, "LEFT")
    f.status:SetPoint("LEFT", f.dot, "RIGHT", 5, 0)

    hero.rate = Text(hero, 30, C.gold, "LEFT", true)
    hero.rate:SetPoint("TOPLEFT", 14, -28)
    hero.suffix = Text(hero, 13, C.muted, "LEFT")
    hero.suffix:SetPoint("BOTTOMLEFT", hero.rate, "BOTTOMRIGHT", 5, 5)
    hero.suffix:SetText("/h")
    hero.desc = Text(hero, 10, C.muted, "LEFT")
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

    hero.totalCap = Text(hero, 10, C.muted, "RIGHT")
    hero.totalCap:SetPoint("TOPRIGHT", -14, -42)
    hero.total = Text(hero, 14, C.text, "RIGHT")
    hero.total:SetPoint("TOPRIGHT", -14, -55)
    hero.time = Text(hero, 10, C.muted, "RIGHT")
    hero.time:SetPoint("BOTTOMRIGHT", -14, 10)

    -- Onglets
    f.tabs = {}
    for i, def in ipairs(TABS) do
        local b = Button(f, L[def[2]], 110, 24, function() UI.SetTab(def[1]) end)
        b:SetPoint("TOPLEFT", PAD + (i - 1) * 116, -150)
        f.tabs[def[1]] = b
    end
    f.clearHist = ConfirmButton(f, "btn_clear", 140, 24, function() Session.ClearHistory() end)
    f.clearHist:SetPoint("TOPRIGHT", -PAD, -150)

    -- Contenu
    local content = CreateFrame("Frame", nil, f)
    content:SetSize(ROW_W, 244)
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
    p1.topTitle = Text(p1, 10, C.muted, "LEFT")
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
    p2.hint = Text(p2, 11, C.muted, "LEFT")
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
    p3.hint = Text(p3, 11, C.muted, "LEFT")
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

    -- Pied : objectif
    local goal = CreateFrame("Frame", nil, f)
    goal:SetSize(ROW_W, 44)
    goal:SetPoint("TOPLEFT", PAD, -432)
    f.goal = goal
    goal.label = Text(goal, 11, C.text, "LEFT")
    goal.label:SetPoint("TOPLEFT", 0, -2)
    goal.value = Text(goal, 11, C.gold, "RIGHT")
    goal.value:SetPoint("TOPRIGHT", 0, -2)
    goal.track = goal:CreateTexture(nil, "BACKGROUND")
    goal.track:SetPoint("TOPLEFT", 0, -22)
    goal.track:SetSize(ROW_W, 8)
    goal.track:SetColorTexture(C.panel[1], C.panel[2], C.panel[3], 1)
    goal.fill = goal:CreateTexture(nil, "ARTWORK")
    goal.fill:SetPoint("TOPLEFT", 0, -22)
    goal.fill:SetSize(1, 8)
    goal.fill:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)

    UI.tab = "session"
    RestorePos(f, "main", { "CENTER", "CENTER", 0, 0 })
end

-- Pose tous les textes fixes dans la langue choisie (appelé au chargement et quand on change /hl lang)
function UI.ApplyLocale()
    local f = UI.main
    if not f then return end
    f.stop.text:SetText(L.btn_stop)
    f.reset:Rearm(false)
    f.clearHist:Rearm(false)
    f.hero.cap:SetText(L.hero_cap)
    f.hero.totalCap:SetText(L.hero_total)
    for _, m in ipairs(METRICS) do f.hero.chips[m.key].text:SetText(L[m.lk]) end
    for _, def in ipairs(TABS) do f.tabs[def[1]].text:SetText(L[def[2]]) end
    for i, cat in ipairs(Items.CATS) do f.pSession.cats[i].label:SetText(L[cat.lk]) end
    f.pSession.topTitle:SetText(L.top_title)
    UI.Refresh()
    UI.RefreshCompact()
end

function UI.SetTab(name)
    UI.tab = name
    UI.Refresh()
end

---------------------------------------------------------------------------
-- Mini-barre
---------------------------------------------------------------------------
function UI.BuildCompact()
    local c = CreateFrame("Button", "HoneyLedgerCompact", UIParent, "BackdropTemplate")
    UI.compact = c
    c:SetSize(240, 40)
    c:SetFrameStrata("MEDIUM")
    c:SetClampedToScreen(true)
    Backdrop(c, C.bg, C.line)
    c:SetMovable(true)
    c:RegisterForDrag("LeftButton")
    c:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    c.state = c:CreateTexture(nil, "ARTWORK")
    c.state:SetPoint("TOPLEFT", 1, -1)
    c.state:SetPoint("BOTTOMLEFT", 1, 1)
    c.state:SetWidth(3)

    c.rate = Text(c, 15, C.gold, "LEFT", true)
    c.rate:SetPoint("LEFT", 14, 0)
    c.total = Text(c, 11, C.text, "RIGHT")
    c.total:SetPoint("TOPRIGHT", -10, -7)
    c.time = Text(c, 10, C.muted, "RIGHT")
    c.time:SetPoint("BOTTOMRIGHT", -10, 7)

    local moved = false
    c:SetScript("OnDragStart", function(self) moved = true; self:StartMoving() end)
    c:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SavePos(self, "compact") end)
    c:SetScript("OnClick", function(_, button)
        if moved then moved = false; return end
        if button == "RightButton" then Session.Toggle() else UI.Toggle() end
    end)
    c:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine("Honey Ledger", 1, 0.82, 0.2)
        GameTooltip:AddLine(L.tt_open, 0.9, 0.9, 0.9)
        GameTooltip:AddLine(L.tt_pause, 0.9, 0.9, 0.9)
        GameTooltip:AddLine(L.tt_drag, 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)

    RestorePos(c, "compact", { "TOP", "TOP", 0, -120 })
    if ns.DB.ui.compactShown then c:Show() else c:Hide() end
end

---------------------------------------------------------------------------
-- Rafraîchissement
---------------------------------------------------------------------------
local function StateColor()
    local s = ns.DB.current
    if not s then return C.muted, L.state_none end
    if s.running then return C.good, L.state_run end
    return C.warn, L.state_paused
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
            SetBar(r, it[metric] / math.max(1, top), C.gold, 0.12)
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
    local best = list[1] and list[1].gph or 1
    for i = 1, 9 do
        local r, a = p.rows[i], list[i]
        if a then
            r.icon:SetSize(8, 8)
            local col = (i == 1) and C.gold or C.muted
            r.icon:SetColorTexture(col[1], col[2], col[3], 1)
            r.label:SetText(a.name)
            r.sub:SetText(Util.Duration(a.sec))
            r.value:SetText(Util.Money(a.gph) .. "/h")
            SetBar(r, a.gph / math.max(1, best), C.gold, i == 1 and 0.22 or 0.10)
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
            SetBar(r, total / best, C.gold, 0.12)
            r:Show()
        else
            r:Hide()
        end
    end
end

local function RefreshGoal(f, metric)
    local g = f.goal
    local prog, goal = Stats.GoalProgress(metric)
    if not prog then
        g.label:SetText("|cff8a93a3" .. L.goal_none .. "|r")
        g.value:SetText("")
        g.fill:SetWidth(1)
        return
    end
    local frac = math.min(1, prog / math.max(1, goal.copper))
    g.label:SetText(ns.Lf("goal_label", goal.name ~= "" and goal.name or L.goal_unnamed))
    g.value:SetText(Util.Money(prog) .. " / " .. Util.Money(goal.copper) .. "  (" .. math.floor(frac * 100) .. " %)")
    g.fill:SetWidth(math.max(1, ROW_W * frac))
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

    local col, label = StateColor()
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
    f.clearHist:SetShown(UI.tab == "history")
    f.pSession:SetShown(UI.tab == "session")
    f.pSpots:SetShown(UI.tab == "spots")
    f.pHistory:SetShown(UI.tab == "history")
    if UI.tab == "session" then RefreshSession(f, st, metric, total)
    elseif UI.tab == "spots" then RefreshSpots(f, metric)
    else RefreshHistory(f, metric) end
    RefreshGoal(f, metric)
end

function UI.RefreshCompact()
    local c = UI.compact
    if not c or not c:IsShown() then return end
    local DB = ns.DB
    local metric = DB.settings.metric
    local s = DB.current
    local st = Stats.GetCurrent()
    local total = Stats.Pick(st, metric)
    local rate = Stats.Rate(total, s and s.elapsed or 0)
    local col = StateColor()
    c.state:SetColorTexture(col[1], col[2], col[3], 1)
    c.rate:SetText(rate and (Util.Money(rate) .. "/h") or "— /h")
    c.total:SetText(Util.Money(total))
    c.time:SetText(Util.Duration(s and s.elapsed or 0))
end

function UI.Toggle()
    if not UI.main then return end
    if UI.main:IsShown() then UI.main:Hide() else UI.main:Show() end
end

function UI.ToggleCompact()
    local c = UI.compact
    if not c then return end
    if c:IsShown() then c:Hide(); ns.DB.ui.compactShown = false
    else c:Show(); ns.DB.ui.compactShown = true; UI.RefreshCompact() end
end

ns.Bus:On("LOADED", function()
    UI.BuildMain()
    UI.BuildCompact()
    UI.ApplyLocale()
end)

local function RefreshAll() UI.Refresh(); UI.RefreshCompact() end
ns.Bus:On("TICK", RefreshAll)
ns.Bus:On("LOOT", RefreshAll)
ns.Bus:On("SESSION", RefreshAll)
ns.Bus:On("ITEMS", RefreshAll)
ns.Bus:On("LOCALE", UI.ApplyLocale)

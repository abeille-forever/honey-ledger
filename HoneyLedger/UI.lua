-- Honey Ledger : interface (fenêtre principale + mini-barre). Elle n'affiche que ce que Stats calcule.
local _, ns = ...
local UI = {}
ns.UI = UI

local Util, Stats, Session, Items, L = ns.Util, ns.Stats, ns.Session, ns.Items, ns.L

---------------------------------------------------------------------------
-- Thèmes : une palette = un jeu de couleurs. Tout ce qui est dessiné est
-- enregistré avec le NOM d'une couleur ("bg", "accent"...), ce qui permet de
-- changer de thème en direct (Paint recolore tout).
---------------------------------------------------------------------------
local THEMES = {
    night = {
        bg = { 0.050, 0.055, 0.070, 0.97 }, panel = { 0.090, 0.100, 0.125 }, line = { 0.170, 0.190, 0.230 },
        accent = { 1.00, 0.82, 0.20 }, text = { 0.92, 0.93, 0.95 }, muted = { 0.52, 0.56, 0.63 },
        good = { 0.35, 0.85, 0.50 }, warn = { 0.96, 0.62, 0.30 }, bad = { 0.95, 0.40, 0.40 },
    },
    honey = {
        bg = { 0.075, 0.055, 0.035, 0.97 }, panel = { 0.130, 0.095, 0.055 }, line = { 0.300, 0.215, 0.105 },
        accent = { 1.00, 0.74, 0.15 }, text = { 0.96, 0.92, 0.84 }, muted = { 0.64, 0.55, 0.42 },
        good = { 0.55, 0.85, 0.40 }, warn = { 0.96, 0.55, 0.25 }, bad = { 0.95, 0.40, 0.35 },
    },
    slate = {
        bg = { 0.040, 0.060, 0.090, 0.97 }, panel = { 0.070, 0.100, 0.150 }, line = { 0.140, 0.200, 0.280 },
        accent = { 0.35, 0.80, 0.95 }, text = { 0.90, 0.94, 0.98 }, muted = { 0.50, 0.58, 0.68 },
        good = { 0.35, 0.85, 0.55 }, warn = { 0.96, 0.65, 0.30 }, bad = { 0.95, 0.42, 0.42 },
    },
    light = {
        bg = { 0.94, 0.93, 0.90, 0.98 }, panel = { 1.00, 1.00, 1.00 }, line = { 0.80, 0.78, 0.72 },
        accent = { 0.74, 0.46, 0.04 }, text = { 0.12, 0.12, 0.14 }, muted = { 0.40, 0.40, 0.45 },
        good = { 0.10, 0.55, 0.25 }, warn = { 0.80, 0.42, 0.05 }, bad = { 0.80, 0.20, 0.20 },
    },
}
local THEME_ORDER = { "night", "honey", "slate", "light" }

local C = {}  -- palette active (remplie par SetTheme)
local function SetTheme(name)
    local t = THEMES[name] or THEMES.night
    for k, v in pairs(t) do C[k] = v end
end
SetTheme("night")

local reg = { back = {}, text = {}, tex = {} }

local function Paint()
    for _, r in ipairs(reg.back) do
        local b, l = C[r[2]], C[r[3]]
        r[1]:SetBackdropColor(b[1], b[2], b[3], b[4] or 1)
        r[1]:SetBackdropBorderColor(l[1], l[2], l[3], l[4] or 1)
    end
    for _, r in ipairs(reg.text) do
        local c = C[r[2]]
        r[1]:SetTextColor(c[1], c[2], c[3])
    end
    for _, r in ipairs(reg.tex) do
        local c = C[r[2]]
        r[1]:SetColorTexture(c[1], c[2], c[3], r[3] or 1)
    end
end

---------------------------------------------------------------------------
-- Éléments de base
---------------------------------------------------------------------------
local FONT = STANDARD_TEXT_FONT
local WHITE = "Interface\\Buttons\\WHITE8X8"

local W, H, PAD = 480, 486, 14
local ROW_W = W - 2 * PAD
local METRICS = {
    { key = "pnj",  lk = "m_pnj",  dk = "m_pnj_d",  w = 58 },
    { key = "hv",   lk = "m_hv",   dk = "m_hv_d",   w = 40 },
    { key = "best", lk = "m_best", dk = "m_best_d", w = 56 },
}
local TABS = {
    { "session", "tab_session" }, { "spots", "tab_spots" },
    { "history", "tab_history" }, { "options", "tab_options" },
}

local function Backdrop(f, bgKey, borderKey)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    reg.back[#reg.back + 1] = { f, bgKey, borderKey }
    local b, l = C[bgKey], C[borderKey]
    f:SetBackdropColor(b[1], b[2], b[3], b[4] or 1)
    f:SetBackdropBorderColor(l[1], l[2], l[3], l[4] or 1)
end

local function Tex(tex, key, alpha)
    reg.tex[#reg.tex + 1] = { tex, key, alpha }
    local c = C[key]
    tex:SetColorTexture(c[1], c[2], c[3], alpha or 1)
end

local function Text(parent, size, colorKey, justify, outline)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(FONT, size, outline and "OUTLINE" or "")
    colorKey = colorKey or "text"
    reg.text[#reg.text + 1] = { fs, colorKey }
    local c = C[colorKey]
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

local function Button(parent, label, w, h, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h)
    Backdrop(b, "panel", "line")
    b.text = Text(b, 11, "text", "CENTER")
    b.text:SetPoint("CENTER")
    b.text:SetText(label)
    b:SetScript("OnEnter", function(self) local a = C.accent; self:SetBackdropBorderColor(a[1], a[2], a[3], 1) end)
    b:SetScript("OnLeave", function(self)
        local bc = self.active and C.accent or C.line
        self:SetBackdropBorderColor(bc[1], bc[2], bc[3], 1)
    end)
    b:SetScript("OnClick", onClick)
    function b:SetActive(on)
        self.active = on
        local col = on and C.accent or C.text
        self.text:SetTextColor(col[1], col[2], col[3])
        local bc = on and C.accent or C.line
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

-- Groupe de pastilles (un seul choix possible) : langue, thème, taille...
-- defs = { { key = ..., label = "..." ou lk = "clé de traduction", w = largeur }, ... }
local function Chips(parent, x, y, defs, onPick, isActive)
    local g = { buttons = {}, defs = defs }
    local prev
    for i, d in ipairs(defs) do
        local b = Button(parent, d.label or L[d.lk], d.w, 20, function() onPick(d.key) end)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", x, y) end
        g.buttons[i] = b
        prev = b
    end
    function g:Refresh()
        for i, d in ipairs(self.defs) do self.buttons[i]:SetActive(isActive(d.key)) end
    end
    function g:Relabel()
        for i, d in ipairs(self.defs) do if d.lk then self.buttons[i].text:SetText(L[d.lk]) end end
    end
    function g:SetShown(on)
        for _, b in ipairs(self.buttons) do b:SetShown(on and true or false) end
    end
    return g
end

-- Case à cocher
local function Toggle(parent, x, y, labelKey, get, set)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(212, 20)
    b:SetPoint("TOPLEFT", x, y)
    b.box = CreateFrame("Frame", nil, b, "BackdropTemplate")
    b.box:SetSize(14, 14)
    b.box:SetPoint("LEFT", 0, 0)
    Backdrop(b.box, "panel", "line")
    b.tick = b.box:CreateTexture(nil, "OVERLAY")
    b.tick:SetSize(8, 8)
    b.tick:SetPoint("CENTER")
    Tex(b.tick, "accent")
    b.label = Text(b, 11, "text", "LEFT")
    b.label:SetPoint("LEFT", b.box, "RIGHT", 8, 0)
    b.labelKey = labelKey
    b:SetScript("OnClick", function(self) set(not get()); self:Refresh() end)
    function b:Refresh()
        self.tick:SetShown(get() and true or false)
        self.label:SetText(L[self.labelKey])
    end
    return b
end

-- Champ de saisie
local function EditBox(parent, w, h, onEnter)
    local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    e:SetSize(w, h)
    Backdrop(e, "panel", "line")
    e:SetAutoFocus(false)
    e:SetFont(FONT, 11, "")
    e:SetTextInsets(6, 6, 0, 0)
    reg.text[#reg.text + 1] = { e, "text" }
    local c = C.text
    e:SetTextColor(c[1], c[2], c[3])
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus(); if onEnter then onEnter(self) end end)
    return e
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
    r.label = Text(r, 11, "text", "LEFT")
    r.label:SetPoint("LEFT", r.icon, "RIGHT", 7, 0)
    r.label:SetWidth(200)
    r.label:SetWordWrap(false)
    r.value = Text(r, 11, "text", "RIGHT")
    r.value:SetPoint("RIGHT", -8, 0)
    r.sub = Text(r, 10, "muted", "RIGHT")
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
-- Réglages (partagés entre l'onglet Options et les commandes)
---------------------------------------------------------------------------
local function Settings() return ns.DB.settings end

function UI.SetCompact(on)
    ns.DB.ui.compactShown = on and true or false
    if UI.compact then
        if on then UI.compact:Show() else UI.compact:Hide() end
    end
    UI.RefreshCompact()
end

function UI.SetTheme(name)
    if not THEMES[name] then return false end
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
    SetTheme(Settings().theme)
    Paint()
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

local function PricesChanged()
    ns.Prices.Flush()
    ns.Stats.Invalidate()
    ns.Bus:Fire("ITEMS")
end

---------------------------------------------------------------------------
-- Onglet Options
---------------------------------------------------------------------------
local COL_W = 234

local function BuildOptions(content, f)
    local p = CreateFrame("Frame", nil, content)
    p:SetAllPoints()
    p.labels = {}
    p.groups = {}
    p.toggles = {}

    local function Cell(col, row, labelKey)
        local x, y = (col - 1) * COL_W, -(row - 1) * 46
        local fs = Text(p, 10, "muted", "LEFT")
        fs:SetPoint("TOPLEFT", x + 6, y - 2)
        p.labels[#p.labels + 1] = { fs, labelKey }
        return x + 6, y - 18, fs
    end

    -- Colonne de gauche : langue, thème, taille, objectif, données
    local x, y = Cell(1, 1, "opt_language")
    p.groups.lang = Chips(p, x, y, {
        { key = "auto", lk = "opt_auto", w = 56 }, { key = "fr", label = "Français", w = 76 }, { key = "en", label = "English", w = 70 },
    }, function(k)
        Settings().lang = k
        ns.Bus:Fire("LOCALE")
    end, function(k) return (Settings().lang or "auto") == k end)

    x, y = Cell(1, 2, "opt_theme")
    local themeDefs = {}
    local widths = { night = 48, honey = 48, slate = 62, light = 48 }
    for i, name in ipairs(THEME_ORDER) do themeDefs[i] = { key = name, lk = "th_" .. name, w = widths[name] } end
    p.groups.theme = Chips(p, x, y, themeDefs, function(k) UI.SetTheme(k) end,
        function(k) return Settings().theme == k end)

    x, y = Cell(1, 3, "opt_size")
    local sizeDefs = { { key = 0.85, label = "S", w = 36 }, { key = 1, label = "M", w = 36 }, { key = 1.2, label = "L", w = 36 }, { key = 1.4, label = "XL", w = 36 } }
    p.groups.size = Chips(p, x, y, sizeDefs, function(k) UI.SetScale(k) end,
        function(k) return math.abs((Settings().scale or 1) - k) < 0.01 end)

    x, y = Cell(1, 4, "opt_goal")
    local function ApplyGoal()
        local amount = tonumber(((p.goalAmount:GetText() or ""):gsub(",", ".")))
        if amount and amount > 0 then
            ns.DB.goal = { copper = math.floor(amount * 10000), name = "", since = time() }
        end
        p.goalAmount:ClearFocus()
        ns.Bus:Fire("SESSION")
    end
    p.goalAmount = EditBox(p, 80, 22, ApplyGoal)
    p.goalAmount:SetPoint("TOPLEFT", x, y)
    p.goalOk = Button(p, L.opt_ok, 40, 22, ApplyGoal)
    p.goalOk:SetPoint("LEFT", p.goalAmount, "RIGHT", 4, 0)
    p.goalOff = Button(p, "×", 24, 22, function()
        ns.DB.goal = nil
        p.goalAmount:SetText("")
        ns.Bus:Fire("SESSION")
    end)
    p.goalOff:SetPoint("LEFT", p.goalOk, "RIGHT", 4, 0)

    x, y = Cell(1, 5, "opt_data")
    p.clearHist = ConfirmButton(p, "btn_clear", 150, 22, function() Session.ClearHistory() end)
    p.clearHist:SetPoint("TOPLEFT", x, y)
    f.clearHist = p.clearHist

    -- Colonne de droite : prix HV (TSM n'apparaît que s'il est installé), taxe, comportement
    local sx, sy, srcLabel = Cell(2, 1, "opt_source")
    p.groups.source = Chips(p, sx, sy, {
        { key = "auctionator", label = "Auctionator", w = 92 }, { key = "tsm", label = "TSM", w = 50 },
    }, function(k) Settings().ahSource = k; PricesChanged() end,
        function(k) return Settings().ahSource == k end)
    p.srcStatus = Text(p, 11, "good", "LEFT")
    p.srcStatus:SetPoint("TOPLEFT", sx, sy - 4)
    p.srcStatus:SetWidth(COL_W - 16)
    p.srcStatus:SetWordWrap(true)

    local tx, ty2, tsmLabel = Cell(2, 2, "opt_tsm")
    p.tsmLabel = tsmLabel
    p.tsm = EditBox(p, 200, 22, function(e)
        local v = e:GetText() or ""
        if v ~= "" then Settings().tsmString = v; PricesChanged() end
    end)
    p.tsm:SetPoint("TOPLEFT", tx, ty2)

    local function T(i, key, get, set) p.toggles[i] = Toggle(p, COL_W + 6, 0, key, get, set) end
    T(1, "opt_t_fee", function() return (Settings().ahCut or 0) > 0 end,
        function(v) Settings().ahCut = v and 0.05 or 0; PricesChanged() end)
    T(2, "opt_t_auto", function() return Settings().autostart end, function(v) Settings().autostart = v end)
    T(3, "opt_t_rest", function() return Settings().pauseResting end, function(v) Settings().pauseResting = v end)
    T(4, "opt_t_recv", function() return Settings().countPushed end, function(v) Settings().countPushed = v end)
    T(5, "opt_t_bar", function() return ns.DB.ui.compactShown end, function(v) UI.SetCompact(v) end)

    -- Place les cases selon que TSM est présent ou non (sans TSM, le bloc "prix TSM" disparaît)
    local laid
    local function Layout(hasTSM)
        if laid == hasTSM then return end
        laid = hasTSM
        local base = -((hasTSM and 2 or 1) * 46) - 6
        for i, t in ipairs(p.toggles) do
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", p, "TOPLEFT", COL_W + 6, base - (i - 1) * 24)
        end
    end

    -- Les champs de saisie sont remplis à l'ouverture de l'onglet (pas à chaque seconde, pour ne pas effacer ce que tu tapes)
    p:SetScript("OnShow", function()
        p.tsm:SetText(Settings().tsmString or "")
        local g = ns.DB.goal
        p.goalAmount:SetText(g and tostring(g.copper / 10000) or "")
    end)

    function p:Refresh()
        local st = ns.Prices.Status()
        Layout(st.tsm)
        self.groups.source:SetShown(st.tsm)
        self.srcStatus:SetShown(not st.tsm)
        if not st.tsm then
            local ok = st.auctionator
            local c = ok and C.good or C.warn
            self.srcStatus:SetTextColor(c[1], c[2], c[3])
            self.srcStatus:SetText(ok and L.opt_src_ok or L.opt_src_none)
        end
        -- le prix TSM n'a de sens que si TSM est la source choisie : sinon il est grisé
        local on = st.tsm and Settings().ahSource == "tsm"
        self.tsmLabel:SetShown(st.tsm)
        self.tsm:SetShown(st.tsm)
        self.tsm:SetAlpha(on and 1 or 0.35)
        self.tsm:EnableMouse(on and true or false)
        if not on then self.tsm:ClearFocus() end
        for _, g in pairs(self.groups) do g:Refresh() end
        for _, t in ipairs(self.toggles) do t:Refresh() end
    end
    function p:Relabel()
        for _, l in ipairs(self.labels) do l[1]:SetText(L[l[2]]) end
        for _, g in pairs(self.groups) do g:Relabel() end
        self.goalOk.text:SetText(L.opt_ok)
        self.clearHist:Rearm(false)
    end
    return p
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
    Tex(accent, "accent")

    -- En-tête : titre et boutons de session
    local title = Text(f, 14, "text", "LEFT", true)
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
    f.opt = BuildOptions(content, f)

    -- Pied : objectif
    local goal = CreateFrame("Frame", nil, f)
    goal:SetSize(ROW_W, 44)
    goal:SetPoint("TOPLEFT", PAD, -432)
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

---------------------------------------------------------------------------
-- Mini-barre
---------------------------------------------------------------------------
function UI.BuildCompact()
    local c = CreateFrame("Button", "HoneyLedgerCompact", UIParent, "BackdropTemplate")
    UI.compact = c
    c:SetSize(240, 40)
    c:SetFrameStrata("MEDIUM")
    c:SetClampedToScreen(true)
    Backdrop(c, "bg", "line")
    c:SetMovable(true)
    c:RegisterForDrag("LeftButton")
    c:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    c.state = c:CreateTexture(nil, "ARTWORK")
    c.state:SetPoint("TOPLEFT", 1, -1)
    c.state:SetPoint("BOTTOMLEFT", 1, 1)
    c.state:SetWidth(3)

    c.rate = Text(c, 15, "accent", "LEFT", true)
    c.rate:SetPoint("LEFT", 14, 0)
    c.total = Text(c, 11, "text", "RIGHT")
    c.total:SetPoint("TOPRIGHT", -10, -7)
    c.time = Text(c, 10, "muted", "RIGHT")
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
    local best = list[1] and list[1].gph or 1
    for i = 1, 9 do
        local r, a = p.rows[i], list[i]
        if a then
            r.icon:SetSize(8, 8)
            local col = (i == 1) and C.accent or C.muted
            r.icon:SetColorTexture(col[1], col[2], col[3], 1)
            r.label:SetText(a.name)
            r.sub:SetText(Util.Duration(a.sec))
            r.value:SetText(Util.Money(a.gph) .. "/h")
            SetBar(r, a.gph / math.max(1, best), C.accent, i == 1 and 0.22 or 0.10)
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
    g.fill:SetColorTexture(col[1], col[2], col[3], 1)
    g.fill:SetWidth(math.max(1, ROW_W * frac))
    g.check:SetShown(done)
end

-- Prévient une seule fois dans le chat quand l'objectif est atteint (même fenêtre fermée)
local function CheckGoal()
    local goal = ns.DB.goal
    if not goal or goal.done then return end
    local prog = Stats.GoalProgress(ns.DB.settings.metric)
    if prog and prog >= goal.copper then
        goal.done = true
        Util.Print(L.goal_msg)
    end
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
    UI.SetCompact(not ns.DB.ui.compactShown)
end

ns.Bus:On("LOADED", function()
    SetTheme(ns.DB.settings.theme)
    UI.BuildMain()
    UI.BuildCompact()
    UI.ApplyScale()
    Paint()
    UI.ApplyLocale()
end)

local function RefreshAll() CheckGoal(); UI.Refresh(); UI.RefreshCompact() end
ns.Bus:On("TICK", RefreshAll)
ns.Bus:On("LOOT", RefreshAll)
ns.Bus:On("SESSION", RefreshAll)
ns.Bus:On("ITEMS", RefreshAll)
ns.Bus:On("LOCALE", UI.ApplyLocale)

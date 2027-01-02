-- Honey Ledger : onglet Options. Chaque contrôle lit et écrit directement les réglages sauvegardés.
local _, ns = ...
local UI, L, Session = ns.UI, ns.L, ns.Session
local C, THEME_ORDER = ns.Theme.C, ns.Theme.ORDER
local Settings, PricesChanged = UI.Settings, UI.PricesChanged
local Wd = ns.Widgets
local Text, Button, ConfirmButton = Wd.Text, Wd.Button, Wd.ConfirmButton
local Chips, CheckBox, EditBox = Wd.Chips, Wd.CheckBox, Wd.EditBox

local COL_W = 234

function UI.BuildOptions(content, f)
    local p = CreateFrame("Frame", nil, content)
    p:SetAllPoints()
    p.labels = {}
    p.groups = {}
    p.toggles = {}

    -- down : décalage vers le bas en plus de la ligne (les thèmes prennent deux rangées)
    local function Cell(col, row, labelKey, down)
        local x, y = (col - 1) * COL_W, -(row - 1) * 46 - (down or 0)
        local fs = Text(p, 10, "muted", "LEFT")
        fs:SetPoint("TOPLEFT", x + 6, y - 2)
        p.labels[#p.labels + 1] = { fs, labelKey }
        return x + 6, y - 18, fs
    end

    -- Colonne de gauche : langue, thème, sons, taille, objectif, données
    local x, y = Cell(1, 1, "opt_language")
    p.groups.lang = Chips(p, x, y, {
        { key = "auto", lk = "opt_auto", w = 56 }, { key = "fr", label = "Français", w = 76 }, { key = "en", label = "English", w = 70 },
    }, function(k)
        Settings().lang = k
        ns.Bus:Fire("LOCALE")
    end, function(k) return (Settings().lang or "auto") == k end)

    x, y = Cell(1, 2, "opt_theme")
    -- Deux rangées de trois : les sobres, puis les fantaisie
    local themeDefs = { {}, {} }
    for i, name in ipairs(THEME_ORDER) do
        table.insert(themeDefs[i <= 3 and 1 or 2], { key = name, lk = "th_" .. name, w = (i % 3 == 0) and 78 or 62 })
    end
    local function PickTheme(k) UI.SetTheme(k) end
    local function IsTheme(k) return Settings().theme == k end
    p.groups.theme = Chips(p, x, y, themeDefs[1], PickTheme, IsTheme)
    p.groups.themeFun = Chips(p, x, y - 24, themeDefs[2], PickTheme, IsTheme)
    local DOWN = 24

    x, y = Cell(1, 3, "opt_sound", DOWN)
    local soundDefs = {}
    for i, name in ipairs(ns.Sounds.ORDER) do soundDefs[i] = { key = name, lk = "snd_" .. name, w = 50 } end
    p.groups.sound = Chips(p, x, y, soundDefs, function(k) ns.Sounds.Set(k); p.groups.sound:Refresh() end,
        function(k) return Settings().sound == k end)

    -- Seuils en or : petit son dès..., son enjoué dès...
    local function ApplyLevels()
        local function Num(e) return tonumber(((e:GetText() or ""):gsub(",", "."))) end
        ns.Sounds.SetLevels(Num(p.soundMin), Num(p.soundBig))
        p:FillLevels()
    end
    local minLabel = Text(p, 10, "muted", "LEFT")
    minLabel:SetPoint("TOPLEFT", x, y - 28)
    p.labels[#p.labels + 1] = { minLabel, "opt_snd_min" }
    p.soundMin = EditBox(p, 40, 20, ApplyLevels)
    p.soundMin:SetPoint("LEFT", minLabel, "RIGHT", 6, 0)
    local bigLabel = Text(p, 10, "muted", "LEFT")
    bigLabel:SetPoint("LEFT", p.soundMin, "RIGHT", 6, 0)
    p.labels[#p.labels + 1] = { bigLabel, "opt_snd_big" }
    p.soundBig = EditBox(p, 40, 20, ApplyLevels)
    p.soundBig:SetPoint("LEFT", bigLabel, "RIGHT", 6, 0)
    function p:FillLevels()
        self.soundMin:SetText(tostring(Settings().soundMin))
        self.soundBig:SetText(tostring(Settings().soundBig))
    end
    DOWN = DOWN + 24

    x, y = Cell(1, 4, "opt_size", DOWN)
    local sizeDefs = {
        { key = 0.85, label = "S", w = 36 }, { key = 1, label = "M", w = 36 },
        { key = 1.2, label = "L", w = 36 }, { key = 1.4, label = "XL", w = 36 },
    }
    p.groups.size = Chips(p, x, y, sizeDefs, function(k) UI.SetScale(k) end,
        function(k) return math.abs((Settings().scale or 1) - k) < 0.01 end)

    x, y = Cell(1, 5, "opt_goal", DOWN)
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

    x, y = Cell(1, 6, "opt_data", DOWN)
    p.clearHist = ConfirmButton(p, "btn_clear", 150, 22, function() Session.ClearHistory() end)
    p.clearHist:SetPoint("TOPLEFT", x, y)
    f.clearHist = p.clearHist

    -- Colonne de droite : prix HV (TSM n'apparaît que s'il est installé), taxe, comportement
    local sx, sy = Cell(2, 1, "opt_source")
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

    local function T(i, key, get, set) p.toggles[i] = CheckBox(p, COL_W + 6, 0, key, get, set) end
    T(1, "opt_t_fee", function() return (Settings().ahCut or 0) > 0 end,
        function(v) Settings().ahCut = v and 0.05 or 0; PricesChanged() end)
    T(2, "opt_t_auto", function() return Settings().autostart end, function(v) Settings().autostart = v end)
    T(3, "opt_t_taxi", function() return Settings().pauseTaxi end, function(v) Settings().pauseTaxi = v end)
    T(4, "opt_t_afk", function() return Settings().pauseAFK end, function(v) Settings().pauseAFK = v end)
    T(5, "opt_t_rest", function() return Settings().pauseResting end, function(v) Settings().pauseResting = v end)
    T(6, "opt_t_split", function() return Settings().splitInstance end, function(v) Settings().splitInstance = v end)
    T(7, "opt_t_recv", function() return Settings().countPushed end, function(v) Settings().countPushed = v end)
    T(8, "opt_t_bar", function() return ns.DB.ui.compactShown end, function(v) UI.SetCompact(v) end)
    T(9, "opt_t_minimap", function() return ns.DB.ui.minimapShown end, function(v) UI.SetMinimap(v) end)

    T(10, "opt_t_dry", function() return Settings().pauseDry end, function(v) Settings().pauseDry = v end)
    T(11, "opt_t_mobs", function() return Settings().mobTooltip end, function(v) Settings().mobTooltip = v end)
    T(12, "opt_t_opened", function() return Settings().countOpened end, function(v) Settings().countOpened = v end)
    local ORDER = { 1, 2, 3, 4, 10, 5, 6, 7, 12, 8, 9, 11 }   -- ordre à l'écran : les pauses restent ensemble

    -- Place les cases selon que TSM est présent ou non (sans TSM, le bloc "prix TSM" disparaît)
    local laid
    local function Layout(hasTSM)
        if laid == hasTSM then return end
        laid = hasTSM
        local base = -((hasTSM and 2 or 1) * 46) - 6
        for i, n in ipairs(ORDER) do
            local t = p.toggles[n]
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", p, "TOPLEFT", COL_W + 6, base - (i - 1) * 20)
        end
    end

    -- Les champs de saisie sont remplis à l'ouverture de l'onglet (pas à chaque seconde, pour ne pas effacer ce que tu tapes)
    p:SetScript("OnShow", function()
        p.tsm:SetText(Settings().tsmString or "")
        p:FillLevels()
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

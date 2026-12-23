-- Honey Ledger : briques d'interface réutilisables (boutons, pastilles, cases, champs, lignes).
-- Toutes s'enregistrent auprès du thème pour être recolorées en direct.
local _, ns = ...
local Widgets = {}
ns.Widgets = Widgets

local C, reg, L = ns.Theme.C, ns.Theme.reg, ns.L
local FONT = STANDARD_TEXT_FONT
local WHITE = "Interface\\Buttons\\WHITE8X8"

-- Dimensions communes de la fenêtre principale
local W, H, PAD = 480, 532, 14
local ROW_W = W - 2 * PAD
Widgets.W, Widgets.H, Widgets.PAD, Widgets.ROW_W = W, H, PAD, ROW_W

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
local function CheckBox(parent, x, y, labelKey, get, set)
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


Widgets.Backdrop, Widgets.Tex, Widgets.Text = Backdrop, Tex, Text
Widgets.Button, Widgets.ConfirmButton, Widgets.Chips = Button, ConfirmButton, Chips
Widgets.CheckBox, Widgets.EditBox, Widgets.Row, Widgets.SetBar = CheckBox, EditBox, Row, SetBar
Widgets.SavePos, Widgets.RestorePos = SavePos, RestorePos

-- Honey Ledger : thèmes. Une palette = un jeu de couleurs nommées ("bg", "accent"...).
-- Tout ce qui est dessiné est enregistré avec le NOM de sa couleur : Paint() recolore tout en direct.
local addonName, ns = ...
local Theme = {}
ns.Theme = Theme

local ART = "Interface\\AddOns\\" .. addonName .. "\\Media\\Art\\"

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
}
-- Thèmes fantaisie. En plus des couleurs : "accent2" (deuxième couleur du dégradé et du titre),
-- "art" (dessin de fond, voir tools/make_art.py) et "cycle" (les accents défilent sur l'arc-en-ciel).
THEMES.cyber = {
    bg = { 0.035, 0.020, 0.070, 0.97 }, panel = { 0.080, 0.045, 0.140, 0.88 }, line = { 0.330, 0.110, 0.430 },
    accent = { 0.10, 0.93, 1.00 }, accent2 = { 1.00, 0.22, 0.72 }, text = { 0.93, 0.95, 1.00 }, muted = { 0.62, 0.56, 0.78 },
    good = { 0.30, 1.00, 0.62 }, warn = { 1.00, 0.72, 0.25 }, bad = { 1.00, 0.32, 0.45 }, art = "cyber",
}
THEMES.kawaii = {
    bg = { 0.125, 0.060, 0.115, 0.97 }, panel = { 0.215, 0.105, 0.190, 0.88 }, line = { 0.500, 0.250, 0.430 },
    accent = { 1.00, 0.58, 0.80 }, accent2 = { 0.78, 0.66, 1.00 }, text = { 1.00, 0.95, 0.98 }, muted = { 0.80, 0.63, 0.75 },
    good = { 0.55, 0.95, 0.72 }, warn = { 1.00, 0.77, 0.45 }, bad = { 1.00, 0.45, 0.52 }, art = "kawaii",
}
THEMES.rainbow = {
    bg = { 0.045, 0.045, 0.075, 0.97 }, panel = { 0.085, 0.085, 0.135, 0.88 }, line = { 0.220, 0.220, 0.330 },
    accent = { 1.00, 0.45, 0.45 }, accent2 = { 0.45, 0.75, 1.00 }, text = { 0.95, 0.95, 0.98 }, muted = { 0.60, 0.61, 0.72 },
    good = { 0.40, 0.92, 0.55 }, warn = { 1.00, 0.70, 0.30 }, bad = { 1.00, 0.42, 0.45 }, art = "rainbow", cycle = true,
}
local THEME_ORDER = { "night", "honey", "slate", "cyber", "kawaii", "rainbow" }
local TITLE = { 1.00, 0.82, 0.20 }   -- "Ledger" reste doré dans les thèmes sobres

local C = {}  -- palette active (remplie par SetTheme)
function Theme.Set(name)
    local t = THEMES[name] or THEMES.night
    for k in pairs(C) do C[k] = nil end
    for k, v in pairs(t) do C[k] = v end
    C.title = t.accent2 or TITLE
    C.accent2 = t.accent2 or t.accent
end
Theme.Set("night")

local reg = { back = {}, text = {}, tex = {}, grad = {}, art = {} }

-- Dégradé horizontal de c1 vers c2 (couleur unie si le client ne sait pas faire de dégradé)
function Theme.Gradient(tex, c1, c2)
    if tex.SetGradient and CreateColor then
        tex:SetColorTexture(1, 1, 1, 1)
        tex:SetGradient("HORIZONTAL", CreateColor(c1[1], c1[2], c1[3], 1), CreateColor(c2[1], c2[2], c2[3], 1))
    else
        tex:SetColorTexture(c1[1], c1[2], c1[3], 1)
    end
end

-- Ce qui porte la couleur d'accent : seule partie à repeindre quand elle défile
local function PaintAccents()
    for _, r in ipairs(reg.text) do
        if r[2] == "accent" or r[2] == "title" then
            local c = C[r[2]]
            r[1]:SetTextColor(c[1], c[2], c[3])
        end
    end
    for _, r in ipairs(reg.tex) do
        if r[2] == "accent" then r[1]:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], r[3] or 1) end
    end
    for _, tex in ipairs(reg.grad) do Theme.Gradient(tex, C.accent, C.accent2) end
end

local function Hue(h)   -- h de 0 à 1 -> couleur vive mais lisible sur fond sombre
    local function ch(o)
        local x = math.abs(((h + o) % 1) * 6 - 3) - 1
        return 0.35 + 0.65 * math.max(0, math.min(1, x))
    end
    return { ch(0), ch(2 / 3), ch(1 / 3) }
end

-- Appelé par la fenêtre et la mini-barre quand elles sont visibles. Un tour de couleurs = 12 s.
local lastCycle = 0
function Theme.Cycle()
    if not C.cycle then return end
    local now = GetTime()
    if now - lastCycle < 0.05 then return end
    lastCycle = now
    local h = (now / 12) % 1
    C.accent, C.accent2 = Hue(h), Hue(h + 0.3)
    C.title = C.accent2
    PaintAccents()
end

function Theme.Paint()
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
    for _, tex in ipairs(reg.grad) do Theme.Gradient(tex, C.accent, C.accent2) end
    for _, tex in ipairs(reg.art) do
        if C.art then tex:SetTexture(ART .. C.art .. ".tga") end
        tex:SetShown(C.art ~= nil)
    end
end

Theme.THEMES, Theme.ORDER, Theme.C, Theme.reg = THEMES, THEME_ORDER, C, reg

-- Nom de thème valide (un ancien thème supprimé, comme "light", retombe sur "night")
function Theme.Valid(name) return THEMES[name] and name or "night" end

-- Honey Ledger : thèmes. Une palette = un jeu de couleurs nommées ("bg", "accent"...).
-- Tout ce qui est dessiné est enregistré avec le NOM de sa couleur : Paint() recolore tout en direct.
local _, ns = ...
local Theme = {}
ns.Theme = Theme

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
local THEME_ORDER = { "night", "honey", "slate" }

local C = {}  -- palette active (remplie par SetTheme)
function Theme.Set(name)
    local t = THEMES[name] or THEMES.night
    for k, v in pairs(t) do C[k] = v end
end
Theme.Set("night")

local reg = { back = {}, text = {}, tex = {} }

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
end


Theme.THEMES, Theme.ORDER, Theme.C, Theme.reg = THEMES, THEME_ORDER, C, reg

-- Nom de thème valide (un ancien thème supprimé, comme "light", retombe sur "night")
function Theme.Valid(name) return THEMES[name] and name or "night" end

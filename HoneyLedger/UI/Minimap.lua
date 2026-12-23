-- Honey Ledger : bouton sur la minicarte. Clic : fenêtre, clic droit : pause,
-- glisser : le déplacer autour de la carte. Masquable (option ou /hl minimap).
local _, ns = ...
local UI, Util, Stats, L = ns.UI, ns.Util, ns.Stats, ns.L

local ICON = "Interface\\Icons\\INV_Misc_Coin_01"
local DEFAULT_ANGLE = 200   -- en degrés, en bas à gauche de la carte
local atan2 = math.atan2 or math.atan

-- Place le bouton sur le bord de la carte. Sur une carte carrée (beaucoup d'interfaces,
-- dont EllesmereUI), on suit le bord du carré au lieu du cercle.
local function Place(b, angle)
    local map = Minimap
    local rad = math.rad(angle)
    local x, y = math.cos(rad), math.sin(rad)
    local shape = GetMinimapShape and GetMinimapShape() or "ROUND"
    if shape == "SQUARE" then
        local m = math.max(math.abs(x), math.abs(y))
        if m > 0 then x, y = x / m, y / m end
    end
    local r = (map:GetWidth() or 140) / 2 + 6
    b:ClearAllPoints()
    b:SetPoint("CENTER", map, "CENTER", x * r, y * r)
end

-- Angle (en degrés) entre le centre de la carte et le curseur
local function CursorAngle(map)
    local mx, my = map:GetCenter()
    local cx, cy = GetCursorPosition()
    local scale = map:GetEffectiveScale()
    return math.deg(atan2(cy / scale - my, cx / scale - mx)) % 360
end

function UI.BuildMinimap()
    if not Minimap then return end
    local b = CreateFrame("Button", "HoneyLedgerMinimapButton", Minimap)
    UI.minimapButton = b
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local icon = b:CreateTexture(nil, "BACKGROUND")
    icon:SetTexture(ICON)
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.icon = icon
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT", 0, 0)

    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function(s)
            ns.DB.ui.minimapAngle = CursorAngle(Minimap)
            Place(s, ns.DB.ui.minimapAngle)
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", function(_, button)
        if button == "RightButton" then ns.Session.Toggle() else UI.Toggle() end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Honey Ledger", 1, 0.82, 0.2)
        local s = ns.DB.current
        if s then
            local total = Stats.Pick(Stats.GetCurrent(), ns.DB.settings.metric)
            local rate = Stats.Rate(total, s.elapsed)
            local _, state = UI.StateColor()
            GameTooltip:AddDoubleLine(state, rate and (Util.Money(rate) .. "/h") or "-", 0.7, 0.7, 0.7, 1, 1, 1)
        end
        GameTooltip:AddLine(L.tt_open, 0.9, 0.9, 0.9)
        GameTooltip:AddLine(L.tt_pause, 0.9, 0.9, 0.9)
        GameTooltip:AddLine(L.tt_drag, 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)

    Place(b, ns.DB.ui.minimapAngle or DEFAULT_ANGLE)
    b:SetShown(ns.DB.ui.minimapShown ~= false)
end

function UI.SetMinimap(on)
    ns.DB.ui.minimapShown = on and true or false
    if UI.minimapButton then UI.minimapButton:SetShown(ns.DB.ui.minimapShown) end
end

function UI.ToggleMinimap()
    UI.SetMinimap(not ns.DB.ui.minimapShown)
end

-- Honey Ledger : mini-barre (or/heure, total, durée). Clic : fenêtre, clic droit : pause.
local _, ns = ...
local UI, Util, Stats, Session, L = ns.UI, ns.Util, ns.Stats, ns.Session, ns.L
local Wd = ns.Widgets
local Backdrop, Tex, Text, Button = Wd.Backdrop, Wd.Tex, Wd.Text, Wd.Button
local ConfirmButton, Chips, CheckBox, EditBox = Wd.ConfirmButton, Wd.Chips, Wd.CheckBox, Wd.EditBox
local Row, SetBar, SavePos, RestorePos = Wd.Row, Wd.SetBar, Wd.SavePos, Wd.RestorePos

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


function UI.RefreshCompact()
    local c = UI.compact
    if not c or not c:IsShown() then return end
    local DB = ns.DB
    local metric = DB.settings.metric
    local s = DB.current
    local st = Stats.GetCurrent()
    local total = Stats.Pick(st, metric)
    local rate = Stats.Rate(total, s and s.elapsed or 0)
    local col = UI.StateColor()
    c.state:SetColorTexture(col[1], col[2], col[3], 1)
    c.rate:SetText(rate and (Util.Money(rate) .. "/h") or "— /h")
    c.total:SetText(Util.Money(total))
    c.time:SetText(Util.Duration(s and s.elapsed or 0))
end

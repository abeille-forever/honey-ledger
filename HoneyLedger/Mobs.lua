-- Honey Ledger : ce que chaque monstre t'a rapporté, affiché dans son infobulle.
--
-- La fenêtre de butin dit de quel cadavre vient chaque objet. On note cette provenance, puis on
-- attend le message du chat qui confirme que l'objet est bien à toi : le butin gagné par les autres
-- membres du groupe n'est donc jamais compté. En donjon et en raid, le jeu cache l'identité des
-- monstres aux addons (valeurs "secrètes") : rien n'y est noté.
local _, ns = ...
local Mobs = {}
ns.Mobs = Mobs

local ITEM_TTL, COIN_TTL = 180, 10   -- durée de vie d'une provenance (un jet de dés peut être long)
local COIN_SLOT = 2                  -- GetLootSlotType : emplacement de pièces

local function Readable(v)
    if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
    return v
end

-- "Creature-0-4615-1-3278-3456-..." -> 3456 (nil si ce n'est pas un monstre ou si c'est illisible)
local function NpcID(guid)
    guid = Readable(guid)
    if type(guid) ~= "string" then return nil end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end
Mobs.NpcID = NpcID

local function Entry(npc)
    local all = ns.DB.mobs
    local m = all[npc]
    if not m then m = { kills = 0, coin = 0, items = {} }; all[npc] = m end
    return m
end

-- Un cadavre = un monstre tué, compté une seule fois (dépeçage et réouverture ne comptent pas)
local seen, seenCount = {}, 0
local function CountKill(guid)
    local npc = NpcID(guid)
    if not npc or seen[guid] then return npc end
    if seenCount >= 5000 then seen, seenCount = {}, 0 end
    seen[guid], seenCount = true, seenCount + 1
    local m = Entry(npc)
    m.kills = m.kills + 1
    return npc
end

---------------------------------------------------------------------------
-- Provenance du butin
---------------------------------------------------------------------------
local origins = {}                    -- { id, npc (ou nil), n, guid, t } du plus ancien au plus récent
local coins = { t = -COIN_TTL }       -- pièces de la dernière fenêtre : { npc (ou false), n }

local function AddOrigin(id, npc, n, guid)
    for _, o in ipairs(origins) do
        if o.id == id and o.guid == guid and o.npc == npc and npc then o.n, o.t = n, GetTime(); return end
    end
    origins[#origins + 1] = { id = id, npc = npc, n = n, guid = guid, t = GetTime() }
end

ns.RegisterEvent("LOOT_READY", function()
    if not ns.DB or not GetNumLootItems or not GetLootSourceInfo then return end
    local now = GetTime()
    for i = #origins, 1, -1 do if now - origins[i].t > ITEM_TTL then table.remove(origins, i) end end
    local count = Readable(GetNumLootItems())
    if not count or count == 0 then return end
    local purse = { t = now }
    for slot = 1, count do
        local isCoin = Readable(GetLootSlotType(slot)) == COIN_SLOT
        local link = Readable(GetLootSlotLink(slot))
        local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        local src = { GetLootSourceInfo(slot) }   -- guid, quantité, guid, quantité...
        for i = 1, math.max(#src, 1), 2 do
            local guid, n = Readable(src[i]), Readable(src[i + 1])
            local npc = CountKill(guid)
            n = type(n) == "number" and n or 1
            if isCoin then
                purse[#purse + 1] = { npc = npc, n = n }
            elseif id then
                AddOrigin(id, npc, n, guid)
            end
        end
    end
    if #purse > 0 then coins = purse end
end)

-- Objet confirmé par le chat : rendu à ses monstres, en commençant par la fenêtre la plus récente
function Mobs.Item(id, n)
    local now = GetTime()
    for i = #origins, 1, -1 do
        local o = origins[i]
        if o.id == id and now - o.t <= ITEM_TTL then
            local take = math.min(n, o.n)
            if o.npc then
                local items = Entry(o.npc).items
                items[id] = (items[id] or 0) + take
            end
            o.n, n = o.n - take, n - take
            if o.n <= 0 then table.remove(origins, i) end
            if n <= 0 then return end
        end
    end
end

-- Pièces confirmées par le chat (ta part, en groupe) : réparties entre les cadavres de la fenêtre
function Mobs.Coins(amount)
    if GetTime() - coins.t > COIN_TTL then return end
    local total = 0
    for _, c in ipairs(coins) do total = total + c.n end
    if total <= 0 then return end
    for _, c in ipairs(coins) do
        if c.npc then
            local m = Entry(c.npc)
            m.coin = m.coin + amount * c.n / total
        end
    end
end

-- Monstre tué par toi ou ton familier : compté même si son cadavre est vide
local function OnKill(_, attacker, target)
    attacker = Readable(attacker)
    if not ns.DB or not attacker or not UnitGUID then return end
    if attacker == Readable(UnitGUID("player")) or attacker == Readable(UnitGUID("pet")) then CountKill(Readable(target)) end
end
pcall(ns.RegisterEvent, "PARTY_KILL", OnKill)   -- évènement récent : absent, on compte les cadavres fouillés

---------------------------------------------------------------------------
-- Bilan et infobulle
---------------------------------------------------------------------------
-- Renvoie { kills, value (moyenne par monstre), best (objet le plus précieux), bestValue } ou nil
function Mobs.Summary(npc)
    local m = npc and ns.DB.mobs[npc]
    if not m or m.kills < 1 then return nil end
    local total, best, bestValue = m.coin, nil, 0
    for id, n in pairs(m.items) do
        local unit = ns.Stats.UnitValue(id)
        total = total + unit * n
        if unit > bestValue then best, bestValue = id, unit end
    end
    return { kills = m.kills, value = total / m.kills, best = best, bestValue = bestValue, bestCount = best and m.items[best] }
end

function Mobs.Reset() ns.DB.mobs = {} end

function Mobs.Tooltip(tip, data)
    if tip ~= GameTooltip or not ns.DB or not ns.DB.settings.mobTooltip then return end
    local r = Mobs.Summary(NpcID(data and data.guid))
    if not r then return end
    local L, Money = ns.L, ns.Util.Money
    tip:AddDoubleLine(L.mob_value, Money(r.value) .. "  |cff808890" .. ns.Lf("mob_kills", r.kills) .. "|r", 1, 0.82, 0.2, 1, 1, 1)
    local rec = r.best and ns.Items.Get(r.best)
    if rec then
        tip:AddDoubleLine(L.mob_best, rec.name .. " x" .. r.bestCount .. "  " .. Money(r.bestValue), 0.6, 0.6, 0.65, 1, 1, 1)
    end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, Mobs.Tooltip)
end

-- Honey Ledger : sons de butin (selon la valeur ramassée) et d'objectif atteint.
-- Désactivés par défaut ; on choisit un pack dans les Options ou avec /hl son.
-- Les fichiers sont fabriqués par tools/make_sounds.py.
local addonName, ns = ...
local Sounds = {}
ns.Sounds = Sounds

local PATH = "Interface\\AddOns\\" .. addonName .. "\\Media\\Sounds\\"
Sounds.ORDER = { "off", "kawaii", "arcade", "anime" }
Sounds.PACKS = { off = true, kawaii = true, arcade = true, anime = true }

-- Couleur du lien -> qualité : ça marche même quand le jeu ne connaît pas encore l'objet
local BY_COLOR = { ["0070dd"] = 3, a335ee = 4, ff8000 = 5 }

function Sounds.Quality(link)
    local q = link:match("|cnIQ(%d+):")
    if q then return tonumber(q) end
    local hex = link:match("|c%x%x(%x%x%x%x%x%x)")
    return hex and BY_COLOR[hex:lower()]
end

function Sounds.Play(name)
    local pack = ns.DB.settings.sound
    if pack == "off" or not Sounds.PACKS[pack] or not PlaySoundFile then return false end
    PlaySoundFile(PATH .. pack .. "_" .. name .. ".ogg", "SFX")
    return true
end

-- Quel son pour ce butin ? C'est la valeur qui compte, pas la couleur : un bleu qui ne
-- vaut rien (commission, objet de quête) reste silencieux. Seuls les épiques et les
-- légendaires, assez rares pour être fêtés, sonnent toujours.
local RANK = { "rare", "epic", "legendary" }   -- petit son, son enjoué, grand son
function Sounds.Rank(link, id, n)
    local q = Sounds.Quality(link) or 0
    if q >= 5 then return 3 end
    if q == 4 then return 2 end
    local set = ns.DB.settings
    local value = ns.Stats.UnitValue(id) * n
    if value >= set.soundBig * 10000 then return 2 end
    if value >= set.soundMin * 10000 then return 1 end
    return 0
end

-- Ramassage de zone : plusieurs objets arrivent d'un coup. On attend un instant
-- et on ne joue qu'un seul son, celui du meilleur objet.
local waiting
function Sounds.Loot(link, id, n)
    if ns.DB.settings.sound == "off" then return end
    if waiting then waiting[#waiting + 1] = { link, id, n }; return end
    waiting = { { link, id, n } }
    C_Timer.After(0.2, function()
        local best = 0
        for _, it in ipairs(waiting) do best = math.max(best, Sounds.Rank(it[1], it[2], it[3])) end
        waiting = nil
        if best > 0 then Sounds.Play(RANK[best]) end
    end)
end

-- Seuils en pièces d'or : petit son, puis son enjoué. Renvoie false si ça n'a pas de sens.
function Sounds.ValidLevels(min, big)
    return type(min) == "number" and type(big) == "number" and min > 0 and big >= min and big < 1e6
end
function Sounds.SetLevels(min, big)
    if not Sounds.ValidLevels(min, big) then return false end
    ns.DB.settings.soundMin, ns.DB.settings.soundBig = min, big
    return true
end

-- Change de pack ; fait entendre un exemple
function Sounds.Set(pack)
    if not Sounds.PACKS[pack] then return false end
    ns.DB.settings.sound = pack
    Sounds.Play("epic")
    return true
end

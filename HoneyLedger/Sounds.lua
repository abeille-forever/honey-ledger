-- Honey Ledger : sons de butin (rare, épique, légendaire) et d'objectif atteint.
-- Désactivés par défaut ; on choisit un pack dans les Options ou avec /hl son.
-- Les fichiers sont fabriqués par tools/make_sounds.py.
local addonName, ns = ...
local Sounds = {}
ns.Sounds = Sounds

local PATH = "Interface\\AddOns\\" .. addonName .. "\\Media\\Sounds\\"
Sounds.ORDER = { "off", "kawaii", "arcade", "anime" }
Sounds.PACKS = { off = true, kawaii = true, arcade = true, anime = true }

local BY_QUALITY = { [3] = "rare", [4] = "epic", [5] = "legendary" }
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

-- Ramassage de zone : plusieurs objets arrivent d'un coup. On attend un instant
-- et on ne joue qu'un seul son, celui du meilleur objet.
local best
function Sounds.Loot(link)
    if ns.DB.settings.sound == "off" then return end
    local q = Sounds.Quality(link)
    if not q or q < 3 then return end
    q = math.min(q, 5)
    if best then best = math.max(best, q); return end
    best = q
    C_Timer.After(0.2, function()
        local name = BY_QUALITY[best]
        best = nil
        Sounds.Play(name)
    end)
end

-- Change de pack ; fait entendre un exemple
function Sounds.Set(pack)
    if not Sounds.PACKS[pack] then return false end
    ns.DB.settings.sound = pack
    Sounds.Play("epic")
    return true
end

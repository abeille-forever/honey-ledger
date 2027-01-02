local ns = _NS
local function ev(e, ...) _FireEvent(e, ...) end
ev("ADDON_LOADED", "HoneyLedger")
ev("PLAYER_ENTERING_WORLD")
assert(ns.DB, "DB manquante")
assert(ns.DB.settings.autostart == true)
assert(ns.DB.settings.pauseDry == true and ns.DB.settings.dryMinutes == 5)
ns.DB.settings.pauseDry = false   -- coupée ici : les anciens tests laissent filer de longues minutes sans butin

-- premier butin -> démarre auto
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cffffffff|Hitem:2770::::::::60:|h[Minerai de cuivre]|h|rx3.")
assert(ns.DB.current, "session non démarrée")
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cff0070dd|Hitem:7910::::::::60:|h[Cristal des arcanes]|h|r.")
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cff9d9d9d|Hitem:1234::::::::60:|h[Dent cassée]|h|rx2.")
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cff1eff00|Hitem:6666::::::::60:|h[Lame verte]|h|r.")
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cffffffff|Hitem:5555::::::::60:|h[Pain rassis]|h|r.")
ev("CHAT_MSG_LOOT", "Bob reçoit le butin : |cffffffff|Hitem:2770::::::::60:|h[Minerai de cuivre]|h|r.") -- pas moi
ev("CHAT_MSG_LOOT", "Vous recevez l'objet : |cffffffff|Hitem:4306::::::::60:|h[Étoffe de soie]|h|r.") -- reçu, ignoré par défaut
ev("CHAT_MSG_MONEY", "Vous recevez le butin : 1 Or, 25 Argent, 40 Cuivre")
ev("CHAT_MSG_MONEY", "Votre part du butin est de 55 Argent.")
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cffffffff|Hitem:99999::::::::60:|h[Inconnu]|h|r.") -- objet pas en cache

-- 10 minutes en Un'Goro
for i=1,600 do _Tick(1) end
_SetZone("Winterspring")
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cffffffff|Hitem:4306::::::::60:|h[Étoffe de soie]|h|rx10.")
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cffffffff|Hitem:4306::::::::60:|h[Étoffe de soie]|h|rx10.") -- pushed? non: c'est LOOT_ITEM_SELF_MULTIPLE
for i=1,300 do _Tick(1) end

local S = ns.Stats
S.Invalidate()
local st = S.GetCurrent()
print("coin", st.coin, "(attendu 125*100+40 +55*100 = ", 10000+2500+40+5500, ")")
assert(st.coin == 10000+2500+40+5500, "coin faux")
-- minerai 3 : pnj 3*250=750, hv 3*1100=3300 ; cristal : pnj 4000 hv 250000 ; dent x2: pnj 100 ; lame: pnj 1500 hv 8000; pain: pnj 5 ; soie x20: pnj 2000 hv 18000
print("pnj", st.pnj, "attendu", 750+4000+100+1500+5+2000)
assert(st.pnj == 750+4000+100+1500+5+2000)
print("hv", st.hv, "attendu", 3300+250000+100+8000+5+18000)
assert(st.hv == 3300+250000+100+8000+5+18000)
print("best", st.best)
assert(st.best == st.hv, "best doit = hv ici (hv >= pnj partout)")
print("missing", st.missing, "count", st.count)
assert(st.missing == 1)
for _,c in ipairs(ns.Items.CATS) do
  local x = st.cats[c.key]
  print("cat", c.key, x.n, x.pnj, x.hv, x.best)
end
assert(st.cats.grey.n == 2 and st.cats.mats.n == 24 and st.cats.food.n == 1 and st.cats.green.n == 1 and st.cats.blue.n == 0)

local s = ns.DB.current
print("elapsed", s.elapsed, "zoneSec", s.zoneSec["Un'Goro Crater"], s.zoneSec["Winterspring"])
local m = ns.DB.settings.metric
local total = S.Pick(st, m)
print("gold/h", ns.Util.Money(S.Rate(total, s.elapsed)))
print("money fmt", ns.Util.Money(12345678), ns.Util.Money(123456), ns.Util.Money(5050), ns.Util.Money(42))

-- UI : ouvrir, onglets
ns.UI.Toggle(); assert(ns.UI.main._shown)
ns.UI.SetTab("spots"); ns.UI.SetTab("history"); ns.UI.SetTab("session")
local spots = S.Spots("best")
for _,a in ipairs(spots) do print("spot", a.name, math.floor(a.gph), a.sec) end
assert(#spots == 2)

-- objectif
SlashCmdList["HONEYLEDGER"]("objectif 300 Flasques de tank")
assert(ns.DB.goal and ns.DB.goal.copper == 3000000)
local p = S.GoalProgress(m); print("goal progress", p)
SlashCmdList["HONEYLEDGER"]("etat")
SlashCmdList["HONEYLEDGER"]("source tsm prixjuste")
SlashCmdList["HONEYLEDGER"]("commission 5")
SlashCmdList["HONEYLEDGER"]("aide")
S.Invalidate(); local st2 = S.GetCurrent(); print("hv net 5% / TSM absent -> auctionator fallback", st2.hv)

-- pause / reprise / terminer
SlashCmdList["HONEYLEDGER"]("pause"); assert(ns.DB.current.running == false)
local e1 = ns.DB.current.elapsed; for i=1,10 do _Tick(1) end; assert(ns.DB.current.elapsed == e1, "le chrono avance en pause")
SlashCmdList["HONEYLEDGER"]("pause"); assert(ns.DB.current.running == true)
SlashCmdList["HONEYLEDGER"]("terminer")
assert(ns.DB.current == nil); assert(#ns.DB.history == 1)
local h = ns.DB.history[1]
print("histo", h.mainZone, h.elapsed, h.coin, h.best, #h.top)
ns.UI.SetTab("history"); ns.UI.SetTab("spots")
for i=1,5 do _Tick(1) end
SlashCmdList["HONEYLEDGER"]("barre"); SlashCmdList["HONEYLEDGER"]("barre")
print("OK : scénario complet passé")

----------------------------------------------------------------------
-- v0.2 : langues, commandes bilingues, reset
----------------------------------------------------------------------
print("=== v0.2 ===")
local function cmd(x) SlashCmdList["HONEYLEDGER"](x) end
local L = ns.L
-- FR (client frFR)
assert(L.btn_reset == "Réinit.", "locale FR non appliquée: "..tostring(L.btn_reset))
assert(L.cat_coin == "Or ramassé")
-- une nouvelle session pour tester le reset
cmd("demarrer"); cmd("START")        -- fr + en, majuscules
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cffffffff|Hitem:2770::::::::60:|h[Minerai de cuivre]|h|rx5.")
for i=1,60 do _Tick(1) end
assert(#ns.DB.current.events == 1 and ns.DB.current.elapsed >= 60)
cmd("réinit")                          -- accent
assert(#ns.DB.current.events == 0 and ns.DB.current.elapsed == 0, "reset n'a pas remis à zéro")
assert(ns.DB.current.running == true)
cmd("reset")                           -- en
cmd("pause"); assert(ns.DB.current.running == false)
cmd("reset"); assert(ns.DB.current.running == false, "reset doit garder l'état pause")
cmd("resume"); assert(ns.DB.current.running == true)
-- boutons UI : double clic
ns.UI.main:Show()
local rb = ns.UI.main.reset
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cffffffff|Hitem:2770::::::::60:|h[Minerai de cuivre]|h|r.")
assert(#ns.DB.current.events == 1)
rb._script_OnClick(rb)                 -- 1er clic : arme
assert(rb.armed == true and #ns.DB.current.events == 1, "1er clic ne doit pas reset")
rb._script_OnClick(rb)                 -- 2e clic : exécute
assert(rb.armed == false and #ns.DB.current.events == 0, "2e clic doit reset")
rb._script_OnClick(rb); _Tick(4); assert(rb.armed == false, "le bouton doit se désarmer après 3 s")
-- vider l'historique
assert(#ns.DB.history >= 1)
cmd("reset tout"); assert(#ns.DB.history == 0 and ns.DB.current == nil, "reset tout")
-- source / commission / goal en 2 langues
cmd("goal 100 Test"); assert(ns.DB.goal.copper == 1000000)
cmd("objectif stop"); assert(ns.DB.goal == nil)
cmd("objectif 50"); assert(ns.DB.goal and ns.DB.goal.copper == 500000)
cmd("goal zero"); cmd("goal stop")
cmd("cut 5"); assert(ns.DB.settings.ahCut == 0.05)
cmd("commission 2,5"); assert(math.abs(ns.DB.settings.ahCut - 0.025) < 1e-9)
cmd("cut 0")
cmd("auto non"); assert(ns.DB.settings.autostart == false)
cmd("auto on"); assert(ns.DB.settings.autostart == true)
cmd("repos oui"); assert(ns.DB.settings.pauseResting == true); cmd("rest off")
cmd("reçus oui"); assert(ns.DB.settings.countPushed == true); cmd("received no")
cmd("état"); cmd("status")
-- bascule de langue
cmd("lang en"); assert(L.btn_reset == "Reset" and L.cat_coin == "Coin looted" and ns.UI.main.tabs.history.text._text == "History", "bascule en anglais")
print("EN help sample:"); cmd("help")
cmd("langue fr"); assert(L.btn_reset == "Réinit.")
cmd("lang auto"); assert(L.btn_reset == "Réinit.")      -- client frFR
_LOCALE = "enUS"; assert(L.btn_reset == "Reset", "client enUS -> anglais")
_LOCALE = "deDE"; assert(L.btn_reset == "Reset", "autre langue -> anglais")
_LOCALE = "frFR"
cmd("aide")
cmd("n'importe quoi")
cmd("lang xx")
cmd("")  -- toggle
print("OK v0.2")
local function cmd2(x) SlashCmdList["HONEYLEDGER"](x) end
cmd2("version"); cmd2("ver"); cmd2("status")
print("OK v0.3.2")

----------------------------------------------------------------------
-- v0.4 : onglet Options, thèmes, taille
----------------------------------------------------------------------
print("=== v0.4 ===")
local function c3(x) SlashCmdList["HONEYLEDGER"](x) end
ns.UI.main:Show()
ns.UI.SetTab("options")
local opt = ns.UI.main.opt
assert(opt, "onglet options absent")
-- pastilles de langue : clic sur "en"
local lg = opt.groups.lang
lg.buttons[3]._script_OnClick(lg.buttons[3])
assert(ns.DB.settings.lang == "en" and ns.L.btn_reset == "Reset", "langue via options")
lg.buttons[2]._script_OnClick(lg.buttons[2])
assert(ns.DB.settings.lang == "fr")
-- thème
local th = opt.groups.theme
for i = 1, 3 do th.buttons[i]._script_OnClick(th.buttons[i]) end
assert(ns.DB.settings.theme == "slate")
ns.DB.settings.theme = "light"; ns.UI.ApplyTheme(); assert(ns.DB.settings.theme == "night", "ancien thème clair -> nuit")
c3("theme nuit"); assert(ns.DB.settings.theme == "night")
c3("theme miel"); assert(ns.DB.settings.theme == "honey")
c3("theme slate"); c3("theme clair"); assert(ns.DB.settings.theme == "slate"); c3("theme inconnu"); c3("theme night")
-- taille
local sz = opt.groups.size
sz.buttons[3]._script_OnClick(sz.buttons[3]); assert(ns.DB.settings.scale == 1.2)
c3("taille 0.9"); assert(ns.DB.settings.scale == 0.9)
c3("size 5"); assert(ns.DB.settings.scale == 0.9, "taille hors limites refusée")
c3("size 1")
-- source / commission
local src = opt.groups.source
src.buttons[2]._script_OnClick(src.buttons[2]); assert(ns.DB.settings.ahSource == "tsm")
src.buttons[1]._script_OnClick(src.buttons[1]); assert(ns.DB.settings.ahSource == "auctionator")
local fee = opt.toggles[1]
fee._script_OnClick(fee); assert(ns.DB.settings.ahCut == 0.05)
fee._script_OnClick(fee); assert(ns.DB.settings.ahCut == 0)
-- cases à cocher
local t1 = opt.toggles[2]; local before = ns.DB.settings.autostart
t1._script_OnClick(t1); assert(ns.DB.settings.autostart == not before)
t1._script_OnClick(t1); assert(ns.DB.settings.autostart == before)
local tb = opt.toggles[8]; tb._script_OnClick(tb); assert(ns.DB.ui.compactShown == false)
tb._script_OnClick(tb); assert(ns.DB.ui.compactShown == true)
-- champ TSM
opt.tsm:SetText("prixjuste"); opt.tsm._script_OnEnterPressed(opt.tsm); assert(ns.DB.settings.tsmString == "prixjuste")
-- objectif depuis les options
opt.goalAmount:SetText("250")
opt.goalOk._script_OnClick(opt.goalOk)
assert(ns.DB.goal and ns.DB.goal.copper == 2500000 and ns.DB.goal.name == "")
opt.goalOff._script_OnClick(opt.goalOff); assert(ns.DB.goal == nil)
-- vider l'historique depuis les options (double clic)
ns.DB.history = { { start = 1, elapsed = 100, coin = 0, pnj = 0, hv = 0, best = 0, zones = {}, top = {} } }
local ch = opt.clearHist
ch._script_OnClick(ch); assert(#ns.DB.history == 1); ch._script_OnClick(ch); assert(#ns.DB.history == 0)
for i = 1, 3 do _Tick(1) end
c3("aide"); c3("help")
print("OK v0.4")

----------------------------------------------------------------------
-- v0.4.1 : TSM seulement si présent, objectif en or + coche verte
----------------------------------------------------------------------
print("=== v0.4.1 ===")
-- sans TSM : pas de pastilles de source, message "Auctionator détecté"
TSM_API = nil
ns.UI.main.opt:Refresh()
assert(ns.UI.main.opt.srcStatus._text == ns.L.opt_src_ok, "statut Auctionator")
-- avec TSM : pastilles visibles, champ grisé tant que TSM n'est pas la source
TSM_API = { GetCustomPriceValue = function() return 100 end }
ns.DB.settings.ahSource = "auctionator"
ns.UI.main.opt:Refresh()
assert(ns.UI.main.opt.tsm._alpha == 0.35, "champ TSM grisé")
ns.DB.settings.ahSource = "tsm"
ns.UI.main.opt:Refresh()
assert(ns.UI.main.opt.tsm._alpha == 1, "champ TSM actif")
ns.DB.settings.ahSource = "auctionator"; TSM_API = nil
-- objectif atteint -> coche + message une seule fois
c3("objectif stop")
ns.DB.history = {}
c3("goal 0.0001")  -- 1 cuivre : atteint dès qu'il y a du butin
assert(ns.DB.goal and ns.DB.goal.done == nil)
for i = 1, 2 do _Tick(1) end
c3("goal zero")
assert(ns.DB.goal.done == nil)
c3("goal 300")
assert(ns.DB.goal.copper == 3000000 and ns.DB.goal.name == "")
c3("goal stop")
print("OK v0.4.1")

-- objectif atteint : message unique + coche visible
cmd("reset tout"); cmd("start")
cmd("goal 0.0001")
ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cffffffff|Hitem:2770::::::::60:|h[Minerai de cuivre]|h|r.")
ns.UI.main:Show(); ns.UI.SetTab("session")
_Tick(1)
assert(ns.DB.goal.done == true, "objectif marqué atteint")
assert(ns.UI.main.goal.check._shown ~= false, "coche visible")
_Tick(2)
cmd("goal stop"); cmd("reset tout")
print("OK goal-reached")

----------------------------------------------------------------------
-- 0.4.4 : version des données sauvegardées
----------------------------------------------------------------------
print("=== 0.4.4 ===")
local M = ns.Migrations
assert(ns.DB.schema == M.SCHEMA, "les données du test ont le format actuel")
-- première installation
local fresh = {}
assert(M.Run(fresh) == "new" and fresh.schema == M.SCHEMA)
-- données d'avant la 0.4.4 (sans numéro) : thème clair supprimé, nom d'objectif
local old = { settings = { theme = "light", metric = "hv" }, goal = { copper = 3000000, name = "Flasques", since = 1 },
              history = { { start = 1, elapsed = 600, coin = 5000, pnj = 9000, hv = 12000, best = 12000 } } }
assert(M.Run(old) == "migrated" and old.schema == M.SCHEMA)
assert(old.settings.theme == "night" and old.goal.name == nil and old.goal.copper == 3000000)
assert(#old.history == 1 and old.history[1].hv == 12000, "l'historique est conservé")
assert(M.Run(old) == "ok", "rejouer ne change rien")
-- données d'une version plus récente : on n'y touche pas
local future = { schema = 99, settings = { theme = "galaxy" } }
assert(M.Run(future) == "newer" and future.schema == 99 and future.settings.theme == "galaxy")
-- une étape qui plante : on reste à la dernière étape réussie
local saved = M.steps[1]
M.steps[1] = function() error("boom") end
local broken = { settings = {} }
assert(M.Run(broken) == "error" and broken.schema == nil)
M.steps[1] = saved
assert(M.Run(broken) == "migrated" and broken.schema == M.SCHEMA, "retentée au chargement suivant")
-- réparation des réglages abîmés
local bad = { settings = { metric = "n'importe", scale = 9, ahCut = -1, theme = "light", lang = "de", autostart = "oui", tsmString = "" },
              goal = { copper = 0 }, history = "cassé" }
M.Sanitize(bad, ns.defaults)
local s = bad.settings
assert(s.metric == "best" and s.scale == 1 and s.ahCut == 0 and s.theme == "night" and s.lang == "auto")
assert(s.autostart == true and s.tsmString == "dbmarket" and bad.goal == nil and type(bad.history) == "table")
SlashCmdList["HONEYLEDGER"]("version")
print("OK 0.4.4")

----------------------------------------------------------------------
-- 0.4.6 : spots classés seulement après 10 minutes, zones sans valeur masquées
----------------------------------------------------------------------
print("=== 0.4.6 ===")
local function Z(sec, copper) return { sec = sec, coin = 0, pnj = copper, hv = copper, best = copper } end
local keepHist, keepCur = ns.DB.history, ns.DB.current
ns.DB.current = nil
ns.DB.history = { {
    start = 1, elapsed = 6000, coin = 0, pnj = 0, hv = 0, best = 0, top = {},
    zones = {
        ["Strangleronce"] = Z(199, 101700),        -- 3 min, 184g/h : chanceux
        ["Stratholme"]    = Z(3747, 322000),       -- 1 h, ~31g/h
        ["Scholomance"]   = Z(2838, 179000),       -- 47 min, ~23g/h
        ["Feralas"]       = Z(600, 0),             -- 10 min, rien de valeur
        ["Alterac"]       = Z(705, 2100),          -- 12 min, très peu
        ["Elwynn"]        = Z(60, 50000),          -- 1 min : pas affichée
    },
} }
ns.Stats.Invalidate()
local spots = ns.Stats.Spots("hv")
local names = {}
for i, a in ipairs(spots) do names[i] = a.name .. (a.reliable and "" or "*") end
print("spots : " .. table.concat(names, ", "))
assert(#spots == 4, "Feralas (0) et Elwynn (1 min) sont masquées")
assert(spots[1].name == "Stratholme" and spots[1].reliable, "le meilleur spot classé passe en tête")
assert(spots[2].name == "Scholomance" and spots[3].name == "Alterac")
assert(spots[4].name == "Strangleronce" and not spots[4].reliable, "3 minutes : affichée en dernier, non classée")
ns.UI.main:Show(); ns.UI.SetTab("spots"); _Tick(1)
local rows = ns.UI.main.pSpots.rows
assert(rows[1].label._text == "Stratholme")
assert(rows[4].sub._text:find(ns.L.spots_short, 1, true), "mention 'trop court' sur la zone non classée")
assert(not rows[1].sub._text:find(ns.L.spots_short, 1, true))
ns.DB.history, ns.DB.current = keepHist, keepCur
ns.Stats.Invalidate()
print("OK 0.4.6")

----------------------------------------------------------------------
-- 0.5.0 : pause en vol, une session par instance
----------------------------------------------------------------------
print("=== 0.5.0 ===")
local S = ns.Session
local function loot() ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cffffffff|Hitem:2770::::::::60:|h[Minerai de cuivre]|h|r.") end
ns.DB.settings.autostart = true
cmd("stop"); ns.DB.history = {}
_INST, _INSTID, _TAXI, _DEAD = false, 0, false, false
ev("PLAYER_ENTERING_WORLD")                         -- connexion dehors : rien ne se coupe
loot(); assert(ns.DB.current and ns.DB.current.running)
-- en vol : le chrono s'arrête, l'état l'affiche
for i = 1, 3 do _Tick(1) end
local before = ns.DB.current.elapsed
_TAXI = true
for i = 1, 5 do _Tick(1) end
assert(ns.DB.current.elapsed == before, "le temps de vol n'est pas compté")
local _, label = ns.UI.StateColor(); assert(label == ns.L.state_taxi, "état 'en vol'")
_TAXI = false; _Tick(1); assert(ns.DB.current.elapsed > before, "le chrono repart à l'atterrissage")
ns.DB.settings.pauseTaxi = false; _TAXI = true; local b2 = ns.DB.current.elapsed; _Tick(1)
assert(ns.DB.current.elapsed > b2, "option coupée : le vol est compté"); _TAXI = false; ns.DB.settings.pauseTaxi = true
-- entrée dans Stratholme : la session dehors part dans l'historique
_INST, _INSTID = true, 329; ev("PLAYER_ENTERING_WORLD")
assert(ns.DB.current == nil and #ns.DB.history == 1, "session archivée à l'entrée de l'instance")
loot(); assert(ns.DB.current, "nouvelle session au premier butin")
-- mort, sortie en fantôme puis retour : la session continue
_DEAD = true; _INST = false; ev("PLAYER_ENTERING_WORLD"); _INST = true; ev("PLAYER_ENTERING_WORLD"); _DEAD = false
assert(ns.DB.current and #ns.DB.history == 1, "un fantôme ne coupe pas la session")
-- sortie de l'instance : le run est archivé
_INST = false; ev("PLAYER_ENTERING_WORLD")
assert(ns.DB.current == nil and #ns.DB.history == 2, "run archivé à la sortie")
-- sans démarrage auto, une session qui tournait repart tout de suite
ns.DB.settings.autostart = false; cmd("start"); loot()
_INST, _INSTID = true, 289; ev("PLAYER_ENTERING_WORLD")
assert(ns.DB.current and ns.DB.current.running and #ns.DB.history == 3, "redémarrage immédiat sans démarrage auto")
-- option coupée : rien ne se coupe
ns.DB.settings.splitInstance = false; _INST = false; ev("PLAYER_ENTERING_WORLD")
assert(ns.DB.current and #ns.DB.history == 3)
ns.DB.settings.splitInstance, ns.DB.settings.autostart = true, true
cmd("stop"); ns.DB.history = {}
-- Options : 7 cases
ns.UI.main:Show(); ns.UI.SetTab("options"); _Tick(1)
local t3 = ns.UI.main.opt.toggles[3]; t3._script_OnClick(t3); assert(ns.DB.settings.pauseTaxi == false); t3._script_OnClick(t3)
local t5 = ns.UI.main.opt.toggles[6]; t5._script_OnClick(t5); assert(ns.DB.settings.splitInstance == false); t5._script_OnClick(t5)
print("OK 0.5.0")
-- Courrier, échange, marchand... : ce qu'on y reçoit n'est pas du farm
local function win(name, shown) _G[name] = { IsShown = function() return shown end } end
cmd("start"); loot()
local n0 = #ns.DB.current.events
-- fenêtres jamais ouvertes (absentes ou cachées) : le butin compte
win("MerchantFrame", false); _G.GuildBankFrame = nil
loot(); assert(#ns.DB.current.events == n0 + 1, "aucune fenêtre ouverte : le butin compte")
win("MailFrame", true)
assert(ns.Loot.Blocked() == "MailFrame", "boîte aux lettres ouverte : butin bloqué")
loot(); ev("CHAT_MSG_MONEY", "Vous recevez le butin : 5 Or")
ns.DB.settings.countPushed = true
ev("CHAT_MSG_LOOT", "Vous recevez l'objet : |cffffffff|Hitem:4306::::::::60:|h[Étoffe de soie]|h|rx20.")
ns.DB.settings.countPushed = false
assert(#ns.DB.current.events == n0 + 1, "rien du courrier n'entre dans la session")
win("MailFrame", false); assert(not ns.Loot.Blocked())
loot(); assert(#ns.DB.current.events == n0 + 2, "le butin compte de nouveau après la fermeture")
win("MerchantFrame", true); loot(); assert(#ns.DB.current.events == n0 + 2, "marchand ouvert : bloqué")
win("MerchantFrame", false); loot(); assert(#ns.DB.current.events == n0 + 3)
cmd("stop"); ns.DB.history = {}
print("OK 0.5.2 courrier")
-- 0.5.3 : pause AFK
_SPEED = 7; cmd("start"); loot()
for i = 1, 30 do _Tick(1) end
local t0 = ns.DB.current.elapsed
_SPEED = 0; for i = 1, 300 do _Tick(1) end    -- 5 minutes immobile
assert(ns.DB.current.elapsed >= t0 + 299, "l'inactivité compte tant que le jeu ne dit pas AFK")
_AFK = true; _Tick(1)
assert(math.abs(ns.DB.current.elapsed - t0) <= 2, "passage AFK : les 5 minutes d'inactivité sont retirées")
local _, lbl = ns.UI.StateColor(); assert(lbl == ns.L.state_afk, "état 'AFK'")
local tA = ns.DB.current.elapsed; for i = 1, 60 do _Tick(1) end
assert(ns.DB.current.elapsed == tA, "le chrono ne tourne pas pendant l'AFK")
_AFK = false; _SPEED = 7; _Tick(1); assert(ns.DB.current.elapsed > tA, "le chrono repart au retour")
-- immobile mais en combat : ce n'est pas de l'inactivité
_SPEED, _COMBAT = 0, true; for i = 1, 120 do _Tick(1) end; local tC = ns.DB.current.elapsed
_COMBAT = false; _AFK = true; _Tick(1); assert(tC - ns.DB.current.elapsed <= 2, "le temps de combat n'est pas retiré")
_AFK = false
-- option coupée
ns.DB.settings.pauseAFK = false; _AFK = true; local tO = ns.DB.current.elapsed; _Tick(1)
assert(ns.DB.current.elapsed > tO, "option coupée : l'AFK est compté"); _AFK = false; ns.DB.settings.pauseAFK = true
ns.UI.main:Show(); ns.UI.SetTab("options"); _Tick(1)
local t4 = ns.UI.main.opt.toggles[4]; t4._script_OnClick(t4); assert(ns.DB.settings.pauseAFK == false); t4._script_OnClick(t4)
_SPEED = 0; cmd("stop"); ns.DB.history = {}
print("OK 0.5.3 AFK")
-- 0.5.4 : valeurs "secrètes" en instance (le jeu interdit de les tester ou comparer)
local SECRET = setmetatable({}, {})
rawset(_G, "issecretvalue", function(v) return v == SECRET end)
local realAFK, realSpeed, realCombat, realInst = UnitIsAFK, GetUnitSpeed, UnitAffectingCombat, IsInInstance
UnitIsAFK = function() return SECRET end
GetUnitSpeed = function() return SECRET end
UnitAffectingCombat = function() return SECRET end
cmd("start"); loot()
local tS = ns.DB.current.elapsed
for i = 1, 400 do _Tick(1) end                 -- aucune erreur, même 400 fois
assert(ns.DB.current.elapsed >= tS + 399, "valeurs secrètes : le chrono continue de tourner")
assert(ns.Session.idle == 0, "valeurs secrètes : on ne compte pas d'inactivité")
assert(ns.Session.AutoPause() == nil, "valeur AFK secrète : pas de pause")
IsInInstance = function() return SECRET end; ev("PLAYER_ENTERING_WORLD")
UnitIsAFK, GetUnitSpeed, UnitAffectingCombat, IsInInstance = realAFK, realSpeed, realCombat, realInst
rawset(_G, "issecretvalue", nil)
cmd("stop"); ns.DB.history = {}
print("OK 0.5.4 valeurs secrètes")
-- 0.5.5 : bouton sur la minicarte
local mb = ns.UI.minimapButton
assert(mb and mb._shown == true, "bouton minicarte affiché par défaut")
cmd("minimap"); assert(mb._shown == false and ns.DB.ui.minimapShown == false, "/hl minimap le cache")
cmd("minicarte"); assert(mb._shown == true and ns.DB.ui.minimapShown == true, "/hl minicarte le remontre")
ns.UI.main:Show(); ns.UI.SetTab("options"); _Tick(1)
local t9 = ns.UI.main.opt.toggles[9]; t9._script_OnClick(t9); assert(ns.DB.ui.minimapShown == false, "case des options"); t9._script_OnClick(t9)
local shown = ns.UI.main:IsShown(); mb._script_OnClick(mb, "LeftButton"); assert(ns.UI.main:IsShown() ~= shown, "clic : ouvre / ferme la fenêtre")
mb._script_OnClick(mb, "LeftButton")
cmd("start"); local run = ns.DB.current.running; mb._script_OnClick(mb, "RightButton")
assert(ns.DB.current.running ~= run, "clic droit : pause"); mb._script_OnEnter(mb); cmd("stop"); ns.DB.history = {}
_MAPSHAPE = "SQUARE"; ns.DB.ui.minimapAngle = 45; mb._script_OnEnter(mb)
print("OK 0.5.5 minicarte")
-- 0.6.0 : thèmes fantaisie et sons
local function link(color, id) return "Vous recevez le butin : |c" .. color .. "|Hitem:" .. id .. "::::::::60:|h[X]|h|r." end
assert(ns.defaults.settings.sound == "off" and ns.DB.settings.sound == "off", "sons coupés par défaut")
ev("CHAT_MSG_LOOT", link("ffa335ee", 7910)); _Tick(1)
assert(#_SOUNDS == 0, "aucun son tant que le joueur n'en a pas choisi")
cmd("son kawaii"); assert(ns.DB.settings.sound == "kawaii" and #_SOUNDS == 1 and _SOUNDS[1]:find("kawaii_epic.ogg", 1, true), "exemple au choix du pack")
_SOUNDS = {}
ev("CHAT_MSG_LOOT", link("ffffffff", 2589)); ev("CHAT_MSG_LOOT", link("ff1eff00", 6666)); _Tick(1)
assert(#_SOUNDS == 0, "blanc et vert : pas de son")
ev("CHAT_MSG_LOOT", link("ff0070dd", 1234)); _Tick(1); assert(#_SOUNDS == 0, "bleu sans valeur : silence")
ev("CHAT_MSG_LOOT", link("ff0070dd", 7910)); ev("CHAT_MSG_LOOT", link("nIQ4:", 7910)); ev("CHAT_MSG_LOOT", link("ff0070dd", 7910)); _Tick(1)
assert(#_SOUNDS == 1 and _SOUNDS[1]:find("kawaii_epic", 1, true), "ramassage groupé : un seul son, celui du meilleur objet")
ev("CHAT_MSG_LOOT", link("ff0070dd", 7910)); _Tick(1); assert(_SOUNDS[2]:find("kawaii_epic", 1, true), "25 po : son enjoué")
local function heard(msg) _SOUNDS = {}; ev("CHAT_MSG_LOOT", msg); _Tick(1); return _SOUNDS[1] end
local function pile(n) return "Vous recevez le butin : |cffffffff|Hitem:3820::::::::60:|h[X]|h|rx" .. n .. "." end   -- 0,5 po l'unité
assert(heard(pile(9)) == nil, "4,5 po : silence"); assert(heard(pile(10)):find("kawaii_rare", 1, true), "5 po : petit son, même blanc")
assert(heard(pile(39)):find("rare", 1, true)); assert(heard(pile(40)):find("epic", 1, true), "20 po : son enjoué")
cmd("son 1 3"); assert(heard(pile(2)):find("rare", 1, true) and heard(pile(6)):find("epic", 1, true), "seuils réglables")
cmd("son 9 2"); assert(ns.DB.settings.soundMin == 1 and ns.DB.settings.soundBig == 3, "seuils inversés refusés")
ns.UI.main:Show(); ns.UI.SetTab("options"); _Tick(1); local op = ns.UI.main.opt
op.soundMin:SetText("5"); op.soundBig:SetText("abc"); op.soundBig._script_OnEnterPressed(op.soundBig); assert(ns.DB.settings.soundMin == 1)
op.soundMin:SetText("5"); op.soundBig:SetText("20"); op.soundBig._script_OnEnterPressed(op.soundBig)
assert(ns.DB.settings.soundMin == 5 and ns.DB.settings.soundBig == 20, "champs des options")
local badL = { settings = { soundMin = "x", soundBig = 2 }, ui = {} }; ns.Migrations.Sanitize(badL, ns.defaults); assert(badL.settings.soundMin == 5 and badL.settings.soundBig == 20)
cmd("sound anime"); _SOUNDS = {}; ev("CHAT_MSG_LOOT", link("ffff8000", 999999)); _Tick(1)
assert(_SOUNDS[1]:find("anime_legendary", 1, true), "objet inconnu du cache : la couleur du lien suffit")
_G.MailFrame = { IsShown = function() return true end }; _SOUNDS = {}
ev("CHAT_MSG_LOOT", link("ffa335ee", 7910)); _Tick(1); assert(#_SOUNDS == 0, "courrier : pas de son"); _G.MailFrame = nil
ns.UI.main:Show(); ns.UI.SetTab("options"); _Tick(1)
local sg = ns.UI.main.opt.groups.sound
sg.buttons[1]._script_OnClick(sg.buttons[1]); assert(ns.DB.settings.sound == "off" and #_SOUNDS == 0, "bouton Aucun")
cmd("son arcade"); cmd("son non"); assert(ns.DB.settings.sound == "off"); cmd("son n'importe"); assert(ns.DB.settings.sound == "off")
for _, pack in ipairs(ns.Sounds.ORDER) do if pack ~= "off" then for _, n in ipairs({ "rare", "epic", "legendary", "goal" }) do
    assert(_FileExists("Media/Sounds/" .. pack .. "_" .. n .. ".ogg"), pack .. " " .. n) end end end
for _, name in ipairs(ns.Theme.ORDER) do
    local bad = { settings = { theme = name, sound = "off" }, ui = {} }
    ns.Migrations.Sanitize(bad, ns.defaults); assert(bad.settings.theme == name, "thème gardé au rechargement : " .. name)
    assert(ns.UI.SetTheme(name)); _Tick(1); assert(ns.L["th_" .. name])
    for _, k in ipairs({ "bg", "panel", "line", "accent", "accent2", "title", "text", "muted", "good", "warn", "bad" }) do assert(ns.Theme.C[k], name .. " " .. k) end
    if ns.Theme.C.art then assert(_FileExists("Media/Art/" .. ns.Theme.C.art .. ".tga")) end
end
cmd("theme arc-en-ciel"); _Tick(1); local a1 = ns.Theme.C.accent[1] + ns.Theme.C.accent[2] * 10; _Tick(3)
assert(math.abs(a1 - ns.Theme.C.accent[1] - ns.Theme.C.accent[2] * 10) > 0.01, "l'arc-en-ciel défile")
cmd("theme manga"); assert(ns.DB.settings.theme == "kawaii"); cmd("theme cyberpunk"); assert(ns.DB.settings.theme == "cyber")
cmd("theme nuit"); assert(ns.Theme.C.art == nil and not ns.Theme.C.cycle and ns.Theme.THEMES.night.accent[1] == 1, "retour à la nuit : ni dessin ni défilement")
cmd("stop"); ns.DB.history = {}
print("OK 0.6.0 thèmes et sons")
-- 0.6.1 : pause sans butin, en extérieur seulement
ns.DB.settings.pauseDry = true; _SPEED, _COMBAT, _INST, _AFK = 7, false, false, false
local function wait(n) for _ = 1, n do _Tick(1) end end
_SetZone("Winterspring"); cmd("start"); loot(); wait(60); loot()
local d0 = ns.DB.current.elapsed
wait(290); assert(ns.DB.current.elapsed >= d0 + 289, "avant la limite, le temps compte")
wait(30); assert(math.abs(ns.DB.current.elapsed - d0) <= 2, "à 5 min, elles sont retirées et le chrono s'arrête")
local _, dl = ns.UI.StateColor(); assert(dl == ns.L.state_dry)
assert(math.abs(ns.DB.current.zoneSec["Winterspring"] - ns.DB.current.elapsed) <= 2, "la zone aussi")
loot(); wait(10); assert(ns.DB.current.elapsed >= d0 + 9, "le butin relance le chrono")
loot(); d0 = ns.DB.current.elapsed; wait(200); _COMBAT = true; wait(1); _COMBAT = false; wait(200)
assert(ns.DB.current.elapsed >= d0 + 400, "un combat remet le compteur à zéro")
wait(200); assert(ns.Session.AutoPause() == "dry"); _COMBAT = true; wait(1); assert(ns.Session.AutoPause() == nil, "un combat relance"); _COMBAT = false
_INST = true; d0 = ns.DB.current.elapsed; wait(900); assert(ns.DB.current.elapsed >= d0 + 899, "en instance : tout le temps compte"); _INST = false
-- AFK et sans butin ensemble : jamais retiré deux fois
loot(); wait(30); d0 = ns.DB.current.elapsed; _SPEED = 0; wait(265); _AFK = true; wait(5); _AFK = false; _SPEED = 7; wait(5)
assert(math.abs(ns.DB.current.elapsed - d0 - 5) <= 3, "AFK puis sans butin : une seule fois")
cmd("pause"); cmd("pause"); assert(ns.Session.AutoPause() == nil and ns.DB.current.running)
cmd("sansbutin 1"); loot(); wait(70); assert(ns.Session.AutoPause() == "dry", "délai réglable"); cmd("noloot off"); assert(ns.Session.AutoPause() == nil and not ns.DB.settings.pauseDry)
cmd("noloot 5"); assert(ns.DB.settings.pauseDry and ns.DB.settings.dryMinutes == 5); cmd("noloot 0.2"); assert(ns.DB.settings.dryMinutes == 5)
local t10 = ns.UI.main.opt.toggles[10]; t10._script_OnClick(t10); assert(ns.DB.settings.pauseDry == false); t10._script_OnClick(t10)
cmd("stop"); ns.DB.history = {}
print("OK 0.6.1 pause sans butin")
-- 0.7.0 : valeur par monstre
local M = ns.Mobs
local function guid(npc, n) return "Creature-0-4615-1-3278-" .. npc .. "-" .. n end
local function slot(id, ...) return { link = "|cffffffff|Hitem:" .. id .. "::::::::60:|h[X]|h|r", src = { ... } } end
local function got(id, n) ev("CHAT_MSG_LOOT", "Vous recevez le butin : |cffffffff|Hitem:" .. id .. "::::::::60:|h[X]|h|rx" .. n .. ".") end
assert(M.NpcID(guid(3456, "A")) == 3456 and M.NpcID("GameObject-0-1-1-1-55-A") == nil and M.NpcID("Player-1-ME") == nil)
assert(M.Summary(3456) == nil, "jamais tué : rien")
-- ramassage de zone : deux monstres différents, une pile mélangée, des pièces
_LOOT = { { coin = true, src = { guid(3456, "A"), 100, guid(99, "B"), 300 } }, slot(4306, guid(3456, "A"), 1, guid(99, "B"), 2) }
ev("LOOT_READY"); got(4306, 3); ev("CHAT_MSG_MONEY", "Vous recevez le butin : 4 Argent")
local a, b = M.Summary(3456), M.Summary(99)
assert(a.kills == 1 and a.value == 100 + 900 and b.value == 300 + 1800, "chacun son butin")
assert(a.best == 4306 and a.bestCount == 1)
-- même cadavre rouvert ou dépecé : pas un monstre de plus
_LOOT = { slot(2770, guid(3456, "A"), 1) }; ev("LOOT_READY"); ev("LOOT_READY"); got(2770, 1)
assert(M.Summary(3456).kills == 1 and M.Summary(3456).value == 2100, "le dépeçage s'ajoute au même monstre")
-- objet gagné par un autre : jamais confirmé dans le chat, jamais compté
_LOOT = { slot(7910, guid(3456, "C"), 1) }; ev("LOOT_READY"); assert(M.Summary(3456).kills == 2 and M.Summary(3456).value == 1050)
-- cadavre vide tué par moi ou mon familier ; pas ceux des autres ; pas compté deux fois
ev("PARTY_KILL", "Player-1-ME", guid(3456, "D")); ev("PARTY_KILL", "Pet-0-1-1-1-416-AA", guid(3456, "E")); ev("PARTY_KILL", "Player-1-BOB", guid(3456, "F")); ev("PARTY_KILL", "Player-1-ME", guid(3456, "C"))
assert(M.Summary(3456).kills == 4)
-- minerai juste après : ne va pas au monstre
_LOOT = { slot(2770, "GameObject-0-1-1-1-55-A", 2) }; local before = ns.DB.mobs[3456].items[2770]
ev("LOOT_READY"); got(2770, 2); assert(ns.DB.mobs[3456].items[2770] == before, "un filon n'est pas un monstre")
-- provenance trop vieille
_LOOT = { slot(3820, guid(3456, "C"), 1) }; ev("LOOT_READY"); _Tick(200); got(3820, 1); assert(ns.DB.mobs[3456].items[3820] == nil)
-- valeurs secrètes (instance) : aucune erreur, rien de noté
rawset(_G, "issecretvalue", function(v) return v == SECRET end)
_LOOT = { slot(7910, SECRET, 1), { coin = true, src = { SECRET, SECRET } } }; ev("LOOT_READY"); got(7910, 1); ev("CHAT_MSG_MONEY", "Vous recevez le butin : 4 Argent")
ev("PARTY_KILL", SECRET, SECRET); assert(ns.DB.mobs[3456].items[7910] == nil and ns.DB.mobs[3456].kills == 4)
-- infobulle
local lines = {}; local oldTip = GameTooltip
GameTooltip = { AddDoubleLine = function(_, l, r) lines[#lines + 1] = l .. " " .. r end }
_UNITTIP(GameTooltip, { guid = SECRET }); _UNITTIP(GameTooltip, {}); _UNITTIP(GameTooltip, { guid = guid(777, "A") }); assert(#lines == 0)
_UNITTIP(GameTooltip, { guid = guid(3456, "Z") }); assert(#lines == 2 and lines[1]:find("4", 1, true) and lines[2]:find("Minerai", 1, true), table.concat(lines, "/"))
lines = {}; cmd("monstres off"); _UNITTIP(GameTooltip, { guid = guid(3456, "Z") }); assert(#lines == 0); cmd("mobs on")
lines = {}; _UNITTIP({}, { guid = guid(3456, "Z") }); assert(#lines == 0, "seulement l'infobulle principale")
GameTooltip = oldTip; rawset(_G, "issecretvalue", nil)
local t11 = ns.UI.main.opt.toggles[11]; t11._script_OnClick(t11); assert(ns.DB.settings.mobTooltip == false); t11._script_OnClick(t11)
local badM = { settings = {}, ui = {}, mobs = { [1] = "x", [2] = { kills = 1, coin = 0, items = {} } } }; ns.Migrations.Sanitize(badM, ns.defaults); assert(badM.mobs[1] == nil and badM.mobs[2])
cmd("mobs reset"); assert(next(ns.DB.mobs) == nil); cmd("stop"); ns.DB.history = {}; _LOOT = {}
print("OK 0.7.0 valeur par monstre")
-- 0.7.1 : caisses ouvertes dans les sacs
local function ses() return ns.DB.current and #ns.DB.current.events or 0 end
local BOX = "Item-4615-0-40000001ABCD"
local function money() ev("CHAT_MSG_MONEY", "Vous recevez le butin : 4 Argent") end
cmd("stop"); assert(ns.DB.settings.countOpened == false)
_LOOT = { slot(7910, BOX, 1), { coin = true, src = { BOX, 400 } } }
ev("LOOT_READY"); ev("LOOT_CLOSED"); got(7910, 1); money(); assert(ns.DB.current == nil, "une caisse ne démarre même pas de session")
cmd("start"); ev("LOOT_READY"); _Tick(60); got(7910, 1); money(); assert(ses() == 0, "fenêtre restée ouverte longtemps"); ev("LOOT_CLOSED")
ev("LOOT_READY"); ev("LOOT_CLOSED"); ev("LOOT_READY"); ev("LOOT_CLOSED"); got(7910, 1); got(7910, 1); assert(ses() == 0, "deux caisses à la suite")
_LOOT = { slot(7910, guid(3456, "Q"), 1), { coin = true, src = { guid(3456, "Q"), 400 } } }
ev("LOOT_READY"); ev("LOOT_CLOSED"); got(7910, 1); money(); assert(ses() == 2, "un monstre juste après compte bien")
_LOOT = { slot(7910, BOX, 1) }; ev("LOOT_READY"); ev("LOOT_CLOSED"); _Tick(10); got(7910, 1); assert(ses() == 3, "plus tard : normal")
_LOOT = { slot(7910, nil, 1) }; ev("LOOT_READY"); ev("LOOT_OPENED", true, true); got(7910, 1); assert(ses() == 3, "le jeu dit que ça vient d'un objet"); ev("LOOT_CLOSED")
_Tick(10); rawset(_G, "issecretvalue", function(v) return v == SECRET end)
_LOOT = { slot(7910, SECRET, 1) }; ev("LOOT_READY"); ev("LOOT_OPENED", SECRET, SECRET); got(7910, 1); assert(ses() == 4, "illisible : on compte"); ev("LOOT_CLOSED"); rawset(_G, "issecretvalue", nil)
cmd("caisses on"); assert(ns.DB.settings.countOpened); _LOOT = { slot(7910, BOX, 1) }; ev("LOOT_READY"); got(7910, 1); assert(ses() == 5, "option activée"); ev("LOOT_CLOSED"); cmd("crates off")
local t12 = ns.UI.main.opt.toggles[12]; t12._script_OnClick(t12); assert(ns.DB.settings.countOpened); t12._script_OnClick(t12); assert(not ns.DB.settings.countOpened)
cmd("stop"); ns.DB.history = {}; ns.Mobs.Reset(); _LOOT = {}
print("OK 0.7.1 caisses")

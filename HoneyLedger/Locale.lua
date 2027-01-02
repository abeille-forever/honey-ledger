-- Honey Ledger : textes en anglais et en français.
-- La langue suit celle du jeu (frFR -> français, tout le reste -> anglais),
-- sauf si tu la forces avec /hl lang fr|en|auto.
local _, ns = ...

local strings = { enUS = {}, frFR = {} }
local en, fr = strings.enUS, strings.frFR

-- Interface -----------------------------------------------------------------
en.btn_start, fr.btn_start       = "Start", "Démarrer"
en.btn_pause, fr.btn_pause       = "Pause", "Pause"
en.btn_resume, fr.btn_resume     = "Resume", "Reprendre"
en.btn_stop, fr.btn_stop         = "End", "Terminer"
en.btn_reset, fr.btn_reset       = "Reset", "Réinit."
en.btn_confirm, fr.btn_confirm   = "Sure?", "Sûr ?"
en.btn_clear, fr.btn_clear       = "Clear history", "Vider l'historique"

en.state_none, fr.state_none     = "No session", "Aucune session"
en.state_run, fr.state_run       = "Running", "En cours"
en.state_paused, fr.state_paused = "Paused", "En pause"
en.state_taxi, fr.state_taxi     = "Paused: flying", "En pause : en vol"
en.state_rest, fr.state_rest     = "Paused: resting", "En pause : au repos"
en.state_dry, fr.state_dry       = "Paused: no loot", "En pause : pas de butin"
en.state_afk, fr.state_afk       = "Paused: AFK", "En pause : AFK"

en.hero_cap, fr.hero_cap         = "GOLD PER HOUR", "OR PAR HEURE"
en.hero_total, fr.hero_total     = "TOTAL", "TOTAL"
en.hero_items, fr.hero_items     = "%d items", "%d objets"

en.m_pnj, fr.m_pnj               = "VENDOR", "PNJ"
en.m_hv, fr.m_hv                 = "AH", "HV"
en.m_best, fr.m_best             = "BEST", "MIXTE"
en.m_pnj_d, fr.m_pnj_d           = "Value: vendor sell price (the safest)", "Valeur : revente aux PNJ (la plus sûre)"
en.m_hv_d, fr.m_hv_d             = "Value: auction house price (last scan)", "Valeur : prix de l'hôtel des ventes (dernier scan)"
en.m_best_d, fr.m_best_d         = "Value: the better of both, item by item", "Valeur : le meilleur des deux, objet par objet"

en.tab_session, fr.tab_session   = "Session", "Session"
en.tab_spots, fr.tab_spots       = "Spots", "Spots"
en.tab_history, fr.tab_history   = "History", "Historique"

en.cat_coin, fr.cat_coin         = "Coin looted", "Or ramassé"
en.cat_grey, fr.cat_grey         = "Grey items", "Objets gris"
en.cat_mats, fr.cat_mats         = "Materials", "Matériaux"
en.cat_food, fr.cat_food         = "Food & consumables", "Nourriture et conso"
en.cat_green, fr.cat_green       = "Greens", "Verts"
en.cat_blue, fr.cat_blue         = "Blues & above", "Bleus et plus"
en.cat_other, fr.cat_other       = "Other", "Autres"

en.top_title, fr.top_title       = "TOP LOOT", "TOP DU BUTIN"
en.spots_hint = "Farm at least 2 minutes in a zone to see it here, and 10 minutes to rank it. It is automatic: time and loot are counted in the zone you are standing in."
fr.spots_hint = "Farme au moins 2 minutes dans une zone pour la voir ici, et 10 minutes pour qu'elle soit classée. Le calcul est automatique : le temps et le butin sont comptés dans la zone où tu te trouves."
en.spots_short, fr.spots_short = "too short to rank", "trop court pour classer"
en.history_hint, fr.history_hint = "Finished sessions will show up here.", "Les sessions terminées apparaîtront ici."

en.goal_none, fr.goal_none       = "No goal. Set one in Options or type /hl goal 300", "Pas d'objectif. Règles-en un dans Options ou tape /hl objectif 300"
en.goal_title, fr.goal_title     = "Goal", "Objectif"
en.goal_done, fr.goal_done       = "Goal reached!", "Objectif atteint !"
en.goal_msg, fr.goal_msg         = "goal reached, well done!", "objectif atteint, bien joué !"

en.tt_open, fr.tt_open           = "Click: open the window", "Clic : ouvrir la fenêtre"
en.tt_pause, fr.tt_pause         = "Right-click: pause / resume", "Clic droit : pause / reprise"
en.tt_drag, fr.tt_drag           = "Drag: move", "Glisser : déplacer"


-- Onglet Options -------------------------------------------------------------
en.tab_options, fr.tab_options   = "Options", "Options"
en.opt_language, fr.opt_language = "LANGUAGE", "LANGUE"
en.opt_auto, fr.opt_auto         = "Auto", "Auto"
en.opt_theme, fr.opt_theme       = "THEME", "THÈME"
en.th_night, fr.th_night         = "Night", "Nuit"
en.th_honey, fr.th_honey         = "Honey", "Miel"
en.th_slate, fr.th_slate         = "Slate", "Ardoise"
en.th_cyber, fr.th_cyber         = "Cyber", "Cyber"
en.th_kawaii, fr.th_kawaii       = "Kawaii", "Kawaii"
en.th_rainbow, fr.th_rainbow     = "Rainbow", "Arc-en-ciel"
en.opt_sound, fr.opt_sound       = "LOOT SOUNDS  |cff808890(by value)|r", "SONS DE BUTIN  |cff808890(selon la valeur)|r"
en.snd_off, fr.snd_off           = "Off", "Aucun"
en.snd_kawaii, fr.snd_kawaii     = "Kawaii", "Kawaii"
en.snd_arcade, fr.snd_arcade     = "Arcade", "Arcade"
en.snd_anime, fr.snd_anime       = "Anime", "Anime"
en.c_sound_set, fr.c_sound_set   = "loot sounds: %s", "sons de butin : %s"
en.opt_snd_min, fr.opt_snd_min   = "From", "Dès"
en.opt_snd_big, fr.opt_snd_big   = "gold, bigger from", "po, plus fort dès"
en.c_sound_levels, fr.c_sound_levels = "sound from %s gold, bigger sound from %s gold", "son à partir de %s po, son plus enjoué à partir de %s po"
en.c_sound_example, fr.c_sound_example = "example: /hl sound kawaii  (off, kawaii, arcade, anime)  or  /hl sound 5 20  (values in gold)", "exemple : /hl son kawaii  (off, kawaii, arcade, anime)  ou  /hl son 5 20  (valeurs en or)"
en.opt_size, fr.opt_size         = "WINDOW SIZE", "TAILLE DE LA FENÊTRE"
en.opt_goal, fr.opt_goal         = "GOAL  (in gold)", "OBJECTIF  (en or)"
en.opt_ok, fr.opt_ok             = "OK", "OK"
en.opt_data, fr.opt_data         = "DATA", "DONNÉES"
en.opt_source, fr.opt_source     = "AUCTION HOUSE PRICES", "PRIX DE L'HÔTEL DES VENTES"
en.opt_tsm, fr.opt_tsm           = "TSM PRICE  (name or formula)", "PRIX TSM  (nom ou formule)"
en.opt_src_ok, fr.opt_src_ok     = "Auctionator detected", "Auctionator détecté"
en.opt_src_none, fr.opt_src_none = "Auctionator not found: install it for AH values", "Auctionator introuvable : installe-le pour les valeurs HV"
en.opt_t_fee, fr.opt_t_fee       = "Subtract the AH fee (5 %)", "Retirer la taxe de l'HV (5 %)"
en.opt_t_auto, fr.opt_t_auto     = "Start on the first loot", "Démarrer au premier butin"
en.opt_t_rest, fr.opt_t_rest     = "Pause in rested areas", "Pause en zone de repos"
en.opt_t_opened, fr.opt_t_opened = "Count opened crates and bags", "Compter les caisses ouvertes"
en.opt_t_recv, fr.opt_t_recv     = "Count received items", "Compter les objets reçus"
en.opt_t_bar, fr.opt_t_bar       = "Show the mini bar", "Afficher la mini-barre"
en.opt_t_minimap, fr.opt_t_minimap = "Show the minimap button", "Bouton sur la minicarte"
en.c_theme_set, fr.c_theme_set   = "theme: %s", "thème : %s"
en.c_theme_example, fr.c_theme_example = "example: /hl theme honey  (night, honey, slate, cyber, kawaii, rainbow)", "exemple : /hl theme miel  (nuit, miel, ardoise, cyber, kawaii, arc-en-ciel)"
en.c_size_set, fr.c_size_set     = "size: %s", "taille : %s"
en.c_size_example, fr.c_size_example = "example: /hl size 1.2  (from 0.8 to 1.5)", "exemple : /hl taille 1.2  (de 0.8 à 1.5)"

-- Commandes -----------------------------------------------------------------
en.word_on, fr.word_on           = "on", "activé"
en.word_off, fr.word_off         = "off", "désactivé"
en.word_found, fr.word_found     = "found", "trouvé"
en.word_missing, fr.word_missing = "missing", "absent"

en.c_already, fr.c_already       = "a session is already running.", "une session est déjà en cours."
en.c_nosession, fr.c_nosession   = "no session running.", "aucune session en cours."
en.c_stopped, fr.c_stopped       = "session ended and saved to the history.", "session terminée et rangée dans l'historique."
en.c_discarded, fr.c_discarded   = "session discarded (nothing was kept).", "session abandonnée (rien n'a été gardé)."
en.c_reset, fr.c_reset           = "session restarted from zero.", "session remise à zéro."
en.c_reset_all, fr.c_reset_all   = "session and history wiped.", "session et historique effacés."
en.c_goal_removed, fr.c_goal_removed = "goal removed.", "objectif retiré."
en.c_goal_zero, fr.c_goal_zero   = "goal restarted from zero.", "objectif remis à zéro."
en.c_goal_example, fr.c_goal_example = "example: /hl goal 300", "exemple : /hl objectif 300"
en.c_goal_set, fr.c_goal_set     = "goal: %s", "objectif : %s"
en.c_source_example, fr.c_source_example = "example: /hl source auctionator  or  /hl source tsm myprice", "exemple : /hl source auctionator  ou  /hl source tsm prixjuste"
en.c_source_set, fr.c_source_set = "AH source: %s", "source HV : %s"
en.c_cut_example, fr.c_cut_example = "example: /hl cut 5", "exemple : /hl commission 5"
en.c_cut_set, fr.c_cut_set       = "AH fee: %s %%", "commission HV : %s %%"
en.c_onoff, fr.c_onoff           = "use on or off, for example /hl %s on", "utilise on ou off, par exemple /hl %s on"
en.c_toggled, fr.c_toggled       = "%s: %s", "%s : %s"
en.c_st_auc, fr.c_st_auc         = "Auctionator: %s", "Auctionator : %s"
en.c_st_tsm, fr.c_st_tsm         = "TSM: %s", "TSM : %s"
en.c_st_src, fr.c_st_src         = "AH source: %s | fee: %s %%", "source HV : %s | commission : %s %%"
en.c_st_zone, fr.c_st_zone       = "detected zone: %s", "zone détectée : %s"
en.c_split, fr.c_split = "new instance: the previous session was saved in History.", "nouvelle instance : la session précédente est enregistrée dans l'historique."
en.opt_t_taxi, fr.opt_t_taxi = "Pause during flights", "Pause pendant les vols"
en.opt_t_afk, fr.opt_t_afk   = "Pause when AFK", "Pause quand je suis AFK"
en.opt_t_dry, fr.opt_t_dry   = "Pause when not looting (outdoors)", "Pause sans butin (en extérieur)"
en.c_dry_set, fr.c_dry_set   = "pause after %s min without loot (outdoors).", "pause après %s min sans butin (en extérieur)."
en.c_dry_example, fr.c_dry_example = "example: /hl noloot 5  (minutes, 1 to 60)  or  /hl noloot off", "exemple : /hl sansbutin 5  (minutes, de 1 à 60)  ou  /hl sansbutin off"
en.opt_t_mobs, fr.opt_t_mobs = "Mob value in its tooltip", "Valeur du monstre dans l'infobulle"
en.mob_value, fr.mob_value   = "Honey Ledger: per kill", "Honey Ledger : par monstre tué"
en.mob_kills, fr.mob_kills   = "(kills: %d)", "(tués : %d)"
en.mob_best, fr.mob_best     = "Best drop", "Meilleur butin"
en.c_mobs_reset, fr.c_mobs_reset = "mob values restarted from zero.", "valeurs des monstres remises à zéro."
en.c_mobs_example, fr.c_mobs_example = "example: /hl mobs on  |  off  |  reset", "exemple : /hl monstres on  |  off  |  reset"
en.opt_t_split, fr.opt_t_split = "New session for each instance", "Nouvelle session par instance"
en.c_db_newer, fr.c_db_newer = "your saved data comes from a newer version of the addon. Please update Honey Ledger.", "tes données viennent d'une version plus récente de l'addon. Mets Honey Ledger à jour."
en.c_db_error, fr.c_db_error = "could not convert your saved data (step %s): %s. Please report this bug.", "impossible de convertir tes données (étape %s) : %s. Signale ce bug s'il te plaît."
en.c_version, fr.c_version = "version: %s (data format %s)", "version : %s (format des données %s)"
en.c_lang_set, fr.c_lang_set     = "language: %s", "langue : %s"
en.c_lang_example, fr.c_lang_example = "example: /hl lang en  |  fr  |  auto", "exemple : /hl lang fr  |  en  |  auto"

en.help = [[commands (French commands work too):
  |cffffd133/hl|r  open / close the window
  |cffffd133/hl bar|r  show / hide the mini bar
  |cffffd133/hl minimap|r  show / hide the minimap button
  |cffffd133/hl start|r  |cffffd133pause|r  |cffffd133end|r  |cffffd133cancel|r  manage the session
  |cffffd133/hl reset|r  restart the session from zero  (|cffffd133/hl reset all|r also wipes the history)
  |cffffd133/hl goal 300|r  goal in gold  (|cffffd133goal stop|r to remove, |cffffd133goal zero|r to restart the count)
  |cffffd133/hl source auctionator|r  or  |cffffd133/hl source tsm myprice|r  price used for the AH value
  |cffffd133/hl cut 5|r  subtract a 5% AH fee
  |cffffd133/hl auto on|off|r  auto-start on the first loot
  |cffffd133/hl rest on|off|r  auto-pause in rested areas
  |cffffd133/hl noloot 5|r  pause after 5 minutes without loot, outdoors  (|cffffd133noloot off|r to disable)
  |cffffd133/hl mobs on|off|r  what each mob gave you, in its tooltip  (|cffffd133mobs reset|r to start over)
  |cffffd133/hl crates on|off|r  also count what you open from your bags (Real crates, lockboxes)
  |cffffd133/hl received on|off|r  also count "received" items (quests, purchases)
  |cffffd133/hl status|r  check the price sources
  |cffffd133/hl theme honey|r  night, honey, slate, cyber, kawaii or rainbow
  |cffffd133/hl sound kawaii|r  loot sounds: off, kawaii, arcade or anime
  |cffffd133/hl sound 5 20|r  small sound from 5 gold, bigger one from 20
  |cffffd133/hl size 1.2|r  window size
  |cffffd133/hl version|r  show the addon version
  |cffffd133/hl lang en|fr|auto|r  language]]

fr.help = [[commandes (les commandes en anglais marchent aussi) :
  |cffffd133/hl|r  ouvre / ferme la fenêtre
  |cffffd133/hl barre|r  affiche / cache la mini-barre
  |cffffd133/hl minicarte|r  affiche / cache le bouton de la minicarte
  |cffffd133/hl demarrer|r  |cffffd133pause|r  |cffffd133terminer|r  |cffffd133annuler|r  gère la session
  |cffffd133/hl reset|r  remet la session à zéro  (|cffffd133/hl reset tout|r efface aussi l'historique)
  |cffffd133/hl objectif 300|r  objectif en or  (|cffffd133objectif stop|r pour l'enlever, |cffffd133objectif zero|r pour repartir de 0)
  |cffffd133/hl source auctionator|r  ou  |cffffd133/hl source tsm prixjuste|r  prix utilisé pour la valeur HV
  |cffffd133/hl commission 5|r  retire 5 % de commission HV
  |cffffd133/hl auto on|off|r  démarrage automatique au premier butin
  |cffffd133/hl repos on|off|r  pause auto en zone de repos
  |cffffd133/hl sansbutin 5|r  pause après 5 minutes sans butin, en extérieur  (|cffffd133sansbutin off|r pour couper)
  |cffffd133/hl monstres on|off|r  ce que chaque monstre t'a rapporté, dans son infobulle  (|cffffd133monstres reset|r pour repartir de zéro)
  |cffffd133/hl caisses on|off|r  compter aussi ce que tu ouvres dans tes sacs (caisses des Réaux, coffrets)
  |cffffd133/hl recus on|off|r  compter aussi les objets "reçus" (quêtes, achats)
  |cffffd133/hl etat|r  vérifie les sources de prix
  |cffffd133/hl theme miel|r  nuit, miel, ardoise, cyber, kawaii ou arc-en-ciel
  |cffffd133/hl son kawaii|r  sons de butin : off, kawaii, arcade ou anime
  |cffffd133/hl son 5 20|r  petit son dès 5 po, plus enjoué dès 20
  |cffffd133/hl taille 1.2|r  taille de la fenêtre
  |cffffd133/hl version|r  affiche la version de l'addon
  |cffffd133/hl langue fr|en|auto|r  langue]]

---------------------------------------------------------------------------
-- Accès : ns.L.clé  (texte)  et  ns.Lf("clé", ...)  (texte avec %s / %d)
---------------------------------------------------------------------------
local function Current()
    local pick = ns.DB and ns.DB.settings and ns.DB.settings.lang
    if not pick or pick == "auto" then pick = GetLocale and GetLocale() or "enUS" end
    if pick == "fr" then pick = "frFR" elseif pick == "en" then pick = "enUS" end
    return strings[pick] or en
end

ns.L = setmetatable({}, {
    __index = function(_, key)
        return Current()[key] or en[key] or key
    end,
})

function ns.Lf(key, ...)
    return string.format(ns.L[key], ...)
end

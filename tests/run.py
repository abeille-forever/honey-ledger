"""Honey Ledger test runner.

Loads the addon files into a real Lua interpreter (through the `lupa` package)
with a fake WoW API, then plays tests/scenario.lua: loot messages, sessions,
commands in English and French, the Options tab, goals...

Run:  pip install lupa  &&  python tests/run.py
The fake API accepts any call, so these tests check the addon's logic,
not that every real WoW API call exists. Always test in game as well.
"""
import lupa, os, sys
from lupa import LuaRuntime
lua = LuaRuntime(unpack_returned_tuples=True)
prelude = r'''
local t0 = 1000
_clock = t0
function GetTime() return _clock end
time = function() return 1765800000 + (_clock - t0) end
date = os.date
tinsert = table.insert
UISpecialFrames = {}
STANDARD_TEXT_FONT = "Fonts\\ARIALN.TTF"
UIParent = {}
GameTooltip = setmetatable({}, {__index=function() return function() end end})
function geterrorhandler() return function(e) print("ERREUR:", e) end end
-- frFR strings
LOOT_ITEM_SELF = "Vous recevez le butin : %s."
LOOT_ITEM_SELF_MULTIPLE = "Vous recevez le butin : %sx%d."
LOOT_ITEM_PUSHED_SELF = "Vous recevez l'objet : %s."
LOOT_ITEM_PUSHED_SELF_MULTIPLE = "Vous recevez l'objet : %sx%d."
YOU_LOOT_MONEY = "Vous recevez le butin : %s"
LOOT_MONEY_SPLIT = "Votre part du butin est de %s."
GOLD_AMOUNT = "%d Or"; SILVER_AMOUNT = "%d Argent"; COPPER_AMOUNT = "%d Cuivre"
local function Proxy()
  local p = {}
  local mt = {}
  mt.__index = function(t,k)
    if k == "GetWidth" then return function() return 100 end end
    if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 0, 0 end end
    if k == "IsShown" then return function(self) return self._shown ~= false and self._shown ~= nil and self._shown end end
    if k == "Show" then return function(self) self._shown = true; if self._onshow then self._onshow() end end end
    if k == "Hide" then return function(self) self._shown = false end end
    if k == "SetShown" then return function(self,v) self._shown = v end end
    if k == "SetScript" then return function(self, n, fn) self["_script_"..n] = fn; if n=="OnShow" then self._onshow = fn end end end
    if k == "SetText" then return function(self, s) self._text = s end end
    if k == "SetAlpha" then return function(self, a) self._alpha = a end end
    if k == "GetText" then return function(self) return self._text end end
    if k == "HasFocus" then return function() return false end end
    return function(self, ...) 
      if k:match("^Create") then return Proxy() end
      return nil 
    end
  end
  return setmetatable(p, mt)
end
local allFrames = {}
function CreateFrame(kind, name, parent, tpl)
  local f = Proxy(); f._kind=kind; allFrames[#allFrames+1]=f
  if name then _G[name] = f end
  return f
end
function _FireEvent(evt, ...) 
  for _,f in ipairs(allFrames) do
    local fn = f._script_OnEvent
    if fn and f._events and f._events[evt] then fn(f, evt, ...) end
  end
end
-- patch RegisterEvent to remember events
local origCF = CreateFrame
CreateFrame = function(...) 
  local f = origCF(...)
  f._events = {}
  rawset(f, "RegisterEvent", function(self, e) self._events[e]=true end)
  return f
end
function _Tick(dt)
  _clock = _clock + dt
  for i=#_timers,1,-1 do if _timers[i].at <= _clock then local t=table.remove(_timers,i); t.fn() end end
  for _,f in ipairs(allFrames) do
    local fn = f._script_OnUpdate
    if fn then fn(f, dt) end
  end
end
-- items
local ITEMS = {
  [2770]={"Minerai de cuivre",1,"icon1",250,7,0},   -- mats, white
  [3820]={"Pétale d'esprit des bois",1,"icon2",0,7,0},
  [7910]={"Cristal des arcanes",3,"icon3",4000,7,0},
  [2589]={"Tissu de lin",1,"icon4",13,7,0},
  [4306]={"Étoffe de soie",1,"icon5",100,7,0},
  [1234]={"Dent cassée",0,"icon6",50,15,0},
  [5555]={"Pain rassis",1,"icon7",5,0,5},
  [6666]={"Lame verte",2,"icon8",1500,2,7},
}
C_Item = { GetItemInfo = function(id) local i = ITEMS[id]; if not i then return nil end; return i[1],"link",i[2],0,0,"t","s",1,"",i[3],i[4],i[5],i[6] end,
           RequestLoadItemDataByID = function() end }
-- Auctionator mock
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(caller,id)
  local P = {[2770]=1100,[7910]=250000,[4306]=900,[3820]=5000,[6666]=8000}
  return P[id] end } } }
local zone = "Un'Goro Crater"
GetRealZoneText = function() return zone end
function _SetZone(z) zone = z; _FireEvent("ZONE_CHANGED_NEW_AREA") end
IsResting = function() return false end
_TAXI, _INST, _INSTID, _DEAD = false, false, 0, false
UnitOnTaxi = function() return _TAXI end
_SOUNDS = {}
PlaySoundFile = function(path, channel) _SOUNDS[#_SOUNDS+1] = path; return true end
CreateColor = function(r,g,b,a) return {r=r,g=g,b=b,a=a} end
Minimap = CreateFrame("Frame")
_MAPSHAPE = "ROUND"
GetMinimapShape = function() return _MAPSHAPE end
GetCursorPosition = function() return 0, 0 end
_AFK, _SPEED, _COMBAT = false, 0, false
UnitIsAFK = function() return _AFK end
GetUnitSpeed = function() return _SPEED end
UnitAffectingCombat = function() return _COMBAT end
UnitCastingInfo = function() return nil end
UnitChannelInfo = function() return nil end
IsInInstance = function() return _INST end
GetInstanceInfo = function() return "x", "party", 1, "", 5, 0, false, _INSTID end
UnitIsDeadOrGhost = function() return _DEAD end
-- loot window: _LOOT = { { link=..., coin=bool, src={guid, n, ...} }, ... }
_LOOT = {}
GetNumLootItems = function() return #_LOOT end
GetLootSlotType = function(i) return _LOOT[i].coin and 2 or 1 end
GetLootSlotLink = function(i) return _LOOT[i].link end
GetLootSourceInfo = function(i) return table.unpack(_LOOT[i].src) end
UnitGUID = function(u) return u == "player" and "Player-1-ME" or (u == "pet" and "Pet-0-1-1-1-416-AA") or nil end
Enum = { TooltipDataType = { Unit = 2 } }
TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) _UNITTIP = fn end }
SlashCmdList = {}
_LOCALE = "frFR"
function GetLocale() return _LOCALE end
_timers = {}
C_Timer = { After = function(sec, fn) _timers[#_timers+1] = {at=_clock+sec, fn=fn} end }
'''
lua.execute(prelude)
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
base = os.path.join(HERE, '..', 'HoneyLedger')
# Load the addon files in the exact order of the .toc, like the game does
toc = open(os.path.join(base, 'HoneyLedger.toc'), encoding='utf-8').read().splitlines()
files = [l.strip().replace('\\', '/') for l in toc if l.strip().endswith('.lua') and not l.startswith('#')]

# Strict mode: reading a global that does not exist is an error, so a forgotten
# "local" or a typo in a name is caught. Optional addons may legitimately be absent.
lua.execute("""
-- Optional addons, real WoW functions the fake API does not provide, and the saved data (empty on first launch)
local ALLOWED = { TSM_API = true, Auctionator = true, issecretvalue = true,
                  C_AddOns = true, GetAddOnMetadata = true, HoneyLedgerDB = true }
setmetatable(_G, { __index = function(_, k)
    if ALLOWED[k] then return nil end
    error("unknown global: " .. tostring(k), 2)
end })
_NS = {}
""")
loader = lua.eval("function(src, name, ns) local f, err = load(src, '@'..name); if not f then error(err) end; return f('HoneyLedger', ns) end")
for fn in files:
    src = open(os.path.join(base, fn), encoding='utf-8').read()
    loader(src, fn, lua.eval("_NS"))
print("loaded:", ", ".join(files))
lua.globals()._FileExists = lambda p: os.path.isfile(os.path.join(base, p))
test = open(os.path.join(HERE, 'scenario.lua'), encoding='utf-8').read()
lua.execute(test)

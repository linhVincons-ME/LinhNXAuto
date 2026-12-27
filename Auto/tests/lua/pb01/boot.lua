-- chạy sau khi nạp Auto
GAutoAdapter.Log = function(s) table.insert(W.log, tostring(s)) if VERB then print("   log: " .. tostring(s)) end end
KL3DUI.PickAll = function() end
KL3DUI.Notify = function() end
local realMove = GAutoAdapter.MoveTo
GAutoAdapter.MoveTo = function(x, y, sc, now, tol, npc)
  if sc and sc ~= W.scene then
    table.insert(W.moves, { x = x, y = y, scene = sc, from = W.scene })
    W.travel = (W.travel or 0) + 1
    if W.noTravel then return true, "MOVING" end
    if W.travel >= 5 then W.travel = 0 Goto(sc, STATIC[sc] or "?", x, y) end
    return true, "MOVING"
  end
  table.insert(W.moves, { x = x, y = y, scene = sc, from = W.scene })
  local a, b = realMove(x, y, sc, now, tol, npc)
  return a, b
end
GAutoAdapter.Ride = function(want) W.rides = W.rides or {} table.insert(W.rides, { want = want, at = W.now }) W.mount = want and 1 or -1 return "READY" end
KL3DUI.FightStep = function(useR, r, map, x, y, now) W.fights = (W.fights or 0) + 1 W.lastFight = { r = r, map = map, x = x, y = y, mount = W.mount } __KL3D_OUT = "TRAIN" end
KL3DUI.SetAutoTrain = function(v) W.train = v end
KL3DUI.MyPetNames = function() return {} end
function Goto(sc, nm, x, y, w) W.scene = sc W.name = nm W.x = x or 50 W.y = y or 50 W.w = w or 320 W.h = W.w W.mobs = {} W.npcs = {} W.tx = nil W.open = false if W.onScene then W.onScene(sc, nm) end end
function Tick(ms) W.now = W.now + (ms or 200)
  if W.tx then local dx, dy = W.tx - W.x, W.ty - W.y local d = math.sqrt(dx*dx+dy*dy) local s = W.speed if d <= s then W.x, W.y = W.tx, W.ty else W.x = W.x + dx/d*s W.y = W.y + dy/d*s end end end
function Main(n, ms, stop) local r for i = 1, n do Tick(ms) KL3DAuto.Step(W.now) r = __KL3D_OUT if stop and stop(r) then return r, i end end return r end
function LogHas(s) local k = KL3DUI.ToGame(s) for _, l in ipairs(W.log) do if string.find(l, k, 1, true) or string.find(l, s, 1, true) then return true end end return false end
OKN, BADN = 0, 0
function T(nm, c, info) if c then OKN = OKN + 1 print("DAT   " .. nm) else BADN = BADN + 1 print("HONG  " .. nm .. "   " .. tostring(info or "")) end end

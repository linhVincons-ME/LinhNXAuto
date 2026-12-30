-- Game giả cho test đơn vị kl3d_ui_helpers.lua. Nạp TRƯỚC file của Auto.
G = { hp = 1000, mhp = 1000, mp = 500, mmp = 500, x = 100, y = 100, sc = 0, bag = {}, dropped = {}, used = {},
      calls = {}, train = 0, shop = false, mobs = "", target = "", inv = {}, team = 0, box = "", loot = false }
function Inc(k) G.calls[k] = (G.calls[k] or 0) + 1 end
function Cnt(k) return G.calls[k] or 0 end
os = { time = function() return 1000 end, getenv = function() return nil end, clock = function() return 1 end, date = function() return "2026-12-27" end }
io = nil
function GetSceneID() return G.sc end
function GetCurrentSceneName() return "" end
function GetSceneSize() return 320, 320 end
Player = { __object = 1 }
function Player:GetData(k)
  if k == "HP" then return G.hp elseif k == "MAXHP" then return G.mhp elseif k == "MP" then return G.mp elseif k == "MAXMP" then return G.mmp elseif k == "POINT_REMAIN" then return G.point or 0 end
  return 0
end
function Player:GetPos() return G.x * 1.6, G.y * 1.6 end
function Player:TalkToNpc(sid) G.talk = sid Inc("talk") return true end
function Player:SendReliveMessage_OutGhost() Inc("relive") end
function Player:AgreeJoinTeam(i) G.agree = i Inc("agree") end
function Player:RejectJoinTeam(i) Inc("reject") end
function Player:SendAskManualAttr(a, b, c, d, e) G.attr = a .. "," .. b .. "," .. c .. "," .. d .. "," .. e end
DataPool = { __object = 1 }
function DataPool:GetInviteTeamCount() return table.getn(G.inv) end
function DataPool:GetInviteTeamMemberInfo(i, j) return G.inv[i + 1], 0, 80 end
function DataPool:GetTeamMemberCount() return G.team end
function AutoHit(v) G.train = v Inc("ah" .. v) end
function IsAutoTrainActive() return G.train end
function KL3D_ListMobs() return G.mobs, "OK" end
function KL3D_MainTargetNpc() return G.target end
function KL3D_FindNpc(nm, x, y, r)
  local best = ""
  string.gsub(G.mobs, "(%-?%d+),([%d%.]+),([%d%.]+),(%-?%d+),(%-?%d+),([^;]*);", function(s, mx, my, hp, f, n)
    if best == "" and string.find(KL3DUI.GL(n), KL3DUI.GL(nm), 1, true) then best = s .. "|" .. mx .. "|" .. my .. "|" .. n end
  end)
  return best
end
function KL3D_ListTrippers() return G.box end
function KL3D_TripperActive(sid) G.opened = sid Inc("open") return "OK" end
function AutoRunToTarget(x, y, m) G.run = x .. "," .. y .. "," .. tostring(m) Inc("run") end
-- túi: G.bag[ô] = { id=, def=, name=, num=, q= }
function GetBaseBag_MaxNum() return 60 end
function EnumAction(i, t)
  local it = G.bag[i]
  if t ~= "packageitem" or not it then return nil end
  return { GetID = function() return it.id end, GetName = function() return it.name end, GetNum = function() return it.num or 1 end }
end
function GetItemQuality(i) return G.bag[i] and G.bag[i].q or -1 end
PlayerPackage = {}
function PlayerPackage:GetItemTableIndex(i) return G.bag[i] and G.bag[i].def or 0 end
function PlayerPackage:DiscardItem(i) table.insert(G.dropped, i) G.bag[i] = nil end
function PlayerPackage:PickAllItem() Inc("pickall") if G.onPick then G.onPick() end end
function PlayerPackage:PackUpPacket(k) Inc("pack") end
LootPacket_Env = { this = { IsVisible = function() return G.loot end } }
-- nút trong túi: DoSubAction = dùng (hoặc bán khi đang mở shop)
local function Use(id)
  for i, it in pairs(G.bag) do if it.id == id then
    table.insert(G.used, it.name) it.num = (it.num or 1) - 1
    if it.num <= 0 then G.bag[i] = nil end return end end
end
Packet_Env = { Packet_Item1 = { SetActionItem = function(self, id) self.id = id end, DoAction = function(self) Use(self.id) end, DoSubAction = function(self) Use(self.id) end } }
CityTable = {}

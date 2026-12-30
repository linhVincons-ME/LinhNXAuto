-- KEEP-01 muc 9: ket cong di bo (map 30, dung (34,50) ngay cong khong doi map) -> lui 5-8 o roi buoc lai.
-- Nap theo nhom `nen` (unit/mock.lua, kl3d_ui_helpers.lua, unit/boot.lua, gauto_specs_data.lua, gauto_adapter.lua).

function Player:GetName() return "TestCong" end
GAutoAdapter.Log = function() end

local runs = {}
local T = 50000000

AutoRunToTarget = function(x, y, sc)
  table.insert(runs, { x = x, y = y, sc = sc })
  G.x = x
  G.y = y
end

local origFindPath = GAutoAdapter.FindPathBetweenMaps
GAutoAdapter.FindPathBetweenMaps = function(fromSc, toSc)
  if fromSc == 30 and toSc == 31 then
    return {
      {
        mapid = 30,
        gateposx = 34,
        gateposy = 50,
        tomapid = 31,
        gatetype = "kl",
        mapname = "Map30",
        tomapname = "Map31",
      },
    }
  end
  return nil
end

local function ResetCa(x, y, sc)
  T = T + 100000
  runs = {}
  G.sc = sc or 30
  G.x = x or 34
  G.y = y or 50
  GAutoAdapter.Config.UseKLGraph = false
  GAutoAdapter.Config.UseDichTram = false
  GAutoAdapter.Config.UsePhu = false
  GAutoAdapter.Config.RideDist = 0
  GAutoAdapter.Config.GameRouteFallback = false
  GAutoAdapter._mv.lastScene = nil
  GAutoAdapter._mv.hopKey = nil
  GAutoAdapter._mv.routeKey = nil
  GAutoAdapter._mv.destKey = ""
  GAutoAdapter.QuenKet()
end

local function StepMove(dt, destSc, tx, ty)
  T = T + (dt or 1000)
  return GAutoAdapter.MoveTo(tx or 100, ty or 100, destSc or 31, T)
end

local function DemLenhLui(list, gx, gy)
  local n, firstIdx = 0, nil
  for i, r in ipairs(list) do
    local d = GAutoAdapter.Distance(r.x, r.y, gx, gy)
    if d >= 5.0 and d <= 8.0 then
      n = n + 1
      if not firstIdx then firstIdx = i end
    end
  end
  return n, firstIdx
end

-- (a) & (b): dung (34,50) map 30 ngay cong, khong doi map -> sau khi ket co dung 1 lenh lui 5-8 o, lenh ke quay lai (34,50)
ResetCa(34, 50, 30)
for _ = 1, 7 do StepMove(1000, 31, 100, 100) end
local nLui, idxLui = DemLenhLui(runs, 34, 50)
EQ("CONG-01a sau khi ket co dung 1 lenh lui cach cong 5-8 o", nLui, 1)
local nextCmd = idxLui and runs[idxLui + 1] or nil
local backOk = (nextCmd ~= nil and nextCmd.x == 34 and nextCmd.y == 50)
EQ("CONG-01b lenh ke sau khi lui quay lai cong (34,50)", backOk, true)

-- (c): van khong doi map -> khong lui lan 2 cho toi khi QuenKet
for _ = 1, 25 do StepMove(1000, 31, 100, 100) end
local nLui2 = DemLenhLui(runs, 34, 50)
EQ("CONG-01c van khong doi map thi khong lui lan 2 truoc QuenKet", nLui2, 1)

GAutoAdapter.QuenKet()
runs = {}
for _ = 1, 8 do StepMove(1000, 31, 100, 100) end
local nLuiSauQuen = DemLenhLui(runs, 34, 50)
EQ("CONG-01c sau QuenKet cho phep lui lai 1 lan", nLuiSauQuen, 1)

-- (d): di binh thuong qua cong (map doi ngay) -> khong co lenh lui
ResetCa(34, 50, 30)
StepMove(1000, 31, 100, 100)
G.sc = 31
G.x = 100
G.y = 100
local okArr, stArr = StepMove(1000, 31, 100, 100)
local nLuiBt = DemLenhLui(runs, 34, 50)
EQ("CONG-01d di binh thuong qua cong khong co lenh lui", tostring(nLuiBt) .. "|" .. tostring(okArr) .. "|" .. tostring(stArr), "0|true|ARRIVED")

-- Bo sung muc 2: khong co trong du lieu voi dich (0,0)/nil -> KET_LO_TRINH_KHONG_CO_DUONG
ResetCa(34, 50, 30)
local ok0, st0 = GAutoAdapter.MoveTo(0, 0, 99, T + 1000)
EQ("CONG-02a khong co duong dich (0,0) tra KET_LO_TRINH_KHONG_CO_DUONG", tostring(ok0) .. "|" .. tostring(st0), "false|KET_LO_TRINH_KHONG_CO_DUONG")
local okN, stN = GAutoAdapter.MoveTo(nil, nil, 99, T + 2000)
EQ("CONG-02b khong co duong dich nil tra KET_LO_TRINH_KHONG_CO_DUONG", tostring(okN) .. "|" .. tostring(stN), "false|KET_LO_TRINH_KHONG_CO_DUONG")

GAutoAdapter.FindPathBetweenMaps = origFindPath
print("TONG dat " .. OKN .. " hong " .. BADN)

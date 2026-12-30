-- Nạp SAU file của Auto: hàm chấm điểm.
KL3DUI._useState.THUOC.method = 4 KL3DUI._useState.THUOC.confirmed = true
KL3DUI._useState.PET.method = 4 KL3DUI._useState.PET.confirmed = true
OKN, BADN, KDN, NOW = 0, 0, 0, 1000000
VN = KL3DUI.ToGame
function Fresh()
  NOW = NOW + 1000000
  G.hp, G.mp, G.x, G.y, G.sc, G.point = 1000, 500, 100, 100, 0, 0
  G.bag, G.dropped, G.used, G.calls, G.train, G.shop, G.mobs, G.target = {}, {}, {}, {}, 0, false, "", ""
  G.inv, G.team, G.box, G.loot, G.talk, G.run, G.onPick, G.agree = {}, 0, "", false, nil, nil, nil, nil
  KL3DUI._last, KL3DUI._pendingUse, KL3DUI._boxTried = {}, {}, {}
  KL3DUI._qUseState, KL3DUI._qPending, KL3DUI._borrowedBtns = {}, nil, {}
  KL3DUI._pendingLootFilter, KL3DUI._lootBusyUntil, KL3DUI._deadSince = nil, nil, nil
  __KL3D_OUT = nil
end
function EQ(id, got, want)
  if got == want then OKN = OKN + 1 print("DAT   " .. id)
  else BADN = BADN + 1 print("HONG  " .. id .. ": co [" .. tostring(got) .. "] can [" .. tostring(want) .. "]") end
end
-- Lỗi đã biết: điều kiện ĐÚNG theo chuẩn iAuto/GAuto. Chưa đạt thì đếm riêng, không làm đỏ bộ test.
-- Khi đã sửa mà vẫn ghi KD thì báo HONG để chuyển sang EQ.
function KD(id, got, want)
  if got == want then BADN = BADN + 1 print("HONG  " .. id .. ": loi da biet nay da het, doi KD thanh EQ")
  else KDN = KDN + 1 print("DA_BIET " .. id .. ": co [" .. tostring(got) .. "] can [" .. tostring(want) .. "]") end
end
function Item(slot, id, def, name, num, q) G.bag[slot] = { id = id, def = def, name = VN(name), num = num or 1, q = q or 1 } end
function Mob(sid, x, y, hp, name) G.mobs = G.mobs .. sid .. "," .. x .. "," .. y .. "," .. hp .. "," .. ((hp == 0) and 1 or 0) .. "," .. VN(name) .. ";" end
function Fight(o) o = o or {} NOW = NOW + 2000
  KL3DUI.FightStep(o.r ~= nil, o.r or 0, o.map or -1, o.x or 0, o.y or 0, NOW, VN(o.ten or ""), o.tam or 20, o.pet or false, VN(o.uu or ""), VN(o.bo or ""), o.gom or 0)
  return __KL3D_OUT end
function Used() return table.concat(G.used, ";") end

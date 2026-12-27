-- in vết hành vi khi KHÔNG tích phó bản; so bản gốc với bản mới
local cfgKeys = { "RideDist", "UseKLGraph", "UseDichTram", "UsePhu", "UseXaPhu", "GameRouteFallback", "UseRunFast", "StuckTimeoutMs" }
local function Cfg() local t = {} for _, k in ipairs(cfgKeys) do table.insert(t, tostring(GAutoAdapter.Config[k])) end return table.concat(t, ",") end
local scenes = { { 0, "Lạc Dương", 320 }, { 9, "Thiếu Lâm Tự", 192 }, { 48, "Thư phòng", 64 }, { 44, "Thư phòng", 64 }, { 100, "Công địa", 64 }, { 295, "Nhạn môn 4", 192 }, { 435, "Mộ Dung Sơn Trang", 192 }, { 139, "Thư phòng", 128 } }
print("-- toa do") 
for _, core in ipairs({ true, false }) do W.core = core for _, s in ipairs(scenes) do Goto(s[1], s[2], 37, 41, s[3]) local x, y = KL3DUI.GetPos() local f, src = KL3DUI.SceneScaleInfo(s[1]) print(s[1], string.format("%.2f %.2f %.3f", x, y, f), src, tostring(KL3DUI.UsingCorePos(s[1]))) end end W.core = true
local mods = { { "QB", ModQBang, "Enabled" }, { "TN", ModThuongNhan, "Enabled" }, { "KNS", ModKyNangSong, "Enabled" }, { "KK", ModKyNangSong, "KhaiKhoang" }, { "CD", ModCheDuoc, "Enabled" }, { "SM", ModSuMon, "Enabled" }, { "CT", ModChinhTuyen, "Enabled" }, { "Q1", ModQ12, "Q1" }, { "Q3", ModQ12, "Q3" }, { "CP", ModCauPhuc, "Enabled" }, { "LT", ModLinhThu, "Enabled" }, { "BTD", ModTangBaoDo, "Enabled" }, { "TA", ModTrungAc, "Enabled" } }
-- cau hinh toi thieu de Q bang / Thuong nhan chay sau hon
if ModQBang then local c = ModQBang.Config c.Chu = c.Chu or {} for _, k in ipairs({ "NghienCuu", "KhuyechTruong", "ThuongNghiep", "CongTrinh", "KyThuat", "PhatTrien", "QuocPhong" }) do c.Chu[k] = true end c.Order = { "NghienCuu", "KhuyechTruong", "ThuongNghiep", "CongTrinh", "KyThuat", "PhatTrien", "QuocPhong" } c.CityScene = 205 end
if ModThuongNhan then ModThuongNhan.Config.HomeCityMapId = 205 ModThuongNhan.Config.FriendCityMapId = 206 end
print("-- buoc that")
for _, m in ipairs(mods) do for _, s in ipairs(scenes) do
  Goto(s[1], s[2], 37, 41, s[3]) W.mobs = { { sid = 3, x = 40, y = 41, hp = 100, name = "Lâu la" } } W.log = {} W.moves = {}
  m[2].Config[m[3]] = true
  local out = {} for i = 1, 25 do Tick(400) local ok, e = pcall(KL3DAuto.Step, W.now) table.insert(out, ok and tostring(__KL3D_OUT) or ("ERR " .. tostring(e))) end
  local last, seq = nil, {} for _, o in ipairs(out) do if o ~= last then table.insert(seq, o) last = o end end
  m[2].Config[m[3]] = false
  print(m[1], s[1], table.concat(seq, ">"), Cfg(), table.getn(W.moves)) for _, l in ipairs(W.log) do print("   ", l) end
end end
print("-- thu tu uu tien")
for _, m in ipairs(mods) do local nm = m[1] m[2].Step = function() return "S_" .. nm end end
for i = 1, table.getn(mods) do for j = i, table.getn(mods) do mods[i][2].Config[mods[i][3]] = true mods[j][2].Config[mods[j][3]] = true KL3DAuto.Step(W.now) print(mods[i][1], mods[j][1], __KL3D_OUT, Cfg()) mods[i][2].Config[mods[i][3]] = false mods[j][2].Config[mods[j][3]] = false end end
KL3DAuto.Step(W.now) print("khong tich gi", __KL3D_OUT, Cfg())

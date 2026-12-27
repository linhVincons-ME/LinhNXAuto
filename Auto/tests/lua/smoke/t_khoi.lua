-- Test khói + chống lỗi: từng module chạy 150 nhịp ở nhiều map, với game bình thường, Core cũ (không có hàm KL3D_*),
-- (KHOI=1|2|3 do run_tests.py đặt)
-- và API game lỗi (mọi hàm ném lỗi). Yêu cầu: không văng lỗi Lua, luôn trả trạng thái chữ.
local MODS = {
  { "ThuongNhan", function(v) ModThuongNhan.Config.Enabled = v end }, { "KhoangDuoc", function(v) ModKyNangSong.Config.Enabled = v end },
  { "KhaiKhoang", function(v) ModKyNangSong.Config.KhaiKhoang = v end }, { "HaiDuoc", function(v) ModKyNangSong.Config.HaiDuoc = v end },
  { "TrongTrot", function(v) ModKyNangSong.Config.TrongTrot = v ModKyNangSong.Config.Mode = v and "TRONG_TROT" or "KHAI_KHOANG" end },
  { "CheDuoc", function(v) ModCheDuoc.Config.Enabled = v ModCheDuoc.Config.PrescrId = v and 1 or 0 end },
  { "QBang", function(v) ModQBang.Config.Enabled = v end }, { "SuMon", function(v) ModSuMon.Config.Enabled = v end },
  { "TrungAc", function(v) ModTrungAc.Config.Enabled = v end }, { "ChinhTuyen", function(v) ModChinhTuyen.Config.Enabled = v end },
  { "Q1", function(v) ModQ12.Config.Q1 = v end }, { "Q2", function(v) ModQ12.Config.Q2 = v end }, { "Q3", function(v) ModQ12.Config.Q3 = v end },
  { "CauPhuc", function(v) ModCauPhuc.Config.Enabled = v end }, { "LinhThu", function(v) ModLinhThu.Config.Enabled = v end },
  { "TangBaoDo", function(v) ModTangBaoDo.Config.Enabled = v end }, { "KyCuoc", function(v) ModKyCuoc.Config.Enabled = v end },
  { "TucCau", function(v) ModTucCau.Config.Enabled = v end }, { "AcTac", function(v) ModAcTacAcBa.Config.EnabledAcTac = v end },
  { "AcBa", function(v) ModAcTacAcBa.Config.EnabledAcBa = v end },
}
local MAPS = { { 0, "Lạc Dương" }, { 1, "Tô Châu" }, { 2, "Đại Lý" }, { 30, "Bãi quái" }, { 295, "Nhạn môn 4" }, { 90, "Trân Long Kỳ Cuộc" }, { 777, "" } }
KL3DAuto.Init()
local function RunAll(tag)
  for _, m in ipairs(MODS) do
    local err, kq = nil, nil
    m[2](true)
    for _, mp in ipairs(MAPS) do
      Goto(mp[1], mp[2], 60, 60)
      W.npcs = { { sid = 9, x = 61, y = 60, name = "NPC lạ" } }
      W.mobs = { { sid = 5, x = 64, y = 60, hp = 100, name = "Quái lạ" } }
      W.opts = { { script = 1, opt = 1, text = "Rời khỏi" } }
      for i = 1, 150 do
        Tick(500)
        local ok, e = pcall(KL3DAuto.Step, W.now)
        if not ok then err = mp[1] .. ": " .. tostring(e) break end
        kq = __KL3D_OUT
        if type(kq) ~= "string" then err = "trang thai khong phai chu" break end
      end
      if err then break end
    end
    m[2](false)
    T(tag .. " " .. m[1], err == nil, err)
  end
end
if KHOI == 1 then RunAll("SMOKE-01 binh thuong") end
if KHOI > 1 then W.core = false end
local giu = {}
for k, v in pairs(_G) do if type(k) == "string" and string.sub(k, 1, 5) == "KL3D_" and type(v) == "function" then giu[k] = v end end
if KHOI > 1 then for k, _ in pairs(giu) do _G[k] = nil end end
if KHOI == 2 then RunAll("SMOKE-02 Core cu, khong co ham KL3D_*") end
if KHOI == 3 then
for k, _ in pairs(giu) do _G[k] = function() error("SEH") end end
for k, v in pairs(Player) do if type(v) == "function" and k ~= "GetPos" then Player[k] = function() error("loi game") end end end
end
if KHOI == 3 then RunAll("SMOKE-03 Core va Player nem loi") end
print("TONG dat " .. OKN .. " hong " .. BADN)

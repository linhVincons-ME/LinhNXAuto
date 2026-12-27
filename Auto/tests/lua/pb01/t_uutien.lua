-- B: bỏ giờ, chọn map, phái mới, ưu tiên
local M = ModAcTacAcBa
CLOCK.h = 3 CLOCK.m = 40
local ran
local function Stub(mod) mod.Step = function() ran = mod return "STUB" end end
for _, m in ipairs({ ModQBang, ModThuongNhan, ModSuMon, ModQ12, ModKyNangSong }) do Stub(m) end
local function Off() M.Config.EnabledAcTac=false M.Config.EnabledAcBa=false M.Config.AtMap=0 M.Config.AbPhai=0 ModKyCuoc.Config.Enabled=false ModTucCau.Config.Enabled=false ModQBang.Config.Enabled=false ModThuongNhan.Config.Enabled=false ModSuMon.Config.Enabled=false ModQ12.Config.Q3=false ModKyNangSong.Config.Enabled=false M.Reset() ModKyCuoc.Reset() ModTucCau.Reset() ran=nil W.moves={} W.log={} end
local function Dest(n) Main(n or 2) local m = W.moves[1] return m and m.scene end
Goto(0, "Lạc Dương", 100, 100) W.noTravel = true
for _, id in ipairs({ 6, 5, 7, 4, 3, 8 }) do Off() M.Config.EnabledAcTac = true M.Config.AtMap = id local d = Dest() T("3h40, Ac Tac map " .. id .. ": di ngay", d == id, d) end
local seen5 = false for i = 1, 60 do Off() M.Config.EnabledAcTac = true if Dest(1) == 5 then seen5 = true end end T("Ngau nhien khong boc Kinh Ho", not seen5)
Off() M.Config.EnabledAcTac = true M.Config.AtMap = 7 Main(2) M.Config.AtMap = 5 W.moves = {} T("Doi map giua chung", Dest() == 5, W.moves[1] and W.moves[1].scene)
for _, id in ipairs({ 435, 495, 197, 720, 318, 437, 9 }) do Off() M.Config.EnabledAcBa = true M.Config.AbPhai = id local d = Dest() T("3h40, Ac Ba phai " .. id, d == id, d) end
-- điểm đi trong map phái mới / Kính Hồ
for _, id in ipairs({ 5, 435, 495, 197, 720, 318, 437 }) do local p = M.PTS_PB and M.PTS_PB[id] T("Co diem ngoai map " .. id, p and table.getn(p) > 0) T("PTS cu khong co " .. id, M.PTS[id] == nil) end
for _, id in ipairs({ 435, 495, 197, 720, 318, 437, 9, 17 }) do local p = M.PTS_INST_AB and M.PTS_INST_AB[id] T("Co diem trong pho ban phai " .. id, p and table.getn(p) > 0) end
W.noTravel = false
-- ưu tiên
Goto(0, "Lạc Dương", 100, 100)
Off() M.Config.EnabledAcTac = true M.Config.AtMap = 5 ModQBang.Config.Enabled = true ModThuongNhan.Config.Enabled = true ModThuongNhan.DangCamPhieu = function() return false end
Main(2) T("Ac Tac truoc Q bang va Thuong nhan", ran == nil, __KL3D_OUT)
Goto(0, "Lạc Dương", 100, 100) Off() ModThuongNhan.Config.Enabled = true M.Config.EnabledAcTac = true ModThuongNhan.DangCamPhieu = function() return true end Main(2) T("Dang cam phieu: doi Thuong nhan", ran == ModThuongNhan)
ModThuongNhan.DangCamPhieu = function() return false end ran = nil Main(2) T("Tra phieu xong: Ac Tac nhan luot", ran == nil and string.find(__KL3D_OUT, "ATAB", 1, true), __KL3D_OUT)
for _, md in ipairs({ { "Q bang", ModQBang, "Enabled" }, { "Su Mon", ModSuMon, "Enabled" }, { "Q3", ModQ12, "Q3" } }) do
  Off() Goto(48, "Thư phòng", 30, 30, 64) md[2].Config[md[3]] = true M.Config.EnabledAcTac = true Main(3) T("Dang o pho ban cua " .. md[1] .. " (so 48): doi", ran == md[2], __KL3D_OUT)
  Goto(0, "Lạc Dương", 100, 100) ran = nil Main(2) T("Ra khoi pho ban " .. md[1] .. ": Ac Tac nhan luot", ran == nil, __KL3D_OUT)
end
Off() Goto(0, "Lạc Dương", 100, 100) ModKyCuoc.Config.Enabled = true ModTucCau.Config.Enabled = true Main(1) T("Ky Cuoc truoc Tuc Cau", string.find(__KL3D_OUT, "KC_", 1, true), __KL3D_OUT)
M.Config.EnabledAcTac = true Main(1) T("Ac Tac truoc Ky Cuoc", string.find(__KL3D_OUT, "ATAB", 1, true), __KL3D_OUT)
Off() Goto(90, "Trân Long Kỳ Cuộc", 30, 30, 128) ModKyCuoc.Config.Enabled = true Main(1) M.Config.EnabledAcTac = true Main(2) T("Dang trong Ky Cuoc, tich them Ac Tac: Ky Cuoc chay xong da", string.find(__KL3D_OUT, "KC_", 1, true), __KL3D_OUT)
-- vào phó bản tên lạ khi Q bang đang bật
Off() ModThuongNhan.DangCamPhieu = function() return false end Goto(5, "Kính Hồ", 100, 100) M.Config.EnabledAcTac = true M.Config.AtMap = 5 ModQBang.Config.Enabled = true
W.npcs = { { sid = 7, x = 101, y = 101, name = "Ác Tặc Tạo Phản" } } W.onTalk = function() W.opts = { { script = 50013, opt = -1, text = "Tiến vào" } } W.open = true end
W.onClick = function() Goto(67, "Phó bản tên lạ", 76, 100, 128) W.mobs = { { sid = 5, x = 78, y = 100, hp = 100, name = "Lâu la" } } end
Main(40, 200, function(s) return string.find(s, "AT_DANH", 1, true) end) T("Vao pho ban ten la, Q bang dang bat: Ac Tac van giu luot", ran == nil and string.find(__KL3D_OUT, "AT_DANH", 1, true), __KL3D_OUT)
W.name = "" ran = nil Main(3) T("Ten map rong (dang nap): khong mat luot", ran == nil, __KL3D_OUT) W.name = "Phó bản tên lạ" W.onTalk = nil W.onClick = nil W.opts = {} W.open = false
-- đồng hồ Q bang
Off() Goto(0, "Lạc Dương", 100, 100) ModQBang.Config.Enabled = true ModQBang.State = ModQBang.State or {} Main(1) ModQBang.State.memoAt = W.now M.Config.EnabledAcTac = true Main(50, 1000) M.Config.EnabledAcTac = false Main(1)
T("Q bang: 15 phut khong tinh thoi gian di pho ban", W.now - (ModQBang.State.memoAt or 0) <= 3000, W.now - (ModQBang.State.memoAt or 0))
print("TONG dat " .. OKN .. " hong " .. BADN)

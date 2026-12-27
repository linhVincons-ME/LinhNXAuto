-- C2-C5: nhiều lượt, boss, ra, xuống ngựa
local M = ModAcTacAcBa
local function Off() M.Config.EnabledAcTac=false M.Config.EnabledAcBa=false M.Config.AbPhai=0 ModKyCuoc.Config.Enabled=false M.Reset() ModKyCuoc.Reset() W.opts={} W.open=false W.log={} W.clicks={} W.onClick=nil W.onTalk=nil W.mount=-1 W.rides={} W.fights=0 W.moves={} end
-- Kỳ Cuộc 2 lượt
Off() ModKyCuoc.Config.Enabled = true local vao, raSom, raDung = 0, 0, 0
local function Ngoai() Goto(0, "Lạc Dương", 271, 88) W.npcs = { { sid = 71, x = 272, y = 88, name = "Vương Tích Tân" } } end Ngoai()
W.onTalk = function(s) if s == 71 then W.opts = { { script = 401001, opt = 110, text = "Kỳ Cuộc" } } W.open = true elseif s == 72 then W.opts = { { script = 44000, opt = 1, text = "Huỷ" }, { script = 44000, opt = 0, text = "Rời khỏi" } } W.open = true end end
W.onClick = function(i, s, o)
  if s == 401001 and o == 110 and W.scene == 0 then vao = vao + 1 Goto(90 + vao, "Trân Long Kỳ Cuộc", 60, 60, 128) W.npcs = { { sid = 72, x = 40, y = 40, name = "Tế Thánh" } } W.mobs = { { sid = 5, x = 62, y = 60, hp = 100, name = "Thủ lĩnh Hắc kỳ" }, { sid = 6, x = 64, y = 60, hp = 100, name = "Viễn Cổ Kỳ Hồn" } } end
  if s == 44000 and o == 0 then if W.open then raDung = raDung + 1 Ngoai() else raSom = raSom + 1 end end end
local r = Main(60, 200, function(s) return string.find(s, "KC_DANH", 1, true) end) T("KC vao va danh", string.find(r, "KC_DANH", 1, true), r)
W.mobs[1].hp = 0 Main(10) T("'Thu linh' chet khong tinh la boss", ModKyCuoc.State.bossDeadAt == nil)
local bossMob = table.remove(W.mobs, 2) Main(10) T("Boss khuat khong tinh la chet", ModKyCuoc.State.bossDeadAt == nil) table.insert(W.mobs, bossMob)
bossMob.hp = 0 local t0 = W.now Main(5) T("Boss chet mau 0: nhan", ModKyCuoc.State.bossDeadAt ~= nil)
Main(400, 200, function() return W.scene == 0 end) T("Ra sau 20 s bang 44000/0", raDung == 1 and W.now - t0 >= 20000, raDung .. " sau " .. (W.now - t0)) T("Khong gui 44000/0 khi bang chua mo", raSom == 0, raSom)
r = Main(400, 200, function(s) return vao == 2 or string.find(s, "_DUNG_", 1, true) end) T("Quay lai NPC di luot hai", vao == 2, r)
-- Ác Tặc boss theo danh hiệu
Off() M.Config.EnabledAcTac = true Goto(105, "Sào huyệt Ác Tặc", 60, 60, 128) W.mount = 1 W.mobs = { { sid = 5, x = 64, y = 60, hp = 100, name = "Lâu la" }, { sid = 6, x = 66, y = 60, hp = 100, name = "Đầu lĩnh", title = "Ác Tặc Đầu Mục" } }
Main(3) T("Xuong ngua truoc khi danh", W.lastFight and W.lastFight.mount == -1, W.lastFight and W.lastFight.mount)
W.mobs[1].hp = 0 W.moves = {} Main(100) T("Lau la chet khong tinh la boss", M.State.bossDeadAt == nil) T("  van tiep tuc danh boss", string.find(__KL3D_OUT, "DANH", 1, true), __KL3D_OUT)
W.mobs[2].hp = 0 W.rides = {} t0 = W.now local up Main(80, 200, function() for _, v in ipairs(W.rides) do if v.want then up = v.at return true end end end) T("Boss Ac Tac chet: ~12 s roi len ngua", up and up - t0 >= 12000 and up - t0 <= 15000, up and up - t0)
W.moves = {} Main(50) T("  dung yen cho dua ra", table.getn(W.moves) == 0, table.getn(W.moves)) Main(250) T("  40 s khong thay quai: di diem tiep", table.getn(W.moves) > 0, __KL3D_OUT)
-- Core cũ không có danh hiệu
Off() local sv = KL3D_MobTitles KL3D_MobTitles = nil M.Config.EnabledAcTac = true Goto(105, "Sào huyệt Ác Tặc", 60, 60, 128) W.mobs = { { sid = 6, x = 66, y = 60, hp = 0, name = "Đầu lĩnh", title = "X" } } Main(150) T("Core cu: van di tuan", string.find(__KL3D_OUT, "DI_DIEM", 1, true), __KL3D_OUT) KL3D_MobTitles = sv
-- Ác Bá
Off() M.Config.EnabledAcBa = true Goto(83, "Mộ Dung Sơn Trang", 60, 60, 192) W.mobs = { { sid = 5, x = 64, y = 60, hp = 0, name = "Lâu la" } } Main(80) T("Ac Ba het quai thuong: di diem", string.find(__KL3D_OUT, "DI_DIEM", 1, true) and M.State.instSect == 435, __KL3D_OUT)
print("truoc khi boss chet: mount", W.mount) W.mount = -1 W.mobs = { { sid = 9, x = W.x + 3, y = W.y, hp = 0, name = "Ác Bá" } } W.rides = {} t0 = W.now up = nil Main(110, 200, function() for _, v in ipairs(W.rides) do if v.want then up = v.at return true end end end) T("Boss Ac Ba chet: ~15 s roi len ngua", up and up - t0 >= 15000 and up - t0 <= 18000, up and up - t0)
print("TONG dat " .. OKN .. " hong " .. BADN)

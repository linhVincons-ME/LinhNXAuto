CLOCK.h = 13 CLOCK.m = 10
-- A1: nhận phó bản theo tên / số động
local AT, AB, KC = ModAcTacAcBa, ModAcTacAcBa, ModKyCuoc
local function Off() AT.Config.EnabledAcTac=false AT.Config.EnabledAcBa=false KC.Config.Enabled=false ModTucCau.Config.Enabled=false AT.Reset() KC.Reset() ModTucCau.Reset() W.opts={} W.open=false W.onTalk=nil W.onClick=nil W.log={} end
-- số 48 nhưng tên khác
Off() AT.Config.EnabledAcTac = true Goto(48, "Thư phòng", 30, 30, 64)
local st = AT.State
T("48 ten 'Thu phong': InstPeek AT = false", not KLQuest.InstPeek(st, "AT"))
local r = Main(3) T("48 ten khac: khong danh/khong o trong", not string.find(r, "DANH", 1, true) and not string.find(r, "DI_DIEM_", 1, true), r)
Off() AT.Config.EnabledAcBa = true Goto(139, "Thư phòng", 30, 30, 64) T("139 ten khac: AB khong nhan", not KLQuest.InstPeek(AB.State, "AB"))
Off() KC.Config.Enabled = true Goto(44, "Thư phòng", 30, 30, 64) T("44 ten khac: KC khong nhan", not KLQuest.InstPeek(KC.State, "KC"))
-- đứng sẵn bên trong, số động
Off() KC.Config.Enabled = true Goto(90, "Trân Long Kỳ Cuộc", 30, 30, 128)
W.mobs = { { sid = 5, x = 34, y = 30, hp = 100, name = "Hắc kỳ" } }
r = Main(3) T("KC dung san o map 90: danh", string.find(r, "KC_DANH", 1, true), r) T("KC instScene = 90", KC.State.instScene == 90, KC.State.instScene)
Off() AT.Config.EnabledAcTac = true Goto(105, "Sào huyệt Ác Tặc", 60, 60, 128)
W.mobs = { { sid = 5, x = 64, y = 60, hp = 100, name = "Ác Tặc" } }
r = Main(3) T("AT dung san o map 105: danh", string.find(r, "ATAB_AT_DANH", 1, true), r)
Off() AT.Config.EnabledAcBa = true Goto(83, "Thiếu Lâm Tự", 60, 60, 192) r = Main(3)
T("AB dung san o map 83 ten phai: nhan, phai 9", AB.State.instSect == 9, tostring(AB.State.instSect) .. " " .. r)
Off() AT.Config.EnabledAcBa = true Goto(9, "Thiếu Lâm Tự", 100, 100, 192) T("Map phai that (9): AB khong nhan", not KLQuest.InstPeek(AB.State, "AB"))
-- vào bằng cách bấm, số động, tên lạ
Off() AT.Config.EnabledAcTac = true AT.Config.AtMap = 3 Goto(3, "Tung Sơn", 100, 100)
W.npcs = { { sid = 7, x = 101, y = 101, name = "Ác Tặc Tạo Phản" } }
W.onTalk = function() W.opts = { { script = 50013, opt = -1, text = "Tiến vào" } } W.open = true end
W.onClick = function() Goto(67, "Phó bản tên lạ", 76, 100, 128) W.mobs = { { sid = 5, x = 78, y = 100, hp = 100, name = "Lâu la" } } end
if AT.State.atMap == nil then AT.State.atMap = 3 end
r = Main(40, 200, function(s) return string.find(s, "AT_DANH", 1, true) end) T("Bam vao, map 67 ten la: nhan va danh", string.find(r, "AT_DANH", 1, true) and AT.State.instScene == 67, r)
-- chết về thành trong 15 s sau khi bấm
Off() AT.Config.EnabledAcTac = true AT.Config.AtMap = 3 AT.State.atMap = 3 Goto(3, "Tung Sơn", 100, 100) W.npcs = { { sid = 7, x = 101, y = 101, name = "Ác Tặc Tạo Phản" } }
W.onTalk = function() W.opts = { { script = 50013, opt = -1, text = "Tiến vào" } } W.open = true end
W.onClick = function() Goto(0, "Lạc Dương", 100, 100) end
W.noTravel = true Main(20, 200) T("Ve Lac Duong ngay sau khi bam: khong nhan nham", AT.State.instScene == nil, AT.State.instScene) W.noTravel = false
-- toạ độ
Off() KC.Config.Enabled = true Goto(90, "Trân Long Kỳ Cuộc", 30, 40, 128) Main(1)
local x, y = KL3DUI.GetPos() T("Toa do trong KC lay tu Core", math.abs(x - 30) < 0.2 and math.abs(y - 40) < 0.2, x .. "," .. y)
W.core = false x, y = KL3DUI.GetPos() T("Core rong: he so 320/be rong", math.abs(x - 30) < 0.2 and math.abs(y - 40) < 0.2, x .. "," .. y) W.core = true
T("UsingCorePos trong pho ban", KL3DUI.UsingCorePos(90))
W.name = "Thư phòng" T("Cung so 90 doi ten: het dang ky", not KL3DUI.IsInstScene(90))
T("Log chan doan co so map", LogHas("90"))
print("TONG dat " .. OKN .. " hong " .. BADN)

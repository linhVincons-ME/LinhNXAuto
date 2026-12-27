-- C1: từ chối / 5 lần không vào
local M = ModAcTacAcBa
DICT = { FBJR_091019_13 = "Hôm nay các hạ đã tham gia đủ số lần Kỳ Cuộc", FBJR_091019_12 = "Hôm nay các hạ đã đánh đủ số lần Ác Bá", FZXX_170414_2 = "Hôm nay các hạ đã đánh đủ số lần Ác Tặc" }
local function Off() M.Config.EnabledAcTac=false M.Config.EnabledAcBa=false M.Config.AtMap=0 M.Config.AbPhai=0 ModKyCuoc.Config.Enabled=false ModTucCau.Config.Enabled=false M.Reset() ModKyCuoc.Reset() ModTucCau.Reset() W.opts={} W.open=false W.log={} W.clicks={} W.onClick=nil W.onTalk=nil end
local function Dung(s) return string.find(s, "_DUNG_", 1, true) end
local function NpcAt(sc, nm, x, y, name, opts, reply, n)
  Goto(sc, nm, x, y) W.npcs = {} for i = 1, (n or 1) do table.insert(W.npcs, { sid = 70 + i, x = x + i, y = y, name = name }) end
  W.onTalk = function() W.opts = opts W.open = true end
  W.onClick = function() if reply == "SYS" then ShowSystemInfo(KL3DUI.ToGame(W.sys)) elseif reply then W.opts = { { script = 0, opt = 0, text = reply } } W.open = true end end end
local AT_O, AB_O = { { script = 50013, opt = -1, text = "Tiến vào" } }, { { script = 50013, opt = -1, text = "Tiến vào" } }
for _, how in ipairs({ { "ma tho", "#{FZXX_170414_2}" }, { "ban dich", "Hôm nay các hạ đã đánh đủ số lần Ác Tặc." } }) do
  Off() M.Config.EnabledAcTac = true M.Config.AtMap = 5 M.Config.EnabledAcBa = true M.Config.AbPhai = 9 NpcAt(5, "Kính Hồ", 100, 100, "Ác Tặc Tạo Phản", AT_O, how[2], 3)
  local r = Main(150, 200, Dung) T("Ac Tac tu choi (" .. how[1] .. ")", r == "ATAB_DUNG_AT_HET_LUOT", r)
  T("  chi tat Ac Tac", M.Config.EnabledAcTac == false and M.Config.EnabledAcBa == true)
  W.noTravel = true W.moves = {} Main(3) T("  Ac Ba chay tiep", W.moves[1] and W.moves[1].scene == 9, __KL3D_OUT) W.noTravel = false
end
Off() M.Config.EnabledAcBa = true M.Config.AbPhai = 9 NpcAt(9, "Thiếu Lâm Tự", 100, 100, "Giang hồ tà đạo", AB_O, "#{FBJR_091019_12}", 3) local r = Main(150, 200, Dung) T("Ac Ba tu choi", r == "ATAB_DUNG_AB_HET_LUOT", r)
local KO = { { script = 401001, opt = 110, text = "Kỳ Cuộc" } }
Off() ModKyCuoc.Config.Enabled = true NpcAt(0, "Lạc Dương", 271, 88, "Vương Tích Tân", KO, "#{FBJR_091019_13}") r = Main(150, 200, Dung) T("Ky Cuoc tu choi", r == "KC_DUNG_HET_LUOT", r)
Off() ModTucCau.Config.Enabled = true NpcAt(1, "Tô Châu", 187, 147, "Vu Thiên Thiên", { { script = 5, opt = 1, text = "Hoành Tảo Mẫu Đơn Uyển" } }, "#{FBJR_091019_13}") r = Main(150, 200, Dung) T("Tuc Cau tu choi", r == "TC_DUNG_HET_LUOT", r)
-- câu hệ thống
Off() ModKyCuoc.Config.Enabled = true ShowSystemInfo = nil
KL3DUI._lastSysMsg = { text = KL3DUI.ToGame(DICT.FBJR_091019_13), at = 1 } NpcAt(0, "Lạc Dương", 271, 88, "Vương Tích Tân", KO, nil) W.onClick = function() Goto(90, "Trân Long Kỳ Cuộc", 30, 30, 128) end
r = Main(60, 200, function(s) return Dung(s) or string.find(s, "KC_DANH", 1, true) end) T("Cau he thong CU truoc khi bam khong lam dung", not Dung(r), r)
Off() ModKyCuoc.Config.Enabled = true NpcAt(0, "Lạc Dương", 271, 88, "Vương Tích Tân", KO, nil) W.onClick = function() KL3DUI._lastSysMsg = { text = KL3DUI.ToGame(DICT.FBJR_091019_13), at = 2 } W.open = false end r = Main(150, 200, Dung) T("Cau he thong MOI: dung", r == "KC_DUNG_HET_LUOT", r)
-- 5 lần không vào
Off() ModKyCuoc.Config.Enabled = true local talks = 0 NpcAt(0, "Lạc Dương", 271, 88, "Vương Tích Tân", KO, nil) W.onTalk = function() talks = talks + 1 W.opts = KO W.open = true end W.onClick = function() W.open = false end
r = Main(900, 200, Dung) T("Ky Cuoc 5 lan khong vao: dung", r == "KC_DUNG_CHUA_VAO_DUOC", r) T("  dung 5 lan", talks == 5, talks)
Off() M.Config.EnabledAcTac = true M.Config.AtMap = 5 NpcAt(5, "Kính Hồ", 100, 100, "Ác Tặc Tạo Phản", AT_O, nil, 8) local sids = {} W.onTalk = function(s) sids[s] = true W.opts = AT_O W.open = true end W.onClick = function() W.open = false end
r = Main(1500, 200, Dung) local n = 0 for _ in pairs(sids) do n = n + 1 end T("Ac Tac 5 NPC khac nhau: dung", r == "ATAB_DUNG_AT_CHUA_VAO_DUOC" and n == 5, r .. " npc=" .. n)
T("Ghi nguyen van tra loi", LogHas("50013"))
print("TONG dat " .. OKN .. " hong " .. BADN)

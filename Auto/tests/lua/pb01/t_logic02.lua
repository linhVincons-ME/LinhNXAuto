-- LOGIC-02: bộ canh kẹt đường, bản đồ kho báu đọc hỏng, Sư Môn đọc hụt môn phái.
local function Tat() for _, m in ipairs({ ModQBang, ModThuongNhan, ModKyNangSong, ModCheDuoc, ModTrungAc, ModSuMon, ModChinhTuyen, ModCauPhuc, ModLinhThu, ModTangBaoDo, ModKyCuoc, ModTucCau }) do if m and m.Config then m.Config.Enabled = false end end
  ModAcTacAcBa.Config.EnabledAcTac = false ModAcTacAcBa.Config.EnabledAcBa = false ModQ12.Config.Q1 = false ModQ12.Config.Q2 = false ModQ12.Config.Q3 = false
  ModKyNangSong.Config.KhaiKhoang = false ModKyNangSong.Config.HaiDuoc = false ModKyNangSong.Config.TrongTrot = false KL3DAuto._ketDuong = nil W.log = {} end
local quen, goc = 0, GAutoAdapter.QuenKet GAutoAdapter.QuenKet = function() quen = quen + 1 goc() end
local loi = 0 GAutoAdapter.LogLoi = function() loi = loi + 1 end
-- chạy n giây, trả mã dừng và giây dừng
local function Chay(n) for i = 1, n do Tick(1000) KL3DAuto.Step(W.now) if string.find(__KL3D_OUT, "_DUNG_", 1, true) then return __KL3D_OUT, i end end return __KL3D_OUT, n end
local stGoc = {}
local function Gia(m, f) stGoc[m] = stGoc[m] or m.Step m.Step = f end
-- ===== M3: từng module =====
for _, v in ipairs({ { ModTrungAc, "TA_", "TA_DUNG_" }, { ModChinhTuyen, "CT_", "CT_DUNG_" }, { ModCauPhuc, "CP_", "CP_DUNG_" }, { ModLinhThu, "LT_", "LT_DUNG_" },
  { ModTangBaoDo, "BTD_", "BTD_DUNG_" }, { ModThuongNhan, "TN_", "TN_DUNG_" }, { ModCheDuoc, "CD_", "CD_DUNG_" }, { ModKyCuoc, "KC_", "KC_DUNG_" }, { ModTucCau, "TC_", "TC_DUNG_" } }) do
  Tat() v[1].Config.Enabled = true Gia(v[1], function() return v[2] .. "DI_KET_LO_TRINH" end) quen = 0 loi = 0
  if v[1] == ModKyCuoc or v[1] == ModTucCau then KL3DAuto._pickGoc = KL3DAuto._pickGoc or KL3DAuto.PickDungeon KL3DAuto.PickDungeon = function() return (v[1] == ModKyCuoc) and "KC" or "TC" end end
  local r, i = Chay(400) T("M3 " .. v[2] .. " ket: thu lai 1 lan roi dung", r == v[3] .. "KET_DUONG" and i == 181 and quen == 1 and loi == 1, r .. " " .. i .. " " .. quen .. " " .. loi) end
KL3DAuto.PickDungeon = KL3DAuto._pickGoc
Tat() ModSuMon.Config.Enabled = true Gia(ModSuMon, function() return "SM_DI_KET_LO_TRINH" end) quen = 0 loi = 0
local rSM, iSM = "", 0
for i = 1, 400 do Tick(1000) KL3DAuto.Step(W.now) rSM = __KL3D_OUT
  if string.find(rSM, "SM_CHO_THU_LAI_", 1, true) or string.find(rSM, "SM_DUNG_", 1, true) then iSM = i break end end
T("M3 SM_ ket: khong dung, ra SM_CHO_THU_LAI_", string.find(rSM, "SM_CHO_THU_LAI_", 1, true) == 1 and not string.find(rSM, "SM_DUNG_", 1, true) and iSM == 181 and quen >= 1, rSM .. " " .. iSM .. " " .. quen)
W.tx = nil W.ty = nil if ModSuMon.Reset then ModSuMon.Reset() end
Tat() ModTrungAc.Config.Enabled = true Gia(ModTrungAc, function() GAutoAdapter._ketTick = "KET_LO_TRINH" return "TA_THAO_TAC" end)
local r, i = Chay(400) T("M3 ket nam trong hang doi thao tac van thay", r == "TA_DUNG_KET_DUONG" and i == 181, r .. " " .. i)
Tat() ModTrungAc.Config.Enabled = true local n = 0 Gia(ModTrungAc, function() n = n + 1 return (math.mod(n, 80) < 55) and "TA_KET_CUNG" or "TA_DI" end)
r = Chay(600) T("M3 ket ngan roi het: khong dung", r ~= "TA_DUNG_KET_DUONG" and not string.find(r, "_DUNG_", 1, true), r)
Tat() ModTrungAc.Config.Enabled = true Gia(ModTrungAc, function() W.x = W.x + 1 if W.x > 300 then W.x = 10 end return "TA_KET_LO_TRINH" end)
r = Chay(600) T("M3 van di duoc xa: khong dung", r == "TA_KET_LO_TRINH", r)
Tat() ModQBang.Config.Enabled = true Gia(ModQBang, function() return "QB_KET_LO_TRINH" end) quen = 0
r = Chay(400) T("M3 Q bang tu lo", r == "QB_KET_LO_TRINH" and quen == 0, r)
Tat() ModKyNangSong.Config.Enabled = true Gia(ModKyNangSong, function() return "KNS_KET_CUNG" end) quen = 0
r = Chay(400) T("M3 Ky nang song: chi tim lai duong, khong dung", r == "KNS_KET_CUNG" and quen >= 5, r .. " " .. quen)
GAutoAdapter._gr.failed["a"] = true GAutoAdapter._mv.noPathKey = 1 goc() T("QuenKet xoa het nho ket", next(GAutoAdapter._gr.failed) == nil and GAutoAdapter._mv.noPathKey == nil)
for m, f in pairs(stGoc) do m.Step = f end
-- ===== M4: Sư Môn (KEEP-01: không đọc được phái thì thử 5 lần mới dừng) =====
Tat() if ModSuMon.Reset then ModSuMon.Reset() end ModSuMon.Config.Enabled = true
local q = KLQuest.MySectMap local sect = -1 KLQuest.MySectMap = function() return sect end
Goto(9, "Thiếu Lâm Tự", 50, 50)
r = Chay(8) T("M4 doc hut mon phai 8 giay: cho", r == "SM_CHO_DOC_PHAI", r)
r = Chay(10) T("M4 qua 10 giay lan 1 chua dung", string.find(r, "SM_DUNG_", 1, true) == nil, r)
r = Chay(1200) T("M4 thu 5 lan van khong ro phai moi dung", string.find(r, "SM_DUNG_", 1, true) ~= nil, r) KLQuest.MySectMap = q
-- ===== M1, M2: Tàng Bảo Đồ =====
Tat() local TB, U = ModTangBaoDo, KL3DUI TB.Reset() TB.Config.Enabled = true TB.Config.CheDo = "MO_BAN_DO"
local tui, bam = { [3] = true }, 0
U.BagMax = function() return 10 end U.BagUsage = function() return 1, 10 end
U.BagAction = function(i) return tui[i] and { i = i } or nil end U.ActionId = function(a) return a and 700 + a.i or 0 end U.ItemNum = function() return 1 end
U.BagItemDefId = function() return 30000000 end U.BagItemName = function() return U.ToGame("Bảo Tàng Đồ") end U.ActivateBagItem = function() bam = bam + 1 return true end
local raw = "ERR" KL3D_BagItemRaw = function() return raw end
for k = 1, 60 do Tick(500) r = TB.Step(W.now) if string.find(r, "_DUNG_", 1, true) then break end end
T("M1 doc hong 2 lan thi bo o, khong lap mai", bam == 2 and r == "BTD_DUNG_HET_BAN_DO", bam .. " " .. r)
TB.Reset() TB.Config.Enabled = true
bam = 0 for k = 1, 3 do Tick(500) TB.Step(W.now) end T("M1 hong 1 lan chua bo o", next(TB.State.badSlots) == nil and bam == 1, bam)
TB.Reset() TB.Config.Enabled = true tui = { [3] = true, [5] = true }
TB.State.mapCache = { [3] = { scene = 7, x = 50, y = 50, actId = 703 }, [5] = { scene = 0, x = W.x, y = W.y, actId = 705 } }
local mv = GAutoAdapter.MoveTo GAutoAdapter.MoveTo = function() return true, "KET_LO_TRINH" end W.scene = 0
local giay = 0 for k = 1, 100 do Tick(1000) r = TB.Step(W.now) if r == "BTD_BO_QUA_KET" then giay = k break end end
T("M2 ban do khong co duong: 60 giay thi bo o", giay == 61 and TB.State.badSlots[3] == true and not TB.State.badSlots[5], giay .. " " .. r) GAutoAdapter.MoveTo = mv
print("TONG dat " .. OKN .. " hong " .. BADN)

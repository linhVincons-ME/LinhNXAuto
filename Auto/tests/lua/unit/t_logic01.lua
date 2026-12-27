-- LOGIC-01: pet dùng chiêu, theo sau, tự đồng ý chuyển cảnh, đổi pet, ra chiêu hụt.
local U = KL3DUI
-- ===== L1, L9: pet =====
local ra, xuat, bar = {}, nil, {}
Pet = { __object = 1 }
function Pet:GetPet_Count() return 3 end
function Pet:GetPetSkillBarItemCount() return 3 end
function Pet:EnumPetSkillBarItem(i) local n = bar[i + 1] if not n then return nil end
  return { GetID = function() return 500 + i end, GetName = function() return VN(n) end } end
function Pet:GetIsFighting(i) return i == (G.pet or -1) end
function Pet:Go_Fight(i) xuat = i end
function Pet:Go_Relax() end
function DoAction(id) table.insert(ra, tostring(id)) end
Fresh() bar = { "Cắn", "Liệt Hỏa Quần Công" } U.RunPetCare(false, 0, false, 0, false, 0, 50, 50, NOW)
EQ("LUA-L1-01 khong tich AOE thi khong ra chieu", table.concat(ra, ","), "")
Fresh() bar = { "Cắn", "Liệt Hỏa Quần Công" } Pet.EnumPetSkillBarItem = function(self, i) local n = bar[i + 1] if not n then return nil end
  return { GetID = function() return 500 + i end, GetName = function() return VN(n) end, DoAction = function() table.insert(ra, n) end } end
U.RunPetCare(false, 0, false, 0, true, 0, 50, 50, NOW) EQ("LUA-L1-02 AOE: dung chieu trong Pet, dung ten", table.concat(ra, ","), "Liệt Hỏa Quần Công")
ra = {} bar = { "Cắn" } U.RunPetCare(false, 0, false, 0, true, 0, 50, 50, NOW + 9000) EQ("LUA-L1-03 khong co chieu AOE thi khong danh bua", table.concat(ra, ","), "")
Fresh() ra = {} G.pet = 0 xuat = nil U.EnsurePet(1, 0, true) EQ("LUA-L9-01 dang co pet, tu doi pet bat: giu nguyen", xuat, nil)
G.pet = -1 U.EnsurePet(1, 0, true) EQ("LUA-L9-02 chua co pet thi xuat", xuat, 1)
G.pet = 0 U.EnsurePet(1, 0, false) EQ("LUA-L9-03 khong tu doi thi xuat dung pet da chon", xuat, 1)
-- L17: pet phụ dùng chiêu, pet chính 0, pet phụ 1
local function CS(t) U.RunPetCare(true, 1, false, -1, false, 0, 50, 50, t) end
Fresh() ra = {} bar = { "Cắn" } G.pet = 0 G.hp = 100 xuat = nil CS(NOW) EQ("LUA-L17-01 thieu mau: goi pet phu", xuat, 1)
xuat = nil U.EnsurePet(0, 0) EQ("LUA-L17-02 chua keo pet chinh ve", xuat, nil)
G.pet = 1 bar = { "Cộng Sinh" } CS(NOW + 1000) EQ("LUA-L17-03 dung chieu xong tra pet chinh", table.concat(ra, ",") .. "/" .. tostring(xuat), "Cộng Sinh/0")
Fresh() ra = {} bar = { "Cắn" } G.pet = 0 G.hp = 100 CS(NOW) for i = 1, 8 do xuat = nil U.EnsurePet(0, 0) end EQ("LUA-L17-04 goi mai khong duoc: het 8 lan thi tha", U._petGiu, nil)
xuat = nil CS(NOW + 10000) EQ("LUA-L17-05 nghi 60 giay", xuat, nil) CS(NOW + 71000) EQ("LUA-L17-06 het nghi thi goi lai", xuat, 1)
G.hp = 1000 CS(NOW + 72000) EQ("LUA-L17-07 du mau thi tha", U._petGiu, nil) xuat = nil G.pet = 1 U.EnsurePet(0, 0) EQ("LUA-L17-08 tra pet chinh", xuat, 0) Pet = nil
-- ===== L6 =====
local gd = 1
Player.IsAutoTrainActive = function() return gd end
EQ("LUA-L6-01 doc trang thai danh trong Player", U.AutoTrainActive(), true) gd = 0 EQ("LUA-L6-02 dang tat", U.AutoTrainActive(), false)
Player.IsAutoTrainActive = nil
-- ===== L11 =====
Fresh() G.hp = 0 U.CastSkillKey("F:1") EQ("LUA-L11-01 chet thi bao hut", __KL3D_OUT, "HUT")
Fresh() U.CastSkillKey("S:999999") EQ("LUA-L11-02 khong co chieu thi bao hut", __KL3D_OUT, "HUT")
Fresh() U.CastSkillKey("F:2") EQ("LUA-L11-03 phim F bao da ra", __KL3D_OUT, "OK")
-- ===== L3: theo sau =====
local key, act, tim = "", 0, ""
KL3D_KeyTarget = function() return key end
KL3D_ActionState = function() return act end
KL3D_FindPlayer = function(n) G.tim = n return tim end
local function Theo(m, n, danh, cung, mp, x, y) NOW = NOW + 2000 G.run = nil U.FollowStep(m, n, danh, cung, mp, x, y, NOW) return __KL3D_OUT .. "/" .. tostring(G.run) end
Fresh() key = "OK|1|Truong|9|110|100" EQ("LUA-L3-01 doi truong cach 10 o: chay toi", Theo("DOI", ""), "CHAY|Truong/110,100,0")
Fresh() key = "OK|1|Truong|9|105|100" EQ("LUA-L3-02 cach 5 o: dung", Theo("DOI", ""), "GAN|Truong/nil")
Fresh() key = "OK|1|Truong|9|114|100" EQ("LUA-L3-03 dang danh, cach 14 o: khong bo quai", Theo("DOI", "", true), "GAN|Truong/nil")
Fresh() key = "OK|1|Truong|9|120|100" EQ("LUA-L3-04 dang danh, cach 20 o: chay toi", Theo("DOI", "", true), "CHAY|Truong/120,100,0")
for _, v in ipairs({ "LA_KEY", "KHONG_KEY", "TAT", "TAM" }) do Fresh() key = v EQ("LUA-L3-05 " .. v .. " thi khong chay", Theo("DOI", ""), v .. "|/nil") end
Fresh() key = "KHONG_THAY|1|Truong" EQ("LUA-L3-06 khong thay, khac may: dung cho", Theo("DOI", "", false, false, -1, 0, 0), "XA|Truong/nil")
local den = nil local cu = GAutoAdapter.MoveTo GAutoAdapter.MoveTo = function(x, y, m, n, r) den = m .. ":" .. x .. "," .. y .. "," .. r end
Theo("DOI", "", false, true, 7, 50, 60) EQ("LUA-L3-07 khong thay, cung may: di toi map cua doi truong", tostring(den), "7:50,60,5") GAutoAdapter.MoveTo = cu
Fresh() tim = "9|130|100|Ban" EQ("LUA-L3-08 theo ten", Theo("TEN", "Ban"), "CHAY|Ban/130,100,0")
Fresh() EQ("LUA-L3-09 ten rong", Theo("TEN", ""), "KHONG_TEN|/nil")
Fresh() act = 8 EQ("LUA-L3-10 dang thao tac thi khong chay", Theo("TEN", "Ban"), "THAO_TAC|/nil") act = 0
Fresh() G.hp = 0 EQ("LUA-L3-11 chet thi khong chay", Theo("TEN", "Ban"), "DEAD|/nil")
Fresh() U.FollowStep("TEN", "Ban", false, false, -1, 0, 0, NOW) G.run = nil U.FollowStep("TEN", "Ban", false, false, -1, 0, 0, NOW + 500) EQ("LUA-L3-12 khong goi chay don dap", G.run, nil)
-- ===== L4: tự đồng ý chuyển cảnh =====
local function Bang(t) local hien = true G.bam = 0
  MessageBox_Self_Env = { this = { IsVisible = function() return hien end }, MessageBox_Self_Text = { GetText = function() return VN(t) end },
    MessageBox_Self_OK_Clicked = function() G.bam = G.bam + 1 hien = false end }
  ModQ12.AutoConfirmScene() ModQ12.AutoConfirmScene() return G.bam end
for _, t in ipairs({ "Các hạ có đồng ý truyền tống về Lạc Dương?", "Bạn có muốn vào phụ bản không?", "#cFF0000Đội trưởng triệu tập#r các hạ" }) do Fresh() EQ("LUA-L4-01 bam dong y: " .. VN(t), Bang(t), 1) end
for _, t in ipairs({ "Có chắc muốn hủy vật phẩm này?", "Dùng 5 nguyên bảo để truyền tống?", "Truyền tống tốn phí 10 vàng?", "Có đồng ý giao dịch?", "Bạn muốn rời đội?", "Mua vật phẩm này?", "Bảng lạ chưa biết" }) do Fresh() EQ("LUA-L4-02 khong bam: " .. VN(t), Bang(t), 0) end
MessageBox_Self_Env = nil EQ("LUA-L4-03 khong co bang", ModQ12.AutoConfirmScene(), false)
-- ===== LOGIC-02: MoveTo ghi dấu kẹt lộ trình =====
Player.GetName = function() return "Toi" end Fresh() KLMapGraph = KLMapGraph or { Scenes = {} } GAutoAdapter.Config.UseKLGraph = true GAutoAdapter.Config.GameRouteFallback = false GAutoAdapter._ketTick = nil
local _, mv = GAutoAdapter.MoveTo(50, 50, 9999, NOW) EQ("LUA-LG2-01 khong co duong thi ghi dau ket", tostring(mv) .. "|" .. tostring(GAutoAdapter._ketTick), "KET_LO_TRINH_KHONG_CO_DUONG|KET_LO_TRINH_KHONG_CO_DUONG")
-- ===== LOG-02 =====
local dong = "" local cuLog = GAutoAdapter.Log GAutoAdapter.Log = function(m) dong = m end
GAutoAdapter.LogLoi("QB_KET_PB", "a" .. string.char(13, 10) .. "b") EQ("LUA-LOG2-01 dung dang, bo xuong dong", dong, "[LOI:QB_KET_PB] a  b")
GAutoAdapter.LogLoi("sai dang", "x") EQ("LUA-LOG2-02 loai sai thi log thuong", dong, "x")
GAutoAdapter.LogLoi(nil, nil) EQ("LUA-LOG2-03 tham so nil khong loi", dong, "nil") GAutoAdapter.Log = cuLog
print("TONG dat " .. OKN .. " hong " .. BADN)

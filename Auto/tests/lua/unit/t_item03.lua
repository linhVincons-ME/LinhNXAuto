-- Test đơn vị ITEM-03: tách kiểu bấm vật phẩm nhiệm vụ, chiêu không mượn ô Tay nải.
-- Chuẩn Lua 5.0.1. Mock riêng trong file: 56 ô Tay nải theo tab, CommonSkill_Env, MainMenuBar_Env, đồng hồ giả.
-- DoAction dùng được món, DoSubAction không làm gì.

local U = KL3DUI
local OKN, BADN = 0, 0
local function EQ(id, got, want)
    if got == want then
        OKN = OKN + 1
        print("DAT   " .. id)
    else
        BADN = BADN + 1
        print("HONG  " .. id .. ": co [" .. tostring(got) .. "] can [" .. tostring(want) .. "]")
    end
end

-- ===== Mock riêng =====
local T = 100000
U._NowMs = function() return T end
os = {
    time = function() return math.floor(T / 1000) end,
    clock = function() return T / 1000 end,
    getenv = function() return nil end,
}
io = nil

local M = {
    hp = 1000, mhp = 1000, mp = 500, mmp = 500,
    actState = 0,
    mount = -1,
    dlgOpen = false,
    allowUse = true,
    petHp = 500, petMhp = 1000, petHappy = 50,
    petHpNil = false, petHappyNil = false,
    bag = {},
    skills = {},
    used = {},
    clicks = {},
    skillClicks = {},
    setCalls = 0,
    logs = {},
}

GAutoAdapter = {
    Log = function(s) table.insert(M.logs, tostring(s or "")) end,
}

function KL3D_ActionState() return M.actState end
function GetMountID() return M.mount end
function GetSceneID() return 0 end
function GetCurrentSceneName() return "" end
function GetBaseBag_MaxNum() return 168 end

Player = { __object = 1 }
function Player:GetData(k)
    if k == "HP" then return M.hp
    elseif k == "MAXHP" then return M.mhp
    elseif k == "MP" then return M.mp
    elseif k == "MAXMP" then return M.mmp
    end
    return 0
end
function Player:GetPos() return 160, 160 end

Pet = { __object = 1 }
function Pet:GetPet_Count() return 1 end
function Pet:GetIsFighting(i) return i == 0 and 1 or 0 end
function Pet:GetHP(i) if M.petHpNil then return nil end return M.petHp end
function Pet:GetMaxHP(i) if M.petHpNil then return nil end return M.petMhp end
function Pet:GetHappy(i) if M.petHappyNil then return nil end return M.petHappy end

DataPool = { __object = 1 }
function DataPool:GetNPCEventList_Num() return M.dlgOpen and 1 or 0 end
Quest_Env = { this = { IsVisible = function() return M.dlgOpen end } }

PlayerPackage = {}
function PlayerPackage:GetItemTableIndex(i) return M.bag[i] and M.bag[i].def or 0 end

function GetActionNum(kind)
    if kind == "skill" then return table.getn(M.skills) end
    return 0
end

function EnumAction(i, kind)
    if kind == "packageitem" then
        local it = M.bag[i]
        if not it then return nil end
        return {
            GetID = function() return it.id end,
            GetDefineID = function() return it.def end,
            GetName = function() return it.name or "" end,
            GetNum = function() return it.num end,
        }
    elseif kind == "skill" then
        local sk = M.skills[i + 1]
        if not sk then return nil end
        return {
            GetID = function() return sk.id end,
            GetDefineID = function() return sk.def end,
            GetName = function() return sk.name or "" end,
            GetCoolDown = function() return sk.cd or 0 end,
        }
    end
    return nil
end

local function MakeBtn(name, isPacket)
    local b = { _id = -1, _name = name, _isPacket = isPacket }
    function b:GetActionItem() return self._id end
    function b:SetActionItem(id)
        M.setCalls = M.setCalls + 1
        self._id = id
    end
    function b:SetPushed(v) self._pushed = v end
    function b:DoAction()
        table.insert(M.clicks, { btn = self._name, method = "DoAction", id = self._id, isPacket = self._isPacket })
        if self._id and self._id >= 9000 then
            table.insert(M.skillClicks, { btn = self._name, method = "DoAction", id = self._id })
            return
        end
        if M.allowUse and self._id and self._id > 0 then
            for slot, it in pairs(M.bag) do
                if it.id == self._id then
                    table.insert(M.used, it.name or tostring(it.id))
                    if it.num ~= nil then
                        it.num = it.num - 1
                        if it.num <= 0 then M.bag[slot] = nil end
                    end
                    return
                end
            end
        end
    end
    function b:DoSubAction()
        table.insert(M.clicks, { btn = self._name, method = "DoSubAction", id = self._id, isPacket = self._isPacket })
        -- DoSubAction không làm gì (theo spec mục 6)
    end
    return b
end

local function BuildEnvs()
    Packet_Env = {}
    for k = 0, 55 do
        local line = math.floor(k / 8) + 1
        local row = math.mod(k, 8) + 1
        local nm = "Packet_Space_Line" .. tostring(line) .. "_Row" .. tostring(row) .. "_button"
        Packet_Env[nm] = MakeBtn(nm, true)
    end
    CommonSkill_Env = {
        CommonSkill_Skill1 = MakeBtn("CommonSkill_Skill1", false),
        CommonSkill_Skill2 = MakeBtn("CommonSkill_Skill2", false),
    }
    MainMenuBar_Env = {
        MainMenuBar_Action1 = MakeBtn("MainMenuBar_Action1", false),
        MainMenuBar_Action2 = MakeBtn("MainMenuBar_Action2", false),
    }
end

local function SetTab(tab)
    for k = 0, 55 do
        local line = math.floor(k / 8) + 1
        local row = math.mod(k, 8) + 1
        local nm = "Packet_Space_Line" .. tostring(line) .. "_Row" .. tostring(row) .. "_button"
        local it = M.bag[tab * 56 + k]
        Packet_Env[nm]._id = it and it.id or -1
    end
end

local function PutItem(slot, id, def, name, num)
    M.bag[slot] = { id = id, def = def, name = name, num = num }
end

local function ResetAll()
    T = T + 200000
    M.hp, M.mhp, M.mp, M.mmp = 1000, 1000, 500, 500
    M.actState = 0
    M.mount = -1
    M.dlgOpen = false
    M.allowUse = true
    M.petHp, M.petMhp, M.petHappy = 500, 1000, 50
    M.petHpNil, M.petHappyNil = false, false
    M.bag = {}
    M.skills = {}
    M.used = {}
    M.clicks = {}
    M.skillClicks = {}
    M.setCalls = 0
    M.logs = {}
    Packet_Use_Clicked = nil
    BuildEnvs()
    U._last = {}
    U._pendingUse = {}
    U._useState = {
        THUOC = { method = 1, confirmed = false, fails = 0 },
        PET   = { method = 1, confirmed = false, fails = 0 },
    }
    U._qUseState = {}
    U._qPending = nil
    U._qLastKey = nil
    U._borrowedBtns = {}
    U._skillBtnsCache = nil
    U._skillBtnsCacheAt = 0
    U._skillBtnsRefs = nil
end

-- =========================================================================
-- TEST 2 (chạy ngay sau khi nạp): Khoá cũ _useMethod=4, _useConfirmed=true còn sót
-- trước khi nạp (do item03_pre.lua đặt) -> phải bị xoá, Q dùng được ngay lần đầu!
-- =========================================================================
EQ("ITEM03-02a xoa khoa cu _useMethod", U._useMethod, nil)
EQ("ITEM03-02b xoa khoa cu _useConfirmed", U._useConfirmed, nil)
EQ("ITEM03-02c xoa khoa cu _useFails", U._useFails, nil)
EQ("ITEM03-02d xoa _cachedBtn cu", U._cachedBtn, nil)
BuildEnvs()
PutItem(112, 500, 40004001, "MonTab2", 1)
PutItem(116, 501, 40004000, "TrungAcLenh", 1)
SetTab(2)
local ok2, how2 = U.ActivateBagItem(EnumAction(116, "packageitem"), 116)
EQ("ITEM03-02e Q dung duoc ngay lan dau", ok2, true)
EQ("ITEM03-02f Q dung goc:DoAction", how2, "goc:DoAction")
EQ("ITEM03-02g vat pham Q da duoc dung", table.getn(M.used) .. ":" .. tostring(M.used[1]), "1:TrungAcLenh")

-- =========================================================================
-- TEST 1: Pet ăn / thuốc hụt nhiều lần -> kiểu của Q vẫn là DoAction
-- =========================================================================
ResetAll()
M.allowUse = false
PutItem(0, 101, 30001001, "ThuocMau", 5)
PutItem(1, 102, 30601001, "ThucAnPet", 5)
PutItem(116, 501, 40004000, "TrungAcLenh", 1)
SetTab(0)
M.hp = 100
-- Thuốc máu hụt nhiều lần -> chuyển kiểu sang method 4 (tam:DoSubAction)
for k = 1, 6 do
    U.AutoEat(50, 0, 0, T, true)
    T = T + 1600
    U.VerifyUse(T)
end
-- Pet ăn hụt nhiều lần -> chuyển kiểu PET
for k = 1, 10 do
    U.AutoEat(0, 0, 80, T, true)
    T = T + 1600
    U.VerifyUse(T)
end
-- Bây giờ bấm vật phẩm Q với allowUse = true: Q phải vẫn dùng DoAction!
M.allowUse = true
SetTab(2)
local ok1, how1 = U.ActivateBagItem(EnumAction(116, "packageitem"), 116)
EQ("ITEM03-01a Q khong bi anh huong boi thuoc/pet", ok1, true)
EQ("ITEM03-01b Q van bat dau bang DoAction", how1, "goc:DoAction")
EQ("ITEM03-01c vat pham Q dung duoc", M.used[1], "TrungAcLenh")

-- =========================================================================
-- TEST 3: 2 lần hụt đổi kiểu; 1 lần thì chưa; <1500ms trả CHO_KET_QUA
-- =========================================================================
ResetAll()
M.allowUse = false
PutItem(116, 501, 40004000, "TrungAcLenh", 2)
SetTab(2)
local a116 = EnumAction(116, "packageitem")
local ok3a, h3a = U.ActivateBagItem(a116, 116)
EQ("ITEM03-03a lan 1 bam DoAction", ok3a and h3a, "goc:DoAction")
T = T + 1000
local ok3w, h3w = U.ActivateBagItem(a116, 116)
EQ("ITEM03-03b truoc 1500ms tra CHO_KET_QUA", tostring(ok3w) .. ":" .. tostring(h3w), "false:CHO_KET_QUA")
T = T + 600   -- tổng 1600ms -> 1 lần hụt -> CHƯA đổi kiểu
local ok3b, h3b = U.ActivateBagItem(a116, 116)
EQ("ITEM03-03c 1 lan hut chua doi kieu", ok3b and h3b, "goc:DoAction")
T = T + 1600  -- 2 lần hụt -> đổi sang DoSubAction
local ok3c, h3c = U.ActivateBagItem(a116, 116)
EQ("ITEM03-03d 2 lan hut doi sang DoSubAction", ok3c and h3c, "goc:DoSubAction")

-- =========================================================================
-- TEST 4: Hết kiểu -> chờ đủ 10 s (CHO_10S) mới bấm lại, bắt đầu từ DoAction
-- =========================================================================
ResetAll()
M.allowUse = false
PutItem(116, 501, 40004000, "TrungAcLenh", 2)
SetTab(0) -- tab 0 không có 501 -> không có nút gốc -> Packet_Use_Clicked bị bỏ qua
local a4 = EnumAction(116, "packageitem")
-- Step 1 (tam:DoAction): 2 lần hụt
local _, h4_1 = U.ActivateBagItem(a4, 116)
T = T + 1600 local _, h4_2 = U.ActivateBagItem(a4, 116)
T = T + 1600 local _, h4_3 = U.ActivateBagItem(a4, 116) -- đổi sang tam:DoSubAction
EQ("ITEM03-04a khong co nut goc dung tam:DoAction->tam:DoSubAction", h4_1 .. "|" .. h4_2 .. "|" .. h4_3, "tam:DoAction|tam:DoAction|tam:DoSubAction")
-- Step 2 (tam:DoSubAction): 2 lần hụt -> Packet_Use_Clicked bỏ qua -> CHO_10S
T = T + 1600 local _, h4_4 = U.ActivateBagItem(a4, 116)
T = T + 1600 local ok4_5, h4_5 = U.ActivateBagItem(a4, 116)
EQ("ITEM03-04b het kieu tra CHO_10S", tostring(ok4_5) .. ":" .. tostring(h4_5), "false:CHO_10S")
T = T + 9999
local ok4_6, h4_6 = U.ActivateBagItem(a4, 116)
EQ("ITEM03-04c chua du 10s van CHO_10S", tostring(ok4_6) .. ":" .. tostring(h4_6), "false:CHO_10S")
T = T + 1
local ok4_7, h4_7 = U.ActivateBagItem(a4, 116)
EQ("ITEM03-04d du 10s quay lai DoAction", tostring(ok4_7) .. ":" .. tostring(h4_7), "true:tam:DoAction")
-- Quá 60s -> quay lại DoAction
T = T + 1600 U.ActivateBagItem(a4, 116)
T = T + 1600 local _, h4_s2 = U.ActivateBagItem(a4, 116) -- đang ở step 2
EQ("ITEM03-04e dang o DoSubAction", h4_s2, "tam:DoSubAction")
if U.MarkUseWorked then U.MarkUseWorked() end
T = T + 61000
local _, h4_rst = U.ActivateBagItem(a4, 116)
EQ("ITEM03-04f qua 60s quay lai DoAction", h4_rst, "tam:DoAction")

-- =========================================================================
-- TEST 5: act 5 và 8: không bấm, không tính hụt; từng dấu hiệu ĂN giữ nguyên kiểu
-- =========================================================================
ResetAll()
M.allowUse = false
PutItem(116, 501, 40004000, "TrungAcLenh", 3)
SetTab(2)
local a5 = EnumAction(116, "packageitem")
M.actState = 5
local c0 = table.getn(M.clicks)
local ok5a, h5a = U.ActivateBagItem(a5, 116)
EQ("ITEM03-05a act=5 khong bam", tostring(ok5a) .. ":" .. tostring(h5a) .. ":" .. tostring(table.getn(M.clicks) - c0), "false:DANG_NIEM:0")
M.actState = 8
local ok5b, h5b = U.ActivateBagItem(a5, 116)
EQ("ITEM03-05b act=8 khong bam", tostring(ok5b) .. ":" .. tostring(h5b) .. ":" .. tostring(table.getn(M.clicks) - c0), "false:DANG_NIEM:0")
M.actState = 0

-- (a) Dấu hiệu ĂN: act thành 5 qua UseWatch -> giữ nguyên kiểu (không đổi dù sau đó hụt 1 lần)
U.ActivateBagItem(a5, 116)
T = T + 1600 U.ActivateBagItem(a5, 116) -- fails = 1
M.actState = 5
if U.UseWatch then U.UseWatch() end
M.actState = 0
T = T + 1600
local _, h5c = U.ActivateBagItem(a5, 116)
EQ("ITEM03-05c an qua act=5 giu DoAction", h5c, "goc:DoAction")

-- (b) Dấu hiệu ĂN: số lượng giảm -> fails = 0, giữ kiểu
T = T + 1600 U.ActivateBagItem(a5, 116) -- fails = 1
M.bag[116].num = 2
T = T + 1600
local _, h5d = U.ActivateBagItem(EnumAction(116, "packageitem"), 116)
EQ("ITEM03-05d an qua giam so luong giu DoAction", h5d, "goc:DoAction")

-- (c) Dấu hiệu ĂN: khung hội thoại NPC mở -> fails = 0, giữ kiểu
T = T + 1600 U.ActivateBagItem(EnumAction(116, "packageitem"), 116) -- fails = 1
M.dlgOpen = true
if U.UseWatch then U.UseWatch() end
M.dlgOpen = false
T = T + 1600
local _, h5e = U.ActivateBagItem(EnumAction(116, "packageitem"), 116)
EQ("ITEM03-05e an qua mo hoi thoai giu DoAction", h5e, "goc:DoAction")

-- (d) Dấu hiệu ĂN: MarkUseWorked() -> fails = 0, giữ kiểu
T = T + 1600 U.ActivateBagItem(EnumAction(116, "packageitem"), 116) -- fails = 1
if U.MarkUseWorked then U.MarkUseWorked() end
T = T + 1600
local _, h5f = U.ActivateBagItem(EnumAction(116, "packageitem"), 116)
EQ("ITEM03-05f an qua MarkUseWorked giu DoAction", h5f, "goc:DoAction")

-- (e) Dấu hiệu ĂN: món ở ô đó mất/đổi -> fails = 0, giữ kiểu
T = T + 1600 U.ActivateBagItem(EnumAction(116, "packageitem"), 116) -- fails = 1
M.bag[116] = nil
if U.UseWatch then U.UseWatch() end
PutItem(116, 502, 40004000, "TrungAcLenh", 2)
SetTab(2)
T = T + 1600
local _, h5g = U.ActivateBagItem(EnumAction(116, "packageitem"), 116)
EQ("ITEM03-05g an qua mon mat/doi giu DoAction", h5g, "goc:DoAction")

-- =========================================================================
-- TEST 6: Pet: máu tăng = ăn; không đọc được = không đổi kiểu; 3 lần hụt mới đổi
-- =========================================================================
ResetAll()
M.allowUse = false
PutItem(2, 201, 30601001, "ThucAnPet", 5)
SetTab(0)
-- Máu tăng > 0.5 => ĂN (confirmed = true, giữ method 1)
M.petHp = 500
U.AutoEat(0, 0, 80, T, true)
M.petHp = 600
T = T + 1600
U.VerifyUse(T)
EQ("ITEM03-06a pet mau tang la AN", tostring(U._useState.PET.confirmed) .. ":" .. tostring(U._useState.PET.method), "true:1")

-- Không đọc được máu/vui (nil) => không kết luận, không đổi kiểu dù lặp 5 lần
M.petHpNil = true
for k = 1, 5 do
    U.AutoEat(0, 0, 80, T, true)
    T = T + 1600
    U.VerifyUse(T)
end
EQ("ITEM03-06b pet khong doc duoc khong doi kieu", U._useState.PET.method, 1)

-- Đọc được cả số lượng, máu, vui mà không đổi: 2 lần hụt giữ, lần 3 mới đổi
M.petHpNil = false
M.petHp = 500
M.petHappy = 50
U._useState.PET.method = 1
U._useState.PET.confirmed = true
U._useState.PET.fails = 0
for k = 1, 2 do
    U.AutoEat(0, 0, 80, T, true)
    T = T + 1600
    U.VerifyUse(T)
end
EQ("ITEM03-06c pet 2 lan hut chua doi kieu", U._useState.PET.method, 1)
U.AutoEat(0, 0, 80, T, true)
T = T + 1600
U.VerifyUse(T)
EQ("ITEM03-06d pet 3 lan hut moi doi kieu", U._useState.PET.method, 2)

-- =========================================================================
-- TEST 7: Tung chiêu: action mọi ô Tay nải không đổi, kể cả _cachedBtn cũ là ô Tay nải.
-- Chỉ có nút Tay nải thì trả false.
-- =========================================================================
ResetAll()
for k = 0, 55 do PutItem(k, 1000 + k, 20000000 + k, "Mon" .. k, 1) end
SetTab(0)
-- Giả lập _cachedBtn cũ bị dính ô Tay nải
U._cachedBtn = Packet_Env.Packet_Space_Line1_Row1_button
U._cachedBtnName = "Packet_Env.Packet_Space_Line1_Row1_button"
M.skills = {
    { id = 9101, def = 424, name = "ThanhTam" },
    { id = 9102, def = 21, name = "ThuCuoi" },
    { id = 9103, def = 248, name = "AnDon" },
}
local ok7a, via7a = U.FindAndCastSkill(nil, 424, nil, T)
local ok7b, via7b = U.ToggleMount()
local ok7c, via7c = U.CastAnDon()
local pktChanged = 0
for k = 0, 55 do
    local line = math.floor(k / 8) + 1
    local row = math.mod(k, 8) + 1
    local nm = "Packet_Space_Line" .. tostring(line) .. "_Row" .. tostring(row) .. "_button"
    if Packet_Env[nm]._id ~= (1000 + k) then pktChanged = pktChanged + 1 end
end
local pktClicked = 0
for _, cl in ipairs(M.clicks) do if cl.isPacket then pktClicked = pktClicked + 1 end end
EQ("ITEM03-07a tung chieu thanh cong qua nut khong phai Packet", tostring(ok7a) .. ":" .. tostring(ok7b) .. ":" .. tostring(ok7c), "true:true:true")
EQ("ITEM03-07b moi o Tay nai khong doi action", pktChanged, 0)
EQ("ITEM03-07c khong bam bat ky o Tay nai nao", pktClicked, 0)

-- Chỉ có nút Tay nải (bỏ CommonSkill_Env và MainMenuBar_Env) -> phải trả false
CommonSkill_Env = nil
MainMenuBar_Env = nil
U._skillBtnsCache = nil
U._cachedBtn = Packet_Env.Packet_Space_Line1_Row1_button
U._cachedBtnName = "Packet_Env.Packet_Space_Line1_Row1_button"
local ok7d = U.FindAndCastSkill(nil, 424, nil, T)
local ok7e = U.ToggleMount()
local ok7f = U.CastAnDon()
local pktChanged2 = 0
for k = 0, 55 do
    local line = math.floor(k / 8) + 1
    local row = math.mod(k, 8) + 1
    local nm = "Packet_Space_Line" .. tostring(line) .. "_Row" .. tostring(row) .. "_button"
    if Packet_Env[nm]._id ~= (1000 + k) then pktChanged2 = pktChanged2 + 1 end
end
EQ("ITEM03-07d chi co nut Tay nai thi tra false", tostring(ok7d) .. ":" .. tostring(ok7e) .. ":" .. tostring(ok7f), "false:false:false")
EQ("ITEM03-07e khong gan vao Tay nai khi khong co nut chieu", pktChanged2, 0)

-- =========================================================================
-- TEST 8: Nút mượn được trả lại sau UseWatch; chiêu có sẵn trên thanh không gắn nút nào
-- =========================================================================
ResetAll()
M.skills = {
    { id = 9201, def = 424, name = "ThanhTam" },
    { id = 9202, def = 407, name = "XHDK" },
}
CommonSkill_Env.CommonSkill_Skill1._id = 777
MainMenuBar_Env.MainMenuBar_Action2._id = 9202
-- Chiêu 407 đã gắn sẵn trên MainMenuBar_Action2 -> bấm luôn, không gọi SetActionItem
M.setCalls = 0
local ok8a, via8a = U.FindAndCastSkill(nil, 407, nil, T)
EQ("ITEM03-08a chieu co san tra nut:DoAction", tostring(ok8a) .. ":" .. tostring(via8a), "true:nut:DoAction")
EQ("ITEM03-08b chieu co san khong goi SetActionItem", M.setCalls, 0)

-- Chiêu 424 chưa có sẵn -> mượn CommonSkill_Skill1 (đang là 777) -> UseWatch trả lại 777
local ok8c, via8c = U.FindAndCastSkill(nil, 424, nil, T)
EQ("ITEM03-08c muon CommonSkill_Skill1", tostring(ok8c) .. ":" .. tostring(via8c), "true:tam:DoAction")
EQ("ITEM03-08d truoc UseWatch nut van giu chieu muon", CommonSkill_Env.CommonSkill_Skill1._id, 9201)
if U.UseWatch then U.UseWatch() end
EQ("ITEM03-08e sau UseWatch tra lai action cu 777", CommonSkill_Env.CommonSkill_Skill1._id, 777)

-- Mượn nút Tay nải cho vật phẩm ("tam"): chưa trả ngay, trả sau UseWatch
PutItem(0, 1001, 20000001, "MonTab0", 1)
PutItem(116, 501, 40004000, "TrungAcLenh", 2)
SetTab(0)
-- Cho tất cả 56 ô tab 0 đầy hoặc chỉ ô 0 có đồ -> PickBorrowItemBtn mượn ô trống (ô 1, id -1)
local ok8f, via8f = U.ActivateBagItem(EnumAction(116, "packageitem"), 116)
EQ("ITEM03-08f vat pham khac tab muon nut tam", tostring(ok8f) .. ":" .. tostring(via8f), "true:tam:DoAction")
EQ("ITEM03-08g chua tra ngay sau khi bam", Packet_Env.Packet_Space_Line1_Row2_button._id, 501)
if U.UseWatch then U.UseWatch() end
EQ("ITEM03-08h sau UseWatch tra lai -1 cho o trong", Packet_Env.Packet_Space_Line1_Row2_button._id, -1)

-- =========================================================================
-- TEST 9: Ô Tay nải đang mang kỹ năng -> không bấm kỹ năng đó, ô được khôi phục rồi vật phẩm mới được dùng
-- =========================================================================
ResetAll()
PutItem(112, 500, 40004001, "MonKhacTab2", 1)
PutItem(116, 501, 40004000, "TrungAcLenh", 1)
SetTab(2)
-- Phá ô 5 tab 2 (k=4 -> Line1_Row5_button) thành id kỹ năng 9999
Packet_Env.Packet_Space_Line1_Row5_button._id = 9999
local ok9, via9 = U.ActivateBagItem(EnumAction(116, "packageitem"), 116)
EQ("ITEM03-09a khong bam ky nang 9999", table.getn(M.skillClicks), 0)
EQ("ITEM03-09b o Tay nai duoc khoi phuc ve 501", Packet_Env.Packet_Space_Line1_Row5_button._id, 501)
EQ("ITEM03-09c vat pham duoc dung bang goc:DoAction", tostring(ok9) .. ":" .. tostring(via9), "true:goc:DoAction")
EQ("ITEM03-09d TrungAcLenh da dung thanh cong", M.used[1], "TrungAcLenh")
local hasRepairLog = false
for _, lg in ipairs(M.logs) do
    if string.find(lg, "sua_o", 1, true) then hasRepairLog = true break end
end
EQ("ITEM03-09e co ghi log sua_o", hasRepairLog, true)

-- =========================================================================
-- TEST 10: Gọi 2 tham số như mod_su_mon, mod_q_bang, gauto_adapter vẫn dùng được
-- =========================================================================
ResetAll()
PutItem(5, 601, 40009999, "VatPhamSuMon", 1)
SetTab(0)
local ok10, via10 = U.ActivateBagItem(EnumAction(5, "packageitem"), 5)
EQ("ITEM03-10a goi 2 tham so thanh cong", tostring(ok10) .. ":" .. tostring(via10), "true:goc:DoAction")
EQ("ITEM03-10b vat pham da duoc dung", M.used[1], "VatPhamSuMon")

-- =========================================================================
-- TEST 11: 3 ô khác nhau cùng defId bấm liên tiếp cùng thời điểm -> cả 3 true và đều dùng;
-- bấm lại cùng một ô (món chưa hết, allowUse=false) trước 1500 ms vẫn CHO_KET_QUA
-- =========================================================================
ResetAll()
M.allowUse = true
PutItem(10, 701, 40005000, "MonA", nil)
PutItem(11, 702, 40005000, "MonB", nil)
PutItem(12, 703, 40005000, "MonC", nil)
SetTab(0)
local ok11a = U.ActivateBagItem(EnumAction(10, "packageitem"), 10)
local ok11b = U.ActivateBagItem(EnumAction(11, "packageitem"), 11)
local ok11c = U.ActivateBagItem(EnumAction(12, "packageitem"), 12)
EQ("ITEM03-11a 3 o khac nhau cung defId deu true", tostring(ok11a) .. ":" .. tostring(ok11b) .. ":" .. tostring(ok11c), "true:true:true")
EQ("ITEM03-11b ca 3 mon deu duoc dung", table.getn(M.used) .. ":" .. table.concat(M.used, ","), "3:MonA,MonB,MonC")
M.allowUse = false
T = T + 500
local ok11d, h11d = U.ActivateBagItem(EnumAction(12, "packageitem"), 12)
EQ("ITEM03-11c bam lai cung o truoc 1500ms van CHO_KET_QUA", tostring(ok11d) .. ":" .. tostring(h11d), "false:CHO_KET_QUA")

-- =========================================================================
-- TEST 12: RunUseMethod (tam:DoAction) và ClickAction mượn nút Tay nải phải trả lại sau UseWatch;
-- hai lần mượn liền nhau không có UseWatch ở giữa rồi UseWatch vẫn về đúng action ban đầu
-- =========================================================================
ResetAll()
local function CountWrongTab2()
    local wrong = 0
    for k = 0, 55 do
        local line = math.floor(k / 8) + 1
        local row = math.mod(k, 8) + 1
        local nm = "Packet_Space_Line" .. tostring(line) .. "_Row" .. tostring(row) .. "_button"
        local want = (k == 0) and 501 or -1
        if Packet_Env[nm]._id ~= want then wrong = wrong + 1 end
    end
    return wrong
end
PutItem(0, 101, 30001001, "ThuocMau", 5)
PutItem(112, 501, 40004000, "TrungAcLenh", 1)
SetTab(2)
U._cachedBtn = Packet_Env.Packet_Space_Line1_Row1_button
U._cachedBtnName = "Packet_Env.Packet_Space_Line1_Row1_button"
M.hp = 100
U.AutoEat(50, 0, 0, T, true)
EQ("ITEM03-12a AutoEat dung thuoc tab 0 bang tam:DoAction", table.getn(M.used) .. ":" .. tostring(M.used[1]) .. ":" .. tostring(U._useState.THUOC.method), "1:ThuocMau:3")
EQ("ITEM03-12b AutoEat chua tra ngay sau khi bam", Packet_Env.Packet_Space_Line1_Row1_button._id, 101)
U.UseWatch()
EQ("ITEM03-12c sau UseWatch moi o Tay nai ve dung action cu", CountWrongTab2(), 0)

local shopAct = { GetID = function() return 801 end }
local ok12d = U.ClickAction(shopAct, "Sub")
local lastCl = M.clicks[table.getn(M.clicks)]
EQ("ITEM03-12d ClickAction dung kieu bam va thanh cong", tostring(ok12d) .. ":" .. tostring(lastCl and lastCl.method) .. ":" .. tostring(lastCl and lastCl.id), "true:DoSubAction:801")
EQ("ITEM03-12e ClickAction chua tra ngay sau khi bam", Packet_Env.Packet_Space_Line1_Row1_button._id, 801)
U.UseWatch()
EQ("ITEM03-12f sau UseWatch ClickAction moi o Tay nai ve dung action cu", CountWrongTab2(), 0)

T = T + 5000
U.AutoEat(50, 0, 0, T, true)
U.ClickAction(shopAct, "Sub")
U.UseWatch()
EQ("ITEM03-12g hai lan muon lien nhau roi UseWatch van ve dung action ban dau", tostring(Packet_Env.Packet_Space_Line1_Row1_button._id) .. ":" .. tostring(CountWrongTab2()), "501:0")

print("TONG dat " .. OKN .. " hong " .. BADN .. " da_biet 0")

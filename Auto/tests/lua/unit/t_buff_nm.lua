-- NM-04: unit tests cho Buff Nga My (NmGate, NmWantHeal, RunNgaMyBuff, KL3DAuto.Step, Ride, FollowStep, ModVeThanh)
local U = KL3DUI
local logs = {}
local casted = {}
local skills = {}
local curAct = 0
local mounted = false
local selectedTarget = nil
local teamMembers = {}
local playerPositions = {}
local modRan = 0

GAutoAdapter.Log = function(m) table.insert(logs, tostring(m)) end

local function HasLog(utf8Sub)
    local gSub = VN(utf8Sub)
    for _, ln in ipairs(logs) do
        if string.find(ln, gSub, 1, true) or string.find(ln, utf8Sub, 1, true) then
            return true
        end
    end
    return false
end

function GetMountID() return mounted and 100 or -1 end
function KL3D_ActionState() return curAct end
function KL3D_SelectTarget(sid)
    selectedTarget = tostring(sid)
    Inc("sel_target")
    return "OK"
end

function Player:GetName() return VN("TieuLinh") end
function Player:SelectMyselfAsTarget() Inc("sel_self") end
Pet = {
    GetPet_Count = function() return 0 end,
    SetFightPetAsMainTarget = function() Inc("sel_pet") end,
}

function DataPool:GetTeamMemberCount() return table.getn(teamMembers) end
function DataPool:GetTeamMemberInfo(idx)
    local m = teamMembers[idx + 1]
    if not m then return "", 0, 100, 100, 0, 0, 0, 0, 0, 0, 0, 0, "" end
    return VN(m.name), 0, m.hp, m.mhp or 1000, 0, 0, 0, 0, 0, 0, m.dead and 1 or 0, 0, ""
end
function DataPool:IsTeamMemberInScene(idx) return true end
function DataPool:SelectAsTargetByUIIndex(idx)
    Inc("sel_member")
    G.selMemberIdx = idx
end

U.PlayerFind = function(mName)
    local low = U.GL(mName)
    for k, pos in pairs(playerPositions) do
        if U.GL(VN(k)) == low then return pos end
    end
    return nil
end

function GetActionNum(kind)
    if kind == "skill" then return table.getn(skills) end
    return 0
end

local origEnum = EnumAction
function EnumAction(i, kind)
    if kind == "skill" then
        local sk = skills[i + 1]
        if not sk then return nil end
        return {
            GetID = function() return sk.id end,
            GetDefineID = function() return sk.def end,
            GetName = function() return VN(sk.name) end,
            GetCoolDown = function() return sk.cd or 0 end,
            DoAction = function()
                table.insert(casted, sk.def)
                Inc("cast_" .. tostring(sk.def))
                if sk.onCast then sk.onCast() end
            end,
        }
    end
    return origEnum(i, kind)
end

-- Fake ToggleMount de test Ride(true) / Ride(false)
U.ToggleMount = function()
    Inc("toggle_mount")
    if G.mountFail then return false, "KHONG_THAY_NUT" end
    if G.mountInstant ~= false then
        mounted = not mounted
    end
    return true, "OK"
end

local function ResetNm(opts)
    opts = opts or {}
    Fresh()
    logs = {}
    casted = {}
    curAct = opts.act or 0
    mounted = opts.mounted or false
    selectedTarget = nil
    G.selMemberIdx = nil
    G.mountFail = nil
    G.mountInstant = true
    teamMembers = {}
    playerPositions = {}
    modRan = 0
    skills = opts.skills or {
        { id = 101, def = 407, name = "Xung Hư Dưỡng Khí", cd = 0 },
        { id = 102, def = 406, name = "Phật Quang Phổ Chiếu", cd = 0 },
        { id = 103, def = 408, name = "Khởi Tử Hồi Sinh", cd = 0 },
    }
    U._nmCastUntil = 0
    U._nm = {}
    U._nmNeedAt = 0
    U._nmLastNow = 0
    KL3DAuto._nmModAt = nil
    GAutoAdapter._ride = { castUntil = 0, castWant = false, castAt = 0, castHp = 0, lastWhy = "", failUntil = 0, fails = 0, anDonWaitUntil = 0, dmStep = 0, dmFailUntil = 0, sceneSeen = G.sc, sceneAt = NOW - 5000 }
    ModSuMon = nil
    ModQBang = nil
    ModKyNangSong = nil
    ModThuongNhan = nil
    ModAcTacAcBa = nil
    ModKyCuoc = nil
    ModTucCau = nil
    ModCheDuoc = nil
    ModTrungAc = nil
    ModChinhTuyen = nil
    ModQ12 = nil
    ModCauPhuc = nil
    ModLinhThu = nil
    ModTangBaoDo = nil
end

local function RunBuff(o)
    o = o or {}
    U.RunNgaMyBuff(
        o.selTarget ~= false,
        o.range or 25,
        o.selfOn ~= false,
        o.selfPct or 80,
        o.partyPct or 80,
        o.petOn or false,
        o.petPct or 65,
        o.pqOn or false,
        o.pqSec or 80,
        NOW,
        o.listOn or false,
        o.listCsv or "",
        o.customOn or false,
        o.customCsv or "",
        o.boc or false,
        o.revive or false,
        o.skillId or 0,
        o.dismount or false
    )
end

-- 1. Cuoi ngua (tat xuong ngua) khong ra chieu, khong ghi da buff
ResetNm({ mounted = true })
G.hp = 500
RunBuff({ dismount = false })
EQ("NM-01 cuoi ngua khong ra chieu", table.getn(casted), 0)
EQ("NM-02 cuoi ngua khong dat _nmCastUntil", U._nmCastUntil, 0)
EQ("NM-03 cuoi ngua khong ghi log da buff", HasLog("Buff Nga My:"), false)

-- 2. Act 8 khong ra chieu nhung dat _nmNeedAt
ResetNm({ act = 8 })
G.hp = 500
RunBuff()
EQ("NM-04 act 8 khong ra chieu", table.getn(casted), 0)
EQ("NM-05 act 8 dat _nmNeedAt", U._nmNeedAt == NOW, true)

-- 3. Dang chay (act == 2) thi dung chay, giu luot 900ms, luot sau act ~= 2 thi ra chieu
ResetNm({ act = 2 })
G.hp = 500
RunBuff()
EQ("NM-06 act 2 chua ra chieu ngay", table.getn(casted), 0)
EQ("NM-07 act 2 goi AutoRunToTarget tai cho", G.run, "100,100,0")
EQ("NM-08 act 2 giu luot", U.NmGate(NOW + 400), true)
NOW = NOW + 500
curAct = 0
RunBuff()
EQ("NM-09 dung chay xong ra chieu ngay", casted[1], 407)

-- 4. KL3DAuto.Step khong goi module khi giu luot, goi lai khi xong
ResetNm({ act = 0 })
ModSuMon = { Config = { Enabled = true }, Step = function() modRan = modRan + 1 return "SM_OK" end }
G.hp = 500
RunBuff()
EQ("NM-10 da ra chieu 407", casted[1], 407)
curAct = 5
NOW = NOW + 500
local st1 = KL3DAuto.Step(NOW)
EQ("NM-11 KL3DAuto.Step chan module khi giu luot", st1 .. ":" .. modRan, "NM_DANG_NIEM:0")
curAct = 0
NOW = NOW + 500
local st2 = KL3DAuto.Step(NOW)
EQ("NM-12 xong niem (seen + act~=5) module chay lai", st2 .. ":" .. modRan, "SM_OK:1")
EQ("NM-13 module chay ghi _nmModAt", KL3DAuto._nmModAt, NOW)

-- 5. Hut duoc phat hien, bo Mark nmpq/nmrevive, va 3 lan lien thi nghi 15s
ResetNm({ act = 0 })
G.hp = 500
RunBuff({ pqOn = true, pqSec = 80 })
EQ("NM-14 ra chieu P.Quang 406", casted[1], 406)
-- Qua 1000ms khong seen act 5, HP khong tang, khong cooldown -> hut
NOW = NOW + 1100
EQ("NM-15 phat hien hut -> nha luot", U.NmGate(NOW), false)
EQ("NM-16 hut P.Quang co log khong len", HasLog("không lên"), true)
EQ("NM-17 hut P.Quang bo Mark nmpq", U._last["nmpq"], nil)
-- Hut lan 2 va lan 3 -> nghi 15s
NOW = NOW + 1000
RunBuff({ pqOn = true, pqSec = 80 })
NOW = NOW + 1100
U.NmGate(NOW)
NOW = NOW + 1000
RunBuff({ pqOn = true, pqSec = 80 })
NOW = NOW + 1100
U.NmGate(NOW)
local castBeforeRest = table.getn(casted)
NOW = NOW + 1000
RunBuff({ pqOn = true, pqSec = 80 })
EQ("NM-18 hut 3 lan -> nghi 15s khong ra chieu", table.getn(casted), castBeforeRest)
NOW = NOW + 16000
RunBuff({ pqOn = true, pqSec = 80 })
EQ("NM-19 het nghi 15s -> ra chieu lai", table.getn(casted) > castBeforeRest, true)

-- 6. Ride(true) cho NmWantHeal roi tu nha sau 15s
ResetNm({ act = 8 })
G.hp = 500
RunBuff()
curAct = 0
local r1 = GAutoAdapter.Ride(true, NOW)
EQ("NM-20 Ride(true) cho khi NmWantHeal", r1, "CASTING")
-- Duy tri _nmNeedAt moi 1s trong 15s
local releasedAt = nil
for sec = 1, 17 do
    NOW = NOW + 1000
    U._nmNeedAt = NOW
    local r = GAutoAdapter.Ride(true, NOW)
    if r == "CASTING" and Cnt("toggle_mount") > 0 and not releasedAt then
        releasedAt = sec
    end
end
EQ("NM-21 Ride(true) tu nha sau 15s va goi ngua", releasedAt ~= nil and releasedAt >= 15, true)

-- 7. Co 424 thi dung 424 ke ca khi chon tay 407
ResetNm({
    act = 0,
    skills = {
        { id = 201, def = 424, name = "Thanh Tâm Phổ Thiện Chú", cd = 0 },
        { id = 202, def = 407, name = "Xung Hư Dưỡng Khí", cd = 0 },
    }
})
G.hp = 500
RunBuff({ skillId = 407 })
EQ("NM-22 chon tay 407 van uu tien 424", casted[1], 424)

-- 8. 424 dang hoi khong roi sang 407
ResetNm({
    act = 0,
    skills = {
        { id = 201, def = 424, name = "Thanh Tâm Phổ Thiện Chú", cd = 1000 },
        { id = 202, def = 407, name = "Xung Hư Dưỡng Khí", cd = 0 },
    }
})
G.hp = 500
RunBuff({ skillId = 0 })
EQ("NM-23 424 dang hoi khong roi sang 407", table.getn(casted), 0)

-- 9. Vua doi map khong ra chieu, sau 2500ms thi ra chieu
ResetNm({ act = 0 })
G.sc = 0
G.hp = 1000
RunBuff() -- ghi nhan scene 0
G.sc = 1
G.hp = 500
NOW = NOW + 1000
RunBuff()
EQ("NM-24 vua doi map khong ra chieu", table.getn(casted), 0)
NOW = NOW + 2600
RunBuff()
EQ("NM-25 sau 2500ms doi map ra chieu", casted[1], 407)

-- 10. Bo tich chon muc tieu van chon dong doi de buff dung nguoi va tra lai quai cu
ResetNm({ act = 0 })
G.hp = 1000
G.target = "9999|102|102|" .. VN("QuaiVat")
teamMembers = { { name = "BanBe", hp = 400, mhp = 1000, dead = false } }
playerPositions["BanBe"] = { x = 105, y = 100 }
RunBuff({ selTarget = false })
EQ("NM-26 bo tich chon muc tieu van chon dong doi", Cnt("sel_member"), 1)
EQ("NM-27 van ra chieu buff dong doi", casted[1], 407)
curAct = 5
NOW = NOW + 500
U.NmGate(NOW)
curAct = 0
NOW = NOW + 500
U.NmGate(NOW)
EQ("NM-28 xong chieu tra lai quai cu 9999", selectedTarget, "9999")

-- 11. P.Quang bo qua nguoi cach 8 o, buff khi cach <= 7 o
ResetNm({ act = 0 })
G.hp = 1000
teamMembers = { { name = "BanXa", hp = 400, mhp = 1000, dead = false } }
playerPositions["BanXa"] = { x = 108, y = 100 } -- dist = 8
RunBuff({ pqOn = true, pqSec = 80 })
EQ("NM-29 P.Quang bo qua dong doi cach 8 o (dung 407 thay vi 406)", casted[1], 407)

ResetNm({ act = 0 })
G.hp = 1000
teamMembers = { { name = "BanGan", hp = 400, mhp = 1000, dead = false } }
playerPositions["BanGan"] = { x = 107, y = 100 } -- dist = 7
RunBuff({ pqOn = true, pqSec = 80 })
EQ("NM-30 P.Quang tinh dong doi cach 7 o", casted[1], 406)

-- 12. Hoi sinh khong ra chieu khi cuoi (tat xuong ngua)
ResetNm({ mounted = true })
G.hp = 1000
teamMembers = { { name = "BanChet", hp = 0, mhp = 1000, dead = true } }
playerPositions["BanChet"] = { x = 101, y = 100 }
RunBuff({ revive = true, dismount = false })
EQ("NM-31 hoi sinh khong ra chieu khi cuoi", table.getn(casted), 0)

-- 13. O "Xuong ngua de buff" bat: xuong ngua roi ra chieu
ResetNm({ mounted = true })
G.hp = 500
G.mountInstant = true
RunBuff({ dismount = true })
EQ("NM-32 bat xuong ngua -> da xuong ngua", mounted, false)
EQ("NM-33 bat xuong ngua -> ra chieu 407", casted[1], 407)

-- 14. Dong ho lui -> NmGate nha luot, khong treo
ResetNm({ act = 0 })
G.hp = 500
RunBuff()
EQ("NM-34 dang giu luot truoc khi lui dong ho", U.NmGate(NOW + 200), true)
EQ("NM-35 dong ho lui -> NmGate tra false", U.NmGate(NOW - 5000), false)

-- 15. CastSkillKey, AutoLoot, FollowStep, ModVeThanh ton trong NmGate
ResetNm({ act = 0 })
G.hp = 500
RunBuff()
local okSk = U.CastSkillKey("S:407")
EQ("NM-36 CastSkillKey thoat som khi giu luot", tostring(okSk) .. ":" .. tostring(__KL3D_OUT), "false:HUT")
G.loot = true
U.AutoLoot(0, "", "", 10, NOW + 200, "", false)
EQ("NM-37 AutoLoot khong nhat khi giu luot", Cnt("pickall"), 0)
local flw = U.FollowStep("TEN", "ABC", false, false, 0, 100, 100, NOW + 200)
EQ("NM-38 FollowStep tra NM_DANG_NIEM|", flw, "NM_DANG_NIEM|")
ModVeThanh.State.active = true
ModVeThanh.State.step = "DI_THANH"
ModVeThanh.State.startedAt = NOW
local vt = ModVeThanh.Step(NOW + 200, true, false, false)
EQ("NM-39 ModVeThanh giu nguyen VT_ khi giu luot", vt, "VT_DI_THANH")

-- 16. Dang co module chay (_nmModAt <= 2000ms): khong chay theo dong doi > 14 o, hoi sinh van chay toi
ResetNm({ act = 0 })
G.hp = 1000
KL3DAuto._nmModAt = NOW
teamMembers = { { name = "BanXa16", hp = 400, mhp = 1000, dead = false } }
playerPositions["BanXa16"] = { x = 116, y = 100 }
RunBuff({ range = 25 })
EQ("NM-40 dang chay module khong duoi buff dong doi 16 o", Cnt("run"), 0)

ResetNm({ act = 0 })
G.hp = 1000
KL3DAuto._nmModAt = NOW
teamMembers = { { name = "BanChet16", hp = 0, mhp = 1000, dead = true } }
playerPositions["BanChet16"] = { x = 116, y = 100 }
RunBuff({ range = 25, revive = true })
EQ("NM-41 dang chay module nhung hoi sinh van chay toi", Cnt("run"), 1)

-- 17. Thanh Tam niem 1 s, dang bi danh nen HP khong tang: khong doc duoc trang thai giua luc niem thi khong tinh hut
local TT = { { id = 201, def = 424, name = "Thanh Tâm Phổ Thiện Chú", cd = 0 } }
ResetNm({ act = 0, skills = TT })
G.hp = 500
RunBuff()
NOW = NOW + 1440
U.NmGate(NOW)
EQ("NM-42 424 khong kip doc trang thai thi khong tinh hut", U._nm.fails or 0, 0)
ResetNm({ act = 0, skills = TT })
G.hp = 500
RunBuff()
NOW = NOW + 600
U.NmGate(NOW)
NOW = NOW + 600
U.NmGate(NOW)
EQ("NM-43 424 doc giua luc niem khong thay act 5 thi tinh hut", U._nm.fails, 1)

-- 18. Tat buff giua luc niem: chieu khac khong bi chan mai
ResetNm({ act = 5 })
curAct = 0
G.hp = 500
RunBuff()
EQ("NM-44 dang niem thi chan chieu khac", U.CastSkillKey("F:2", NOW + 200), false)
EQ("NM-45 het luot thi chieu khac chay lai", U.CastSkillKey("F:2", NOW + 6000), true)

print("TONG dat " .. OKN .. " hong " .. BADN)

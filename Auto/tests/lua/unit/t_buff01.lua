-- BUFF-01: unit tests cho SkillKind, ListSkills, ListFSlots, BuffStep
local U = KL3DUI
local casted = {}
local slotCasted = {}
local activeBuffs = {}
local curAct = 0
local mounted = false
local mainTargetSid = nil
local restoredSid = nil
local selSelfCount = 0
local skillList = {}

-- Map MO_TA_CHIEU theo id
local byId = {}
for _, s in ipairs(MO_TA_CHIEU) do
    byId[s.id] = s
end

function GetMountID() return mounted and 100 or -1 end
function KL3D_ActionState() return curAct end
function KL3D_MainTargetNpc()
    if mainTargetSid then return tostring(mainTargetSid) .. "|Quai" end
    return ""
end
function KL3D_SelectTarget(sid)
    restoredSid = tostring(sid)
    return "OK"
end
function Player:SelectMyselfAsTarget()
    selSelfCount = selSelfCount + 1
end
function MainMenuBar_Clicked(slot)
    table.insert(slotCasted, slot)
end

function GetActionNum(kind)
    if kind == "skill" then return table.getn(skillList) end
    return 0
end

local origEnum = EnumAction
function EnumAction(i, kind)
    if kind == "skill" then
        local sk = skillList[i + 1]
        if not sk then return nil end
        return {
            GetID = function() return sk.aid or (1000 + sk.id) end,
            GetDefineID = function() return sk.id end,
            GetName = function() return VN(sk.name) end,
            GetDesc = function() return sk.desc and VN(sk.desc) or "" end,
            GetOwnerXinfa = function() return sk.xf end,
            DoAction = function()
                table.insert(casted, sk.id)
                if sk.onCast then sk.onCast() end
            end,
        }
    end
    return origEnum(i, kind)
end

GAutoAdapter.BuffList = function()
    return activeBuffs
end

local function ResetBf(opts)
    opts = opts or {}
    Fresh()
    casted = {}
    slotCasted = {}
    activeBuffs = opts.buffs
    if activeBuffs == nil and not opts.nilBuffs then
        activeBuffs = { { tip = VN("Buff Khác: test"), icon = "x", left = 0 } }
    end
    curAct = opts.act or 0
    mounted = opts.mounted or false
    mainTargetSid = opts.targetSid or nil
    restoredSid = nil
    selSelfCount = 0
    skillList = opts.skills or {
        byId[412], byId[416], byId[413], byId[417], byId[422], byId[409],
        byId[442], byId[446], byId[452], byId[241],
    }
    U._bf = {}
    U._nm = { fails = 0 }
    U._nmCastUntil = 0
    U._nmNeedAt = 0
    U._nmLastNow = 0
end

-- ============================================================================
-- 1. Phan loai du 60 chieu that trong d_mo_ta_chieu.lua
-- ============================================================================
local function CheckKind(id, wantKind, wantSec, wantNeed)
    local s = byId[id]
    local k, sec, other, need = U.SkillKind(s.id, VN(s.name), VN(s.desc), s.xf)
    EQ("BF-KIND-" .. tostring(id), k, wantKind)
    if wantSec ~= nil then
        EQ("BF-SEC-" .. tostring(id), sec, wantSec)
    end
    if wantNeed ~= nil then
        EQ("BF-NEED-" .. tostring(id), U.GL(need), U.GL(VN(wantNeed)))
    end
    return k, sec, other, need
end

CheckKind(241, "BUFF", 300)
CheckKind(246, "BUFF", 300)
CheckKind(436, "BUFF", 600)
CheckKind(438, "BUFF", 480)
CheckKind(439, "BUFF", 1800)
CheckKind(452, "BUFF", 1620)
CheckKind(422, "BUFF", 1620)
CheckKind(417, "BUFF", 60, "Diệt Kiếm Thức")
CheckKind(409, "BUFF", 60)
CheckKind(413, "BUFF", 300, "Tuyệt Kiếm Thức")

local _, _, oth412 = CheckKind(412, "THE", 0)
EQ("BF-OTH-412", U.GL(oth412), U.GL(VN("Diệt Kiếm Thức")))
local _, _, oth416 = CheckKind(416, "THE", 0)
EQ("BF-OTH-416", U.GL(oth416), U.GL(VN("Tuyệt Kiếm Thức")))
local _, _, oth442 = CheckKind(442, "THE", 0)
EQ("BF-OTH-442", U.GL(oth442), U.GL(VN("Thuỷ Độn")))
local _, _, oth446 = CheckKind(446, "THE", 0)
EQ("BF-OTH-446", U.GL(oth446), U.GL(VN("Mộc Độn")))

CheckKind(406, "HOI", 0)
CheckKind(407, "HOI", 0)
CheckKind(408, "HOI", 0)

CheckKind(410, "BIDONG", 0)
CheckKind(414, "BIDONG", 0)
CheckKind(440, "BIDONG", 0)
CheckKind(444, "BIDONG", 0)

CheckKind(418, "NO", 0)
CheckKind(419, "NO", 0)
CheckKind(420, "NO", 0)
CheckKind(448, "NO", 0)
CheckKind(449, "NO", 0)
CheckKind(450, "NO", 0)

CheckKind(402, "DANH", 0)
for _, id in ipairs({ 0, 1, 2, 19, 21, 22, 34, 35, 242, 243, 244, 245, 247, 248, 249, 274 }) do CheckKind(id, "CHUNG") end
CheckKind(447, "LA", 0)
CheckKind(411, "HOI", 0)

local kEmpty = U.SkillKind(999, VN("Test"), "", 100)
EQ("BF-KIND-EMPTY", kEmpty, "LA")

-- ============================================================================
-- 2. ListSkills van giu 2 truong dau + them kind~sec~need~other; ListFSlots
-- ============================================================================
ResetBf({ skills = { byId[422], byId[412] } })
local ls = U.ListSkills()
local firstEntry = string.sub(ls, 1, (string.find(ls, "|", 1, true) or (string.len(ls) + 1)) - 1)
local flds = {}
for p in string.gfind(firstEntry .. "~", "([^~]*)~") do table.insert(flds, p) end
EQ("BF-LIST-01 id", flds[1], "422")
EQ("BF-LIST-02 ten", flds[2], VN("Tọa Hoài Bất Loạn"))
EQ("BF-LIST-03 kind", flds[3], "BUFF")
EQ("BF-LIST-04 sec", flds[4], "1620")

MainMenuBar_Env = {
    Button_Action1 = { GetActionItem = function() return 1422 end },
    Button_Action2 = { GetActionItem = function() return -1 end },
}
local fs = U.ListFSlots()
EQ("BF-FSLOT-01 F1 co ten", string.find(fs, "1~" .. VN("Tọa Hoài Bất Loạn") .. "|", 1, true) ~= nil, true)
EQ("BF-FSLOT-02 F2 trong", string.find(fs, "|2~|", 1, true) ~= nil, true)
MainMenuBar_Env = nil

-- ============================================================================
-- 3. Mat buff (2 lan kiem >= 1000ms) -> bam -> thay buff -> log
-- ============================================================================
ResetBf()
local r1 = U.BuffStep("S:241~0", NOW)
EQ("BF-MISS-01 lan 1 chua bam", table.getn(casted), 0)
NOW = NOW + 1100
local r2 = U.BuffStep("S:241~0", NOW)
EQ("BF-MISS-02 lan 2 da bam 241", casted[1], 241)
EQ("BF-MISS-03 NmGate dang chan trong 800ms", U.NmGate(NOW + 400), true)
activeBuffs = { { tip = VN("Ngoại Công Hộ Thể: tang ngoai thu"), icon = "b", left = 300 } }
NOW = NOW + 900
local r3 = U.BuffStep("S:241~0", NOW)
EQ("BF-MISS-04 xac nhan buff len va log", r3, VN("Buff: Ngoại Công Hộ Thể"))

-- ============================================================================
-- 4. Con <= 10% thoi gian -> tu buff lai
-- ============================================================================
ResetBf({ buffs = { { tip = VN("Ngoại Công Hộ Thể: tang ngoai thu"), icon = "b", left = 25 } } })
U.BuffStep("S:241~0", NOW)
EQ("BF-10PCT-01 con 25s <= 30s (10% cua 300s) -> bam ngay", casted[1], 241)

-- ============================================================================
-- 5. Hut 3 lan lien nghi 60s va log
-- ============================================================================
ResetBf()
local log3 = ""
for step = 1, 3 do
    NOW = NOW + 6000
    U.BuffStep("S:241~0", NOW)
    NOW = NOW + 1100
    U.BuffStep("S:241~0", NOW)        -- bam
    NOW = NOW + 4000                  -- het 800ms giu luot + 3000ms khong thay buff
    log3 = U.BuffStep("S:241~0", NOW)
end
EQ("BF-FAIL3-01 da thu 3 lan", table.getn(casted), 3)
EQ("BF-FAIL3-02 log hut 3 lan", log3, VN("Buff: Ngoại Công Hộ Thể không lên (3 lần)"))
NOW = NOW + 10000
U.BuffStep("S:241~0", NOW)
NOW = NOW + 1100
U.BuffStep("S:241~0", NOW)
EQ("BF-FAIL3-03 trong 60s nghi khong bam", table.getn(casted), 3)

-- ============================================================================
-- 6. Cuoi ngua -> hoan, khong bam
-- ============================================================================
ResetBf({ mounted = true })
U.BuffStep("S:241~0", NOW)
NOW = NOW + 1500
U.BuffStep("S:241~0", NOW)
EQ("BF-MOUNT-01 cuoi ngua khong bam", table.getn(casted), 0)

-- ============================================================================
-- 7. Chet -> xoa trang thai gio, khong bam
-- ============================================================================
ResetBf()
U.BuffStep("S:241~0", NOW)
EQ("BF-DEAD-01 da ghi missAt", U._bf.sk["S:241"].missAt ~= nil, true)
G.hp = 0
NOW = NOW + 1500
U.BuffStep("S:241~0", NOW)
EQ("BF-DEAD-02 chet khong bam", table.getn(casted), 0)
EQ("BF-DEAD-03 chet da xoa trang thai sk", U._bf.sk["S:241"], nil)

-- ============================================================================
-- 8. Khong doc duoc buff (nil / rong): THE khong bam, BUFF theo chu ky 90%
-- ============================================================================
ResetBf({ nilBuffs = true })
U.BuffStep("S:412~0", NOW)
NOW = NOW + 3000
U.BuffStep("S:412~0", NOW)
EQ("BF-NOREAD-01 THE khong bam khi BuffList nil", table.getn(casted), 0)

ResetBf({ buffs = {} })
U.BuffStep("S:412~0", NOW)
NOW = NOW + 3000
U.BuffStep("S:412~0", NOW)
EQ("BF-NOREAD-02 THE khong bam khi BuffList rong", table.getn(casted), 0)

U.BuffStep("S:241~0", NOW)
EQ("BF-NOREAD-03 BUFF bam lan dau khi khong doc duoc buff", casted[1], 241)
NOW = NOW + 900
local rNoRead = U.BuffStep("S:241~0", NOW)
EQ("BF-NOREAD-04 khong doc duoc buff coi nhu da ra", rNoRead, VN("Buff: Ngoại Công Hộ Thể"))
NOW = NOW + 200000
U.BuffStep("S:241~0", NOW)
EQ("BF-NOREAD-05 chua du 90% (270s) chua bam lai", table.getn(casted), 1)
NOW = NOW + 80000
U.BuffStep("S:241~0", NOW)
EQ("BF-NOREAD-06 du 90% (270s) bam lai", table.getn(casted), 2)

-- ============================================================================
-- 9. Hai the cung tich trong csv: chi dung the dung truoc, log xung dot 1 lan
-- ============================================================================
ResetBf({ buffs = { { tip = VN("Tuyệt Kiếm Thức: phong thu"), icon = "t", left = 0 } } })
local rConf1 = U.BuffStep("S:412~0|S:416~0", NOW)
EQ("BF-THE2-01 log xung dot lan 1", string.find(rConf1, VN("xung đột"), 1, true) ~= nil, true)
NOW = NOW + 3000
local rConf2 = U.BuffStep("S:412~0|S:416~0", NOW)
EQ("BF-THE2-02 chi log xung dot 1 lan", rConf2, "")
EQ("BF-THE2-03 khong bam the thu hai 416", table.getn(casted), 0)

-- ============================================================================
-- 10. Dang danh (act 7): THE cho toi da 20s ke tu luc thay mat roi moi bam
-- ============================================================================
ResetBf({ act = 7 })
U.BuffStep("S:412~0", NOW)
NOW = NOW + 3000
U.BuffStep("S:412~0", NOW)
EQ("BF-ACT7-01 dang danh 3s chua bam THE", table.getn(casted), 0)
NOW = NOW + 16000
U.BuffStep("S:412~0", NOW)
EQ("BF-ACT7-02 dang danh 19s chua bam THE", table.getn(casted), 0)
NOW = NOW + 1500
U.BuffStep("S:412~0", NOW)
EQ("BF-ACT7-03 dang danh >= 20s bam THE", casted[1], 412)
EQ("BF-ACT7-04 THE giu luot 5300ms", U.NmGate(NOW + 5000), true)

-- ============================================================================
-- 11. 413 can the Tuyet Kiem Thuc (412)
-- ============================================================================
ResetBf()
U.BuffStep("S:413~0", NOW)
EQ("BF-413-01 khong co Tuyet Kiem khong bam 413", table.getn(casted), 0)
activeBuffs = { { tip = VN("Tuyệt Kiếm Thức: phong thu"), icon = "t", left = 0 } }
NOW = NOW + 1000
U.BuffStep("S:413~0", NOW)
EQ("BF-413-02 co Tuyet Kiem bam 413", casted[1], 413)

-- ============================================================================
-- 12. Tra muc tieu cho chieu co Cu ly hieu qua (422) + NmGate khong tinh hut NM
-- ============================================================================
ResetBf({ targetSid = 5566 })
U.BuffStep("S:422~0", NOW)
NOW = NOW + 1100
U.BuffStep("S:422~0", NOW)
EQ("BF-SELF-01 chon ban than truoc khi bam 422", selSelfCount, 1)
EQ("BF-SELF-02 da bam 422", casted[1], 422)
EQ("BF-SELF-03 NmGate chan trong luc giu luot", U.NmGate(NOW + 400), true)
EQ("BF-SELF-04 phase BUFF khong tang nm.fails", U._nm.fails, 0)
NOW = NOW + 900
EQ("BF-SELF-05 het giu luot NmGate mo khoa", U.NmGate(NOW), false)
EQ("BF-SELF-06 da tra lai muc tieu cu 5566", restoredSid, "5566")
EQ("BF-SELF-07 van khong tang nm.fails", U._nm.fails, 0)

-- ============================================================================
-- 13. Phim F va chieu chua hoc
-- ============================================================================
ResetBf()
local rUnl = U.BuffStep("S:777~0", NOW)
EQ("BF-UNL-01 chua hoc chieu log 1 lan", string.find(rUnl, "777", 1, true) ~= nil, true)
NOW = NOW + 1000
EQ("BF-UNL-02 khong log lap lai", U.BuffStep("S:777~0", NOW), "")

ResetBf()
local rF = U.BuffStep("F:3~10", NOW)
EQ("BF-F-01 bam phim F3", slotCasted[1], 3)
EQ("BF-F-02 log phim F3", rF, VN("Buff: Phím F3"))

-- ============================================================================
-- 14. Review: het sach buff (sau khi chet), sap het gio ma hut, don vi thoi gian la, dang tai map
-- ============================================================================
ResetBf({ buffs = { ok = true } })
U.BuffStep("S:412~0", NOW)
NOW = NOW + 3000
U.BuffStep("S:412~0", NOW)
EQ("BF-RV-01 0 buff: 3 s chua bam the", table.getn(casted), 0)
NOW = NOW + 3500
U.BuffStep("S:412~0", NOW)
EQ("BF-RV-02 0 buff that: sau 6 s bam the", casted[1], 412)

local NC = VN("Ngoại Công Hộ Thể: tang ngoai thu")
ResetBf({ buffs = { { tip = NC, icon = "b", left = 25 } } })
for step = 1, 3 do
    U.BuffStep("S:241~0", NOW)
    NOW = NOW + 4000
    log3 = U.BuffStep("S:241~0", NOW)
    NOW = NOW + 5100
end
EQ("BF-RV-03 sap het ma khong tang gio thi tinh hut", log3, VN("Buff: Ngoại Công Hộ Thể không lên (3 lần)"))
U.BuffStep("S:241~0", NOW)
EQ("BF-RV-04 nghi 60 s, khong bam lien tuc", table.getn(casted), 3)

ResetBf({ buffs = { { tip = NC, icon = "b", left = 2 } } })
U.BuffStep("S:241~0", NOW)
activeBuffs = { { tip = NC, icon = "b", left = 5 } }
NOW = NOW + 900
EQ("BF-RV-05 thoi gian tang la da ra", U.BuffStep("S:241~0", NOW), VN("Buff: Ngoại Công Hộ Thể"))
NOW = NOW + 5000
U.BuffStep("S:241~0", NOW)
EQ("BF-RV-06 so khong phai giay thi khong bam lap", table.getn(casted), 1)

ResetBf({ skills = {} })
EQ("BF-RV-07 dang tai map khong bao chua hoc", U.BuffStep("S:241~0", NOW), "")

ResetBf()
U._nm.restUntil = NOW + 15000
U.BuffStep("S:241~0", NOW)
NOW = NOW + 1100
U.BuffStep("S:241~0", NOW)
EQ("BF-RV-08 Nga My dang nghi van giu luot buff", U.NmGate(NOW + 400), true)

print("TONG dat " .. OKN .. " hong " .. BADN .. " da_biet " .. KDN)
if BADN > 0 then error("CO_LOI") end

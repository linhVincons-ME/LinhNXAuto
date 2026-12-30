-- QB-20: Q bang Muc truong (ho tong 600009) xong thi toi thang NPC dich, du phong 17 diem, nho toa do NPC dich
local QB = ModQBang
local C = QB.Config
local function G(s) return KL3DUI.ToGame(s) end

local S = {
    missions = {},
    moveTargets = {},
    moveForce = nil,
    talkedSids = {},
    savedFiles = {},
    fileWrites = {},
    sceneSizeOverride = nil,
}

local origMoveTo = GAutoAdapter.MoveTo
local origListNpcs = KL3D_ListNpcs
local origListMobs = KL3D_ListMobs
local origTalkToNpc = Player.TalkToNpc
local origMemo = DataPool.GetPlayerMission_Memo
local origDisp = DataPool.GetPlayerMission_Display
local origVar = DataPool.GetPlayerMission_Variable
local origGetSceneSize = GetSceneSize
local origIo = io
local origDumpDir = KL3DUI.DumpDir

KL3DUI.DumpDir = "mem_qb20"

io = {
    open = function(path, mode)
        if mode == "w" then
            local buf = {}
            return {
                write = function(_, s) table.insert(buf, tostring(s)) end,
                close = function()
                    local txt = table.concat(buf)
                    S.savedFiles[path] = txt
                    table.insert(S.fileWrites, { path = path, text = txt })
                end,
            }
        elseif mode == "r" then
            local txt = S.savedFiles[path]
            if not txt then return nil end
            local lines = {}
            local pos, n = 1, string.len(txt)
            while pos <= n do
                local nl = string.find(txt, string.char(10), pos, true)
                local ln = nl and string.sub(txt, pos, nl - 1) or string.sub(txt, pos)
                table.insert(lines, ln)
                if not nl then break end
                pos = nl + 1
            end
            local idx = 0
            return {
                lines = function()
                    return function()
                        idx = idx + 1
                        return lines[idx]
                    end
                end,
                close = function() end,
            }
        end
        return nil
    end,
}

GetSceneSize = function()
    if S.sceneSizeOverride then
        return S.sceneSizeOverride.w, S.sceneSizeOverride.h
    end
    return origGetSceneSize()
end

GAutoAdapter.MoveTo = function(x, y, sc, now, tol, npc)
    table.insert(S.moveTargets, { x = x, y = y, sc = sc })
    if S.moveForce then
        return false, S.moveForce
    end
    return origMoveTo(x, y, sc, now, tol, npc)
end

KL3D_ListNpcs = function()
    local t = {}
    for _, n in ipairs(W.npcs) do
        table.insert(t, string.format("%d,%.1f,%.1f,%s;", n.sid, n.x, n.y, G(n.name)))
    end
    return table.concat(t)
end

KL3D_ListMobs = function()
    local t = {}
    for _, m in ipairs(W.mobs) do
        table.insert(t, string.format("%d,%.1f,%.1f,%d,%d,%s;", m.sid, m.x, m.y, m.hp, (m.hp == 0) and 1 or 0, G(m.name)))
    end
    return table.concat(t), "OK"
end

function Player:TalkToNpc(sid)
    table.insert(S.talkedSids, sid)
    return origTalkToNpc(self, sid)
end

function DataPool:GetPlayerMission_Memo(i)
    local m = S.missions[i + 1]
    if not m then return nil end
    return m.name, m.memo
end

function DataPool:GetPlayerMission_Display(i, col)
    local m = S.missions[i + 1]
    if not m then return -1 end
    if col == 7 then return m.id or -1 end
    return 0
end

function DataPool:GetPlayerMission_Variable(i, col)
    local m = S.missions[i + 1]
    if not m then return 0 end
    if col == 0 then return m.v0 or 0 end
    return 0
end

local function Fresh(order, keepFiles)
    QB.Reset()
    C.Enabled = true
    C.Chu = {}
    C.Order = {}
    for _, id in ipairs(order or { "PhatTrien" }) do
        C.Chu[id] = true
        table.insert(C.Order, id)
    end
    S.missions = {}
    S.moveTargets = {}
    S.moveForce = nil
    S.talkedSids = {}
    S.sceneSizeOverride = nil
    if not keepFiles then
        S.savedFiles = {}
        S.fileWrites = {}
    end
    W.log = {}
    W.clicks = {}
    W.opts = {}
    W.open = false
    W.mobs = {}
    W.npcs = {}
    W.moves = {}
    W.speed = 4
    W.fights = 0
    KL3DUI._last = {}
    if GAutoAdapter and GAutoAdapter.QuenKet then GAutoAdapter.QuenKet() end
    W.now = W.now + 2000000
end

local function Step(ms)
    Tick(ms or 1000)
    return QB.Step(W.now)
end

local function LastMove()
    local n = table.getn(S.moveTargets)
    return n > 0 and S.moveTargets[n] or nil
end

local function NoBad(s)
    return not string.find(s, "DUNG", 1, true)
       and not string.find(s, "KET_", 1, true)
end

local MEMO_HT = G("Hộ tống #RTiểu Mã#W đến gần Dương Oanh Oanh")

-- ===== 1. Xong Q o (96,96), map 128x128: dich dau (21,103); chay 60s (co nhich) dich van (21,103) =====
Fresh({ "PhatTrien" })
Goto(800, "Mục trường", 96, 96, 128)
W.speed = 1
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
local r1_0 = Step(1000)
local m1_0 = LastMove()
local allToDich = (m1_0 ~= nil and m1_0.x == 21 and m1_0.y == 103)
local noBad1 = NoBad(r1_0)
for _ = 1, 60 do
    local r = Step(1000)
    local m = LastMove()
    if not NoBad(r) then noBad1 = false end
    if not m or m.x ~= 21 or m.y ~= 103 then allToDich = false end
end
T("1 Xong Q o (96,96) map 128x128: dich dau (21,103), chay 60s van (21,103)",
    r1_0 == "QB_PhatTrien_PB_HT_TOI_DICH" and allToDich and noBad1,
    "r0=" .. tostring(r1_0) .. " m0=" .. tostring(m1_0 and m1_0.x) .. "," .. tostring(m1_0 and m1_0.y))

-- ===== 2. NPC dich xuat hien giua duong: re toi va bam noi chuyen dung sid =====
Fresh({ "PhatTrien" })
Goto(800, "Mục trường", 96, 96, 128)
W.speed = 4
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
Step(1000) -- bat dau di (21,103)
W.npcs = { { sid = 5551, x = 80, y = 97, name = "Dương Oanh Oanh" } }
local r2_go = Step(1000)
local m2_go = LastMove()
local r2_talk = ""
for _ = 1, 10 do
    r2_talk = Step(1000)
    if table.getn(S.talkedSids) > 0 then break end
end
T("2 NPC dich xuat hien giua duong: re toi va bam noi chuyen dung sid",
    r2_go == "QB_PhatTrien_PB_HT_DI_DICH"
    and m2_go and m2_go.x == 80 and m2_go.y == 97
    and S.talkedSids[1] == 5551 and r2_talk == "QB_PhatTrien_PB_HT_NOI_DICH",
    "rGo=" .. tostring(r2_go) .. " rTalk=" .. tostring(r2_talk) .. " sid=" .. tostring(S.talkedSids[1]))

-- ===== 3. Nap lai giua pho ban (Reset + xoa he so da hoc) voi map 128x128: dich van (21,103) =====
Fresh({ "PhatTrien" })
Goto(800, "Mục trường", 96, 96, 128)
if KL3DUI.ClearSceneScaleLearned then KL3DUI.ClearSceneScaleLearned(800) end
if KL3DUI.SCENE_SCALE then KL3DUI.SCENE_SCALE[800] = nil end
if KL3DUI._scaleLocked then KL3DUI._scaleLocked[800] = nil end
QB.Reset()
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
local r3 = Step(1000)
local m3 = LastMove()
local sc3 = KL3DUI.SceneScale(800)
T("3 Nap lai giua pho ban (Reset + xoa he so) map 128x128: dich van (21,103)",
    r3 == "QB_PhatTrien_PB_HT_TOI_DICH"
    and m3 and m3.x == 21 and m3.y == 103
    and sc3 == 2.5,
    "r3=" .. tostring(r3) .. " sc=" .. tostring(sc3) .. " m=" .. tostring(m3 and m3.x) .. "," .. tostring(m3 and m3.y))

-- ===== 4. GetSceneSize tra -1: cho, khong ra lenh chay; doc duoc roi thi di (21,103) =====
Fresh({ "PhatTrien" })
Goto(801, "Mục trường", 96, 96, 128)
if KL3DUI.ClearSceneScaleLearned then KL3DUI.ClearSceneScaleLearned(801) end
S.sceneSizeOverride = { w = -1, h = -1 }
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
local r4a = Step(500)
local r4b = Step(500)
local movesWhileWait = table.getn(S.moveTargets)
S.sceneSizeOverride = nil
local r4c = Step(1000)
local m4c = LastMove()
T("4 GetSceneSize tra -1: cho, khong ra lenh chay; doc duoc roi thi di (21,103)",
    r4a == "QB_PhatTrien_PB_HT_CHO_DOC_MAP"
    and r4b == "QB_PhatTrien_PB_HT_CHO_DOC_MAP"
    and movesWhileWait == 0
    and r4c == "QB_PhatTrien_PB_HT_TOI_DICH"
    and m4c and m4c.x == 21 and m4c.y == 103,
    "r4a=" .. tostring(r4a) .. " moves=" .. tostring(movesWhileWait) .. " r4c=" .. tostring(r4c))

-- ===== 5. Khong co NPC: sau (21,103) di du 17 diem dung thu tu, 2 vong roi CHO_THU_LAI, het cho tim lai tu (21,103) =====
Fresh({ "PhatTrien" })
Goto(802, "Mục trường", 90, 90, 128)
W.speed = 30
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
local r5 = ""
local sawDung5 = false
local seqDuong = {}
local lastDuongKey = ""
for _ = 1, 250 do
    r5 = Step(1000)
    if string.find(r5, "QB_DUNG", 1, true) then sawDung5 = true end
    local _, _, idxS = string.find(r5, "PB_HT_DUONG_(%d+)$")
    if idxS then
        local m = LastMove()
        local k = idxS .. ":" .. tostring(m and m.x) .. "," .. tostring(m and m.y)
        if k ~= lastDuongKey then
            lastDuongKey = k
            table.insert(seqDuong, { i = tonumber(idxS), x = m and m.x, y = m and m.y })
        end
    end
    if string.sub(r5, 1, 15) == "QB_CHO_THU_LAI_" then break end
end
-- Kiem tra vong 2 di du 1..17 dung thu tu toa do trong MUC_TRUONG.duong + diem 18 = (21,103)
-- Vong 1 bat dau tu diem 17 (vi dang dung o (21,103) gan diem 17 (21,94)), roi 18; vong 2 di 1..17 roi 18
local duongRef = QB.MUC_TRUONG.duong
local v2Start = nil
for j = 1, table.getn(seqDuong) do
    if seqDuong[j].i == 1 then v2Start = j break end
end
local ok17 = (v2Start ~= nil)
if ok17 then
    for k = 1, 17 do
        local e = seqDuong[v2Start + k - 1]
        if not e or e.i ~= k or e.x ~= duongRef[k].x or e.y ~= duongRef[k].y then
            ok17 = false
            break
        end
    end
    local e18 = seqDuong[v2Start + 17]
    if not e18 or e18.i ~= 18 or e18.x ~= 21 or e18.y ~= 103 then
        ok17 = false
    end
end
-- Het cho 60s -> tim lai tu (21,103)
W.x, W.y, W.tx, W.ty = 80, 80, nil, nil
S.moveTargets = {}
local r5After = ""
for _ = 1, 15 do
    r5After = Step(5000)
    if string.sub(r5After, 1, 15) ~= "QB_CHO_THU_LAI_" then break end
end
local m5After = LastMove()
T("5 Khong co NPC: di du 17 diem + (21,103) 2 vong -> CHO_THU_LAI, khong DUNG, het cho tim lai tu (21,103)",
    not sawDung5 and ok17
    and string.sub(r5, 1, 15) == "QB_CHO_THU_LAI_"
    and r5After == "QB_PhatTrien_PB_HT_TOI_DICH"
    and m5After and m5After.x == 21 and m5After.y == 103,
    "r5=" .. tostring(r5) .. " ok17=" .. tostring(ok17) .. " seqN=" .. tostring(table.getn(seqDuong)) .. " after=" .. tostring(r5After))

-- ===== 6. Dung im han: 3 lan 10s moi bo dich; duoi 30s chua bo =====
Fresh({ "PhatTrien" })
Goto(803, "Mục trường", 96, 96, 128)
W.speed = 0
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
local r6_0 = Step(1000) -- t=0 khoi tao moc
local stillBefore30 = true
for _ = 1, 29 do
    local r = Step(1000)
    if r ~= "QB_PhatTrien_PB_HT_TOI_DICH" then stillBefore30 = false end
end
local r6_30 = Step(1000) -- du 30s (3 lan 10s) -> bo dich thang, sang giai doan duong
T("6 Dung im han: duoi 30s chua bo, du 3 lan 10s moi bo dich",
    r6_0 == "QB_PhatTrien_PB_HT_TOI_DICH"
    and stillBefore30
    and string.find(r6_30, "PB_HT_DUONG_", 1, true) ~= nil,
    "stillBefore30=" .. tostring(stillBefore30) .. " r6_30=" .. tostring(r6_30))

-- ===== 7. Nho toa do moi: NPC o (40,60) thi ghi file; lan sau dich dau (40,60), khong co thi toi (21,103) =====
Fresh({ "PhatTrien" })
Goto(804, "Mục trường", 42, 60, 128)
W.npcs = { { sid = 6001, x = 40, y = 60, name = "Dương Oanh Oanh" } }
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
Step(1000)
local fileTxt7 = S.savedFiles["mem_qb20/kl3d_npc_dich.txt"] or ""
local savedOk7 = string.find(fileTxt7, "600009:128x128=40,60", 1, true) ~= nil
-- Lan sau (giu file, Reset): khong co NPC -> dich dau la (40,60), toi noi cho 5s roi toi (21,103)
Fresh({ "PhatTrien" }, true)
Goto(805, "Mục trường", 80, 80, 128)
W.speed = 30
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
Step(1000)
local first7 = LastMove()
local sawSecond7 = false
for _ = 1, 20 do
    Step(1000)
    local m = LastMove()
    if m and m.x == 21 and m.y == 103 then
        sawSecond7 = true
        break
    end
end
T("7 Nho toa do moi (40,60) ra file; lan sau dich dau (40,60), khong co thi toi (21,103)",
    savedOk7 and first7 and first7.x == 40 and first7.y == 60 and sawSecond7,
    "saved=" .. tostring(fileTxt7) .. " first=" .. tostring(first7 and first7.x) .. "," .. tostring(first7 and first7.y) .. " second=" .. tostring(sawSecond7))

-- ===== 8. File hong / toa do ngoai map: bo qua, di (21,103) =====
Fresh({ "PhatTrien" })
S.savedFiles["mem_qb20/kl3d_npc_dich.txt"] = "dong_rac_khong_dau_bang" .. string.char(10)
    .. "600009:128x128=999,200" .. string.char(10)
    .. "600009:128x128=abc,def" .. string.char(10)
Goto(806, "Mục trường", 96, 96, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
local r8 = Step(1000)
local m8 = LastMove()
T("8 File hong / toa do ngoai map: bo qua, di (21,103)",
    r8 == "QB_PhatTrien_PB_HT_TOI_DICH" and m8 and m8.x == 21 and m8.y == 103,
    "r8=" .. tostring(r8) .. " m8=" .. tostring(m8 and m8.x) .. "," .. tostring(m8 and m8.y))

-- ===== 9. Tim thu: dung 17 diem, diem ket sang diem ke =====
Fresh({ "PhatTrien" })
Goto(807, "Mục trường", 90, 90, 128)
W.speed = 0
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
local r9a = Step(1000) -- gan diem 1 (90,90) -> toi diem 1 -> sang diem 2 (88,85)
local pt9a = LastMove()
S.moveForce = "KET_CUNG"
Step(1000)
Step(1000) -- ket 2 lan o diem 2 -> sang diem 3 (96,84)
S.moveForce = nil
local r9b = Step(1000)
local pt9b = LastMove()
T("9 Tim thu map 128x128 dung 17 diem, diem ket 2 lan sang diem ke",
    r9a == "QB_PhatTrien_PB_PB_HT_TIM_THU"
    and r9b == "QB_PhatTrien_PB_PB_HT_TIM_THU"
    and pt9a and pt9a.x == 88 and pt9a.y == 85
    and pt9b and pt9b.x == 96 and pt9b.y == 84,
    "pt9a=" .. tostring(pt9a and pt9a.x) .. "," .. tostring(pt9a and pt9a.y)
    .. " pt9b=" .. tostring(pt9b and pt9b.x) .. "," .. tostring(pt9b and pt9b.y))

-- ===== 10. Khong doi: ho tong map 64x64 van 5 diem cu (qua 90s van PB_HT_TIM_DICH); pho ban khac khong goi duong moi =====
Fresh({ "PhatTrien" })
Goto(808, "Thị tập", 20, 20, 64)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
local r10a = ""
local ok10a = true
for _ = 1, 12 do
    r10a = Step(10000) -- 120s > 90s
    if r10a ~= "QB_PhatTrien_PB_HT_TIM_DICH" then ok10a = false end
end
local m10a = LastMove()
local isOld5Pt = false
for _, pt in ipairs(QB.PB_POINT.KhuyechTruong.pts) do
    if m10a and m10a.x == pt.x and m10a.y == pt.y then isOld5Pt = true break end
end
T("10a Ho tong map 64x64 van 5 diem cu, qua 90s van PB_HT_TIM_DICH",
    ok10a and isOld5Pt,
    "r10a=" .. tostring(r10a) .. " m10a=" .. tostring(m10a and m10a.x) .. "," .. tostring(m10a and m10a.y))

Fresh({ "XayDung" })
Goto(809, "Công địa", 30, 30, 128)
S.missions = { { id = 600039, name = G("Xây Dựng"), memo = G("Diệt ác đồ"), v0 = 1 } }
local r10b = Step(1000)
T("10b Pho ban khong phai ho tong (du 128x128) khong goi duong moi",
    r10b == "QB_XayDung_PB_CHO_GAME_DUA_RA" and (not QB.State.pb or QB.State.pb.mtTim == nil),
    "r10b=" .. tostring(r10b))

-- ===== 11. Ket ma cu moi 6s niem ngua 1,5s (castUntil), nhan vat khong nhich: van bo (21,103) trong 60s =====
Fresh({ "PhatTrien" })
Goto(810, "Mục trường", 96, 96, 128)
W.speed = 0
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
local r11 = Step(500)
local bo11At = nil
local elapsed11 = 0
for i = 1, 120 do
    elapsed11 = i * 500
    if math.mod(elapsed11, 6000) == 0 then
        GAutoAdapter._ride.castUntil = W.now + 500 + 1500
    end
    r11 = Step(500)
    if string.find(r11, "PB_HT_DUONG_", 1, true) then
        bo11At = elapsed11
        break
    end
end
GAutoAdapter._ride.castUntil = 0
T("11 Ket ma cu moi 6s niem ngua 1,5s: van bo (21,103) trong 60s",
    bo11At ~= nil and bo11At <= 60000 and string.find(r11, "PB_HT_DUONG_", 1, true) ~= nil,
    "bo11At=" .. tostring(bo11At) .. " r11=" .. tostring(r11))

-- ===== 12. Ket ma nhan vat dao dong lech 6 o roi ve cho cu (dung yen 11s giua cac lan): van bo (21,103) sau 3 lan, trong 60s =====
Fresh({ "PhatTrien" })
Goto(811, "Mục trường", 96, 96, 128)
W.speed = 0
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
local r12 = Step(1000)
local bo12At = nil
local elapsed12 = 0
for step12 = 1, 60 do
    if step12 == 12 then
        W.x, W.y = 90, 96
    elseif step12 == 23 then
        W.x, W.y = 96, 96
    end
    elapsed12 = step12 * 1000
    r12 = Step(1000)
    if string.find(r12, "PB_HT_DUONG_", 1, true) then
        bo12At = elapsed12
        break
    end
end
T("12 Ket ma dao dong lech 6 o roi ve cho cu (dung yen 11s): van bo (21,103) trong 60s",
    bo12At ~= nil and bo12At <= 60000 and string.find(r12, "PB_HT_DUONG_", 1, true) ~= nil,
    "bo12At=" .. tostring(bo12At) .. " r12=" .. tostring(r12))

-- ===== 13. Dang ket 2 lan thi roi di 15 o: ketN ve 0, khong bo dich oan =====
Fresh({ "PhatTrien" })
Goto(812, "Mục trường", 96, 96, 128)
W.speed = 0
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
Step(1000)
for _ = 1, 20 do Step(1000) end -- ket 2 lan (ketN == 2)
local ketBefore13 = QB.State.pb and QB.State.pb.mtTim and QB.State.pb.mtTim.ketN
W.x, W.y = 81, 96 -- roi di 15 o
local r13a = Step(1000)
local ketAfterMove13 = QB.State.pb and QB.State.pb.mtTim and QB.State.pb.mtTim.ketN
local r13b = ""
for _ = 1, 11 do r13b = Step(1000) end -- dung yen them 11s -> ketN chi thanh 1, khong bo dich
local ketAfterWait13 = QB.State.pb and QB.State.pb.mtTim and QB.State.pb.mtTim.ketN
T("13 Dang ket 2 lan thi roi di 15 o: ketN ve 0, khong bo dich oan",
    ketBefore13 == 2 and ketAfterMove13 == 0 and ketAfterWait13 == 1
    and r13a == "QB_PhatTrien_PB_HT_TOI_DICH" and r13b == "QB_PhatTrien_PB_HT_TOI_DICH",
    "before=" .. tostring(ketBefore13) .. " afterMove=" .. tostring(ketAfterMove13)
    .. " afterWait=" .. tostring(ketAfterWait13) .. " r13b=" .. tostring(r13b))

-- ===== 14. Ket ma cu dung 9s lai lech 6 o trong 1s roi ve cho cu, lap lai: van bo (21,103) trong 40s =====
Fresh({ "PhatTrien" })
Goto(813, "Mục trường", 96, 96, 128)
W.speed = 0
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
local r14 = Step(1000)
local bo14At = nil
local elapsed14 = 0
for step14 = 1, 40 do
    if math.mod(step14, 10) == 9 then
        W.x, W.y = 90, 96
    else
        W.x, W.y = 96, 96
    end
    elapsed14 = step14 * 1000
    r14 = Step(1000)
    if string.find(r14, "PB_HT_DUONG_", 1, true) then
        bo14At = elapsed14
        break
    end
end
T("14 Ket ma cu dung 9s lech 6 o 1s roi ve cho cu: van bo (21,103) trong 40s",
    bo14At ~= nil and bo14At <= 40000 and string.find(r14, "PB_HT_DUONG_", 1, true) ~= nil,
    "bo14At=" .. tostring(bo14At) .. " r14=" .. tostring(r14))

-- Khoi phuc ham goc
GAutoAdapter.MoveTo = origMoveTo
KL3D_ListNpcs = origListNpcs
KL3D_ListMobs = origListMobs
Player.TalkToNpc = origTalkToNpc
DataPool.GetPlayerMission_Memo = origMemo
DataPool.GetPlayerMission_Display = origDisp
DataPool.GetPlayerMission_Variable = origVar
GetSceneSize = origGetSceneSize
io = origIo
KL3DUI.DumpDir = origDumpDir

print("TONG dat " .. OKN .. " hong " .. BADN)

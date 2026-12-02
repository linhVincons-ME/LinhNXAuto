-- ============================================================================
-- Ưu tiên 2: Kỹ năng sống (GAuto & GAutoFree: KHAIKHOANG_HAIDUOC & TRONGTROT)
-- 1. Khai khoáng / Hái dược:
--    - Tuần tra các điểm trong bảng KhoangDuoc (TLBB.db) của bản đồ đã chọn.
--    - Tự chạy liên bản đồ bằng GAutoAdapter.GoToMap nếu khác map.
--    - Hỗ trợ Đứng im (chỉ đứng tại điểm gần nhất) và Reset vòng tuần tra.
--    - Tại mỗi điểm, tự động nhặt bọc (PickAllItem) và giữ khoảng thời gian DwellMs.
-- 2. Trồng trọt (theo cơ chế 2 NPC Người Rơm của GAuto/GAutoFree):
--    - Chọn bản đồ trồng trọt, loại cây (20 giống trong GAutoSpecs.TrongTrot),
--      chế độ Sớm / Muộn, Thu hoạch khi chín, và 2 NPC Người Rơm (Tên, X, Y).
--    - Tự chạy tới NPC 1 / NPC 2, mở hội thoại, chọn đúng giống cây (theo tên
--      hoặc chỉ số som/muon trong GAutoSpecs.TrongTrot), xác nhận và đếm giờ chín.
--    - Khi bật Thu hoạch: đến giờ chín tự quay lại NPC thu hoạch rồi trồng lại.
-- ============================================================================
ModKyNangSong = ModKyNangSong or {}
ModKyNangSong.Config = ModKyNangSong.Config or {}
local C = ModKyNangSong.Config
if C.Enabled == nil then C.Enabled = false end
if C.KhaiKhoang == nil then C.KhaiKhoang = false end
if C.HaiDuoc == nil then C.HaiDuoc = false end
if C.TrongTrot == nil then C.TrongTrot = false end
C.Mode        = C.Mode or "KHAI_KHOANG" -- tương thích ngược
C.MapId       = C.MapId or -1           -- -1 = bản đồ hiện tại
C.DungIm      = C.DungIm or false
C.DwellMs     = C.DwellMs or 8000

-- Cấu hình Trồng trọt
C.TTMapId     = C.TTMapId or -1
C.TTPlantName = C.TTPlantName or "Lúa mì"
if C.TTEarly == nil then C.TTEarly = true end
if C.TTHarvest == nil then C.TTHarvest = true end
C.TTGrowSec   = C.TTGrowSec or 0        -- 0 = tự tính (Sớm 310s, Muộn 4210s)
C.TTNpc1Name  = C.TTNpc1Name or ""
C.TTNpc1X     = C.TTNpc1X or 0
C.TTNpc1Y     = C.TTNpc1Y or 0
C.TTNpc2Name  = C.TTNpc2Name or ""
C.TTNpc2X     = C.TTNpc2X or 0
C.TTNpc2Y     = C.TTNpc2Y or 0

ModKyNangSong._evLogged = false
ModKyNangSong._evLog = nil
ModKyNangSong.Patrol = ModKyNangSong.Patrol or GAutoAdapter.Patrol.New("KNS")
ModKyNangSong.TTState = ModKyNangSong.TTState or {
    slots = {
        { status = "EMPTY", plantedAt = 0, ripeAt = 0 },
        { status = "EMPTY", plantedAt = 0, ripeAt = 0 },
    },
    activeIdx = 1,
    last = {},
}

local function U() return KL3DUI end
local function K(list) return (KL3DUI and KL3DUI.K) and KL3DUI.K(list) or list end
local function GL(s) return (KL3DUI and KL3DUI.GL) and KL3DUI.GL(s) or string.lower(s or "") end

local function Every(key, nowMs, ms)
    local last = ModKyNangSong.TTState.last
    local t = last[key]
    if t == nil or nowMs < t or (nowMs - t) >= ms then
        last[key] = nowMs
        return true
    end
    return false
end

function ModKyNangSong.ResetKhoangDuoc()
    ModKyNangSong.Patrol = GAutoAdapter.Patrol.New("KNS")
    ModKyNangSong._fixed = nil
end

function ModKyNangSong.ResetTrongTrot()
    ModKyNangSong.TTState.slots = {
        { status = "EMPTY", plantedAt = 0, ripeAt = 0 },
        { status = "EMPTY", plantedAt = 0, ripeAt = 0 },
    }
    ModKyNangSong.TTState.activeIdx = 1
    ModKyNangSong.TTState.last = {}
end

--- Lấy thông tin NPC đang chọn (hoặc tọa độ hiện tại nếu chưa chọn NPC) cho nút Lấy NPC 1/2
function ModKyNangSong.GetTargetNpcInfo()
    local name = ""
    local fnSel = U() and U().Fn("GetCurrentSelectName")
    if fnSel then pcall(function() name = tostring(fnSel() or "") end) end
    if name == "" then
        local fnDlg = U() and U().Fn("GetDialogNpcName")
        if fnDlg then pcall(function() name = tostring(fnDlg() or "") end) end
    end
    local x, y = 0, 0
    if U() and U().GetPos then x, y = U().GetPos() end
    local scene = U() and U().GetScene() or -1
    __KL3D_OUT = string.format("%s|%d|%d|%d", name, math.floor(x + 0.5), math.floor(y + 0.5), scene)
    return __KL3D_OUT
end

-- ---------------------------------------------------------------------------
-- 1. Khai khoáng & Hái dược
-- ---------------------------------------------------------------------------
local function PointsForMap(mapId)
    local out = {}
    if not GAutoSpecs or not GAutoSpecs.KhoangDuoc then return out end
    for _, p in ipairs(GAutoSpecs.KhoangDuoc) do
        if p.map == mapId then table.insert(out, p) end
    end
    return out
end

local function GatherAtPoint(nowMs)
    if type(PickAllItem) == "function" then pcall(PickAllItem) end
    -- Nếu nhân vật đang đứng cạnh điểm tài nguyên, thử kích hoạt tương tác nhẹ
    if Every("kns_gather", nowMs, 2500) then
        if type(DoConfirm) == "function" then pcall(DoConfirm) end
    end
end

local function StepKhoangDuoc(nowMs)
    local map = C.MapId
    if not map or map < 0 then map = (U() and U().GetScene()) or -1 end
    local curScene = (U() and U().GetScene()) or -1

    local pts = PointsForMap(map)
    if table.getn(pts) == 0 then return "KNS_MAP_KHONG_CO_DIEM" end

    -- GAutoFree (DiTimBauVat): khi đổi bản đồ thì lập lại vòng tuần tra và bắt đầu
    -- từ một điểm ngẫu nhiên (riêng Thái Hồ - map 4 bắt đầu ở điểm thứ 8).
    local pt = ModKyNangSong.Patrol
    if pt.kdMap ~= map then
        pt = GAutoAdapter.Patrol.New("KNS")
        pt.kdMap = map
        local n = table.getn(pts)
        if map == 4 and n >= 8 then
            pt.idx = 8
        elseif n > 1 then
            pt.idx = math.random(1, n)
        end
        ModKyNangSong.Patrol = pt
        ModKyNangSong._fixed = nil
    end

    if curScene ~= map and map >= 0 then
        local ok, st = GAutoAdapter.GoToMap(map, nowMs)
        return "KNS_CHUYEN_MAP_" .. tostring(st)
    end

    if C.DungIm then
        if not ModKyNangSong._fixed or ModKyNangSong._fixed.map ~= map then
            local x, y = U().GetPos()
            local best, bd = pts[1], 1e9
            for _, p in ipairs(pts) do
                local d = U().Dist(x, y, p.x, p.y)
                if d < bd then best, bd = p, d end
            end
            ModKyNangSong._fixed = best
        end
        pts = { ModKyNangSong._fixed }
    end

    local s = GAutoAdapter.Patrol.Step(ModKyNangSong.Patrol, pts, C.DungIm and 1e9 or C.DwellMs, nowMs,
        function() GatherAtPoint(nowMs) end)
    return "KNS_" .. s
end

-- ---------------------------------------------------------------------------
-- 2. Trồng trọt (2 NPC Người Rơm)
-- ---------------------------------------------------------------------------
-- Lưu ý: chuỗi từ C# (ExecuteLua) đã được mã hóa VISCII sẵn, KHÔNG gọi ToGame() lần nữa.
local function FindCropSpec(plantName)
    if not GAutoSpecs or not GAutoSpecs.TrongTrot then return nil end
    local target = GL(plantName)
    if target == "" then return nil end
    -- Ưu tiên trùng tên tuyệt đối (GAutoFree so DisplayName ==), sau đó mới so gần đúng.
    local fuzzy = nil
    for _, sp in ipairs(GAutoSpecs.TrongTrot) do
        local sn = GL(U().ToGame and U().ToGame(sp.name) or sp.name)
        if sn == target then return sp end
        if fuzzy == nil and (string.find(sn, target, 1, true) or string.find(target, sn, 1, true)) then
            fuzzy = sp
        end
    end
    return fuzzy
end

local function DialogCount()
    local n = 0
    local f = U() and U().Fn("GetNPCEventList_Num")
    if f then pcall(function() n = tonumber(f()) or 0 end) end
    return n
end

local function OpenNpcDialog(npcName)
    if DialogCount() > 0 then return true end
    -- Không truyền GetCurrentSelect() vào TalkToNpc(id) vì đó là Client ID,
    -- truyền nhầm làm server báo x713550_OnDefaultEvent Got Error.
    -- Dùng SetAutoRunTargetNPCName(tên_NPC) để game tự mở đúng Server ID của NPC.
    if npcName and npcName ~= "" and type(SetAutoRunTargetNPCName) == "function" then
        pcall(SetAutoRunTargetNPCName, npcName)
        return false
    end
    -- Không gọi TalkToNpc() thiếu tham số: hàm C++ của game có thể văng lỗi vượt qua pcall.
    -- Chưa có tên NPC thì StepTrongTrot nhắc người dùng bấm "Lấy 1 / Lấy 2" khi đang chọn Người Rơm.
    return false
end

local function ClickDialogOption(idx, scriptId, optVal)
    if type(QuestFrameOptionClicked) == "function" then
        if pcall(QuestFrameOptionClicked, idx, tonumber(scriptId) or 0, tonumber(optVal) or 0) then
            return true
        end
        if pcall(QuestFrameOptionClicked, idx) then
            return true
        end
    end
    if type(QuestOption_Clicked) == "function" then
        local arg = string.format("%d#%d,%d", idx, tonumber(scriptId) or 0, tonumber(optVal) or 0)
        if pcall(QuestOption_Clicked, arg) then return true end
    end
    return false
end

local KEY_HARVEST = { "thu hoạch", "thu hoach", "hái", "nhận nông sản" }
local KEY_PLANT   = { "trồng", "trong", "gieo" }
local KEY_PLANTED = { "bắt đầu trồng", "bat dau trong", "đã được trồng", "da duoc trong", "một lúc nữa", "mot luc nua" }

local function CloseNpcDialog()
    if type(CloseMissionFrame) == "function" then pcall(CloseMissionFrame) end
end

local function ChoosePlantOption(spec, isEarly)
    local n = DialogCount()
    local item = U() and U().Fn("GetNPCEventList_Item")
    if n <= 0 or not item then return false, false end

    local plantKey = spec and GL(U().ToGame(spec.name)) or ""
    local optNum = spec and (isEarly and spec.som or spec.muon) or nil
    local earlyKey = K(isEarly and { "sớm", "som", "5 phút" } or { "muộn", "muon", "70 phút" })

    -- GAutoFree (TrongTrotAction): TalkNPC(script 714xxx, 254 = Sớm / 255 = Muộn) rồi
    -- TalkNPC(script 714xxx, SomIndex / MuonIndex của giống cây).
    local subVal = isEarly and 254 or 255
    local byName, byOpt, byPlantVerb, bySub = nil, nil, nil, nil
    local idOpts = {}
    local evSig = ""
    local alreadyPlanted = false
    local plantedKeys = K(KEY_PLANTED)
    for i = 0, n - 1 do
        local r = { pcall(item, i) }
        if r[1] then
            local kind = tostring(r[2] or "")
            local icon = tonumber(r[3]) or i
            local scriptId = tonumber(r[4]) or 0
            local optVal = tonumber(r[5]) or 0
            local text = ""
            for j = 2, table.getn(r) do
                if type(r[j]) == "string" and string.len(r[j]) > string.len(text) then text = r[j] end
            end
            evSig = evSig .. string.format("[Ev%d:%s|%s|%d|%d|%s] ", i, kind, tostring(r[3]), scriptId, optVal, text)
            if kind == "id" then
                table.insert(idOpts, { i, scriptId, optVal, text })
            end
            local lt = GL(text)
            if kind == "text" and U().MatchAny(lt, plantedKeys) then
                alreadyPlanted = true
            end
            if plantKey ~= "" and string.find(lt, plantKey, 1, true) then
                if U().MatchAny(lt, earlyKey) then return ClickDialogOption(i, scriptId, optVal), true end
                if byName == nil then byName = { i, scriptId, optVal } end
            end
            local farmScript = (scriptId == 0) or (scriptId >= 714000 and scriptId < 715000)
            if optNum ~= nil and optVal == optNum and farmScript and byOpt == nil then byOpt = { i, scriptId, optVal } end
            if optVal == subVal and farmScript and bySub == nil then bySub = { i, scriptId, optVal } end
            if byPlantVerb == nil and U().MatchAny(lt, K(KEY_PLANT)) then byPlantVerb = { i, scriptId, optVal } end
        end
    end
    if evSig ~= "" and evSig ~= ModKyNangSong._lastEvSig then
        ModKyNangSong._lastEvSig = evSig
        local qk = {}
        if type(Quest_Env) == "table" and io and io.open and string.dump then
            pcall(function()
                for k, v in pairs(Quest_Env) do
                    if type(k) == "string" and type(v) == "function" then
                        table.insert(qk, k)
                        if string.find(k, "Update", 1, true) or string.find(k, "Event", 1, true) or string.find(k, "Click", 1, true) then
                            local ok, code = pcall(string.dump, v)
                            if ok and code then
                                local fh = io.open("E:\\TLBB\\KiemLong\\Auto_free_mk_123456\\Auto\\bin\\kl3d_dump_QE_" .. k .. ".luac", "wb")
                                if fh then fh:write(code) fh:close() end
                            end
                        end
                    end
                end
            end)
        end
        ModKyNangSong._evLog = evSig .. " | QE_Fns={" .. table.concat(qk, ",") .. "}"
    end
    if alreadyPlanted and table.getn(idOpts) == 0 then
        CloseNpcDialog()
        return true, true
    end
    local pick = byName or byOpt
    if pick then return ClickDialogOption(pick[1], pick[2], pick[3]), true end
    -- Menu cấp 1 (Sớm 254 / Muộn 255): bấm xong chưa phải là đã gieo.
    if bySub then return ClickDialogOption(bySub[1], bySub[2], bySub[3]), false end
    if byPlantVerb then return ClickDialogOption(byPlantVerb[1], byPlantVerb[2], byPlantVerb[3]), true end

    -- Menu cấp 1 của Đạo Thảo Nhân (ví dụ #{ZZ_081104_1..4} với optVal 254=Sớm, 255=Muộn):
    -- Bấm chọn Sớm (mục 1) hoặc Muộn (mục 2).
    if table.getn(idOpts) >= 2 then
        local sub = isEarly and idOpts[1] or idOpts[2]
        return ClickDialogOption(sub[1], sub[2], sub[3]), false
    elseif table.getn(idOpts) == 1 then
        local sub = idOpts[1]
        return ClickDialogOption(sub[1], sub[2], sub[3]), false
    end
    return false, false
end

local function ChooseHarvestOption()
    local n = DialogCount()
    local item = U() and U().Fn("GetNPCEventList_Item")
    if n <= 0 or not item then return false end
    local hk = K(KEY_HARVEST)
    for i = 0, n - 1 do
        local r = { pcall(item, i) }
        if r[1] then
            local scriptId = tonumber(r[4]) or 0
            local optVal = tonumber(r[5]) or 0
            local text = ""
            for j = 2, table.getn(r) do
                if type(r[j]) == "string" and string.len(r[j]) > string.len(text) then text = r[j] end
            end
            if U().MatchAny(GL(text), hk) then
                -- Bấm theo số thứ tự dòng i (giống ChoosePlantOption), không dùng cột icon r[3].
                return ClickDialogOption(i, scriptId, optVal)
            end
        end
    end
    return false
end

local function GetNpcCfg(idx)
    if idx == 1 then
        return { name = C.TTNpc1Name, x = tonumber(C.TTNpc1X) or 0, y = tonumber(C.TTNpc1Y) or 0 }
    else
        return { name = C.TTNpc2Name, x = tonumber(C.TTNpc2X) or 0, y = tonumber(C.TTNpc2Y) or 0 }
    end
end

local function HasNpc(idx)
    local n = GetNpcCfg(idx)
    return n.x > 0 and n.y > 0
end

-- NPC kế tiếp theo kiểu xen kẽ: sau khi xong NPC idx thì sang NPC còn lại (nếu đã cài).
local function NextNpc(idx)
    local other = (idx == 1) and 2 or 1
    if HasNpc(other) then return other end
    return idx
end

-- GAutoFree (CheckThuHoach): chín sau 305 s (Sớm) / 4205 s (Muộn); quá 300 s sau giờ chín
-- mà chưa thu thì coi như mất vụ và trồng lại.
local TT_HARVEST_WINDOW_MS = 300000

-- Trả về: trạng thái, waiting (true = đang chờ cây chín, có thể làm việc khác)
local function StepTrongTrot(nowMs)
    local has1 = HasNpc(1)
    local has2 = HasNpc(2)
    if not has1 and not has2 then
        if Every("tt_warn_npc", nowMs, 10000) then
            GAutoAdapter.Log("Trong trot: hay chon 2 NPC Nguoi Rom (NPC 1, NPC 2) truoc khi chay.")
        end
        return "TT_CHUA_CAI_NPC", false
    end

    local tt = ModKyNangSong.TTState
    local growMs = (C.TTGrowSec and C.TTGrowSec > 0) and (C.TTGrowSec * 1000) or (C.TTEarly and 310000 or 4210000)
    if not tt.activeIdx or not HasNpc(tt.activeIdx) then tt.activeIdx = has1 and 1 or 2 end

    -- Cập nhật trạng thái chín / quá hạn thu hoạch
    for idx = 1, 2 do
        local sl = tt.slots[idx]
        if sl.status == "GROWING" or sl.status == "RIPE" then
            if nowMs < sl.plantedAt then sl.plantedAt = nowMs sl.ripeAt = nowMs + growMs end
            if not HasNpc(idx) then
                sl.status = "EMPTY"
            elseif nowMs >= sl.ripeAt + TT_HARVEST_WINDOW_MS then
                sl.status = "EMPTY"
                tt.activeIdx = NextNpc(idx)
                GAutoAdapter.Log("Trong trot: qua gio thu hoach NPC " .. idx .. ", trong lai.")
            elseif nowMs >= sl.ripeAt then
                sl.status = "RIPE"
            end
        end
    end

    -- GAutoFree chỉ giữ MỘT vụ tại một thời điểm (trồng NPC 1 thì bỏ cờ NPC 2 và ngược lại).
    local targetIdx, action = nil, nil
    local waitIdx = nil
    for idx = 1, 2 do
        local sl = tt.slots[idx]
        if sl.status == "RIPE" then
            if C.TTHarvest then
                targetIdx, action = idx, "HARVEST"
            else
                -- Không thu hoạch: bỏ vụ đã chín và sang NPC kia (GAutoFree: cboTTThuHoach = false)
                sl.status = "EMPTY"
                tt.activeIdx = NextNpc(idx)
            end
        elseif sl.status == "GROWING" then
            if waitIdx == nil or sl.ripeAt < tt.slots[waitIdx].ripeAt then waitIdx = idx end
        end
    end
    if not targetIdx and waitIdx then
        local left = math.max(0, math.floor((tt.slots[waitIdx].ripeAt - nowMs) / 1000))
        return "TT_DOI_" .. tostring(left) .. "s", true
    end
    if not targetIdx then targetIdx, action = tt.activeIdx, "PLANT" end

    local map = (C.TTMapId and C.TTMapId >= 0) and C.TTMapId or U().GetScene()
    if U().GetScene() ~= map and map >= 0 then
        local ok, st = GAutoAdapter.GoToMap(map, nowMs)
        return "TT_VE_MAP_" .. tostring(st), false
    end

    local npc = GetNpcCfg(targetIdx)
    local sl = tt.slots[targetIdx]
    if not npc.name or npc.name == "" then
        if Every("tt_warn_name", nowMs, 15000) then
            GAutoAdapter.Log("Trong trot: NPC " .. targetIdx .. " chua co ten. Chon Nguoi Rom trong game roi bam Lay " .. targetIdx .. ".")
        end
    end
    local px, py = U().GetPos()
    local dist = U().Dist(px, py, npc.x, npc.y)
    if dist > 3.0 then
        local ok, mv = GAutoAdapter.MoveTo(npc.x, npc.y, map, nowMs)
        if not ok or mv ~= "ARRIVED" then
            return "TT_CHAY_NPC" .. targetIdx .. "_" .. tostring(mv), false
        end
    end

    if (DialogCount() > 0 and Every("tt_click", nowMs, 900)) or Every("tt_act_" .. targetIdx, nowMs, 1800) then
        if action == "HARVEST" then
            -- GAutoFree thu hoạch bằng cách "thọc" bọc nông sản cạnh Người Rơm rồi nhặt hết;
            -- Lua của Kiếm Long không có API bọc nên chỉ nhặt đồ rơi + chọn dòng thu hoạch.
            if type(PickAllItem) == "function" then pcall(PickAllItem) end
        end
        if OpenNpcDialog(npc.name) then
            if action == "HARVEST" then
                if ChooseHarvestOption() then
                    if type(DoConfirm) == "function" then pcall(DoConfirm) end
                    if type(PickAllItem) == "function" then pcall(PickAllItem) end
                    sl.status = "EMPTY"
                    tt.activeIdx = NextNpc(targetIdx)
                    GAutoAdapter.Log("Trong trot: thu hoach NPC " .. targetIdx)
                    return "TT_THU_" .. targetIdx, false
                end
            else
                local spec = FindCropSpec(C.TTPlantName)
                local clicked, planted = ChoosePlantOption(spec, C.TTEarly)
                if clicked and planted then
                    sl.status = "GROWING"
                    sl.plantedAt = nowMs
                    sl.ripeAt = nowMs + growMs
                    local other = (targetIdx == 1) and 2 or 1
                    tt.slots[other].status = "EMPTY"
                    tt.activeIdx = targetIdx
                    tt.count = (tt.count or 0) + 1
                    GAutoAdapter.Log(string.format("Trong trot: da gieo %s tai NPC %d (lan %d)", tostring(C.TTPlantName), targetIdx, tt.count))
                    return "TT_TRONG_" .. targetIdx, false
                end
            end
        end
    end
    return ((action == "HARVEST") and ("TT_THU_" .. targetIdx) or ("TT_TRONG_" .. targetIdx)), false
end

-- ---------------------------------------------------------------------------
-- Điều phối chính của module Kỹ năng sống
-- ---------------------------------------------------------------------------
function ModKyNangSong.Step(nowMs)
    local mining = C.Enabled or C.KhaiKhoang or C.HaiDuoc
    if C.TrongTrot or C.Mode == "TRONG_TROT" then
        local st, waiting = StepTrongTrot(nowMs)
        -- GAutoFree chạy Trồng trọt song song với chế độ chính: trong lúc chờ cây chín
        -- thì đi Khai khoáng / Hái dược nếu đang bật.
        if waiting and mining then
            return st .. "+" .. StepKhoangDuoc(nowMs)
        end
        return st
    end
    if mining then
        return StepKhoangDuoc(nowMs)
    end
    return "KNS_OFF"
end

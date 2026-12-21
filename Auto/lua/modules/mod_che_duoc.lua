-- ============================================================================
-- mod_che_duoc.lua - Auto Chế Dược & 13 Nghề Chế Tạo Môn Phái (Lua 5.0.1)
-- FIX-21b: Module đầy đủ giống Trồng trọt (chọn công thức, tự đi tới lò nếu cần,
-- đếm thành công thực tế theo GetPrescr_Item_Maximum, dừng khi hết NL/lỗi 3 lần).
-- Quy tắc Lua 5.0.1: không #, %, gmatch/match, ..., s:method(), không \ trong chuỗi.
-- ============================================================================
ModCheDuoc = ModCheDuoc or {}
ModCheDuoc.Config = ModCheDuoc.Config or {}
local C = ModCheDuoc.Config
if C.Enabled == nil then C.Enabled = false end
C.PrescrId = C.PrescrId or 0
C.MaxCount = C.MaxCount or 0
if C.LoMap == nil then C.LoMap = -1 end
C.LoX      = C.LoX or 0
C.LoY      = C.LoY or 0
C.LoSig    = C.LoSig or ""
if C.NeedLo == nil then C.NeedLo = false end
C.TimeMs   = C.TimeMs or 3000

ModCheDuoc._st = ModCheDuoc._st or {
    doneCount = 0,
    lastCastMs = 0,
    waitingResult = false,
    beforeMax = 0,
    consecFails = 0,
    lastStatus = "",
    lastPrescrId = 0,
    lastMaxCount = 0,
    wasEnabled = false,
    learnedCache = nil,
    learnedAt = 0,
    autoLo = nil,
}

-- Bảng tên 14 nghề khớp đúng lua/data/che_duoc_recipes.txt (nguồn Config.axp ability.txt)
local CRAFT_AB = {
    [2]  = "Chế Dược",
    [11] = "Khai Quang",
    [12] = "Thuật Thánh Hỏa",
    [13] = "Nấu Tửu",
    [14] = "Huyền Băng Thuật",
    [15] = "Chế Cổ",
    [16] = "Chế Độc",
    [17] = "Chế Phù",
    [18] = "Luyện Đan",
    [19] = "Kỳ Môn Độn Giáp",
    [52] = "Ma Lệ Thuật",
    [56] = "Cẩm Nang Đường Môn",
    [58] = "Phù Lục Phương Tề",
    [60] = "Lục Điển Đào Hoa",
}

local function ToGame(s)
    if KL3DUI and type(KL3DUI.ToGame) == "function" then
        return KL3DUI.ToGame(tostring(s or ""))
    end
    return tostring(s or "")
end

local function LogMsg(msg)
    if GAutoAdapter and type(GAutoAdapter.Log) == "function" then
        GAutoAdapter.Log("[CheDuoc] " .. ToGame(msg))
    end
end

local function SetStatus(st, code, detail)
    if st.lastStatus ~= code then
        st.lastStatus = code
        LogMsg(detail or code)
    end
    return code
end

local function CallApi1(obj, name, a1)
    if obj and type(obj[name]) == "function" then
        local ok, r = pcall(function() return obj[name](obj, a1) end)
        if ok then return r end
    end
    local g = _G[name]
    if type(g) == "function" then
        local ok, r = pcall(g, a1)
        if ok then return r end
    end
    return nil
end

local function CallApi0(obj, name)
    if obj and type(obj[name]) == "function" then
        local ok, r = pcall(function() return obj[name](obj) end)
        if ok then return r end
    end
    local g = _G[name]
    if type(g) == "function" then
        local ok, r = pcall(g)
        if ok then return r end
    end
    return nil
end

local function GetScene()
    if KL3DUI and type(KL3DUI.GetScene) == "function" then
        return tonumber(KL3DUI.GetScene()) or -1
    end
    if type(GetSceneID) == "function" then
        local ok, s = pcall(GetSceneID)
        if ok then return tonumber(s) or -1 end
    end
    return -1
end

local function GetPos()
    if KL3DUI and type(KL3DUI.GetPos) == "function" then
        local x, y = KL3DUI.GetPos()
        return tonumber(x) or 0, tonumber(y) or 0
    end
    return 0, 0
end

local function Dist(x1, y1, x2, y2)
    local dx = (tonumber(x2) or 0) - (tonumber(x1) or 0)
    local dy = (tonumber(y2) or 0) - (tonumber(y1) or 0)
    return math.sqrt(dx * dx + dy * dy)
end

local function FormatD(d)
    local parts = {}
    for i = 1, 8 do
        table.insert(parts, tostring((d and d[i]) or 0))
    end
    return table.concat(parts, ",")
end

-- So sánh chữ ký lò: chỉ so các giá trị d trong khoảng -1..65535 (bỏ qua giá trị lớn có thể là con trỏ)
local function MatchLoSig(d, sigStr)
    if not d or type(sigStr) ~= "string" or sigStr == "" then return false end
    local sArr = {}
    for tok in string.gfind(sigStr, "([^,]+)") do
        table.insert(sArr, tonumber(tok))
    end
    if table.getn(sArr) < 8 then return false end
    local compared = 0
    for i = 1, 8 do
        local sv = sArr[i]
        local dv = tonumber(d[i])
        if sv ~= nil and sv >= -1 and sv <= 65535 then
            if dv == nil or dv ~= sv then return false end
            compared = compared + 1
        end
    end
    return compared > 0
end

local function ReadLearnedSet()
    local cnt = tonumber(CallApi0(Player, "GetPrescrList_Item_Count"))
        or tonumber(CallApi0(LifeAbility, "GetPrescrList_Item_Count"))
        or 0
    if cnt <= 0 then cnt = 200 end
    if cnt > 400 then cnt = 400 end
    local seen = {}
    for i = 0, cnt - 1 do
        local pid = CallApi1(Player, "GetPrescrList_Item_FromNum", i)
        if pid == nil then pid = CallApi1(LifeAbility, "GetPrescrList_Item_FromNum", i) end
        pid = tonumber(pid) or -1
        if pid > 0 then seen[pid] = true end
    end
    return seen
end

function ModCheDuoc.Reset()
    local st = ModCheDuoc._st
    st.doneCount = 0
    st.lastCastMs = 0
    st.waitingResult = false
    st.beforeMax = 0
    st.consecFails = 0
    st.lastStatus = ""
    st.autoLo = nil
end

function ModCheDuoc.GetMaxMake(prescrId)
    prescrId = tonumber(prescrId) or 0
    if prescrId <= 0 then return 0 end
    local v = CallApi1(Player, "GetPrescr_Item_Maximum", prescrId)
    if v == nil then v = CallApi1(LifeAbility, "GetPrescr_Item_Maximum", prescrId) end
    return tonumber(v) or 0
end

function ModCheDuoc.ListLearned()
    local cnt = tonumber(CallApi0(Player, "GetPrescrList_Item_Count"))
        or tonumber(CallApi0(LifeAbility, "GetPrescrList_Item_Count"))
        or 0
    if cnt <= 0 then cnt = 200 end
    if cnt > 400 then cnt = 400 end
    local out = {}
    local seen = {}
    for i = 0, cnt - 1 do
        local pid = CallApi1(Player, "GetPrescrList_Item_FromNum", i)
        if pid == nil then pid = CallApi1(LifeAbility, "GetPrescrList_Item_FromNum", i) end
        pid = tonumber(pid) or -1
        if pid > 0 and not seen[pid] then
            seen[pid] = true
            local ab = tonumber(CallApi1(Player, "GetPrescrList_Item_LifeAbility", pid))
                or tonumber(CallApi1(LifeAbility, "GetPrescrList_Item_LifeAbility", pid))
                or 0
            local name = CallApi1(Player, "GetPrescrList_Item", pid)
                or CallApi1(LifeAbility, "GetPrescrList_Item", pid)
                or CallApi1(Player, "GetPrescrList_Item_Name", pid)
                or ("Cong thuc " .. tostring(pid))
            local maxMake = ModCheDuoc.GetMaxMake(pid)
            local abTag = CRAFT_AB[ab] and ToGame(CRAFT_AB[ab]) or ("Nghe " .. tostring(ab))
            local cleanName = tostring(name or "")
            cleanName = string.gsub(cleanName, "|", " ")
            cleanName = string.gsub(cleanName, string.char(13), " ")
            cleanName = string.gsub(cleanName, string.char(10), " ")
            table.insert(out, tostring(pid) .. "|" .. tostring(ab) .. "|" .. abTag .. "|" .. tostring(maxMake) .. "|" .. cleanName)
        end
    end
    -- Cập nhật luôn cache đã học
    ModCheDuoc._st.learnedCache = seen
    ModCheDuoc._st.learnedAt = 0
    __KL3D_OUT = table.concat(out, string.char(10))
    return __KL3D_OUT
end

--- Tìm lò gần nhất trong 8 ô quanh nhân vật.
--- Trả "OK|scene|x|y|d0,d1,...,d7" nếu thấy lò; không thấy thì trả "POS|scene|px|py".
function ModCheDuoc.CaptureLo()
    local sc = GetScene()
    local px, py = GetPos()
    local plats = {}
    if KL3DUI and type(KL3DUI.ListPlatforms) == "function" then
        plats = KL3DUI.ListPlatforms(px, py, 8) or {}
    end
    if table.getn(plats) > 0 then
        local p = plats[1]
        local lx = math.floor((tonumber(p.x) or 0) + 0.5)
        local ly = math.floor((tonumber(p.y) or 0) + 0.5)
        local sig = FormatD(p.d)
        LogMsg("Lay lo gan nhat: map=" .. tostring(sc) .. " (" .. tostring(lx) .. "," .. tostring(ly) .. ") sid=" .. tostring(p.sid) .. " d=[" .. sig .. "]")
        __KL3D_OUT = "OK|" .. tostring(sc) .. "|" .. tostring(lx) .. "|" .. tostring(ly) .. "|" .. sig
        return __KL3D_OUT
    end
    local rx = math.floor(px + 0.5)
    local ry = math.floor(py + 0.5)
    LogMsg("Lay lo: khong thay lo trong 8 o, lay vi tri nhan vat map=" .. tostring(sc) .. " (" .. tostring(rx) .. "," .. tostring(ry) .. ")")
    __KL3D_OUT = "POS|" .. tostring(sc) .. "|" .. tostring(rx) .. "|" .. tostring(ry)
    return __KL3D_OUT
end

function ModCheDuoc.Start(prescrId, maxCount)
    ModCheDuoc.Config.PrescrId = tonumber(prescrId) or 0
    ModCheDuoc.Config.MaxCount = tonumber(maxCount) or 0
    ModCheDuoc.Reset()
    ModCheDuoc.Config.Enabled = (ModCheDuoc.Config.PrescrId > 0)
    __KL3D_OUT = ModCheDuoc.Config.Enabled and ("CD_BAT_" .. tostring(ModCheDuoc.Config.PrescrId)) or "CD_LOI_ID"
    return __KL3D_OUT
end

function ModCheDuoc.Stop()
    ModCheDuoc.Config.Enabled = false
    ModCheDuoc._st.wasEnabled = false
    ModCheDuoc._st.waitingResult = false
    __KL3D_OUT = "CD_TAT"
    return __KL3D_OUT
end

function ModCheDuoc.Step(nowMs)
    nowMs = tonumber(nowMs) or 0
    local cfg = ModCheDuoc.Config
    local st = ModCheDuoc._st
    local pid = tonumber(cfg.PrescrId) or 0
    local maxCount = tonumber(cfg.MaxCount) or 0

    if not cfg.Enabled or pid <= 0 then
        st.wasEnabled = false
        st.waitingResult = false
        return "IDLE"
    end

    -- Đổi công thức, đổi số lượng, hoặc mới bật lại -> reset bộ đếm
    if (not st.wasEnabled) or (pid ~= st.lastPrescrId) or (maxCount ~= st.lastMaxCount) then
        ModCheDuoc.Reset()
        st.lastPrescrId = pid
        st.lastMaxCount = maxCount
        st.wasEnabled = true
    end

    -- 7. Kiểm tra đủ số lượng
    if maxCount > 0 and st.doneCount >= maxCount then
        cfg.Enabled = false
        st.wasEnabled = false
        return SetStatus(st, "CD_XONG", "Hoan thanh du so luong " .. tostring(st.doneCount) .. "/" .. tostring(maxCount))
    end

    -- 1. Kiểm tra công thức đã học (cache 60 s)
    if st.learnedCache == nil or st.learnedAt == 0 or nowMs < st.learnedAt or (nowMs - st.learnedAt) >= 60000 then
        st.learnedCache = ReadLearnedSet()
        st.learnedAt = nowMs
    end
    if not st.learnedCache[pid] then
        cfg.Enabled = false
        st.wasEnabled = false
        return SetStatus(st, "CD_DUNG_CHUA_HOC", "Dung: chua hoc cong thuc ID=" .. tostring(pid))
    end

    -- 2. Công thức cần lò luyện đan (NeedLo == true)
    if cfg.NeedLo then
        local curSc = GetScene()
        local px, py = GetPos()
        local loMap = tonumber(cfg.LoMap)
        if loMap == nil then loMap = -1 end
        local loX = tonumber(cfg.LoX) or 0
        local loY = tonumber(cfg.LoY) or 0
        local tMap, tX, tY = nil, nil, nil

        if loMap >= 0 and (loX > 0 or loY > 0) then
            tMap, tX, tY = loMap, loX, loY
            st.autoLo = nil
        else
            -- Chưa lưu lò: tìm quanh nhân vật trong 30 ô
            if (not st.autoLo) or (st.autoLo.map ~= curSc) then
                local plats = {}
                if KL3DUI and type(KL3DUI.ListPlatforms) == "function" then
                    plats = KL3DUI.ListPlatforms(px, py, 30) or {}
                end
                if table.getn(plats) == 0 then
                    cfg.Enabled = false
                    st.wasEnabled = false
                    return SetStatus(st, "CD_DUNG_CHUA_CO_LO", "Dung: chua luu lo va khong tim thay lo trong 30 o")
                end
                local picked = nil
                if type(cfg.LoSig) == "string" and cfg.LoSig ~= "" then
                    for i = 1, table.getn(plats) do
                        if MatchLoSig(plats[i].d, cfg.LoSig) then
                            picked = plats[i]
                            break
                        end
                    end
                end
                if not picked then picked = plats[1] end
                st.autoLo = { map = curSc, x = picked.x, y = picked.y, sid = picked.sid }
                LogMsg("Tu tim thay lo map=" .. tostring(curSc) .. " (" .. tostring(math.floor(picked.x + 0.5)) .. "," .. tostring(math.floor(picked.y + 0.5)) .. ") d=[" .. FormatD(picked.d) .. "]")
            end
            tMap, tX, tY = st.autoLo.map, st.autoLo.x, st.autoLo.y
        end

        if curSc ~= tMap or Dist(px, py, tX, tY) > 3 then
            local okM, mvSt = GAutoAdapter.MoveTo(tX, tY, tMap, nowMs, 2)
            if mvSt == "KET_CUNG" or mvSt == "KET_LO_TRINH_KHONG_CO_DUONG" then
                cfg.Enabled = false
                st.wasEnabled = false
                return SetStatus(st, "CD_DUNG_KET_DUONG", "Dung: ket duong toi lo (" .. tostring(mvSt) .. ")")
            end
            return SetStatus(st, "CD_DI_LO", "Di toi lo map " .. tostring(tMap) .. " (" .. tostring(math.floor(tX + 0.5)) .. "," .. tostring(math.floor(tY + 0.5)) .. ")")
        end
    end

    -- 3. Đã tới vị trí: tắt auto-train, xuống ngựa nếu đang cưỡi, đứng yên
    if KL3DUI and type(KL3DUI.SetAutoTrain) == "function" then
        pcall(KL3DUI.SetAutoTrain, false)
    end
    if KL3DUI and type(KL3DUI.IsMounted) == "function" and KL3DUI.IsMounted() then
        if GAutoAdapter and type(GAutoAdapter.Ride) == "function" then
            local rs = GAutoAdapter.Ride(false, nowMs)
            if rs == "CASTING" then
                return SetStatus(st, "CD_XUONG_NGUA", "Dang xuong ngua truoc khi che")
            end
        end
    end

    -- 4. Đang trong trạng thái chế (ActionState == 8) hoặc chưa hết thời gian chế + 800 ms
    local actState = -1
    if type(KL3D_ActionState) == "function" then
        local okS, sVal = pcall(KL3D_ActionState)
        if okS then actState = tonumber(sVal) or -1 end
    end
    if actState == 8 then
        return SetStatus(st, "CD_DANG_CHE", "Dang che cong thuc ID=" .. tostring(pid))
    end
    local waitMs = (tonumber(cfg.TimeMs) or 3000) + 800
    if st.lastCastMs > 0 and nowMs >= st.lastCastMs and (nowMs - st.lastCastMs) < waitMs then
        return SetStatus(st, "CD_CHO", "Cho ket qua lan che truoc")
    end

    -- 6. Đánh giá kết quả lần chế trước (sau khi hết ActionState 8 và quá thời gian chờ)
    if st.waitingResult then
        local after = ModCheDuoc.GetMaxMake(pid)
        st.waitingResult = false
        if after < st.beforeMax then
            st.doneCount = st.doneCount + 1
            st.consecFails = 0
            local slTxt = (maxCount > 0) and (tostring(st.doneCount) .. "/" .. tostring(maxCount)) or tostring(st.doneCount)
            LogMsg("Che thanh cong: " .. slTxt .. " (con che duoc " .. tostring(after) .. ")")
            if maxCount > 0 and st.doneCount >= maxCount then
                cfg.Enabled = false
                st.wasEnabled = false
                return SetStatus(st, "CD_XONG", "Hoan thanh du so luong " .. slTxt)
            end
        else
            st.consecFails = st.consecFails + 1
            LogMsg("Lan che khong giam NL (" .. tostring(st.consecFails) .. "/3, before=" .. tostring(st.beforeMax) .. ", after=" .. tostring(after) .. ")")
            if st.consecFails >= 3 then
                cfg.Enabled = false
                st.wasEnabled = false
                return SetStatus(st, "CD_DUNG_KHONG_CHE_DUOC", "Dung: 3 lan lien tiep khong che duoc (thieu hoat luc / sai vi tri / dang di chuyen)")
            end
        end
    end

    -- 5. Trước khi gọi chế, kiểm tra số lần có thể chế (GetPrescr_Item_Maximum)
    local before = ModCheDuoc.GetMaxMake(pid)
    if before <= 0 then
        cfg.Enabled = false
        st.wasEnabled = false
        return SetStatus(st, "CD_DUNG_HET_NL", "Dung: het nguyen lieu cho cong thuc ID=" .. tostring(pid))
    end

    local okCast = false
    if LifeAbility and type(LifeAbility.Do_Combine) == "function" then
        okCast = pcall(function() LifeAbility:Do_Combine(pid, 1) end)
    elseif type(Compound_Preparation) == "function" then
        okCast = pcall(Compound_Preparation, pid)
    end
    if okCast then
        st.beforeMax = before
        st.lastCastMs = nowMs
        st.waitingResult = true
        return SetStatus(st, "CD_CHE_" .. tostring(st.doneCount + 1), "Goi che lan " .. tostring(st.doneCount + 1) .. " (ID=" .. tostring(pid) .. ", max=" .. tostring(before) .. ")")
    end

    cfg.Enabled = false
    st.wasEnabled = false
    return SetStatus(st, "CD_DUNG_NO_API", "Dung: khong co API Do_Combine / Compound_Preparation")
end

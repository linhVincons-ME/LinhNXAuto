-- ============================================================================
-- Vòng điều phối theo thứ tự ưu tiên: Phó bản (Ác Tặc/Ác Bá > Kỳ Cuộc > Túc Cầu; trừ khi đang ở phó bản việc khác hoặc Thương nhân cầm phiếu) > Q bang hội > Thương nhân > Kỹ năng sống > Chế Dược > Trừng Ác > Sư Môn > Lv28-40 > Q1/Q2/Q3 Tô Châu > Cầu Phúc > Linh Thú > Tàng Bảo Đồ
-- Chỉ chạy MỘT module mỗi chu kỳ (bản cũ chạy cả 3 cùng lúc => tranh nhau lệnh di chuyển).
-- KL3DAuto.Step(nowMs) trả trạng thái qua __KL3D_OUT để hiện ở cột "T.Thái".
-- ============================================================================
KL3DAuto = KL3DAuto or {}
KL3DAuto.Seq = KL3DAuto.Seq or {}
if KL3DAuto.Seq.on == nil then KL3DAuto.Seq.on = false end
function KL3DAuto.Init()
    if GAutoAdapter and GAutoAdapter.Log then GAutoAdapter.Log("KL3DAuto Ready") end
end

-- GHOST-01 (46w): Xử lý khi nhân vật "hiện thành quái" (tạm dừng module, tự đổi cảnh, đọc lại map 2 lần)
KL3DAuto.Ghost = KL3DAuto.Ghost or {
    on = false,
    phase = "",
    origScene = -1,
    origX = 0,
    origY = 0,
    since = 0,
    target = -1,
    sceneAt = 0,
    resumeAt = 0,
    readN = 0,
    lastScene = -1,
    flips = 0,
    now = 0,
    oldName = ""
}

local function GhostSceneId()
    local sc = -1
    if type(GetSceneID) == "function" then
        pcall(function() sc = tonumber(GetSceneID()) or -1 end)
    end
    return sc
end

local function GhostPos()
    local px, py = 0, 0
    if KL3DUI and type(KL3DUI.GetPos) == "function" then
        pcall(function()
            local x, y = KL3DUI.GetPos()
            px = tonumber(x) or 0
            py = tonumber(y) or 0
        end)
    end
    return px, py
end

local function GhostApplyMoveCfg()
    local kc = ModKyNangSong and ModKyNangSong.Config
    local rideDist = 0
    if kc and kc.UseMount then rideDist = tonumber(kc.MountDist) or 25 end
    if GAutoAdapter and GAutoAdapter.Config then
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
    end
end

function KL3DAuto.GhostBegin(oldName)
    local g = KL3DAuto.Ghost
    if g.on then return end
    local sc = GhostSceneId()
    local px, py = GhostPos()
    g.on = true
    g.phase = "DOI_CANH"
    g.origScene = sc
    g.origX = px
    g.origY = py
    g.since = g.now or 0
    g.target = -1
    g.sceneAt = 0
    g.resumeAt = 0
    g.readN = 0
    g.lastScene = -1
    g.flips = 0
    g.oldName = (oldName ~= nil and tostring(oldName)) or ""
    if KL3DUI and type(KL3DUI.SetAutoTrain) == "function" then
        pcall(KL3DUI.SetAutoTrain, false)
    end
    if GAutoAdapter and GAutoAdapter.Log then
        GAutoAdapter.Log("[GHOST] Bat dau: tam dung module, doi canh de het loi")
    end
end

function KL3DAuto.GhostEnd()
    local g = KL3DAuto.Ghost
    if not g.on then return end
    g.phase = "CHO_DOC_LAI"
    g.resumeAt = (g.now or 0) + 2000
    g.readN = 0
    g.lastScene = -1
end

function KL3DAuto.GhostStop()
    local g = KL3DAuto.Ghost
    if not g.on then return end
    g.phase = "DUNG"
    if GAutoAdapter and type(GAutoAdapter.StopMove) == "function" then
        pcall(GAutoAdapter.StopMove)
    end
    if KL3DUI and type(KL3DUI.SetAutoTrain) == "function" then
        pcall(KL3DUI.SetAutoTrain, false)
    end
end

function KL3DAuto.GhostStep(nowMs)
    local g = KL3DAuto.Ghost
    nowMs = tonumber(nowMs) or 0
    g.now = nowMs
    if g.since == 0 then g.since = nowMs end
    local sc = GhostSceneId()
    local px, py = GhostPos()

    if g.phase ~= "CHO_DOC_LAI" and g.oldName and g.oldName ~= "" and Player and Player.GetName then
        local okn, curName = pcall(function() return Player:GetName() end)
        if okn and curName ~= nil and tostring(curName) == g.oldName then
            KL3DAuto.GhostEnd()
            if GAutoAdapter and GAutoAdapter.Log then
                GAutoAdapter.Log("[GHOST] Lua tu thay ten that tro lai")
            end
            return "GHOST_DOC_LAI"
        end
    end

    if g.phase == "DOI_CANH" then
        GhostApplyMoveCfg()
        if sc >= 0 and g.origScene >= 0 and sc ~= g.origScene then
            g.phase = "DA_DOI"
            g.sceneAt = nowMs
            return "GHOST_DOI_CANH"
        end
        if g.target < 0 then
            local edges = nil
            if GAutoAdapter and type(GAutoAdapter.GetEdges) == "function" then
                local oke, res = pcall(GAutoAdapter.GetEdges)
                if oke then edges = res end
            end
            local bestTo = -1
            local bestD = nil
            if edges then
                local n = table.getn(edges)
                for i = 1, n do
                    local edge = edges[i]
                    if edge and edge.mapid == sc and edge.tomapid ~= nil and edge.tomapid >= 0 and edge.tomapid ~= sc then
                        local gx = tonumber(edge.gateposx) or 0
                        local gy = tonumber(edge.gateposy) or 0
                        local d = nil
                        if GAutoAdapter and type(GAutoAdapter.Distance) == "function" then
                            d = GAutoAdapter.Distance(px, py, gx, gy)
                        else
                            local dx = gx - px
                            local dy = gy - py
                            d = math.sqrt(dx * dx + dy * dy)
                        end
                        if bestD == nil or d < bestD then
                            bestD = d
                            bestTo = edge.tomapid
                        end
                    end
                end
            end
            if bestTo < 0 then
                g.phase = "DUNG"
                return "GHOST_KHONG_DUONG"
            end
            g.target = bestTo
        end
        if GAutoAdapter and type(GAutoAdapter.GoToMap) == "function" then
            pcall(GAutoAdapter.GoToMap, g.target, nowMs)
        end
        local sc2 = GhostSceneId()
        if sc2 >= 0 and g.origScene >= 0 and sc2 ~= g.origScene then
            g.phase = "DA_DOI"
            g.sceneAt = nowMs
        end
        return "GHOST_DOI_CANH"
    elseif g.phase == "DA_DOI" then
        if sc >= 0 and g.origScene >= 0 and sc == g.origScene then
            local prevScene = g.target
            g.flips = (g.flips or 0) + 1
            g.target = g.origScene
            g.origScene = prevScene
            g.sceneAt = nowMs
            if g.flips >= 3 then
                g.phase = "DUNG"
                if GAutoAdapter and GAutoAdapter.Log then
                    GAutoAdapter.Log("[GHOST] Doi canh qua 3 lan van chua het, dung")
                end
                return "GHOST_DUNG"
            end
            return "GHOST_CHO"
        end
        if g.origScene >= 0 and (nowMs - g.sceneAt) >= 15000 then
            if (g.flips or 0) >= 3 then
                g.phase = "DUNG"
                if GAutoAdapter and GAutoAdapter.Log then
                    GAutoAdapter.Log("[GHOST] Doi canh qua 3 lan van chua het, dung")
                end
                return "GHOST_DUNG"
            end
            GhostApplyMoveCfg()
            if GAutoAdapter and type(GAutoAdapter.GoToMap) == "function" then
                pcall(GAutoAdapter.GoToMap, g.origScene, nowMs)
            end
        end
        return "GHOST_CHO"
    elseif g.phase == "CHO_DOC_LAI" then
        if nowMs >= g.resumeAt then
            if g.readN == 0 then
                g.lastScene = sc
                g.readN = 1
                g.resumeAt = nowMs + 2000
            else
                if sc >= 0 and sc == g.lastScene then
                    g.on = false
                    g.phase = ""
                    if GAutoAdapter and GAutoAdapter.Log then
                        GAutoAdapter.Log("[GHOST] Doc lai map " .. tostring(sc) .. " 2 lan khop - tiep tuc module")
                    end
                    if GAutoAdapter and GAutoAdapter._mv then
                        GAutoAdapter._mv.lastCmd = nil
                    end
                else
                    g.readN = 0
                    g.lastScene = -1
                    g.resumeAt = nowMs + 2000
                end
            end
        end
        return "GHOST_DOC_LAI"
    end

    return "GHOST_DUNG"
end

local function PbLog(msg)
    if KLQuest and KLQuest.Log then
        KLQuest.Log(msg)
    elseif GAutoAdapter and GAutoAdapter.Log then
        local s = tostring(msg or "")
        if KL3DUI and KL3DUI.ToGame then s = KL3DUI.ToGame(s) end
        GAutoAdapter.Log(s)
    end
end

local function PbEnabled(kind)
    if kind == "ATAB" then
        return (ModAcTacAcBa and ModAcTacAcBa.Config and (ModAcTacAcBa.Config.EnabledAcTac == true or ModAcTacAcBa.Config.EnabledAcBa == true)) and true or false
    elseif kind == "KC" then
        return (ModKyCuoc and ModKyCuoc.Config and ModKyCuoc.Config.Enabled == true) and true or false
    elseif kind == "TC" then
        return (ModTucCau and ModTucCau.Config and ModTucCau.Config.Enabled == true) and true or false
    end
    return false
end

local function HasOtherQuestEnabled()
    if ModQBang and ModQBang.Config and ModQBang.Config.Enabled then return true end
    if ModSuMon and ModSuMon.Config and ModSuMon.Config.Enabled then return true end
    if ModQ12 and ModQ12.Config and (ModQ12.Config.Q1 or ModQ12.Config.Q2 or ModQ12.Config.Q3) then return true end
    if ModTangBaoDo and ModTangBaoDo.Config and ModTangBaoDo.Config.Enabled then return true end
    if ModLinhThu and ModLinhThu.Config and ModLinhThu.Config.Enabled then return true end
    if ModCauPhuc and ModCauPhuc.Config and ModCauPhuc.Config.Enabled then return true end
    if ModChinhTuyen and ModChinhTuyen.Config and ModChinhTuyen.Config.Enabled then return true end
    return false
end

local function PickDungeonCore(nowMs)
    local enAT = ModAcTacAcBa and ModAcTacAcBa.Config and ModAcTacAcBa.Config.EnabledAcTac == true
    local enAB = ModAcTacAcBa and ModAcTacAcBa.Config and ModAcTacAcBa.Config.EnabledAcBa == true
    local enKC = ModKyCuoc and ModKyCuoc.Config and ModKyCuoc.Config.Enabled == true
    local enTC = ModTucCau and ModTucCau.Config and ModTucCau.Config.Enabled == true
    if not (enAT or enAB or enKC or enTC) then
        return nil, nil
    end

    local Q = KLQuest
    local peek = Q and Q.InstPeek
    if peek then
        if enAT and peek(ModAcTacAcBa.State, "AT", nowMs) then return "ATAB", "in_AT" end
        if enAB and peek(ModAcTacAcBa.State, "AB", nowMs) then return "ATAB", "in_AB" end
        if enKC and peek(ModKyCuoc.State, "KC", nowMs) then return "KC", "in_KC" end
        if enTC and peek(ModTucCau.State, "TC", nowMs) then return "TC", "in_TC" end
    end

    if HasOtherQuestEnabled() and Q and Q.IsRealMap and KL3DUI and KL3DUI.GetScene then
        local sc = KL3DUI.GetScene()
        local real = Q.IsRealMap(sc)
        if real == nil then
            if KL3DAuto._pbPrevSet then
                local prev = KL3DAuto._pbPrevPick
                if prev == nil then
                    return nil, KL3DAuto._pbPrevReason
                elseif PbEnabled(prev) then
                    return prev, "loading"
                end
            end
            return nil, "nap_map"
        elseif real == false then
            return nil, "pb_khac"
        end
    end

    if ModThuongNhan and ModThuongNhan.Config and ModThuongNhan.Config.Enabled then
        if ModThuongNhan.DangCamPhieu and ModThuongNhan.DangCamPhieu(nowMs) then
            return nil, "tn_phieu"
        end
    end

    if enAT or enAB then return "ATAB", "go" end
    if enKC then return "KC", "go" end
    if enTC then return "TC", "go" end
    return nil, nil
end

local function CallBuGio(mod, name, dt, nowMs)
    if not (mod and type(mod.BuGio) == "function") then return end
    local ok, err = pcall(mod.BuGio, dt, nowMs)
    if not ok then
        KL3DAuto._buGioErr = KL3DAuto._buGioErr or {}
        if not KL3DAuto._buGioErr[name] then
            KL3DAuto._buGioErr[name] = true
            PbLog("Phó bản: lỗi bù giờ " .. tostring(name) .. ": " .. tostring(err))
        end
    end
end

function KL3DAuto.PickDungeon(nowMs)
    nowMs = tonumber(nowMs) or 0
    local pick, reason = PickDungeonCore(nowMs)
    KL3DAuto._pbPrevSet = true
    KL3DAuto._pbPrevPick = pick
    KL3DAuto._pbPrevReason = reason
    return pick, reason
end

-- LOGIC-02 (M3): bộ canh kẹt đường chung. Q bang tự lo; Kỹ năng sống chỉ thử lại, không dừng.
local KET_DUONG = {
    { p = "TA_", dung = "TA_DUNG_" }, { p = "SM_", dung = "SM_DUNG_" }, { p = "KC_", dung = "KC_DUNG_" },
    { p = "TC_", dung = "TC_DUNG_" }, { p = "ATAB_AT", dung = "ATAB_DUNG_AT_" }, { p = "ATAB_AB", dung = "ATAB_DUNG_AB_" },
    { p = "LT_", dung = "LT_DUNG_" }, { p = "CP_", dung = "CP_DUNG_" }, { p = "CT_", dung = "CT_DUNG_" },
    { p = "BTD_", dung = "BTD_DUNG_" }, { p = "TN_", dung = "TN_DUNG_" }, { p = "Q12_", dung = "Q12_DUNG_" },
    { p = "CD_", dung = "CD_DUNG_" }, { p = "KNS_" },
}

-- Trạng thái kẹt: chữ trạng thái có KET_LO_TRINH / KET_CUNG, hoặc MoveTo vừa báo KET_LO_TRINH (GAutoAdapter._ketTick).
-- Kẹt 60 giây quanh một chỗ -> quên nhớ kẹt, tìm lại đường; kẹt thêm 120 giây -> dừng module và báo lỗi
-- (KEEP-01 mục 8: riêng SM_ đổi sang ModSuMon.ChoThuLai; sau daThu nâng khoảng hở lên 45 s và giữ daThu khi vẫn quanh chỗ cũ).
local function CanhKetDuong(status, nowMs)
    local s = tostring(status or "")
    local e = nil
    for _, v in ipairs(KET_DUONG) do
        if string.sub(s, 1, string.len(v.p)) == v.p then e = v break end
    end
    if not e or string.find(s, "_DUNG_", 1, true) or string.find(s, "_XONG", 1, true)
       or string.find(s, "_CHO_THU_LAI_", 1, true) then
        KL3DAuto._ketDuong = nil
        return status
    end
    local ket = GAutoAdapter._ketTick
    if string.find(s, "KET_LO_TRINH", 1, true) or string.find(s, "KET_CUNG", 1, true) then ket = s end
    local st = KL3DAuto._ketDuong
    local sc = GhostSceneId()
    local px, py = GhostPos()
    if st then
        local sameSpot = (st.mod == e.p and st.sc == sc and math.abs(px - st.x) <= 30 and math.abs(py - st.y) <= 30)
        if not sameSpot then
            st = nil
            KL3DAuto._ketDuong = nil
        else
            local gap = st.daThu and 45000 or 15000
            if nowMs < st.cuoi or (nowMs - st.cuoi) > gap then
                if st.daThu then
                    st.tu = nil
                else
                    st = nil
                    KL3DAuto._ketDuong = nil
                end
            end
        end
    end
    if not ket then return status end
    if not st then
        KL3DAuto._ketDuong = { mod = e.p, sc = sc, x = px, y = py, tu = nowMs, cuoi = nowMs }
        return status
    end
    if not st.tu or nowMs < st.tu then st.tu = nowMs end
    st.cuoi = nowMs
    local cho = string.format(" (%s) tai map %d (%d,%d)", ket, sc, math.floor(px), math.floor(py))
    if nowMs - st.tu >= 60000 and (not st.daThu or not e.dung) then
        st.daThu = true
        st.tu = nowMs
        GAutoAdapter.QuenKet()
        PbLog("Kẹt đường 60 giây" .. cho .. ", tìm lại đường từ đầu.")
    elseif st.daThu and nowMs - st.tu >= 120000 then
        KL3DAuto._ketDuong = nil
        if e.p == "SM_" and ModSuMon and type(ModSuMon.ChoThuLai) == "function" then
            PbLog("Kẹt đường, tìm lại vẫn không đi được" .. cho .. " -> chờ thử lại Sư Môn.")
            return ModSuMon.ChoThuLai("KET_DUONG", nowMs)
        end
        KL3DUI.SetAutoTrain(false)
        PbLog("Kẹt đường, tìm lại vẫn không đi được" .. cho .. " -> dừng " .. e.dung .. "KET_DUONG")
        if GAutoAdapter.LogLoi then GAutoAdapter.LogLoi("KET_DUONG", e.dung .. "KET_DUONG" .. cho) end
        return e.dung .. "KET_DUONG"
    end
    return status
end

-- ============================================================================
-- SEQ-01 (30/12/2026): Chạy tuần tự nhiều nhiệm vụ theo thứ tự người dùng xếp.
-- Khi KL3DAuto.Seq.on ~= true: giữ nguyên hoàn toàn hành vi cũ từng nhịp.
-- ============================================================================
local function ApplyMoveCfg(code, rideDist)
    if code == "TN" then
        return
    elseif code == "QB" then
        GAutoAdapter.Config.UseKLGraph = true
        -- Sandy 06/12 22:49 "chạy trả nhiệm vụ thì cứ lên ngựa": Q bang gọi ngựa cho mọi quãng chạy > 8 ô (không chờ
        -- ngưỡng "Ngựa khi xa" của Khai khoáng); chỉ xuống ngựa khi đánh quái
        local qbRide = (ModQBang and ModQBang.Config and ModQBang.Config.LuonCuoi ~= false) and 8 or 0
        GAutoAdapter.Config.UseDichTram = (ModQBang.Config.DichTram ~= false)
        GAutoAdapter.Config.UsePhu = (ModQBang.Config.DungPhu ~= false)
        GAutoAdapter.Config.UseXaPhu = (ModQBang.Config.XaPhu == true)
        GAutoAdapter.Config.GameRouteFallback = (ModQBang.Config.DuongGame ~= false)
        GAutoAdapter.Config.RideDist = qbRide
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
    elseif code == "BTD" then
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        -- PHU-01 45m: dùng chung ô "Dùng phù" ở khung Q bang (spec 4.4)
        GAutoAdapter.Config.UsePhu = (not ModQBang) or (not ModQBang.Config) or (ModQBang.Config.DungPhu ~= false)
    else
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
    end
end

local SEQ_DEFAULT_ORDER = { "ATAB", "KC", "TC", "QB", "TN", "SM", "Q12", "LT", "BTD", "CD", "KNS", "CP" }

local SEQ_JOBS = {
    ATAB = {
        bg = false,
        enabled = function()
            return (ModAcTacAcBa and ModAcTacAcBa.Config and (ModAcTacAcBa.Config.EnabledAcTac == true or ModAcTacAcBa.Config.EnabledAcBa == true)) and true or false
        end,
        step = function(nowMs) return ModAcTacAcBa.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("ATAB", rideDist) end,
    },
    KC = {
        bg = false,
        enabled = function()
            return (ModKyCuoc and ModKyCuoc.Config and ModKyCuoc.Config.Enabled == true) and true or false
        end,
        step = function(nowMs) return ModKyCuoc.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("KC", rideDist) end,
    },
    TC = {
        bg = false,
        enabled = function()
            return (ModTucCau and ModTucCau.Config and ModTucCau.Config.Enabled == true) and true or false
        end,
        step = function(nowMs) return ModTucCau.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("TC", rideDist) end,
    },
    QB = {
        bg = false,
        enabled = function()
            return (ModQBang and ModQBang.Config and ModQBang.Config.Enabled) and true or false
        end,
        step = function(nowMs) return ModQBang.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("QB", rideDist) end,
    },
    TN = {
        bg = false,
        enabled = function()
            return (ModThuongNhan and ModThuongNhan.Config and ModThuongNhan.Config.Enabled) and true or false
        end,
        step = function(nowMs) return ModThuongNhan.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("TN", rideDist) end,
    },
    CD = {
        bg = false,
        enabled = function()
            return (ModCheDuoc and ModCheDuoc.Config and ModCheDuoc.Config.Enabled) and true or false
        end,
        step = function(nowMs) return ModCheDuoc.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("CD", rideDist) end,
    },
    SM = {
        bg = false,
        enabled = function()
            return (ModSuMon and ModSuMon.Config and ModSuMon.Config.Enabled) and true or false
        end,
        step = function(nowMs) return ModSuMon.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("SM", rideDist) end,
    },
    Q12 = {
        bg = false,
        enabled = function()
            return (ModQ12 and ModQ12.Config and (ModQ12.Config.Q1 or ModQ12.Config.Q2 or ModQ12.Config.Q3)) and true or false
        end,
        step = function(nowMs) return ModQ12.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("Q12", rideDist) end,
    },
    BTD = {
        bg = false,
        enabled = function()
            return (ModTangBaoDo and ModTangBaoDo.Config and ModTangBaoDo.Config.Enabled) and true or false
        end,
        step = function(nowMs) return ModTangBaoDo.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("BTD", rideDist) end,
    },
    LT = {
        bg = false,
        enabled = function()
            return (ModLinhThu and ModLinhThu.Config and ModLinhThu.Config.Enabled) and true or false
        end,
        step = function(nowMs) return ModLinhThu.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("LT", rideDist) end,
    },
    KNS = {
        bg = true,
        enabled = function()
            local c = ModKyNangSong and ModKyNangSong.Config
            return (c and (c.Enabled or c.KhaiKhoang or c.HaiDuoc or c.TrongTrot)) and true or false
        end,
        step = function(nowMs) return ModKyNangSong.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("KNS", rideDist) end,
    },
    CP = {
        bg = true,
        enabled = function()
            return (ModCauPhuc and ModCauPhuc.Config and ModCauPhuc.Config.Enabled) and true or false
        end,
        step = function(nowMs) return ModCauPhuc.Step(nowMs) end,
        moveCfg = function(rideDist) ApplyMoveCfg("CP", rideDist) end,
    },
}

local function NormalizeSeqOrder(raw)
    local norm, bg = {}, {}
    local seen = {}
    local function add(code)
        if type(code) ~= "string" then return end
        local job = SEQ_JOBS[code]
        if not job or seen[code] then return end
        seen[code] = true
        if job.bg then
            table.insert(bg, code)
        else
            table.insert(norm, code)
        end
    end
    if type(raw) == "table" then
        local n = table.getn(raw)
        for i = 1, n do
            add(raw[i])
        end
    elseif type(raw) == "string" then
        for tok in string.gfind(raw, "[^,%s;]+") do
            add(tok)
        end
    end
    for i = 1, table.getn(SEQ_DEFAULT_ORDER) do
        add(SEQ_DEFAULT_ORDER[i])
    end
    local out = {}
    for i = 1, table.getn(norm) do table.insert(out, norm[i]) end
    for i = 1, table.getn(bg) do table.insert(out, bg[i]) end
    return out
end

local function SeqMapState()
    local Q = KLQuest
    if not (Q and type(Q.IsRealMap) == "function") then
        return true, -1, ""
    end
    local sc = -1
    if KL3DUI and type(KL3DUI.GetScene) == "function" then
        local okS, v = pcall(KL3DUI.GetScene)
        if okS and tonumber(v) ~= nil then sc = tonumber(v) end
    end
    local okR, real = pcall(Q.IsRealMap, sc)
    if not okR then return true, sc, "" end
    local nm = ""
    if type(Q.CurSceneName) == "function" then
        local okN, s = pcall(Q.CurSceneName)
        if okN and type(s) == "string" then nm = s end
    end
    if real == nil then
        return nil, sc, nm
    end
    if real == false then
        -- Tiền Trang (scene 181) là map thật nhưng không có trong KLMapGraph.Scenes
        local isBank = false
        if ModQBang and type(ModQBang.BANK_SCENES) == "table" and ModQBang.BANK_SCENES[sc] then
            isBank = true
        elseif nm ~= "" and type(Q.HasKey) == "function" then
            local okB, hit = pcall(Q.HasKey, nm, { "tiền trang" })
            if okB and hit then isBank = true end
        end
        if isBank then return true, sc, nm end
        return false, sc, nm
    end
    return true, sc, nm
end

local function SafeInstPeek(mod, kind, nowMs)
    if not (KLQuest and type(KLQuest.InstPeek) == "function" and mod) then return false end
    local ok, v = pcall(KLQuest.InstPeek, mod.State, kind, nowMs)
    return ok and v == true
end

local function SafeInstSceneEq(mod, sc)
    if not mod then return false end
    local ok, eq = pcall(function()
        return type(mod.State) == "table" and mod.State.instScene == sc
    end)
    return ok and eq == true
end

local function FindDungeonOwner(sc, nm, nowMs)
    local enAT = ModAcTacAcBa and ModAcTacAcBa.Config and ModAcTacAcBa.Config.EnabledAcTac == true
    local enAB = ModAcTacAcBa and ModAcTacAcBa.Config and ModAcTacAcBa.Config.EnabledAcBa == true
    local enKC = ModKyCuoc and ModKyCuoc.Config and ModKyCuoc.Config.Enabled == true
    local enTC = ModTucCau and ModTucCau.Config and ModTucCau.Config.Enabled == true

    -- 1. AT, AB, KC, TC: chỉ nhận chắc chắn khi State có instScene == scene qua InstPeek
    if enAT and SafeInstSceneEq(ModAcTacAcBa, sc) and SafeInstPeek(ModAcTacAcBa, "AT", nowMs) then return "ATAB", "in_AT" end
    if enAB and SafeInstSceneEq(ModAcTacAcBa, sc) and SafeInstPeek(ModAcTacAcBa, "AB", nowMs) then return "ATAB", "in_AB" end
    if enKC and SafeInstSceneEq(ModKyCuoc, sc) and SafeInstPeek(ModKyCuoc, "KC", nowMs) then return "KC", "in_KC" end
    if enTC and SafeInstSceneEq(ModTucCau, sc) and SafeInstPeek(ModTucCau, "TC", nowMs) then return "TC", "in_TC" end

    -- 2. Q12: Config.Q3 bật và ModQ12.IsQ3Map(KL3DUI) trả true
    if ModQ12 and ModQ12.Config and ModQ12.Config.Q3 and type(ModQ12.IsQ3Map) == "function" then
        local ok, v = pcall(ModQ12.IsQ3Map, KL3DUI)
        if ok and v == true then return "Q12", "in_Q3" end
    end

    -- 3. SM: lastFbScene == scene, hoặc qState.fbIn == scene, hoặc tên map khớp FB_EXIT_BY_NAME
    if SEQ_JOBS.SM.enabled() then
        local ok, hit = pcall(function()
            local st = ModSuMon and ModSuMon.State
            if type(st) == "table" then
                if st.lastFbScene == sc then return true end
                if type(st.qState) == "table" and st.qState.fbIn == sc then return true end
            end
            if nm ~= "" and KLQuest and type(KLQuest.HasKey) == "function"
               and ModSuMon and type(ModSuMon.FB_EXIT_BY_NAME) == "table" then
                local n = table.getn(ModSuMon.FB_EXIT_BY_NAME)
                for i = 1, n do
                    local e = ModSuMon.FB_EXIT_BY_NAME[i]
                    if type(e) == "table" and type(e.keys) == "table" and KLQuest.HasKey(nm, e.keys) then
                        return true
                    end
                end
            end
            return false
        end)
        if ok and hit == true then return "SM", "in_SM" end
    end

    -- 4. QB: State.pb.scene == scene, hoặc tên map khớp ModQBang.INST_NAME_KEYS
    if SEQ_JOBS.QB.enabled() then
        local ok, hit = pcall(function()
            local st = ModQBang and ModQBang.State
            if type(st) == "table" and type(st.pb) == "table" and st.pb.scene == sc then
                return true
            end
            if nm ~= "" and KLQuest and type(KLQuest.HasKey) == "function"
               and ModQBang and type(ModQBang.INST_NAME_KEYS) == "table"
               and KLQuest.HasKey(nm, ModQBang.INST_NAME_KEYS) then
                return true
            end
            return false
        end)
        if ok and hit == true then return "QB", "in_QB" end
    end

    -- 5. AT, AB, KC, TC: InstPeek nhận theo tên (trường hợp nạp lại Lua)
    if enAT and SafeInstPeek(ModAcTacAcBa, "AT", nowMs) then return "ATAB", "in_AT" end
    if enAB and SafeInstPeek(ModAcTacAcBa, "AB", nowMs) then return "ATAB", "in_AB" end
    if enKC and SafeInstPeek(ModKyCuoc, "KC", nowMs) then return "KC", "in_KC" end
    if enTC and SafeInstPeek(ModTucCau, "TC", nowMs) then return "TC", "in_TC" end

    -- 6. LT: KLQuest.InScene(ModLinhThu.SCENE)
    if SEQ_JOBS.LT.enabled() and KLQuest and type(KLQuest.InScene) == "function" and ModLinhThu and ModLinhThu.SCENE ~= nil then
        local ok, v = pcall(KLQuest.InScene, ModLinhThu.SCENE)
        if ok and v == true then return "LT", "in_LT" end
    end

    -- 7. QB nếu bật: nhận mọi phó bản còn lại
    if SEQ_JOBS.QB.enabled() then
        return "QB", "in_QB_khac"
    end
    return nil, nil
end

local function SeqIsHoldingVoucher(nowMs)
    if not (ModThuongNhan and type(ModThuongNhan.DangCamPhieu) == "function") then
        return false
    end
    local ok, v = pcall(ModThuongNhan.DangCamPhieu, nowMs)
    return ok and v == true
end

local function SeqCleanup()
    if KL3DUI and type(KL3DUI.SetAutoTrain) == "function" then
        pcall(KL3DUI.SetAutoTrain, false)
    end
    if KL3DUI and type(KL3DUI.NpcDialogOpen) == "function" and type(KL3DUI.NpcClose) == "function" then
        local okO, isOpen = pcall(KL3DUI.NpcDialogOpen)
        if okO and isOpen then
            pcall(KL3DUI.NpcClose)
        end
    end
    if GAutoAdapter and type(GAutoAdapter.StopMove) == "function" then
        pcall(GAutoAdapter.StopMove)
    end
    if GAutoAdapter and type(GAutoAdapter.QuenKet) == "function" then
        pcall(GAutoAdapter.QuenKet)
    end
    KL3DAuto._ketDuong = nil
end

local function SeqClearRuntime()
    local seq = KL3DAuto.Seq
    if type(seq) ~= "table" then return end
    seq.cur = nil
    seq._prevEnded = nil
    seq._pbWaitLogged = nil
    seq._hetLogged = nil
    seq._tnWarned = nil
end

function KL3DAuto.SeqHetViec()
    local seq = KL3DAuto.Seq
    if type(seq) ~= "table" then return end
    if seq.cur == nil then
        seq._prevEnded = nil
        seq._pbWaitLogged = nil
        return
    end
    SeqCleanup()
    seq.cur = nil
    seq._prevEnded = nil
    seq._pbWaitLogged = nil
    if not seq._hetLogged then
        seq._hetLogged = true
        PbLog("[SEQ] Hết việc.")
    end
end

local function PickSeqByOrder(seq, order, nowMs)
    if SeqIsHoldingVoucher(nowMs) then
        if SEQ_JOBS.TN.enabled() then
            seq._tnWarned = nil
            return "TN", "tn_phieu"
        elseif not seq._tnWarned then
            seq._tnWarned = true
            PbLog("[SEQ] Cảnh báo: đang cầm ngân phiếu nhưng Thương nhân đang tắt.")
        end
    else
        seq._tnWarned = nil
    end
    local fallback = nil
    for i = 1, table.getn(order) do
        local c = order[i]
        local j = SEQ_JOBS[c]
        if j and j.enabled() then
            local skipAt = seq.skipUntil and seq.skipUntil[c]
            if skipAt and nowMs >= skipAt then
                seq.skipUntil[c] = nil
                skipAt = nil
            end
            if not skipAt then
                return c, "order"
            elseif not fallback then
                fallback = c
            end
        end
    end
    if fallback then return fallback, "fallback_wait" end
    return nil, nil
end

function KL3DAuto.PickSeq(nowMs)
    nowMs = tonumber(nowMs) or 0
    KL3DAuto.Seq = KL3DAuto.Seq or {}
    local seq = KL3DAuto.Seq
    local order = NormalizeSeqOrder(seq.order)

    local hasAny = false
    local hasNormal = false
    for i = 1, table.getn(order) do
        local c = order[i]
        local j = SEQ_JOBS[c]
        if j and j.enabled() then
            hasAny = true
            if not j.bg then hasNormal = true end
        end
    end

    local cur = seq.cur
    local curJob = cur and SEQ_JOBS[cur] or nil
    local curOn = (curJob ~= nil and curJob.enabled())

    -- cur còn bật: giữ, trừ trường hợp cur là việc nền và có việc thường đang bật
    if curOn then
        if not curJob.bg or not hasNormal then
            return cur, "giu"
        end
        -- Việc nền đang chạy nhưng có việc thường bật: chỉ chuyển khi qua được A4
        local real, sc, nm = SeqMapState()
        if real == nil then
            return cur, "giu_cho_nap"
        elseif real == false then
            local owner, why = FindDungeonOwner(sc, nm, nowMs)
            if owner then return owner, why end
            return cur, "giu_cho_pb"
        end
        -- Qua được A4 (map thật): chọn mới theo cầm phiếu / order
        local nextCode, nextWhy = PickSeqByOrder(seq, order, nowMs)
        if nextCode then return nextCode, nextWhy end
        return cur, "giu"
    end

    if not hasAny then
        return nil, "SEQ_HET_VIEC"
    end

    local real, sc, nm = SeqMapState()
    if real == nil then
        return nil, "SEQ_CHO_NAP_MAP"
    elseif real == false then
        local owner, why = FindDungeonOwner(sc, nm, nowMs)
        if owner then return owner, why end
        return nil, "SEQ_CHO_RA_PHO_BAN"
    end

    local nextCode, nextWhy = PickSeqByOrder(seq, order, nowMs)
    if nextCode then return nextCode, nextWhy end
    return nil, "SEQ_HET_VIEC"
end

function KL3DAuto.Step(nowMs)
    nowMs = tonumber(nowMs) or 0
    local status = "IDLE"
    if KL3DUI and KL3DUI.IsDead and KL3DUI.IsDead() then
        -- KEEP-01 (mục 6): HP <= 0 liên tục >= 3000 ms mới xác nhận chết; trước đó đứng yên chờ xác nhận
        if KL3DAuto._deadSince == nil or nowMs < KL3DAuto._deadSince then
            KL3DAuto._deadSince = nowMs
        end
        if (nowMs - KL3DAuto._deadSince) < 3000 then
            __KL3D_OUT = "DEAD_CHO_XAC_NHAN"
            return __KL3D_OUT
        end
        __KL3D_OUT = "DEAD"
        -- Sandy 05/12: chết khi đang làm Q bang thì dừng Auto Q (GUI bỏ tick khi thấy QB_DUNG_)
        if ModQBang and ModQBang.Config and ModQBang.Config.Enabled then __KL3D_OUT = "QB_DUNG_CHET" KL3DUI.SetAutoTrain(false) end
        return __KL3D_OUT
    end
    KL3DAuto._deadSince = nil
    if KL3DAuto.Ghost then KL3DAuto.Ghost.now = nowMs end
    if KL3DAuto.Ghost and KL3DAuto.Ghost.on then
        __KL3D_OUT = KL3DAuto.GhostStep(nowMs)
        return __KL3D_OUT
    end
    if KL3DUI and KL3DUI.NmGate and KL3DUI.NmGate(nowMs) then
        __KL3D_OUT = "NM_DANG_NIEM"
        return __KL3D_OUT
    end
    -- Ngựa khi chạy xa (dùng chung ô "Ngựa khi xa > N" của Khai khoáng): Q bang + Kỹ năng sống bật, Thương nhân /
    -- Ác Tặc tắt (Thương nhân chủ ý đi bộ - mục 20.2).
    local kc = ModKyNangSong and ModKyNangSong.Config
    local rideDist = 0
    if kc and kc.UseMount then rideDist = tonumber(kc.MountDist) or 25 end
    GAutoAdapter._ketTick = nil
    GAutoAdapter.Config.RideDist = 0
    GAutoAdapter.Config.StuckTimeoutMs = 4500
    -- Sơ đồ map Tiên nhân chỉ lộ (lua/kl_map_graph.lua): Q bang, Kỹ năng sống, Kỳ Cuộc, Trừng Ác, Sư Môn, Ác Tặc/Ác Bá; Thương nhân giữ dữ liệu GAuto
    GAutoAdapter.Config.UseKLGraph = false
    -- Dịch trạm 3 thành + phù dịch chuyển: hiện chỉ Q bang (Sandy 06/12); thương nhân tự tắt trong GAutoAdapter
    GAutoAdapter.Config.UseDichTram = false
    GAutoAdapter.Config.UsePhu = false
    GAutoAdapter.Config.UseXaPhu = false
    GAutoAdapter.Config.GameRouteFallback = false

    local seq = KL3DAuto.Seq
    local seqOn = (type(seq) == "table" and seq.on == true)
    local ranMod = false
    KL3DAuto._viec = nil

    if seqOn then
        if not KL3DAuto._seqWasOn then
            KL3DAuto._seqWasOn = true
            KL3DAuto._pbStartAt = nil
            KL3DAuto._pbLogState = nil
            KL3DAuto._pbPrevSet = nil
            KL3DAuto._pbPrevPick = nil
            KL3DAuto._pbPrevReason = nil
        end
        local pick, reason = KL3DAuto.PickSeq(nowMs)
        if pick then
            seq._pbWaitLogged = nil
            seq._hetLogged = nil
            if seq.cur ~= pick then
                local prev = seq.cur or seq._prevEnded
                if seq.cur ~= nil then
                    SeqCleanup()
                end
                seq.cur = pick
                seq._prevEnded = nil
                if prev then
                    PbLog("[SEQ] Xong/dừng " .. tostring(prev) .. " -> chạy " .. tostring(pick))
                else
                    PbLog("[SEQ] Chạy " .. tostring(pick))
                end
            end
            local job = SEQ_JOBS[pick]
            job.moveCfg(rideDist)
            ranMod = true
            KL3DAuto._viec = pick
            status = job.step(nowMs)
            -- Khi Q Bang đang chờ/nghỉ (QB_CHO_NHAN_LAI_<N>s) và còn việc khác đang bật: tạm bỏ qua QB để chạy việc tiếp theo
            if pick == "QB" and type(status) == "string" and string.sub(status, 1, 16) == "QB_CHO_NHAN_LAI_" then
                local order = NormalizeSeqOrder(seq.order)
                local hasOther = false
                for i = 1, table.getn(order) do
                    local oc = order[i]
                    local oj = SEQ_JOBS[oc]
                    if oc ~= "QB" and oj and oj.enabled() then
                        local sk = seq.skipUntil and seq.skipUntil[oc]
                        if not sk or nowMs >= sk then hasOther = true break end
                    end
                end
                if hasOther then
                    local waitStr = string.gsub(string.sub(status, 17), "s$", "")
                    local waitSec = tonumber(waitStr) or 60
                    if waitSec < 10 then waitSec = 10 end
                    if waitSec > 600 then waitSec = 600 end
                    seq.skipUntil = seq.skipUntil or {}
                    seq.skipUntil["QB"] = nowMs + (waitSec * 1000)
                    PbLog("[SEQ] Q Bang đang chờ/nghỉ (" .. tostring(waitSec) .. "s) -> tạm chuyển sang việc tiếp theo.")
                    SeqCleanup()
                    seq._prevEnded = "QB (tạm nghỉ)"
                    seq.cur = nil
                end
            end
        elseif reason == "SEQ_HET_VIEC" then
            KL3DAuto.SeqHetViec()
            if not seq._hetLogged then
                seq._hetLogged = true
                PbLog("[SEQ] Hết việc.")
            end
            seq._pbWaitLogged = nil
            status = "SEQ_HET_VIEC"
        else
            if seq.cur ~= nil then
                SeqCleanup()
                seq._prevEnded = seq.cur
                seq.cur = nil
            end
            if reason == "SEQ_CHO_RA_PHO_BAN" and not seq._pbWaitLogged then
                seq._pbWaitLogged = true
                PbLog("[SEQ] Chờ ra khỏi phó bản (không có việc nào nhận phó bản hiện tại).")
            end
            status = tostring(reason or "IDLE")
        end
    else
        if KL3DAuto._seqWasOn then
            KL3DAuto._seqWasOn = false
            SeqClearRuntime()
        end

        local dg, dgReason = nil, nil
        local anyDg = (ModAcTacAcBa and ModAcTacAcBa.Config and (ModAcTacAcBa.Config.EnabledAcTac == true or ModAcTacAcBa.Config.EnabledAcBa == true))
            or (ModKyCuoc and ModKyCuoc.Config and ModKyCuoc.Config.Enabled == true)
            or (ModTucCau and ModTucCau.Config and ModTucCau.Config.Enabled == true)
        if anyDg then
            dg, dgReason = KL3DAuto.PickDungeon(nowMs)
            if dg then
                local logKey = "RUN:" .. dg
                if KL3DAuto._pbLogState ~= logKey then
                    KL3DAuto._pbLogState = logKey
                    if dg == "ATAB" then PbLog("Phó bản: Ác Tặc/Ác Bá nhận lượt chạy.")
                    elseif dg == "KC" then PbLog("Phó bản: Kỳ Cuộc nhận lượt chạy.")
                    elseif dg == "TC" then PbLog("Phó bản: Túc Cầu nhận lượt chạy.")
                    end
                end
            elseif dgReason == "pb_khac" or dgReason == "tn_phieu" then
                local logKey = "WAIT:" .. dgReason
                if KL3DAuto._pbLogState ~= logKey then
                    KL3DAuto._pbLogState = logKey
                    if dgReason == "pb_khac" then
                        PbLog("Phó bản: tạm nhường lượt (đang ở phó bản của việc khác).")
                    elseif dgReason == "tn_phieu" then
                        PbLog("Phó bản: tạm nhường lượt (Thương nhân đang cầm ngân phiếu).")
                    end
                end
            end
        else
            KL3DAuto._pbLogState = nil
            KL3DAuto._pbPrevSet = nil
            KL3DAuto._pbPrevPick = nil
            KL3DAuto._pbPrevReason = nil
        end

        if dg then
            if KL3DAuto._pbStartAt == nil or nowMs < KL3DAuto._pbStartAt then
                KL3DAuto._pbStartAt = nowMs
            end
        elseif KL3DAuto._pbStartAt ~= nil then
            local dt = nowMs - KL3DAuto._pbStartAt
            KL3DAuto._pbStartAt = nil
            if dt > 0 then
                if ModQBang and ModQBang.Config and ModQBang.Config.Enabled and ModQBang.State and ModQBang.State.memoAt ~= nil then
                    ModQBang.State.memoAt = ModQBang.State.memoAt + dt
                end
                if ModSuMon and ModSuMon.Config and ModSuMon.Config.Enabled then
                    CallBuGio(ModSuMon, "SuMon", dt, nowMs)
                end
                if ModTangBaoDo and ModTangBaoDo.Config and ModTangBaoDo.Config.Enabled then
                    CallBuGio(ModTangBaoDo, "TangBaoDo", dt, nowMs)
                end
                if ModQ12 and ModQ12.Config and (ModQ12.Config.Q1 or ModQ12.Config.Q2 or ModQ12.Config.Q3) then
                    CallBuGio(ModQ12, "Q12", dt, nowMs)
                end
                if ModCauPhuc and ModCauPhuc.Config and ModCauPhuc.Config.Enabled then
                    CallBuGio(ModCauPhuc, "CauPhuc", dt, nowMs)
                end
            end
        end

        if dg then
            ranMod = true
            KL3DAuto._viec = dg
            ApplyMoveCfg(dg, rideDist)
            if dg == "ATAB" then
                status = ModAcTacAcBa.Step(nowMs)
            elseif dg == "KC" then
                status = ModKyCuoc.Step(nowMs)
            elseif dg == "TC" then
                status = ModTucCau.Step(nowMs)
            end
        elseif ModQBang and ModQBang.Config.Enabled then
            ranMod = true
            KL3DAuto._viec = "QB"
            ApplyMoveCfg("QB", rideDist)
            status = ModQBang.Step(nowMs)
        elseif ModThuongNhan and ModThuongNhan.Config.Enabled then
            ranMod = true
            KL3DAuto._viec = "TN"
            ApplyMoveCfg("TN", rideDist)
            status = ModThuongNhan.Step(nowMs)
        elseif ModKyNangSong and (ModKyNangSong.Config.Enabled or ModKyNangSong.Config.KhaiKhoang or ModKyNangSong.Config.HaiDuoc or ModKyNangSong.Config.TrongTrot) then
            ranMod = true
            KL3DAuto._viec = "KNS"
            ApplyMoveCfg("KNS", rideDist)
            status = ModKyNangSong.Step(nowMs)
        elseif ModCheDuoc and ModCheDuoc.Config and ModCheDuoc.Config.Enabled then
            ranMod = true
            KL3DAuto._viec = "CD"
            -- FIX-21b: Chế Dược là module Kỹ năng sống, đặt ngay sau ModKyNangSong (trước các module nhiệm vụ/tuần tra)
            ApplyMoveCfg("CD", rideDist)
            status = ModCheDuoc.Step(nowMs)
        elseif ModTrungAc and ModTrungAc.Config.Enabled then
            ranMod = true
            KL3DAuto._viec = "TA"
            -- Trừng Ác (06/12, demo): đi liên map theo sơ đồ Tiên nhân chỉ lộ
            ApplyMoveCfg("TA", rideDist)
            status = ModTrungAc.Step(nowMs)
        elseif ModSuMon and ModSuMon.Config.Enabled then
            ranMod = true
            KL3DAuto._viec = "SM"
            -- Quest Sư Môn (06/12, demo)
            ApplyMoveCfg("SM", rideDist)
            status = ModSuMon.Step(nowMs)
        elseif ModChinhTuyen and ModChinhTuyen.Config.Enabled then
            ranMod = true
            KL3DAuto._viec = "CT"
            -- Lv28-40 (06/12, demo): theo sổ Q, gọi Kỳ Cuộc / Ác Bá / Ác Tặc
            ApplyMoveCfg("CT", rideDist)
            status = ModChinhTuyen.Step(nowMs)
        elseif ModQ12 and (ModQ12.Config.Q1 or ModQ12.Config.Q2 or ModQ12.Config.Q3) then
            ranMod = true
            KL3DAuto._viec = "Q12"
            -- Q1 / Q2 Tô Châu (06/12, demo)
            ApplyMoveCfg("Q12", rideDist)
            status = ModQ12.Step(nowMs)
        elseif ModCauPhuc and ModCauPhuc.Config.Enabled then
            ranMod = true
            KL3DAuto._viec = "CP"
            -- Cầu Phúc (06/12, demo)
            ApplyMoveCfg("CP", rideDist)
            status = ModCauPhuc.Step(nowMs)
        elseif ModLinhThu and ModLinhThu.Config.Enabled then
            ranMod = true
            KL3DAuto._viec = "LT"
            -- Linh Thú - Dã Trư ở Nha Môn (06/12, demo)
            ApplyMoveCfg("LT", rideDist)
            status = ModLinhThu.Step(nowMs)
        elseif ModTangBaoDo and ModTangBaoDo.Config.Enabled then
            ranMod = true
            KL3DAuto._viec = "BTD"
            -- Mở Tàng Bảo Đồ (06/12, demo)
            ApplyMoveCfg("BTD", rideDist)
            status = ModTangBaoDo.Step(nowMs)
        end
    end
    if ranMod then KL3DAuto._nmModAt = nowMs end
    status = CanhKetDuong(status, nowMs)
    __KL3D_OUT = tostring(status)
    return __KL3D_OUT
end

-- QB-21: Trả mã việc đang chạy gần nhất (hoặc "") qua __KL3D_OUT.
function KL3DAuto.ViecDangChay()
    local seq = KL3DAuto.Seq
    local code = nil
    if type(seq) == "table" and seq.on == true then
        if type(seq.cur) == "string" and seq.cur ~= "" then
            code = seq.cur
        end
    elseif type(KL3DAuto._viec) == "string" and KL3DAuto._viec ~= "" then
        code = KL3DAuto._viec
    end
    __KL3D_OUT = code or ""
    return __KL3D_OUT
end

-- QB-21: Tự gỡ khi đứng im; chỉ đụng việc đang chạy, không gọi Reset(), không đổi Seq.cur hay bật/tắt việc nào.
function KL3DAuto.TuGo(nowMs)
    nowMs = tonumber(nowMs) or 0
    local code = ""
    pcall(function() code = KL3DAuto.ViecDangChay() end)
    pcall(SeqCleanup)
    pcall(function()
        if code == "QB" then
            if ModQBang and type(ModQBang.TuGoDungIm) == "function" then
                ModQBang.TuGoDungIm(nowMs)
            end
        elseif code == "TN" then
            if ModThuongNhan and type(ModThuongNhan.ResetTam) == "function" then
                ModThuongNhan.ResetTam()
            end
        elseif code == "KNS" then
            if ModKyNangSong then
                if type(ModKyNangSong.ResetKhoangDuoc) == "function" then ModKyNangSong.ResetKhoangDuoc() end
                if type(ModKyNangSong.ResetTrongTrotTam) == "function" then ModKyNangSong.ResetTrongTrotTam() end
            end
        elseif code ~= "" then
            -- R3: chỉ xoá hàng đợi dở và các trường đi kèm đúng như từng module tự bỏ hàng đợi;
            -- module không có hàng đợi (CD) chỉ làm bước chung SeqCleanup. Không xoá lượt, vòng, Q đang giữ.
            local m = nil
            local extra = nil
            local clearQ = true
            if code == "Q12" then
                m = ModQ12
                extra = { "pending", "activeOp", "clickAt" }
            elseif code == "SM" then
                m = ModSuMon
                extra = { "accepting", "returning", "retGoneAt", "returnIdx", "stopReason" }
            elseif code == "KC" then
                m = ModKyCuoc
                extra = { "clickAt" }
            elseif code == "TC" then
                m = ModTucCau
                extra = { "clickAt" }
            elseif code == "TA" then
                m = ModTrungAc
                extra = { "accepting" }
            elseif code == "CT" then
                m = ModChinhTuyen
            elseif code == "CP" then
                m = ModCauPhuc
                extra = { "clickAt" }
            elseif code == "LT" then
                m = ModLinhThu
                extra = { "clickAt" }
            elseif code == "BTD" then
                m = ModTangBaoDo
                extra = { "pendingAccept", "pendingReturn" }
            elseif code == "ATAB" then
                m = ModAcTacAcBa
                clearQ = false
                extra = { "clickQ", "clickQi", "clickQAt", "npcWaitUntil", "npcWaitLog" }
            end
            if type(m) == "table" and type(m.State) == "table" then
                local st = m.State
                if clearQ then
                    st.q = nil
                    st.qi = nil
                    st.qAt = nil
                    st.qWait = nil
                    st.qTag = nil
                end
                if extra then
                    for i = 1, table.getn(extra) do
                        st[extra[i]] = nil
                    end
                end
            end
        end
    end)
    __KL3D_OUT = tostring(code or "") .. "|OK"
    return __KL3D_OUT
end

-- Đọc toàn bộ dữ liệu "Tiên nhân chỉ lộ" của mọi scene (DataPool:GetAutoSearchSceneStartEnd/Item),
-- ghi %TEMP%\kl_map_graph_raw.txt: "sid|tênScene|idx|x|y|tên|phụ|loại|ưuTiên|v8". Chỉ đọc.
function KL3DAuto.MapGraphDump()
    local d = nil
    pcall(function() d = os.getenv("TEMP") or os.getenv("TMP") end)
    if not d or d == "" then return "NO_TEMP" end
    local bs = string.char(92)
    if string.sub(d, -1) ~= bs then d = d .. bs end
    local f = io.open(d .. "kl_map_graph_raw.txt", "w")
    if not f then return "NO_FILE" end
    local nScene, nRow = 0, 0
    local NL = string.char(10)
    for sid = 0, 1100 do
        local a, b = nil, nil
        pcall(function() a, b = DataPool:GetAutoSearchSceneStartEnd(sid) end)
        a = tonumber(a) b = tonumber(b)
        if a and b and b >= a and a >= 0 then
            local sn = ""
            pcall(function() sn = tostring(GetCurrentSceneNameById(sid) or "") end)
            f:write("#S|" .. sid .. "|" .. sn .. "|" .. a .. "|" .. b .. NL)
            nScene = nScene + 1
            local cnt = b - a + 1
            if cnt > 600 then cnt = 600 end
            for j = 1, cnt do
                local r = nil
                pcall(function() r = { DataPool:GetAutoSearchSceneItem(sid, j) } end)
                if r and r[1] and tonumber(r[1]) and tonumber(r[1]) >= 0 then
                    f:write(sid .. "|" .. sn .. "|" .. tostring(r[1]) .. "|" .. tostring(r[2]) .. "|" .. tostring(r[3]) .. "|"
                        .. tostring(r[4]) .. "|" .. tostring(r[5]) .. "|" .. tostring(r[6]) .. "|" .. tostring(r[7]) .. "|" .. tostring(r[8]) .. NL)
                    nRow = nRow + 1
                end
            end
        end
    end
    f:write("#END scenes=" .. nScene .. " rows=" .. nRow .. NL)
    f:close()
    return "OK scenes=" .. nScene .. " rows=" .. nRow
end
-- Đã xuất xong (05/12 17:39 -> lua/kl_map_graph.lua). Muốn xuất lại: đặt KL3DAuto.DumpMapGraphNow = true rồi nạp lại.
if KL3DAuto.DumpMapGraphNow then
    KL3DAuto.DumpMapGraphNow = nil
    local _, rp = pcall(KL3DAuto.MapGraphDump)
    if GAutoAdapter and GAutoAdapter.Log then GAutoAdapter.Log("Do so do map: " .. tostring(rp)) end
end

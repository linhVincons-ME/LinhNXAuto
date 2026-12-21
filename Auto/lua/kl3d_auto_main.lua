-- ============================================================================
-- Vòng điều phối theo thứ tự ưu tiên: Q bang hội > Thương nhân > Kỹ năng sống > Kỳ Cuộc > Trừng Ác > Sư Môn > Lv28-40 > Q1/Q2 Tô Châu > Cầu Phúc > Linh Thú > Tàng Bảo Đồ > Ác Tặc/Ác Bá
-- Chỉ chạy MỘT module mỗi chu kỳ (bản cũ chạy cả 3 cùng lúc => tranh nhau lệnh di chuyển).
-- KL3DAuto.Step(nowMs) trả trạng thái qua __KL3D_OUT để hiện ở cột "T.Thái".
-- ============================================================================
KL3DAuto = KL3DAuto or {}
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

function KL3DAuto.Step(nowMs)
    nowMs = tonumber(nowMs) or 0
    local status = "IDLE"
    if KL3DUI and KL3DUI.IsDead and KL3DUI.IsDead() then
        __KL3D_OUT = "DEAD"
        -- Sandy 05/12: chết khi đang làm Q bang thì dừng Auto Q (GUI bỏ tick khi thấy QB_DUNG_)
        if ModQBang and ModQBang.Config.Enabled then __KL3D_OUT = "QB_DUNG_CHET" KL3DUI.SetAutoTrain(false) end
        return __KL3D_OUT
    end
    if KL3DAuto.Ghost then KL3DAuto.Ghost.now = nowMs end
    if KL3DAuto.Ghost and KL3DAuto.Ghost.on then
        __KL3D_OUT = KL3DAuto.GhostStep(nowMs)
        return __KL3D_OUT
    end
    -- Ngựa khi chạy xa (dùng chung ô "Ngựa khi xa > N" của Khai khoáng): Q bang + Kỹ năng sống bật, Thương nhân /
    -- Ác Tặc tắt (Thương nhân chủ ý đi bộ - mục 20.2).
    local kc = ModKyNangSong and ModKyNangSong.Config
    local rideDist = 0
    if kc and kc.UseMount then rideDist = tonumber(kc.MountDist) or 25 end
    GAutoAdapter.Config.RideDist = 0
    GAutoAdapter.Config.StuckTimeoutMs = 4500
    -- Sơ đồ map Tiên nhân chỉ lộ (lua/kl_map_graph.lua): Q bang, Kỹ năng sống, Kỳ Cuộc, Trừng Ác, Sư Môn, Ác Tặc/Ác Bá; Thương nhân giữ dữ liệu GAuto
    GAutoAdapter.Config.UseKLGraph = false
    -- Dịch trạm 3 thành + phù dịch chuyển: hiện chỉ Q bang (Sandy 06/12); thương nhân tự tắt trong GAutoAdapter
    GAutoAdapter.Config.UseDichTram = false
    GAutoAdapter.Config.UsePhu = false
    GAutoAdapter.Config.UseXaPhu = false
    GAutoAdapter.Config.GameRouteFallback = false
    if ModQBang and ModQBang.Config.Enabled then
        GAutoAdapter.Config.UseKLGraph = true
        -- Sandy 06/12 22:49 "chạy trả nhiệm vụ thì cứ lên ngựa": Q bang gọi ngựa cho mọi quãng chạy > 8 ô (không chờ
        -- ngưỡng "Ngựa khi xa" của Khai khoáng); chỉ xuống ngựa khi đánh quái
        if ModQBang.Config.LuonCuoi ~= false then rideDist = 8 else rideDist = 0 end
        GAutoAdapter.Config.UseDichTram = (ModQBang.Config.DichTram ~= false)
        GAutoAdapter.Config.UsePhu = (ModQBang.Config.DungPhu ~= false)
        GAutoAdapter.Config.UseXaPhu = (ModQBang.Config.XaPhu == true)
        GAutoAdapter.Config.GameRouteFallback = (ModQBang.Config.DuongGame ~= false)
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        status = ModQBang.Step(nowMs)
    elseif ModThuongNhan and ModThuongNhan.Config.Enabled then
        status = ModThuongNhan.Step(nowMs)
    elseif ModKyNangSong and (ModKyNangSong.Config.Enabled or ModKyNangSong.Config.KhaiKhoang or ModKyNangSong.Config.HaiDuoc or ModKyNangSong.Config.TrongTrot) then
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModKyNangSong.Step(nowMs)
    elseif ModCheDuoc and ModCheDuoc.Config and ModCheDuoc.Config.Enabled then
        -- FIX-21b: Chế Dược là module Kỹ năng sống, đặt ngay sau ModKyNangSong (trước các module nhiệm vụ/tuần tra)
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModCheDuoc.Step(nowMs)
    elseif ModKyCuoc and ModKyCuoc.Config.Enabled then
        -- Kỳ Cuộc: sự kiện theo giờ nên xếp trước các Q lặp
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModKyCuoc.Step(nowMs)
    elseif ModTucCau and ModTucCau.Config.Enabled then
        -- Túc Cầu (TC-1, theo iAuto)
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModTucCau.Step(nowMs)
    elseif ModTrungAc and ModTrungAc.Config.Enabled then
        -- Trừng Ác (06/12, demo): đi liên map theo sơ đồ Tiên nhân chỉ lộ
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModTrungAc.Step(nowMs)
    elseif ModAcTacAcBa and ModAcTacAcBa.ShouldRunNow and ModAcTacAcBa.ShouldRunNow() then
        -- 47e: Ác Tặc / Ác Bá đúng giờ (hoặc đang trong phó bản) chen trước Sư Môn và các Q lặp
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModAcTacAcBa.Step(nowMs)
    elseif ModSuMon and ModSuMon.Config.Enabled then
        -- Quest Sư Môn (06/12, demo)
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModSuMon.Step(nowMs)
    elseif ModChinhTuyen and ModChinhTuyen.Config.Enabled then
        -- Lv28-40 (06/12, demo): theo sổ Q, gọi Kỳ Cuộc / Ác Bá / Ác Tặc
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModChinhTuyen.Step(nowMs)
    elseif ModQ12 and (ModQ12.Config.Q1 or ModQ12.Config.Q2 or ModQ12.Config.Q3) then
        -- Q1 / Q2 Tô Châu (06/12, demo)
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModQ12.Step(nowMs)
    elseif ModCauPhuc and ModCauPhuc.Config.Enabled then
        -- Cầu Phúc (06/12, demo)
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModCauPhuc.Step(nowMs)
    elseif ModLinhThu and ModLinhThu.Config.Enabled then
        -- Linh Thú - Dã Trư ở Nha Môn (06/12, demo)
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModLinhThu.Step(nowMs)
    elseif ModTangBaoDo and ModTangBaoDo.Config.Enabled then
        -- Mở Tàng Bảo Đồ (06/12, demo)
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        -- PHU-01 45m: dùng chung ô "Dùng phù" ở khung Q bang (spec 4.4)
        GAutoAdapter.Config.UsePhu = (not ModQBang) or (not ModQBang.Config) or (ModQBang.Config.DungPhu ~= false)
        status = ModTangBaoDo.Step(nowMs)
    elseif ModAcTacAcBa and (ModAcTacAcBa.Config.EnabledAcTac or ModAcTacAcBa.Config.EnabledAcBa) then
        -- 06/12: Ác Tặc / Ác Bá cũng đi liên map theo sơ đồ Tiên nhân chỉ lộ (trước đây dữ liệu GAuto)
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModAcTacAcBa.Step(nowMs)
    end
    __KL3D_OUT = tostring(status)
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
    local okp, rp = pcall(KL3DAuto.MapGraphDump)
    if GAutoAdapter and GAutoAdapter.Log then GAutoAdapter.Log("Do so do map: " .. tostring(rp)) end
end

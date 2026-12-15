-- ============================================================================
-- Vòng điều phối theo thứ tự ưu tiên: Q bang hội > Thương nhân > Kỹ năng sống > Kỳ Cuộc > Trừng Ác > Sư Môn > Lv28-40 > Q1/Q2 Tô Châu > Cầu Phúc > Linh Thú > Tàng Bảo Đồ > Ác Tặc/Ác Bá
-- Chỉ chạy MỘT module mỗi chu kỳ (bản cũ chạy cả 3 cùng lúc => tranh nhau lệnh di chuyển).
-- KL3DAuto.Step(nowMs) trả trạng thái qua __KL3D_OUT để hiện ở cột "T.Thái".
-- ============================================================================
KL3DAuto = KL3DAuto or {}
function KL3DAuto.Init()
    if GAutoAdapter and GAutoAdapter.Log then GAutoAdapter.Log("KL3DAuto Ready") end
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
    elseif ModKyCuoc and ModKyCuoc.Config.Enabled then
        -- Kỳ Cuộc (06/12, demo): sự kiện theo giờ nên xếp trước các Q lặp
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModKyCuoc.Step(nowMs)
    elseif ModTrungAc and ModTrungAc.Config.Enabled then
        -- Trừng Ác (06/12, demo): đi liên map theo sơ đồ Tiên nhân chỉ lộ
        GAutoAdapter.Config.UseRunFast = (KL3DAuto and KL3DAuto.RunFast == true) or false
        GAutoAdapter.Config.RideDist = rideDist
        GAutoAdapter.Config.UseKLGraph = true
        GAutoAdapter.Config.UseDichTram = true
        status = ModTrungAc.Step(nowMs)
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

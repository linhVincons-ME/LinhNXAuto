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

-- ============================================================================
-- Dò dữ liệu đi liên map của game (05/12, Sandy: "dựa trên tiên nhân chỉ lộ và các npc di chuyển").
-- Chỉ ĐỌC: gọi các hàm Lua của game (GetAutoSearchScene*, GetCurrentSceneNameById), liệt kê tên toàn cục
-- liên quan tìm đường, ghi ra %TEMP%\kl3d_map_probe.txt. Chạy 1 lần mỗi lần nạp bản này.
-- ============================================================================
function KL3DAuto.MapProbe()
    local d = nil
    pcall(function() d = os.getenv("TEMP") or os.getenv("TMP") end)
    if not d or d == "" then return "NO_TEMP" end
    local bs = string.char(92)
    if string.sub(d, -1) ~= bs then d = d .. bs end
    local f = io.open(d .. "kl3d_map_probe.txt", "w")
    if not f then return "NO_FILE" end
    local function W(s) f:write(tostring(s) .. "\n") end
    local function Call(name, a, b, c)
        local fn = _G[name]
        if type(fn) ~= "function" then return "NOFN" end
        local r = nil
        local ok, err = pcall(function() r = { fn(a, b, c) } end)
        if not ok then return "ERR " .. tostring(err) end
        local parts = {}
        local n = table.getn(r)
        for i = 1, n do table.insert(parts, type(r[i]) .. ":" .. tostring(r[i])) end
        return "n=" .. n .. " " .. table.concat(parts, " | ")
    end
    W("scene=" .. Call("GetSceneID") .. " name=" .. Call("GetCurrentSceneName"))
    W("== GetAutoSearchSceneCount")
    W(Call("GetAutoSearchSceneCount"))
    local cnt = 0
    pcall(function() cnt = tonumber(GetAutoSearchSceneCount()) or 0 end)
    if cnt > 400 then cnt = 400 end
    W("== GetAutoSearchSceneItem(i) / StartEnd(i), cnt=" .. cnt)
    for i = 0, cnt do
        W(i .. " item=" .. Call("GetAutoSearchSceneItem", i) .. " || se=" .. Call("GetAutoSearchSceneStartEnd", i))
    end
    W("== GetAutoSearchSceneItem(0, j)")
    for j = 0, 5 do W("0," .. j .. " " .. Call("GetAutoSearchSceneItem", 0, j)) end
    W("== GetCurrentSceneNameById(id)")
    for id = 0, 1100 do
        local nm = nil
        pcall(function() nm = GetCurrentSceneNameById(id) end)
        if nm and tostring(nm) ~= "" then W(id .. "=" .. tostring(nm)) end
    end
    W("== _G names (Search/Guide/Path/Map/Transport/Teleport/Scene/Fly)")
    local keys = {}
    for k, v in pairs(_G) do
        if type(k) == "string" then
            local lk = string.lower(k)
            if string.find(lk, "search") or string.find(lk, "guide") or string.find(lk, "path") or string.find(lk, "map")
               or string.find(lk, "transport") or string.find(lk, "teleport") or string.find(lk, "scene") or string.find(lk, "fly")
               or string.find(lk, "chilu") or string.find(lk, "zhilu") or string.find(lk, "autorun") then
                table.insert(keys, k .. " (" .. type(v) .. ")")
            end
        end
    end
    table.sort(keys)
    for _, k in ipairs(keys) do W(k) end
    -- Bytecode các hàm giao diện tìm đường (đọc hằng số chuỗi để biết hàm game nào được gọi)
    local names = { "AutoSearch_OnEvent", "AutoSearch_UpdateFrame", "AutoSearch_Open", "AutoSearch_OnLoad", "AutoSearch_XEnter",
        "OpenAutoSearch", "Do_OpenAutoSearch", "SceneMap_GotoDirectly", "SceneMap_GM_GotoPos", "SceneMap_OnEvent", "SceneMap_Update",
        "SceneMap_UpdateInfo", "SceneTrans_OnEvent", "SceneTrans_OnLoad", "LargeMap_Qiehuan_Clicked", "LargeMap_OnEvent", "LargeMap_Show",
        "MiniMap_LiebiaoFunc", "AddEnterSceneInfo", "UpdateCurrentSceneType" }
    W("== DataPool:GetAutoSearch*")
    local function DP(name, a, b, c)
        local fn = DataPool and DataPool[name]
        if type(fn) ~= "function" then return "NOFN" end
        local r = nil
        local ok, err = pcall(function() r = { fn(DataPool, a, b, c) } end)
        if not ok then return "ERR " .. tostring(err) end
        local parts = {}
        for i = 1, table.getn(r) do table.insert(parts, type(r[i]) .. ":" .. tostring(r[i])) end
        return "n=" .. table.getn(r) .. " " .. table.concat(parts, " | ")
    end
    W("Count() " .. DP("GetAutoSearchSceneCount"))
    W("GetAutoSearch() " .. DP("GetAutoSearch"))
    W("Priority() " .. DP("GetAutoSearchPriority"))
    for i = 0, 3 do W("GetAutoSearch(" .. i .. ") " .. DP("GetAutoSearch", i)) end
    for i = 0, 3 do W("Priority(" .. i .. ") " .. DP("GetAutoSearchPriority", i)) end
    local sc = 0
    pcall(function() sc = tonumber(DataPool:GetAutoSearchSceneCount()) or 0 end)
    W("sceneCount=" .. sc)
    local lim = sc if lim > 800 then lim = 800 end
    for i = 0, lim do
        W("SE(" .. i .. ") " .. DP("GetAutoSearchSceneStartEnd", i) .. " || I(" .. i .. ") " .. DP("GetAutoSearchSceneItem", i))
    end
    for i = 0, 3 do for j = 0, 3 do W("I(" .. i .. "," .. j .. ") " .. DP("GetAutoSearchSceneItem", i, j)) end end
    W("== tables having AutoSearch*/Scene* methods")
    for k, v in pairs(_G) do
        local cands = {}
        if type(v) == "table" then table.insert(cands, v) end
        local okm, mt = pcall(getmetatable, v)
        if okm and type(mt) == "table" then
            table.insert(cands, mt)
            if type(mt.__index) == "table" then table.insert(cands, mt.__index) end
        end
        for _, t in ipairs(cands) do
            for mk, mv in pairs(t) do
                if type(mk) == "string" then
                    local l2 = string.lower(mk)
                    if string.find(l2, "autosearch") or string.find(l2, "scenepos") or string.find(l2, "transport") or string.find(l2, "worldmap") then
                        W(tostring(k) .. "." .. mk .. " (" .. type(mv) .. ")")
                    end
                end
            end
        end
    end
    W("== AutoSearch_Env keys")
    if type(AutoSearch_Env) == "table" then
        for ek, ev in pairs(AutoSearch_Env) do W(tostring(ek) .. " (" .. type(ev) .. ")") end
    end
    W("== dump")
    for _, nm in ipairs(names) do
        local fn = _G[nm]
        if type(fn) == "function" then
            local okd, code = pcall(string.dump, fn)
            if okd and code then
                local g = io.open(d .. "kl3d_dump_" .. nm .. ".luac", "wb")
                if g then g:write(code) g:close() end
                W(nm .. " dump " .. string.len(code))
            else
                W(nm .. " C/khong dump: " .. tostring(code))
            end
        end
    end
    f:close()
    return "OK"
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

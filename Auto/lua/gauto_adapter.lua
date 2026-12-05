-- ============================================================================
-- Tệp: lua/gauto_adapter.lua
-- Chuẩn: Lua 5.0.1 (KL3DClient.exe) — không dùng #, %, gmatch, select
-- Lớp ánh xạ GAuto -> Lua API Kiếm Long: thông tin nhân vật, chuẩn hóa tọa độ,
-- di chuyển liên bản đồ theo bảng auto_paths (GAuto MOVE_LONG_PATH) và chống kẹt.
-- ============================================================================

GAutoAdapter = GAutoAdapter or {}
GAutoAdapter.Config = {
    TickIntervalMs = 180,
    StuckTimeoutMs = 4500,   -- đứng yên quá thời gian này khi chưa tới đích => coi là kẹt
    MoveTolerance  = 2.0,
    GateTolerance  = 3.0,
    MaxMapHops     = 12,
    UseRunFast     = false,  -- dùng khinh công môn phái khi chạy đường dài (RunFastTN)
    RideDist       = 0,      -- > 0: MoveTo tự lên ngựa khi xa hơn số ô này hoặc khác bản đồ (KL3DAuto.Step đặt)
    UseKLGraph     = false,  -- true: tìm đường liên map theo sơ đồ Tiên nhân chỉ lộ (KLMapGraph) (KL3DAuto.Step đặt)
}
GAutoAdapter._mv = { x = 0, y = 0, scene = -1, since = nil, lastCmd = nil, destKey = "", stuckCount = 0 }

local function SafeCall(fn, a1, a2, a3)
    if type(fn) ~= "function" then return false, nil end
    local ok, r1, r2, r3, r4 = pcall(fn, a1, a2, a3)
    if not ok then return false, nil end
    return true, r1, r2, r3, r4
end

function GAutoAdapter.IsInGame()
    if Player == nil or type(GetSceneID) ~= "function" then return false end
    local ok, name = pcall(function() return Player:GetName() end)
    if not ok or not name or name == "" then return false end
    local okScene, sceneId = SafeCall(GetSceneID)
    return okScene and sceneId ~= nil and sceneId >= 0
end

function GAutoAdapter.GetPlayerInfo()
    if not GAutoAdapter.IsInGame() then return nil end
    local info = {
        Name = "", Level = 0, Menpai = -1,
        HP = 0, MaxHP = 1, HPPercent = 0,
        MP = 0, MaxMP = 1, MPPercent = 0,
        Vigor = 0, Energy = 0,
        X = 0, Y = 0, SceneID = -1, SceneName = "", ActionState = "IDLE",
    }
    pcall(function() info.Name = Player:GetName() or "" end)
    pcall(function() info.Level = tonumber(Player:GetData("LEVEL")) or 0 end)
    pcall(function() info.Menpai = tonumber(Player:GetData("MEMPAI")) or -1 end)
    pcall(function()
        info.HP = tonumber(Player:GetData("HP")) or 0
        info.MaxHP = tonumber(Player:GetData("MAXHP")) or 1
        if info.MaxHP > 0 then info.HPPercent = (info.HP * 100.0) / info.MaxHP end
    end)
    pcall(function()
        info.MP = tonumber(Player:GetData("MP")) or 0
        info.MaxMP = tonumber(Player:GetData("MAXMP")) or 1
        if info.MaxMP > 0 then info.MPPercent = (info.MP * 100.0) / info.MaxMP end
    end)
    pcall(function() info.Vigor = tonumber(Player:GetData("VIGOR")) or 0 end)
    pcall(function() info.Energy = tonumber(Player:GetData("ENERGY")) or 0 end)
    pcall(function()
        local x, y
        if KL3DUI and KL3DUI.GetPos then
            x, y = KL3DUI.GetPos()
        else
            x, y = Player:GetPos()
            x = (tonumber(x) or 0) / 1.6
            y = (tonumber(y) or 0) / 1.6
        end
        info.X = math.floor((tonumber(x) or 0) * 100 + 0.5) / 100
        info.Y = math.floor((tonumber(y) or 0) * 100 + 0.5) / 100
    end)
    pcall(function() info.SceneID = tonumber(GetSceneID()) or -1 end)
    if type(GetCurrentSceneName) == "function" then
        pcall(function() info.SceneName = GetCurrentSceneName() or "" end)
    end
    return info
end

function GAutoAdapter.Distance(x1, y1, x2, y2)
    local dx = (x2 or 0) - (x1 or 0)
    local dy = (y2 or 0) - (y1 or 0)
    return math.sqrt(dx * dx + dy * dy)
end

function GAutoAdapter.NormalizeCoords(x, y)
    local nx = math.floor((tonumber(x) or 0) + 0.5)
    local ny = math.floor((tonumber(y) or 0) + 0.5)
    if nx < 1 then nx = 1 end
    if ny < 1 then ny = 1 end
    if type(GetSceneSize) == "function" then
        local ok, w, h = SafeCall(GetSceneSize)
        if ok and tonumber(w) and tonumber(h) and tonumber(w) > 4 and tonumber(h) > 4 then
            if nx > tonumber(w) - 2 then nx = tonumber(w) - 2 end
            if ny > tonumber(h) - 2 then ny = tonumber(h) - 2 end
        end
    end
    return nx, ny
end

--- Bảng cạnh dùng để tìm đường. Config.UseKLGraph (Q bang + Kỹ năng sống) = dùng sơ đồ Kiếm Long lấy từ
--- "Tiên nhân chỉ lộ" (lua/kl_map_graph.lua) trước; GAuto chỉ còn bổ sung cổng NPC (vào thành bang...) và
--- cạnh của scene mà Tiên nhân chỉ lộ không có. Thương nhân (UseKLGraph = false) giữ nguyên dữ liệu GAuto.
GAutoAdapter._edgeCache = nil
function GAutoAdapter.GetEdges()
    local useKL = GAutoAdapter.Config.UseKLGraph and KLMapGraph and KLMapGraph.Gates
    local key = useKL and "KL" or "GA"
    local c = GAutoAdapter._edgeCache
    if c and c.key == key then return c.list end
    local list = {}
    if useKL then
        local names = KLMapGraph.Scenes or {}
        for _, g in ipairs(KLMapGraph.Gates) do
            table.insert(list, { mapid = g[1], gateposx = g[2], gateposy = g[3], tomapid = g[4], gatetype = "kl",
                mapname = names[g[1]] or tostring(g[1]), tomapname = names[g[4]] or tostring(g[4]), label = g[5] })
        end
    end
    if GAutoSpecs and GAutoSpecs.AutoPaths then
        local known = (useKL and KLMapGraph.Known) or {}
        for _, e in ipairs(GAutoSpecs.AutoPaths) do
            if e.gatetype == "npc" or not known[e.mapid] then table.insert(list, e) end
        end
    end
    GAutoAdapter._edgeCache = { key = key, list = list }
    return list
end

function GAutoAdapter.FindPathBetweenMaps(fromMapId, toMapId)
    if fromMapId == toMapId then return {} end
    local edges = GAutoAdapter.GetEdges()
    if table.getn(edges) == 0 then return nil end
    local queue = { { map = fromMapId, path = {} } }
    local visited = { [fromMapId] = true }
    while table.getn(queue) > 0 do
        local cur = table.remove(queue, 1)
        if table.getn(cur.path) < GAutoAdapter.Config.MaxMapHops then
            for _, edge in ipairs(edges) do
                if edge.mapid == cur.map and not visited[edge.tomapid] then
                    local nextPath = {}
                    for i, step in ipairs(cur.path) do nextPath[i] = step end
                    table.insert(nextPath, edge)
                    if edge.tomapid == toMapId then return nextPath end
                    visited[edge.tomapid] = true
                    table.insert(queue, { map = edge.tomapid, path = nextPath })
                end
            end
        end
    end
    return nil
end

-- Theo dõi đứng yên để phát hiện kẹt
local function TrackStuck(p, destKey, nowMs)
    local mv = GAutoAdapter._mv
    if mv.destKey ~= destKey then
        mv.destKey = destKey
        mv.since = nowMs
        mv.stuckCount = 0
        mv.lastCmd = nil
    end
    if mv.scene ~= p.SceneID or GAutoAdapter.Distance(mv.x, mv.y, p.X, p.Y) > 0.8 then
        mv.x, mv.y, mv.scene = p.X, p.Y, p.SceneID
        mv.since = nowMs
        return false
    end
    if mv.since == nil or nowMs < mv.since then mv.since = nowMs end
    if (nowMs - mv.since) >= GAutoAdapter.Config.StuckTimeoutMs then
        mv.since = nowMs
        mv.stuckCount = mv.stuckCount + 1
        return true
    end
    return false
end

local function IssueRun(x, y, scene, nowMs, force)
    local mv = GAutoAdapter._mv
    -- Không spam lệnh chạy mỗi chu kỳ (làm nhân vật khựng): chỉ gửi lại khi kẹt hoặc sau 3 giây
    if not force and mv.lastCmd and nowMs >= mv.lastCmd and (nowMs - mv.lastCmd) < 3000 then return true end
    mv.lastCmd = nowMs
    if GAutoAdapter.Config.UseRunFast and KL3DUI and KL3DUI.UseRunFastSkill then
        pcall(KL3DUI.UseRunFastSkill, nowMs)
    end
    if type(AutoRunToTarget) == "function" then
        return pcall(AutoRunToTarget, x, y, scene)
    end
    return false
end

--- Lên ngựa trước khi chạy xa (iAuto Class106.method_324: xa hơn ngưỡng / khác bản đồ mà chưa cưỡi thì
--- gọi thú cưỡi rồi THOÁT, không ra lệnh chạy lúc đang niệm). Bật bằng GAutoAdapter.Config.RideDist > 0
--- (KL3DAuto.Step đặt theo module: Q bang + Khai khoáng dùng ô "Ngựa khi xa", Thương nhân = 0).
local function RideFirst(far, nowMs)
    local d = tonumber(GAutoAdapter.Config.RideDist) or 0
    if d <= 0 or not far or not GAutoAdapter.Ride then return false end
    return GAutoAdapter.Ride(true, nowMs) == "CASTING"
end

--- Điểm đi vòng khi kẹt (iAuto có bảng điểm sửa "Settings/Point" + điểm trung gian theo map): lệch 6 ô
--- vuông góc với hướng đi, lần chẵn lệch trái, lần lẻ lệch phải.
local function Detour(px, py, tx, ty, n)
    local dx, dy = tx - px, ty - py
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.5 then return tx, ty end
    local side = (math.mod(n, 2) == 0) and 1 or -1
    return px + dx / len * 4 - dy / len * 6 * side, py + dy / len * 4 + dx / len * 6 * side
end

local function rkNoPath(a, b) return tostring(a) .. ">" .. tostring(b) end

--- Di chuyển tới (targetX, targetY) trên bản đồ targetSceneId. Gọi lặp lại mỗi chu kỳ.
--- tol: khoảng cách coi là đã tới (mặc định MoveTolerance = 2). Tuần tra / chạm bọc dùng 5-6 như GAutoFree.
--- Trả về: ok, trạng thái ("ARRIVED" | "MOVING" | "LEN_NGUA" | "GATE" | "STUCK" | "DI_VONG" | "NO_PATH" | ...)
--- Kẹt (đứng yên 4,5 s): lần 1 gửi lại lệnh; lần 2-3 đi vòng 1 điểm lệch; từ lần 4 trên đường cổng dữ liệu
--- thì nhờ auto-path liên map của game (iAuto AutoRunToTargetEx(x,y,scene)). Mỗi lần kẹt ghi log.
function GAutoAdapter.MoveTo(targetX, targetY, targetSceneId, nowMs, tol)
    nowMs = tonumber(nowMs) or 0
    local p = GAutoAdapter.GetPlayerInfo()
    if not p then return false, "NOT_IN_GAME" end
    if type(AutoRunToTarget) ~= "function" then return false, "NO_AUTORUN_API" end
    local destScene = tonumber(targetSceneId) or p.SceneID
    if destScene < 0 then destScene = p.SceneID end
    local nx, ny = tonumber(targetX) or 0, tonumber(targetY) or 0
    if p.SceneID == destScene then nx, ny = GAutoAdapter.NormalizeCoords(nx, ny) end
    local destKey = destScene .. ":" .. math.floor(nx) .. ":" .. math.floor(ny)
    local mv = GAutoAdapter._mv
    local rideDist = tonumber(GAutoAdapter.Config.RideDist) or 0

    if p.SceneID == destScene then
        local d = GAutoAdapter.Distance(p.X, p.Y, nx, ny)
        if d <= (tonumber(tol) or GAutoAdapter.Config.MoveTolerance) then
            GAutoAdapter._mv.destKey = ""
            return true, "ARRIVED"
        end
        if RideFirst(rideDist > 0 and d > rideDist, nowMs) then return true, "LEN_NGUA" end
        local stuck = TrackStuck(p, destKey, nowMs)
        if stuck then
            GAutoAdapter.Log(string.format("Ket tai (%d,%d) map %d -> dich (%d,%d), lan %d", math.floor(p.X), math.floor(p.Y), p.SceneID, math.floor(nx), math.floor(ny), mv.stuckCount))
            if mv.stuckCount == 2 or mv.stuckCount == 3 then
                local ax, ay = Detour(p.X, p.Y, nx, ny, mv.stuckCount)
                mv.lastCmd = nowMs
                pcall(AutoRunToTarget, ax, ay, destScene)
                return true, "DI_VONG"
            end
        end
        IssueRun(nx, ny, destScene, nowMs, stuck)
        return true, stuck and "STUCK" or "MOVING"
    end

    -- Ghi log mỗi lần đổi map trên đường đi (để biết nhân vật đi qua những map nào)
    if mv.lastScene ~= p.SceneID then
        if mv.lastScene then
            GAutoAdapter.Log(string.format("Doi map: %s -> %s (dich map %d)", tostring(mv.lastScene), tostring(p.SceneID), destScene))
            -- Xác nhận đúng scene: qua cổng mà sang map khác dự tính thì ghi log, BFS lại từ map đang đứng
            if mv.expectScene and mv.expectScene ~= p.SceneID then
                GAutoAdapter.Log(string.format("Canh bao: qua cong mong sang map %s nhung dang o map %s, tim lai duong.", tostring(mv.expectScene), tostring(p.SceneID)))
            end
        end
        mv.lastScene = p.SceneID
        mv.expectScene = nil
        mv.hopKey = nil
    end
    -- Khác bản đồ: lên ngựa trước (iAuto), rồi đi theo cổng trong auto_paths (BFS)
    if RideFirst(rideDist > 0, nowMs) then return true, "LEN_NGUA" end
    local path = GAutoAdapter.FindPathBetweenMaps(p.SceneID, destScene)
    if not path or table.getn(path) == 0 then
        -- Sơ đồ Tiên nhân chỉ lộ không có đường: đứng yên, báo lý do (không chạy linh tinh)
        if GAutoAdapter.Config.UseKLGraph and KLMapGraph then
            if mv.noPathKey ~= rkNoPath(p.SceneID, destScene) then
                mv.noPathKey = rkNoPath(p.SceneID, destScene)
                GAutoAdapter.Log(string.format("Khong co duong tu map %s toi map %d trong so do (cong + NPC da biet). Dung.", tostring(p.SceneID), destScene))
            end
            return false, "KET_LO_TRINH_KHONG_CO_DUONG"
        end
        -- Không có trong dữ liệu: nhờ auto-run của game tự tìm đường liên map
        local stuck = TrackStuck(p, destKey, nowMs)
        if stuck then GAutoAdapter.Log(string.format("Ket tai (%d,%d) map %d (auto-path game -> map %d), lan %d", math.floor(p.X), math.floor(p.Y), p.SceneID, destScene, mv.stuckCount)) end
        IssueRun(nx, ny, destScene, nowMs, stuck)
        return true, "NO_PATH"
    end
    local hop = path[1]
    local gx, gy = GAutoAdapter.NormalizeCoords(hop.gateposx, hop.gateposy)
    local rk = p.SceneID .. ">" .. destScene
    if mv.routeKey ~= rk then
        mv.routeKey = rk
        local parts = {}
        for _, e in ipairs(path) do table.insert(parts, tostring(e.mapid) .. "(" .. tostring(e.gateposx) .. "," .. tostring(e.gateposy) .. ")->" .. tostring(e.tomapid)) end
        GAutoAdapter.Log("Lo trinh (" .. ((hop.gatetype == "kl") and "so do Tien nhan chi lo" or "du lieu GAuto") .. "): " .. table.concat(parts, " | "))
    end
    local hk = p.SceneID .. ">" .. tostring(hop.tomapid)
    if mv.hopKey ~= hk then
        mv.hopKey = hk
        mv.expectScene = hop.tomapid
        GAutoAdapter.Log(string.format("Di map: %s -> %s qua cong (%d,%d)%s", tostring(hop.mapname or p.SceneID), tostring(hop.tomapname or hop.tomapid),
            math.floor(gx), math.floor(gy), hop.gatetype == "npc" and " [NPC]" or ""))
    end
    local stuck = TrackStuck(p, "gate:" .. destKey, nowMs)
    if GAutoAdapter.Distance(p.X, p.Y, gx, gy) <= GAutoAdapter.Config.GateTolerance then
        if hop.gatetype == "npc" then
            return true, GAutoAdapter.UseNpcGate(hop, gx, gy, nowMs)
        end
        -- Cổng Tiên nhân chỉ lộ: điểm dịch chuyển nằm đúng toạ độ, bước hẳn vào điểm đó (không đứng chờ ở rìa)
        if hop.gatetype == "kl" and mv.stuckCount < 4 then
            IssueRun(gx, gy, p.SceneID, nowMs, stuck)
        end
        if mv.stuckCount >= 4 then return true, "KET_LO_TRINH" end
        return true, "GATE"
    end
    if stuck then
        GAutoAdapter.Log(string.format("Ket tai (%d,%d) map %d tren duong toi cong (%d,%d) -> map %s, lan %d", math.floor(p.X), math.floor(p.Y), p.SceneID, math.floor(gx), math.floor(gy), tostring(hop.tomapid), mv.stuckCount))
        if mv.stuckCount == 2 or mv.stuckCount == 3 then
            local ax, ay = Detour(p.X, p.Y, gx, gy, mv.stuckCount)
            mv.lastCmd = nowMs
            pcall(AutoRunToTarget, ax, ay, p.SceneID)
            return true, "DI_VONG"
        end
    end
    if mv.stuckCount >= 4 then
        -- 05/12 11:36 Sandy "chạy maps linh tinh": KHÔNG nhờ auto-path game nữa (không chắc đích). Báo kẹt lộ trình
        -- để module dừng và hỏi đường đúng; vẫn chạy lại tới cổng nếu module không dừng.
        IssueRun(gx, gy, p.SceneID, nowMs, stuck)
        return true, "KET_LO_TRINH"
    end
    IssueRun(gx, gy, p.SceneID, nowMs, stuck)
    return true, stuck and "STUCK" or "MOVING"
end

-- Cổng NPC (vào thành bang...): mở hội thoại NPC đứng ở cổng bằng hàm của game, rồi bấm dòng thứ
-- npcmenuindex1 (đếm từ 0, theo dữ liệu GAuto) bằng QuestFrameOptionClicked đủ 3 tham số; hộp xác nhận
-- thì DoConfirm. Bản cũ gọi QuestFrameOptionClicked 1 tham số (game báo lỗi) và không mở hội thoại.
GAutoAdapter._gate = GAutoAdapter._gate or { at = 0, step = 0, key = "" }
function GAutoAdapter.UseNpcGate(hop, gx, gy, nowMs)
    local g = GAutoAdapter._gate
    local key = tostring(hop.mapid) .. ">" .. tostring(hop.tomapid)
    if g.key ~= key or nowMs < g.at or (nowMs - g.at) > 20000 then g.key, g.step, g.at = key, 0, nowMs end
    local ui = KL3DUI
    if not (ui and ui.NpcFind and ui.NpcTalk and ui.NpcOptions and ui.NpcClick) then return "GATE_KHONG_CO_API" end
    if not ui.NpcDialogOpen() then
        local npc = ui.NpcFind("", gx, gy, 8)
        if not npc then return "GATE_KHONG_THAY_NPC" end
        ui.NpcTalk(npc, nowMs, "gate")
        return "GATE_MO_HOI_THOAI"
    end
    if (nowMs - g.at) < 800 then return "GATE_CHO" end
    local opts = ui.NpcOptions()
    local want = (tonumber(hop.npcmenuindex1) or 0) + 1
    local o = opts[want]
    if not o then
        GAutoAdapter.Log(string.format("Cong NPC %s -> %s: hoi thoai chi co %d dong, khong co dong %d.", tostring(hop.mapid), tostring(hop.tomapid), table.getn(opts), want))
        if ui.NpcClose then ui.NpcClose() end
        return "GATE_SAI_DONG"
    end
    if g.step == 0 then
        g.step, g.at = 1, nowMs
        ui.NpcClick(o.i, o.script, o.opt)
        GAutoAdapter.Log(string.format("Cong NPC -> map %s: bam dong %d.", tostring(hop.tomapid), want))
        return "GATE_BAM"
    end
    if type(DoConfirm) == "function" then pcall(DoConfirm) end
    g.step = 0
    return "GATE"
end

-- ---------------------------------------------------------------------------
-- Lên / xuống thú cưỡi (dùng chung Khoáng-Dược, Thương nhân). want = true lên, false xuống.
-- Trả "READY" (đã đúng trạng thái, hoặc không lên được => cứ đi bộ) hoặc "CASTING" (đang gọi ngựa:
-- KHÔNG ra lệnh chạy, lệnh chạy cắt ngang lúc niệm làm hỏng). Lên ngựa hỏng 2 lần liền (chưa có thú
-- cưỡi, chỗ cấm cưỡi...) thì đi bộ 2 phút rồi mới thử lại.
-- ---------------------------------------------------------------------------
GAutoAdapter._ride = GAutoAdapter._ride or { castUntil = 0, castAt = 0, castWant = false, fails = 0, failUntil = 0, lastWhy = "" }
-- Nạp lại (mở lại Auto): bỏ khoá "đi bộ 2 phút" và lý do lỗi cũ để log ghi lại lỗi ngựa của phiên mới
GAutoAdapter._ride.lastWhy = "" GAutoAdapter._ride.failUntil = 0 GAutoAdapter._ride.fails = 0
function GAutoAdapter.Ride(want, nowMs)
    local R = GAutoAdapter._ride
    local ui = KL3DUI
    if not (ui and ui.IsMounted and ui.ToggleMount) then return "READY" end
    local m = ui.IsMounted()
    if R.castUntil ~= 0 then
        if nowMs < R.castAt then R.castUntil = 0 end
        if m == R.castWant then
            R.castUntil = 0
            R.fails = 0
            GAutoAdapter.Log(R.castWant and "Len ngua => OK" or "Xuong ngua => OK")
            GAutoAdapter._mv.lastCmd = nil   -- lệnh chạy cũ đã bị hủy khi niệm: gửi lại ngay
            return "READY"
        end
        if R.castUntil ~= 0 and nowMs < R.castUntil then return "CASTING" end
        R.castUntil = 0
        GAutoAdapter.Log((R.castWant and "Len ngua" or "Xuong ngua") .. " => loi: het thoi gian cho (bi ngat / cho cam cuoi / dang chien dau)")
        if R.castWant then
            R.fails = R.fails + 1
            if R.fails >= 2 then
                R.fails = 0
                R.failUntil = nowMs + 120000
                GAutoAdapter.Log("Ngua: goi thu cuoi khong duoc 2 lan (bi ngat / cho nay cam cuoi / chua co thu cuoi) - di bo 2 phut.")
            end
        end
        return "READY"
    end
    if m == want then return "READY" end
    if want then
        if R.failUntil ~= 0 and nowMs >= R.failUntil - 120000 and nowMs < R.failUntil then return "READY" end
        local act = -1
        if type(KL3D_ActionState) == "function" then pcall(function() act = tonumber(KL3D_ActionState()) or -1 end) end
        if act == 8 or act == 5 then return "READY" end
    end
    local ok, why = ui.ToggleMount()
    if not ok then
        if why ~= R.lastWhy then
            R.lastWhy = why
            GAutoAdapter.Log((want and "Len ngua" or "Xuong ngua") .. " => loi: khong bam duoc ky nang thu cuoi (" .. tostring(why) .. ") - di bo 2 phut.")
        end
        if want then R.failUntil = nowMs + 120000 end
        return "READY"
    end
    R.castWant, R.castAt = want, nowMs
    GAutoAdapter._mv.lastCmd = nil
    R.castUntil = nowMs + (want and 4000 or 1500)
    return "CASTING"
end

-- Ghi log: KHÔNG gọi ShowSystemInfo (trong Kiếm Long hàm này mở hộp thông báo có nút "Đóng" che hội thoại NPC).
-- Dòng log được xếp hàng, GUI đọc bằng GAutoAdapter.PopLog() và in ra khung log của Auto.
GAutoAdapter.LogQ = GAutoAdapter.LogQ or {}
function GAutoAdapter.Log(msg)
    local q = GAutoAdapter.LogQ
    table.insert(q, tostring(msg))
    while table.getn(q) > 30 do table.remove(q, 1) end
end
function GAutoAdapter.PopLog()
    local q = GAutoAdapter.LogQ
    if table.getn(q) == 0 then return nil end
    __KL3D_OUT = table.concat(q, "\n")
    GAutoAdapter.LogQ = {}
    return __KL3D_OUT
end

-- ---------------------------------------------------------------------------
-- Bộ chạy tuần tra điểm (dùng chung cho Khoáng Dược, Ác Tặc/Ác Bá, Thương nhân)
-- points: { {map=, x=, y=}, ... }; dwellMs: thời gian dừng tại mỗi điểm
-- onArrive(st, pt, nowMs): gọi mỗi chu kỳ khi đang dừng tại điểm
-- ---------------------------------------------------------------------------
GAutoAdapter.Patrol = GAutoAdapter.Patrol or {}
function GAutoAdapter.Patrol.New(name)
    return { name = name, idx = 1, arrivedAt = nil, status = "IDLE", lap = 0 }
end

function GAutoAdapter.Patrol.Step(st, points, dwellMs, nowMs, onArrive, onLeave, tol)
    local n = table.getn(points or {})
    if n == 0 then st.status = "NO_POINTS" return st.status end
    if st.idx > n then st.idx = 1 st.lap = st.lap + 1 end
    local pt = points[st.idx]
    if st.arrivedAt then
        if nowMs < st.arrivedAt then st.arrivedAt = nowMs end
        if onArrive then pcall(onArrive, st, pt, nowMs) end
        if (nowMs - st.arrivedAt) >= dwellMs then
            if onLeave then pcall(onLeave, st, pt, nowMs) end
            st.arrivedAt = nil
            st.idx = st.idx + 1
        end
        st.status = "AT_POINT"
        return st.status
    end
    local ok, state = GAutoAdapter.MoveTo(pt.x, pt.y, pt.map, nowMs, tol)
    if ok and state == "ARRIVED" then
        st.arrivedAt = nowMs
        st.status = "AT_POINT"
    else
        st.status = state or "MOVING"
    end
    return st.status
end

--- Chạy tới một bản đồ (không cần tọa độ cụ thể): dùng điểm xuất hiện của cổng cuối cùng.
function GAutoAdapter.GoToMap(mapId, nowMs)
    mapId = tonumber(mapId) or -1
    local scene = -1
    pcall(function() scene = tonumber(GetSceneID()) or -1 end)
    if mapId < 0 then return false, "BAD_MAP" end
    if scene == mapId then return true, "ARRIVED" end
    local path = GAutoAdapter.FindPathBetweenMaps(scene, mapId)
    if path and table.getn(path) > 0 then
        local last = path[table.getn(path)]
        return GAutoAdapter.MoveTo(last.tomapx, last.tomapy, mapId, nowMs)
    end
    return false, "NO_PATH"
end

--- Mô tả đường đi giữa 2 bản đồ (nút "Hướng nào?")
function GAutoAdapter.DescribePath(fromId, toId)
    local path = GAutoAdapter.FindPathBetweenMaps(tonumber(fromId) or -1, tonumber(toId) or -1)
    if not path then return "Khong co du lieu duong di" end
    if table.getn(path) == 0 then return "Dang o ban do dich" end
    local parts = {}
    for _, e in ipairs(path) do
        table.insert(parts, string.format("%s(%d,%d)->%s", tostring(e.mapname), e.gateposx or 0, e.gateposy or 0, tostring(e.tomapname)))
    end
    return table.concat(parts, " | ")
end

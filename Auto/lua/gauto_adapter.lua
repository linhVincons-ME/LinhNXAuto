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

function GAutoAdapter.FindPathBetweenMaps(fromMapId, toMapId)
    if fromMapId == toMapId then return {} end
    if not GAutoSpecs or not GAutoSpecs.AutoPaths then return nil end
    local queue = { { map = fromMapId, path = {} } }
    local visited = { [fromMapId] = true }
    while table.getn(queue) > 0 do
        local cur = table.remove(queue, 1)
        if table.getn(cur.path) < GAutoAdapter.Config.MaxMapHops then
            for _, edge in ipairs(GAutoSpecs.AutoPaths) do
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

--- Di chuyển tới (targetX, targetY) trên bản đồ targetSceneId. Gọi lặp lại mỗi chu kỳ.
--- Trả về: ok, trạng thái ("ARRIVED" | "MOVING" | "GATE" | "STUCK" | "NO_PATH" | "NO_AUTORUN_API" | "NOT_IN_GAME")
function GAutoAdapter.MoveTo(targetX, targetY, targetSceneId, nowMs)
    nowMs = tonumber(nowMs) or 0
    local p = GAutoAdapter.GetPlayerInfo()
    if not p then return false, "NOT_IN_GAME" end
    if type(AutoRunToTarget) ~= "function" then return false, "NO_AUTORUN_API" end
    local destScene = tonumber(targetSceneId) or p.SceneID
    if destScene < 0 then destScene = p.SceneID end
    local nx, ny = tonumber(targetX) or 0, tonumber(targetY) or 0
    if p.SceneID == destScene then nx, ny = GAutoAdapter.NormalizeCoords(nx, ny) end
    local destKey = destScene .. ":" .. math.floor(nx) .. ":" .. math.floor(ny)

    if p.SceneID == destScene then
        if GAutoAdapter.Distance(p.X, p.Y, nx, ny) <= GAutoAdapter.Config.MoveTolerance then
            GAutoAdapter._mv.destKey = ""
            return true, "ARRIVED"
        end
        local stuck = TrackStuck(p, destKey, nowMs)
        IssueRun(nx, ny, destScene, nowMs, stuck)
        return true, stuck and "STUCK" or "MOVING"
    end

    -- Khác bản đồ: đi theo cổng trong auto_paths (bước đầu của đường ngắn nhất - BFS)
    local path = GAutoAdapter.FindPathBetweenMaps(p.SceneID, destScene)
    if not path or table.getn(path) == 0 then
        -- Không có trong dữ liệu: nhờ auto-run của game tự tìm đường liên map
        local stuck = TrackStuck(p, destKey, nowMs)
        IssueRun(nx, ny, destScene, nowMs, stuck)
        return true, "NO_PATH"
    end
    local hop = path[1]
    local gx, gy = GAutoAdapter.NormalizeCoords(hop.gateposx, hop.gateposy)
    local stuck = TrackStuck(p, "gate:" .. destKey, nowMs)
    if GAutoAdapter.Distance(p.X, p.Y, gx, gy) <= GAutoAdapter.Config.GateTolerance then
        if hop.gatetype == "npc" and hop.npcmenuindex1 ~= nil then
            -- Cổng NPC: chọn dòng thoại npcmenuindex1 (hội thoại NPC phải đang mở)
            if type(QuestFrameOptionClicked) == "function" then pcall(QuestFrameOptionClicked, hop.npcmenuindex1) end
            if type(DoConfirm) == "function" then pcall(DoConfirm) end
        end
        return true, "GATE"
    end
    IssueRun(gx, gy, p.SceneID, nowMs, stuck)
    return true, stuck and "STUCK" or "MOVING"
end

function GAutoAdapter.Log(msg)
    local text = "[KL3D-Auto] " .. tostring(msg)
    if type(ShowSystemInfo) == "function" then
        pcall(ShowSystemInfo, text)
    end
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

function GAutoAdapter.Patrol.Step(st, points, dwellMs, nowMs, onArrive, onLeave)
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
    local ok, state = GAutoAdapter.MoveTo(pt.x, pt.y, pt.map, nowMs)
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

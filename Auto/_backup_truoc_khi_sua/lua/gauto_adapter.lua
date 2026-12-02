-- ============================================================================
-- Tệp: lua/gauto_adapter.lua
-- Chuẩn: Lua 5.0.1 (KL3DClient.exe)
-- ============================================================================

GAutoAdapter = GAutoAdapter or {}
GAutoAdapter.Config = {
    TickIntervalMs = 180,
    StuckTimeoutMs = 4500,
    MoveTolerance  = 2.0,
    MaxMapHops     = 12,
}
GAutoAdapter._lastPos = { x = 0, y = 0, scene = -1, tick = 0 }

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
        local x, y = Player:GetPos()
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
        if ok and tonumber(w) and tonumber(h) then
            if nx > tonumber(w) - 2 then nx = tonumber(w) - 2 end
            if ny > tonumber(h) - 2 then ny = tonumber(h) - 2 end
        end
    end
    return nx, ny
end

function GAutoAdapter.MoveTo(targetX, targetY, targetSceneId, nowMs)
    local p = GAutoAdapter.GetPlayerInfo()
    if not p then return false, "NOT_IN_GAME" end
    local destScene = targetSceneId or p.SceneID
    local nx, ny = GAutoAdapter.NormalizeCoords(targetX, targetY)
    if p.SceneID == destScene and GAutoAdapter.Distance(p.X, p.Y, nx, ny) <= GAutoAdapter.Config.MoveTolerance then
        return true, "ARRIVED"
    end
    if type(AutoRunToTarget) == "function" then
        local ok = pcall(AutoRunToTarget, nx, ny, destScene)
        return ok, "MOVING"
    end
    return false, "NO_AUTORUN_API"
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

function GAutoAdapter.Log(msg)
    local text = "[KL3D-Auto] " .. tostring(msg)
    if type(ShowSystemInfo) == "function" then
        pcall(ShowSystemInfo, text)
    end
end

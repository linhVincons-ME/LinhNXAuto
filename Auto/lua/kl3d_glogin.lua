-- kl3d_glogin.lua - G-Login (06/12, Sandy): đăng nhập tự động Kiếm Long.
-- Lua 5.0.1: không dùng # , % , gmatch/match , ... , s:method() ; chuỗi không chứa dấu gạch chéo ngược.
--
-- Dò ngày 06/12 (client 100064, chỉ đọc):
--   GameProduceLogin (userdata, hàm nằm ở metatable): GetServerAreaCount/Name, GetAreaLoginServerCount/Info,
--     SelectLoginServer(cụm, server) (chỉ số từ 0) -> sang màn nhập tài khoản; GetRoleCount, GetRoleInfo(i) (i từ 0, trả tên đầu tiên),
--     SendEnterGameMsg, ExitToSelectServer...
--   Màn hình: LoginSelectServer_Env / LoginLogOn_Env / LoginSelectRole_Env / LoginSelectServerQuest_Env / LoginCreateRole_Env (.this:IsVisible()).
--   Ô nhập: LoginLogOn_Env.LogOn_ID, LoginLogOn_Env.LogOn_PassWord; nút đăng nhập gọi LogOn_CheckAccount().
-- Tại sao đi qua hàm giao diện của game (LogOn_CheckAccount, SelectRole_SelectRoleN, SelectRole_EnterGame):
--   script đăng nhập của game bị khoá (source = "=(protected)"), không biết chắc tham số của GameProduceLogin:CheckAccount.
--   Gọi đúng hàm game tự gọi khi bấm nút là cách chắc chắn nhất, game tự dựng gói CLAskLogin và gửi qua hàm mạng của nó.
-- Mật khẩu: KHÔNG nằm trong chuỗi lệnh; lấy bằng KL3D_TakeSecret() (Core.dll đọc 1 lần rồi xoá).

KL3DLogin = KL3DLogin or {}
KL3DLogin.Version = "2026-12-06a"

local function Vis(env)
    if type(env) ~= "table" or env.this == nil then return false end
    local ok, r = pcall(function() return env.this:IsVisible() end)
    return ok and r and true or false
end

local function MsgText()
    local envs = { MessageBox_Self_Env, MessageBoxCommon_Env, LoginSelectServerQuest_Env }
    local out = ""
    for i = 1, 3 do
        local E = envs[i]
        if Vis(E) then
            for k, v in pairs(E) do
                if type(v) == "userdata" and k ~= "this" then
                    local ok, t = pcall(function() if v:IsVisible() then return v:GetText() end return nil end)
                    if ok and type(t) == "string" and t ~= "" and string.len(t) > 3 then
                        out = out .. t .. " / "
                    end
                end
            end
        end
    end
    out = string.gsub(out, "[|;]", " ")
    return out
end

-- Trả "MÀN|thông báo". MÀN: SERVER, LOGON, ROLE, QUEST, CREATE, NONE.
function KL3DLogin.State()
    local s = "NONE"
    if Vis(LoginSelectServerQuest_Env) then s = "QUEST"
    elseif Vis(LoginSelectRole_Env) then s = "ROLE"
    elseif Vis(LoginCreateRole_Env) then s = "CREATE"
    elseif Vis(LoginLogOn_Env) then s = "LOGON"
    elseif Vis(LoginSelectServer_Env) then s = "SERVER"
    end
    return s .. "|" .. MsgText()
end

local function SameName(a, b)
    if a == nil or b == nil then return false end
    if a == b then return true end
    if a == "" or b == "" then return false end
    return string.find(a, b, 1, true) ~= nil or string.find(b, a, 1, true) ~= nil
end

-- Chọn server. ai/si: chỉ số (từ 0) theo LoginServer.txt; areaName/serverName để kiểm lại.
function KL3DLogin.SelectServer(ai, si, areaName, serverName)
    local G = GameProduceLogin
    if G == nil then return "LOI|Khong co GameProduceLogin" end
    local okc, n = pcall(function() return G:GetServerAreaCount() end)
    if not okc or type(n) ~= "number" or n <= 0 then return "LOI|Khong doc duoc danh sach cum" end
    local a = -1
    local okn, nm = pcall(function() return G:GetServerAreaName(ai) end)
    if okn and SameName(nm, areaName) then a = ai end
    if a < 0 then
        for i = 0, n - 1 do
            local ok2, nm2 = pcall(function() return G:GetServerAreaName(i) end)
            if ok2 and SameName(nm2, areaName) then a = i; break end
        end
    end
    if a < 0 then return "LOI|Khong thay cum " .. tostring(areaName) end
    local okm, m = pcall(function() return G:GetAreaLoginServerCount(a) end)
    if not okm or type(m) ~= "number" or m <= 0 then return "LOI|Cum khong co server" end
    local sv = -1
    if si >= 0 and si < m then
        local ok3, snm = pcall(function() return G:GetAreaLoginServerInfo(a, si) end)
        if ok3 and SameName(snm, serverName) then sv = si end
    end
    if sv < 0 then
        for j = 0, m - 1 do
            local ok4, snm2 = pcall(function() return G:GetAreaLoginServerInfo(a, j) end)
            if ok4 and SameName(snm2, serverName) then sv = j; break end
        end
    end
    if sv < 0 and m == 1 then sv = 0 end
    if sv < 0 then return "LOI|Khong thay server " .. tostring(serverName) end
    local ok5, e = pcall(function() G:SelectLoginServer(a, sv) end)
    if not ok5 then return "LOI|SelectLoginServer: " .. tostring(e) end
    return "OK|" .. a .. "," .. sv
end

-- Điền tài khoản lên ô (để hiển thị) rồi gọi trực tiếp GameProduceLogin:CheckAccount(user, pass)
-- (xác minh KL3DClient.exe 0x004D7320: nhận đúng 2 tham số string user, password; tránh lỗi GetText trong LogOn_CheckAccount).
function KL3DLogin.Login(user)
    if type(KL3D_TakeSecret) ~= "function" then return "LOI|Core.dll cu (thieu KL3D_TakeSecret)" end
    local E = LoginLogOn_Env
    if not Vis(E) then return "LOI|Khong o man nhap tai khoan" end
    local G = GameProduceLogin
    if G == nil then
        KL3D_TakeSecret()
        return "LOI|Khong co GameProduceLogin"
    end
    local ok, e = pcall(function()
        if E.LogOn_ID ~= nil then pcall(function() E.LogOn_ID:SetText(user) end) end
        local p = KL3D_TakeSecret()
        if type(p) ~= "string" or p == "" then error("Mat khau trong") end
        G:CheckAccount(user, p)
        p = nil
    end)
    if not ok then
        return "LOI|" .. tostring(e)
    end
    return "OK|"
end

-- Danh sách nhân vật: "n|tên1;tên2;..."
function KL3DLogin.Roles()
    local G = GameProduceLogin
    if G == nil then return "0|" end
    local ok, n = pcall(function() return G:GetRoleCount() end)
    if not ok or type(n) ~= "number" then return "0|" end
    local t = {}
    for i = 0, n - 1 do
        local ok2, nm = pcall(function() return G:GetRoleInfo(i) end)
        if not ok2 or nm == nil then nm = "" end
        nm = string.gsub(tostring(nm), "[|;]", " ")
        table.insert(t, nm)
    end
    return n .. "|" .. table.concat(t, ";")
end

-- Vào game với nhân vật thứ idx (từ 0).
function KL3DLogin.Enter(idx)
    local G = GameProduceLogin
    local f = _G["SelectRole_SelectRole" .. (idx + 1)]
    if type(f) == "function" and type(SelectRole_EnterGame) == "function" then
        local ok, e = pcall(function() f(); SelectRole_EnterGame() end)
        if ok then return "OK|ui" end
    end
    if G ~= nil then
        local ok2, e2 = pcall(function() G:SetCurSelect(idx); G:SendEnterGameMsg(idx) end)
        if ok2 then return "OK|api" end
        return "LOI|" .. tostring(e2)
    end
    return "LOI|Khong vao duoc game"
end

-- Đang kẹt ngoài màn hình đăng nhập (rớt mạng trong game): quay về chọn server.
function KL3DLogin.BackToServer()
    local G = GameProduceLogin
    if G == nil then return "LOI|" end
    local ok, e = pcall(function() G:ExitToSelectServer() end)
    return ok and "OK|" or ("LOI|" .. tostring(e))
end

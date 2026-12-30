-- ============================================================================
-- Tệp: lua/kl3d_ui_helpers.lua
-- Chuẩn: Lua 5.0.1 (KL3DClient.exe)
--   KHÔNG dùng: toán tử #, toán tử %, string.gmatch, string.match, select(), ...
--   Dùng: table.getn, math.mod, string.gfind
-- Mọi hàm public đều được C# gọi qua pcall và trả kết quả bằng biến __KL3D_OUT.
-- Thời gian: mọi cooldown tính bằng mili-giây thật (nowMs = Environment.TickCount
-- phía C#), không còn phụ thuộc chu kỳ timer (trước đây đổi "Tốc độ" làm sai cooldown).
-- ============================================================================

KL3DUI = KL3DUI or {}
KL3DUI.Version = "46o+FIT06+07+08 / SAFE+FIGHT+MENU+TEAM+Q12+KMNH+ThoiTrang3D (29/12)"
KL3DUI.LuaDir = KL3DUI.LuaDir or nil

-- Kiếm Long đặt nhiều hàm trong đối tượng (DataPool:GetNPCEventList_Num, CityTable:EnumCityShop,
-- Player:TalkToNpc, Target:GetDialogNpcName...). Fn(name) trả về hàm gọi được, dù là hàm toàn cục hay phương thức.
local GAME_OBJS = { "DataPool", "City", "CityTable", "Player", "Target", "PlayerShop", "SuperTooltips", "StallBuy", "CommisionShop" }
-- Đối tượng thật (có __object) mới gọi được phương thức; bảng lớp như CityTable thì không.
local function IsInstance(v)
    if type(v) == "userdata" then return true end
    if type(v) ~= "table" then return false end
    local ok, o = pcall(function() return rawget(v, "__object") end)
    return ok and o ~= nil
end
KL3DUI._fnCache = {}
KL3DUI._fnMiss = {}   -- tên đã tìm không thấy: không quét lại _G mỗi lần (quét nhiều lần làm game quá 3 giây => mất kết quả)
function KL3DUI.Fn(name)
    local g = _G[name]
    if type(g) == "function" then return g end
    local c = KL3DUI._fnCache[name]
    if c then return c end
    local miss = KL3DUI._fnMiss[name]
    if miss and os.time() - miss < 5 then return nil end   -- nhớ "không thấy" 5 giây (đối tượng có thể chỉ có khi mở cửa sổ)
    local function wrap(obj, m)
        local w = function(a1, a2, a3, a4) return m(obj, a1, a2, a3, a4) end
        KL3DUI._fnCache[name] = w
        KL3DUI._fnOwner = KL3DUI._fnOwner or {}
        return w
    end
    for _, o in ipairs(GAME_OBJS) do
        local obj = _G[o]
        if obj ~= nil and IsInstance(obj) then
            local ok, m = pcall(function() return obj[name] end)
            if ok and type(m) == "function" then KL3DUI._fnOwner = KL3DUI._fnOwner or {} KL3DUI._fnOwner[name] = o return wrap(obj, m) end
        end
    end
    -- Không quét mọi đối tượng trong _G: chạm vào đối tượng lạ có thể làm lệnh hỏng mà pcall không bắt được.
    -- Quy ước của game: bảng lớp "XxxTable" có bản thể tên "Xxx" (GuildTable/Guild, LifeAbilityTable/LifeAbility...).
    KL3DUI._fnMiss[name] = os.time()
    return nil
end
KL3DUI._last = KL3DUI._last or {}

-- ---------------------------------------------------------------------------
-- Tiện ích chung
-- ---------------------------------------------------------------------------
local function SafeStr(s)
    if s == nil then return "" end
    local r = string.gsub(tostring(s), "[|;\r\n]", " ")   -- gsub trả 2 giá trị: chỉ lấy chuỗi
    return r
end

local function Trim(s)
    s = string.gsub(s or "", "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end

-- Cooldown theo ms. Tự xử lý TickCount quay vòng (now < last).
local function Ready(key, nowMs, cdMs)
    local last = KL3DUI._last[key]
    if last == nil or nowMs < last or (nowMs - last) >= cdMs then return true end
    return false
end
local function Mark(key, nowMs) KL3DUI._last[key] = nowMs end
KL3DUI.Ready = Ready
KL3DUI.Mark = Mark

-- ---------------------------------------------------------------------------
-- Bảng mã chữ của Kiếm Long = VISCII (xác định từ tên vật phẩm thật trong log:
-- byte "Ng\247c D\184ch B\228o B\236nh" = "Ngọc Dịch Bảo Bình").
-- Từ khóa trong file này viết UTF-8 cho dễ đọc, khi nạp được đổi sang VISCII (ToGame).
-- GL() = chữ thường cho chuỗi VISCII (không gọi string.lower vì khi game đặt locale 1252 sẽ hạ sai byte 0xC0-0xDE; chỉ hạ A-Z và các chữ trong VLOW).
-- ---------------------------------------------------------------------------
local U2V = {
    ["\225\186\178"]="\2",
    ["\225\186\180"]="\5",
    ["\225\186\170"]="\6",
    ["\225\187\182"]="\20",
    ["\225\187\184"]="\25",
    ["\225\187\180"]="\30",
    ["\225\186\160"]="\128",
    ["\225\186\174"]="\129",
    ["\225\186\176"]="\130",
    ["\225\186\182"]="\131",
    ["\225\186\164"]="\132",
    ["\225\186\166"]="\133",
    ["\225\186\168"]="\134",
    ["\225\186\172"]="\135",
    ["\225\186\188"]="\136",
    ["\225\186\184"]="\137",
    ["\225\186\190"]="\138",
    ["\225\187\128"]="\139",
    ["\225\187\130"]="\140",
    ["\225\187\132"]="\141",
    ["\225\187\134"]="\142",
    ["\225\187\144"]="\143",
    ["\225\187\146"]="\144",
    ["\225\187\148"]="\145",
    ["\225\187\150"]="\146",
    ["\225\187\152"]="\147",
    ["\225\187\162"]="\148",
    ["\225\187\154"]="\149",
    ["\225\187\156"]="\150",
    ["\225\187\158"]="\151",
    ["\225\187\138"]="\152",
    ["\225\187\142"]="\153",
    ["\225\187\140"]="\154",
    ["\225\187\136"]="\155",
    ["\225\187\166"]="\156",
    ["\197\168"]="\157",
    ["\225\187\164"]="\158",
    ["\225\187\178"]="\159",
    ["\195\149"]="\160",
    ["\225\186\175"]="\161",
    ["\225\186\177"]="\162",
    ["\225\186\183"]="\163",
    ["\225\186\165"]="\164",
    ["\225\186\167"]="\165",
    ["\225\186\169"]="\166",
    ["\225\186\173"]="\167",
    ["\225\186\189"]="\168",
    ["\225\186\185"]="\169",
    ["\225\186\191"]="\170",
    ["\225\187\129"]="\171",
    ["\225\187\131"]="\172",
    ["\225\187\133"]="\173",
    ["\225\187\135"]="\174",
    ["\225\187\145"]="\175",
    ["\225\187\147"]="\176",
    ["\225\187\149"]="\177",
    ["\225\187\151"]="\178",
    ["\225\187\160"]="\179",
    ["\198\160"]="\180",
    ["\225\187\153"]="\181",
    ["\225\187\157"]="\182",
    ["\225\187\159"]="\183",
    ["\225\187\139"]="\184",
    ["\225\187\176"]="\185",
    ["\225\187\168"]="\186",
    ["\225\187\170"]="\187",
    ["\225\187\172"]="\188",
    ["\198\161"]="\189",
    ["\225\187\155"]="\190",
    ["\198\175"]="\191",
    ["\195\128"]="\192",
    ["\195\129"]="\193",
    ["\195\130"]="\194",
    ["\195\131"]="\195",
    ["\225\186\162"]="\196",
    ["\196\130"]="\197",
    ["\225\186\179"]="\198",
    ["\225\186\181"]="\199",
    ["\195\136"]="\200",
    ["\195\137"]="\201",
    ["\195\138"]="\202",
    ["\225\186\186"]="\203",
    ["\195\140"]="\204",
    ["\195\141"]="\205",
    ["\196\168"]="\206",
    ["\225\187\179"]="\207",
    ["\196\144"]="\208",
    ["\225\187\169"]="\209",
    ["\195\146"]="\210",
    ["\195\147"]="\211",
    ["\195\148"]="\212",
    ["\225\186\161"]="\213",
    ["\225\187\183"]="\214",
    ["\225\187\171"]="\215",
    ["\225\187\173"]="\216",
    ["\195\153"]="\217",
    ["\195\154"]="\218",
    ["\225\187\185"]="\219",
    ["\225\187\181"]="\220",
    ["\195\157"]="\221",
    ["\225\187\161"]="\222",
    ["\198\176"]="\223",
    ["\195\160"]="\224",
    ["\195\161"]="\225",
    ["\195\162"]="\226",
    ["\195\163"]="\227",
    ["\225\186\163"]="\228",
    ["\196\131"]="\229",
    ["\225\187\175"]="\230",
    ["\225\186\171"]="\231",
    ["\195\168"]="\232",
    ["\195\169"]="\233",
    ["\195\170"]="\234",
    ["\225\186\187"]="\235",
    ["\195\172"]="\236",
    ["\195\173"]="\237",
    ["\196\169"]="\238",
    ["\225\187\137"]="\239",
    ["\196\145"]="\240",
    ["\225\187\177"]="\241",
    ["\195\178"]="\242",
    ["\195\179"]="\243",
    ["\195\180"]="\244",
    ["\195\181"]="\245",
    ["\225\187\143"]="\246",
    ["\225\187\141"]="\247",
    ["\225\187\165"]="\248",
    ["\195\185"]="\249",
    ["\195\186"]="\250",
    ["\197\169"]="\251",
    ["\225\187\167"]="\252",
    ["\195\189"]="\253",
    ["\225\187\163"]="\254",
    ["\225\187\174"]="\255"
}
local VLOW = {
    ["\2"]="\198",
    ["\5"]="\199",
    ["\6"]="\231",
    ["\20"]="\214",
    ["\25"]="\219",
    ["\30"]="\220",
    ["\128"]="\213",
    ["\129"]="\161",
    ["\130"]="\162",
    ["\131"]="\163",
    ["\132"]="\164",
    ["\133"]="\165",
    ["\134"]="\166",
    ["\135"]="\167",
    ["\136"]="\168",
    ["\137"]="\169",
    ["\138"]="\170",
    ["\139"]="\171",
    ["\140"]="\172",
    ["\141"]="\173",
    ["\142"]="\174",
    ["\143"]="\175",
    ["\144"]="\176",
    ["\145"]="\177",
    ["\146"]="\178",
    ["\147"]="\181",
    ["\148"]="\254",
    ["\149"]="\190",
    ["\150"]="\182",
    ["\151"]="\183",
    ["\152"]="\184",
    ["\153"]="\246",
    ["\154"]="\247",
    ["\155"]="\239",
    ["\156"]="\252",
    ["\157"]="\251",
    ["\158"]="\248",
    ["\159"]="\207",
    ["\160"]="\245",
    ["\179"]="\222",
    ["\180"]="\189",
    ["\185"]="\241",
    ["\186"]="\209",
    ["\187"]="\215",
    ["\188"]="\216",
    ["\191"]="\223",
    ["\192"]="\224",
    ["\193"]="\225",
    ["\194"]="\226",
    ["\195"]="\227",
    ["\196"]="\228",
    ["\197"]="\229",
    ["\200"]="\232",
    ["\201"]="\233",
    ["\202"]="\234",
    ["\203"]="\235",
    ["\204"]="\236",
    ["\205"]="\237",
    ["\206"]="\238",
    ["\208"]="\240",
    ["\210"]="\242",
    ["\211"]="\243",
    ["\212"]="\244",
    ["\217"]="\249",
    ["\218"]="\250",
    ["\221"]="\253",
    ["\255"]="\230"
}
for b = 65, 90 do VLOW[string.char(b)] = string.char(b + 32) end
-- Chuyển UTF-8 -> VISCII bằng vòng lặp thuần Lua (KHÔNG dùng callback string.gsub để tránh lỗi
-- "error in error handling" trong LuaPlus 5.0.1 khi gọi bên trong pcall lồng nhau).
local _toGameCache, _toGameN = {}, 0
local function ToGame(s)
    s = s or ""
    if s == "" then return "" end
    local c = _toGameCache[s]
    if c ~= nil then return c end
    local n = string.len(s)
    local out = {}
    local i = 1
    while i <= n do
        local b = string.byte(s, i)
        if b >= 192 then
            local j = i + 1
            while j <= n do
                local b2 = string.byte(s, j)
                if b2 < 128 or b2 >= 192 then break end
                j = j + 1
            end
            local ch = string.sub(s, i, j - 1)
            table.insert(out, U2V[ch] or ch)
            i = j
        else
            table.insert(out, string.sub(s, i, i))
            i = i + 1
        end
    end
    local r = table.concat(out)
    if n <= 128 then
        if _toGameN >= 500 then _toGameCache = {} _toGameN = 0 end
        _toGameCache[s] = r
        _toGameN = _toGameN + 1
    end
    return r
end
local _glCache, _glN = {}, 0
local function GL(s)
    s = s or ""
    if s == "" then return "" end
    local c = _glCache[s]
    if c ~= nil then return c end
    local n = string.len(s)
    local out = {}
    local i = 1
    while i <= n do
        local ch = string.sub(s, i, i)
        table.insert(out, VLOW[ch] or ch)
        i = i + 1
    end
    local r = table.concat(out)
    if n <= 128 then
        if _glN >= 500 then _glCache = {} _glN = 0 end
        _glCache[s] = r
        _glN = _glN + 1
    end
    return r
end
local function K(list)
    local out = {}
    for _, w in ipairs(list) do table.insert(out, GL(ToGame(w))) end
    return out
end
KL3DUI.ToGame = ToGame
KL3DUI.GL = GL
KL3DUI.K = K

local function CsvTokens(csv)
    local out = {}
    if not csv or csv == "" then return out end
    for token in string.gfind(GL(csv), "[^,;\r\n]+") do
        local t = Trim(token)
        if t ~= "" then table.insert(out, t) end
    end
    return out
end

local function MatchAny(nameLower, tokens)
    for _, t in ipairs(tokens) do
        if string.find(nameLower, t, 1, true) then return true end
    end
    return false
end
KL3DUI.CsvTokens = CsvTokens
KL3DUI.MatchAny = MatchAny

local function ItemRules(csv)
    local out = {}
    for _, tok in ipairs(CsvTokens(csv)) do
        if string.find(tok, "*", 1, true) then
            local t = Trim((string.gsub(tok, "%*", "")))
            if t ~= "" then table.insert(out, { t = t, part = true }) end
        else
            table.insert(out, { t = tok, part = false })
        end
    end
    return out
end

local function RuleHit(nameLower, rules)
    if not rules then return false end
    local nm = Trim(nameLower or "")
    if nm == "" then return false end
    for _, r in ipairs(rules) do
        if r.part then
            if string.find(nm, r.t, 1, true) then return true end
        else
            if nm == r.t then return true end
        end
    end
    return false
end
KL3DUI.ItemRules = ItemRules
KL3DUI.RuleHit = RuleHit

local function PlayerPct(cur, maxKey)
    local pct = 100
    if not Player then return pct end
    pcall(function()
        local v = tonumber(Player:GetData(cur)) or 0
        local m = tonumber(Player:GetData(maxKey)) or 1
        if m > 0 then pct = (v * 100) / m end
    end)
    return pct
end
KL3DUI.HpPct = function() return PlayerPct("HP", "MAXHP") end
KL3DUI.MpPct = function() return PlayerPct("MP", "MAXMP") end

function KL3DUI.IsDead()
    if not Player then return false end
    local dead = false
    pcall(function()
        local hp = tonumber(Player:GetData("HP"))
        local mhp = tonumber(Player:GetData("MAXHP")) or 0
        if hp ~= nil and mhp > 0 and hp <= 0 then dead = true end
    end)
    return dead
end

-- Kiếm Long: Player:GetPos() trả về tọa độ world (~1.6 lần tọa độ bản đồ nhỏ / AutoRunToTarget).
-- Chia 1.6 để khớp hoàn toàn với tọa độ trên Minimap, AutoPaths, KhoangDuoc, ATAB và AutoRunToTarget.
KL3DUI.COORD_SCALE = 1.6
-- Hệ số toạ độ THÊM theo scene (06/12 23:03 Sandy: ở thành bang 295 "Nhạn môn 4" nhân vật đã đứng đúng chỗ Trịnh Vô
-- Danh (game hiện 100,55, AutoRunToTarget(100,55) cũng chạy tới đúng đó) nhưng Player:GetPos()/1.6 = (166,91) =>
-- ở map này đơn vị toạ độ của game = vị trí/1.6/1.66). Mọi toạ độ Auto dùng (GetPos, NpcFind, danh sách NPC, bọc)
-- đều đổi sang đơn vị game hiện/AutoRunToTarget dùng bằng hệ số này. Mặc định 1; thành bang 1.66 (mod Q bang đặt
-- qua SceneScaleHook); GAutoAdapter.MoveTo tự học khi kẹt mà vị trí/đích có cùng tỉ lệ.
KL3DUI.SCENE_SCALE = { [295] = 1.66, [181] = 2.5, [318] = 2.5, [435] = 1.66, [438] = 2.5 }
KL3DUI.SCENE_SCALE_LEARNED = KL3DUI.SCENE_SCALE_LEARNED or {}
KL3DUI.SCALE_BY_NAME = KL3DUI.SCALE_BY_NAME or { { k = "công địa", f = 5 }, { k = "công trường", f = 5 }, { k = "gongdi", f = 5 }, { k = "tiền trang", f = 2.5 }, { k = "khoáng trường", f = 5 } }
do
    local hasKT = false
    for _, e in ipairs(KL3DUI.SCALE_BY_NAME) do
        if e.k == "khoáng trường" then hasKT = true break end
    end
    if not hasKT then
        table.insert(KL3DUI.SCALE_BY_NAME, { k = "khoáng trường", f = 5 })
    end
end
KL3DUI.SCENE_SCALE_NAME = KL3DUI.SCENE_SCALE_NAME or {}   -- scene -> tên map lúc đặt hệ số động
function KL3DUI.SceneName()
    local nm = ""
    if type(GetCurrentSceneName) == "function" then
        pcall(function() nm = tostring(GetCurrentSceneName() or "") end)
    end
    return nm
end
--- Đặt hệ số động cho scene đang đứng (vào bảng SCENE_SCALE_LEARNED), nhớ tên map (ID phó bản dùng lại thì tự bỏ).
function KL3DUI.SetSceneScale(sc, f)
    if sc == nil then return end
    KL3DUI.SCENE_SCALE_LEARNED[sc] = f
    KL3DUI.SCENE_SCALE_NAME[sc] = KL3DUI.SceneName()
end
--- Xoá hệ số tự học/khoá (sc == nil: xoá tất cả; sc ~= nil: xoá riêng scene đó). Luôn giữ hệ số mặc định.
function KL3DUI.ClearSceneScaleLearned(sc)
    if sc ~= nil then
        KL3DUI.SCENE_SCALE_LEARNED[sc] = nil
        KL3DUI.SCENE_SCALE_NAME[sc] = nil
        if KL3DUI._scaleLocked then KL3DUI._scaleLocked[sc] = nil end
    else
        KL3DUI.SCENE_SCALE_LEARNED = {}
        KL3DUI.SCENE_SCALE_NAME = {}
        KL3DUI._scaleLocked = {}
    end
end
KL3DUI._scaleLocked = KL3DUI._scaleLocked or {}
--- Khoá hệ số toạ độ cho scene (phó bản đã chọn hệ số, không cho MoveTo tự học đè).
function KL3DUI.LockSceneScale(sc)
    local cur = KL3DUI.GetScene()
    if sc == nil then sc = cur end
    if sc == nil then return end
    KL3DUI._scaleLocked[sc] = (sc == cur) and KL3DUI.SceneName() or true
end
function KL3DUI.IsSceneScaleLocked(sc)
    local cur = KL3DUI.GetScene()
    sc = sc or cur
    local locked = KL3DUI._scaleLocked[sc]
    if not locked then return false end
    if type(locked) == "string" and sc == cur and locked ~= KL3DUI.SceneName() then
        KL3DUI._scaleLocked[sc] = nil
        return false
    end
    return true
end
KL3DUI._instScene = KL3DUI._instScene or nil
KL3DUI._instName = KL3DUI._instName or nil
function KL3DUI.SetInstScene(sc, name)
    KL3DUI._instScene = tonumber(sc)
    KL3DUI._instName = tostring(name or "")
end
function KL3DUI.ClearInstScene()
    KL3DUI._instScene = nil
    KL3DUI._instName = nil
end
function KL3DUI.IsInstScene(sc)
    local reg = KL3DUI._instScene
    if reg == nil then return false end
    local cur = KL3DUI.GetScene()
    if sc ~= nil and sc ~= cur then return false end
    if cur ~= reg then return false end
    return Trim(KL3DUI.SceneName()) == Trim(KL3DUI._instName or "")
end
local function InstSceneScale()
    if type(GetSceneSize) == "function" then
        local ok, w = pcall(GetSceneSize)
        w = tonumber(w)
        if ok and w and w > 0 then
            return 320 / w
        end
    end
    return 1
end

KL3DUI.SceneScaleHook = KL3DUI.SceneScaleHook  -- function(scene) -> số hoặc nil (mod Q bang: thành bang)
--- Trả về (hệ số, nguồn: "pho_ban" | "khoa" | "hoc" | "mac_dinh" | "hook").
function KL3DUI.SceneScaleInfo(sc)
    local cur = KL3DUI.GetScene()
    sc = sc or cur
    if KL3DUI.IsInstScene(sc) then
        return InstSceneScale(), "pho_ban"
    end
    local fLearned = KL3DUI.SCENE_SCALE_LEARNED[sc]
    local nmSet = KL3DUI.SCENE_SCALE_NAME[sc]
    if fLearned and nmSet and sc == cur and nmSet ~= KL3DUI.SceneName() then
        KL3DUI.SCENE_SCALE_LEARNED[sc] = nil
        KL3DUI.SCENE_SCALE_NAME[sc] = nil
        KL3DUI._scaleLocked[sc] = nil
        fLearned = nil
    end
    if fLearned then
        local src = KL3DUI.IsSceneScaleLocked(sc) and "khoa" or "hoc"
        return fLearned, src
    end
    local fDef = KL3DUI.SCENE_SCALE[sc]
    if fDef then return fDef, "mac_dinh" end
    -- Mọi thành bang (205..312 và 597..704) đều dùng chung bản đồ thành thị bang hội hệ số 1.66
    if sc and ((sc >= 205 and sc <= 312) or (sc >= 597 and sc <= 704)) then return 1.66, "mac_dinh" end
    if sc == cur then
        local low = GL(KL3DUI.SceneName())
        if low ~= "" then
            for _, e in ipairs(KL3DUI.SCALE_BY_NAME) do
                if string.find(low, GL(ToGame(e.k)), 1, true) then return e.f, "mac_dinh" end
            end
        end
    end
    if KL3DUI.SceneScaleHook then
        local ok, v = pcall(KL3DUI.SceneScaleHook, sc)
        if ok and tonumber(v) and tonumber(v) > 0 then return tonumber(v), "hook" end
    end
    return 1, "mac_dinh"
end
function KL3DUI.SceneScale(sc)
    local f = KL3DUI.SceneScaleInfo(sc)
    return f
end
--- Vị trí Player:GetPos()/1.6 -> toạ độ game hiện ở map đang đứng. CHỈ dùng cho Player:GetPos: toạ độ NPC/bọc
--- của Core đã đúng đơn vị game hiện (log 23:26: Core trả Trịnh Vô Danh ~ (100,55)).
function KL3DUI.RawToMap(x, y)
    local f = KL3DUI.SceneScale()
    return (tonumber(x) or 0) / f, (tonumber(y) or 0) / f
end

KL3DUI._posCmpLogged = KL3DUI._posCmpLogged or {}

local function IsScaleByNameScene(sc)
    local cur = KL3DUI.GetScene()
    if sc ~= cur then return false end
    local low = GL(KL3DUI.SceneName())
    if low == "" then return false end
    for _, e in ipairs(KL3DUI.SCALE_BY_NAME or {}) do
        if string.find(low, GL(ToGame(e.k)), 1, true) then return true end
    end
    return false
end

local function SceneNameMismatch(sc)
    if sc == KL3DUI.GetScene() and type(GetCurrentSceneNameById) == "function" then
        local nm = KL3DUI.SceneName()
        local byId = ""
        pcall(function() byId = tostring(GetCurrentSceneNameById(sc) or "") end)
        if nm ~= "" and byId ~= "" then
            local b1 = (string.gsub(GL(nm), "[%s%d]+$", ""))
            local b2 = (string.gsub(GL(byId), "[%s%d]+$", ""))
            if b1 ~= b2 then return true end
        end
    end
    return false
end

local function IsFixedSceneForCorePos(sc)
    if sc == nil or sc < 0 then return false end
    if sc == KL3DUI.GetScene() and ModQ12 and type(ModQ12.IsQ3Map) == "function" then
        local okQ3, inQ3 = pcall(ModQ12.IsQ3Map, KL3DUI)
        if okQ3 and inQ3 == true then return true end
    end
    if KL3DUI.IsSceneScaleLocked and KL3DUI.IsSceneScaleLocked(sc) then return false end
    if IsScaleByNameScene(sc) then return false end
    local isCity = ((sc >= 205 and sc <= 312) or (sc >= 597 and sc <= 704) or (ModQBang and ModQBang.CITY_SCENES and ModQBang.CITY_SCENES[sc]))
    local inGraph = (KLMapGraph and KLMapGraph.Scenes and KLMapGraph.Scenes[sc] ~= nil)
    if not inGraph and not isCity then return false end
    -- R6-1: phó bản trùng ID bản đồ cố định -> so tên map hiện tại với GetCurrentSceneNameById(sc)
    if SceneNameMismatch(sc) then return false end
    return true
end

function KL3DUI.InDungeon()
    if ModQ12 and type(ModQ12.IsQ3Map) == "function" then
        local okQ3, inQ3 = pcall(ModQ12.IsQ3Map, KL3DUI)
        if okQ3 and inQ3 == true then return true end
    end
    if KL3DUI.IsInstScene() then return true end
    local sc = KL3DUI.GetScene()
    if sc < 0 or sc == 77 then return false end
    if (sc >= 205 and sc <= 312) or (sc >= 597 and sc <= 704)
       or (ModQBang and ModQBang.CITY_SCENES and ModQBang.CITY_SCENES[sc]) then
        return false
    end
    if not (KLMapGraph and KLMapGraph.Scenes) then return false end
    if KLMapGraph.Scenes[sc] == nil then return true end
    if SceneNameMismatch(sc) then return true end
    return false
end

function KL3DUI.UsingCorePos(sc)
    local target = sc or KL3DUI.GetScene()
    if KL3DUI.IsInstScene(target) then return true end
    if type(KL3D_SelfPos) ~= "function" then return false end
    return IsFixedSceneForCorePos(target)
end

local function ReadOldPos()
    local x, y = 0, 0
    if Player and type(Player.GetPos) == "function" then
        pcall(function()
            local a, b = Player:GetPos()
            x = (tonumber(a) or 0) / KL3DUI.COORD_SCALE
            y = (tonumber(b) or 0) / KL3DUI.COORD_SCALE
        end)
    end
    return KL3DUI.RawToMap(x, y)
end

KL3DUI._pos0Logged = KL3DUI._pos0Logged or {}

local function ReadCoreSelfPos()
    if type(KL3D_SelfPos) ~= "function" then return nil, nil, nil end
    local ok, raw = pcall(KL3D_SelfPos)
    if not ok then return nil, nil, "pcall_err:" .. tostring(raw) end
    if type(raw) ~= "string" or raw == "" then return nil, nil, raw end
    local _, _, sx, sy = string.find(raw, "^([%-%d%.]+)|([%-%d%.]+)$")
    local cx, cy = tonumber(sx), tonumber(sy)
    if cx and cy and (cx ~= 0 or cy ~= 0) then return cx, cy, raw end
    return nil, nil, raw
end

function KL3DUI.GetPos()
    local sc = KL3DUI.GetScene()
    local cx, cy, coreRaw = ReadCoreSelfPos()
    if KL3DUI.IsInstScene(sc) then
        if cx and cy then return cx, cy end
        return ReadOldPos()
    end
    local fixed = nil
    if cx and cy then
        fixed = IsFixedSceneForCorePos(sc)
        -- [LOG CHAN DOAN - TAT 12/12, CLEAN-01] so toạ độ cũ với toạ độ Core mỗi map 1 lần, dùng khi toạ độ lệch (45a/MV-03). Bật lại: bỏ "-- " ở các dòng bên dưới.
        -- if sc >= 0 and not KL3DUI._posCmpLogged[sc] and GAutoAdapter and GAutoAdapter.Log then
        --     local ox, oy = ReadOldPos()
        --     KL3DUI._posCmpLogged[sc] = true
        --     GAutoAdapter.Log(string.format("Map %d: GetPos cu (%.1f,%.1f) / Core (%.1f,%.1f)", sc, ox, oy, cx, cy))
        -- end
        if fixed then
            return cx, cy
        end
    end
    local rx, ry = ReadOldPos()
    if cx and cy and (rx == 0 and ry == 0) then
        return cx, cy
    end
    if math.abs(rx) < 0.5 and math.abs(ry) < 0.5 then
        if not KL3DUI._pos0Logged[sc] and GAutoAdapter and GAutoAdapter.Log then
            KL3DUI._pos0Logged[sc] = true
            if fixed == nil then fixed = IsFixedSceneForCorePos(sc) end
            local pa, pb, perr = nil, nil, ""
            if Player and type(Player.GetPos) == "function" then
                local okp, a, b = pcall(function() return Player:GetPos() end)
                if okp then
                    pa, pb = a, b
                else
                    perr = tostring(a)
                end
            else
                perr = "khong co Player:GetPos"
            end
            GAutoAdapter.Log("GetPos (0,0) map " .. tostring(sc) ..
                ": Core='" .. tostring(coreRaw) ..
                "' fixed=" .. tostring(fixed) ..
                " Player:GetPos=" .. tostring(pa) .. "," .. tostring(pb) ..
                " scale=" .. tostring(KL3DUI.COORD_SCALE) ..
                " loi=" .. perr)
        end
    end
    return rx, ry
end

function KL3DUI.GetScene()
    local id = -1
    if type(GetSceneID) == "function" then
        pcall(function() id = tonumber(GetSceneID()) or -1 end)
    end
    return id
end

local function Dist(x1, y1, x2, y2)
    local dx, dy = (x2 or 0) - (x1 or 0), (y2 or 0) - (y1 or 0)
    return math.sqrt(dx * dx + dy * dy)
end
KL3DUI.Dist = Dist

local function Notify(msg)
    -- Không dùng ShowSystemInfo (mở hộp thông báo che màn hình): đưa vào hàng log của GUI.
    if GAutoAdapter and GAutoAdapter.Log then GAutoAdapter.Log(msg) end
end
KL3DUI.Notify = Notify

-- ---------------------------------------------------------------------------
-- Pet
-- ---------------------------------------------------------------------------
local function PetCount()
    if not Pet or type(Pet.GetPet_Count) ~= "function" then return 0 end
    local n = 0
    pcall(function() n = tonumber(Pet:GetPet_Count()) or 0 end)
    return n
end

local function IsPetActive(idx)
    if not Pet then return false end
    if type(Pet.GetIsFighting) == "function" then
        local ok, v = pcall(function() return Pet:GetIsFighting(idx) end)
        if ok then return (v == 1 or v == true) end
    end
    if type(Pet.GetPetLocation) == "function" then
        local ok, loc = pcall(function() return Pet:GetPetLocation(idx) end)
        if ok and tonumber(loc) then return tonumber(loc) == 1 end
    end
    return false
end

local function ActivePetIndex()
    local n = PetCount()
    for i = 0, n - 1 do
        if IsPetActive(i) then return i end
    end
    return -1
end

local function ReadPetHpPct(i)
    if i == nil or i < 0 or not Pet then return nil end
    if type(Pet.GetHP) ~= "function" or type(Pet.GetMaxHP) ~= "function" then return nil end
    local ok, php, pmhp = pcall(function() return tonumber(Pet:GetHP(i)), tonumber(Pet:GetMaxHP(i)) end)
    if ok and php ~= nil and pmhp ~= nil and pmhp > 0 then
        return (php * 100) / pmhp
    end
    return nil
end

local function ReadPetHappy(i)
    if i == nil or i < 0 or not Pet or type(Pet.GetHappy) ~= "function" then return nil end
    local ok, v = pcall(function() return tonumber(Pet:GetHappy(i)) end)
    if ok and v ~= nil and v >= 0 then return v end
    return nil
end

local function PetHpPct(i)
    return ReadPetHpPct(i) or 100
end

local function PetHappy(i)
    return ReadPetHappy(i) or 100
end

-- ---------------------------------------------------------------------------
-- Túi đồ
-- ---------------------------------------------------------------------------
local function BagMax()
    local maxSlot = 60
    if type(GetBaseBag_MaxNum) == "function" then
        local ok, n = pcall(GetBaseBag_MaxNum)
        if ok and tonumber(n) and tonumber(n) > 0 then maxSlot = tonumber(n) end
    end
    return maxSlot
end

local function BagAction(i)
    if type(EnumAction) ~= "function" then return nil end
    local ok, a = pcall(EnumAction, i, "packageitem")
    if ok then return a end
    return nil
end

local function ActionId(act)
    local id = 0
    if act and type(act.GetID) == "function" then
        pcall(function() id = tonumber(act:GetID()) or 0 end)
    end
    return id
end

local function BagItemName(act, i)
    local name = ""
    if act and type(act.GetName) == "function" then
        pcall(function() name = tostring(act:GetName() or "") end)
    end
    if name == "" and PlayerPackage and type(PlayerPackage.GetItemName) == "function" then
        pcall(function() name = tostring(PlayerPackage:GetItemName(i) or "") end)
    end
    if name == "" and type(GetItemName) == "function" then
        pcall(function() name = tostring(GetItemName(i) or "") end)
    end
    return name
end

local function BagItemDefId(act, i)
    local defId = 0
    if i ~= nil and type(KL3D_BagItemParam) == "function" then
        local ok, raw = pcall(KL3D_BagItemParam, tostring(i))
        if ok and type(raw) == "string" then
            local _, _, idStr = string.find(raw, "^OK|(%-?%d+)|")
            if idStr then
                local v = tonumber(idStr) or 0
                if v > 0 then return v end
            end
        end
    end
    if PlayerPackage and type(PlayerPackage.GetItemTableIndex) == "function" then
        pcall(function() defId = tonumber(PlayerPackage:GetItemTableIndex(i)) or 0 end)
    elseif type(GetItemTableIndex) == "function" then
        pcall(function() defId = tonumber(GetItemTableIndex(i)) or 0 end)
    end
    if defId == 0 and act and type(act.GetDefineID) == "function" then
        pcall(function() defId = tonumber(act:GetDefineID()) or 0 end)
    end
    return defId
end

--- Trả về: số ô đã dùng, tổng số ô
function KL3DUI.BagUsage()
    local maxSlot = BagMax()
    local used = 0
    for i = 0, maxSlot - 1 do
        if ActionId(BagAction(i)) > 0 then used = used + 1 end
    end
    return used, maxSlot
end

-- Nút hành động (ActionButton của giao diện) để "dùng" vật phẩm bằng ID.
-- Sửa lỗi: bản cũ chỉ quét biến toàn cục _G, nhưng trên Kiếm Long các nút giao diện nằm trong
-- bảng môi trường của từng cửa sổ (Packet_Env, MainMenuBar_4_Env, ...) => không tìm thấy nút nào.
KL3DUI._cachedBtn = nil
KL3DUI._cachedBtnName = ""

local function IsActionButton(v)
    if type(v) ~= "table" and type(v) ~= "userdata" then return false end
    local ok, has = pcall(function()
        return type(v.SetActionItem) == "function"
           and (type(v.DoSubAction) == "function" or type(v.DoAction) == "function")
    end)
    return ok and has
end

local function ScanButtons(tbl, prefix, out, depth)
    local okIter = pcall(function()
        for k, v in pairs(tbl) do
            if type(k) == "string" and not string.find(k, "MetaTable", 1, true) then
                if IsActionButton(v) then
                    table.insert(out, { name = prefix .. k, btn = v })
                elseif depth > 0 and type(v) == "table" and string.find(k, "_Env", 1, true) then
                    ScanButtons(v, prefix .. k .. ".", out, depth - 1)
                end
            end
        end
    end)
    return okIter
end

local function FindActionButtons()
    local out = {}
    ScanButtons(_G, "", out, 1)
    return out
end
KL3DUI.FindActionButtons = FindActionButtons

local function GetAnyActionButton()
    if KL3DUI._cachedBtn then return KL3DUI._cachedBtn, KL3DUI._cachedBtnName end
    local list = FindActionButtons()
    local best = nil
    for _, e in ipairs(list) do
        -- Ưu tiên nút trong túi đồ (Packet), sau đó thanh kỹ năng (MainMenuBar)
        if string.find(e.name, "Packet", 1, true) then best = e break end
        if not best and string.find(e.name, "MainMenuBar", 1, true) then best = e end
    end
    if not best then best = list[1] end
    if best then
        KL3DUI._cachedBtn = best.btn
        KL3DUI._cachedBtnName = best.name
        return best.btn, best.name
    end
    return nil, ""
end

local function TryCall(obj, method, a1)
    return pcall(function() obj[method](obj, a1) end)
end

-- Tìm nút trong túi đồ (Packet_Env) đang gắn đúng vật phẩm itemId
local function FindBoundPacketButton(itemId)
    local env = Packet_Env
    if type(env) ~= "table" then return nil, "" end
    local found, fname = nil, ""
    pcall(function()
        for k, v in pairs(env) do
            if type(k) == "string" and IsActionButton(v) and type(v.GetActionItem) == "function" then
                local okId, id = pcall(function() return tonumber(v:GetActionItem()) end)
                if okId and id == itemId then found = v fname = k break end
            end
        end
    end)
    return found, fname
end

local function ItemNum(act)
    local n = -1
    if act and type(act.GetNum) == "function" then
        pcall(function() n = tonumber(act:GetNum()) or -1 end)
    end
    return n
end

-- Các cách kích hoạt vật phẩm. Tách trạng thái theo loại: THUOC, PET, Q (ITEM-03).
local USE_METHODS = { "goc:DoAction", "goc:DoSubAction", "tam:DoAction", "tam:DoSubAction", "Packet_Use_Clicked" }
local USE_METHOD_COUNT = 5
KL3DUI.USE_METHODS = USE_METHODS
-- Xoá khoá cũ còn sót khi nạp lại file
KL3DUI["_useMethod"] = nil
KL3DUI["_useConfirmed"] = nil
KL3DUI["_useFails"] = nil
KL3DUI._pendingUse = {}
KL3DUI._useState = {
    THUOC = { method = 1, confirmed = false, fails = 0 },
    PET   = { method = 1, confirmed = false, fails = 0 },
}
KL3DUI._qUseState = {}
KL3DUI._qPending = nil
KL3DUI._qLastKey = nil
KL3DUI._borrowedBtns = {}
KL3DUI._skillBtnsCache = nil
KL3DUI._skillBtnsCacheAt = 0
KL3DUI._skillBtnsRefs = nil

local U03 = {}

function U03.NowMs()
    if type(KL3DUI._NowMs) == "function" then
        local ok, v = pcall(KL3DUI._NowMs)
        if ok and tonumber(v) then return math.floor(tonumber(v)) end
    end
    local tickMs = -1
    if type(GetTickCount) == "function" then
        pcall(function() tickMs = math.floor(tonumber(GetTickCount()) or -1) end)
    end
    if tickMs < 0 and os and type(os.clock) == "function" then
        pcall(function() tickMs = math.floor((tonumber(os.clock()) or 0) * 1000) end)
    end
    if tickMs < 0 and os and type(os.time) == "function" then
        pcall(function() tickMs = math.floor((tonumber(os.time()) or 0) * 1000) end)
    end
    if tickMs < 0 then tickMs = 0 end
    return tickMs
end

function U03.ReadAct()
    local act = -1
    if type(KL3D_ActionState) == "function" then
        pcall(function() act = tonumber(KL3D_ActionState()) or -1 end)
    end
    return act
end

function U03.HasGetAction(btn)
    if btn == nil then return false end
    local ok, has = pcall(function() return type(btn.GetActionItem) == "function" end)
    return ok and has
end

function U03.ReadBtnAction(btn)
    if not U03.HasGetAction(btn) then return nil end
    local ok, id = pcall(function() return tonumber(btn:GetActionItem()) end)
    if ok and id ~= nil then return id end
    return nil
end

function U03.Log(ev, kind, id, slot, method, actBefore, actAfter, btnName)
    if GAutoAdapter and type(GAutoAdapter.Log) == "function" then
        pcall(GAutoAdapter.Log, string.format(
            "ITEM03 %s loai=%s ma=%s o=%s kieu=%s act=%s->%s nut=%s",
            tostring(ev or ""), tostring(kind or ""), tostring(id or ""),
            tostring(slot or ""), tostring(method or ""),
            tostring(actBefore or -1), tostring(actAfter or -1), tostring(btnName or "")))
    end
end

function U03.IsPacketBtn(btn, name)
    if type(name) == "string" and string.find(name, "Packet", 1, true) then return true end
    local env = _G["Packet_Env"]
    if type(env) == "table" and btn ~= nil then
        local hit = false
        pcall(function()
            for _, v in pairs(env) do
                if v == btn then hit = true break end
            end
        end)
        if hit then return true end
    end
    return false
end

function U03.PacketButtonAt(k)
    local env = _G["Packet_Env"]
    if type(env) ~= "table" then return nil, "" end
    local line = math.floor(k / 8) + 1
    local row = math.mod(k, 8) + 1
    local nm = "Packet_Space_Line" .. tostring(line) .. "_Row" .. tostring(row) .. "_button"
    local btn = env[nm]
    if btn and IsActionButton(btn) then return btn, nm end
    return nil, nm
end

function U03.GuessPacketTab()
    local env = _G["Packet_Env"]
    if type(env) ~= "table" then return nil end
    local cnt = { [0] = 0, [1] = 0, [2] = 0 }
    for k = 0, 55 do
        local btn = U03.PacketButtonAt(k)
        if btn and U03.HasGetAction(btn) then
            local bid = U03.ReadBtnAction(btn)
            if bid and bid > 0 then
                for tab = 0, 2 do
                    local bagId = ActionId(BagAction(tab * 56 + k))
                    if bagId > 0 and bagId == bid then
                        cnt[tab] = cnt[tab] + 1
                    end
                end
            end
        end
    end
    local bestTab, bestCnt, tie = nil, 0, false
    for tab = 0, 2 do
        if cnt[tab] > bestCnt then
            bestTab = tab
            bestCnt = cnt[tab]
            tie = false
        elseif cnt[tab] == bestCnt and bestCnt > 0 then
            tie = true
        end
    end
    if bestCnt >= 1 and not tie then return bestTab end
    return nil
end

function U03.RestoreBorrowed(filterKind)
    local list = KL3DUI._borrowedBtns
    if not list or table.getn(list) == 0 then return end
    local keep = {}
    for _, b in ipairs(list) do
        if filterKind ~= nil and b.kind ~= filterKind then
            table.insert(keep, b)
        else
            if U03.HasGetAction(b.btn) then
                local cur = U03.ReadBtnAction(b.btn)
                if cur == b.expected then
                    local want = b.restoreId
                    if b.kind == "item" and b.packetSlot ~= nil then
                        local bagId = ActionId(BagAction(b.packetSlot))
                        want = (bagId > 0) and bagId or -1
                    end
                    if want ~= nil then
                        pcall(function() b.btn:SetActionItem(want) end)
                    end
                end
            end
        end
    end
    KL3DUI._borrowedBtns = keep
end

function U03.RepairPacketTab()
    U03.RestoreBorrowed("item")
    local tab = U03.GuessPacketTab()
    if tab == nil then return nil end
    local curAct = U03.ReadAct()
    for k = 0, 55 do
        local btn, nm = U03.PacketButtonAt(k)
        if btn and U03.HasGetAction(btn) then
            local curId = U03.ReadBtnAction(btn)
            local s = tab * 56 + k
            local bagId = ActionId(BagAction(s))
            local wantId = (bagId > 0) and bagId or -1
            if curId ~= nil and curId ~= wantId then
                pcall(function() btn:SetActionItem(wantId) end)
                local afterId = U03.ReadBtnAction(btn)
                U03.Log("sua_o", "Q", tostring(curId) .. "->" .. tostring(wantId), s, "SetActionItem", curAct, afterId or -1, nm)
            end
        end
    end
    return tab
end

function U03.PickBorrowItemBtn(activeTab)
    local firstBtn, firstName, firstSlot = nil, "", nil
    for k = 0, 55 do
        local btn, nm = U03.PacketButtonAt(k)
        if btn then
            local pslot = (activeTab ~= nil) and (activeTab * 56 + k) or nil
            if not firstBtn then firstBtn, firstName, firstSlot = btn, nm, pslot end
            if U03.HasGetAction(btn) then
                local bid = U03.ReadBtnAction(btn)
                if bid == nil or bid <= 0 then
                    return btn, nm, pslot
                end
            end
        end
    end
    if firstBtn then return firstBtn, firstName, firstSlot end
    local btn, nm = GetAnyActionButton()
    return btn, nm, nil
end

function U03.ClickQMethod(step, slotIdx, itemId)
    if step == 1 or step == 2 then
        local activeTab = U03.RepairPacketTab()
        local mName = (step == 1) and "DoAction" or "DoSubAction"
        local btn, bname = FindBoundPacketButton(itemId)
        if btn and U03.HasGetAction(btn) then
            if U03.ReadBtnAction(btn) ~= itemId then btn = nil end
        end
        if btn then
            local ok = TryCall(btn, mName)
            if ok then return true, "goc:" .. mName, bname end
            return false, "", bname
        end
        U03.RestoreBorrowed("item")
        local tbtn, tname, pslot = U03.PickBorrowItemBtn(activeTab)
        if not tbtn then return false, "", "" end
        local oldId = nil
        if U03.HasGetAction(tbtn) then
            oldId = U03.ReadBtnAction(tbtn)
            if oldId ~= nil and oldId <= 0 then oldId = -1 end
        end
        local okSet = pcall(function() tbtn:SetActionItem(itemId) end)
        if not okSet then KL3DUI._cachedBtn = nil return false, "", tname end
        if U03.HasGetAction(tbtn) then
            if U03.ReadBtnAction(tbtn) ~= itemId then
                return false, "", tname
            end
        end
        if oldId ~= nil or pslot ~= nil then
            table.insert(KL3DUI._borrowedBtns, {
                kind = "item", btn = tbtn, name = tname,
                expected = itemId, restoreId = oldId, packetSlot = pslot,
            })
        end
        local ok = TryCall(tbtn, mName)
        if not ok then KL3DUI._cachedBtn = nil return false, "", tname end
        return true, "tam:" .. mName, tname
    elseif step == 3 then
        if type(Packet_Use_Clicked) ~= "function" then return false, "SKIP", "" end
        U03.RepairPacketTab()
        local btn, bname = FindBoundPacketButton(itemId)
        if not btn then return false, "SKIP", "" end
        if U03.HasGetAction(btn) and U03.ReadBtnAction(btn) ~= itemId then return false, "SKIP", "" end
        TryCall(btn, "SetPushed", 1)
        local ok = pcall(Packet_Use_Clicked)
        return ok, ok and "Packet_Use_Clicked" or "", bname
    end
    return false, "", ""
end

function U03.CheckQWorked(p)
    local actNow = U03.ReadAct()
    if actNow == 5 or actNow == 8 then return true, actNow end
    local bagAct = BagAction(p.slot)
    local idNow = ActionId(bagAct)
    if p.itemId > 0 and idNow ~= p.itemId then return true, actNow end
    local numNow = ItemNum(bagAct)
    if p.num ~= nil and p.num > 0 and numNow >= 0 and numNow < p.num then return true, actNow end
    if not p.dlgBefore and KL3DUI.NpcDialogOpen() then return true, actNow end
    return false, actNow
end

function U03.ActivateQ(act, slotIdx, itemId)
    local now = U03.NowMs()
    local defId = BagItemDefId(act, slotIdx)
    local qKey = (defId and defId > 0) and ("d:" .. tostring(defId)) or ("a:" .. tostring(itemId))
    local qIdDisp = (defId and defId > 0) and defId or itemId

    if KL3DUI._qPending then
        local p = KL3DUI._qPending
        local worked, actNow = U03.CheckQWorked(p)
        if worked then
            local pst = KL3DUI._qUseState[p.key]
            if pst then pst.fails = 0 end
            KL3DUI._qPending = nil
        elseif p.key == qKey and p.slot == slotIdx then
            if now < p.t then p.t = now end
            if (now - p.t) < 1500 then
                return false, "CHO_KET_QUA"
            end
            KL3DUI._qPending = nil
            local pst = KL3DUI._qUseState[p.key]
            if pst then
                pst.fails = (pst.fails or 0) + 1
                U03.Log("hut", "Q", p.idDisp, p.slot, p.how, p.actBefore, actNow, p.btnName)
                if pst.fails >= 2 then
                    local oldStep = pst.step
                    pst.fails = 0
                    pst.step = pst.step + 1
                    if pst.step > 3 then
                        pst.step = 1
                        pst.coolSetAt = now
                        pst.coolUntil = now + 10000
                        U03.Log("het_kieu", "Q", p.idDisp, p.slot, p.how, p.actBefore, actNow, p.btnName)
                    else
                        U03.Log("doi_kieu", "Q", p.idDisp, p.slot, tostring(oldStep) .. "->" .. tostring(pst.step), p.actBefore, actNow, p.btnName)
                    end
                end
            end
        else
            KL3DUI._qPending = nil
        end
    end

    local curAct = U03.ReadAct()
    if curAct == 5 or curAct == 8 then
        return false, "DANG_NIEM"
    end

    local st = KL3DUI._qUseState[qKey]
    if not st then
        st = { step = 1, fails = 0, lastAt = 0, coolUntil = 0, coolSetAt = 0 }
        KL3DUI._qUseState[qKey] = st
    else
        if st.coolSetAt and st.coolSetAt > 0 and now < st.coolSetAt then
            st.coolUntil = 0
            st.coolSetAt = 0
        end
        if st.lastAt and st.lastAt > 0 and now < st.lastAt then
            st.lastAt = now
        end
        if st.coolUntil and st.coolUntil > 0 then
            if now < st.coolUntil then
                return false, "CHO_10S"
            end
            st.coolUntil = 0
            st.coolSetAt = 0
            st.step = 1
            st.fails = 0
        end
        if st.lastAt and st.lastAt > 0 and (now - st.lastAt) > 60000 then
            st.step = 1
            st.fails = 0
        end
    end

    local ok, how, bname = U03.ClickQMethod(st.step, slotIdx, itemId)
    if not ok and how == "SKIP" and st.step == 3 then
        st.step = 1
        st.fails = 0
        st.coolSetAt = now
        st.coolUntil = now + 10000
        U03.Log("het_kieu", "Q", qIdDisp, slotIdx, "Packet_Use_Clicked(bo_qua)", curAct, curAct, "")
        return false, "CHO_10S"
    end
    if ok then
        st.lastAt = now
        KL3DUI._qLastKey = qKey
        local nBefore = ItemNum(act)
        KL3DUI._qPending = {
            key = qKey, idDisp = qIdDisp, slot = slotIdx, itemId = itemId,
            num = (nBefore >= 0) and nBefore or nil,
            dlgBefore = KL3DUI.NpcDialogOpen(),
            actBefore = curAct, t = now, how = how, btnName = bname,
        }
        return true, how
    end
    if PlayerPackage and TryCall(PlayerPackage, "UseItem", slotIdx) then return true, "PlayerPackage:UseItem" end
    return false, ""
end

function U03.GetSkillButtons(nowMs)
    local refs = KL3DUI._skillBtnsRefs
    local cRef = _G["CommonSkill_Env"]
    local mRef = _G["MainMenuBar_Env"]
    if KL3DUI._skillBtnsCache and refs and refs.c == cRef and refs.m == mRef
       and nowMs >= KL3DUI._skillBtnsCacheAt and (nowMs - KL3DUI._skillBtnsCacheAt) < 60000 then
        return KL3DUI._skillBtnsCache
    end
    local all = FindActionButtons()
    local out = {}
    for _, e in ipairs(all) do
        if not U03.IsPacketBtn(e.btn, e.name) then
            table.insert(out, e)
        end
    end
    KL3DUI._skillBtnsCache = out
    KL3DUI._skillBtnsCacheAt = nowMs
    KL3DUI._skillBtnsRefs = { c = cRef, m = mRef }
    return out
end

function U03.CastSkillViaButton(actId, allowSub, nowMs)
    if not actId or actId <= 0 then return false, "" end
    local t = tonumber(nowMs) or U03.NowMs()
    local list = U03.GetSkillButtons(t)
    -- (1) nút không thuộc Tay nải đang gắn sẵn đúng chiêu -> bấm luôn, không gắn gì
    for _, e in ipairs(list) do
        if U03.HasGetAction(e.btn) and U03.ReadBtnAction(e.btn) == actId then
            if TryCall(e.btn, "DoAction") then return true, "nut:DoAction" end
            if allowSub and TryCall(e.btn, "DoSubAction") then return true, "nut:DoSubAction" end
        end
    end
    -- (2) mượn CommonSkill_Env.CommonSkill_Skill1
    local borrowBtn, borrowName = nil, ""
    local cenv = _G["CommonSkill_Env"]
    if type(cenv) == "table" and IsActionButton(cenv["CommonSkill_Skill1"])
       and not U03.IsPacketBtn(cenv["CommonSkill_Skill1"], "CommonSkill_Env.CommonSkill_Skill1") then
        borrowBtn = cenv["CommonSkill_Skill1"]
        borrowName = "CommonSkill_Env.CommonSkill_Skill1"
    end
    -- (3) nút MainMenuBar
    if not borrowBtn then
        for _, e in ipairs(list) do
            if string.find(e.name, "MainMenuBar", 1, true) and not U03.IsPacketBtn(e.btn, e.name) then
                borrowBtn = e.btn
                borrowName = e.name
                break
            end
        end
    end
    if not borrowBtn then return false, "" end
    U03.RestoreBorrowed("skill")
    local oldId = nil
    if U03.HasGetAction(borrowBtn) then
        oldId = U03.ReadBtnAction(borrowBtn)
        if oldId ~= nil and oldId <= 0 then oldId = -1 end
    end
    local okSet = pcall(function() borrowBtn:SetActionItem(actId) end)
    if not okSet then return false, "" end
    if oldId ~= nil then
        table.insert(KL3DUI._borrowedBtns, {
            kind = "skill", btn = borrowBtn, name = borrowName,
            expected = actId, restoreId = oldId,
        })
    end
    if TryCall(borrowBtn, "DoAction") then return true, "tam:DoAction" end
    if allowSub and TryCall(borrowBtn, "DoSubAction") then return true, "tam:DoSubAction" end
    return false, ""
end

function KL3DUI.MarkUseWorked()
    if KL3DUI._qPending then
        local pst = KL3DUI._qUseState[KL3DUI._qPending.key]
        if pst then pst.fails = 0 end
        KL3DUI._qPending = nil
    elseif KL3DUI._qLastKey then
        local pst = KL3DUI._qUseState[KL3DUI._qLastKey]
        if pst then pst.fails = 0 end
    end
end

function KL3DUI.UseWatch()
    pcall(function()
        if KL3DUI._qPending then
            local p = KL3DUI._qPending
            local worked = U03.CheckQWorked(p)
            if worked then
                local pst = KL3DUI._qUseState[p.key]
                if pst then pst.fails = 0 end
                KL3DUI._qPending = nil
            end
        end
        U03.RestoreBorrowed(nil)
    end)
end

function U03.BorrowClickItem(itemId, doSub)
    U03.RestoreBorrowed("item")
    local btn, bname = GetAnyActionButton()
    if not btn then return false end
    local oldId = nil
    if U03.HasGetAction(btn) then
        oldId = U03.ReadBtnAction(btn)
        if oldId ~= nil and oldId <= 0 then oldId = -1 end
    end
    local ok = pcall(function()
        btn:SetActionItem(itemId)
        if doSub then btn:DoSubAction() else btn:DoAction() end
    end)
    if not ok then KL3DUI._cachedBtn = nil end
    if oldId ~= nil then
        table.insert(KL3DUI._borrowedBtns, {
            kind = "item", btn = btn, name = bname,
            expected = itemId, restoreId = oldId,
        })
    end
    return ok
end

local function RunUseMethod(m, act, itemId)
    if m == 1 or m == 2 then
        local btn = FindBoundPacketButton(itemId)
        if not btn then return false end
        if m == 1 then return TryCall(btn, "DoAction") end
        return TryCall(btn, "DoSubAction")
    elseif m == 3 or m == 4 then
        return U03.BorrowClickItem(itemId, m == 4)
    elseif m == 5 then
        if type(Packet_Use_Clicked) ~= "function" then return false end
        local btn = FindBoundPacketButton(itemId)
        if btn then TryCall(btn, "SetPushed", 1) end
        return pcall(Packet_Use_Clicked)
    end
    return false
end

local function ActivateBagItem(act, slotIdx, kind)
    local itemId = ActionId(act)
    if itemId <= 0 then return false, "" end
    if kind ~= "THUOC" and kind ~= "PET" then
        return U03.ActivateQ(act, slotIdx, itemId)
    end
    local st = KL3DUI._useState[kind]
    if st.confirmed then
        if RunUseMethod(st.method, act, itemId) then return true, USE_METHODS[st.method] end
        st.confirmed = false
    end
    for n = 0, USE_METHOD_COUNT - 1 do
        local m = math.mod(st.method - 1 + n, USE_METHOD_COUNT) + 1
        if RunUseMethod(m, act, itemId) then
            st.method = m
            return true, USE_METHODS[m]
        end
    end
    if PlayerPackage and TryCall(PlayerPackage, "UseItem", slotIdx) then return true, "PlayerPackage:UseItem" end
    return false, ""
end
KL3DUI.ActivateBagItem = ActivateBagItem

-- Kích hoạt vật phẩm để bán, cách m (1..USE_METHOD_COUNT); tách hoàn toàn khỏi trạng thái tự hồi phục.
local function RightClickBagItem(act, slotIdx, m)
    local itemId = ActionId(act)
    if itemId <= 0 then return false, "" end
    if m == nil then m = 1 end
    if type(m) ~= "number" or m < 1 or m > USE_METHOD_COUNT or not USE_METHODS[m] then return false, "" end
    local ok = RunUseMethod(m, act, itemId)
    return ok, USE_METHODS[m]
end
KL3DUI.RightClickBagItem = RightClickBagItem

-- Ghi lại lần dùng thuốc/pet để kiểm tra sau ~1,5 giây xem có tác dụng thật không
local function RecordUse(kind, slotIdx, act, nowMs, name, before)
    local useKind = (kind == "pet") and "PET" or "THUOC"
    local st = KL3DUI._useState[useKind]
    KL3DUI._pendingUse[kind] = {
        useKind = useKind,
        slot = slotIdx, itemId = ActionId(act), defId = BagItemDefId(act, slotIdx),
        num = before.num, hp = before.hp, mp = before.mp,
        petIdx = before.petIdx, petHp = before.petHp, petHappy = before.petHappy,
        t = nowMs, m = st.method, name = name,
    }
end

-- Trả về chuỗi thông báo (đã đổi sang mã game) nếu vừa xác nhận / loại một cách dùng
function KL3DUI.VerifyUse(nowMs)
    local msgs = {}
    for kind, p in pairs(KL3DUI._pendingUse) do
        local age = nowMs - p.t
        if age < 0 or age >= 1500 then
            KL3DUI._pendingUse[kind] = nil
            local useKind = p.useKind or ((kind == "pet") and "PET" or "THUOC")
            local st = KL3DUI._useState[useKind]
            local act = BagAction(p.slot)
            local stillSame = ActionId(act) == p.itemId
            local rawNum = stillSame and ItemNum(act) or -1
            local numNow = (stillSame and rawNum >= 0) and rawNum or nil
            if useKind == "PET" then
                local pi = p.petIdx
                if pi == nil or pi < 0 then pi = ActivePetIndex() end
                local petHpNow = ReadPetHpPct(pi)
                local petHappyNow = ReadPetHappy(pi)
                local worked = (not stillSame and p.itemId > 0)
                    or (p.num ~= nil and numNow ~= nil and numNow < p.num)
                    or (p.petHp ~= nil and petHpNow ~= nil and petHpNow > p.petHp + 0.5)
                    or (p.petHappy ~= nil and petHappyNow ~= nil and petHappyNow > p.petHappy)
                if worked then
                    st.fails = 0
                    if not st.confirmed then
                        st.confirmed = true
                        st.method = p.m
                        table.insert(msgs, ToGame("Đã tìm được cách dùng thức ăn pet có tác dụng: ") .. USE_METHODS[p.m])
                    end
                else
                    local numSame = (stillSame and p.num ~= nil and numNow ~= nil and numNow == p.num)
                    local hpNotUp = (p.petHp ~= nil and petHpNow ~= nil and petHpNow <= p.petHp + 0.5)
                    local happyNotUp = (p.petHappy ~= nil and petHappyNow ~= nil and petHappyNow <= p.petHappy)
                    if numSame and hpNotUp and happyNotUp and p.m == st.method then
                        st.fails = st.fails + 1
                        U03.Log("hut", "PET", p.defId or p.itemId, p.slot, USE_METHODS[p.m] or "", -1, U03.ReadAct(), "")
                        if st.fails >= 3 then
                            local old = USE_METHODS[st.method]
                            st.confirmed = false
                            st.fails = 0
                            st.method = math.mod(st.method, USE_METHOD_COUNT) + 1
                            U03.Log("doi_kieu", "PET", p.defId or p.itemId, p.slot, tostring(old) .. "->" .. tostring(USE_METHODS[st.method]), -1, U03.ReadAct(), "")
                            table.insert(msgs, ToGame("Cách ") .. old .. ToGame(" cho pet ăn không tác dụng, chuyển sang ") .. USE_METHODS[st.method])
                        end
                    end
                end
            else
                local worked = (not stillSame and p.itemId > 0)
                    or (p.num ~= nil and numNow ~= nil and numNow < p.num)
                    or (kind == "hp" and KL3DUI.HpPct() > p.hp + 0.5)
                    or (kind == "mp" and KL3DUI.MpPct() > p.mp + 0.5)
                if worked then
                    st.fails = 0
                    if not st.confirmed then
                        st.confirmed = true
                        st.method = p.m
                        table.insert(msgs, ToGame("Đã tìm được cách dùng thuốc có tác dụng: ") .. USE_METHODS[p.m])
                    end
                elseif p.m == st.method and not KL3DUI.IsMounted() then
                    st.fails = st.fails + 1
                    U03.Log("hut", "THUOC", p.defId or p.itemId, p.slot, USE_METHODS[p.m] or "", -1, U03.ReadAct(), "")
                    if not st.confirmed or st.fails >= 3 then
                        local old = USE_METHODS[st.method]
                        st.confirmed = false
                        st.fails = 0
                        st.method = math.mod(st.method, USE_METHOD_COUNT) + 1
                        U03.Log("doi_kieu", "THUOC", p.defId or p.itemId, p.slot, tostring(old) .. "->" .. tostring(USE_METHODS[st.method]), -1, U03.ReadAct(), "")
                        table.insert(msgs, ToGame("Cách ") .. old .. ToGame(" không làm thay đổi máu/mana, chuyển sang ") .. USE_METHODS[st.method])
                    end
                end
            end
        end
    end
    return table.concat(msgs, "; ")
end

-- Bảng ID thuốc lấy từ TLBB.db (HPItem/MPItem) nếu đã xuất bằng Export-GAutoSpecs.ps1
local function IdInSpecTable(tbl, defId)
    if not tbl or defId <= 0 then return false end
    for _, it in ipairs(tbl) do
        if it.id == defId then return true end
    end
    return false
end

local function TryUseBagMedicine(keywords, specTbl, ranges, nameOnly, kind, nowMs)
    local maxSlot = BagMax()
    for i = 0, maxSlot - 1 do
        local act = BagAction(i)
        local itemId = ActionId(act)
        local defId = BagItemDefId(act, i)
        if itemId > 0 or defId > 0 then
            local matched = IdInSpecTable(specTbl, defId)
            if not matched and ranges then
                local r = 1
                while ranges[r + 1] do
                    if defId >= ranges[r] and defId <= ranges[r + 1] then matched = true break end
                    r = r + 2
                end
            end
            local name = ""
            if not matched then
                if nameOnly then
                    name = BagItemName(act, i)
                    matched = MatchAny(GL(name), keywords)
                elseif defId <= 0 then
                    name = BagItemName(act, i)
                    local nameLow = GL(name)
                    if nameLow ~= "" then
                        for _, k in ipairs(keywords) do
                            if nameLow == k then matched = true break end
                        end
                    end
                end
            end
            if matched then
                if name == "" then name = BagItemName(act, i) end
                local nBefore = ItemNum(act)
                local before = { num = (nBefore >= 0) and nBefore or nil, hp = KL3DUI.HpPct(), mp = KL3DUI.MpPct() }
                local useKind = (kind == "hp" or kind == "mp") and "THUOC" or ((kind == "pet") and "PET" or "Q")
                if kind == "pet" then
                    local pi = ActivePetIndex()
                    before.petIdx = pi
                    before.petHp = ReadPetHpPct(pi)
                    before.petHappy = ReadPetHappy(pi)
                end
                local used, how = ActivateBagItem(act, i, useKind)
                if used then
                    if kind then RecordUse(kind, i, act, nowMs or 0, name, before) end
                    return true, (name ~= "" and name or ("ID:" .. defId)) .. " [" .. how .. "]"
                end
            end
        end
    end
    return false, ""
end

-- Tên đầy đủ, chỉ dùng khi không đọc được mã món (ITEM-01)
local HP_KEYS  = K{ "kim đan hồ lô", "ngân đan hồ lô", "thiên đan hồ lô", "hành huyết tán", "hoạt huyết tán", "kim sáng dược", "kim sang dược" }
local MP_KEYS  = K{ "ngọc dịch bảo bình", "ngọc dịch tịnh bình", "tiên lộ tịnh bình", "hành khí tán", "hoàn linh đan" }
-- Thuốc pet: chỉ so theo TÊN (không so mô tả) và bỏ từ "thu" quá chung chung
-- để tránh ăn nhầm vật phẩm không phải thức ăn pet. Vẫn ưu tiên khớp theo ID 30601000-30609999.
local PET_KEYS = K{ "tư bổ đan", "tu bo dan", "trách mãnh", "linh thú", "nhục", "khẩu lương", "thức ăn", "linh thu", "nhuc", "khau luong", "pet" }

-- ---------------------------------------------------------------------------
-- Trạng thái: hp|mp|sceneId|sceneName|x|y|petHp|petIdx|petList|bagUsed|bagMax|dead|autoTrain
-- (9 trường đầu giữ nguyên định dạng cũ để tương thích)
-- ---------------------------------------------------------------------------
function KL3DUI.GetStatusString()
    pcall(KL3DUI.UseWatch)
    local hpPct = math.floor(KL3DUI.HpPct() + 0.5)
    local mpPct = math.floor(KL3DUI.MpPct() + 0.5)
    local sceneId = KL3DUI.GetScene()
    local sceneName = ""
    local px, py = KL3DUI.GetPos()
    px = math.floor(px + 0.5)
    py = math.floor(py + 0.5)
    local petHpPct, petActiveIdx = -1, -1
    local petParts = {}

    if type(GetCurrentSceneName) == "function" then
        pcall(function() sceneName = SafeStr(GetCurrentSceneName()) end)
    elseif type(GetCurrentSceneNameById) == "function" and sceneId >= 0 then
        pcall(function() sceneName = SafeStr(GetCurrentSceneNameById(sceneId)) end)
    end

    local cnt = PetCount()
    for i = 0, cnt - 1 do
        local pname = ""
        pcall(function()
            if type(Pet.GetPetList_Appoint) == "function" then
                pname = SafeStr(Pet:GetPetList_Appoint(i))
            elseif type(GetPetList_Appoint) == "function" then
                pname = SafeStr(GetPetList_Appoint(i))
            end
        end)
        if pname == "" then pname = "Pet " .. i end
        table.insert(petParts, i .. ":" .. pname)
        if petActiveIdx < 0 and IsPetActive(i) then
            petActiveIdx = i
            if type(Pet.GetHP) == "function" and type(Pet.GetMaxHP) == "function" then
                petHpPct = math.floor(PetHpPct(i) + 0.5)
            end
        end
    end

    local used, maxSlot = KL3DUI.BagUsage()
    local dead = KL3DUI.IsDead() and 1 or 0
    local train = KL3DUI.AutoTrainActive() and 1 or 0

    __KL3D_OUT = string.format("%d|%d|%d|%s|%d|%d|%d|%d|%s|%d|%d|%d|%d",
        hpPct, mpPct, sceneId, sceneName, px, py, petHpPct, petActiveIdx, table.concat(petParts, ";"),
        used, maxSlot, dead, train)
    return __KL3D_OUT
end

-- Danh sách hàm gây sập lệnh đọc từ kl3d_hong.txt; GuardCall bỏ qua các hàm này.
local G_bad = nil
local function GuardDir()
    if KL3DUI.DumpDir and KL3DUI.DumpDir ~= "" then return KL3DUI.DumpDir end
    local tmp = (os and os.getenv and (os.getenv("TEMP") or os.getenv("TMP"))) or "."
    return tmp .. string.char(92)
end
local function GuardLoadBad()
    if G_bad then return end
    G_bad = {}
    if not (io and io.open) then return end
    local fh = io.open(GuardDir() .. "kl3d_hong.txt", "r")
    if fh then for l in fh:lines() do if l ~= "" then G_bad[l] = true end end fh:close() end
end
-- Trả về { pcall(f, a1, a2) } hoặc nil nếu hàm này đã biết là gây sập.
local function GuardCall(label, f, a1, a2)
    GuardLoadBad()
    if G_bad[label] then return nil end
    local r = { pcall(f, a1, a2) }
    return r
end

local function CallAll(fname, a1, a2)
    local f = KL3DUI.Fn(fname)
    if type(f) ~= "function" then return nil end
    local label = fname
    if a1 ~= nil then label = label .. "(" .. tostring(a1) .. (a2 ~= nil and ("," .. tostring(a2)) or "") .. ")" end
    local r = GuardCall(label, f, a1, a2)
    if not r then return "BO_QUA" end
    if not r[1] then return "ERR" end
    local parts = {}
    for i = 2, table.getn(r) do table.insert(parts, tostring(r[i])) end
    return table.concat(parts, "/")
end

-- ---------------------------------------------------------------------------
-- Tự ăn máu / mana / máu pet (GAutoFree: SELF_HEALING / PET_HEALING)
-- force = true: bỏ qua cooldown (nút "Hồi phục" bấm tay)
-- ---------------------------------------------------------------------------
local ITEM_WINDOW_ENVS = { "NpcShop_Env", "Shop_Env", "CityShop_Env", "Bank_Env" }
function KL3DUI.ItemWindowOpen()
    local isOpenFn = KL3DUI.Fn("IsNpcShopOpen")
    if isOpenFn then
        local ok, v = pcall(isOpenFn)
        if ok and (v == true or v == 1) then return true end
    end
    for _, envName in ipairs(ITEM_WINDOW_ENVS) do
        local env = _G[envName]
        if type(env) == "table" and env.this then
            local ok, v = pcall(function() return env.this:IsVisible() end)
            if ok and (v == true or v == 1) then return true end
        end
    end
    return false
end

function KL3DUI.AutoEat(hpThresh, mpThresh, petHpThresh, nowMs, force)
    local out = {}
    nowMs = tonumber(nowMs) or 0
    hpThresh = tonumber(hpThresh) or 0
    mpThresh = tonumber(mpThresh) or 0
    petHpThresh = tonumber(petHpThresh) or 0
    if not Player or KL3DUI.IsDead() then __KL3D_OUT = "" return end

    local specs = GAutoSpecs or {}
    local verifyMsg = KL3DUI.VerifyUse(nowMs)
    if verifyMsg ~= "" then table.insert(out, verifyMsg) end
    local hpPct, mpPct = KL3DUI.HpPct(), KL3DUI.MpPct()
    local needHp = (hpThresh > 0 and hpPct > 0 and hpPct < hpThresh)
    local needMp = (mpThresh > 0 and mpPct > 0 and mpPct < mpThresh)

    if KL3DUI.ItemWindowOpen() then
        if (needHp or needMp) and Ready("eatshop", nowMs, 60000) then
            Mark("eatshop", nowMs)
            if GAutoAdapter and GAutoAdapter.Log then
                GAutoAdapter.Log("Cửa hàng hoặc thương khố đang mở: tạm không dùng thuốc để tránh bán nhầm")
            end
        end
        __KL3D_OUT = table.concat(out, ";")
        return
    end

    local mounted = KL3DUI.IsMounted()
    if mounted then
        if (needHp or needMp) and Ready("eatmount", nowMs, 300000) then
            Mark("eatmount", nowMs)
            if GAutoAdapter and GAutoAdapter.Log then
                GAutoAdapter.Log("Đang cưỡi ngựa: chờ xuống ngựa mới uống thuốc")
            end
        end
    else
        if needHp and (force or Ready("hp", nowMs, 2500)) then
            local ok, itemName = TryUseBagMedicine(HP_KEYS, specs.HPItems, { 30001001, 30001999, 30003000, 30003999, 31000000, 31000001, 31000004, 31000006 }, false, "hp", nowMs)
            if ok then
                Mark("hp", nowMs)
                table.insert(out, "HP:" .. SafeStr(itemName))
            end
        end

        if needMp and (force or Ready("mp", nowMs, 2500)) then
            local ok, itemName = TryUseBagMedicine(MP_KEYS, specs.MPItems, { 30002000, 30002999, 30004000, 30004999, 31000002, 31000003, 31000007, 31000008 }, false, "mp", nowMs)
            if ok then
                Mark("mp", nowMs)
                table.insert(out, "MP:" .. SafeStr(itemName))
            end
        end
    end

    if petHpThresh > 0 and (force or Ready("pethp", nowMs, 2900)) then
        local i = ActivePetIndex()
        if i >= 0 then
            local phpPct = PetHpPct(i)
            local happy = PetHappy(i)
            local lowHp = (phpPct > 0 and phpPct < petHpThresh)
            local lowHappy = (happy >= 0 and happy < 60 and (force or Ready("pethappy", nowMs, 5000)))
            if lowHp or lowHappy then
                local ok, itemName = TryUseBagMedicine(PET_KEYS, nil, { 30601000, 30609999 }, true, "pet", nowMs)
                if ok then
                    Mark("pethp", nowMs)
                    if lowHappy then Mark("pethappy", nowMs) end
                    table.insert(out, (lowHp and "PET:" or ("PET_VUI(" .. tostring(happy) .. "):")) .. SafeStr(itemName))
                end
            end
        end
    end

    if force and mounted and (needHp or needMp) and table.getn(out) == 0 then
        __KL3D_OUT = "MOUNTED"
    else
        __KL3D_OUT = table.concat(out, ";")
    end
end

-- ---------------------------------------------------------------------------
-- Xuất / thu pet (GAutoFree PetActions.XuatChien)
-- ---------------------------------------------------------------------------
local function PetLevel(i)
    local lv = 0
    if Pet and type(Pet.GetLevel) == "function" then
        pcall(function() lv = tonumber(Pet:GetLevel(i)) or 0 end)
    end
    return lv
end

function KL3DUI.EnsurePet(targetIdx, maxPetLevel, chiKhiTrong)
    targetIdx = tonumber(targetIdx) or -1
    maxPetLevel = tonumber(maxPetLevel) or 0
    if not Pet or KL3DUI.IsDead() then return end
    -- Tự thu Pet khi đạt cấp >= maxPetLevel
    if maxPetLevel > 0 then
        local cur = ActivePetIndex()
        if cur >= 0 and PetLevel(cur) >= maxPetLevel then
            KL3DUI.RecallPet()
            return
        end
    end
    -- LOGIC-01 (L17): RunPetCare đang gọi pet phụ ra dùng chiêu thì chưa kéo pet chính về (tối đa 8 lần gọi)
    local giu = KL3DUI._petGiu
    if giu and targetIdx ~= giu.idx then
        giu.lan = giu.lan - 1
        if giu.lan > 0 then return end
        KL3DUI._petGiu = nil
        KL3DUI._petGiuHet = giu.khoa
    end
    if chiKhiTrong and ActivePetIndex() >= 0 then return end
    if targetIdx < 0 or targetIdx >= PetCount() then return end
    if maxPetLevel > 0 and PetLevel(targetIdx) >= maxPetLevel then return end
    if IsPetActive(targetIdx) then return end

    if type(Pet.Go_Fight) == "function" then
        pcall(function() Pet:Go_Fight(targetIdx) end)
    elseif type(GetPetFightAction) == "function" then
        pcall(function()
            local act = GetPetFightAction(targetIdx)
            if act and type(act.DoAction) == "function" then act:DoAction() end
        end)
    end
end

function KL3DUI.RecallPet()
    local i = ActivePetIndex()
    if i < 0 or not Pet then return end
    if type(Pet.Go_Relax) == "function" then
        pcall(function() Pet:Go_Relax(i) end)
    elseif type(GetPetRelaxAction) == "function" then
        pcall(function()
            local act = GetPetRelaxAction(i)
            if act and type(act.DoAction) == "function" then act:DoAction() end
        end)
    end
end

--- MENU-01 (46k): Xuất (mode=1) / Thu (mode=0) pet từ menu chuột phải.
function KL3DUI.MenuPet(mode, idx)
    if not Pet then __KL3D_OUT = "LOI|khong co Pet API" return end
    local cnt = PetCount()
    if cnt <= 0 then __KL3D_OUT = "KHONG_CO_PET" return end
    if mode == 1 then
        if KL3DUI.IsDead() then __KL3D_OUT = "BO_QUA|dang chet" return end
        local target = tonumber(idx) or 0
        if target < 0 or target >= cnt then target = 0 end
        KL3DUI._petGiu = nil
        KL3DUI.EnsurePet(target, 0)
        __KL3D_OUT = "OK|xuat " .. tostring(target)
        return
    end
    KL3DUI.RecallPet()
    __KL3D_OUT = "OK|thu"
end

local function TryCastPetSkill(keywords)
    local hasPetEnum = (Pet ~= nil and type(Pet.EnumPetSkillBarItem) == "function")
    local hasGlobEnum = (type(EnumPetSkillBarItem) == "function")
    if (not hasPetEnum) and (not hasGlobEnum) then return false end
    local cnt = 6
    if Pet ~= nil and type(Pet.GetPetSkillBarItemCount) == "function" then
        local ok, n = pcall(function() return Pet:GetPetSkillBarItemCount() end)
        if ok and tonumber(n) and tonumber(n) > 0 then cnt = tonumber(n) end
    elseif type(GetPetSkillBarItemCount) == "function" then
        local ok, n = pcall(GetPetSkillBarItemCount)
        if ok and tonumber(n) and tonumber(n) > 0 then cnt = tonumber(n) end
    end
    for i = 0, cnt - 1 do
        local ok, act = false, nil
        if hasPetEnum then
            ok, act = pcall(function() return Pet:EnumPetSkillBarItem(i) end)
        else
            ok, act = pcall(EnumPetSkillBarItem, i)
        end
        if ok and act and ActionId(act) > 0 then
            local name = ""
            pcall(function()
                if type(act.GetName) == "function" then name = tostring(act:GetName() or "") end
            end)
            local matched = (table.getn(keywords) == 0) or MatchAny(GL(name), keywords)
            if matched and type(act.DoAction) == "function" then
                if pcall(function() act:DoAction() end) then return true end
            end
        end
    end
    return false
end

-- Cộng Sinh / Huyết Tế / Tự AOE (GAutoFree PetActions.CS_HT)
local PET_AOE_KEYS = K{ "gầm", "hống", "bão", "lôi", "hỏa", "băng", "độc", "quần" }
function KL3DUI.RunPetCare(useCS, petCsIdx, useHT, petHtIdx, useAOE, mainPetIdx, hpThresh, mpThresh, nowMs)
    if not Player or KL3DUI.IsDead() then return end
    nowMs = tonumber(nowMs) or 0
    petCsIdx = tonumber(petCsIdx) or -1
    petHtIdx = tonumber(petHtIdx) or -1
    mainPetIdx = tonumber(mainPetIdx) or -1
    local hpPct, mpPct = KL3DUI.HpPct(), KL3DUI.MpPct()

    local csCut = (hpThresh and hpThresh > 0) and hpThresh or 70
    local htCut = (mpThresh and mpThresh > 0) and mpThresh or 50

    -- L17: pet phụ gọi mãi không dùng được chiêu thì nghỉ 60 giây, trả pet chính về
    if KL3DUI._petGiuHet then
        Mark(KL3DUI._petGiuHet .. "_nghi", nowMs)
        KL3DUI._petGiuHet = nil
    end
    local function DungChieuPetPhu(khoa, can, idx, tuKhoa)
        local giu = KL3DUI._petGiu
        if not can then
            if giu and giu.khoa == khoa then KL3DUI._petGiu = nil end
            return
        end
        if not Ready(khoa, nowMs, 4500) or not Ready(khoa .. "_nghi", nowMs, 60000) then return end
        if giu and giu.khoa ~= khoa then return end
        if idx >= 0 and not IsPetActive(idx) then
            if not giu and idx ~= mainPetIdx and idx < PetCount() then
                KL3DUI._petGiu = { idx = idx, khoa = khoa, lan = 8 }
            end
            KL3DUI.EnsurePet(idx)
        end
        if TryCastPetSkill(tuKhoa) then
            Mark(khoa, nowMs)
            KL3DUI._petGiu = nil
            if mainPetIdx >= 0 and mainPetIdx ~= idx then KL3DUI.EnsurePet(mainPetIdx) end
        end
    end
    DungChieuPetPhu("cs", useCS and hpPct > 0 and hpPct < csCut, petCsIdx, K{ "cộng sinh", "cong sinh" })
    DungChieuPetPhu("ht", useHT and mpPct > 0 and mpPct < htCut, petHtIdx, K{ "huyết tế", "huyet te" })

    if useAOE and Ready("aoe", nowMs, 2700) then
        if TryCastPetSkill(PET_AOE_KEYS) then
            Mark("aoe", nowMs)
        end
    end
end

-- ---------------------------------------------------------------------------
-- Kỹ năng
-- ---------------------------------------------------------------------------
local function FindAndCastSkill(keywords, skillId, diagNm, nowMs, checkCd, minMp)
    if type(EnumAction) ~= "function" then return false, "" end
    if minMp and minMp > 0 and Player and type(Player.GetData) == "function" then
        local okMp, mp = pcall(function() return tonumber(Player:GetData("MP")) end)
        if okMp and mp and mp < minMp then return false, "HET_MP" end
    end
    local maxN = 59
    if type(GetActionNum) == "function" then
        local okN, n = pcall(GetActionNum, "skill")
        if okN and tonumber(n) and tonumber(n) > maxN then maxN = tonumber(n) end
    end
    if maxN > 120 then maxN = 120 end
    local tNow = tonumber(nowMs) or 0
    local foundOnCd = false
    for i = 0, maxN do
        local ok, act = pcall(EnumAction, i, "skill")
        if ok and act and ActionId(act) > 0 then
            local hit = false
            local defId = 0
            local name = ""
            pcall(function()
                if type(act.GetDefineID) == "function" then defId = tonumber(act:GetDefineID()) or 0 end
                if type(act.GetName) == "function" then name = tostring(act:GetName() or "") end
            end)
            if skillId and skillId > 0 then
                hit = (defId == skillId)
            end
            if not hit and keywords then
                hit = MatchAny(GL(name), keywords)
            end
            if hit then
                if checkCd and type(act.GetCoolDown) == "function" then
                    local okCd, cd = pcall(function() return tonumber(act:GetCoolDown()) end)
                    if okCd and cd and cd > 0 then
                        foundOnCd = true
                        hit = false
                    end
                end
            end
            if hit then
                local actId = ActionId(act)
                if type(act.DoAction) == "function" then
                    local okD, errD = pcall(function() act:DoAction() end)
                    if okD then return true, "act:DoAction" end
                    if diagNm and Ready("nmdoerr", tNow, 60000) then
                        Mark("nmdoerr", tNow)
                        Notify(ToGame("Buff Nga My: thấy ") .. tostring(defId) .. "-" .. SafeStr(name) .. ToGame(" nhưng DoAction lỗi: ") .. tostring(errD))
                    end
                end
                if type(act.DoSubAction) == "function" then
                    local okS = pcall(function() act:DoSubAction() end)
                    if okS then return true, "act:DoSubAction" end
                end
                -- ITEM-03: không mượn ô Tay nải; ưu tiên nút sẵn -> CommonSkill_Skill1 -> MainMenuBar
                if actId > 0 then
                    local okB, viaB = U03.CastSkillViaButton(actId, true, tNow > 0 and tNow or nil)
                    if okB then return true, viaB end
                end
                if diagNm and Ready("nmcastfail", tNow, 60000) then
                    Mark("nmcastfail", tNow)
                    Notify(ToGame("Buff Nga My: thấy ") .. tostring(defId) .. "-" .. SafeStr(name) .. ToGame(" (actId=") .. tostring(actId) .. ToGame(") nhưng thử mọi cách đều thất bại"))
                end
            end
        end
    end
    if foundOnCd then return false, "DANG_HOI" end
    return false, ""
end
KL3DUI.FindAndCastSkill = FindAndCastSkill

-- ---------------------------------------------------------------------------
-- BUFF-01: phân loại kỹ năng từ mô tả, đọc phím F, và BuffStep
-- ---------------------------------------------------------------------------
local BF_UY_OLD = GL(ToGame("uỷ"))
local BF_UY_NEW = GL(ToGame("ủy"))

local function BfStripColor(s)
    s = tostring(s or "")
    s = string.gsub(s, "#c%x%x%x%x%x%x", "")
    s = string.gsub(s, "#[GWY]", "")
    s = string.gsub(s, "#r", string.char(10))
    return s
end

local function BfNormVn(s)
    local r = GL(s or "")
    if BF_UY_OLD ~= BF_UY_NEW then
        r = string.gsub(r, BF_UY_OLD, BF_UY_NEW)
    end
    return r
end

local BF_K_BIDONG   = BfNormVn(ToGame("bị động"))
local BF_K_THE      = BfNormVn(ToGame("không thể tác dụng cùng"))
local BF_K_VOI      = BfNormVn(ToGame("với"))
local BF_K_TIEUHAO  = BfNormVn(ToGame("tiêu hao"))
local BF_K_NOKHI    = BfNormVn(ToGame("nộ khí"))
local BF_K_DANH     = {
    BfNormVn(ToGame("cần trang bị vũ khí")),
    BfNormVn(ToGame("tấn công đơn thể")),
    BfNormVn(ToGame("công kích đơn")),
}
local BF_K_KEODAI   = BfNormVn(ToGame("kéo dài"))
local BF_K_HOI      = {
    BfNormVn(ToGame("trị liệu")),
    BfNormVn(ToGame("hồi sinh")),
    BfNormVn(ToGame("hồi phục huyết")),
}
local BF_K_NEED     = BfNormVn(ToGame("cần trạng thái"))
local BF_K_BANNO    = BfNormVn(ToGame("bán nộ"))
local BF_K_DAYNO    = BfNormVn(ToGame("đầy nộ"))
local BF_K_PHUCHOI  = BfNormVn(ToGame("thời gian phục hồi"))
local BF_K_HOIPHUC  = BfNormVn(ToGame("thời gian hồi phục"))
local BF_K_VANKHI   = BfNormVn(ToGame("thời gian vận khí"))
local BF_K_CULY     = BfNormVn(ToGame("cự ly hiệu quả"))
local BF_K_PHUT     = BfNormVn(ToGame("phút"))
local BF_K_GIAY     = BfNormVn(ToGame("giây"))
local BF_K_TRONG    = BfNormVn(ToGame("trong"))

local function BfMatchAnyNorm(low, list)
    for _, k in ipairs(list) do
        if string.find(low, k, 1, true) then return true end
    end
    return false
end

local function BfParseDurAfter(low, key)
    local best = 0
    local pos = 1
    local klen = string.len(key)
    local tlen = string.len(BF_K_TRONG)
    local plen = string.len(BF_K_PHUT)
    local glen = string.len(BF_K_GIAY)
    while true do
        local s1, e1 = string.find(low, key, pos, true)
        if not s1 then break end
        pos = e1 + 1
        local sub = string.sub(low, e1 + 1, e1 + 48)
        sub = string.gsub(sub, "^[:%s]+", "")
        if string.sub(sub, 1, tlen) == BF_K_TRONG then
            local afterT = string.sub(sub, tlen + 1, tlen + 1)
            if afterT == " " or afterT == string.char(9) then
                sub = string.gsub(string.sub(sub, tlen + 1), "^%s+", "")
            end
        end
        local _, _, numStr, rest = string.find(sub, "^(%d+%.?%d*)%s*(.*)")
        if numStr then
            local val = tonumber(numStr) or 0
            if val > 0 then
                if string.sub(rest, 1, plen) == BF_K_PHUT then
                    val = val * 60
                    if val > best then best = val end
                elseif string.sub(rest, 1, glen) == BF_K_GIAY then
                    if val > best then best = val end
                end
            end
        end
        if klen <= 0 then break end
    end
    return best
end

local function BfExtractPhrase(cleanDesc, low, key, stripVoi)
    local s1, e1 = string.find(low, key, 1, true)
    if not s1 then return "" end
    local raw = string.sub(cleanDesc, e1 + 1)
    local nl = string.find(raw, "[\n\r%.,;]")
    if nl then raw = string.sub(raw, 1, nl - 1) end
    raw = Trim(raw)
    if stripVoi and raw ~= "" then
        local rLow = BfNormVn(raw)
        local vlen = string.len(BF_K_VOI)
        if string.sub(rLow, 1, vlen) == BF_K_VOI then
            local nc = string.sub(rLow, vlen + 1, vlen + 1)
            if nc == " " or nc == string.char(9) then
                raw = Trim(string.sub(raw, vlen + 1))
            end
        end
    end
    return raw
end

local function BfHasNoKhiCost(low)
    local pos = 1
    while true do
        local s1, e1 = string.find(low, BF_K_TIEUHAO, pos, true)
        if not s1 then return false end
        local win = string.sub(low, e1 + 1, e1 + 32)
        if string.find(win, BF_K_NOKHI, 1, true) then return true end
        pos = e1 + 1
    end
end

--- Phân loại kỹ năng từ mô tả thật của game -> kind, sec, other, need, cd
function KL3DUI.SkillKind(defId, name, desc, xinfa)
    defId = tonumber(defId) or 0
    local _ = name
    local clean = BfStripColor(desc)
    if Trim(clean) == "" then
        return "LA", 0, "", "", 0
    end
    local low = BfNormVn(clean)
    local cd1 = BfParseDurAfter(low, BF_K_PHUCHOI)
    local cd2 = BfParseDurAfter(low, BF_K_HOIPHUC)
    local cd = (cd2 > cd1) and cd2 or cd1
    local dur = BfParseDurAfter(low, BF_K_KEODAI)

    local need = BfExtractPhrase(clean, low, BF_K_NEED, false)
    if need ~= "" then
        local nLow = BfNormVn(need)
        if string.find(nLow, BF_K_BANNO, 1, true) or string.find(nLow, BF_K_DAYNO, 1, true) then
            need = ""
        end
    end

    -- 411 Hồi Thiên Thuật bị cấm dùng: xếp vào hồi máu để ẩn khỏi cả hai khung
    if defId == 411 then return "HOI", 0, "", need, cd end
    if defId == 447 then
        return "LA", 0, "", need, cd
    end
    if defId == 409 or defId == 413 then
        local sCd = cd > 0 and math.floor(cd + 0.5) or ((defId == 409) and 60 or 300)
        return "BUFF", sCd, "", need, cd
    end

    -- 1. Bị động
    if string.find(low, BF_K_BIDONG, 1, true) then
        return "BIDONG", 0, "", need, cd
    end
    -- 2. Thế không hạn
    if string.find(low, BF_K_THE, 1, true) then
        local other = BfExtractPhrase(clean, low, BF_K_THE, true)
        return "THE", 0, other, need, cd
    end
    -- 3. Chiêu nộ
    if BfHasNoKhiCost(low) then
        return "NO", 0, "", need, cd
    end
    -- 4. Chiêu chung và tân thủ (xinfa âm), kể cả chiêu tân thủ có tấn công: ẩn. Giữ lại buff từ 60 s (241, 246)
    local xf = tonumber(xinfa)
    if xf ~= nil and xf < 0 and dur < 60 then
        return "CHUNG", 0, "", need, cd
    end
    -- 5. Đánh
    if BfMatchAnyNorm(low, BF_K_DANH) then
        return "DANH", 0, "", need, cd
    end
    -- 6. Hồi máu / hồi sinh (chỉ khi không có buff kéo dài >= 60s như Hàm Tiếu 439)
    if dur < 60 and BfMatchAnyNorm(low, BF_K_HOI) then
        return "HOI", 0, "", need, cd
    end
    -- 7. Buff có hạn >= 60s
    if dur >= 60 then
        return "BUFF", math.floor(dur + 0.5), "", need, cd
    end
    -- 8. Chưa rõ
    return "LA", 0, "", need, cd
end

local function BfSanitizeField(s)
    local r = string.gsub(tostring(s or ""), "[|~" .. string.char(10) .. string.char(13) .. "]", " ")
    return Trim(r)
end

--- Liệt kê toàn bộ kỹ năng nhân vật đã học (EnumAction "skill") dạng "defId~ten~kind~sec~need~other|..."
function KL3DUI.ListSkills()
    if type(EnumAction) ~= "function" then __KL3D_OUT = "" return "" end
    local maxN = 60
    if type(GetActionNum) == "function" then
        local okN, n = pcall(GetActionNum, "skill")
        if okN and tonumber(n) and tonumber(n) > 0 then maxN = tonumber(n) end
    end
    if maxN > 120 then maxN = 120 end
    local out, seen = {}, {}
    for i = 0, maxN - 1 do
        local ok, act = pcall(EnumAction, i, "skill")
        if ok and act and ActionId(act) > 0 then
            local defId, nm, desc, xf = 0, "", "", nil
            pcall(function()
                if type(act.GetDefineID) == "function" then defId = tonumber(act:GetDefineID()) or 0 end
                if type(act.GetName) == "function" then nm = tostring(act:GetName() or "") end
                if type(act.GetDesc) == "function" then desc = tostring(act:GetDesc() or "") end
                if type(act.GetOwnerXinfa) == "function" then xf = tonumber(act:GetOwnerXinfa()) end
            end)
            if defId > 0 and nm ~= "" and not seen[defId] then
                seen[defId] = true
                local kind, sec, other, need = KL3DUI.SkillKind(defId, nm, desc, xf)
                nm = BfSanitizeField(nm)
                other = BfSanitizeField(other)
                need = BfSanitizeField(need)
                table.insert(out, tostring(defId) .. "~" .. nm .. "~" .. kind .. "~" .. tostring(sec or 0) .. "~" .. need .. "~" .. other)
            end
        end
    end
    __KL3D_OUT = table.concat(out, "|")
    return __KL3D_OUT
end

--- Đọc tên kỹ năng đang gắn trên thanh phím F1..F10 -> "1~tên|2~|..."
function KL3DUI.ListFSlots()
    local res = ""
    pcall(function()
        local idToName = {}
        if type(EnumAction) == "function" then
            local maxN = 60
            if type(GetActionNum) == "function" then
                local okN, n = pcall(GetActionNum, "skill")
                if okN and tonumber(n) and tonumber(n) > 0 then maxN = tonumber(n) end
            end
            if maxN > 120 then maxN = 120 end
            for k = 0, maxN - 1 do
                local ok, act = pcall(EnumAction, k, "skill")
                if ok and act then
                    local aid = ActionId(act)
                    if aid > 0 then
                        local nm = ""
                        pcall(function()
                            if type(act.GetName) == "function" then nm = tostring(act:GetName() or "") end
                        end)
                        if nm ~= "" then idToName[aid] = BfSanitizeField(nm) end
                    end
                end
            end
        end
        local env = _G["MainMenuBar_Env"]
        local out = {}
        for i = 1, 10 do
            local nm = ""
            if type(env) == "table" then
                local btn = env["Button_Action" .. tostring(i)]
                if btn and type(btn.GetActionItem) == "function" then
                    local okId, aid = pcall(function() return tonumber(btn:GetActionItem()) end)
                    if okId and aid and aid > 0 and idToName[aid] then
                        nm = idToName[aid]
                    end
                end
            end
            table.insert(out, tostring(i) .. "~" .. nm)
        end
        res = table.concat(out, "|")
    end)
    __KL3D_OUT = res
    return res
end

--- Tung kỹ năng theo mã: "F:1".."F:10" (thanh phím) hoặc "S:<defId>" (gọi thẳng theo DefineID)
function KL3DUI.CastSkillKey(key, nowMs)
    if KL3DUI.IsDead() then __KL3D_OUT = "HUT" return false end
    if KL3DUI.NmGate and KL3DUI.NmGate(nowMs) then __KL3D_OUT = "HUT" return false end
    key = tostring(key or "")
    if string.sub(key, 1, 2) == "F:" then
        local slot = tonumber(string.sub(key, 3)) or 0
        if slot >= 1 and slot <= 10 then
            KL3DUI.CastSlot(slot)
            __KL3D_OUT = "OK"
            return true
        end
        __KL3D_OUT = "HUT"
        return false
    elseif string.sub(key, 1, 2) == "S:" then
        local defId = tonumber(string.sub(key, 3)) or 0
        if defId > 0 then
            local ok = FindAndCastSkill(nil, defId)
            __KL3D_OUT = ok and "OK" or "HUT"
            return ok
        end
        __KL3D_OUT = "HUT"
        return false
    end
    __KL3D_OUT = "HUT"
    return false
end

--- Tung kỹ năng Buff hỗ trợ định kỳ: bỏ qua khi đang chết, mở hội thoại NPC hoặc mở Hiệu buôn
function KL3DUI.CastBuffKey(key, nowMs)
    if KL3DUI.IsDead() then return false end
    if KL3DUI.NpcDialogOpen and KL3DUI.NpcDialogOpen() then return false end
    local env = _G["CityShop_Env"]
    if type(env) == "table" and env.this then
        local vis = false
        pcall(function() vis = (env.this:IsVisible() == true or env.this:IsVisible() == 1) end)
        if vis then return false end
    end
    return KL3DUI.CastSkillKey(key, nowMs)
end

-- ---------------------------------------------------------------------------
-- 46o: Kinh Mạch Nghịch Hành (Tinh Túc: kỹ năng 447, chỉ dùng khi ở Thủy Độn)
-- ---------------------------------------------------------------------------
local KMNH_TD_KEYS = K{ "thủy độn", "thuy don" }

local function HasSkillDefId(skillId)
    if type(EnumAction) ~= "function" then return false end
    local maxN = 59
    if type(GetActionNum) == "function" then
        local okN, n = pcall(GetActionNum, "skill")
        if okN and tonumber(n) and tonumber(n) > maxN then maxN = tonumber(n) end
    end
    if maxN > 120 then maxN = 120 end
    for i = 0, maxN do
        local ok, act = pcall(EnumAction, i, "skill")
        if ok and act and ActionId(act) > 0 then
            local defId = 0
            pcall(function()
                if type(act.GetDefineID) == "function" then defId = tonumber(act:GetDefineID()) or 0 end
            end)
            if defId == skillId then return true end
        end
    end
    return false
end

local function KmnhHasSkill(st, skillId, nowMs)
    st.skCache = st.skCache or {}
    local entry = st.skCache[skillId]
    if entry and nowMs >= entry.at and (nowMs - entry.at) < 60000 then
        return entry.val
    end
    local has = HasSkillDefId(skillId)
    st.skCache[skillId] = { val = has, at = nowMs }
    return has
end

local function KmnhReadBuffs()
    if GAutoAdapter and type(GAutoAdapter.BuffList) == "function" then
        local ok, list = pcall(GAutoAdapter.BuffList)
        if ok then return list end
    end
    return nil
end

local function KmnhInThuyDon(buffs)
    if not buffs then return false end
    for _, b in ipairs(buffs) do
        local tp = tostring(b.tip or "")
        if tp ~= "" and MatchAny(GL(tp), KMNH_TD_KEYS) then
            return true
        end
    end
    return false
end

local function KmnhFormatBuffs(buffs)
    if not buffs or table.getn(buffs) == 0 then return ToGame("(trống)") end
    local parts = {}
    for i, b in ipairs(buffs) do
        local ic = SafeStr(b.icon or "")
        local tp = SafeStr(b.tip or "")
        if string.len(tp) > 40 then tp = string.sub(tp, 1, 40) .. "..." end
        table.insert(parts, ic .. "|" .. tp)
        if i >= 12 then break end
    end
    local s = table.concat(parts, "; ")
    if string.len(s) > 350 then s = string.sub(s, 1, 350) .. "..." end
    return s
end

local function KmnhNoIncResult(st, nowMs)
    if st.noIncLogAt == nil or nowMs < st.noIncLogAt or (nowMs - st.noIncLogAt) >= 600000 then
        st.noIncLogAt = nowMs
        return "KMNH_KHI_KHONG_TANG"
    end
    return ""
end

function KL3DUI.KMNHStep(mpBelow, hpAbove, nowMs)
    local ok, res = pcall(function()
        mpBelow = tonumber(mpBelow) or 70
        hpAbove = tonumber(hpAbove) or 70
        nowMs = tonumber(nowMs) or 0

        if not Player then return "" end
        KL3DUI._kmnh = KL3DUI._kmnh or {}
        local st = KL3DUI._kmnh

        -- 1. Bỏ qua: chết, mở hội thoại NPC, cưỡi ngựa
        if KL3DUI.IsDead() then return "" end
        if KL3DUI.NpcDialogOpen and KL3DUI.NpcDialogOpen() then return "" end
        if KL3DUI.IsMounted and KL3DUI.IsMounted() then return "" end

        local mpPct = KL3DUI.MpPct()
        local hpPct = KL3DUI.HpPct()

        -- 2. So khí sau lần bấm 447 trước (>= 1,5 s) khi chưa xác nhận Thủy Độn
        if st.lastMp ~= nil and st.lastCastAt ~= nil and mpPct > 0 then
            local dt = nowMs - st.lastCastAt
            if dt < 0 or dt >= 1500 then
                local prevMp = st.lastMp
                st.lastMp = nil
                st.lastCastAt = nil
                if dt < 0 or dt <= 15000 then
                    if mpPct > prevMp + 0.1 then
                        st.fails = 0
                    else
                        st.fails = (st.fails or 0) + 1
                        if st.fails >= 2 then
                            st.restUntil = nowMs + 30000
                            st.restSince = nowMs
                            st.fails = 0
                            return KmnhNoIncResult(st, nowMs)
                        end
                    end
                end
            end
        end

        -- 3. Ngưỡng khí / máu
        if mpPct <= 0 or mpPct >= mpBelow or hpPct <= hpAbove then return "" end

        -- 4. Chưa học 447: trả "" im lặng (cache 60 s rồi kiểm lại, không tắt vĩnh viễn)
        if not KmnhHasSkill(st, 447, nowMs) then return "" end

        -- 5. Nghỉ 30 s sau khi khí không tăng 2 lần liên tiếp
        if st.restUntil and st.restUntil > 0 then
            if nowMs < st.restUntil and (st.restSince == nil or nowMs >= st.restSince) then
                return ""
            end
            st.restUntil = 0
            st.restSince = nil
        end

        -- 6. Đọc buff qua GAutoAdapter.BuffList(): log 1 lần/phiên khi đọc được buff
        local buffs = KmnhReadBuffs()
        if buffs ~= nil and table.getn(buffs) > 0 and not st.buffLogged then
            st.buffLogged = true
            return "KMNH_BUFF|" .. KmnhFormatBuffs(buffs)
        end

        local inTd = KmnhInThuyDon(buffs)
        if inTd then
            st.fails = 0
            st.lastMp = nil
            st.lastCastAt = nil
        end

        -- 7. Bấm 447 nếu hết hồi (1,5 s); không bao giờ bấm 446
        if Ready("kmnh", nowMs, 1500) then
            local okCast = FindAndCastSkill(nil, 447, nil, nowMs)
            Mark("kmnh", nowMs)
            if okCast then
                if not inTd then
                    st.lastMp = mpPct
                    st.lastCastAt = nowMs
                end
                return "KMNH_DUNG|khi=" .. tostring(math.floor(mpPct + 0.5)) .. "%"
            elseif not inTd then
                st.fails = (st.fails or 0) + 1
                if st.fails >= 2 then
                    st.restUntil = nowMs + 30000
                    st.restSince = nowMs
                    st.fails = 0
                    return KmnhNoIncResult(st, nowMs)
                end
            end
        end

        return ""
    end)
    local out = ok and tostring(res or "") or ("KMNH_LOI|" .. SafeStr(res))
    __KL3D_OUT = out
    return out
end

--- Bấm ô kỹ năng F1..F10 trên thanh chính (giữ nguyên cơ chế bản tự chế)
function KL3DUI.CastSlot(slot)
    slot = tonumber(slot) or 0
    if slot <= 0 or KL3DUI.IsDead() then return end
    if type(MainMenuBar_Clicked) == "function" then
        pcall(MainMenuBar_Clicked, slot)
    elseif type(EnumAction) == "function" then
        pcall(function()
            local a = EnumAction(slot - 1, "skill")
            if a and type(a.DoAction) == "function" then a:DoAction() end
        end)
    end
end

--- Khinh công chạy nhanh theo môn phái (GAuto: bảng RunFastTN trong TLBB.db)
function KL3DUI.UseRunFastSkill(nowMs)
    nowMs = tonumber(nowMs) or 0
    if not GAutoSpecs or not GAutoSpecs.RunFastTN or KL3DUI.IsDead() then return false end
    for _, sk in ipairs(GAutoSpecs.RunFastTN) do
        local key = "runfast_" .. tostring(sk.skillId)
        local cd = (tonumber(sk.delay) or 30) * 1000
        if Ready(key, nowMs, cd) then
            -- Chỉ kỹ năng nhân vật đã học mới có trên danh sách skill => tự lọc theo môn phái
            if FindAndCastSkill(K{ Trim(sk.skillName or "") }, sk.skillId) then
                Mark(key, nowMs)
                return true
            end
        end
    end
    return false
end

-- ---------------------------------------------------------------------------
-- Buff Nga My (NM-02: chuẩn hoá theo KL3D skilltemplate_v1 / KL3DClient.exe + iAuto)
--   * 424 = Thanh Tâm Phổ Thiện Chú (ưu tiên tuyệt đối: niệm 1s, hồi 1.3s, tầm 15m, MP 21)
--   * 407 = Xung Hư Dưỡng Khí (dự phòng khi chưa học 424: niệm 4s, hồi 1.3s, tầm 15m, MP 24)
--   * 406 = Phật Quang Phổ Chiếu (niệm 3s, bán kính 7m, MP 24; chỉ niệm khi có >= 1 người tụt máu)
--   * 408 = Khởi Tử Hồi Sinh (niệm 10s, tầm 2m, MP 250; tự chạy lại sát xác đồng đội <= 2m)
-- ---------------------------------------------------------------------------
local NM_HEAL_KEYS = K{ "thanh tâm", "thanh tam", "tĩnh tâm" }
local NM_XHDK_KEYS = K{ "xung hư dưỡng khí", "xung hu duong khi", "dưỡng khí", "duong khi" }
local NM_PQ_KEYS = K{ "phật quang", "phat quang" }
local NM_REVIVE_KEYS = K{ "khởi tử", "khoi tu", "hồi sinh", "hoi sinh" }

KL3DUI._nmCastUntil = KL3DUI._nmCastUntil or 0
KL3DUI._nm = KL3DUI._nm or {}
KL3DUI._nmNeedAt = KL3DUI._nmNeedAt or 0
KL3DUI._nmLastNow = KL3DUI._nmLastNow or 0

local function NmReadAct()
    if type(KL3D_ActionState) ~= "function" then return -1 end
    local ok, v = pcall(KL3D_ActionState)
    if not ok then return -1 end
    local n = tonumber(v)
    if n == nil then return -1 end
    return n
end

local function NmReadMainTargetSid()
    if type(KL3D_MainTargetNpc) ~= "function" then return nil end
    local ok, raw = pcall(KL3D_MainTargetNpc)
    if not ok or type(raw) ~= "string" or raw == "" then return nil end
    local sep = string.find(raw, "|", 1, true)
    local s = sep and string.sub(raw, 1, sep - 1) or raw
    local sid = tonumber(s)
    if sid and sid > 0 then return sid end
    return nil
end

local function NmRestoreTarget()
    local nm = KL3DUI._nm
    if not nm or not nm.restoreSid then return end
    local sid = nm.restoreSid
    nm.restoreSid = nil
    if type(KL3D_SelectTarget) == "function" then
        pcall(KL3D_SelectTarget, tostring(sid))
    end
end

local function NmReadMemberHp(idx)
    if idx == nil or not DataPool or type(DataPool.GetTeamMemberInfo) ~= "function" then return nil, false end
    local hpVal, hpMax, isDead = nil, nil, 0
    local ok = pcall(function()
        local _, _, h1, h2, _, _, _, _, _, _, dd = DataPool:GetTeamMemberInfo(idx)
        hpVal = tonumber(h1)
        hpMax = tonumber(h2)
        isDead = tonumber(dd) or 0
    end)
    if not ok then return nil, false end
    if isDead == 1 then return 0, true end
    if hpMax and hpMax > 0 and hpVal ~= nil then
        return (hpVal / hpMax) * 100, false
    elseif hpVal ~= nil then
        return (hpVal <= 1.0) and (hpVal * 100) or hpVal, false
    end
    return nil, false
end

local function NmSkillOnCooldown(skillId)
    local id = tonumber(skillId) or 0
    if id <= 0 or type(EnumAction) ~= "function" then return false end
    local maxN = 59
    if type(GetActionNum) == "function" then
        local okN, n = pcall(GetActionNum, "skill")
        if okN and tonumber(n) and tonumber(n) > maxN then maxN = tonumber(n) end
    end
    if maxN > 120 then maxN = 120 end
    for i = 0, maxN do
        local ok, act = pcall(EnumAction, i, "skill")
        if ok and act and ActionId(act) > 0 then
            local defId = 0
            pcall(function()
                if type(act.GetDefineID) == "function" then defId = tonumber(act:GetDefineID()) or 0 end
            end)
            if defId == id then
                if type(act.GetCoolDown) == "function" then
                    local okCd, cd = pcall(function() return tonumber(act:GetCoolDown()) end)
                    if okCd and cd and cd > 0 then return true end
                end
                return false
            end
        end
    end
    return false
end

local function NmInRest(nowMs)
    local nm = KL3DUI._nm
    if not nm or not nm.restUntil or nm.restUntil == 0 then return false end
    if nowMs < nm.restUntil and (nm.restUntil - nowMs) <= 20000 then
        return true
    end
    nm.restUntil = 0
    return false
end

local function NmTargetHpImproved(nm)
    local tk = nm.targetKind
    local oldHp = tonumber(nm.targetHp) or 0
    if tk == "self" then
        return KL3DUI.HpPct() > oldHp + 0.1
    elseif tk == "pet" then
        local pi = ActivePetIndex()
        if pi >= 0 then
            return PetHpPct(pi) > oldHp + 0.1
        end
        return false
    elseif tk == "member" then
        local curHp = NmReadMemberHp(nm.targetIdx)
        return curHp ~= nil and curHp > oldHp + 0.1
    elseif tk == "pq" then
        if nm.targetIdx ~= nil then
            local curHp = NmReadMemberHp(nm.targetIdx)
            if curHp ~= nil and curHp > oldHp + 0.1 then return true end
        else
            if KL3DUI.HpPct() > oldHp + 0.1 then return true end
        end
        return false
    elseif tk == "revive" then
        local curHp, dead = NmReadMemberHp(nm.targetIdx)
        return curHp ~= nil and (not dead) and curHp > 0
    end
    return false
end

function KL3DUI.NmGate(nowMs)
    KL3DUI._nm = KL3DUI._nm or {}
    local nm = KL3DUI._nm
    if nowMs == nil then
        nowMs = KL3DUI._nmLastNow or 0
        if nowMs <= 0 then return false end
    else
        nowMs = tonumber(nowMs) or 0
        if nowMs > 0 then KL3DUI._nmLastNow = nowMs end
    end
    if nm.phase ~= "BUFF" and NmInRest(nowMs) then
        KL3DUI._nmCastUntil = 0
        nm.phase = nil
        NmRestoreTarget()
        return false
    end
    local untilMs = tonumber(KL3DUI._nmCastUntil) or 0
    if untilMs <= 0 then
        return false
    end
    -- Chặn đồng hồ lùi hoặc quá hạn tối đa 12000 ms
    if (untilMs - nowMs) > 12000 or (nm.castAt and nm.castAt > 0 and nowMs < nm.castAt) then
        KL3DUI._nmCastUntil = 0
        nm.phase = nil
        NmRestoreTarget()
        return false
    end
    if nm.phase == "CAST" then
        local act = NmReadAct()
        if act == 5 then
            nm.seen = true
        elseif nm.seen and act >= 0 then
            KL3DUI._nmCastUntil = 0
            nm.phase = nil
            nm.fails = 0
            NmRestoreTarget()
            return false
        elseif act >= 0 and nm.castAt and (nowMs - nm.castAt) < 1000 then
            if (nowMs - nm.castAt) >= 300 then nm.sampled = true end
        elseif act >= 0 and nm.castAt then
            -- Chiêu niệm ngắn (Thanh Tâm 1 s): nếu chưa đọc được trạng thái lần nào giữa lúc niệm thì không biết
            -- hụt hay không (đang bị đánh nên HP không tăng), không tính hụt.
            local ngan = (untilMs - nm.castAt) < 2000
            if (nm.sampled or not ngan) and not NmTargetHpImproved(nm) and not NmSkillOnCooldown(nm.skillId) then
                KL3DUI._nmCastUntil = 0
                nm.phase = nil
                nm.fails = (nm.fails or 0) + 1
                if nm.kind == "pq" then KL3DUI._last["nmpq"] = nil end
                if nm.kind == "revive" then KL3DUI._last["nmrevive"] = nil end
                if Ready("nmmisscast", nowMs, 60000) then
                    Mark("nmmisscast", nowMs)
                    local mBit = (KL3DUI.IsMounted and KL3DUI.IsMounted()) and "1" or "0"
                    Notify(ToGame("Buff Nga My: " .. tostring(nm.skillName or "chiêu") .. " không lên (act=" .. tostring(act) .. ", cưỡi=" .. mBit .. ")"))
                end
                if nm.fails >= 3 then
                    nm.fails = 0
                    nm.restUntil = nowMs + 15000
                end
                NmRestoreTarget()
                return false
            end
        end
    end
    if nowMs < untilMs then
        return true
    end
    if nm.phase == "CAST" then
        nm.fails = 0
    end
    KL3DUI._nmCastUntil = 0
    nm.phase = nil
    NmRestoreTarget()
    return false
end

function KL3DUI.NmWantHeal(nowMs)
    KL3DUI._nm = KL3DUI._nm or {}
    local nm = KL3DUI._nm
    nowMs = tonumber(nowMs) or 0
    if NmInRest(nowMs) then
        nm.wantSince = nil
        return false
    end
    if nm.wantOffUntil and nm.wantOffUntil > 0 then
        if nowMs < nm.wantOffUntil and (nm.wantOffUntil - nowMs) <= 35000 then
            return false
        end
        nm.wantOffUntil = 0
    end
    local needAt = tonumber(KL3DUI._nmNeedAt) or 0
    if needAt <= 0 or nowMs < needAt or (nowMs - needAt) > 1500 then
        nm.wantSince = nil
        return false
    end
    if not nm.wantSince or nowMs < nm.wantSince then
        nm.wantSince = nowMs
    end
    if (nowMs - nm.wantSince) >= 15000 then
        nm.wantSince = nil
        nm.wantOffUntil = nowMs + 30000
        return false
    end
    return true
end

local function NmIsBusy(act)
    if act == 8 then return true end
    if KL3DUI.LootOpen and KL3DUI.LootOpen() then return true end
    if KL3DUI.NpcDialogOpen and KL3DUI.NpcDialogOpen() then return true end
    if KL3DUI.NpcShopOpen and KL3DUI.NpcShopOpen() then return true end
    if KL3DUI.EnvVisible then
        if KL3DUI.EnvVisible("CityShop_Env") == true then return true end
        if KL3DUI.EnvVisible("Shop_Env") == true then return true end
        if KL3DUI.EnvVisible("NpcShop_Env") == true then return true end
    end
    return false
end

local function NmSelectSelf()
    if Player and type(Player.SelectMyselfAsTarget) == "function" then
        pcall(function() Player:SelectMyselfAsTarget() end)
        return true
    end
    if type(SelectMyselfAsTarget) == "function" then
        pcall(SelectMyselfAsTarget)
        return true
    end
    return false
end

-- ---------------------------------------------------------------------------
-- BUFF-01: Tự buff theo thời gian chiêu và giữ thế không hạn (phương án A)
-- ---------------------------------------------------------------------------
KL3DUI._bf = KL3DUI._bf or {}

local function BfRefreshMeta(st, nowMs)
    if st.meta and st.metaAt and nowMs >= st.metaAt and (nowMs - st.metaAt) < 60000 then
        return st.meta
    end
    local meta = {}
    if type(EnumAction) == "function" then
        local maxN = 60
        if type(GetActionNum) == "function" then
            local okN, n = pcall(GetActionNum, "skill")
            if okN and tonumber(n) and tonumber(n) > 0 then maxN = tonumber(n) end
        end
        if maxN > 120 then maxN = 120 end
        for i = 0, maxN - 1 do
            local ok, act = pcall(EnumAction, i, "skill")
            if ok and act and ActionId(act) > 0 then
                local defId, nm, desc, xf = 0, "", "", nil
                pcall(function()
                    if type(act.GetDefineID) == "function" then defId = tonumber(act:GetDefineID()) or 0 end
                    if type(act.GetName) == "function" then nm = tostring(act:GetName() or "") end
                    if type(act.GetDesc) == "function" then desc = tostring(act:GetDesc() or "") end
                    if type(act.GetOwnerXinfa) == "function" then xf = tonumber(act:GetOwnerXinfa()) end
                end)
                if defId > 0 and nm ~= "" and not meta[defId] then
                    local kind, sec, other, need, cd = KL3DUI.SkillKind(defId, nm, desc, xf)
                    local low = BfNormVn(BfStripColor(desc))
                    local vkSec = BfParseDurAfter(low, BF_K_VANKHI)
                    local castMs = 800
                    if kind == "THE" then
                        castMs = 5300
                    elseif vkSec > 0 then
                        castMs = math.floor(vkSec * 1000 + 300)
                    end
                    local needSelf = (string.find(low, BF_K_CULY, 1, true) ~= nil)
                    meta[defId] = {
                        defId = defId,
                        name = nm,
                        nameNorm = BfNormVn(nm),
                        kind = kind,
                        sec = sec or 0,
                        other = other or "",
                        otherNorm = BfNormVn(other or ""),
                        need = need or "",
                        needNorm = BfNormVn(need or ""),
                        cd = cd or 0,
                        castMs = castMs,
                        needSelf = needSelf,
                    }
                end
            end
        end
    end
    -- Đang tải map / chưa đọc được chiêu nào: không lưu, để lần sau đọc lại ngay
    if next(meta) == nil then return nil end
    st.meta = meta
    st.metaAt = nowMs
    return meta
end

local function BfReadBuffs()
    if GAutoAdapter and type(GAutoAdapter.BuffList) == "function" then
        local ok, list = pcall(GAutoAdapter.BuffList)
        if ok and type(list) == "table" and (table.getn(list) > 0 or list.ok) then
            return list, true, table.getn(list) == 0
        end
    end
    return nil, false, false
end

local function BfFindBuff(buffs, nameNorm)
    if not buffs or not nameNorm or nameNorm == "" then return nil end
    local nlen = string.len(nameNorm)
    for _, b in ipairs(buffs) do
        local tip = Trim(BfNormVn(BfStripColor(b.tip or "")))
        if string.sub(tip, 1, nlen) == nameNorm then
            local nc = string.sub(tip, nlen + 1, nlen + 1)
            if nc == "" or nc == ":" then
                return b
            end
        end
    end
    return nil
end

local function BfCityShopVisible()
    local env = _G["CityShop_Env"]
    if type(env) == "table" and env.this then
        local vis = false
        pcall(function() vis = (env.this:IsVisible() == true or env.this:IsVisible() == 1) end)
        if vis then return true end
    end
    return false
end

local function BfHoldNmGate(nowMs, holdMs, restoreSid)
    KL3DUI._nm = KL3DUI._nm or {}
    local nm = KL3DUI._nm
    nm.phase = "BUFF"
    nm.castAt = nowMs
    nm.restoreSid = restoreSid
    KL3DUI._nmCastUntil = nowMs + holdMs
end

local function BfRecordMiss(skSt, name, kind, nowMs)
    skSt.fails = (skSt.fails or 0) + 1
    if skSt.fails >= 3 then
        skSt.fails = 0
        skSt.retryAt = nowMs + 60000
        return ToGame("Buff: ") .. tostring(name or "") .. ToGame(" không lên (3 lần)")
    end
    skSt.retryAt = nowMs + ((kind == "THE") and 31000 or 5000)
    return ""
end

function KL3DUI.BuffStep(csv, nowMs)
    local okRun, res = pcall(function()
        nowMs = tonumber(nowMs) or 0
        KL3DUI._bf = KL3DUI._bf or {}
        local st = KL3DUI._bf
        st.sk = st.sk or {}
        st.unlearnedLogged = st.unlearnedLogged or {}
        st.theConflictLogged = st.theConflictLogged or {}

        -- Chết hoặc đồng hồ lùi: xóa trạng thái giờ của mọi chiêu
        local dead = KL3DUI.IsDead()
        if dead or (st.lastNow ~= nil and nowMs < st.lastNow) then
            st.sk = {}
            st.lastTheAt = nil
            st.pend = nil
            st.metaAt = nil
        end
        st.lastNow = nowMs
        if dead then return "" end

        -- Đang giữ lượt (Nga My hoặc buff trước): hoãn
        if KL3DUI.NmGate and KL3DUI.NmGate(nowMs) then return "" end

        -- Kiểm tra kết quả lần bấm trước sau khi hết giữ lượt
        if st.pend then
            local p = st.pend
            local skSt = st.sk[p.key] or {}
            st.sk[p.key] = skSt
            if p.isNoTip then
                skSt.lastOk = nowMs
                skSt.fails = 0
                skSt.missAt = nil
                st.pend = nil
                return ToGame("Buff: ") .. tostring(p.name or "")
            end
            local buffs, canRead = BfReadBuffs()
            if not canRead then
                skSt.lastOk = nowMs
                skSt.fails = 0
                skSt.missAt = nil
                st.pend = nil
                return ToGame("Buff: ") .. tostring(p.name or "")
            end
            local bNow = BfFindBuff(buffs, p.nameNorm)
            -- Buff lại vì sắp hết giờ: buff cũ vẫn còn đó nên phải thấy thời gian tăng lên mới là đã ra
            if bNow and p.leftBefore then
                local ln = tonumber(bNow.left) or 0
                if ln <= p.leftBefore then
                    bNow = nil
                elseif ln <= p.thresh then
                    st.leftBad = true
                end
            elseif bNow and p.thresh and (tonumber(bNow.left) or 0) > 0 and bNow.left <= p.thresh then
                -- Vừa buff xong mà số đã dưới ngưỡng: game không trả giây, từ nay chỉ xét còn/mất buff
                st.leftBad = true
            end
            if bNow then
                skSt.lastOk = nowMs
                skSt.fails = 0
                skSt.missAt = nil
                st.pend = nil
                return ToGame("Buff: ") .. tostring(p.name or "")
            end
            if (nowMs - p.holdUntil) < 3000 then
                return ""
            end
            st.pend = nil
            return BfRecordMiss(skSt, p.name, p.kind, nowMs)
        end

        csv = tostring(csv or "")
        if csv == "" then return "" end

        -- Hoãn, không đổi trạng thái: hội thoại NPC / CityShop / cưỡi / NmWantHeal / act 2, 5, 8
        if KL3DUI.NpcDialogOpen and KL3DUI.NpcDialogOpen() then return "" end
        if BfCityShopVisible() then return "" end
        if KL3DUI.IsMounted and KL3DUI.IsMounted() then return "" end
        if KL3DUI.NmWantHeal and KL3DUI.NmWantHeal(nowMs) then return "" end
        local act = NmReadAct()
        if act == 2 or act == 5 or act == 8 then return "" end

        local meta = BfRefreshMeta(st, nowMs)
        if not meta then return "" end
        local buffs, canRead, noBuff = BfReadBuffs()
        local chosenThe = {}
        local pendingLog = ""

        for entry in string.gfind(csv, "[^|]+") do
            local sep = string.find(entry, "~", 1, true)
            local key = sep and string.sub(entry, 1, sep - 1) or entry
            local userSec = sep and (tonumber(string.sub(entry, sep + 1)) or 0) or 0
            key = Trim(key)
            if key ~= "" then
                local skSt = st.sk[key] or {}
                st.sk[key] = skSt
                local inRetryWait = (skSt.retryAt ~= nil and nowMs < skSt.retryAt)
                if not inRetryWait then
                    if string.sub(key, 1, 2) == "F:" then
                        local slot = tonumber(string.sub(key, 3)) or 0
                        if slot >= 1 and slot <= 10 then
                            local sec = (userSec > 0) and math.max(5, userSec) or 300
                            if skSt.lastOk == nil or (nowMs - skSt.lastOk) >= (sec * 1000) then
                                KL3DUI.CastSlot(slot)
                                skSt.lastOk = nowMs
                                BfHoldNmGate(nowMs, 800, nil)
                                return ToGame("Buff: Phím F") .. tostring(slot)
                            end
                        end
                    elseif string.sub(key, 1, 2) == "S:" then
                        local defId = tonumber(string.sub(key, 3)) or 0
                        local m = (defId > 0) and meta[defId] or nil
                        if not m then
                            if defId > 0 and not st.unlearnedLogged[defId] then
                                st.unlearnedLogged[defId] = true
                                if pendingLog == "" then
                                    pendingLog = ToGame("Buff: chưa học chiêu #") .. tostring(defId)
                                end
                            end
                        else
                            -- Kiểm tra 2 thế loại trừ nhau trong csv: chỉ dùng thế đứng trước, log 1 lần
                            local skipTheConflict = false
                            if m.kind == "THE" then
                                for _, prev in ipairs(chosenThe) do
                                    if (prev.otherNorm ~= "" and prev.otherNorm == m.nameNorm)
                                       or (m.otherNorm ~= "" and m.otherNorm == prev.nameNorm) then
                                        skipTheConflict = true
                                        local cKey = tostring(prev.defId) .. "_" .. tostring(m.defId)
                                        if not st.theConflictLogged[cKey] then
                                            st.theConflictLogged[cKey] = true
                                            if pendingLog == "" then
                                                pendingLog = ToGame("Buff: xung đột hai thế ") .. prev.name .. ToGame(" và ") .. m.name .. ToGame(", chỉ giữ ") .. prev.name
                                            end
                                        end
                                        break
                                    end
                                end
                                if not skipTheConflict then
                                    table.insert(chosenThe, m)
                                end
                            end

                            -- Kiểm tra điều kiện thế (need)
                            local needOk = true
                            if m.needNorm ~= "" then
                                if not canRead or not BfFindBuff(buffs, m.needNorm) then
                                    needOk = false
                                end
                            end

                            if not skipTheConflict and needOk then
                                local shouldCast = false
                                local leftBefore, thresh = nil, nil
                                local isNoTip = (defId == 409 or defId == 413)

                                if m.kind == "THE" then
                                    if canRead then
                                        if BfFindBuff(buffs, m.nameNorm) then
                                            skSt.missAt = nil
                                            skSt.fails = 0
                                        else
                                            if skSt.missAt == nil then
                                                skSt.missAt = nowMs
                                            elseif (nowMs - skSt.missAt) >= (noBuff and 6000 or 2000) then
                                                local cdOk = (st.lastTheAt == nil or (nowMs - st.lastTheAt) >= 31000)
                                                local fightOk = (act ~= 7) or ((nowMs - skSt.missAt) >= 20000)
                                                if cdOk and fightOk then
                                                    shouldCast = true
                                                end
                                            end
                                        end
                                    else
                                        skSt.missAt = nil
                                    end
                                elseif isNoTip then
                                    local baseSec = (userSec > 0) and userSec or ((m.sec > 0) and m.sec or ((defId == 409) and 60 or 300))
                                    if skSt.lastOk == nil or (nowMs - skSt.lastOk) >= (baseSec * 1000) then
                                        shouldCast = true
                                    end
                                else
                                    local baseSec = (m.sec > 0) and m.sec or 300
                                    if m.sec > 0 then thresh = math.max(10, baseSec * 0.1) end
                                    if canRead then
                                        local b = BfFindBuff(buffs, m.nameNorm)
                                        if not b then
                                            if skSt.missAt == nil then
                                                skSt.missAt = nowMs
                                            elseif (nowMs - skSt.missAt) >= 1000 then
                                                shouldCast = true
                                            end
                                        else
                                            skSt.missAt = nil
                                            if thresh and not st.leftBad and b.left ~= nil and b.left > 0 and b.left <= thresh then
                                                shouldCast = true
                                                leftBefore = b.left
                                            elseif userSec > 0 and (skSt.lastOk == nil or (nowMs - skSt.lastOk) >= (userSec * 1000)) then
                                                shouldCast = true
                                            end
                                        end
                                    else
                                        local periodMs = (userSec > 0) and (userSec * 1000) or math.floor(baseSec * 0.9 * 1000)
                                        if skSt.lastOk == nil or (nowMs - skSt.lastOk) >= periodMs then
                                            shouldCast = true
                                        end
                                    end
                                end

                                if shouldCast then
                                    local restoreSid = nil
                                    if m.needSelf then
                                        restoreSid = NmReadMainTargetSid()
                                        NmSelectSelf()
                                    end
                                    local okCast = FindAndCastSkill(nil, defId, nil, nowMs)
                                    if okCast then
                                        if m.kind == "THE" then st.lastTheAt = nowMs end
                                        local holdMs = m.castMs or 800
                                        BfHoldNmGate(nowMs, holdMs, restoreSid)
                                        st.pend = {
                                            key = key,
                                            defId = defId,
                                            name = m.name,
                                            nameNorm = m.nameNorm,
                                            kind = m.kind,
                                            isNoTip = isNoTip,
                                            leftBefore = leftBefore,
                                            thresh = thresh,
                                            castAt = nowMs,
                                            holdUntil = nowMs + holdMs,
                                        }
                                        return pendingLog
                                    else
                                        if restoreSid then
                                            KL3DUI._nm = KL3DUI._nm or {}
                                            KL3DUI._nm.restoreSid = restoreSid
                                            NmRestoreTarget()
                                        end
                                        if m.kind == "THE" then st.lastTheAt = nowMs end
                                        local missLog = BfRecordMiss(skSt, m.name, m.kind, nowMs)
                                        return (missLog ~= "") and missLog or pendingLog
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return pendingLog
    end)
    local out = okRun and tostring(res or "") or ("BUFF_LOI|" .. SafeStr(res))
    if not okRun then
        local tErr = tonumber(nowMs) or 0
        if Ready("bfloi", tErr, 60000) then Mark("bfloi", tErr) else out = "" end
    end
    __KL3D_OUT = out
    return out
end

local function NmSelectPet()
    if Pet and type(Pet.SetFightPetAsMainTarget) == "function" then
        pcall(function() Pet:SetFightPetAsMainTarget() end)
        return true
    end
    if type(SetFightPetAsMainTarget) == "function" then
        pcall(SetFightPetAsMainTarget)
        return true
    end
    return false
end

local function NmSelectTeamMember(idx)
    if DataPool and type(DataPool.SelectAsTargetByUIIndex) == "function" then
        local ok = pcall(function() DataPool:SelectAsTargetByUIIndex(idx) end)
        if ok then return true end
    end
    if type(SetMainTargetFromList) == "function" then
        local ok = pcall(SetMainTargetFromList, idx)
        if ok then return true end
    end
    return false
end

local function CastNmHeal(skillId, nowMs)
    local id = tonumber(skillId) or 0
    -- Loại trừ hẳn Hồi Thiên Thuật (411) kể cả khi chọn tay; chọn tay 407 xử lý như Tự động (424 trước, 407 sau)
    if id > 0 and id ~= 411 and id ~= 407 then
        local okC, viaC = FindAndCastSkill(nil, id, true, nowMs, true, 21)
        if okC then
            return true, "chiêu #" .. tostring(id) .. " [" .. tostring(viaC or "?") .. "]", 1300, id
        end
        if viaC == "DANG_HOI" or viaC == "HET_MP" then
            return false, viaC, 0, id
        end
        if Ready("nmselmiss", tonumber(nowMs) or 0, 60000) then
            Mark("nmselmiss", tonumber(nowMs) or 0)
            Notify(ToGame("Buff Nga My: chiêu #" .. tostring(id) .. " đã chọn không tìm thấy, chuyển sang Tự động"))
        end
    end
    -- Luôn ưu tiên Thanh Tâm Phổ Thiện Chú (424) nếu đã học
    local ok1, via1 = FindAndCastSkill(NM_HEAL_KEYS, 424, true, nowMs, true, 21)
    if ok1 then return true, "Thanh Tâm Phổ Thiện Chú [" .. tostring(via1 or "?") .. "]", 1300, 424 end
    -- Nếu đã có Thanh Tâm (424) nhưng đang hồi chiêu 1.3s hoặc hết MP -> KHÔNG rơi sang Xung Hư 4s!
    if via1 == "DANG_HOI" or via1 == "HET_MP" then
        return false, via1, 0, 424
    end
    -- Chưa học Thanh Tâm (424) -> mới dùng Xung Hư Dưỡng Khí (407)
    local ok2, via2 = FindAndCastSkill(NM_XHDK_KEYS, 407, true, nowMs, true, 24)
    if ok2 then return true, "Xung Hư Dưỡng Khí [" .. tostring(via2 or "?") .. "]", 4200, 407 end
    return false, via2 or "", 0, 407
end

local function LogNmHeal(nowMs, skillName, targetUtf8, targetGame, hpPct)
    if not Ready("nmlog", nowMs, 10000) then return end
    Mark("nmlog", nowMs)
    local hp = math.floor((tonumber(hpPct) or 0) + 0.5)
    local msg = ToGame("Buff Nga My: " .. tostring(skillName) .. " cho " .. tostring(targetUtf8))
    if targetGame and targetGame ~= "" then msg = msg .. SafeStr(targetGame) end
    Notify(msg .. " (HP " .. tostring(hp) .. "%)")
end

local function LogNmMiss(nowMs, hpPct, reason)
    if reason == "DANG_HOI" then return end
    if Ready("nmmiss", nowMs, 60000) then
        Mark("nmmiss", nowMs)
        local hp = math.floor((tonumber(hpPct) or 0) + 0.5)
        local extra = (reason == "HET_MP") and " (hết Khí/MP)" or ""
        Notify(ToGame("Buff Nga My: cần hồi máu (HP " .. tostring(hp) .. "%) nhưng không dùng được Thanh Tâm (424) / Xung Hư (407)" .. extra))
    end
    if reason == "HET_MP" then return end
    -- N1: log danh sách toàn bộ chiêu nhân vật đang có (<= 1 lần/10 phút) để chẩn đoán ID/tên thật
    if Ready("nmskills", nowMs, 600000) and type(EnumAction) == "function" then
        Mark("nmskills", nowMs)
        local maxN = 59
        if type(GetActionNum) == "function" then
            local okN, n = pcall(GetActionNum, "skill")
            if okN and tonumber(n) and tonumber(n) > maxN then maxN = tonumber(n) end
        end
        if maxN > 120 then maxN = 120 end
        local parts, seen = {}, {}
        for i = 0, maxN do
            local ok, act = pcall(EnumAction, i, "skill")
            if ok and act and ActionId(act) > 0 then
                local defId, nm = 0, ""
                pcall(function()
                    if type(act.GetDefineID) == "function" then defId = tonumber(act:GetDefineID()) or 0 end
                    if type(act.GetName) == "function" then nm = tostring(act:GetName() or "") end
                end)
                if defId > 0 and nm ~= "" and not seen[defId] then
                    seen[defId] = true
                    table.insert(parts, tostring(defId) .. "-" .. SafeStr(nm))
                end
            end
        end
        local s = table.concat(parts, ", ")
        if string.len(s) > 600 then s = string.sub(s, 1, 600) .. "..." end
        Notify(ToGame("Buff Nga My: chiêu đang có: ") .. s)
    end
end

local function ReadTeamMembersForNm(px, py, maxRange)
    local out = {}
    if not DataPool or type(DataPool.GetTeamMemberCount) ~= "function" then return out end
    local okN, tcnt = pcall(function() return tonumber(DataPool:GetTeamMemberCount()) or 0 end)
    if not okN or tcnt <= 0 then return out end
    local myName = ""
    if Player and type(Player.GetName) == "function" then
        pcall(function() myName = tostring(Player:GetName() or "") end)
    end
    local myNameLow = GL(myName)
    local curSceneName = KL3DUI.SceneName()
    local scanR = math.max(tonumber(maxRange) or 25, 35)
    for idx = 0, tcnt - 1 do
        local mName, hpVal, hpMax, deadLink, isDead, sceneName = "", nil, nil, 0, 0, ""
        pcall(function()
            if type(DataPool.GetTeamMemberInfo) == "function" then
                local n, _, h1, h2, _, _, _, _, _, dl, dd, _, sc = DataPool:GetTeamMemberInfo(idx)
                if type(n) == "string" then mName = n end
                hpVal = tonumber(h1)
                hpMax = tonumber(h2)
                deadLink = tonumber(dl) or 0
                isDead = tonumber(dd) or 0
                if type(sc) == "string" then sceneName = sc end
            end
        end)
        if mName == "" and type(GetMemberName) == "function" then
            pcall(function() mName = tostring(GetMemberName(idx) or "") end)
        end
        local low = GL(mName)
        -- Bỏ qua bản thân (xử lý riêng bằng KL3DUI.HpPct() chính xác) và người mất kết nối
        if mName ~= "" and low ~= myNameLow and deadLink == 0 then
            local inScene = true
            if type(DataPool.IsTeamMemberInScene) == "function" then
                local okS, s = pcall(function() return DataPool:IsTeamMemberInScene(idx) end)
                if okS and (s == false or s == 0) then inScene = false end
            elseif sceneName ~= "" and curSceneName ~= "" and sceneName ~= curSceneName then
                inScene = false
            end
            if inScene then
                local pct = 100
                if isDead == 1 then
                    pct = 0
                elseif hpMax and hpMax > 0 and hpVal ~= nil then
                    pct = (hpVal / hpMax) * 100
                elseif hpVal ~= nil then
                    pct = (hpVal <= 1.0) and (hpVal * 100) or hpVal
                end
                local dist, tx, ty = 0, nil, nil
                local hasPos = false
                if KL3DUI.PlayerFind and px and py then
                    local pObj = KL3DUI.PlayerFind(mName, px, py, scanR)
                    if pObj and pObj.x and pObj.y then
                        tx, ty = pObj.x, pObj.y
                        dist = Dist(px, py, tx, ty)
                        hasPos = true
                    else
                        -- Không thấy trong bán kính scanR => quá xa / chưa tải trong tầm nhìn
                        dist = 999
                    end
                end
                table.insert(out, {
                    idx = idx,
                    name = mName,
                    low = low,
                    hpPct = pct,
                    dead = (isDead == 1 or pct <= 0),
                    dist = dist,
                    x = tx,
                    y = ty,
                    hasPos = hasPos,
                })
            end
        end
    end
    return out
end

local function NmStepCloser(x, y, nowMs, tag)
    KL3DUI.SetAutoTrain(false)
    if Ready("nmmove", nowMs, 700) then
        Mark("nmmove", nowMs)
        if type(AutoRunToTarget) == "function" then
            pcall(AutoRunToTarget, math.floor(x + 0.5), math.floor(y + 0.5), KL3DUI.GetScene())
        end
    end
    -- Giữ tạm dừng đánh 0.9s để bước lại gần mục tiêu mà không bị auto đánh kéo ngược lại
    KL3DUI._nm = KL3DUI._nm or {}
    KL3DUI._nm.phase = "MOVE"
    KL3DUI._nm.castAt = nowMs
    KL3DUI._nmCastUntil = nowMs + 900
end

local function NmStartCast(nowMs, castMs, kind, skillId, skillName, targetKind, targetIdx, targetHp, restoreSid)
    local nm = KL3DUI._nm
    nm.phase = "CAST"
    nm.castAt = nowMs
    nm.kind = kind
    nm.skillId = skillId
    nm.skillName = skillName
    nm.seen = false
    nm.sampled = false
    nm.targetKind = targetKind
    nm.targetIdx = targetIdx
    nm.targetHp = targetHp
    nm.restoreSid = restoreSid
    nm.stopTries = 0
    KL3DUI._nmCastUntil = nowMs + castMs
end

local function NmChaseSkipActive(nm, key, nowMs)
    if not nm.chaseSkip or not key then return false end
    local untilMs = nm.chaseSkip[key]
    if not untilMs then return false end
    if nowMs < untilMs and (untilMs - nowMs) <= 65000 then
        return true
    end
    nm.chaseSkip[key] = nil
    return false
end

function KL3DUI.RunNgaMyBuff(selectTarget, range, selfOn, selfPct, partyPct, petOn, petPct, pqOn, pqSec, nowMs,
                             listOn, listCsv, customOn, customCsv, uuTienBoc, reviveOn, skillId, dismountOn)
    if KL3DAuto and KL3DAuto.Ghost and KL3DAuto.Ghost.on then return end
    if not Player or KL3DUI.IsDead() then return end
    nowMs = tonumber(nowMs) or 0
    if nowMs > 0 then KL3DUI._nmLastNow = nowMs end
    KL3DUI._nm = KL3DUI._nm or {}
    local nm = KL3DUI._nm

    -- Theo dõi đổi map để tránh 424 ảo trong 2500 ms sau chuyển cảnh
    local curSc = KL3DUI.GetScene()
    if nm.sceneSeen == nil then
        nm.sceneSeen = curSc
        nm.sceneAt = 0
    elseif nm.sceneSeen ~= curSc then
        nm.sceneSeen = curSc
        nm.sceneAt = nowMs
    elseif nm.sceneAt and nowMs < nm.sceneAt then
        nm.sceneAt = 0
    end

    local act = NmReadAct()
    -- Nếu đang chờ dừng chạy (STOP) hoặc xuống ngựa (DISMOUNT) mà đã xong thì mở khoá ngay để ra chiêu
    if nm.phase == "STOP" and act >= 0 and act ~= 2 then
        KL3DUI._nmCastUntil = 0
        nm.phase = nil
        nm.stopTries = 0
    elseif nm.phase == "DISMOUNT" and not KL3DUI.IsMounted() then
        KL3DUI._nmCastUntil = 0
        nm.phase = nil
        nm.dmSince = nil
    end

    -- Đang giữ lượt (niệm chiêu / dừng chạy / xuống ngựa / lại gần)
    if KL3DUI.NmGate(nowMs) then
        KL3DUI.SetAutoTrain(false)
        return
    end
    if NmInRest(nowMs) then return end
    -- Đang niệm phép trong game (act == 5) -> không cắt ngang
    if act == 5 then return end
    if not Ready("nmheal", nowMs, 900) then return end

    local maxR = tonumber(range) or 25
    if maxR < 5 then maxR = 25 end
    local sPct = tonumber(selfPct) or 80
    local pPct = tonumber(partyPct) or 80
    local myHpPct = KL3DUI.HpPct()
    local px, py = KL3DUI.GetPos()

    local listTok = listOn and CsvTokens(listCsv) or {}
    local customTok = customOn and CsvTokens(customCsv) or {}
    local restrict = listOn and table.getn(listTok) > 0
    if listOn and table.getn(listTok) == 0 and Ready("nmdsempty", nowMs, 600000) then
        Mark("nmdsempty", nowMs)
        Notify(ToGame("Buff Nga My: đã tích D.sách nhưng danh sách trống, đang buff tất cả"))
    end
    local members = ReadTeamMembersForNm(px, py, math.max(maxR, 15))

    local modAt = KL3DAuto and KL3DAuto._nmModAt
    local modRunning = (modAt ~= nil and nowMs >= modAt and (nowMs - modAt) <= 2000)
    local healMaxR = modRunning and math.min(maxR, 14) or maxR

    -- Tính xem có ai cần trước, KHÔNG gọi SetAutoTrain(false) khi chưa chắc ra chiêu
    local plan = nil

    -- 1. Phật Quang Phổ Chiếu (406): đồng đội chỉ tính trong phạm vi 7 ô
    if pqOn then
        local pqMs = math.max(2, tonumber(pqSec) or 80) * 1000
        if Ready("nmpq", nowMs, pqMs) then
            local pqHurt = false
            local pqTargetIdx = nil
            local pqTargetHp = myHpPct
            if myHpPct > 0 and myHpPct < sPct then
                pqHurt = true
            else
                for _, m in ipairs(members) do
                    if not m.dead and m.dist <= 7 and m.dist <= maxR and m.hpPct < pPct then
                        pqHurt = true
                        pqTargetIdx = m.idx
                        pqTargetHp = m.hpPct
                        break
                    end
                end
            end
            if pqHurt then
                plan = { kind = "pq", targetKind = "pq", targetIdx = pqTargetIdx, hpPct = pqTargetHp }
            end
        end
    end

    -- 2. Bản thân ưu tiên (khi tích "Ư.tiên b.thân")
    if not plan and selfOn and myHpPct > 0 and myHpPct < sPct then
        plan = { kind = "heal", targetKind = "self", hpPct = myHpPct }
    end

    -- 3. Tổ đội: Pass 1 = Acc cùng máy / DS ưu tiên; Pass 2 = Tổ đội còn lại (+ bản thân nếu bỏ tích "Ư.tiên b.thân")
    if not plan then
        local chosen = nil
        for pass = 1, 2 do
            local best = nil
            for _, m in ipairs(members) do
                local mKey = (m.low ~= "" and m.low) or tostring(m.idx)
                local inCustom = table.getn(customTok) > 0 and MatchAny(m.low, customTok)
                local allowed = (not restrict) or MatchAny(m.low, listTok) or inCustom
                if allowed and ((pass == 1 and inCustom) or (pass == 2 and not inCustom)) then
                    if not m.dead and m.dist <= healMaxR and m.hpPct < pPct and not NmChaseSkipActive(nm, mKey, nowMs) then
                        if uuTienBoc then
                            if not best or m.hpPct < best.hpPct then best = m end
                        else
                            best = m
                            break
                        end
                    end
                end
            end
            if pass == 2 and (not selfOn) and myHpPct > 0 and myHpPct < sPct then
                if (not best) or (uuTienBoc and myHpPct < best.hpPct) then
                    best = { isSelf = true, hpPct = myHpPct, dist = 0 }
                end
            end
            if best then
                chosen = best
                break
            end
        end
        if chosen then
            if chosen.isSelf then
                plan = { kind = "heal", targetKind = "self", hpPct = chosen.hpPct }
            else
                plan = { kind = "heal", targetKind = "member", member = chosen, hpPct = chosen.hpPct }
            end
        end
    end

    -- 4. Pet (sau tổ đội theo thứ tự ưu tiên chuẩn)
    if not plan and petOn then
        local pi = ActivePetIndex()
        if pi >= 0 then
            local phpPct = PetHpPct(pi)
            if phpPct > 0 and phpPct < (tonumber(petPct) or 65) then
                plan = { kind = "heal", targetKind = "pet", petIdx = pi, hpPct = phpPct }
            end
        end
    end

    -- 5. Tự hồi sinh đồng đội chết (408: tầm tìm = max(Phạm vi, 10m), vẫn chạy tới dù đang chạy module)
    if not plan and reviveOn and Ready("nmrevive", nowMs, 11000) then
        local revR = math.max(maxR, 10)
        local deadTarget = nil
        for pass = 1, 2 do
            for _, m in ipairs(members) do
                local mKey = (m.low ~= "" and m.low) or tostring(m.idx)
                local inCustom = table.getn(customTok) > 0 and MatchAny(m.low, customTok)
                local allowed = (not restrict) or MatchAny(m.low, listTok) or inCustom
                if allowed and ((pass == 1 and inCustom) or (pass == 2 and not inCustom)) then
                    if m.dead and m.dist <= revR and not NmChaseSkipActive(nm, mKey, nowMs) then
                        deadTarget = m
                        break
                    end
                end
            end
            if deadTarget then break end
        end
        if deadTarget then
            plan = { kind = "revive", targetKind = "revive", member = deadTarget, hpPct = 0 }
        end
    end

    -- Không có ai cần buff -> dọn trạng thái phụ và thoát, không đụng SetAutoTrain
    if not plan then
        nm.stopTries = 0
        nm.dmSince = nil
        nm.chaseKey = nil
        nm.chaseSince = nil
        return
    end

    -- Xét điều kiện ra chiêu lần lượt (spec 3.2):
    -- (1) Đổi map chưa quá 2500 ms: bỏ qua lượt này (tránh 424 ảo)
    if nm.sceneAt and nm.sceneAt > 0 and (nowMs - nm.sceneAt) < 2500 then
        return
    end

    -- (2) Act 8, bảng nhặt đồ mở, hội thoại NPC, shop NPC hoặc hiệu buôn mở: không ra chiêu, chỉ đặt _nmNeedAt
    if NmIsBusy(act) then
        KL3DUI._nmNeedAt = nowMs
        return
    end

    -- (3) Đang cưỡi ngựa
    if KL3DUI.IsMounted() then
        if not dismountOn then
            return
        end
        if not (GAutoAdapter and type(GAutoAdapter.Ride) == "function") then
            return
        end
        -- Không xuống ngựa khi thú cưỡi đang được gọi lên
        local rState = GAutoAdapter._ride
        if rState and rState.castUntil and rState.castUntil ~= 0 and rState.castWant == true and nowMs < rState.castUntil then
            return
        end
        if nm.dmRestUntil and nm.dmRestUntil > 0 then
            if nowMs < nm.dmRestUntil and (nm.dmRestUntil - nowMs) <= 65000 then
                return
            end
            nm.dmRestUntil = 0
        end
        if not nm.dmSince or nowMs < nm.dmSince then
            nm.dmSince = nowMs
        end
        if (nowMs - nm.dmSince) >= 6000 then
            nm.dmSince = nil
            nm.dmRestUntil = nowMs + 60000
            KL3DUI._nmCastUntil = 0
            nm.phase = nil
            return
        end
        KL3DUI._nmNeedAt = nowMs
        GAutoAdapter.Ride(false, nowMs)
        if KL3DUI.IsMounted() then
            nm.phase = "DISMOUNT"
            nm.castAt = nowMs
            KL3DUI._nmCastUntil = nowMs + 900
            return
        end
        nm.dmSince = nil
    else
        nm.dmSince = nil
    end

    KL3DUI._nmNeedAt = nowMs

    -- Kiểm tra cần chạy lại gần (đồng đội ngoài 14 ô khi không có module, hoặc hồi sinh ngoài 2 ô)
    local needChase = false
    if plan.kind == "heal" and plan.targetKind == "member" and plan.member and plan.member.hasPos and plan.member.dist > 14 then
        needChase = true
    elseif plan.kind == "revive" and plan.member and plan.member.hasPos and plan.member.dist > 2 then
        needChase = true
    end
    if needChase then
        local cKey = (plan.member.low ~= "" and plan.member.low) or tostring(plan.member.idx)
        if nm.chaseKey ~= cKey or not nm.chaseSince or nowMs < nm.chaseSince then
            nm.chaseKey = cKey
            nm.chaseSince = nowMs
        elseif (nowMs - nm.chaseSince) >= 12000 then
            nm.chaseSkip = nm.chaseSkip or {}
            nm.chaseSkip[cKey] = nowMs + 60000
            nm.chaseKey = nil
            nm.chaseSince = nil
            KL3DUI._nmCastUntil = 0
            nm.phase = nil
            return
        end
        NmStepCloser(plan.member.x, plan.member.y, nowMs, plan.kind)
        return
    else
        nm.chaseKey = nil
        nm.chaseSince = nil
    end

    -- (4) Act 2 (đang chạy): dừng chạy tại chỗ, giữ lượt 900 ms; tối đa 3 lần rồi ra chiêu luôn
    if act == 2 and (nm.stopTries or 0) < 3 then
        nm.stopTries = (nm.stopTries or 0) + 1
        KL3DUI.SetAutoTrain(false)
        if type(AutoRunToTarget) == "function" then
            pcall(AutoRunToTarget, math.floor(px + 0.5), math.floor(py + 0.5), curSc)
        end
        nm.phase = "STOP"
        nm.castAt = nowMs
        KL3DUI._nmCastUntil = nowMs + 900
        return
    end
    nm.stopTries = 0

    -- (5) Ra chiêu
    local oldSid = (not selectTarget) and NmReadMainTargetSid() or nil

    if plan.kind == "pq" then
        KL3DUI.SetAutoTrain(false)
        local okPq, viaPq = FindAndCastSkill(NM_PQ_KEYS, 406, true, nowMs, true, 24)
        if okPq then
            Mark("nmpq", nowMs)
            Mark("nmheal", nowMs)
            NmStartCast(nowMs, 3200, "pq", 406, "Phật Quang Phổ Chiếu", "pq", plan.targetIdx, plan.hpPct, nil)
            Notify(ToGame("Buff Nga My: Phật Quang Phổ Chiếu [" .. tostring(viaPq or "?") .. "]"))
            return
        elseif viaPq ~= "DANG_HOI" and Ready("nmpqmiss", nowMs, 60000) then
            Mark("nmpqmiss", nowMs)
            Notify(ToGame("Buff Nga My: đã tích P.Quang nhưng không dùng được Phật Quang Phổ Chiếu (406)"))
        end
        return
    end

    if plan.kind == "heal" and plan.targetKind == "self" then
        KL3DUI.SetAutoTrain(false)
        NmSelectSelf()
        local okHeal, skName, castMs, usedId = CastNmHeal(skillId, nowMs)
        if okHeal then
            Mark("nmheal", nowMs)
            NmStartCast(nowMs, castMs or 1300, "heal", usedId, skName, "self", nil, plan.hpPct, oldSid)
            LogNmHeal(nowMs, skName, "bản thân", nil, plan.hpPct)
            return
        end
        if oldSid and type(KL3D_SelectTarget) == "function" then pcall(KL3D_SelectTarget, tostring(oldSid)) end
        LogNmMiss(nowMs, plan.hpPct, skName)
        return
    end

    if plan.kind == "heal" and plan.targetKind == "member" then
        if not NmSelectTeamMember(plan.member.idx) then
            return
        end
        KL3DUI.SetAutoTrain(false)
        local okHeal, skName, castMs, usedId = CastNmHeal(skillId, nowMs)
        if okHeal then
            Mark("nmheal", nowMs)
            NmStartCast(nowMs, castMs or 1300, "heal", usedId, skName, "member", plan.member.idx, plan.hpPct, oldSid)
            LogNmHeal(nowMs, skName, "tổ đội: ", plan.member.name, plan.hpPct)
            return
        end
        if oldSid and type(KL3D_SelectTarget) == "function" then pcall(KL3D_SelectTarget, tostring(oldSid)) end
        LogNmMiss(nowMs, plan.hpPct, skName)
        return
    end

    if plan.kind == "heal" and plan.targetKind == "pet" then
        if not NmSelectPet() then
            return
        end
        KL3DUI.SetAutoTrain(false)
        local okHeal, skName, castMs, usedId = CastNmHeal(skillId, nowMs)
        if okHeal then
            Mark("nmheal", nowMs)
            NmStartCast(nowMs, castMs or 1300, "heal", usedId, skName, "pet", plan.petIdx, plan.hpPct, oldSid)
            LogNmHeal(nowMs, skName, "pet", nil, plan.hpPct)
            return
        end
        if oldSid and type(KL3D_SelectTarget) == "function" then pcall(KL3D_SelectTarget, tostring(oldSid)) end
        LogNmMiss(nowMs, plan.hpPct, skName)
        return
    end

    if plan.kind == "revive" then
        if not NmSelectTeamMember(plan.member.idx) then
            return
        end
        KL3DUI.SetAutoTrain(false)
        local okRev, viaRev = FindAndCastSkill(NM_REVIVE_KEYS, 408, true, nowMs, true, 250)
        if okRev then
            Mark("nmrevive", nowMs)
            Mark("nmheal", nowMs)
            NmStartCast(nowMs, 10200, "revive", 408, "Khởi Tử Hồi Sinh (408)", "revive", plan.member.idx, 0, oldSid)
            Notify(ToGame("Buff Nga My: Khởi Tử Hồi Sinh (408) cho ") .. SafeStr(plan.member.name))
            return
        end
        if oldSid and type(KL3D_SelectTarget) == "function" then pcall(KL3D_SelectTarget, tostring(oldSid)) end
        if Ready("nmrevmiss", nowMs, 60000) then
            Mark("nmrevmiss", nowMs)
            local why = (viaRev == "HET_MP" and "hết Khí/MP") or (viaRev == "DANG_HOI" and "đang hồi chiêu") or "không tìm thấy chiêu 408"
            Notify(ToGame("Buff Nga My: cần hồi sinh nhưng không dùng được Khởi Tử Hồi Sinh (408) (" .. why .. ")"))
        end
        return
    end
end

-- ---------------------------------------------------------------------------
-- Nhặt bọc (GAutoFree NhatItemModes: 0 NHATHET, 1 NHATLIST, 2 NHATLOAITRU)
-- Game chỉ có PickAllItem (nhặt cả bọc) nên lọc bằng cách: ghi nhớ ô trống trước
-- khi nhặt, chu kỳ sau hủy các món MỚI vào ô trống mà không qua bộ lọc.
-- ---------------------------------------------------------------------------
KL3DUI._pendingLootFilter = nil

function KL3DUI.IsQ3Leaving()
    local untilSec = KL3DUI._q3LeavingUntil
    if type(untilSec) ~= "number" then return false end
    local nowSec = 0
    if type(os) == "table" and type(os.time) == "function" then
        local ok, t = pcall(os.time)
        if ok and type(t) == "number" then nowSec = t end
    end
    local setAt = KL3DUI._q3LeavingSetAt
    if nowSec <= 0 or nowSec >= untilSec or (untilSec - nowSec) > 10 or (type(setAt) == "number" and nowSec < setAt) then
        KL3DUI._q3LeavingUntil = nil
        KL3DUI._q3LeavingSetAt = nil
        local isDead = false
        if type(KL3DUI.IsDead) == "function" then
            local okD, d = pcall(KL3DUI.IsDead)
            if okD and d == true then isDead = true end
        end
        if not isDead then
            if ModQ12 and type(ModQ12.RestoreQ3LeavePause) == "function" then
                pcall(ModQ12.RestoreQ3LeavePause)
            elseif KL3DUI._q3RestoreTrain == true then
                KL3DUI._q3RestoreTrain = nil
                if type(KL3DUI.SetAutoTrain) == "function" then
                    pcall(KL3DUI.SetAutoTrain, true)
                end
            end
        end
        return false
    end
    return true
end

local function FormatItemCounts(counts, order)
    local parts = {}
    for _, nm in ipairs(order) do
        table.insert(parts, nm .. " x " .. tostring(counts[nm]))
    end
    return table.concat(parts, ", ")
end

local function CloseSkipLootBox(nowMs)
    local env = _G["LootPacket_Env"]
    if type(env) == "table" and env.this then
        pcall(function() env.this:Hide() end)
    end
    if KL3DUI._boxLastSid ~= nil then
        KL3DUI._boxTried[KL3DUI._boxLastSid] = { n = 99, at = nowMs or 0, hold = 180000 }
        KL3DUI._boxLastSid = nil
    end
    KL3DUI._lootStall = nil
end

local function LootFiltered(mode, incTokens, excRules, protRules, nowMs)
    local items = {}
    if type(EnumAction) == "function" then
        for i = 0, 29 do
            local ok, act = pcall(EnumAction, i, "lootitem")
            if not ok or act == nil then break end
            if ActionId(act) > 0 then
                local nm = ""
                if type(act.GetName) == "function" then
                    pcall(function() nm = tostring(act:GetName() or "") end)
                end
                table.insert(items, { act = act, name = GL(nm) })
            end
        end
    end
    if table.getn(items) == 0 then
        if not KL3DUI._lootReadWarned then
            KL3DUI._lootReadWarned = true
            Notify(ToGame("Tự nhặt: không đọc được món trong bọc, nhặt hết không hủy."))
        end
        KL3DUI.PickAll()
        return
    end
    local want, unwant = {}, {}
    for _, it in ipairs(items) do
        local nm = it.name
        local isWant = (nm == "")
            or (mode == 1 and MatchAny(nm, incTokens))
            or (mode == 2 and not RuleHit(nm, excRules))
            or RuleHit(nm, protRules)
        if isWant then
            table.insert(want, it)
        else
            table.insert(unwant, it)
        end
    end
    if table.getn(unwant) == 0 then
        KL3DUI._lootStall = nil
        KL3DUI.PickAll()
        return
    end
    local wantN = table.getn(want)
    if wantN == 0 then
        CloseSkipLootBox(nowMs)
        return
    end
    if not KL3DUI._lootSingleOff then
        local st = KL3DUI._lootStall
        if st then
            if wantN < st.lastWant then
                KL3DUI._lootStall = { lastWant = wantN, tries = 0 }
            else
                st.tries = (st.tries or 0) + 1
                st.lastWant = wantN
                if st.tries >= 3 then
                    local used, maxS = KL3DUI.BagUsage()
                    if maxS > 0 and used >= maxS then
                        CloseSkipLootBox(nowMs)
                        return
                    end
                    KL3DUI._lootSingleOff = true
                    KL3DUI._lootStall = nil
                    if not KL3DUI._lootSingleOffLogged then
                        KL3DUI._lootSingleOffLogged = true
                        Notify(ToGame("Nhặt từng món không được, chuyển sang nhặt hết rồi hủy đúng món trong bọc"))
                    end
                end
            end
        else
            KL3DUI._lootStall = { lastWant = wantN, tries = 0 }
        end
        if not KL3DUI._lootSingleOff then
            local lim = wantN
            if lim > 5 then lim = 5 end
            for idx = 1, lim do
                KL3DUI.ClickAction(want[idx].act, "Do")
            end
            return
        end
    end
    local empty = {}
    local maxSlot = BagMax()
    for i = 0, maxSlot - 1 do
        if ActionId(BagAction(i)) <= 0 then empty[i] = true end
    end
    local junk = {}
    for _, it in ipairs(unwant) do
        if it.name ~= "" then
            junk[it.name] = (junk[it.name] or 0) + 1
        end
    end
    KL3DUI._pendingLootFilter = {
        at = nowMs,
        empty = empty,
        junk = junk,
        protect = protRules,
    }
    KL3DUI.PickAll()
end

function KL3DUI.AutoLoot(mode, includeCsv, excludeCsv, range, nowMs, protectCsv, noDungeon)
    mode = tonumber(mode) or 0
    nowMs = tonumber(nowMs)
    if KL3DUI.NmGate and KL3DUI.NmGate(nowMs) then
        __KL3D_OUT = ""
        return
    end
    if type(KL3DUI.IsQ3Leaving) == "function" and KL3DUI.IsQ3Leaving() then
        __KL3D_OUT = ""
        return
    end
    if KL3DUI._qbNoLootUntil and nowMs and nowMs < KL3DUI._qbNoLootUntil then
        __KL3D_OUT = ""
        return
    end
    if KL3DUI._keyNoLootUntil and nowMs and nowMs < KL3DUI._keyNoLootUntil then
        __KL3D_OUT = ""
        return
    end
    if noDungeon == true and KL3DUI.InDungeon() then
        __KL3D_OUT = ""
        return
    end
    local pp = _G["PlayerPackage"]
    local canPick = (pp and pp.PickAllItem) or type(_G["PickAllItem"]) == "function"
    if KL3DUI.IsDead() or not canPick then __KL3D_OUT = "" return end
    local incTokens = CsvTokens(includeCsv)
    if mode == 1 and table.getn(incTokens) == 0 then mode = 0 end
    -- Bảng "Vật phẩm" chưa mở: tìm bọc quái rơi (CTripperObject_ItemBox) trong phạm vi, chạy tới rồi mở bằng
    -- hàm của game qua Core (KL3D_TripperActive = vtable Tripper_Active, như bấm chuột vào bọc), xong mới PickAllItem.
    if not KL3DUI.LootOpen() then
        if nowMs and (tonumber(range) or 0) > 0 then
            local r = KL3DUI.LootBoxStep(tonumber(range), nowMs)
            if r ~= "" then __KL3D_OUT = r return end
        end
        if mode ~= 0 then
            __KL3D_OUT = ""
            return
        end
        KL3DUI.PickAll()
        __KL3D_OUT = ""
        return
    end
    if mode ~= 0 then
        LootFiltered(mode, incTokens, ItemRules(excludeCsv), ItemRules(protectCsv), nowMs)
        __KL3D_OUT = ""
        return
    end
    KL3DUI.PickAll()
    __KL3D_OUT = ""
end

KL3DUI._boxTried = {}
--- Bọc gần nhất chưa thử quá 2 lần (thử lại sau 20 s). Trả "" nếu không có việc, "NHAT_DI" / "NHAT_MO_<kết quả>".
function KL3DUI.LootBoxStep(range, nowMs)
    local nMs = tonumber(nowMs)
    if type(KL3DUI.IsQ3Leaving) == "function" and KL3DUI.IsQ3Leaving() then return "" end
    if KL3DUI._qbNoLootUntil and nMs and nMs < KL3DUI._qbNoLootUntil then return "" end
    if KL3DUI._keyNoLootUntil and nMs and nMs < KL3DUI._keyNoLootUntil then return "" end
    if type(KL3D_ListTrippers) ~= "function" or type(KL3D_TripperActive) ~= "function" then return "" end
    local ok, raw = pcall(KL3D_ListTrippers)
    if not ok or not raw or raw == "" then return "" end
    local px, py = KL3DUI.GetPos()
    local best, bestD = nil, range + 0.01
    local p = 1
    while true do
        local e = string.find(raw, ";", p, true)
        if not e then break end
        local item = string.sub(raw, p, e - 1)
        p = e + 1
        local _, _, sid, kind, x, y = string.find(item, "^(%-?%d+),(%a),([%d%.%-]+),([%d%.%-]+),")
        if sid and kind == "I" then
            x = tonumber(x) y = tonumber(y)
            local t = KL3DUI._boxTried[sid]
            if t and (nowMs < t.at or nowMs - t.at > (t.hold or 20000)) then KL3DUI._boxTried[sid] = nil t = nil end
            local d = Dist(px, py, x, y)
            if (not t or t.n < 2) and d < bestD then best = { sid = sid, x = x, y = y } bestD = d end
        end
    end
    if not best then return "" end
    KL3DUI._lootBusyUntil = nowMs + 4000
    KL3DUI.SetAutoTrain(false)
    if bestD > 1.5 then
        if Ready("lootmove", nowMs, 1500) then
            Mark("lootmove", nowMs)
            if type(AutoRunToTarget) == "function" then
                local inQ3 = false
                if ModQ12 and type(ModQ12.IsQ3Map) == "function" then
                    local okQ3, vQ3 = pcall(ModQ12.IsQ3Map, KL3DUI)
                    if okQ3 and vQ3 == true then inQ3 = true end
                end
                if inQ3 then
                    pcall(AutoRunToTarget, best.x, best.y)
                else
                    pcall(AutoRunToTarget, best.x, best.y, KL3DUI.GetScene())
                end
            end
        end
        return "NHAT_DI"
    end
    if not Ready("lootopen", nowMs, 1200) then return "NHAT_CHO" end
    Mark("lootopen", nowMs)
    local t = KL3DUI._boxTried[best.sid] or { n = 0, at = nowMs }
    t.n = t.n + 1 t.at = nowMs
    KL3DUI._boxTried[best.sid] = t
    KL3DUI._boxLastSid = best.sid
    local okA, res = pcall(KL3D_TripperActive, tostring(best.sid))
    return "NHAT_MO_" .. tostring(okA and res or "ERR")
end

function KL3DUI.ApplyLootFilter(nowMs)
    local f = KL3DUI._pendingLootFilter
    KL3DUI._pendingLootFilter = nil
    local removed = {}
    nowMs = tonumber(nowMs)
    if not f or not nowMs or type(f.at) ~= "number" then __KL3D_OUT = "" return end
    local age = nowMs - f.at
    if age < 0 or age > 4000 then __KL3D_OUT = "" return end
    if type(f.empty) ~= "table" or type(f.junk) ~= "table" then __KL3D_OUT = "" return end
    for i, _ in pairs(f.empty) do
        local act = BagAction(i)
        if ActionId(act) > 0 then
            local rawNm = BagItemName(act, i)
            local nm = GL(rawNm)
            if nm ~= "" and (f.junk[nm] or 0) > 0 and not RuleHit(nm, f.protect) then
                if KL3DUI.DiscardSlot(i) then
                    f.junk[nm] = f.junk[nm] - 1
                    table.insert(removed, SafeStr(rawNm))
                end
            end
        end
    end
    __KL3D_OUT = table.concat(removed, ",")
end

function KL3DUI.DiscardSlot(i)
    if PlayerPackage and type(PlayerPackage.DiscardItem) == "function" then
        return pcall(function() PlayerPackage:DiscardItem(i) end)
    elseif type(DiscardItem) == "function" then
        return pcall(DiscardItem, i)
    end
    return false
end

-- Hủy vật phẩm theo danh sách + hủy trang bị dỏm (giữ vũ khí)
local WEAPON_KEYS = K{ "kiếm", "đao", "cung", "thương", "kiem", "dao" }
local LIFE_TOOLS = { [10100031] = true, [10100032] = true, [10102012] = true, [10102013] = true }
local function EquipKind(def)
    def = tonumber(def) or 0
    if def < 10000000 or def > 10999999 then return nil end
    if LIFE_TOOLS[def] then return nil end
    local sub = math.mod(math.floor(def / 1000), 100)
    if (sub >= 0 and sub <= 8) or (sub >= 30 and sub <= 36) then return "VK" end
    if (sub >= 10 and sub <= 15) or (sub >= 20 and sub <= 23) or sub == 40
        or (sub >= 42 and sub <= 45) or (sub >= 50 and sub <= 53) or (sub >= 70 and sub <= 73) then
        return "TB"
    end
    return nil
end
function KL3DUI.DiscardItems(listCsv, discardJunk, keepWeapon, protectCsv)
    local rules = ItemRules(listCsv)
    local protRules = ItemRules(protectCsv)
    local maxSlot = BagMax()
    local count = 0
    local counts, order = {}, {}
    for i = 0, maxSlot - 1 do
        local act = BagAction(i)
        if ActionId(act) > 0 then
            local rawName = BagItemName(act, i)
            local nameLower = GL(rawName)
            if not RuleHit(nameLower, protRules) then
                local shouldDiscard = RuleHit(nameLower, rules)
                if not shouldDiscard and discardJunk then
                    local kind = EquipKind(BagItemDefId(act, i))
                    if kind ~= nil and nameLower ~= "" then
                        local qual = -1
                        pcall(function()
                            if type(GetItemQuality) == "function" then qual = tonumber(GetItemQuality(i)) or -1 end
                        end)
                        if qual == 0 then
                            local isWeapon = (kind == "VK") or MatchAny(nameLower, WEAPON_KEYS)
                            if not (keepWeapon and isWeapon) then shouldDiscard = true end
                        end
                    end
                end
                if shouldDiscard and KL3DUI.DiscardSlot(i) then
                    count = count + 1
                    local disp = SafeStr(rawName)
                    if disp == "" then disp = "?" end
                    if not counts[disp] then
                        counts[disp] = 0
                        table.insert(order, disp)
                    end
                    counts[disp] = counts[disp] + 1
                end
            end
        end
    end
    if count == 0 then
        __KL3D_OUT = "0"
    else
        __KL3D_OUT = tostring(count) .. "|" .. FormatItemCounts(counts, order)
    end
    return count
end

function KL3DUI.NpcShopOpen()
    local open = false
    local isOpenFn = KL3DUI.Fn("IsNpcShopOpen")
    if isOpenFn then
        pcall(function()
            local v = isOpenFn()
            open = (v == true or v == 1)
        end)
    end
    return open
end

-- Bán vật phẩm theo danh sách khi đang mở cửa hàng NPC (GAutoFree SELLING_NPC).
function KL3DUI.SellItems(listCsv, protectCsv, maxN)
    if not KL3DUI.NpcShopOpen() then __KL3D_OUT = "NOSHOP" return 0 end
    local rules = ItemRules(listCsv)
    if table.getn(rules) == 0 then __KL3D_OUT = "0" return 0 end
    local protRules = ItemRules(protectCsv)
    maxN = tonumber(maxN) or 60
    if maxN < 1 then maxN = 1 end
    local count = 0
    local counts, order = {}, {}
    local maxSlot = BagMax()
    for i = 0, maxSlot - 1 do
        if count >= maxN then break end
        if not KL3DUI.NpcShopOpen() then break end
        local act = BagAction(i)
        if ActionId(act) > 0 then
            local rawName = BagItemName(act, i)
            local nameLower = GL(rawName)
            if RuleHit(nameLower, rules) and not RuleHit(nameLower, protRules) then
                local sold = false
                if type(KL3D_ShopSell) == "function" then
                    local ok, res = pcall(KL3D_ShopSell, tostring(i))
                    res = ok and tostring(res or "") or "ERR"
                    if string.sub(res, 1, 2) == "OK" then
                        sold = true
                    elseif res == "OFF" or res == "NO_SHOP" then
                        if ActivateBagItem(act, i) then sold = true end
                    end
                else
                    if ActivateBagItem(act, i) then sold = true end
                end
                if sold then
                    count = count + 1
                    local disp = SafeStr(rawName)
                    if disp == "" then disp = "?" end
                    if not counts[disp] then
                        counts[disp] = 0
                        table.insert(order, disp)
                    end
                    counts[disp] = counts[disp] + 1
                end
            end
        end
    end
    if count == 0 then
        __KL3D_OUT = "0"
    else
        __KL3D_OUT = tostring(count) .. "|" .. FormatItemCounts(counts, order)
    end
    return count
end

-- ---------------------------------------------------------------------------
-- Đánh quái (GAutoFree AIModes.DANHQUANHDIEM / DANHTUDO, CharStatuses.LENLAIBAITRAIN)
-- Dùng auto-train sẵn có của game (AutoHit / IsAutoTrainActive).
-- ---------------------------------------------------------------------------
function KL3DUI.AutoTrainActive()
    local on = false
    if Player and type(Player.IsAutoTrainActive) == "function" then
        pcall(function()
            local v = Player:IsAutoTrainActive()
            on = (v == true or v == 1)
        end)
        return on
    end
    if type(IsAutoTrainActive) == "function" then
        pcall(function()
            local v = IsAutoTrainActive()
            on = (v == true or v == 1)
        end)
    end
    return on
end

-- Sửa lỗi: bản cũ gọi AutoHit(1) mỗi 2,7 giây bất kể trạng thái, và KHÔNG BAO GIỜ tắt
-- auto-train khi bỏ tích "Đánh quái" / tạm dừng nhân vật.
function KL3DUI.SetAutoTrain(on)
    if type(AutoHit) ~= "function" then return end
    if type(IsAutoTrainActive) ~= "function" then
        if on then pcall(AutoHit, 1) else pcall(AutoHit, 0) end
        return
    end
    local active = KL3DUI.AutoTrainActive()
    if on and not active then pcall(AutoHit, 1)
    elseif (not on) and active then pcall(AutoHit, 0) end
end

--- useRadius/radius: chỉ đánh trong bán kính quanh tâm (trainMap, trainX, trainY)
--- targetName/tamDanh: khi chọn chế độ ->Tên, chỉ nhắm đánh quái khớp tên trong phạm vi tamDanh
--- onlyPet: không bật auto đánh nhân vật, chỉ để pet đánh / AOE
--- prioCsv/ignoreCsv: danh sách tên quái Ưu tiên / Bỏ qua ngăn bởi '|' (FIGHT-01, 46g)
--- Trả về: DEAD | LENBAI | NHAT | TIM_QUAI | TRAIN
KL3DUI._fightLog = KL3DUI._fightLog or ""
KL3DUI._fightNoListMobsLogged = KL3DUI._fightNoListMobsLogged or false

local function FightLog(kind, msg, nowMs)
    if not msg or msg == "" then return end
    if kind ~= nil then
        local k = "flog_" .. tostring(kind)
        if not Ready(k, nowMs, 10000) then return end
        Mark(k, nowMs)
    end
    if KL3DUI._fightLog and KL3DUI._fightLog ~= "" then
        KL3DUI._fightLog = KL3DUI._fightLog .. string.char(10) .. msg
    else
        KL3DUI._fightLog = msg
    end
end

local function PipeTokens(s)
    local out = {}
    if not s or s == "" then return out end
    for token in string.gfind(GL(tostring(s)), "[^|\r\n]+") do
        local t = Trim(token)
        if t ~= "" then table.insert(out, t) end
    end
    return out
end

-- Đọc KL3D_ListMobs (định dạng: sid,x,y,hp,flag,tên;...). Core cũ chưa có thì trả nil.
local function ListMobsLocal()
    if type(KL3D_ListMobs) ~= "function" then return nil end
    local ok, s = pcall(KL3D_ListMobs)
    if not ok or type(s) ~= "string" then return nil end
    local out = {}
    for sid, x2, y2, hp, flag, nm in string.gfind(s, "(%-?%d+),([%d%.%-]+),([%d%.%-]+),(%-?%d+),(%-?%d+),([^;]*)") do
        if nm ~= "" then
            table.insert(out, {
                sid = tonumber(sid),
                x = tonumber(x2) or 0,
                y = tonumber(y2) or 0,
                hp = tonumber(hp) or -1,
                flag = tonumber(flag) or 0,
                name = nm,
            })
        end
    end
    return out
end

local function IsMobDeadLocal(m)
    if not m then return true end
    if m.flag and m.flag ~= 0 then return true end
    if m.hp and m.hp == 0 then return true end
    return false
end

-- Đọc mục tiêu chính hiện tại từ Core KL3D_MainTargetNpc() ("sid|x|y|tên").
local function MainTargetNpcLocal()
    if type(KL3D_MainTargetNpc) ~= "function" then return nil end
    local ok, raw = pcall(KL3D_MainTargetNpc)
    if not ok or type(raw) ~= "string" or raw == "" then return nil end
    local f = {}
    local pos, n = 1, string.len(raw)
    while pos <= n do
        local sep = string.find(raw, "|", pos, true)
        local seg = sep and string.sub(raw, pos, sep - 1) or string.sub(raw, pos)
        table.insert(f, seg)
        if not sep then break end
        pos = sep + 1
    end
    if table.getn(f) < 4 then return nil end
    local sid = tonumber(f[1])
    if not sid then return nil end
    return {
        sid = sid,
        x = tonumber(f[2]) or 0,
        y = tonumber(f[3]) or 0,
        name = f[4] or "",
    }
end

local function PrioRank(nameLower, tokens)
    if not nameLower or nameLower == "" or not tokens then return nil end
    for i, t in ipairs(tokens) do
        if string.find(nameLower, t, 1, true) then return i end
    end
    return nil
end

local function MyPetNamesSafe()
    if type(KL3DUI.MyPetNames) ~= "function" then return {} end
    local ok, res = pcall(KL3DUI.MyPetNames)
    if ok and type(res) == "table" then return res end
    return {}
end

local function SplitPipeExact(s)
    local out = {}
    if type(s) ~= "string" then return out end
    local pos, n = 1, string.len(s)
    while true do
        local sep = string.find(s, "|", pos, true)
        if sep then
            table.insert(out, string.sub(s, pos, sep - 1))
            pos = sep + 1
        else
            table.insert(out, string.sub(s, pos, n))
            break
        end
    end
    return out
end

local function KeyResetState()
    KL3DUI._key = nil
    KL3DUI._keyName = ""
    KL3DUI._keyInMode = false
    KL3DUI._keyNoLootUntil = nil
end

local function KeyCallAutoHitOff(nowMs)
    if type(AutoHit) == "function" then
        if (not KL3DUI._keyInMode) or Ready("key_autohit0", nowMs, 3000) then
            KL3DUI._keyInMode = true
            Mark("key_autohit0", nowMs)
            pcall(AutoHit, 0)
        end
    else
        KL3DUI._keyInMode = true
    end
end

--- KEY-01: Đánh theo đội trưởng (hoặc Key nhóm khi không có đội).
--- Trả nil khi H1 (mình là Key / không có Key) hoặc H8 (Core cũ / TAT) để FightStep chạy tiếp 1:1.
--- Ngược lại trả: "TRAIN" | "KEY_CHO" | "THEO_KEY" | "KEY_DI_TOI" | "KEY_XA" | "NHAT".
function KL3DUI.KeyStep(nowMs, tamDanh, onlyPet, tenDuPhong, cungMay, mapK, xK, yK)
    nowMs = tonumber(nowMs) or 0
    if type(KL3D_KeyTarget) ~= "function" then
        if not KL3DUI._keyTatLogged then
            KL3DUI._keyTatLogged = true
            FightLog(nil, ToGame("Đánh theo Key: Core cũ chưa có KL3D_KeyTarget, đánh như 1:1"), nowMs)
        end
        KeyResetState()
        return nil
    end

    local backup = Trim(tostring(tenDuPhong or ""))
    local ok, raw, probeSt = pcall(KL3D_KeyTarget, backup)
    if not ok or type(raw) ~= "string" or raw == "" then
        if not KL3DUI._keyTatLogged then
            KL3DUI._keyTatLogged = true
            FightLog(nil, ToGame("Đánh theo Key: lỗi gọi KL3D_KeyTarget (") .. SafeStr(probeSt or raw) .. ToGame("), đánh như 1:1"), nowMs)
        end
        KeyResetState()
        return nil
    end

    local f = SplitPipeExact(raw)
    local tt = f[1] or ""
    if tt == "TAT" then
        if not KL3DUI._keyTatLogged then
            KL3DUI._keyTatLogged = true
            FightLog(nil, ToGame("Đánh theo Key: Core TAT (") .. SafeStr(probeSt or "") .. ToGame("), đánh như 1:1"), nowMs)
        end
        KeyResetState()
        return nil
    end

    if tt == "TAM" then
        KeyCallAutoHitOff(nowMs)
        FightLog("key_tam", ToGame("Đánh theo Key: Core tạm lỗi (") .. SafeStr(probeSt or "") .. ToGame("), chờ"), nowMs)
        return "KEY_CHO"
    end

    if tt == "KHONG_KEY" then
        if not KL3DUI._keyNoKeyLogged then
            KL3DUI._keyNoKeyLogged = true
            FightLog(nil, ToGame("Đánh theo Key: chưa có tổ đội và nhóm chưa đặt Key, đánh như 1:1"), nowMs)
        end
        KeyResetState()
        return nil
    end

    if tt == "LA_KEY" then
        KL3DUI._keyNoKeyLogged = false
        KeyResetState()
        return nil
    end

    KL3DUI._keyNoKeyLogged = false
    -- H2..H7: đang ở chế độ theo Key, tắt AutoHit của game
    KeyCallAutoHitOff(nowMs)

    local sidKey = tonumber(f[2]) or -1
    local tenKey = f[3] or ""
    local kx = tonumber(f[5]) or -1
    local ky = tonumber(f[6]) or -1
    local act = tonumber(f[7]) or -1
    local seq = tonumber(f[8]) or -1
    local sidMT = tonumber(f[9]) or -1
    local dich = tonumber(f[10]) or 0
    local chet = tonumber(f[11]) or 1
    local sidMinhChon = tonumber(f[14]) or -1
    local myAct = tonumber(f[15])

    KL3DUI._keyName = tenKey

    if tt == "KHONG_THAY" then
        KL3DUI._key = nil
        local mDest = tonumber(mapK) or -1
        local xDest = tonumber(xK) or 0
        local yDest = tonumber(yK) or 0
        local dispName = (tenKey ~= "" and tenKey) or (backup ~= "" and backup) or "?"
        if cungMay and mDest >= 0 and (xDest > 0 or yDest > 0) then
            FightLog("key_ditoi", ToGame("Key '") .. SafeStr(dispName) .. ToGame("' khuất tầm nhìn -> chạy tới map ") .. tostring(mDest), nowMs)
            if Ready("key_moveto", nowMs, 1000) then
                Mark("key_moveto", nowMs)
                if GAutoAdapter and GAutoAdapter.MoveTo then
                    pcall(GAutoAdapter.MoveTo, xDest, yDest, mDest, nowMs)
                elseif type(AutoRunToTarget) == "function" then
                    pcall(AutoRunToTarget, xDest, yDest, mDest)
                end
            end
            return "KEY_DI_TOI"
        else
            FightLog("key_xa", ToGame("Key '") .. SafeStr(dispName) .. ToGame("' ở xa -> đứng chờ"), nowMs)
            return "KEY_XA"
        end
    end

    if tt ~= "OK" then
        return "KEY_CHO"
    end

    local scene = KL3DUI.GetScene()
    local px, py = KL3DUI.GetPos()
    local keyId = (tenKey ~= "" and tenKey) or tostring(sidKey)
    local st = KL3DUI._key
    local resetSt = false
    if not st or st.key ~= keyId or st.map ~= scene then
        resetSt = true
    elseif st.at and nowMs < st.at then
        resetSt = true
    end
    if resetSt then
        if KL3DUI._keyNoLootUntil and nowMs < KL3DUI._keyNoLootUntil - 5000 then
            KL3DUI._keyNoLootUntil = nil
        end
        st = { key = keyId, sid = nil, at = nil, seq = seq, map = scene, miss = 0 }
        KL3DUI._key = st
    end

    local seqChanged = (not resetSt) and (st.seq ~= nil) and (seq ~= st.seq)
    st.seq = seq
    local newHit = (act == 7) or seqChanged
    if newHit then
        if sidMT > 0 and dich == 1 and chet == 0 then
            if st.sid ~= sidMT then
                st.miss = 0
                FightLog(nil, ToGame("Theo Key (") .. SafeStr(keyId) .. ToGame("): đổi mục tiêu #") .. tostring(sidMT), nowMs)
            end
            st.sid = sidMT
            st.at = nowMs
        else
            if st.sid ~= nil then
                st.sid = nil
                st.at = nil
                st.miss = 0
            end
        end
    end

    -- Kiểm tra hết hạn 5 giây và tính hợp lệ của mục tiêu đã nhớ
    if st.sid then
        if (not st.at) or (nowMs - st.at > 5000) then
            st.sid = nil
            st.at = nil
        elseif sidMT ~= st.sid then
            st.sid = nil
            st.at = nil
        elseif chet == 1 or dich ~= 1 then
            st.sid = nil
            st.at = nil
        end
    end

    local maxDist = math.max(8, tonumber(tamDanh) or 15)
    local dk = (kx >= 0 and ky >= 0) and Dist(px, py, kx, ky) or 0

    -- H4 / H7: Key chưa đánh hoặc mục tiêu đã chết / không phải địch
    if not st.sid then
        local qbNoLoot = KL3DUI._qbNoLootUntil and nowMs > 0 and nowMs < KL3DUI._qbNoLootUntil
        if (not qbNoLoot) and KL3DUI._lootBusyUntil and nowMs < KL3DUI._lootBusyUntil then
            return "NHAT"
        end
        if dk > maxDist then
            if Ready("follow_key", nowMs, 1000) then
                Mark("follow_key", nowMs)
                if type(AutoRunToTarget) == "function" then
                    pcall(AutoRunToTarget, math.floor(kx), math.floor(ky))
                end
            end
            return "THEO_KEY"
        end
        FightLog("key_cho", ToGame("Chờ Key (") .. SafeStr(keyId) .. ToGame(") đánh"), nowMs)
        return "KEY_CHO"
    end

    -- st.sid còn hiệu lực: chặn nhặt 2 giây
    KL3DUI._keyNoLootUntil = nowMs + 2000

    -- H5: Key trong tầm nhìn nhưng cách hơn max(8, Tâm đánh) -> chạy lại gần, không ra chiêu
    if dk > maxDist then
        if Ready("follow_key", nowMs, 1000) then
            Mark("follow_key", nowMs)
            if type(AutoRunToTarget) == "function" then
                pcall(AutoRunToTarget, math.floor(kx), math.floor(ky))
            end
        end
        return "THEO_KEY"
    end

    -- H2 / H3: Đã chọn đúng mục tiêu
    if sidMinhChon == st.sid then
        st.miss = 0
        if (not onlyPet) and myAct ~= nil and myAct ~= 7 and type(SetMainTargetFromList) == "function" and Ready("key_atk", nowMs, 1500) then
            Mark("key_atk", nowMs)
            pcall(SetMainTargetFromList, st.sid, true, true)
        end
        return "TRAIN"
    end

    -- Cần chọn mục tiêu mới (tối thiểu 400 ms giữa các lần chọn)
    if not Ready("key_sel", nowMs, 400) then
        return "KEY_CHO"
    end
    Mark("key_sel", nowMs)

    local selRes = nil
    local useFallback = false
    if type(KL3D_SelectTarget) == "function" then
        local okS, rS = pcall(KL3D_SelectTarget, tostring(st.sid))
        if okS and type(rS) == "string" then
            selRes = rS
            if selRes == "OK" then
                st.miss = 0
                if (not onlyPet) and type(SetMainTargetFromList) == "function" then
                    Mark("key_atk", nowMs)
                    pcall(SetMainTargetFromList, st.sid, true, true)
                end
                return "TRAIN"
            elseif string.sub(selRes, 1, 3) == "OFF" then
                useFallback = true
            elseif selRes == "CHET" or selRes == "KHONG_DICH" then
                st.sid = nil
                st.at = nil
                st.miss = 0
                return "KEY_CHO"
            end
        else
            useFallback = true
        end
    else
        useFallback = true
    end

    if useFallback and type(SetMainTargetFromList) == "function" then
        local atkCalled = false
        if not onlyPet then
            atkCalled = true
            pcall(SetMainTargetFromList, st.sid, true, true)
        else
            pcall(SetMainTargetFromList, st.sid, false, false)
        end
        -- Đọc lại để xác nhận đã chọn đúng con trước khi trả TRAIN
        local okR, rawR = pcall(KL3D_KeyTarget, backup)
        if okR and type(rawR) == "string" and rawR ~= "" then
            local fR = SplitPipeExact(rawR)
            local curSel = tonumber(fR[14]) or -1
            if curSel == st.sid then
                st.miss = 0
                if atkCalled then Mark("key_atk", nowMs) end
                return "TRAIN"
            end
        end
    end

    st.miss = (st.miss or 0) + 1
    if st.miss >= 3 then
        FightLog("key_hut", ToGame("Theo Key: chọn mục tiêu #") .. tostring(st.sid) .. ToGame(" hụt 3 lần (") .. SafeStr(selRes or "HUT") .. ")", nowMs)
    end
    return "KEY_CHO"
end

function KL3DUI.FightStep(useRadius, radius, trainMap, trainX, trainY, nowMs, targetName, tamDanh, onlyPet, prioCsv, ignoreCsv, gomCount, keyLeaderName, keyOn, cungMay, mapK, xK, yK)
    nowMs = tonumber(nowMs) or 0
    if KL3DUI.IsDead() then __KL3D_OUT = "DEAD" return end
    if type(KL3DUI.IsQ3Leaving) == "function" and KL3DUI.IsQ3Leaving() then
        KL3DUI.SetAutoTrain(false)
        __KL3D_OUT = "Q3_DANG_RA"
        return
    end
    -- Tạm dừng đánh/chạy khi Nga My đang niệm buff máu / Phật Quang / Hồi Sinh để không cắt ngang chiêu
    if nowMs > 0 and KL3DUI.NmGate and KL3DUI.NmGate(nowMs) then
        KL3DUI.SetAutoTrain(false)
        __KL3D_OUT = "NM_DANG_NIEM"
        return
    end
    radius = tonumber(radius) or 0
    trainMap = tonumber(trainMap) or -1
    gomCount = tonumber(gomCount) or 0
    local scene = KL3DUI.GetScene()
    local x, y = KL3DUI.GetPos()
    -- KEY-01: Chế độ Đánh theo Key (chỉ gọi khi radio Key đang chọn)
    if keyOn then
        local kr = KL3DUI.KeyStep(nowMs, tamDanh, onlyPet, keyLeaderName, cungMay, mapK, xK, yK)
        if kr ~= nil then
            __KL3D_OUT = kr
            return
        end
    else
        KeyResetState()
    end
    local outside = false
    if useRadius and radius > 0 and trainX and trainY then
        if (trainMap >= 0 and scene ~= trainMap) or Dist(x, y, trainX, trainY) > radius then outside = true end
    end
    if outside then
        KL3DUI.SetAutoTrain(false)
        if Ready("lenbai", nowMs, 1000) then
            Mark("lenbai", nowMs)
            local dest = trainMap >= 0 and trainMap or scene
            if GAutoAdapter and GAutoAdapter.MoveTo then
                local okm, _, mst = pcall(GAutoAdapter.MoveTo, trainX, trainY, dest, nowMs)
                KL3DUI._lenbaiSt = okm and tostring(mst or "") or "ERR"
            elseif type(AutoRunToTarget) == "function" then
                pcall(AutoRunToTarget, trainX, trainY, dest)
            end
        end
        __KL3D_OUT = "LENBAI_" .. tostring(KL3DUI._lenbaiSt or "")
        return
    end
    KL3DUI._lenbaiSt = nil
    -- Đang chạy tới / mở bọc (AutoLoot): tạm dừng đánh tối đa 4 s (bỏ qua khi đang trong phó bản Q bang)
    local qbNoLoot = KL3DUI._qbNoLootUntil and nowMs > 0 and nowMs < KL3DUI._qbNoLootUntil
    if not qbNoLoot and KL3DUI._lootBusyUntil and nowMs < KL3DUI._lootBusyUntil then
        __KL3D_OUT = "NHAT"
        return
    end
    local prioTok = PipeTokens(prioCsv)
    local ignTok = PipeTokens(ignoreCsv)
    local hasPrio = table.getn(prioTok) > 0
    local hasIgn = table.getn(ignTok) > 0
    local wantName = Trim(tostring(targetName or ""))
    local wantLow = (wantName ~= "") and GL(wantName) or ""
    -- GĐ 2 / FIX-21c (B3): Chế độ Gom quái (Lure): lọc quái sống, không phải pet/Bỏ qua, trong Tâm đánh & bán kính bãi,
    -- xếp ưu tiên lên đầu rồi theo khoảng cách, chọn bằng Player:TalkToNpc(mob.sid)
    if gomCount > 1 and Ready("gom_pick", nowMs, 1500) then
        local mobs = ListMobsLocal()
        if mobs and table.getn(mobs) > 0 then
            local petSkip = MyPetNamesSafe()
            local searchRad = math.max(5, tonumber(tamDanh) or 20)
            local cands = {}
            for _, m in ipairs(mobs) do
                if m.sid and m.sid > 0 and not IsMobDeadLocal(m) and not petSkip[m.name] then
                    local dm = Dist(x, y, m.x, m.y)
                    if dm <= searchRad then
                        local inArea = true
                        if useRadius and radius > 0 and trainX and trainY then
                            if Dist(m.x, m.y, trainX, trainY) > radius then inArea = false end
                        end
                        if inArea then
                            local low = GL(m.name)
                            if (wantLow == "" or string.find(low, wantLow, 1, true)) and not (hasIgn and MatchAny(low, ignTok)) then
                                local rk = hasPrio and PrioRank(low, prioTok) or nil
                                table.insert(cands, { sid = m.sid, d = dm, pr = rk or 999999 })
                            end
                        end
                    end
                end
            end
            if table.getn(cands) > 0 then
                table.sort(cands, function(a, b)
                    if a.pr ~= b.pr then return a.pr < b.pr end
                    return a.d < b.d
                end)
                local lim = math.min(gomCount, table.getn(cands))
                KL3DUI._gomIdx = math.mod(KL3DUI._gomIdx or 0, lim) + 1
                local pick = cands[KL3DUI._gomIdx]
                if pick and pick.sid and Player and Player.TalkToNpc then
                    Mark("gom_pick", nowMs)
                    pcall(function() Player:TalkToNpc(pick.sid) end)
                    KL3DUI.SetAutoTrain(not onlyPet)
                    __KL3D_OUT = "TRAIN"
                    return
                end
            end
        end
    end
    if wantName ~= "" then
        local searchRad = math.max(5, tonumber(tamDanh) or 20)
        local mob = KL3DUI.NpcFind and KL3DUI.NpcFind(wantName, x, y, searchRad) or nil
        if hasIgn and mob and MatchAny(GL(mob.name), ignTok) then
            mob = nil
            local mobs = ListMobsLocal()
            if mobs == nil then
                if not KL3DUI._fightNoListMobsLogged then
                    KL3DUI._fightNoListMobsLogged = true
                    FightLog(nil, "FIGHT-01: Core chua co KL3D_ListMobs, bo qua Uu tien/Bo qua", nowMs)
                end
            else
                local petSkip = MyPetNamesSafe()
                local wantLow = GL(wantName)
                local best, bestD = nil, searchRad + 0.001
                for _, m in ipairs(mobs) do
                    if not IsMobDeadLocal(m) and not petSkip[m.name] then
                        local d = Dist(x, y, m.x, m.y)
                        if d < bestD then
                            local low = GL(m.name)
                            if string.find(low, wantLow, 1, true) and not MatchAny(low, ignTok) then
                                best = m
                                bestD = d
                            end
                        end
                    end
                end
                mob = best
            end
        end
        if not mob then
            KL3DUI.SetAutoTrain(false)
            __KL3D_OUT = "TIM_QUAI"
            return
        end
        if onlyPet then
            KL3DUI.SetAutoTrain(false)
        else
            KL3DUI.SetAutoTrain(true)
        end
        if Player and Player.TalkToNpc and Ready("targetmob", nowMs, 1500) then
            Mark("targetmob", nowMs)
            pcall(function() Player:TalkToNpc(mob.sid) end)
        end
        __KL3D_OUT = "TRAIN"
        return
    end
    if hasPrio or hasIgn then
        local mobs = ListMobsLocal()
        if mobs == nil then
            if not KL3DUI._fightNoListMobsLogged then
                KL3DUI._fightNoListMobsLogged = true
                FightLog(nil, "FIGHT-01: Core chua co KL3D_ListMobs, bo qua Uu tien/Bo qua", nowMs)
            end
        else
            local petSkip = MyPetNamesSafe()
            local searchRad = math.max(5, tonumber(tamDanh) or 20)
            local bestPrio, bestPrioRank, bestPrioD = nil, nil, searchRad + 0.001
            local bestOther, bestOtherD = nil, searchRad + 0.001
            for _, m in ipairs(mobs) do
                if not IsMobDeadLocal(m) and not petSkip[m.name] then
                    local d = Dist(x, y, m.x, m.y)
                    if d <= searchRad then
                        local low = GL(m.name)
                        local isIgn = hasIgn and MatchAny(low, ignTok)
                        if not isIgn then
                            if d < bestOtherD then
                                bestOther = m
                                bestOtherD = d
                            end
                            if hasPrio then
                                local rk = PrioRank(low, prioTok)
                                if rk ~= nil and (bestPrioRank == nil or rk < bestPrioRank or (rk == bestPrioRank and d < bestPrioD)) then
                                    bestPrio = m
                                    bestPrioRank = rk
                                    bestPrioD = d
                                end
                            end
                        end
                    end
                end
            end
            local cur = MainTargetNpcLocal()
            local curLow = (cur and cur.name and cur.name ~= "") and GL(cur.name) or ""
            local curRank = (hasPrio and curLow ~= "") and PrioRank(curLow, prioTok) or nil
            local curIsIgn = hasIgn and curLow ~= "" and MatchAny(curLow, ignTok)
            if bestPrio and (curRank == nil or bestPrioRank < curRank) then
                if Player and Player.TalkToNpc and Ready("prio", nowMs, 1500) then
                    Mark("prio", nowMs)
                    pcall(function() Player:TalkToNpc(bestPrio.sid) end)
                    FightLog("prio", ToGame("Ưu tiên: nhắm ") .. SafeStr(bestPrio.name), nowMs)
                end
                if onlyPet then
                    KL3DUI.SetAutoTrain(false)
                else
                    KL3DUI.SetAutoTrain(true)
                end
                __KL3D_OUT = "TRAIN"
                return
            elseif curIsIgn then
                if bestOther then
                    if Player and Player.TalkToNpc and Ready("prio", nowMs, 1500) then
                        Mark("prio", nowMs)
                        pcall(function() Player:TalkToNpc(bestOther.sid) end)
                        FightLog("ignore", ToGame("Bỏ qua ") .. SafeStr(cur.name) .. ToGame(", đổi sang ") .. SafeStr(bestOther.name), nowMs)
                    end
                    if onlyPet then
                        KL3DUI.SetAutoTrain(false)
                    else
                        KL3DUI.SetAutoTrain(true)
                    end
                    __KL3D_OUT = "TRAIN"
                    return
                else
                    KL3DUI.SetAutoTrain(false)
                    __KL3D_OUT = "TIM_QUAI"
                    return
                end
            end
        end
    end
    if onlyPet then
        KL3DUI.SetAutoTrain(false)
        __KL3D_OUT = "TRAIN"
        return
    end
    KL3DUI.SetAutoTrain(true)
    __KL3D_OUT = "TRAIN"
end

-- LOGIC-01 (L3): Theo sau Đội trưởng ("DOI") hoặc theo Tên ("TEN").
-- Trả qua __KL3D_OUT: "<trạng thái>|<tên người dẫn>".
function KL3DUI.FollowStep(mode, name, dangDanh, cungMay, map, x, y, nowMs)
    nowMs = tonumber(nowMs) or 0
    if KL3DUI.IsDead() then
        __KL3D_OUT = "DEAD|"
        return __KL3D_OUT
    end
    if type(KL3DUI.IsQ3Leaving) == "function" and KL3DUI.IsQ3Leaving() then
        __KL3D_OUT = "Q3_DANG_RA|"
        return __KL3D_OUT
    end
    if KL3DUI.NmGate and KL3DUI.NmGate(nowMs) then
        __KL3D_OUT = "NM_DANG_NIEM|"
        return __KL3D_OUT
    end
    if type(KL3D_ActionState) == "function" then
        local okA, act = pcall(KL3D_ActionState)
        if okA and tonumber(act) == 8 then
            __KL3D_OUT = "THAO_TAC|"
            return __KL3D_OUT
        end
    end

    local px, py = KL3DUI.GetPos()
    local scene = KL3DUI.GetScene()
    local thresh = dangDanh and 15 or 5
    local leaderName = Trim(tostring(name or ""))
    local found, lx, ly = false, nil, nil

    if mode == "DOI" then
        if type(KL3D_KeyTarget) ~= "function" then
            __KL3D_OUT = "TAT|"
            return __KL3D_OUT
        end
        local ok, raw = pcall(KL3D_KeyTarget, "")
        if not ok or type(raw) ~= "string" or raw == "" then
            __KL3D_OUT = "TAM|"
            return __KL3D_OUT
        end
        local f = SplitPipeExact(raw)
        local tt = f[1] or ""
        if tt == "LA_KEY" or tt == "KHONG_KEY" or tt == "TAT" or tt == "TAM" then
            __KL3D_OUT = tt .. "|"
            return __KL3D_OUT
        end
        if tt == "OK" then
            if f[3] and f[3] ~= "" then leaderName = f[3] end
            lx = tonumber(f[5])
            ly = tonumber(f[6])
            if lx and ly and lx >= 0 and ly >= 0 then found = true end
        elseif tt == "KHONG_THAY" then
            if f[3] and f[3] ~= "" then leaderName = f[3] end
        else
            __KL3D_OUT = tt .. "|" .. SafeStr(leaderName)
            return __KL3D_OUT
        end
    elseif mode == "TEN" then
        if leaderName == "" then
            __KL3D_OUT = "KHONG_TEN|"
            return __KL3D_OUT
        end
        if type(KL3D_FindPlayer) == "function" then
            local ok, res = pcall(KL3D_FindPlayer, leaderName, tostring(px or 0), tostring(py or 0), "80")
            if ok and type(res) == "string" and res ~= "" then
                local f = SplitPipeExact(res)
                if table.getn(f) >= 3 then
                    local fx, fy = tonumber(f[2]), tonumber(f[3])
                    if fx and fy then
                        found = true
                        lx = fx
                        ly = fy
                        if f[4] and f[4] ~= "" then leaderName = f[4] end
                    end
                end
            end
        end
    else
        __KL3D_OUT = "LOI_MODE|"
        return __KL3D_OUT
    end

    if found then
        if Dist(px, py, lx, ly) > thresh then
            if Ready("follow_run", nowMs, 1000) then
                Mark("follow_run", nowMs)
                if type(AutoRunToTarget) == "function" then
                    pcall(AutoRunToTarget, lx, ly, scene)
                end
            end
            __KL3D_OUT = "CHAY|" .. SafeStr(leaderName)
        else
            __KL3D_OUT = "GAN|" .. SafeStr(leaderName)
        end
        return __KL3D_OUT
    end

    local mDest = tonumber(map) or -1
    local xDest = tonumber(x) or 0
    local yDest = tonumber(y) or 0
    if cungMay and mDest >= 0 and (xDest > 0 or yDest > 0) then
        if Ready("follow_moveto", nowMs, 1000) then
            Mark("follow_moveto", nowMs)
            if GAutoAdapter and GAutoAdapter.MoveTo then
                pcall(GAutoAdapter.MoveTo, xDest, yDest, mDest, nowMs, 5)
            elseif type(AutoRunToTarget) == "function" then
                pcall(AutoRunToTarget, xDest, yDest, mDest)
            end
        end
        __KL3D_OUT = "DI_TOI|" .. SafeStr(leaderName)
    else
        __KL3D_OUT = "XA|" .. SafeStr(leaderName)
    end
    return __KL3D_OUT
end

-- ---------------------------------------------------------------------------
-- Thoát ra màn chọn máy chủ (R1/R5 - 46f): dùng chung cho HandleDeath và HandleIdleAction.
-- Thử lần lượt: KL3DLogin.BackToServer (nạp kl3d_glogin.lua nếu chưa có)
--   -> GameProduceLogin:ExitToSelectServer() -> ExitToSelectServer() toàn cục.
-- ---------------------------------------------------------------------------
function KL3DUI.ExitToServer()
    local errs = {}
    if (type(KL3DLogin) ~= "table" or type(KL3DLogin.BackToServer) ~= "function")
       and type(KL3DUI.LuaDir) == "string" and KL3DUI.LuaDir ~= "" then
        pcall(function()
            if io and type(io.open) == "function" then
                local f = io.open(KL3DUI.LuaDir .. "kl3d_glogin.lua", "rb")
                if f then
                    local src = f:read("*a")
                    f:close()
                    if type(src) == "string" and src ~= "" then
                        local fn = loadstring(src)
                        if type(fn) == "function" then pcall(fn) end
                    end
                end
            end
        end)
    end

    if type(KL3DLogin) == "table" and type(KL3DLogin.BackToServer) == "function" then
        local ok, res = pcall(KL3DLogin.BackToServer)
        if ok and type(res) == "string" and string.sub(res, 1, 2) == "OK" then
            __KL3D_OUT = "OK|KL3DLogin.BackToServer"
            return __KL3D_OUT
        end
        table.insert(errs, "KL3DLogin.BackToServer=" .. SafeStr(ok and res or ("err:" .. tostring(res))))
    else
        table.insert(errs, "khong co KL3DLogin")
    end

    if GameProduceLogin ~= nil then
        local okFn, fnType = pcall(function() return type(GameProduceLogin.ExitToSelectServer) end)
        if okFn and fnType == "function" then
            local okCall, errCall = pcall(function() GameProduceLogin:ExitToSelectServer() end)
            if okCall then
                __KL3D_OUT = "OK|GameProduceLogin:ExitToSelectServer"
                return __KL3D_OUT
            end
            table.insert(errs, "GameProduceLogin:ExitToSelectServer err:" .. SafeStr(errCall))
        else
            table.insert(errs, "GameProduceLogin.ExitToSelectServer=" .. SafeStr(okFn and fnType or "err"))
        end
    else
        table.insert(errs, "GameProduceLogin nil")
    end

    if type(ExitToSelectServer) == "function" then
        local okG, errG = pcall(ExitToSelectServer)
        if okG then
            __KL3D_OUT = "OK|ExitToSelectServer"
            return __KL3D_OUT
        end
        table.insert(errs, "ExitToSelectServer err:" .. SafeStr(errG))
    else
        table.insert(errs, "ExitToSelectServer nil")
    end

    __KL3D_OUT = "LOI|" .. table.concat(errs, "; ")
    return __KL3D_OUT
end

-- ---------------------------------------------------------------------------
-- Sau khi chết (GAuto AfterDeathSettings). mode: 0 Treo, 1 Out game, 2 Lên bãi
-- ---------------------------------------------------------------------------
KL3DUI._deadSince = nil
function KL3DUI.HandleDeath(mode, releaseOn, releaseSec, nowMs, nhanHoiSinh)
    nowMs = tonumber(nowMs) or 0
    mode = tonumber(mode) or 0
    if not KL3DUI.IsDead() then
        local was = KL3DUI._deadSince ~= nil
        KL3DUI._deadSince = nil
        KL3DUI._reliveLogged = nil
        __KL3D_OUT = was and "REVIVED" or "ALIVE"
        return
    end
    if KL3DUI._deadSince == nil then KL3DUI._deadSince = nowMs end
    local elapsed = nowMs - KL3DUI._deadSince
    if elapsed < 0 then KL3DUI._deadSince = nowMs elapsed = 0 end

    if nhanHoiSinh == true and Player and type(Player.SendReliveMessage_Relive) == "function" then
        if Ready("nhanhs", nowMs, 3000) then
            Mark("nhanhs", nowMs)
            pcall(function() Player:SendReliveMessage_Relive() end)
            if not KL3DUI._reliveLogged then
                KL3DUI._reliveLogged = true
                Notify(ToGame("Đã chết: gửi yêu cầu Nhận hồi sinh."))
            end
        end
    end

    if mode == 1 then
        if Ready("outgame", nowMs, 15000) then
            Mark("outgame", nowMs)
            local r = KL3DUI.ExitToServer()
            __KL3D_OUT = "OUT|" .. tostring(r or "")
        else
            __KL3D_OUT = "OUT|CHO"
        end
        return
    end
    if releaseOn and elapsed >= (tonumber(releaseSec) or 20) * 1000 and Ready("relive", nowMs, 5000) then
        Mark("relive", nowMs)
        local done = false
        if Player and type(Player.SendReliveMessage_OutGhost) == "function" then
            done = pcall(function() Player:SendReliveMessage_OutGhost() end)
        end
        if not done and type(DoConfirm) == "function" then pcall(DoConfirm) end
        __KL3D_OUT = "RELEASE"
        return
    end
    __KL3D_OUT = "DEAD"
end

-- ---------------------------------------------------------------------------
-- Tự rao chat
-- ---------------------------------------------------------------------------
function KL3DUI.SendChat(text, channel)
    text = tostring(text or "")
    if text == "" then __KL3D_OUT = "EMPTY" return end
    channel = channel or "near"
    local ok = false
    if Talk and type(Talk.SendChatMessage) == "function" then
        ok = pcall(function() Talk:SendChatMessage(channel, text) end)
    end
    if not ok and type(SendChatMessage) == "function" then
        ok = pcall(SendChatMessage, channel, text)
    end
    __KL3D_OUT = ok and "OK" or "NOAPI"
end

-- ---------------------------------------------------------------------------
-- Hỗ trợ tổ đội (Tự đồng ý lời mời, tự duyệt xin vào PT, tự lập đội & mời acc cùng máy)
-- ---------------------------------------------------------------------------
--- 46l: Mời vào tổ đội bằng hàm thật của game. name = tên nhân vật (mã game); rỗng/nil = mời mục tiêu đang chọn.
--- Trả về chuỗi "OK|<hàm>" hoặc "LOI|<lý do>" và gán __KL3D_OUT.
function KL3DUI.InviteToTeam(name)
    name = Trim(name and tostring(name) or "")
    local kq = nil
    if name ~= "" then
        local errs = {}
        if Friend ~= nil then
            local okFn, fnType = pcall(function() return type(Friend.InviteTeam) end)
            if okFn and fnType == "function" then
                local ok, err = pcall(function() Friend:InviteTeam(name) end)
                if ok then
                    kq = "OK|Friend:InviteTeam"
                else
                    table.insert(errs, "Friend:InviteTeam:" .. SafeStr(err))
                end
            end
        end
        if not kq and Target ~= nil then
            local okFn, fnType = pcall(function() return type(Target.SendTeamRequest) end)
            if okFn and fnType == "function" then
                local ok, err = pcall(function() Target:SendTeamRequest(name) end)
                if ok then
                    kq = "OK|Target:SendTeamRequest"
                else
                    table.insert(errs, "Target:SendTeamRequest:" .. SafeStr(err))
                end
            end
        end
        if not kq then
            if table.getn(errs) > 0 then
                kq = "LOI|khong co Friend:InviteTeam/Target:SendTeamRequest (" .. table.concat(errs, "; ") .. ")"
            else
                kq = "LOI|khong co Friend:InviteTeam/Target:SendTeamRequest"
            end
        end
    else
        local errMsg = nil
        if Target ~= nil then
            local okFn, fnType = pcall(function() return type(Target.SendTeamRequest) end)
            if okFn and fnType == "function" then
                local ok, err = pcall(function() Target:SendTeamRequest() end)
                if ok then
                    kq = "OK|Target:SendTeamRequest(muc tieu)"
                else
                    errMsg = SafeStr(err)
                end
            end
        end
        if not kq then
            if errMsg then
                kq = "LOI|khong co Target:SendTeamRequest (" .. errMsg .. ")"
            else
                kq = "LOI|khong co Target:SendTeamRequest"
            end
        end
    end
    __KL3D_OUT = kq
    return kq
end

--- 46m: Tự đồng ý lời mời đội chỉ từ nhân vật trong danh sách allowCsv (mã game, cách nhau dấu phẩy).
--- So khớp nguyên tên (phân biệt hoa thường). Người lạ: bỏ qua, không đồng ý, không từ chối.
function KL3DUI.AutoAcceptTeam(allowCsv, nowMs)
    local ok, res = pcall(function()
        local missing = {}
        if Player == nil then
            table.insert(missing, "Player")
        else
            local okF, tF = pcall(function() return type(Player.AgreeJoinTeam) end)
            if not okF or tF ~= "function" then table.insert(missing, "Player.AgreeJoinTeam") end
        end
        if DataPool == nil then
            table.insert(missing, "DataPool")
        else
            local ok1, t1 = pcall(function() return type(DataPool.GetInviteTeamCount) end)
            if not ok1 or t1 ~= "function" then table.insert(missing, "DataPool.GetInviteTeamCount") end
            local ok2, t2 = pcall(function() return type(DataPool.GetInviteTeamMemberInfo) end)
            if not ok2 or t2 ~= "function" then table.insert(missing, "DataPool.GetInviteTeamMemberInfo") end
        end
        if table.getn(missing) > 0 then
            return "LOI|thieu ham " .. table.concat(missing, ",")
        end

        if KL3DUI.IsDead() then
            return "BO_QUA|dang chet"
        end

        local okTcFn, tcFnType = pcall(function() return type(DataPool.GetTeamMemberCount) end)
        if okTcFn and tcFnType == "function" then
            local okTc, tcnt = pcall(function() return tonumber(DataPool:GetTeamMemberCount()) or 0 end)
            if okTc and tcnt and tcnt > 0 then
                return "BO_QUA|da co doi"
            end
        end

        local okCnt, rawCnt = pcall(function() return DataPool:GetInviteTeamCount() end)
        if not okCnt then
            return "LOI|GetInviteTeamCount"
        end
        local cnt = tonumber(rawCnt) or 0
        if cnt <= 0 then
            return "KHONG_CO"
        end

        local allow = {}
        local s = tostring(allowCsv or "") .. ","
        local p = 1
        while true do
            local idx = string.find(s, ",", p, true)
            if not idx then break end
            local ten = Trim(string.sub(s, p, idx - 1))
            p = idx + 1
            if ten ~= "" then allow[ten] = true end
        end

        local lim = cnt > 10 and 10 or cnt
        local firstName = nil
        for i = 0, lim - 1 do
            local okN, nm = pcall(function() return DataPool:GetInviteTeamMemberInfo(i, 0) end)
            if okN then
                nm = Trim(tostring(nm or ""))
            else
                nm = ""
            end
            if firstName == nil and nm ~= "" then
                firstName = nm
            end
            if nm ~= "" and allow[nm] then
                local okA = pcall(function() Player:AgreeJoinTeam(i) end)
                if okA then
                    return "OK|" .. nm
                else
                    return "LOI|AgreeJoinTeam"
                end
            end
        end

        return "BO_QUA|nguoi la:" .. (firstName or "?")
    end)
    local kq = ok and tostring(res or "") or ("LOI|" .. SafeStr(res))
    __KL3D_OUT = kq
    return kq
end

local function IsTeamLeaderLocal()
    if Player and type(Player.IsLeader) == "function" then
        local ok, v = pcall(function() return Player:IsLeader() end)
        if ok then return (v == true or v == 1) end
    end
    if DataPool and type(DataPool.IsTeamLeader) == "function" then
        local ok, v = pcall(function() return DataPool:IsTeamLeader() end)
        if ok then return (v == true or v == 1) end
    end
    return false
end

function KL3DUI.RunTeamHelper(minLvOn, minLv, autoAccept, acceptCsv, autoAllow, allowCsv, banCsv, inviteSamePcOn, samePcCsv, nowMs)
    if not Player or not DataPool or KL3DUI.IsDead() then return end
    nowMs = tonumber(nowMs) or 0
    if not Ready("team_help", nowMs, 2500) then return end
    Mark("team_help", nowMs)
    minLv = tonumber(minLv) or 0
    local banTok = CsvTokens(banCsv)
    local accTok = CsvTokens(acceptCsv)
    local alwTok = CsvTokens(allowCsv)

    -- 1. Tự đồng ý / từ chối lời mời tổ đội
    if autoAccept and type(DataPool.GetInviteTeamCount) == "function" then
        local okC, cnt = pcall(function() return tonumber(DataPool:GetInviteTeamCount()) or 0 end)
        if okC and cnt > 0 then
            local nm, lv = "", 0
            pcall(function()
                if type(DataPool.GetInviteTeamMemberInfo) == "function" then
                    local a, b, c, d = DataPool:GetInviteTeamMemberInfo(0, 0)
                    nm = tostring(a or "")
                    lv = tonumber(c) or tonumber(b) or tonumber(d) or 0
                end
            end)
            local lnm = GL(nm)
            local banned = (table.getn(banTok) > 0 and lnm ~= "" and MatchAny(lnm, banTok))
            local passName = (table.getn(accTok) == 0) or (lnm ~= "" and MatchAny(lnm, accTok))
            local passLv = (not minLvOn) or (lv == 0) or (lv >= minLv)
            if banned or not passLv then
                if type(Player.RejectJoinTeam) == "function" then pcall(function() Player:RejectJoinTeam(0) end) end
            elseif passName then
                if type(Player.AgreeJoinTeam) == "function" then pcall(function() Player:AgreeJoinTeam(0) end) end
            end
        end
    end

    -- 2. Tự cho vào tổ đội (duyệt đơn xin vào khi là đội trưởng)
    if autoAllow and IsTeamLeaderLocal() then
        if type(DataPool.GetApplyMemberCount) == "function" then
            local okA, acnt = pcall(function() return tonumber(DataPool:GetApplyMemberCount()) or 0 end)
            if okA and acnt > 0 then
                local nm, lv = "", 0
                pcall(function()
                    if type(DataPool.GetApplyMemberInfo) == "function" then
                        local a, b, c, d = DataPool:GetApplyMemberInfo(0)
                        nm = tostring(a or "")
                        lv = tonumber(c) or tonumber(b) or tonumber(d) or 0
                    end
                end)
                local lnm = GL(nm)
                local banned = (table.getn(banTok) > 0 and lnm ~= "" and MatchAny(lnm, banTok))
                local passName = (table.getn(alwTok) == 0) or (lnm ~= "" and MatchAny(lnm, alwTok))
                local passLv = (not minLvOn) or (lv == 0) or (lv >= minLv)
                if banned or not passLv then
                    if type(Player.SendRejectJoinTeam_Apply) == "function" then pcall(function() Player:SendRejectJoinTeam_Apply(0) end) end
                elseif passName then
                    if type(Player.SendAgreeJoinTeam_Apply) == "function" then pcall(function() Player:SendAgreeJoinTeam_Apply(0) end) end
                end
            end
        end
    end

    -- 3. Tự lập đội & mời các acc cùng máy (mỗi 15 giây)
    if inviteSamePcOn and samePcCsv and samePcCsv ~= "" and Ready("team_inv", nowMs, 15000) then
        Mark("team_inv", nowMs)
        local tcnt = 0
        pcall(function()
            if type(DataPool.GetTeamMemberCount) == "function" then tcnt = tonumber(DataPool:GetTeamMemberCount()) or 0 end
        end)
        if tcnt == 0 and type(Player.CreateTeamSelf) == "function" then
            pcall(function() Player:CreateTeamSelf() end)
        end
        local canInv = (tcnt == 0) or IsTeamLeaderLocal()
        if canInv and KL3DUI.InviteToTeam ~= nil then
            local inTeam = {}
            for idx = 0, tcnt - 1 do
                local m = GL(TeamMemberName(idx))
                if m ~= "" then inTeam[m] = true end
            end
            local s = tostring(samePcCsv or "") .. ","
            local p = 1
            while true do
                local i = string.find(s, ",", p, true)
                if not i then break end
                local rawName = Trim(string.sub(s, p, i - 1))
                p = i + 1
                if rawName ~= "" and not inTeam[GL(rawName)] then
                    KL3DUI.InviteToTeam(rawName)
                end
            end
        end
    end
end

-- ---------------------------------------------------------------------------
-- Dùng vật phẩm theo tên (cho tính năng "Dùng item theo thời gian" ở tab Vật phẩm)
-- ---------------------------------------------------------------------------
function KL3DUI.UseItemByName(itemName)
    if KL3DUI.IsDead() then __KL3D_OUT = "DEAD" return "DEAD" end
    local want = GL(tostring(itemName or ""))
    if want == "" then __KL3D_OUT = "EMPTY" return "EMPTY" end
    if KL3DUI.ItemWindowOpen() then __KL3D_OUT = "SHOP_OPEN" return "SHOP_OPEN" end
    local mx = BagMax()
    for slot = 0, mx - 1 do
        local act = BagAction(slot)
        if act and ActionId(act) > 0 then
            local nm = ""
            pcall(function() if type(act.GetName) == "function" then nm = tostring(act:GetName() or "") end end)
            if nm ~= "" and string.find(GL(nm), want, 1, true) then
                local ok = KL3DUI.ActivateBagItem(act, slot)
                __KL3D_OUT = ok and "OK" or "FAIL"
                return __KL3D_OUT
            end
        end
    end
    __KL3D_OUT = "NO_ITEM"
    return "NO_ITEM"
end

-- ---------------------------------------------------------------------------
-- Tự cộng điểm tiềm năng nhân vật (Player:SendAskManualAttr - đã xác minh trong KL3DClient.exe)
-- statIdx: 1=Cường lực, 2=Nội lực, 3=Thể lực, 4=Trí lực, 5=Thân pháp
-- ---------------------------------------------------------------------------
function KL3DUI.AutoAddStats(statIdx, nowMs)
    if not Player or KL3DUI.IsDead() then return end
    nowMs = tonumber(nowMs) or 0
    if not Ready("addstat", nowMs, 10000) then return end
    statIdx = tonumber(statIdx) or 3
    local pt = 0
    pcall(function() pt = tonumber(Player:GetData("POINT_REMAIN")) or 0 end)
    if pt <= 0 then return end
    Mark("addstat", nowMs)
    local a, b, c, d, e = 0, 0, 0, 0, 0
    if statIdx == 1 then a = pt
    elseif statIdx == 2 then b = pt
    elseif statIdx == 3 then c = pt
    elseif statIdx == 4 then d = pt
    elseif statIdx == 5 then e = pt
    else c = pt end
    if type(Player.SendAskManualAttr) == "function" then
        pcall(function() Player:SendAskManualAttr(a, b, c, d, e) end)
        __KL3D_OUT = "OK:" .. tostring(pt)
    end
end

-- ---------------------------------------------------------------------------
-- Tự sửa toàn bộ trang bị khi mở cửa hàng NPC (NpcShop:RepairAll - đã xác minh trong KL3DClient.exe)
-- ---------------------------------------------------------------------------
function KL3DUI.MinEquipDur()
    if type(EnumAction) ~= "function" then return -1 end
    local minPct = nil
    for i = 0, 20 do
        local ok, act = pcall(EnumAction, i, "equip")
        if ok and act ~= nil and ActionId(act) > 0 and type(act.GetEquipDur) == "function" then
            local okD, v = pcall(function() return act:GetEquipDur() end)
            v = okD and tonumber(v) or nil
            if v ~= nil and v >= 0 then
                local pct = nil
                if v <= 1 then pct = v * 100
                elseif v <= 100 then pct = v end
                if pct ~= nil and (minPct == nil or pct < minPct) then
                    minPct = pct
                end
            end
        end
    end
    return minPct ~= nil and minPct or -1
end

function KL3DUI.RepairAllNow()
    if NpcShop and type(NpcShop.RepairAll) == "function" then
        local ok = pcall(function() NpcShop:RepairAll() end)
        if ok then return true end
    end
    local f = KL3DUI.Fn("RepairAll")
    if f then
        local ok = pcall(f)
        if ok then return true end
    end
    return false
end

function KL3DUI.AutoRepairAll(nowMs)
    if KL3DUI.IsDead() then return end
    nowMs = tonumber(nowMs) or 0
    if not Ready("repair", nowMs, 8000) then return end
    if not KL3DUI.NpcShopOpen() then return end
    Mark("repair", nowMs)
    if KL3DUI.RepairAllNow() then
        __KL3D_OUT = "OK"
    end
end

function KL3DUI.NpcGanNhat()
    if not KL3DUI.NpcShopOpen() then
        __KL3D_OUT = "CHUA_MO_SHOP"
        return __KL3D_OUT
    end
    local px, py = KL3DUI.GetPos()
    local sc = KL3DUI.GetScene()
    local best, bestD = nil, 8.001
    for _, n in ipairs(KL3DUI.ListNpcs()) do
        if n.name and Trim(n.name) ~= "" then
            local d = Dist(px, py, n.x, n.y)
            if d < bestD then
                bestD = d
                best = n
            end
        end
    end
    if not best then
        __KL3D_OUT = "KHONG_THAY"
        return __KL3D_OUT
    end
    local rx = math.floor((tonumber(best.x) or 0) + 0.5)
    local ry = math.floor((tonumber(best.y) or 0) + 0.5)
    __KL3D_OUT = "OK|" .. SafeStr(best.name) .. "|" .. tostring(rx) .. "|" .. tostring(ry) .. "|" .. tostring(sc)
    return __KL3D_OUT
end

-- ---------------------------------------------------------------------------
-- Xuất các hàm túi đồ cho module (Thương nhân...)
-- ---------------------------------------------------------------------------
KL3DUI.BagMax = BagMax
KL3DUI.BagAction = BagAction
KL3DUI.ActionId = ActionId
KL3DUI.BagItemName = BagItemName
KL3DUI.BagItemDefId = BagItemDefId
KL3DUI.ItemNum = ItemNum
KL3DUI.CallAll = CallAll

-- Bấm một ActionItem bất kỳ (vật phẩm trong cửa hàng NPC...) qua nút gắn tạm.
-- how = "Sub" (chuột phải) hoặc "Do" (chuột trái)
function KL3DUI.ClickAction(act, how)
    local id = ActionId(act)
    if id <= 0 then return false end
    return U03.BorrowClickItem(id, how ~= "Do")
end

-- ---------------------------------------------------------------------------
-- NPC dùng chung (Trồng trọt, Thương nhân): tìm NPC trong danh sách đối tượng của game và mở hội thoại
-- bằng hàm của chính game, gọi qua Core.dll (KL3D_FindNpc / KL3D_TalkNpc). Chọn dòng bằng
-- QuestFrameOptionClicked(dòng, script, lựa chọn): hàm của game bắt buộc đủ 3 số.
-- ---------------------------------------------------------------------------
local function SplitPipe(s)
    local out = {}
    for tok in string.gfind(s or "", "([^|]+)") do table.insert(out, tok) end
    return out
end

-- Nói chuyện với NPC bằng hàm của game Player:TalkToNpc(mã NPC phía client) - đúng đường của cú bấm chuột:
-- game tự chọn NPC làm mục tiêu, tự chạy tới gần rồi gửi lệnh mở hội thoại với mã server đúng.
-- (KL3D_TalkNpc của Core gửi mã phía client nên server không trả lời - không dùng nữa.)
local function GameTalkReady()
    return Player ~= nil and Player.TalkToNpc ~= nil
end

function KL3DUI.NpcApiReady()
    return type(KL3D_FindNpc) == "function" and GameTalkReady()
end

--- NPC tên `name` (VISCII, rỗng = mọi tên) gần (x, y) nhất trong bán kính r. Trả { sid, x, y, name } hoặc nil.
function KL3DUI.NpcFind(name, x, y, r)
    if type(KL3D_FindNpc) ~= "function" then return nil end
    -- 06/12 23:26 log: toạ độ NPC của Core ĐÃ là toạ độ game hiện (Trịnh Vô Danh = 100,55) => không đổi hệ số.
    local ok, res = pcall(KL3D_FindNpc, name or "", tostring(x or 0), tostring(y or 0), tostring(r or 4))
    local f = SplitPipe(ok and res and tostring(res) or "")
    if table.getn(f) < 3 then return nil end
    return { sid = tonumber(f[1]) or -1, x = tonumber(f[2]) or x, y = tonumber(f[3]) or y, name = f[4] or "" }
end

function KL3DUI.NpcDialogCount()
    local n = 0
    local f = KL3DUI.Fn("GetNPCEventList_Num")
    if f then pcall(function() n = tonumber(f()) or 0 end) end
    return n
end

--- Mở hội thoại NPC (đứng cạnh NPC). Trả true nếu hội thoại đang mở; false + lý do nếu chưa
--- ("CORE_CU", "KHONG_THAY_NPC", "CHO", "FAR", "OK" = vừa gửi lệnh, chờ server mở hộp...).
function KL3DUI.NpcTalk(npc, nowMs, key)
    if KL3DUI.NpcDialogOpen() then return true end
    if not GameTalkReady() then return false, "CORE_CU" end
    if not npc or not npc.sid or npc.sid < 0 then return false, "KHONG_THAY_NPC" end
    key = "npc_talk_" .. tostring(key or "")
    if not Ready(key, nowMs, 2500) then return false, "CHO" end
    Mark(key, nowMs)
    local ok, r = pcall(function() return Player:TalkToNpc(npc.sid) end)
    if not ok then return false, "ERR" end
    return false, r and "OK" or "TU_CHOI"
end

--- Các dòng trong hội thoại NPC đang mở: { i (0..n-1), kind, script, opt, text }
function KL3DUI.NpcOptions()
    local out = {}
    local n = KL3DUI.NpcDialogCount()
    local item = KL3DUI.Fn("GetNPCEventList_Item")
    if n <= 0 or not item then return out end
    for i = 0, n - 1 do
        local r = { pcall(item, i) }
        if r[1] then
            local text = ""
            for j = 2, table.getn(r) do
                if type(r[j]) == "string" and string.len(r[j]) > string.len(text) then text = r[j] end
            end
            -- t = loại dòng dạng số (cột 3, VD "id|6|714021|254" => 6; iAuto Class519.Int32_3) - Q bang bấm theo loại 1/2/3/10
            table.insert(out, { i = i, kind = tostring(r[2] or ""), t = tonumber(r[3]) or -1, script = tonumber(r[4]) or 0, opt = tonumber(r[5]) or 0, text = text })
        end
    end
    return out
end

--- Bấm dòng hội thoại: luôn đủ 3 tham số số (dòng, script, lựa chọn).
function KL3DUI.NpcClick(i, script, opt)
    local f = _G["QuestFrameOptionClicked"]
    if type(f) ~= "function" then return false end
    local ok = pcall(f, tonumber(i) or 0, tonumber(script) or 0, tonumber(opt) or 0)
    return ok
end

--- Đóng hộp hội thoại NPC: chính hàm Quest_Close của game (this:Hide() trên Quest_Env).
--- (CloseMissionFrame toàn cục không tồn tại; DataPool:CloseMissionFrame không đóng hộp.)
function KL3DUI.NpcClose()
    local env = _G["Quest_Env"]
    if type(env) == "table" and env.this then
        local ok = pcall(function() env.this:Hide() end)
        if ok then return true end
    end
    local f = _G["CloseMissionFrame"]
    if type(f) == "function" then pcall(f) return true end
    return false
end

--- Đóng cửa hàng NPC / Hiệu buôn an toàn bằng this:Hide() trên khung UI (KHÔNG gọi CloseShop vì ném C++ SEH 0xE06D7363!).
function KL3DUI.ShopClose()
    local closed = false
    for _, nm in ipairs({ "Shop_Env", "NpcShop_Env", "CityShop_Env" }) do
        local env = _G[nm]
        if type(env) == "table" and env.this then
            local ok = pcall(function() env.this:Hide() end)
            if ok then closed = true end
        end
    end
    return closed
end

--- Khung (Env) của game có đang hiện không: nil nếu không đọc được.
local function EnvVisible(envName)
    local env = _G[envName]
    if type(env) ~= "table" or not env.this then return nil end
    local ok, v = pcall(function() return env.this:IsVisible() end)
    if not ok then return nil end
    return v and true or false
end
KL3DUI.EnvVisible = EnvVisible

--- Hộp hội thoại NPC đang hiện? (GetNPCEventList_Num vẫn giữ số cũ sau khi hộp đã đóng nên phải xem khung.)
function KL3DUI.NpcDialogOpen()
    if KL3DUI.NpcDialogCount() <= 0 then return false end
    local v = EnvVisible("Quest_Env")
    if v == nil then return true end
    return v
end

--- Bảng "Vật phẩm" (nhặt bọc) đang mở?
function KL3DUI.LootOpen()
    return EnvVisible("LootPacket_Env") == true
end

--- "Nhặt hết" bằng chính hàm của game: PlayerPackage:PickAllItem() (không tham số).
--- (Hàm toàn cục PickAllItem không tồn tại trong bản game này.)
function KL3DUI.PickAll()
    local pp = _G["PlayerPackage"]
    if pp and pp.PickAllItem then
        local ok = pcall(function() pp:PickAllItem() end)
        if ok then return true end
    end
    if type(_G["PickAllItem"]) == "function" then return (pcall(_G["PickAllItem"])) end
    return false
end

-- ---------------------------------------------------------------------------
-- Thú cưỡi (04/12). Kiếm Long: kỹ năng "Triệu Hồi Thú Cưỡi" (DefineID 21, cùng mã lệnh 21 GAutoFree dùng
-- để lên/xuống ngựa). Dùng qua chính nút của cửa sổ Kỹ năng chung: CommonSkill_SkillN:DoAction() - giống
-- người chơi bấm. Bấm khi đang cưỡi = xuống ngựa (tức thì). Gọi ngựa niệm ~2,5 s (trạng thái 5), bị
-- lệnh chạy cắt ngang thì hỏng. Đang cưỡi: GetMountID() >= 0 (đứng đất: -1), tốc độ 4 -> 6.8.
-- ---------------------------------------------------------------------------
function KL3DUI.IsMounted()
    local m = -1
    pcall(function() m = tonumber(GetMountID()) or -1 end)
    return m >= 0
end

local function MountActionId()
    local aid = -1
    pcall(function()
        local n = GetActionNum("skill") or 0
        local k = 0
        while k < n do
            local a = EnumAction(k, "skill")
            if a and a:GetDefineID() == 21 then aid = a:GetID() break end
            k = k + 1
        end
    end)
    return aid
end

function KL3DUI.MountButton()
    local aid = MountActionId()
    if aid < 0 then return nil, "CHUA_CO_KY_NANG" end
    local env = _G["CommonSkill_Env"]
    if type(env) ~= "table" then return nil, "KHONG_CO_KHUNG" end
    local seen = {}
    for i = 1, 60 do   -- 06/12: ZzHàNhizZ "KHONG_THAY_NUT" khi chỉ xét 20 ô
        local w = env["CommonSkill_Skill" .. i]
        local id = -1
        if w then pcall(function() id = w:GetActionItem() end) end
        if id == aid then return w, "OK" end
        if w then table.insert(seen, tostring(id)) end
    end
    -- Bảng kỹ năng chưa mở lần nào thì ô chưa gắn kỹ năng: ghi id để chẩn đoán (aid = id kỹ năng thú cưỡi)
    return nil, "KHONG_THAY_NUT aid=" .. tostring(aid) .. " o=" .. table.concat(seen, ",")
end

--- Bấm kỹ năng thú cưỡi (lên nếu đang đi bộ, xuống nếu đang cưỡi).
function KL3DUI.ToggleMount()
    local w, why = KL3DUI.MountButton()
    if not w and string.sub(tostring(why), 1, 14) == "KHONG_THAY_NUT" then
        -- ITEM-03: không mượn ô Tay nải, chỉ dùng nút chiêu/MainMenuBar qua CastSkillViaButton
        local aid = MountActionId()
        if aid >= 0 then
            local ok, via = U03.CastSkillViaButton(aid, false)
            if ok then return true, (via == "nut:DoAction") and "OK" or "OK_GAN_TAM" end
        end
        return false, tostring(why) .. "/GAN_TAM_LOI"
    end
    if not w then return false, why end
    local ok = pcall(function() w:DoAction() end)
    if ok then return true, "OK" end
    return false, "ERR"
end

--- Kỹ năng chung "Sơ Cấp Ẩn Độn" (DefineID 248): tức thì 0s, ẩn thân 5s, hồi 30s, tốn 50 Khí.
--- Dùng để thoát mục tiêu quái khi gọi thú cưỡi bị đánh cắt ngang trên map cấp cao.
function KL3DUI.CastAnDon()
    if Player and type(Player.GetData) == "function" then
        local okMp, mp = pcall(function() return tonumber(Player:GetData("MP")) end)
        if okMp and mp and mp < 50 then return false, "HET_KHI" end
    end
    local aid = -1
    local cd = 0
    pcall(function()
        local n = GetActionNum("skill") or 0
        local k = 0
        while k < n do
            local a = EnumAction(k, "skill")
            if a and a:GetDefineID() == 248 then
                aid = a:GetID()
                if a.GetCoolDown then
                    local okC, c = pcall(function() return tonumber(a:GetCoolDown()) end)
                    if okC and c and c > 0 then cd = c end
                end
                break
            end
            k = k + 1
        end
    end)
    if aid < 0 then return false, "CHUA_HOC" end
    if cd > 0 then return false, "DANG_HOI" end
    local env = _G["CommonSkill_Env"]
    if type(env) == "table" then
        for i = 1, 60 do
            local w = env["CommonSkill_Skill" .. i]
            local id = -1
            if w then pcall(function() id = w:GetActionItem() end) end
            if id == aid then
                local ok = pcall(function() w:DoAction() end)
                if ok then return true, "OK" end
            end
        end
    end
    local okCast, viaCast = U03.CastSkillViaButton(aid, false)
    if okCast then return true, (viaCast == "nut:DoAction") and "OK" or "OK_GAN_TAM" end
    return false, "KHONG_BAM_DUOC"
end

--- MENU-01 (46k): Lên (want=1) / Xuống (want=0) ngựa từ menu chuột phải.
function KL3DUI.MenuMount(want)
    if KL3DUI.IsDead() then __KL3D_OUT = "BO_QUA|dang chet" return end
    local m = KL3DUI.IsMounted()
    if want == 1 and m then __KL3D_OUT = "BO_QUA|da cuoi" return end
    if want == 0 and not m then __KL3D_OUT = "BO_QUA|dang di bo" return end
    local ok, why = KL3DUI.ToggleMount()
    if ok then __KL3D_OUT = "OK|" .. tostring(why) return end
    if want == 0 and GAutoAdapter and GAutoAdapter.DispelRide then
        __KL3D_OUT = "OK|" .. tostring(GAutoAdapter.DispelRide()) return
    end
    __KL3D_OUT = "LOI|" .. tostring(why)
end

-- ---------------------------------------------------------------------------
-- Mục 3C (09/12): Hàm dùng chung lọc pet an toàn + tìm quái + bọc 5 gói native Core.dll.
-- QUAN TRỌNG: luôn giới hạn theo Pet:GetPet_Count() và dùng Pet:GetPetList_Appoint(i),
-- KHÔNG BAO GIỜ gọi Pet:GetName(i) quá chỉ số (gây SEH -> rò nCcalls -> crash game).
-- ---------------------------------------------------------------------------
function KL3DUI.MyPetNames()
    local skip = {}
    local cnt = PetCount()
    if cnt > 10 then cnt = 10 end
    for i = 0, cnt - 1 do
        pcall(function()
            local nm = nil
            if Pet and type(Pet.GetPetList_Appoint) == "function" then
                nm = Pet:GetPetList_Appoint(i)
            elseif type(GetPetList_Appoint) == "function" then
                nm = GetPetList_Appoint(i)
            end
            if nm and nm ~= "" then skip[tostring(nm)] = true end
        end)
    end
    return skip
end

function KL3DUI.ListNpcs()
    local out = {}
    if type(KL3D_ListNpcs) ~= "function" then return out end
    local ok, raw = pcall(KL3D_ListNpcs)
    if not ok or type(raw) ~= "string" or raw == "" then return out end
    local pos, n = 1, string.len(raw)
    while pos <= n do
        local sep = string.find(raw, ";", pos, true)
        local seg = sep and string.sub(raw, pos, sep - 1) or string.sub(raw, pos)
        pos = sep and (sep + 1) or (n + 1)
        local _, _, sid, sx, sy, nm = string.find(seg, "^(%-?%d+),([%-%d%.]+),([%-%d%.]+),(.*)$")
        if sid then
            table.insert(out, { sid = tonumber(sid), x = tonumber(sx) or 0, y = tonumber(sy) or 0, name = nm or "" })
        end
    end
    return out
end

--- Tìm đối tượng CObject_PlayerNPC gần (x, y) nhất trong bán kính r, bỏ pet của mình và danh sách tên extraSkip (UTF-8).
function KL3DUI.FindNearestMob(x, y, r, extraSkip)
    local skip = KL3DUI.MyPetNames()
    for _, s in ipairs(extraSkip or {}) do skip[ToGame(s)] = true end
    local best, bd = nil, (tonumber(r) or 15) + 0.001
    for _, n in ipairs(KL3DUI.ListNpcs()) do
        if not skip[n.name] then
            local d = KL3DUI.Dist(x, y, n.x, n.y)
            if d < bd then bd = d best = n end
        end
    end
    return best
end

local function IsCoreOk(ok, res)
    return ok and type(res) == "string" and string.sub(res, 1, 2) == "OK"
end

function KL3DUI.MissionAbandon(scriptId)
    if type(KL3D_MissionAbandon) ~= "function" or not scriptId or tonumber(scriptId) == nil then
        return false, "NO_CORE", ""
    end
    local ok, res, st = pcall(KL3D_MissionAbandon, tostring(scriptId))
    return IsCoreOk(ok, res), tostring(res or ""), tostring(st or "")
end

function KL3DUI.DlgOptionInfo(npcCid, script, opt)
    if type(KL3D_DlgOptionInfo) ~= "function" then return nil, "NO_CORE" end
    if not KL3DUI.NpcDialogOpen() then return nil, "NO_DLG" end
    if npcCid == nil or script == nil or opt == nil then return nil, "BADARG" end
    local ok, res = pcall(KL3D_DlgOptionInfo, tostring(npcCid), tostring(script), tostring(opt))
    if not ok then return nil, "ERR" end
    if type(res) == "string" then
        local _, _, _, hidStr = string.find(res, "^OK|(%-?%d+)|(%-?%d+)$")
        if hidStr then
            local h = tonumber(hidStr)
            if h ~= nil then return h end
        end
        if res ~= "" then return nil, res end
    end
    return nil, "ERR"
end

function KL3DUI.EventSend(npcCid, script, opt, hidden)
    if type(KL3D_EventSend) ~= "function" then return false, "NO_CORE", "" end
    if hidden == nil then return false, "NO_HIDDEN", "" end
    local ok, res, st = pcall(KL3D_EventSend, tostring(npcCid or -1), tostring(script or 0),
        tostring(opt or 0), tostring(hidden))
    return IsCoreOk(ok, res), tostring(res or ""), tostring(st or "")
end

function KL3DUI.EventClick(npcCid, script, opt)
    local hidden, why = KL3DUI.DlgOptionInfo(npcCid, script, opt)
    if hidden == nil then return false, tostring(why or "NO_OPT"), "" end
    return KL3DUI.EventSend(npcCid, script, opt, hidden)
end

function KL3DUI.MissionAccept(npcCid, id1, id2)
    if type(KL3D_MissionAccept) ~= "function" then return false, "NO_CORE", "" end
    local ok, res, st = pcall(KL3D_MissionAccept, tostring(npcCid or -1), tostring(id1 or 0), tostring(id2 or 0))
    return IsCoreOk(ok, res), tostring(res or ""), tostring(st or "")
end

function KL3DUI.MissionContinue(npcCid, id1, id2)
    if type(KL3D_MissionContinue) ~= "function" then return false, "NO_CORE", "" end
    local ok, res, st = pcall(KL3D_MissionContinue, tostring(npcCid or -1), tostring(id1 or 0), tostring(id2 or 0))
    return IsCoreOk(ok, res), tostring(res or ""), tostring(st or "")
end

function KL3DUI.MissionSubmit(npcCid, id1, id2, radio)
    if type(KL3D_MissionSubmit) ~= "function" then return false, "NO_CORE", "" end
    local ok, res, st = pcall(KL3D_MissionSubmit, tostring(npcCid or -1), tostring(id1 or 0), tostring(id2 or 0),
        radio ~= nil and tostring(radio) or "-1")
    return IsCoreOk(ok, res), tostring(res or ""), tostring(st or "")
end

-- ---------------------------------------------------------------------------
-- Tự mua HP / MP / Thức ăn pet từ Shop Điểm Tặng -> Tiệm Tạp Hóa (09/12, Sandy):
--   * HP         : "Kim Đan Hồ Lô" (5 Điểm Tặng)
--   * MP         : "Ngọc Dịch Bảo Bình" (5 Điểm Tặng)
--   * Thức ăn pet: "Trân Thú Tư Bổ Đan" (3 Điểm Tặng)
-- Luôn so đúng TÊN món trong EnumAction(i, "boothitem"), ưu tiên mua bằng gói CGShopBuy (KL3D_ShopBuy),
-- dự phòng ClickAction + xác nhận. Không mua khi đang chết, túi đầy hoặc đang mở hội thoại NPC.
-- ---------------------------------------------------------------------------
KL3DUI._zdBuy = KL3DUI._zdBuy or { cooldownUntil = 0, noPointAt = -999999, tries = 0, diagDone = false }

local function CountBagByKeys(keysUtf8)
    local gk = KL3DUI.K(keysUtf8)
    local total = 0
    local mx = BagMax()
    for i = 0, mx - 1 do
        local act = BagAction(i)
        if act and ActionId(act) > 0 then
            local nm = GL(BagItemName(act, i))
            if nm ~= "" and MatchAny(nm, gk) then
                local cnt = KL3DUI.ItemNum(act)
                total = total + ((cnt > 0) and cnt or 1)
            end
        end
    end
    return total
end

local function GetZengDian()
    local zd = -1
    if Player and type(Player.GetData) == "function" then
        pcall(function() zd = tonumber(Player:GetData("ZENGDIAN")) or -1 end)
    end
    return zd
end

local function HideYuanbaoShop()
    local env = _G["YuanbaoShop_Env"]
    if type(env) == "table" and env.this then
        pcall(function() env.this:Hide() end)
    end
end

local function OpenZengDianTapHoa()
    -- 1. Mở khung Tiệm Thương Phẩm nếu chưa mở
    if EnvVisible("YuanbaoShop_Env") ~= true then
        if type(_G["MiniMap_YuanBaoFunc"]) == "function" then pcall(_G["MiniMap_YuanBaoFunc"])
        elseif type(_G["YuanbaoShop_Open"]) == "function" then pcall(_G["YuanbaoShop_Open"])
        elseif type(_G["PushEvent"]) == "function" then pcall(_G["PushEvent"], "TOGGLE_YUANBAOSHOP", 1) end
        return false
    end
    -- 2. Chuyển sang tab "Shop Điểm Tặng" -> "Tiệm Tạp Hóa"
    if type(_G["YuanbaoShop_ChangeTabIndex"]) == "function" then
        -- thử các hàm đổi tab chuẩn của YuanbaoShop (tab Điểm Tặng thường là 8 hoặc 9)
        if type(_G["YuanbaoShop_ZengDian_Click"]) == "function" then
            pcall(_G["YuanbaoShop_ZengDian_Click"])
        else
            pcall(_G["YuanbaoShop_ChangeTabIndex"], 8)
        end
    end
    if type(_G["YuanbaoShop_UpdateShop"]) == "function" then
        pcall(_G["YuanbaoShop_UpdateShop"], 1)
    elseif type(_G["YuanbaoShop_ShopButton_Clicked"]) == "function" then
        pcall(_G["YuanbaoShop_ShopButton_Clicked"], 1)
    end
    return true
end

function KL3DUI.AutoBuyZengDian(hpMin, mpMin, buyPetFood, nowMs)
    nowMs = tonumber(nowMs) or 0
    local st = KL3DUI._zdBuy
    if nowMs < (st.cooldownUntil or 0) then __KL3D_OUT = "WAIT" return __KL3D_OUT end
    if KL3DUI.IsDead() or KL3DUI.NpcDialogOpen() then __KL3D_OUT = "BUSY" return __KL3D_OUT end
    local used, maxSlot = KL3DUI.BagUsage()
    if maxSlot > 0 and used >= maxSlot then __KL3D_OUT = "BUSY" return __KL3D_OUT end

    local wantName, wantKeys, needPts = nil, nil, 0
    if (tonumber(hpMin) or 0) > 0 then
        local c = CountBagByKeys({ "kim đan hồ lô", "hồi huyết", "kim sang", "hồng dược", "hoạt huyết" })
        if c < tonumber(hpMin) then
            wantName = "Kim Đan Hồ Lô"
            wantKeys = { "kim đan hồ lô" }
            needPts = 5
        end
    end
    if not wantName and (tonumber(mpMin) or 0) > 0 then
        local c = CountBagByKeys({ "ngọc dịch bảo bình", "hồi khí", "tụ khí", "lam dược", "linh đan" })
        if c < tonumber(mpMin) then
            wantName = "Ngọc Dịch Bảo Bình"
            wantKeys = { "ngọc dịch bảo bình" }
            needPts = 5
        end
    end
    if not wantName and buyPetFood then
        local c = CountBagByKeys({ "trân thú tư bổ đan", "tư bổ đan", "thức ăn", "khẩu lương", "nhục", "đan dược" })
        if c <= 0 then
            wantName = "Trân Thú Tư Bổ Đan"
            wantKeys = { "trân thú tư bổ đan", "tư bổ đan" }
            needPts = 3
        end
    end
    if not wantName then
        st.tries = 0
        __KL3D_OUT = "ENOUGH"
        return __KL3D_OUT
    end

    local zd = GetZengDian()
    if zd >= 0 and zd < needPts then
        if nowMs - (st.noPointAt or -999999) > 300000 then
            st.noPointAt = nowMs
            __KL3D_OUT = "KHONG_DU_DIEM_TANG (" .. tostring(zd) .. "/" .. tostring(needPts) .. ")"
        else
            __KL3D_OUT = "WAIT"
        end
        return __KL3D_OUT
    end

    -- Quét món đang hiện trong boothitem xem đã thấy đúng món chưa
    local gk = KL3DUI.K(wantKeys)
    local foundIdx, foundAct = nil, nil
    if EnvVisible("YuanbaoShop_Env") == true then
        for i = 0, 29 do
            local ok, act = pcall(EnumAction, i, "boothitem")
            if not ok or act == nil then break end
            if ActionId(act) > 0 then
                local nm = ""
                pcall(function() if act.GetName then nm = tostring(act:GetName() or "") end end)
                if nm ~= "" and MatchAny(GL(nm), gk) then
                    foundIdx, foundAct = i, act
                    break
                end
            end
        end
    end

    if foundIdx == nil then
        st.tries = (st.tries or 0) + 1
        OpenZengDianTapHoa()
        if st.tries >= 4 then
            st.tries = 0
            st.cooldownUntil = nowMs + 60000
            local diag = ""
            if not st.diagDone then
                st.diagDone = true
                local fns = {}
                for k, v in pairs(_G) do
                    if type(k) == "string" and type(v) == "function" and string.find(k, "YuanbaoShop", 1, true) then
                        table.insert(fns, k)
                        if table.getn(fns) >= 12 then break end
                    end
                end
                diag = " [fns: " .. table.concat(fns, ",") .. "]"
            end
            HideYuanbaoShop()
            __KL3D_OUT = "CHUA_THAY_MON(" .. wantName .. ")" .. diag
            return __KL3D_OUT
        end
        __KL3D_OUT = "WAIT"
        return __KL3D_OUT
    end

    -- Đã thấy đúng món -> mua 1 cái bằng Core.dll CGShopBuy, dự phòng ClickAction
    st.tries = 0
    local okBuy, via = false, "UI"
    if type(KL3D_ShopBuy) == "function" then
        local okb, rb = pcall(KL3D_ShopBuy, tostring(foundIdx), "1")
        if okb and type(rb) == "string" and string.sub(rb, 1, 2) == "OK" then
            okBuy, via = true, "Core"
        end
    end
    if not okBuy and foundAct then
        okBuy = KL3DUI.ClickAction(foundAct, "Sub")
        if type(_G["OnBuyConfrimed"]) == "function" then pcall(_G["OnBuyConfrimed"]) end
        if type(_G["DoConfirm"]) == "function" then pcall(_G["DoConfirm"]) end
    end
    HideYuanbaoShop()
    st.cooldownUntil = nowMs + 12000
    __KL3D_OUT = (okBuy and "MUA_OK: " or "MUA_LOI: ") .. wantName .. " (" .. via .. ", slot=" .. tostring(foundIdx) .. ")"
    return __KL3D_OUT
end

-- ---------------------------------------------------------------------------
-- SPEC_RESET_BO_NHO_TAM (A1): Dọn bộ nhớ tạm trong Lua VM của game, giữ lượt ngày & dữ liệu học tốt.
-- ---------------------------------------------------------------------------
function KL3DUI.ResetTamThoi(why)
    local tag = tostring(why or "auto")
    pcall(function()
        if GAutoAdapter then
            if GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck() end
            GAutoAdapter._mv = { x = 0, y = 0, scene = -1, since = nil, stuckCount = 0, destKey = "", lastCmd = nil, ketLogged = nil, ketAt = nil, ketPos = nil, ketRounds = 0 }
            GAutoAdapter._trail = { pts = {}, at = 0 }
            GAutoAdapter._unstick = nil
            GAutoAdapter._tpCache = { scene = -1, at = -999999, list = {} }
            GAutoAdapter._gate = { at = 0, step = 0, key = "" }
            GAutoAdapter._noRideUntil = nil
            GAutoAdapter._ketMapId = nil
            GAutoAdapter._ketMapCount = 0
            if GAutoAdapter._ride then
                GAutoAdapter._ride.fails = 0
                GAutoAdapter._ride.failUntil = 0
                GAutoAdapter._ride.castWant = false
                GAutoAdapter._ride.castUntil = 0
                GAutoAdapter._ride.castAt = 0
                GAutoAdapter._ride.lastWhy = ""
            end
            if GAutoAdapter._dt then
                GAutoAdapter._dt.bad = {}
                GAutoAdapter._dt.lastSt = nil
                GAutoAdapter._dt.key = nil
                GAutoAdapter._dt.ver = (GAutoAdapter._dt.ver or 0) + 1
            end
            if GAutoAdapter._phu then
                GAutoAdapter._phu.fail = {}
            end
            GAutoAdapter._scaleLockLogged = {}
            GAutoAdapter._qb10Relearned = {}
        end
    end)
    pcall(function()
        if KL3DUI.ClearSceneScaleLearned then KL3DUI.ClearSceneScaleLearned(nil) end
        KL3DUI._posCmpLogged = {}
    end)
    pcall(function()
        if ModQBang then
            if ModQBang.ResetTam then ModQBang.ResetTam()
            elseif ModQBang.Reset then ModQBang.Reset() end
        end
    end)
    pcall(function()
        if ModKyNangSong then
            if ModKyNangSong.ResetKhoangDuoc then ModKyNangSong.ResetKhoangDuoc() end
            if ModKyNangSong.ResetTrongTrotTam then ModKyNangSong.ResetTrongTrotTam() end
        end
    end)
    pcall(function()
        if ModAcTacAcBa and GAutoAdapter and GAutoAdapter.Patrol and GAutoAdapter.Patrol.New then
            if ModAcTacAcBa.Patrol then ModAcTacAcBa.Patrol = GAutoAdapter.Patrol.New("ATAB") end
        end
    end)
    pcall(function()
        if ModThuongNhan and ModThuongNhan.ResetTam then
            ModThuongNhan.ResetTam()
        end
    end)
    pcall(function()
        if KL3DAuto and type(KL3DAuto.Seq) == "table" then
            KL3DAuto.Seq.cur = nil
            KL3DAuto.Seq._prevEnded = nil
            KL3DAuto.Seq._pbWaitLogged = nil
            KL3DAuto.Seq._hetLogged = nil
            KL3DAuto.Seq._tnWarned = nil
        end
    end)
    pcall(function()
        local msg = "Đã dọn bộ nhớ tạm (" .. tag .. ")"
        if GAutoAdapter and GAutoAdapter.Log then
            GAutoAdapter.Log(KL3DUI.ToGame(msg))
        end
    end)
    __KL3D_OUT = "OK"
    return __KL3D_OUT
end

-- ---------------------------------------------------------------------------
-- SPEC_AN_GAME_Q_BANG (C2): Đo đồng hồ game + vị trí + act khi cửa sổ game đang ẩn.
-- Trả về: "<gameTickMs>|<x>|<y>|<act>"
-- ---------------------------------------------------------------------------
function KL3DUI.HiddenSleepProbe()
    local tickMs = -1
    if type(GetTickCount) == "function" then
        pcall(function() tickMs = math.floor(tonumber(GetTickCount()) or -1) end)
    end
    if tickMs < 0 and os and type(os.clock) == "function" then
        pcall(function() tickMs = math.floor((tonumber(os.clock()) or 0) * 1000) end)
    end
    if tickMs < 0 and os and type(os.time) == "function" then
        pcall(function() tickMs = math.floor((tonumber(os.time()) or 0) * 1000) end)
    end
    local px, py = 0, 0
    pcall(function()
        px, py = KL3DUI.GetPos()
    end)
    local act = -1
    if type(KL3D_ActionState) == "function" then
        pcall(function() act = tonumber(KL3D_ActionState()) or -1 end)
    end
    __KL3D_OUT = string.format("%d|%.2f|%.2f|%d", tickMs, tonumber(px) or 0, tonumber(py) or 0, act)
    return __KL3D_OUT
end

-- ---------------------------------------------------------------------------
-- SPEC_TN_MO_LAI_SHOP_KHI_DOI_NOI_DUNG (T3): Bọc nhẹ hàm thông báo hệ thống để bắt câu "thay đổi".
-- ---------------------------------------------------------------------------
KL3DUI._lastSysMsg = KL3DUI._lastSysMsg or { text = "", at = 0 }
KL3DUI._sysMsgs = KL3DUI._sysMsgs or {}
KL3DUI._sysMsgSeq = KL3DUI._sysMsgSeq or 0
KL3DUI._sysMsgHooked = KL3DUI._sysMsgHooked or {}
function KL3DUI.HookSysMsg()
    local names = { "PushDebugMessage", "ShowSystemInfo", "ShowSystemTipInfo" }
    for _, fnName in ipairs(names) do
        local orig = _G[fnName]
        if type(orig) == "function" and not KL3DUI._sysMsgHooked[fnName] then
            KL3DUI._sysMsgHooked[fnName] = true
            _G[fnName] = function(a1, a2, a3, a4)
                if type(a1) == "string" and a1 ~= "" then
                    local tNow = 0
                    if os and type(os.time) == "function" then pcall(function() tNow = os.time() end) end
                    KL3DUI._sysMsgSeq = (KL3DUI._sysMsgSeq or 0) + 1
                    local rec = { seq = KL3DUI._sysMsgSeq, text = a1, at = tNow }
                    KL3DUI._lastSysMsg = rec
                    KL3DUI._sysMsgs = KL3DUI._sysMsgs or {}
                    table.insert(KL3DUI._sysMsgs, rec)
                    while table.getn(KL3DUI._sysMsgs) > 30 do
                        table.remove(KL3DUI._sysMsgs, 1)
                    end
                end
                return orig(a1, a2, a3, a4)
            end
        end
    end
end
pcall(KL3DUI.HookSysMsg)

function KL3DUI.HasRecentSysMsg(keyUtf8, maxSec)
    local m = KL3DUI._lastSysMsg
    if not m or not m.text or m.text == "" then return false end
    local tNow = 0
    if os and type(os.time) == "function" then pcall(function() tNow = os.time() end) end
    if tNow > 0 and m.at > 0 and (tNow - m.at) > (tonumber(maxSec) or 5) then return false end
    local k = GL(ToGame(keyUtf8 or ""))
    if k == "" then return false end
    return string.find(GL(m.text), k, 1, true) ~= nil
end

-- Mặc thử Thời Trang 3D trên khung Shop_Fitting của game (raceId: 0=Nữ, 1=Nam, -1=nhân vật hiện tại)
-- FIT-06 + FIT-07 + FIT-08 (29/12):
--   1) Gọi Core lần 1 trước; khác "OK" thì trả lỗi ngay, không Show khung (tránh mở khung trống/đen), không đụng Display_Dress hay nhân vật ngoài.
--   2) OK rồi mới đọc IsVisible, Show() khung (nếu có), gắn Shop_Fitting_FakeObject 1 lần, gọi Core lần 2. Thiếu khung/FakeObject vẫn mặc thử ngoài nhưng trả "NO_KHUNG".
--   3) Bỏ ẩn thời trang (Display_Dress = 0), gọi KL3D_PreviewOutfitSelf (Core tự nhớ visual cũ kể cả -1).
--   4) ClosePreviewOutfit gọi KL3D_PreviewOutfitSelfRestore nếu đang mặc ngoài; FitWatch theo dõi khung bị đóng bằng X.
KL3DUI._fitDiagLast = nil
local function FitGet(env, name)
    local v = nil
    if type(env) == "table" then pcall(function() v = env[name] end) end
    if v == nil then v = _G[name] end
    return v
end

local function FitDressGet()
    local v = nil
    if type(Get_Display_Dress) == "function" then
        pcall(function() v = Get_Display_Dress() end)
    elseif SystemSetup and type(SystemSetup.Get_Display_Dress) == "function" then
        pcall(function() v = SystemSetup:Get_Display_Dress() end)
    end
    return tonumber(v)
end

local function FitDressSet(val)
    if type(Set_Display_Dress) == "function" then
        return pcall(Set_Display_Dress, val)
    elseif SystemSetup and type(SystemSetup.Set_Display_Dress) == "function" then
        return pcall(function() SystemSetup:Set_Display_Dress(val) end)
    end
    return false
end

function KL3DUI.PreviewOutfit(itemId, raceId, visId)
    if type(KL3D_PreviewOutfit) ~= "function" then
        __KL3D_OUT = "CORE_CU"
        return __KL3D_OUT
    end
    local ok, res = pcall(KL3D_PreviewOutfit, tostring(itemId or 0), tostring(raceId or -1), tostring(visId or 0))
    res = ok and tostring(res or "ERR") or ("LUA_ERR:" .. tostring(res))
    if res ~= "OK" then
        local diag = "core=" .. res
        if diag ~= KL3DUI._fitDiagLast then
            KL3DUI._fitDiagLast = diag
            Notify(ToGame("Thử đồ 3D: " .. diag))
        end
        __KL3D_OUT = res
        return __KL3D_OUT
    end
    local diag = ""
    local env = _G["Shop_Fitting_Env"]
    local hasFrame = (type(env) == "table" and env.this ~= nil)
    if hasFrame then
        local vis = false
        pcall(function() vis = env.this:IsVisible() end)
        if not vis then
            KL3DUI._fitBound = nil
            KL3DUI._fitSeen = nil
            pcall(function() env.this:Show() end)
        end
        diag = "env=1"
    else
        diag = "env=0"
    end
    local fo = FitGet(env, "Shop_Fitting_FakeObject")
    if hasFrame and fo then
        if not KL3DUI._fitBound then
            local okF = pcall(function() fo:SetFakeObject("EquipChange_Player") end)
            KL3DUI._fitBound = okF
            KL3DUI._fitSeen = nil
            diag = diag .. (okF and " fo=gan" or " fo=LOI")
        else
            diag = diag .. " fo=1"
        end
        ok, res = pcall(KL3D_PreviewOutfit, tostring(itemId or 0), tostring(raceId or -1), tostring(visId or 0))
        res = ok and tostring(res or "ERR") or ("LUA_ERR:" .. tostring(res))
        if res ~= "OK" then
            diag = diag .. " core=" .. res
            if diag ~= KL3DUI._fitDiagLast then
                KL3DUI._fitDiagLast = diag
                Notify(ToGame("Thử đồ 3D: " .. diag))
            end
            __KL3D_OUT = res
            return __KL3D_OUT
        end
    else
        diag = diag .. (fo and " fo=bo" or " fo=0")
    end
    -- 46g: Display_Dress = 1 là ẨN thời trang của chính mình; để 0 khi mặc thử và nhớ giá trị cũ.
    local d0 = FitDressGet()
    if KL3DUI._fitDressOld == nil and d0 ~= nil then KL3DUI._fitDressOld = d0 end
    if d0 == 1 then
        local okD = FitDressSet(0)
        diag = diag .. (okD and " hienTT=1" or " hienTT=LOI")
    end
    diag = diag .. " core=" .. res
    -- Mặc thử lên nhân vật ngoài màn hình (chỉ máy mình thấy); Core tự nhớ visual cũ.
    local vNum = tonumber(visId) or 0
    if vNum > 0 and type(KL3D_PreviewOutfitSelf) == "function" then
        local okS, rS = pcall(KL3D_PreviewOutfitSelf, tostring(vNum))
        rS = okS and tostring(rS or "") or "LUA_ERR"
        local _, _, oldV = string.find(rS, "^OK:(%-?%d+)$")
        if oldV then
            KL3DUI._fitSelfOn = true
            diag = diag .. " ngoai=1"
        else
            diag = diag .. " ngoai=" .. rS
        end
    end
    if not hasFrame or not fo then res = "NO_KHUNG" end
    if diag ~= KL3DUI._fitDiagLast then
        KL3DUI._fitDiagLast = diag
        Notify(ToGame("Thử đồ 3D: " .. diag))
    end
    __KL3D_OUT = res
    return __KL3D_OUT
end

function KL3DUI.ClosePreviewOutfit()
    local env = _G["Shop_Fitting_Env"]
    pcall(function()
        local fo = FitGet(env, "Shop_Fitting_FakeObject")
        if fo then fo:SetFakeObject("") end
    end)
    pcall(function()
        local rs = FitGet(env, "RestoreShopFitting")
        if type(rs) == "function" then rs() end
    end)
    pcall(function()
        if type(env) == "table" and env.this then env.this:Hide() end
    end)
    if KL3DUI._fitSelfOn and type(KL3D_PreviewOutfitSelfRestore) == "function" then
        pcall(KL3D_PreviewOutfitSelfRestore)
    end
    KL3DUI._fitSelfOn = nil
    if KL3DUI._fitDressOld ~= nil and KL3DUI._fitDressOld ~= 0 then FitDressSet(KL3DUI._fitDressOld) end
    KL3DUI._fitDressOld = nil
    KL3DUI._fitDiagLast = nil
    KL3DUI._fitBound = nil
    KL3DUI._fitSeen = nil
    __KL3D_OUT = "OK"
    return __KL3D_OUT
end

function KL3DUI.FitWatch()
    if not KL3DUI._fitBound then
        __KL3D_OUT = "NGHI"
        return __KL3D_OUT
    end
    local env = _G["Shop_Fitting_Env"]
    local vis = true
    if type(env) == "table" and env.this ~= nil then
        local ok, v = pcall(function() return env.this:IsVisible() end)
        if ok then vis = (v == true or v == 1) end
    else
        vis = false
    end
    if vis then
        KL3DUI._fitSeen = true
        __KL3D_OUT = "DANG_THU"
        return __KL3D_OUT
    end
    if not KL3DUI._fitSeen then
        __KL3D_OUT = "DANG_THU"
        return __KL3D_OUT
    end
    KL3DUI.ClosePreviewOutfit()
    __KL3D_OUT = "DA_DONG"
    return __KL3D_OUT
end

function KL3DUI.FitVisInfo(csv)
    if type(KL3D_FitVisInfo) ~= "function" then
        __KL3D_OUT = "CORE_CU"
        return __KL3D_OUT
    end
    local ok, kq, st = pcall(KL3D_FitVisInfo, tostring(csv or ""))
    if not ok then
        __KL3D_OUT = "TAT:LUA_ERR:" .. tostring(kq)
    elseif st == "OK" then
        __KL3D_OUT = "OK:" .. tostring(kq or "")
    else
        __KL3D_OUT = "TAT:" .. tostring(st or "ERR")
    end
    return __KL3D_OUT
end

-- ---------------------------------------------------------------------------
-- [LOG CHAN DOAN - SAFE-05 buoc 1 (18/12)] Do thuong kho (chi doc + log + thu DoAction 1 mon khi Bank_Env mo).
-- Chi chay khi bam nut "Do thuong kho" tren GUI hoac goi thu cong KL3DUI.DiagBank().
-- Tat nhanh: dat KL3DUI.DIAG_BANK_ENABLED = false (bat lai: dat true).
-- ---------------------------------------------------------------------------
KL3DUI.DIAG_BANK_ENABLED = true
if KL3DUI.DIAG_BANK_SCAN_G == nil then KL3DUI.DIAG_BANK_SCAN_G = true end
KL3DUI.DIAG_BANK_EXCLUDE_DEF = KL3DUI.DIAG_BANK_EXCLUDE_DEF or {
    [40002000] = true,   -- Ngan phieu thuong nhan
    [30000000] = true,   -- Bao tang do
    [40004413] = true,   -- Tuan La Lenh (Q bang)
}
local DIAG_BANK_EXCLUDE_UTF8 = { "nhiệm vụ", "lệnh bài", "ngân phiếu", "bảo tàng đồ", "tàng bảo đồ" }
local DIAG_BANK_EXCLUDE_KEYS = K(DIAG_BANK_EXCLUDE_UTF8)
KL3DUI._diagBankPending = nil

local function DiagListFuncs(tbl)
    local fns = {}
    if type(tbl) ~= "table" then return fns end
    pcall(function()
        for k, v in pairs(tbl) do
            if type(k) == "string" and type(v) == "function" then
                table.insert(fns, k)
            end
        end
    end)
    pcall(function() table.sort(fns) end)
    return fns
end

local function DiagBagSnapshot()
    local maxSlot = BagMax()
    local used = 0
    local total = 0
    for i = 0, maxSlot - 1 do
        local act = BagAction(i)
        if act and ActionId(act) > 0 then
            used = used + 1
            local cnt = ItemNum(act)
            total = total + ((cnt and cnt > 0) and cnt or 1)
        end
    end
    return used, maxSlot, total
end

local function DiagIsSlotLocked(act, i)
    local locked = false
    if PlayerPackage and type(PlayerPackage.IsLock) == "function" then
        pcall(function()
            local v = PlayerPackage:IsLock(i)
            if v == 1 or v == true then locked = true end
        end)
    end
    if not locked and act and type(act.IsLocked) == "function" then
        pcall(function()
            local v = act:IsLocked()
            if v == 1 or v == true then locked = true end
        end)
    end
    return locked
end

local function DiagItemPrice(act, i)
    local price = -1
    if act and type(act.GetPrice) == "function" then
        pcall(function()
            local p = tonumber(act:GetPrice())
            if p and p >= 0 then price = p end
        end)
    end
    if price < 0 and PlayerPackage and type(PlayerPackage.GetItemPrice) == "function" then
        pcall(function()
            local p = tonumber(PlayerPackage:GetItemPrice(i))
            if p and p >= 0 then price = p end
        end)
    end
    return price
end

local function DiagCollectQBangWants()
    local wants = {}
    pcall(function()
        if type(ModQBang) ~= "table" or type(ModQBang.State) ~= "table" then return end
        local st = ModQBang.State
        if type(st.thieu) == "table" then
            for _, th in pairs(st.thieu) do
                if type(th) == "table" and type(th.want) == "string" and th.want ~= "" then
                    local w = Trim(th.want)
                    if w ~= "" then wants[GL(w)] = true end
                end
            end
        end
        if type(st.buyThieu) == "table" and type(st.buyThieu.want) == "string" and st.buyThieu.want ~= "" then
            local w = Trim(st.buyThieu.want)
            if w ~= "" then wants[GL(w)] = true end
        end
    end)
    return wants
end

local function DiagIsExcludedBagItem(act, i, name, qbWants)
    local defId = BagItemDefId(act, i)
    if defId > 0 and KL3DUI.DIAG_BANK_EXCLUDE_DEF and KL3DUI.DIAG_BANK_EXCLUDE_DEF[defId] then
        return true
    end
    local nm = Trim(name or "")
    if nm == "" then return true end
    local lowGame = GL(nm)
    if qbWants and qbWants[lowGame] then return true end
    for _, k in ipairs(DIAG_BANK_EXCLUDE_KEYS) do
        if k ~= "" and string.find(lowGame, k, 1, true) then return true end
    end
    local lowRaw = string.lower(nm)
    for _, k in ipairs(DIAG_BANK_EXCLUDE_UTF8) do
        if k ~= "" and string.find(lowRaw, k, 1, true) then return true end
    end
    return false
end

local function DiagPickCheapestBagItem()
    local maxSlot = BagMax()
    local bestPriced = nil
    local qbWants = DiagCollectQBangWants()
    for i = 0, maxSlot - 1 do
        local act = BagAction(i)
        local itemId = ActionId(act)
        if act and itemId > 0 and not DiagIsSlotLocked(act, i) then
            local name = BagItemName(act, i)
            if not DiagIsExcludedBagItem(act, i, name, qbWants) then
                local price = DiagItemPrice(act, i)
                if price > 0 and (not bestPriced or price < bestPriced.price) then
                    bestPriced = {
                        slot = i,
                        act = act,
                        itemId = itemId,
                        name = name,
                        num = ItemNum(act),
                        price = price,
                    }
                end
            end
        end
    end
    return bestPriced
end

function KL3DUI.DiagBank()
    if not KL3DUI.DIAG_BANK_ENABLED then
        __KL3D_OUT = "DiagBank dang tat (dat KL3DUI.DIAG_BANK_ENABLED = true de bat)."
        return __KL3D_OUT
    end
    local lines = {}
    local function add(s) table.insert(lines, tostring(s or "")) end
    local nl = string.char(10)

    local sc = KL3DUI.GetScene()
    local px, py = KL3DUI.GetPos()
    add(string.format("Vi tri: scene=%d (%s) pos=(%.1f, %.1f)",
        tonumber(sc) or -1, SafeStr(KL3DUI.SceneName()), tonumber(px) or -1, tonumber(py) or -1))

    -- 1. Tim lop BankTable / instance Bank va liet ke cac ham co that (type == function)
    local bt = _G["BankTable"]
    local b = _G["Bank"]
    add("1a. BankTable: type=" .. tostring(type(bt)) .. " isInst=" .. tostring(IsInstance(bt)))
    if type(bt) == "table" then
        local btFns = DiagListFuncs(bt)
        add("    BankTable fns (" .. tostring(table.getn(btFns)) .. "): " .. table.concat(btFns, ", "))
    end
    add("1b. Bank: type=" .. tostring(type(b)) .. " isInst=" .. tostring(IsInstance(b)))
    if b ~= nil then
        local bDirect = DiagListFuncs(b)
        add("    Bank direct fns (" .. tostring(table.getn(bDirect)) .. "): " .. table.concat(bDirect, ", "))
        local okMt, mt = pcall(getmetatable, b)
        if okMt and type(mt) == "table" then
            local idxTbl = nil
            pcall(function() idxTbl = rawget(mt, "__index") end)
            if type(idxTbl) == "table" and idxTbl ~= bt then
                local mtFns = DiagListFuncs(idxTbl)
                add("    Bank mt.__index fns (" .. tostring(table.getn(mtFns)) .. "): " .. table.concat(mtFns, ", "))
            end
        end
        local probeNames = { "SaveMoneyToBank", "GetMoneyFromBank", "GetBankMoney", "EnumItem", "GetRentBoxNum", "GetRentBoxInfo", "Close", "GetNpcId", "OpenBank" }
        local foundProbe = {}
        for _, m in ipairs(probeNames) do
            local okM, tp = pcall(function() return type(b[m]) end)
            if okM and tp == "function" then table.insert(foundProbe, m) end
        end
        add("    Bank callable probe: " .. (table.getn(foundProbe) > 0 and table.concat(foundProbe, ", ") or "(khong co)"))
    end
    if KL3DUI.DIAG_BANK_SCAN_G then
        local bankGlobals = {}
        pcall(function()
            for k, v in pairs(_G) do
                if type(k) == "string" and string.find(string.lower(k), "bank", 1, true) then
                    table.insert(bankGlobals, k .. "=" .. tostring(type(v)))
                    if table.getn(bankGlobals) >= 25 then break end
                end
            end
        end)
        pcall(function() table.sort(bankGlobals) end)
        add("1c. _G *bank* (" .. tostring(table.getn(bankGlobals)) .. "): " .. table.concat(bankGlobals, ", "))
    else
        add("1c. _G *bank*: bo qua (KL3DUI.DIAG_BANK_SCAN_G = false)")
    end

    -- 2. Kiem tra Bank_Env
    local benv = _G["Bank_Env"]
    local bVis = EnvVisible("Bank_Env")
    if type(benv) == "table" then
        local thisType = "nil"
        pcall(function() thisType = tostring(type(benv.this)) end)
        local envKeys = {}
        pcall(function()
            for k, v in pairs(benv) do
                if type(k) == "string" then
                    table.insert(envKeys, k .. "=" .. tostring(type(v)))
                    if table.getn(envKeys) >= 12 then break end
                end
            end
        end)
        add("2. Bank_Env: ton tai (type=table) this=" .. thisType .. " IsVisible=" .. tostring(bVis) .. " mau=" .. table.concat(envKeys, ", "))
    else
        add("2. Bank_Env: " .. (benv == nil and "KHONG TON TAI (nil)" or ("type=" .. tostring(type(benv)))))
    end

    -- 3. Log cac dong hop thoai NPC dang mo qua DataPool:GetNPCEventList_Item
    local qVis = EnvVisible("Quest_Env")
    local npcCnt = KL3DUI.NpcDialogCount()
    local dlgNpc = ""
    local fnDlgName = KL3DUI.Fn("GetDialogNpcName")
    if fnDlgName then pcall(function() dlgNpc = tostring(fnDlgName() or "") end) end
    add("3. Hop thoai NPC: Quest_Env.vis=" .. tostring(qVis) .. " open=" .. tostring(KL3DUI.NpcDialogOpen()) .. " count=" .. tostring(npcCnt) .. " npc=" .. SafeStr(dlgNpc))
    if npcCnt > 0 then
        local itemFn = KL3DUI.Fn("GetNPCEventList_Item")
        local maxShow = npcCnt > 30 and 30 or npcCnt
        if itemFn then
            for i = 0, maxShow - 1 do
                local r = { pcall(itemFn, i) }
                if r[1] then
                    local text = ""
                    for j = 2, table.getn(r) do
                        if type(r[j]) == "string" and string.len(r[j]) > string.len(text) then text = r[j] end
                    end
                    add(string.format("   [%d] kind=%s t=%s script=%s opt=%s text=%s",
                        tonumber(i) or -1, SafeStr(r[2]), tostring(r[3]), tostring(r[4]), tostring(r[5]), SafeStr(text)))
                else
                    add("   [" .. tostring(i) .. "] ERR: " .. SafeStr(r[2]))
                end
            end
        else
            add("   (Khong tim thay DataPool:GetNPCEventList_Item)")
        end
    end

    -- 4. Neu thuong kho dang mo: dem tui + thu DoAction 1 mon re nhat / dau tien khong khoa qua duong Packet_Env
    KL3DUI._diagBankPending = nil
    local usedBefore, maxBefore, totalBefore = DiagBagSnapshot()
    local stThuoc = KL3DUI._useState and KL3DUI._useState.THUOC or {}
    local stPet = KL3DUI._useState and KL3DUI._useState.PET or {}
    local mName = USE_METHODS[stThuoc.method] or "?"
    local pName = USE_METHODS[stPet.method] or "?"
    add(string.format("4. Tui truoc: used=%d/%d total=%d | THUOC=%d(%s,cf=%s) PET=%d(%s,cf=%s)",
        tonumber(usedBefore) or -1, tonumber(maxBefore) or -1, tonumber(totalBefore) or -1,
        tonumber(stThuoc.method) or -1, tostring(mName), tostring(stThuoc.confirmed),
        tonumber(stPet.method) or -1, tostring(pName), tostring(stPet.confirmed)))

    if KL3DUI.IsDead() then
        add("   KHONG DoAction: nhan vat dang chet.")
    elseif benv == nil then
        add("   KHONG DoAction: Bank_Env khong ton tai (chua xac dinh duoc cua so thuong kho dang mo).")
    elseif bVis ~= true then
        add("   KHONG DoAction: Bank_Env.this:IsVisible()=" .. tostring(bVis) .. " (cua so thuong kho chua mo).")
    else
        local pick = DiagPickCheapestBagItem()
        if not pick then
            add("   KHONG DoAction: khong co mon re an toan")
        else
            pcall(KL3DUI.HookSysMsg)
            local prevSysText = (KL3DUI._lastSysMsg and KL3DUI._lastSysMsg.text) or ""
            local prevSysAt = (KL3DUI._lastSysMsg and KL3DUI._lastSysMsg.at) or 0
            local boundBtn, boundName = FindBoundPacketButton(pick.itemId)
            local okUse, how = ActivateBagItem(pick.act, pick.slot)
            KL3DUI._diagBankPending = {
                slot = pick.slot,
                itemId = pick.itemId,
                name = pick.name,
                numBefore = pick.num,
                price = pick.price,
                usedBefore = usedBefore,
                maxBefore = maxBefore,
                totalBefore = totalBefore,
                prevSysText = prevSysText,
                prevSysAt = prevSysAt,
                how = how,
                okUse = okUse,
            }
            add(string.format("   Thu DoAction: slot=%d id=%d ten=%s sl=%d gia=%d packetBtn=%s ok=%s via=%s (cho ~2s de dem lai...)",
                tonumber(pick.slot) or -1, tonumber(pick.itemId) or -1, SafeStr(pick.name),
                tonumber(pick.num) or -1, tonumber(pick.price) or -1,
                boundBtn and SafeStr(boundName) or "nil", tostring(okUse), tostring(how)))
            add("DIAG_BANK_PENDING")
        end
    end

    __KL3D_OUT = table.concat(lines, nl)
    return __KL3D_OUT
end

function KL3DUI.DiagBankCheck()
    local p = KL3DUI._diagBankPending
    KL3DUI._diagBankPending = nil
    if not p then
        __KL3D_OUT = "4. Khong co phien DoAction cho kiem tra."
        return __KL3D_OUT
    end
    local lines = {}
    local function add(s) table.insert(lines, tostring(s or "")) end
    local nl = string.char(10)

    local usedAfter, maxAfter, totalAfter = DiagBagSnapshot()
    local actAfter = BagAction(p.slot)
    local idAfter = ActionId(actAfter)
    local numAfter = (idAfter > 0) and ItemNum(actAfter) or 0
    local nameAfter = (idAfter > 0) and BagItemName(actAfter, p.slot) or ""

    local curSysText = (KL3DUI._lastSysMsg and KL3DUI._lastSysMsg.text) or ""
    local curSysAt = (KL3DUI._lastSysMsg and KL3DUI._lastSysMsg.at) or 0
    local sysNew = (curSysText ~= "" and (curSysText ~= p.prevSysText or curSysAt ~= p.prevSysAt))
    local changed = (usedAfter < p.usedBefore) or (totalAfter < p.totalBefore)
        or (idAfter ~= p.itemId) or (p.numBefore and p.numBefore > 0 and numAfter < p.numBefore)

    local ua = tonumber(usedAfter) or -1
    local ma = tonumber(maxAfter) or -1
    local ta = tonumber(totalAfter) or -1
    local ub = tonumber(p.usedBefore) or -1
    local mb = tonumber(p.maxBefore) or -1
    local tb = tonumber(p.totalBefore) or -1
    add(string.format("4b. Sau ~2s: used=%d/%d (truoc %d/%d, delta=%d) | total=%d (truoc %d, delta=%d)",
        ua, ma, ub, mb, tonumber(ua - ub) or -1,
        ta, tb, tonumber(ta - tb) or -1))
    add(string.format("    Slot %d: truoc id=%d sl=%d ten=%s -> sau id=%d sl=%d ten=%s",
        tonumber(p.slot) or -1, tonumber(p.itemId) or -1, tonumber(p.numBefore) or -1, SafeStr(p.name),
        tonumber(idAfter) or -1, tonumber(numAfter) or -1, SafeStr(nameAfter)))
    add("    SysMsg moi: " .. (sysNew and SafeStr(curSysText) or "(khong co thong bao moi)"))
    add("    Ket qua DoAction: " .. (changed and "TUI_DA_GIAM (co tac dung)" or "TUI_KHONG_DOI"))

    __KL3D_OUT = table.concat(lines, nl)
    return __KL3D_OUT
end

-- ============================================================================
-- GĐ 1 / FIX-21c (B6): Sắp xếp tay nải (PackUpPacket) an toàn, giãn nhịp bằng nowMs (60 s)
-- ============================================================================
KL3DUI._lastPackUpAt = KL3DUI._lastPackUpAt or 0
function KL3DUI.PackUpBag(force, nowMs)
    nowMs = tonumber(nowMs) or 0
    if not force and KL3DUI._lastPackUpAt > 0 and nowMs >= KL3DUI._lastPackUpAt and (nowMs - KL3DUI._lastPackUpAt) < 60000 then
        __KL3D_OUT = "CHO"
        return "CHO"
    end
    local okCall = false
    if PlayerPackage and type(PlayerPackage.PackUpPacket) == "function" then
        local ok0 = pcall(function() PlayerPackage:PackUpPacket(0) end)
        pcall(function() PlayerPackage:PackUpPacket(1) end)
        okCall = ok0 and true or false
    elseif type(PackUpPacket) == "function" then
        local ok0 = pcall(PackUpPacket, 0)
        pcall(PackUpPacket, 1)
        okCall = ok0 and true or false
    elseif type(Packet_PackUp_Clicked) == "function" then
        local ok0 = pcall(Packet_PackUp_Clicked)
        okCall = ok0 and true or false
    end
    if okCall then
        KL3DUI._lastPackUpAt = nowMs
        KL3DUI._pendingLootFilter = nil
        __KL3D_OUT = "OK"
        return "OK"
    end
    __KL3D_OUT = "NO_API"
    return "NO_API"
end

-- ============================================================================
-- GĐ 2 / FIX-21c (B1): Tự trị liệu ở NPC 3 thành chính & Sửa trang bị khi shop NPC mở
-- ============================================================================
KL3DUI.CITY_HEALERS = {
    [0] = { x = 134, y = 121, npc = "Trương Trọng Cảnh" }, -- Lạc Dương
    [1] = { x = 129, y = 113, npc = "Bình Nhất Chỉ" },     -- Tô Châu
    [2] = { x = 160, y = 158, npc = "Chu Thiên Sư" },      -- Đại Lý
}

function KL3DUI.CheckRepairNeeded()
    local n = 0
    if type(GetItemRepairCount) == "function" then
        local ok, v = pcall(GetItemRepairCount)
        if ok and tonumber(v) then n = tonumber(v) end
    elseif PlayerPackage and type(PlayerPackage.GetItemRepairCount) == "function" then
        local ok, v = pcall(function() return PlayerPackage:GetItemRepairCount() end)
        if ok and tonumber(v) then n = tonumber(v) end
    end
    __KL3D_OUT = tostring(n)
    return n
end

function KL3DUI.HealAndRepairAtCity(hpPct, mpPct, nowMs, nguong)
    nowMs = tonumber(nowMs) or 0
    nguong = tonumber(nguong) or 65
    if KL3DUI.IsDead() then __KL3D_OUT = "DEAD" return "DEAD" end
    -- Chỉ gọi RepairAll khi shop NPC đang mở (NpcShopOpen) và cách lần trước >= 60 s
    if KL3DUI.NpcShopOpen() and Ready("city_repair", nowMs, 60000) and KL3DUI.CheckRepairNeeded() > 0 then
        Mark("city_repair", nowMs)
        KL3DUI.RepairAllNow()
    end
    local sc = KL3DUI.GetScene()
    KL3DUI._healNoNpc = KL3DUI._healNoNpc or { scene = -1, count = 0, skip = false }
    local hn = KL3DUI._healNoNpc
    if hn.scene ~= sc then
        hn.scene = sc
        hn.count = 0
        hn.skip = false
    end
    local h = KL3DUI.CITY_HEALERS[sc]
    if not h then __KL3D_OUT = "NOT_CITY" return "NOT_CITY" end
    if hn.skip then __KL3D_OUT = "NO_NPC_SKIP" return "NO_NPC_SKIP" end
    local needHeal = (tonumber(hpPct) or 100) < nguong or (tonumber(mpPct) or 100) < nguong
    if not needHeal then __KL3D_OUT = "FULL" return "FULL" end
    if not Ready("city_heal", nowMs, 15000) then __KL3D_OUT = "CHO" return "CHO" end
    local px, py = KL3DUI.GetPos()
    if Dist(px, py, h.x, h.y) > 5 then
        if GAutoAdapter and GAutoAdapter.MoveTo then
            pcall(GAutoAdapter.MoveTo, h.x, h.y, sc, nowMs, 3)
        elseif type(AutoRunToTarget) == "function" then
            pcall(AutoRunToTarget, h.x, h.y)
        end
        __KL3D_OUT = "DI_HEAL"
        return "DI_HEAL"
    end
    if not KL3DUI.NpcDialogOpen() then
        local npc = KL3DUI.NpcFind(KL3DUI.ToGame(h.npc), h.x, h.y, 10)
        if npc then
            hn.count = 0
            KL3DUI.NpcTalk(npc, nowMs, "city_heal")
            __KL3D_OUT = "MO_HEAL"
            return "MO_HEAL"
        end
        hn.count = (hn.count or 0) + 1
        if hn.count >= 3 then
            hn.skip = true
            local near = {}
            if KL3DUI.ListNpcs then
                for _, n in ipairs(KL3DUI.ListNpcs()) do
                    if n.name and n.name ~= "" then
                        table.insert(near, string.format("%s(%.0f,%.0f)", SafeStr(n.name), tonumber(n.x) or 0, tonumber(n.y) or 0))
                        if table.getn(near) >= 15 then break end
                    end
                end
            end
            Notify(ToGame("Trị liệu thành " .. tostring(sc) .. ": không thấy NPC '" .. h.npc .. "' 3 lần, bỏ qua tới khi đổi map. NPC gần: ") .. table.concat(near, "; "))
        end
        __KL3D_OUT = "NO_NPC"
        return "NO_NPC"
    end
    for _, o in ipairs(KL3DUI.NpcOptions()) do
        local low = GL(o.text)
        if string.find(low, GL(KL3DUI.ToGame("trị liệu")), 1, true)
           or string.find(low, GL(KL3DUI.ToGame("hồi phục")), 1, true)
           or string.find(low, GL(KL3DUI.ToGame("chữa")), 1, true) then
            KL3DUI.NpcClick(o.i, o.script, o.opt)
            Mark("city_heal", nowMs)
            __KL3D_OUT = "HEALED"
            return "HEALED"
        end
    end
    __KL3D_OUT = "NO_OPT"
    return "NO_OPT"
end

-- ============================================================================
-- GĐ 3: Cất vật phẩm theo danh sách tên vào Thương khố đang mở
-- ============================================================================
function KL3DUI.BankStoreItems(csvNames, maxMove)
    if KL3DUI.IsDead() then __KL3D_OUT = "DEAD" return "DEAD" end
    local benv = _G["Bank_Env"]
    local bVis = false
    if benv and benv.this and type(benv.this.IsVisible) == "function" then
        local ok, v = pcall(function() return benv.this:IsVisible() end)
        if ok and v then bVis = true end
    end
    if not bVis then
        __KL3D_OUT = "BANK_CLOSED"
        return "BANK_CLOSED"
    end
    local pats = {}
    local raw = tostring(csvNames or "")
    for seg in string.gfind(raw, "[^,;]+") do
        local s = Trim(seg)
        if s ~= "" then
            table.insert(pats, GL(KL3DUI.ToGame(s)))
        end
    end
    if table.getn(pats) == 0 then
        __KL3D_OUT = "NO_LIST"
        return "NO_LIST"
    end
    maxMove = tonumber(maxMove) or 10
    if maxMove < 1 then maxMove = 1 end
    if maxMove > 20 then maxMove = 20 end
    local moved = 0
    for slot = 0, 89 do
        if moved >= maxMove then break end
        if EnvVisible("Bank_Env") ~= true then break end
        local act = BagAction(slot)
        if act then
            local nm = ""
            pcall(function()
                if type(act.GetName) == "function" then nm = tostring(act:GetName() or "") end
            end)
            if nm ~= "" then
                local low = GL(nm)
                local hit = false
                for i = 1, table.getn(pats) do
                    if string.find(low, pats[i], 1, true) then
                        hit = true
                        break
                    end
                end
                if hit then
                    local okUse = ActivateBagItem(act, slot)
                    if okUse then moved = moved + 1 end
                end
            end
        end
    end
    __KL3D_OUT = "OK|" .. tostring(moved)
    return __KL3D_OUT
end

-- ============================================================================
-- GĐ 3: Tự đổi Pet luyện cấp khi Pet đang xuất đạt mốc cấp (mặc định 30)
-- ============================================================================
local function GetPetLevelSafe(idx)
    if not Pet then return -1 end
    if type(Pet.GetLevel) == "function" then
        local ok, lv = pcall(function() return Pet:GetLevel(idx) end)
        if ok and tonumber(lv) then return tonumber(lv) end
    end
    if type(Pet.GetPetINFO) == "function" then
        local ok, lv = pcall(function() return Pet:GetPetINFO(idx, "LEVEL") end)
        if ok and tonumber(lv) then return tonumber(lv) end
    end
    return -1
end

function KL3DUI.AutoSwitchPet(maxLv, nowMs)
    nowMs = tonumber(nowMs) or 0
    maxLv = tonumber(maxLv) or 30
    if maxLv <= 0 or not Pet then
        KL3DUI._petSw = nil
        __KL3D_OUT = "SKIP"
        return "SKIP"
    end
    -- FIX-21c (A5): máy trạng thái thu pet cũ -> chờ >= 3 s -> Go_Fight(to) (thử tối đa 3 lần cách 5 s) -> lỗi thì hoàn tác Go_Fight(from)
    local sw = KL3DUI._petSw
    if sw then
        if nowMs < (sw.at or 0) then sw.at = nowMs end
        local cur = ActivePetIndex()
        if cur == sw.to then
            KL3DUI._petSw = nil
            Mark("switch_pet", nowMs)
            __KL3D_OUT = "SWITCHED|" .. tostring(sw.from) .. "->" .. tostring(sw.to)
            return __KL3D_OUT
        end
        if sw.phase == "RELAX" then
            if (nowMs - sw.at) < 3000 then
                __KL3D_OUT = "SWITCH_WAIT_RELAX"
                return __KL3D_OUT
            end
            sw.phase = "FIGHT"
            sw.tries = 1
            sw.at = nowMs
            if type(Pet.Go_Fight) == "function" then
                pcall(function() Pet:Go_Fight(sw.to) end)
            end
            __KL3D_OUT = "SWITCH_FIGHT_1"
            return __KL3D_OUT
        end
        if sw.phase == "FIGHT" then
            if (nowMs - sw.at) < 5000 then
                __KL3D_OUT = "SWITCH_WAIT_FIGHT"
                return __KL3D_OUT
            end
            if (sw.tries or 0) < 3 then
                sw.tries = (sw.tries or 0) + 1
                sw.at = nowMs
                if type(Pet.Go_Fight) == "function" then
                    pcall(function() Pet:Go_Fight(sw.to) end)
                end
                __KL3D_OUT = "SWITCH_FIGHT_" .. tostring(sw.tries)
                return __KL3D_OUT
            end
            if sw.from ~= nil and sw.from >= 0 and type(Pet.Go_Fight) == "function" then
                pcall(function() Pet:Go_Fight(sw.from) end)
            end
            KL3DUI._petSw = nil
            Mark("switch_pet", nowMs)
            Notify(ToGame("Tự đổi Pet: xuất pet #" .. tostring(sw.to) .. " thất bại 3 lần, xuất lại pet cũ #" .. tostring(sw.from)))
            __KL3D_OUT = "SWITCH_FAIL"
            return "SWITCH_FAIL"
        end
        KL3DUI._petSw = nil
    end

    if not Ready("switch_pet", nowMs, 10000) then __KL3D_OUT = "CHO" return "CHO" end
    local cnt = PetCount()
    if cnt <= 1 then __KL3D_OUT = "ONE_PET" return "ONE_PET" end
    if cnt > 10 then cnt = 10 end
    local cur = ActivePetIndex()
    if cur < 0 then __KL3D_OUT = "NO_ACTIVE" return "NO_ACTIVE" end
    local curLv = GetPetLevelSafe(cur)
    if curLv < maxLv then __KL3D_OUT = "OK_LV_" .. tostring(curLv) return __KL3D_OUT end
    -- Tìm pet khác có cấp < maxLv
    local nextIdx = -1
    for i = 0, cnt - 1 do
        if i ~= cur then
            local lv = GetPetLevelSafe(i)
            if lv > 0 and lv < maxLv then
                nextIdx = i
                break
            end
        end
    end
    if nextIdx < 0 then
        __KL3D_OUT = "ALL_MAX"
        return "ALL_MAX"
    end
    if type(Pet.Go_Relax) == "function" then
        pcall(function() Pet:Go_Relax(cur) end)
    end
    KL3DUI._petSw = { phase = "RELAX", from = cur, to = nextIdx, at = nowMs, tries = 0 }
    __KL3D_OUT = "SWITCH_START|" .. tostring(cur) .. "->" .. tostring(nextIdx)
    return __KL3D_OUT
end

-- ============================================================================
-- FIX-21a: Bọc hàm Core tìm người chơi khác và liệt kê lò/bàn chế
-- ============================================================================
--- Tìm người chơi khác (CObject_PlayerOther) tên `name` (UTF-8, rỗng = gần nhất) quanh (x, y) trong bán kính r (mặc định 80).
--- Trả { sid, x, y, name } hoặc nil.
function KL3DUI.PlayerFind(name, x, y, r)
    if type(KL3D_FindPlayer) ~= "function" then return nil end
    local gname = (name and name ~= "") and KL3DUI.ToGame(tostring(name)) or ""
    local ok, res = pcall(KL3D_FindPlayer, gname, tostring(x or 0), tostring(y or 0), tostring(r or 80))
    if not ok or type(res) ~= "string" or res == "" then return nil end
    local f = SplitPipe(res)
    if table.getn(f) < 3 then return nil end
    local sid = tonumber(f[1])
    if not sid then return nil end
    return { sid = sid, x = tonumber(f[2]) or 0, y = tonumber(f[3]) or 0, name = f[4] or "" }
end

--- Liệt kê lò/bàn chế (CTripperObject_Platform) quanh (x, y) trong bán kính r (mặc định 30), xếp gần trước.
--- Trả mảng { { sid, x, y, d = { d0..d7 } }, ... }. Core cũ chưa có hàm thì trả {}.
function KL3DUI.ListPlatforms(x, y, r)
    local out = {}
    if type(KL3D_ListPlatforms) ~= "function" then return out end
    if x == nil or y == nil then
        local px, py = KL3DUI.GetPos()
        if x == nil then x = px end
        if y == nil then y = py end
    end
    local ok, raw = pcall(KL3D_ListPlatforms, tostring(x or 0), tostring(y or 0), tostring(r or 30))
    if not ok or type(raw) ~= "string" or raw == "" then return out end
    for seg in string.gfind(raw, "([^;]+)") do
        local f = SplitPipe(seg)
        if table.getn(f) >= 11 then
            local sid = tonumber(f[1])
            if sid then
                local d = {}
                for i = 1, 8 do
                    d[i] = tonumber(f[3 + i]) or 0
                end
                table.insert(out, {
                    sid = sid,
                    x = tonumber(f[2]) or 0,
                    y = tonumber(f[3]) or 0,
                    d = d,
                })
            end
        end
    end
    return out
end

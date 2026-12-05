-- ============================================================================
-- Nhiệm vụ Bang hội theo "chữ" (8 công trình thành bang) - QB-2: làm theo iAuto từng Q (Sandy 05/12:
-- "chọn list giống iAuto, chức năng từng Q y chang"). Phân tích: REA/iAuto/QBang_iAuto.md (Class106.method_7..14).
--
-- Thứ tự chạy: danh sách chữ đã tick theo thứ tự trong GUI (C.Order). Chữ đầu tiên còn lượt được làm cho tới
-- khi nhận hụt 2 lần (NPC không giao nữa) thì sang chữ sau (iAuto không tự chuyển - người dùng tự bỏ tick).
--
-- Đường Core / Lua (nguyên tắc dự án: ưu tiên Core):
--   * Tìm NPC: Core KL3D_FindNpc (KL3DUI.NpcFind). Mở hội thoại: Player:TalkToNpc của game.
--   * Bấm dòng / Continue / Complete / Accept / hủy Q / mua: Lua của game (QuestFrame*, DataPool, EnumAction)
--     vì chưa dò hàm C++ tương ứng (TODO: CGEventRequest / CGMission* qua Core như CGShopSell).
--   * Đánh quái: auto-train của game (KL3DUI.FightStep) với cấu hình hiện tại của nhân vật.
-- Toạ độ / scene / tên NPC lấy theo iAuto (TLBB) => có thể phải chỉnh trên Kiếm Long.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModQBang = ModQBang or {}
ModQBang.Config = ModQBang.Config or {}
local C = ModQBang.Config
if C.Enabled == nil then C.Enabled = false end
C.Chu = C.Chu or {}              -- C.Chu.XayDung = true ...
C.Order = C.Order or {}          -- { "XayDung", "NghienCuu", ... } thứ tự chạy (GUI)
if C.HuyQP600032 == nil then C.HuyQP600032 = false end     -- iAuto "Hủy Q Binh Môn Phái"
if C.HuyNguyenLieu == nil then C.HuyNguyenLieu = false end -- iAuto "Hủy Q Bang Nguyên Liệu"
if C.TuMua == nil then C.TuMua = true end                  -- iAuto luôn tự mua (Thương hội / Hà Sinh Tài)
C.CityScene = C.CityScene or -1  -- -1 = tự học khi vào thành
ModQBang.QB_VER = "QB-2 theo iAuto (05/12)"

ModQBang.State = ModQBang.State or {}
-- Nạp lại module (mở lại Auto): bỏ mốc 15 phút và thao tác dở của phiên trước
ModQBang.State.stepAt = nil ModQBang.State.memoAt = nil ModQBang.State.q = nil ModQBang.State.lastLogStatus = nil
local function U() return KL3DUI end
-- GUI đọc log Lua theo VISCII (mã game). Chữ có dấu viết trong file này là UTF-8 => ToGame trước khi ghi.
-- Chữ lấy từ game (memo, tên NPC) đã là VISCII => ghi thẳng (tham số raw).
local function Log(msg, raw)
    if not (GAutoAdapter and GAutoAdapter.Log) then return end
    local s = tostring(msg or "")
    if KL3DUI and KL3DUI.ToGame then s = KL3DUI.ToGame(s) end
    GAutoAdapter.Log(s .. tostring(raw or ""))
end

-- ---------------------------------------------------------------------------
-- Dữ liệu 8 chữ (iAuto): keys = tên Q để dò sổ và dòng hội thoại; ms = mã #{MS_CL_xx} ở một số server
-- ---------------------------------------------------------------------------
ModQBang.CHU = {
    { id = "XayDung",       chu = "Nha",    ten = "Xây Dựng",      keys = { "ây dựng" },                                    ms = "MS_CL_106", x = 100, y = 55, cont = 1 },
    { id = "NghienCuu",     chu = "Nha",    ten = "Nghiên Cứu",    keys = { "nghiên cứu" },                                 ms = "MS_CL_142", x = 100, y = 55, cont = 1 },
    { id = "KhuyechTruong", chu = "Trường", ten = "Khuếch Trương", keys = { "mở rộng", "khuếch trương", "khuyếch trương" }, ms = "MS_CL_33",  x = 148, y = 96, cont = 1 },
    { id = "ThuongNghiep",  chu = "Thương", ten = "Thương Nghiệp", keys = { "thương nghiệp", "nhiệm vụ chợ" },              ms = "MS_CL_26",  x = 46,  y = 91, cont = 1, npc = "Mộc Dịch", twice = true },
    { id = "CongTrinh",     chu = "Công",   ten = "Công Trình",    keys = { "công trình" },                                 ms = "MS_CL_01",  x = 66,  y = 55, cont = 0 },
    { id = "KyThuat",       chu = "Thư",    ten = "Kỹ Thuật",      keys = { "kỹ thuật", "khoa kỹ" },                        ms = "MS_CL_21",  x = 74,  y = 93, cont = 1 },
    { id = "PhatTrien",     chu = "Lật",    ten = "Phát Triển",    keys = { "phát triển" },                                 ms = "MS_CL_13",  x = 129, y = 99, cont = 1 },
    { id = "QuocPhong",     chu = "Binh",   ten = "Quốc Phòng",    keys = {},                                               ms = "",          x = 135, y = 50, cont = 1, npc = "Võ Đại Uy",
      ids = { 600031, 600032, 600033, 600034, 600044 } },
}
local CHU_BY_ID = {}
for _, c in ipairs(ModQBang.CHU) do CHU_BY_ID[c.id] = c end
ModQBang.DEFAULT_ORDER = { "XayDung", "NghienCuu", "KhuyechTruong", "ThuongNghiep", "CongTrinh", "KyThuat", "PhatTrien", "QuocPhong" }

-- NPC vào thành bang ở 3 thành chính (iAuto: bản thường + bản phụ)
ModQBang.GATE = {
    [0] = { { x = 237, y = 236, name = "Phạm Thuần Nhân" }, { x = 140, y = 95, name = "Phạm Thuần Nhân" } },
    [1] = { { x = 322, y = 264, name = "" },                { x = 224, y = 184, name = "Phạm Thuần Tuý" } },
    [2] = { { x = 179, y = 121, name = "Phạm Thuần Lễ" },   { x = 182, y = 118, name = "Bang Hội" } },
}
-- Thương hội (dạng "Tìm"): iAuto (65,40) scene 224, NPC đứng trong 3 ô, dòng (181000, 4), lật 11 trang
ModQBang.SHOP_TIM = { x = 65, y = 40, scene = 224, script = 181000, opt = 4, pages = 11 }
ModQBang.HA_SINH_TAI = { x = 95, y = 152, scene = 0, name = "Hà Sinh Tài" }
-- Khuếch Trương: có INFOAIM ở các scene này thì nói với NPC #R..#W, bấm dòng loại 10 (iAuto method_136)
ModQBang.KT_TALK_SCENES = { [9] = true, [10] = true, [11] = true, [12] = true, [13] = true, [14] = true, [15] = true,
                            [16] = true, [17] = true, [284] = true, [615] = true, [731] = true }
-- Phó bản riêng của Q (iAuto, scene TLBB - cần dò lại trên Kiếm Long). walk: điểm đánh/đi; talk: nói NPC gần nhất
ModQBang.SPECIAL = {
    [124] = { ThuongNghiep = { walk = { { 27, 27 } } } },
    [125] = { CongTrinh = { walk = { { 34, 24 }, { 30, 27 } } } },
    [126] = { PhatTrien = { talk = true }, KhuyechTruong = { talk = true } },
    [127] = { KyThuat = { walk = { { 31, 21 }, { 31, 41 } } } },
    [151] = { NghienCuu = { walk = { { 49, 48 } } } },
    [152] = { XayDung = {} }, [153] = { XayDung = {} },
    [154] = { KhuyechTruong = {} },
}
for _, sc in ipairs({ 133, 134, 135, 136, 137, 138, 139, 140, 141, 155 }) do ModQBang.SPECIAL[sc] = { QuocPhong = {} } end
for _, sc in ipairs({ 142, 143, 144, 145, 146, 147, 148, 149, 150 }) do ModQBang.SPECIAL[sc] = { KhuyechTruong = { detu = true } } end

local KEYC = {}  -- cache từ khoá đã đổi mã game + viết thường
local function Keys(list)
    local k = table.concat(list, "|")
    if not KEYC[k] then KEYC[k] = U().K(list) end
    return KEYC[k]
end
local function HasAny(lowText, list)
    for _, w in ipairs(Keys(list)) do
        if w ~= "" and string.find(lowText, w, 1, true) then return true end
    end
    return false
end
-- "bắt đầu bằng" (iAuto StartsWith / IndexOf <= 2)
local function StartsAny(lowText, list)
    for _, w in ipairs(Keys(list)) do
        if w ~= "" then
            local p = string.find(lowText, w, 1, true)
            if p and p <= 3 then return true end
        end
    end
    return false
end

-- ---------------------------------------------------------------------------
-- Sổ nhiệm vụ
-- ---------------------------------------------------------------------------
local function ReadMissions()
    local out = {}
    if not DataPool then return out end
    for i = 0, 19 do
        local ok, name, memo = pcall(function() return DataPool:GetPlayerMission_Memo(i) end)
        if ok and name and tostring(name) ~= "" then
            local id, v0 = -1, 0
            pcall(function() id = tonumber(DataPool:GetPlayerMission_Display(i, 7)) or -1 end)
            pcall(function() v0 = tonumber(DataPool:GetPlayerMission_Variable(i, 0)) or 0 end)
            table.insert(out, { idx = i, name = tostring(name), memo = tostring(memo or ""), id = id, done = (v0 == 1), fail = (v0 == 2) })
        end
    end
    return out
end

local function MissionOf(chu, list)
    for _, m in ipairs(list) do
        if chu.ids then
            for _, id in ipairs(chu.ids) do if m.id == id then return m end end
        else
            local low = U().GL(m.name)
            if HasAny(low, chu.keys) or (chu.ms ~= "" and string.find(m.name, chu.ms, 1, true)) then return m end
        end
    end
    return nil
end

-- Bỏ khoảng trắng + mã màu đầu câu (#W, #R, #Y, #r ...) và đuôi #{BHRW_091224_1} như iAuto.
local function Clean(memo)
    local s = memo or ""
    s = string.gsub(s, "#[rR]?#{BHRW_091224_1}", "")
    for _ = 1, 10 do
        s = string.gsub(s, "^%s+", "")
        if string.sub(s, 1, 1) == "#" and string.find(string.sub(s, 2, 2), "%a") then
            s = string.sub(s, 3)
        else
            break
        end
    end
    s = string.gsub(s, "%s+$", "")
    return s
end

local function ParseAim(memo)
    local _, _, x, y, sc = string.find(memo or "", "_INFOAIM(%-?%d+),(%-?%d+),(%-?%d+)")
    if not x then return nil end
    return { x = tonumber(x), y = tonumber(y), scene = tonumber(sc) }
end
local function Between(memo, a, b)
    local _, _, v = string.find(memo or "", a .. "(.-)" .. b)
    return v
end

-- ---------------------------------------------------------------------------
-- Thành bang
-- ---------------------------------------------------------------------------
local function InCity(scene)
    local st = ModQBang.State
    if (tonumber(C.CityScene) or -1) >= 0 then return scene == tonumber(C.CityScene) end
    if st.cityScene and scene == st.cityScene then return true end
    return scene >= 501 and scene <= 545  -- iAuto Class527.method_2
end

-- Hàng đợi thao tác cách nhau ~1 s (thay cho Thread.Sleep(999) của iAuto)
local function Queue(list, nowMs)
    local st = ModQBang.State
    st.q = list
    st.qi = 1
    st.qAt = nowMs
    st.qWait = 0
end
local function RunQueue(nowMs)
    local st = ModQBang.State
    if not st.q then return false end
    if nowMs < (st.qAt or 0) then return true end
    local f = st.q[st.qi]
    if not f then st.q = nil return false end
    local okc, wait = pcall(f, nowMs)
    if not okc then Log("Q bang: lỗi thao tác ", tostring(wait)) st.q = nil return false end
    if wait == "WAIT" then
        st.qWait = (st.qWait or 0) + 1
        if st.qWait > 150 then Log("Q bang: thao tác chờ quá lâu, bỏ lượt này.") st.q = nil st.qWait = 0 return false end
        st.qAt = nowMs + 400
        return true
    end
    if wait == "STOP" then st.q = nil st.qWait = 0 return false end
    st.qWait = 0
    st.qi = st.qi + 1
    st.qAt = nowMs + 1000
    return true
end

-- Dòng hội thoại: o.t = loại dòng (iAuto Class519.Int32_3), o.script, o.opt
local function Options() return U().NpcOptions() end
local function Kind(o) return tonumber(o.t) or tonumber(o.kind) or -999 end
local function ClickO(o) U().NpcClick(o.i, o.script, o.opt) end
local function ClickWhere(pred)
    for _, o in ipairs(Options()) do
        if pred(o) then ClickO(o) return true end
    end
    return false
end
-- iAuto Class520.method_7(tên Q, {1,3,4}): ưu tiên dòng loại 1/3/4 có chữ tên Q, không có thì dòng nào có chữ đó
local function ClickName(chu)
    local function hit(o)
        local low = U().GL(o.text)
        return HasAny(low, chu.keys) or (chu.ms ~= "" and string.find(o.text, chu.ms, 1, true))
    end
    if ClickWhere(function(o) local k = Kind(o) return (k == 1 or k == 3 or k == 4) and hit(o) end) then return true end
    return ClickWhere(hit)
end
local function ClickKind(k) return ClickWhere(function(o) return Kind(o) == k end) end    -- iAuto method_4(k)
local function ClickAllKind(k) for _, o in ipairs(Options()) do if Kind(o) == k then ClickO(o) end end end
local function ClickScript(sc, op) return ClickWhere(function(o) return o.script == sc and o.opt == op end) end
local function ClickAll() for _, o in ipairs(Options()) do ClickO(o) end end                  -- iAuto method_0
local function Call(name, a)
    local f = _G[name]
    if type(f) ~= "function" then return end
    if a == nil then pcall(f) else pcall(f, a) end
end

-- Chạy tới (x,y,scene) rồi mở hội thoại NPC (tên rỗng = NPC gần điểm nhất). Trả "OPEN" | trạng thái đang đi.
local function TalkAt(x, y, scene, name, nowMs, key, near)
    if U().NpcDialogOpen() then return "OPEN" end
    local px, py = U().GetPos()
    local cur = U().GetScene()
    if cur ~= scene or U().Dist(px, py, x, y) > (near or 4) then
        local _, st = GAutoAdapter.MoveTo(x, y, scene, nowMs, 3)
        if st ~= "ARRIVED" then return "DI_" .. tostring(st) end
    end
    -- Tới nơi: xuống ngựa trước khi nói chuyện (iAuto "DownRide" -> method_366)
    if U().IsMounted and U().IsMounted() and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "XUONG_NGUA" end
    end
    local npc = U().NpcFind(name or "", x, y, 8)
    if not npc and name and name ~= "" then npc = U().NpcFind("", x, y, 6) end
    if not npc then return "KHONG_THAY_NPC" end
    local okt, why = U().NpcTalk(npc, nowMs, key)
    if okt then return "OPEN" end
    return "MO_" .. tostring(why)
end

-- ---------------------------------------------------------------------------
-- Vào thành bang qua NPC bang ở Lạc Dương / Tô Châu / Đại Lý (iAuto method_387)
-- ---------------------------------------------------------------------------
local function GoCity(nowMs)
    local st = ModQBang.State
    local scene = U().GetScene()
    local home = ModQBang.GATE[scene] and scene or 0
    if scene ~= home then
        local _, s = GAutoAdapter.GoToMap(home, nowMs)
        return "VE_THANH_" .. tostring(s)
    end
    local gates = ModQBang.GATE[home]
    st.gateAlt = st.gateAlt or 1
    local g = gates[st.gateAlt] or gates[1]
    local r = TalkAt(g.x, g.y, home, U().ToGame(g.name), nowMs, "qb_gate")
    if r == "KHONG_THAY_NPC" then
        st.gateAlt = (st.gateAlt == 1) and 2 or 1
        return "GATE_DOI_TOA_DO"
    end
    if r ~= "OPEN" then return "GATE_" .. r end
    if ClickWhere(function(o) return string.find(o.text, "BHCS_090219_07", 1, true) or HasAny(U().GL(o.text), { "vào thành" }) end) then
        st.waitCityFrom = scene
        return "VAO_THANH"
    end
    U().NpcClose()
    return "GATE_KHONG_CO_DONG_VAO_THANH"
end

-- ---------------------------------------------------------------------------
-- Bước dùng chung
-- ---------------------------------------------------------------------------
-- Mở hội thoại NPC giao Q của chữ (trong thành bang; QP ở Võ Đại Uy; Thương Nghiệp ở Mộc Dịch)
local function TalkGiver(chu)
    return function(n)
        local nm = chu.npc and U().ToGame(chu.npc) or ""
        if TalkAt(chu.x, chu.y, U().GetScene(), nm, n, "qb_" .. chu.id) == "OPEN" then return nil end
        return "WAIT"
    end
end
-- Nói với NPC #R..#W tại INFOAIM (tên rỗng = NPC gần điểm nhất)
local function TalkTarget(aim, target, key)
    return function(n)
        if TalkAt(aim.x, aim.y, aim.scene, target or "", n, key, 8) == "OPEN" then return nil end
        return "WAIT"
    end
end
local function Close() return function() U().NpcClose() end end

-- Về NPC giao Q (vào thành nếu cần) rồi chạy các bước sau khi mở hội thoại
local function AtGiver(chu, steps, nowMs, tag)
    if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
    KL3DUI.SetAutoTrain(false)
    local list = { TalkGiver(chu) }
    for _, f in ipairs(steps) do table.insert(list, f) end
    table.insert(list, Close())
    Queue(list, nowMs)
    return tag
end

-- Nhận hụt: đếm lượt; quá 2 lần thì coi chữ này hết lượt
local function CountMiss(chu)
    local st = ModQBang.State
    local t = (st.tries[chu.id] or 0) + 1
    st.tries[chu.id] = t
    if t > 2 then
        st.out[chu.id] = true
        Log("Q bang: chữ " .. chu.chu .. " (" .. chu.ten .. ") nhận hụt 2 lần - coi như hết lượt, sang chữ sau.")
        return true
    end
    return false
end

-- iAuto Done/None: tên Q -> loại 1 -> Continue(cont) -> Complete(0) -> nói lại -> tên Q -> loại 1 (x2 Thương Nghiệp) -> Accept
local function Cycle(chu, m, nowMs)
    KL3DUI.SetAutoTrain(false)
    if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
    if not m and CountMiss(chu) then return "HET_LUOT_CHU" end
    local function pick() ClickName(chu) end
    local function k1() ClickKind(1) end
    local list = {
        TalkGiver(chu), pick, k1,
        function() Call("QuestFrameMissionContinue", chu.cont) end,
        function() Call("QuestFrameMissionComplete", 0) end,
        Close(),
        TalkGiver(chu), pick, k1,
    }
    if chu.twice then table.insert(list, pick) table.insert(list, k1) end
    table.insert(list, function() Call("QuestFrameAcceptClicked") end)
    table.insert(list, Close())
    Queue(list, nowMs)
    return m and "TRA_NHAN" or "NHAN"
end

-- Lấy/Đem/Thư mật...: nói với NPC #R..#W, bấm tên Q, loại 1, (thêm mọi dòng loại trong kinds)
local function TalkR(chu, memo, aim, nowMs, kinds, noName)
    local target = Between(memo, "#R", "#W")
    local list = { TalkTarget(aim, target, "qb_r_" .. chu.id) }
    if not noName then
        table.insert(list, function() ClickName(chu) end)
        table.insert(list, function() ClickKind(1) end)
    end
    if kinds then
        table.insert(list, function() for _, k in ipairs(kinds) do ClickAllKind(k) end end)
    end
    table.insert(list, Close())
    Queue(list, nowMs)
    return "NOI_" .. tostring(target or "")
end

-- Vật phẩm Q trong túi theo tên icon (iAuto Class516.String_4, VD "TaskTools7_10") hoặc theo tên
local function BagFind(icon, nameGame)
    local ui = U()
    for i = 0, ui.BagMax() - 1 do
        local act = ui.BagAction(i)
        if ui.ActionId(act) > 0 then
            if nameGame and ui.BagItemName(act, i) == nameGame then return i, act end
            if icon then
                local ic = ""
                pcall(function() if act.GetIconName then ic = tostring(act:GetIconName() or "") end end)
                if ic == icon then return i, act end
            end
        end
    end
    return nil
end
local function UseTool(icon, nowMs)
    local st = ModQBang.State
    local slot, act = BagFind(icon, nil)
    if not slot then return false end
    if st.toolAt and nowMs - st.toolAt < 3000 then return true end
    st.toolAt = nowMs
    U().ActivateBagItem(act, slot)
    Log("Q bang: dùng vật phẩm Q " .. icon)
    return true
end

local function Fight(aim, nowMs)
    local st = ModQBang.State
    local sc = (aim.scene and aim.scene >= 0) and aim.scene or U().GetScene()
    __KL3D_OUT = nil
    pcall(U().FightStep, true, tonumber(C.BanKinh) or 15, sc, aim.x, aim.y, nowMs)
    local out = tostring(__KL3D_OUT or "")
    if out == "TRAIN" and U().IsMounted and U().IsMounted() and GAutoAdapter.Ride then
        -- tới bãi Q: xuống ngựa rồi mới đánh
        KL3DUI.SetAutoTrain(false)
        GAutoAdapter.Ride(false, nowMs)
        return "DANH_XUONG_NGUA"
    end
    if out == "TRAIN" then
        -- Đã tới bãi: quái Q (VD "Sơn Việt Tư Tế") là CObject_PlayerNPC đứng ở điểm INFOAIM.
        -- Bấm vào nó bằng hàm của game Player:TalkToNpc (= cú bấm chuột: quái thì đánh, NPC thì nói)
        -- để auto đánh đúng mục tiêu, không chỉ quái gần nhất; nhặt bọc bằng PlayerPackage:PickAllItem.
        if not st.fightAt or nowMs - st.fightAt >= 3000 then
            st.fightAt = nowMs
            local npc = U().NpcFind("", aim.x, aim.y, 6)
            if npc and Player and Player.TalkToNpc then
                pcall(function() Player:TalkToNpc(npc.sid) end)
                out = out .. "_" .. tostring(npc.name or "")
            end
            if U().PickAll then pcall(U().PickAll) end
            if U().NpcDialogOpen() then U().NpcClose() end
        end
    end
    return "DANH_" .. out
end

-- Q dạng đánh: nội dung có "cướp / đoạt lại / tiêu diệt / đánh bại ..." => đối tượng ở điểm là quái, không nói chuyện
ModQBang.FIGHT_KEYS = { "cướp", "đoạt lại", "tiêu diệt", "đánh bại", "trừng trị", "giết", "dạy dỗ", "thu phục" }

-- iAuto dạng có INFOAIM: tới điểm; có NPC trong 3 ô quanh điểm -> nói, tên Q, loại 1, bấm hết; không -> đánh.
-- iAuto tách NPC (Class506.IEnumerable_0) với quái (List_1); KL3D_FindNpc trả cả quái (cùng CObject_PlayerNPC)
-- nên: Q dạng đánh => đánh luôn; nói 2 lần không mở được hội thoại => coi là quái, chuyển sang đánh.
local function AimNpcOrFight(chu, aim, nowMs, tool, noKind1)
    local st = ModQBang.State
    local fightQ = st.curLow and HasAny(st.curLow, ModQBang.FIGHT_KEYS)
    local px, py = U().GetPos()
    local there = U().GetScene() == aim.scene and U().Dist(px, py, aim.x, aim.y) <= 8
    if there and not fightQ and (st.aimTalk or 0) < 2 then
        local npc = U().NpcFind("", aim.x, aim.y, 3)
        if npc then
            st.aimTalk = (st.aimTalk or 0) + 1
            KL3DUI.SetAutoTrain(false)
            local list = { TalkTarget(aim, "", "qb_a_" .. chu.id),
                function() st.aimTalk = 0 st.aimTalkOk = true end,
                function() ClickName(chu) end }
            if not noKind1 then table.insert(list, function() ClickKind(1) end) end
            table.insert(list, function() ClickAll() end)
            table.insert(list, Close())
            Queue(list, nowMs)
            return "NOI_NPC_DIEM_" .. tostring(npc.name or "")
        end
    end
    if tool and UseTool(tool, nowMs) then return "DUNG_" .. tool end
    return Fight(aim, nowMs)
end

local function Stop(why)
    local st = ModQBang.State
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    -- lần bật sau đếm lại 15 phút từ đầu (trạng thái Lua còn giữ trong game khi tắt/mở Auto)
    st.memoAt = nil st.lastMemo = nil st.aimTalk = 0
    Log("Q bang: DỪNG - ", why)
    return "QB_DUNG_" .. why
end

-- Hủy Q (iAuto Class512.method_40/41): Q khớp pred hoặc Q thất bại (biến 0 = 2), rồi bấm OK hộp xác nhận
local function Abandon(list, pred, why)
    local n = 0
    for _, m in ipairs(list) do
        if m.fail or pred(m) then
            pcall(function() DataPool:Mission_Abnegate_Popup(m.idx, m.name) end)
            n = n + 1
            Log("Q bang: hủy Q (" .. why .. "): ", m.name)
        end
    end
    -- iAuto bấm OK ở hộp MessageBox_Self; Kiếm Long chưa dò tên hộp => thử hàm toàn cục nếu có
    Call("MessageBox_Self_OK_Clicked")
    return n
end

-- Mua ở shop NPC đang mở (EnumAction(i, "boothitem")): món thoả matchFn
local function BuyBooth(matchFn)
    for i = 0, 59 do
        local ok, act = pcall(EnumAction, i, "boothitem")
        if not ok or act == nil then break end
        if U().ActionId(act) > 0 then
            local nm = ""
            pcall(function() nm = tostring(act:GetName() or "") end)
            if nm ~= "" and matchFn(nm) then
                if U().ClickAction(act, "Sub") then return nm end
            end
        end
    end
    return nil
end

-- Hà Sinh Tài (Lạc Dương 95,152): mua món #Y..# (iAuto: đúng tên)
local function BuyHST(memo, nowMs)
    local want = Between(memo, "#Y", "#")
    if not C.TuMua then return Stop("CAN_MUA_HA_SINH_TAI(" .. tostring(want) .. ")") end
    if not want or want == "" then return "HST_KHONG_DOC_DUOC_TEN_MON" end
    local h = ModQBang.HA_SINH_TAI
    KL3DUI.SetAutoTrain(false)
    Queue({
        function(n) if TalkAt(h.x, h.y, h.scene, U().ToGame(h.name), n, "qb_hst") == "OPEN" then return nil end return "WAIT" end,
        function() ClickWhere(function(o) return HasAny(U().GL(o.text), { "mua", "cửa hàng", "giao dịch" }) end) end,
        function()
            local got = BuyBooth(function(nm) return nm == want end)
            if got then Log("Q bang: đã mua ở Hà Sinh Tài: ", got) else Log("Q bang: Hà Sinh Tài không có món: ", want) end
        end,
        Close(),
    }, nowMs)
    return "HST_MUA"
end

-- Tìm / Đáp đúng: hủy Q (ô "Hủy Q Bang Nguyên Liệu") hoặc lật 11 trang Thương hội tìm món có tên trong Q rồi mua
local function Tim(chu, m, list, nowMs)
    if C.HuyNguyenLieu then
        Abandon(list, function(x) return x.idx == m.idx end, "nguyên liệu")
        return "HUY_Q_NGUYEN_LIEU"
    end
    if not C.TuMua then return Stop("TIM_MUA_THUONG_HOI_LAM_TAY") end
    local s = ModQBang.SHOP_TIM
    local memo = m.memo
    local steps = {}
    KL3DUI.SetAutoTrain(false)
    for page = 1, s.pages do
        local pg = page
        table.insert(steps, function(n) if TalkAt(s.x, s.y, s.scene, "", n, "qb_tim", 3) == "OPEN" then return nil end return "WAIT" end)
        table.insert(steps, function() ClickScript(s.script, s.opt) end)
        table.insert(steps, function() local o = Options()[pg + 1] if o then ClickO(o) end end)
        table.insert(steps, function()
            local got = BuyBooth(function(nm) return string.find(memo, nm, 1, true) ~= nil end)
            if got then Log("Q bang: đã mua ở Thương hội (trang " .. pg .. "): ", got) U().NpcClose() return "STOP" end
        end)
        table.insert(steps, Close())
    end
    table.insert(steps, function() Log("Q bang: Thương hội không có món của Q: ", Clean(memo)) end)
    Queue(steps, nowMs)
    return "TIM_THUONG_HOI"
end

-- ---------------------------------------------------------------------------
-- Từng chữ (iAuto Class106.method_7..14). Tham số: chu, m (Q trong sổ), memo (đã Clean), low (viết thường),
-- aim (INFOAIM hoặc nil), list (cả sổ), nowMs. Done/None đã xử lý chung ở Cycle.
-- ---------------------------------------------------------------------------
local H = {}
local function GiverAll(chu, nowMs, tag, withK1)
    local steps = { function() ClickName(chu) end }
    if withK1 then table.insert(steps, function() ClickKind(1) end) end
    table.insert(steps, function() ClickAll() end)
    return AtGiver(chu, steps, nowMs, tag)
end

-- Nha - Xây Dựng (method_10)
H.XayDung = function(chu, m, memo, low, aim, list, nowMs)
    if aim and (HasAny(low, { "thư mật" }) or StartsAny(low, { "đi đến", "mật tín", "đến" })) then
        return TalkR(chu, memo, aim, nowMs, { 10 })
    end
    if aim then return AimNpcOrFight(chu, aim, nowMs, "TaskTools7_10") end
    if HasAny(low, { "hộ tống" }) then return GiverAll(chu, nowMs, "HO_TONG", false) end
    if StartsAny(low, { "tìm" }) then return GiverAll(chu, nowMs, "TIM_NPC_NHA", false) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    return "KHONG_RO_DANG"
end

-- Nha - Nghiên Cứu (method_9)
H.NghienCuu = function(chu, m, memo, low, aim, list, nowMs)
    if StartsAny(low, { "tìm" }) and not aim then return Tim(chu, m, list, nowMs) end
    if StartsAny(low, { "tìm" }) and aim then
        if UseTool("TaskTools7_11", nowMs) then return "DUNG_TaskTools7_11" end
        return Fight(aim, nowMs)
    end
    if aim and (StartsAny(low, { "lấy", "mật thư", "nhận được", "mật tín", "đến" }) or HasAny(low, { "thư mật" })) then
        return TalkR(chu, memo, aim, nowMs)
    end
    local _, _, x501, y501 = string.find(memo, "(%d+),(%d+),501$")
    if x501 then
        if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
        local px, py = U().GetPos()
        if U().Dist(px, py, tonumber(x501), tonumber(y501)) > 3 then
            local _, s = GAutoAdapter.MoveTo(tonumber(x501), tonumber(y501), U().GetScene(), nowMs, 3)
            return "DI_501_" .. tostring(s)
        end
        if UseTool("TaskTools7_15", nowMs) then return "DUNG_TaskTools7_15" end
        return "CHO_501"
    end
    if HasAny(low, { "đầu mối", "manh mối" }) then
        if UseTool("TaskTools7_15", nowMs) then return "DUNG_TaskTools7_15" end
        return "MANH_MOI_KHONG_CO_VAT_PHAM"
    end
    if HasAny(low, { "hộ tống" }) then return GiverAll(chu, nowMs, "HO_TONG", true) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    if UseTool("TaskTools7_11", nowMs) then return "DUNG_TaskTools7_11" end
    return "KHONG_RO_DANG"
end

-- Công - Công Trình (method_8)
H.CongTrinh = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "lấy", "đem" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "diệt" }) and HasAny(low, { "tất cả" }) then return GiverAll(chu, nowMs, "DIET_TAT_CA_VE_NPC", true) end
    if StartsAny(low, { "tìm" }) and not aim then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    return "KHONG_RO_DANG"
end

-- Lật - Phát Triển (method_11)
H.PhatTrien = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "lấy", "đem" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "hộ tống", "bảo hộ" }) then return GiverAll(chu, nowMs, "HO_TONG", true) end
    if (StartsAny(low, { "tìm" }) and not aim) or StartsAny(low, { "đáp đúng" }) then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    return "KHONG_RO_DANG"
end

-- Trường - Khuếch Trương (method_12)
H.KhuyechTruong = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "lấy", "sau đó" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and ModQBang.KT_TALK_SCENES[aim.scene] then return TalkR(chu, memo, aim, nowMs, { 10 }, true) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "hộ tống", "chỉ điểm", "help train" }) then return GiverAll(chu, nowMs, "HO_TONG_DE_TU", true) end
    if StartsAny(low, { "tìm", "đáp đúng" }) then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    return "KHONG_RO_DANG"
end

-- Thư - Kỹ Thuật (method_13)
H.KyThuat = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "lấy", "đem" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "tiêu diệt tất cả", "thư các" }) then return GiverAll(chu, nowMs, "DIET_TAT_CA_VE_NPC", true) end
    if (StartsAny(low, { "tìm" }) and not aim) or StartsAny(low, { "đáp đúng" }) then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    return "KHONG_RO_DANG"
end

-- Thương - Thương Nghiệp (method_14)
H.ThuongNghiep = function(chu, m, memo, low, aim, list, nowMs)
    if string.find(memo, "95,152", 1, true) then return BuyHST(memo, nowMs) end
    local soSach = BagFind(nil, U().ToGame("Sổ Sách"))
    if aim and StartsAny(low, { "thông báo" }) then
        if soSach then return "CO_SO_SACH" end
        return TalkR(chu, memo, aim, nowMs)
    end
    if aim and string.find(memo, U().ToGame("#YSổ Sách#W"), 1, true) then
        if soSach then return "CO_SO_SACH" end
        return Fight(aim, nowMs)
    end
    if HasAny(low, { "mục dịch" }) and not StartsAny(low, { "tìm" }) then return GiverAll(chu, nowMs, "MOC_DICH", true) end
    if aim then return AimNpcOrFight(chu, aim, nowMs, "TaskTools7_10", true) end
    if StartsAny(low, { "tìm" }) then return Tim(chu, m, list, nowMs) end
    return "KHONG_RO_DANG"
end

-- Binh - Quốc Phòng (method_7)
local function QuocPhong(chu, m, list, nowMs)
    local st = ModQBang.State
    if C.HuyQP600032 and m and m.id == 600032 then
        Abandon(list, function(x) return x.id == 600032 end, "Binh 600032")
        return "HUY_600032"
    end
    -- Done: bấm loại 2 -> Continue(1) -> Complete(1); loại 3 -> Continue(1) -> Complete(1)
    if m and m.done then
        KL3DUI.SetAutoTrain(false)
        if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
        Queue({
            TalkGiver(chu),
            function() ClickKind(2) end,
            function() Call("QuestFrameMissionContinue", 1) end,
            function() Call("QuestFrameMissionComplete", 1) end,
            function() ClickKind(3) end,
            function() Call("QuestFrameMissionContinue", 1) end,
            function() Call("QuestFrameMissionComplete", 1) end,
            Close(),
        }, nowMs)
        st.qp = nil
        return "TRA"
    end
    -- None: bấm mọi dòng loại 1 rồi mọi dòng loại 3 (iAuto không bấm Accept)
    if not m then
        KL3DUI.SetAutoTrain(false)
        if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
        if CountMiss(chu) then return "HET_LUOT_CHU" end
        Queue({ TalkGiver(chu), function() ClickAllKind(1) end, function() ClickAllKind(3) end, Close() }, nowMs)
        st.qp = nil
        return "NHAN"
    end
    -- 600031 Tuần La: dùng "Tuần La Lệnh", đọc [a,b,c] (x=b, y=c) hoặc [x,y]; điểm ở thành bang (scene 501)
    if m.id == 600031 then
        local slot, act = BagFind(nil, U().ToGame("Tuần La Lệnh"))
        if st.qp then
            if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
            local px, py = U().GetPos()
            if U().Dist(px, py, st.qp.x, st.qp.y) > 3 then
                local _, s = GAutoAdapter.MoveTo(st.qp.x, st.qp.y, U().GetScene(), nowMs, 3)
                return "TUAN_LA_DI_" .. tostring(s)
            end
            if slot and not st.qpUsedAt then st.qpUsedAt = nowMs U().ActivateBagItem(act, slot) return "TUAN_LA_DUNG_LENH" end
            local r = Fight({ x = st.qp.x, y = st.qp.y, scene = U().GetScene() }, nowMs)
            if st.qpUsedAt and nowMs - st.qpUsedAt > 60000 then st.qp = nil st.qpUsedAt = nil end
            return r
        end
        if not slot then return Stop("THIEU_TUAN_LA_LENH") end
        if not st.tllAt or nowMs - st.tllAt > 3000 then
            st.tllAt = nowMs
            U().ActivateBagItem(act, slot)
            return "TUAN_LA_DOC_LENH"
        end
        local txt = ""
        for _, o in ipairs(Options()) do txt = txt .. o.text end
        local inner = Between(txt, "%[", "%]") or txt
        local nums = {}
        for v in string.gfind(inner, "(%d+)") do table.insert(nums, tonumber(v)) end
        if table.getn(nums) >= 3 then st.qp = { x = nums[2], y = nums[3] }
        elseif table.getn(nums) == 2 then st.qp = { x = nums[1], y = nums[2] } end
        U().NpcClose()
        if st.qp then st.qpUsedAt = nil return "TUAN_LA_TOA_DO_" .. st.qp.x .. "_" .. st.qp.y end
        return "TUAN_LA_CHUA_DOC_DUOC"
    end
    local aim = ParseAim(m.memo)
    if not aim then return "QP_CHUA_CO_TOA_DO" end
    if aim.scene == 501 and not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
    if m.id == 600044 then return Fight(aim, nowMs) end
    -- 600032: loại 10 hoặc 2; 600034: loại 10; 600033: loại 2 - nói với NPC gần điểm nhất
    local kinds = (m.id == 600034) and { 10 } or ((m.id == 600033) and { 2 } or { 10, 2 })
    KL3DUI.SetAutoTrain(false)
    Queue({
        TalkTarget(aim, "", "qb_qp"),
        function() for _, k in ipairs(kinds) do if ClickKind(k) then return end end end,
        Close(),
    }, nowMs)
    return "QP_NOI_" .. m.id
end

-- Phó bản riêng của Q (scene TLBB của iAuto)
local function Special(chu, sp, nowMs)
    local st = ModQBang.State
    local scene = U().GetScene()
    local px, py = U().GetPos()
    if sp.talk then
        if U().NpcDialogOpen() then ClickAll() U().NpcClose() return "PB_BAM_HET" end
        local npc = U().NpcFind("", px, py, 20)
        if npc and (not st.pbTalkAt or nowMs - st.pbTalkAt > 5000) then
            st.pbTalkAt = nowMs
            U().NpcTalk(npc, nowMs, "qb_pb")
            return "PB_NOI_NPC"
        end
    end
    if sp.detu then
        if U().NpcDialogOpen() then ClickKind(10) U().NpcClose() end
        if not st.detuAt or nowMs - st.detuAt > 10000 then
            st.detuAt = nowMs
            local npc = U().NpcFind(U().ToGame("đệ tử"), px, py, 20)
            if npc then U().NpcTalk(npc, nowMs, "qb_detu") end
        end
    end
    local w = sp.walk and sp.walk[1]
    if sp.walk and table.getn(sp.walk) > 1 then
        st.pbWalk = st.pbWalk or 1
        local p = sp.walk[st.pbWalk]
        if U().Dist(px, py, p[1], p[2]) <= 4 then st.pbWalk = (st.pbWalk == 1) and 2 or 1 end
        w = sp.walk[st.pbWalk]
    end
    if w then return "PB_" .. Fight({ x = w[1], y = w[2], scene = scene }, nowMs) end
    return "PB_" .. Fight({ x = px, y = py, scene = scene }, nowMs)
end

-- ---------------------------------------------------------------------------
-- Thứ tự chạy: C.Order lọc theo C.Chu
-- ---------------------------------------------------------------------------
local function OrderedChu()
    local out = {}
    local seen = {}
    local order = C.Order
    if not order or table.getn(order) == 0 then order = ModQBang.DEFAULT_ORDER end
    for _, id in ipairs(order) do
        local c = CHU_BY_ID[id]
        if c and C.Chu[id] and not seen[id] then table.insert(out, c) seen[id] = true end
    end
    return out
end

-- Xem nhanh (không thao tác): Q nào trong sổ khớp chữ nào, thứ tự chạy
function ModQBang.Scan()
    local out = {}
    local list = ReadMissions()
    for _, chu in ipairs(ModQBang.CHU) do
        local m = MissionOf(chu, list)
        if m then
            local aim = ParseAim(m.memo)
            table.insert(out, chu.id .. ":id=" .. m.id .. (m.done and ":XONG" or "") .. (m.fail and ":THAT_BAI" or "")
                .. (aim and (":aim=" .. aim.x .. "," .. aim.y .. "," .. aim.scene) or ""))
        end
    end
    local ord = {}
    local outSt = ModQBang.State.out or {}
    for _, c in ipairs(OrderedChu()) do table.insert(ord, c.id .. (outSt[c.id] and "(het)" or "")) end
    return "scene=" .. tostring(U().GetScene()) .. " city=" .. tostring(InCity(U().GetScene())) .. " missions=" .. table.getn(list)
        .. " thu_tu=" .. table.concat(ord, ">") .. " " .. table.concat(out, " ; ")
end

function ModQBang.Reset()
    ModQBang.State = {}
    Log("Q bang: đã xoá trạng thái.")
end

local StepInner
-- Ghi log mỗi khi trạng thái đổi (bỏ qua QB_THAO_TAC) + nội dung Q mới, để đọc LoiDuLieu.txt biết Q bang kẹt ở bước nào.
function ModQBang.Step(nowMs)
    local s = tostring(StepInner(nowMs))
    -- Lộ trình liên map kẹt 4 lần (dữ liệu cổng không khớp Kiếm Long): dừng, không chạy lung tung
    if string.find(s, "KET_LO_TRINH", 1, true) then
        local px, py = U().GetPos()
        s = Stop("KET_LO_TRINH tai map " .. tostring(U().GetScene()) .. " (" .. math.floor(px) .. "," .. math.floor(py) .. ")")
    end
    local st = ModQBang.State
    local n = tonumber(nowMs) or 0
    -- tối đa 1 dòng / 3 s để trạng thái đánh quái/di chuyển đổi liên tục không làm đầy log (QB_DUNG_* luôn ghi)
    if s ~= "QB_THAO_TAC" and s ~= st.lastLogStatus
       and (n - (st.lastLogAt or -100000) >= 3000 or string.find(s, "QB_DUNG", 1, true)) then
        st.lastLogStatus = s
        st.lastLogAt = n
        Log("Q bang: ", s)
    end
    return s
end

StepInner = function(nowMs)
    nowMs = tonumber(nowMs) or 0
    local st = ModQBang.State
    -- Auto vừa bật lại / mở lại (hơn 30 s không chạy bước nào, hoặc đồng hồ GUI quay lại): đếm lại 15 phút
    if not st.stepAt or nowMs < st.stepAt or nowMs - st.stepAt > 30000 then
        st.memoAt = nowMs st.aimTalk = 0 st.q = nil
    end
    st.stepAt = nowMs
    if not C.Enabled then st.stepAt = nil return "QB_TAT" end
    if U().IsDead() then return Stop("CHET") end

    -- vừa bấm "Vào thành": ghi nhớ scene thành bang
    local scene = U().GetScene()
    if st.waitCityFrom and scene ~= st.waitCityFrom and scene >= 0 then
        st.cityScene = scene
        st.waitCityFrom = nil
        Log("Q bang: đã vào thành bang (scene " .. scene .. ")")
    end

    if RunQueue(nowMs) then return "QB_THAO_TAC" end

    local chus = OrderedChu()
    if table.getn(chus) == 0 then return "QB_CHUA_CHON_CHU" end
    st.out = st.out or {}
    st.tries = st.tries or {}
    local chu = nil
    for _, c in ipairs(chus) do if not st.out[c.id] then chu = c break end end
    if not chu then return Stop("HET_LUOT") end

    local list = ReadMissions()
    -- Q thất bại: iAuto chỉ hủy khi bật 1 trong 2 ô hủy
    if (C.HuyNguyenLieu or C.HuyQP600032) and (not st.failAt or nowMs - st.failAt > 5000) then
        for _, m in ipairs(list) do
            if m.fail then
                st.failAt = nowMs
                Abandon(list, function() return false end, "thất bại")
                return "QB_HUY_Q_THAT_BAI"
            end
        end
    end

    -- Phó bản riêng của Q
    local sp = ModQBang.SPECIAL[scene]
    if sp and sp[chu.id] then return "QB_" .. chu.id .. "_" .. Special(chu, sp[chu.id], nowMs) end

    local m = MissionOf(chu, list)
    if m then
        st.tries[chu.id] = 0
        if m.memo ~= st.lastMemo then
            st.lastMemo = m.memo st.memoAt = nowMs st.qp = nil st.toolAt = nil st.aimTalk = 0
            Log("Q bang: Q " .. chu.ten .. " (id " .. tostring(m.id) .. (m.done and ", XONG" or "") .. "): ", Clean(m.memo))
        end
        if nowMs - (st.memoAt or nowMs) > 900000 then
            -- Không tự hủy: hủy Q bang thì 15 phút không nhận lại được
            return Stop("QUA_15_PHUT_CUNG_1_Q(" .. chu.id .. " id " .. tostring(m.id) .. ")")
        end
    end

    if chu.id == "QuocPhong" then return "QB_QuocPhong_" .. QuocPhong(chu, m, list, nowMs) end
    if not m or m.done then return "QB_" .. chu.id .. "_" .. Cycle(chu, m, nowMs) end

    local memo = Clean(m.memo)
    local low = U().GL(memo)
    local aim = ParseAim(m.memo)
    st.curLow = low
    return "QB_" .. chu.id .. "_" .. tostring(H[chu.id](chu, m, memo, low, aim, list, nowMs))
end

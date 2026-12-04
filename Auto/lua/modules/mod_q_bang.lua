-- ============================================================================
-- Nhiệm vụ Bang hội theo "chữ" (8 công trình thành bang) - DEMO theo iAuto (Class106 method_7..14).
-- Sandy 05/12: làm cả 8 chữ, 1 nhân vật 1 lúc, cài riêng; chết thì dừng Auto Q; KHÔNG mua ở Hà Sinh Tài (TODO).
-- Mọi mục Sandy trả lời "tham khảo iAuto" là DEMO: toạ độ NPC, cách nhận/trả, Thương hội, đáp câu hỏi,
-- chỉ điểm đệ tử, hộ tống, quy tắc hủy (chỉ Quốc Phòng 600032 như iAuto).
--
-- Đường Core / Lua (nguyên tắc dự án: ưu tiên Core):
--   * Tìm NPC theo tên/toạ độ: Core KL3D_FindNpc (KL3DUI.NpcFind).
--   * Mở hội thoại: Player:TalkToNpc của game (Lua) - Core KL3D_TalkNpc gửi mã client, server không trả lời.
--   * Bấm dòng / nhận / trả: QuestFrameOptionClicked / QuestFrameMission* / QuestFrameAcceptClicked (Lua của game,
--     chưa có hàm C++ riêng đáng gọi; nếu cần sẽ dò gói CGEventRequest/CGMission* như CGShopSell).
--   * Sổ nhiệm vụ: DataPool:GetPlayerMission_* (Lua của game).
--   * Đánh quái: auto-train của game (KL3DUI.FightStep) với cấu hình hiện tại của nhân vật.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModQBang = ModQBang or {}
ModQBang.Config = ModQBang.Config or {}
local C = ModQBang.Config
if C.Enabled == nil then C.Enabled = false end
C.Chu = C.Chu or {}            -- C.Chu.XayDung = true ...
if C.HuyQP600032 == nil then C.HuyQP600032 = false end
C.CityScene = C.CityScene or -1  -- -1 = tự học khi vào thành
if C.MuaHaSinhTai == nil then C.MuaHaSinhTai = false end -- TODO (Sandy 05/12: chưa bật)
ModQBang.QB_VER = "QB-1 demo iAuto (05/12)"

ModQBang.State = ModQBang.State or {}
local function U() return KL3DUI end
local function Log(msg) if GAutoAdapter and GAutoAdapter.Log then GAutoAdapter.Log(msg) end end

-- ---------------------------------------------------------------------------
-- Dữ liệu 8 chữ (DEMO: toạ độ trong thành bang lấy theo iAuto bản TLBB)
-- keys: tên nhiệm vụ trong sổ (UTF-8, đổi sang mã game khi so); ms: mã chuỗi #{MS_CL_xx}
-- ---------------------------------------------------------------------------
ModQBang.CHU = {
    { id = "XayDung",       chu = "Nha",    ten = "Xây Dựng",      keys = { "ây dựng" },                       ms = "MS_CL_106", x = 100, y = 55, cont = 1 },
    { id = "NghienCuu",     chu = "Nha",    ten = "Nghiên Cứu",    keys = { "nghiên cứu" },                    ms = "MS_CL_142", x = 100, y = 55, cont = 1 },
    { id = "KhuyechTruong", chu = "Trường", ten = "Khuếch Trương", keys = { "mở rộng", "khuếch trương", "khuyếch trương" }, ms = "MS_CL_33", x = 148, y = 96, cont = 1 },
    { id = "ThuongNghiep",  chu = "Thương", ten = "Thương Nghiệp", keys = { "thương nghiệp", "nhiệm vụ chợ" },  ms = "MS_CL_26",  x = 46,  y = 91, cont = 1, npc = "Mộc Dịch", twice = true },
    { id = "CongTrinh",     chu = "Công",   ten = "Công Trình",    keys = { "công trình" },                    ms = "MS_CL_01",  x = 66,  y = 55, cont = 0 },
    { id = "KyThuat",       chu = "Thư",    ten = "Kỹ Thuật",      keys = { "kỹ thuật", "khoa kỹ" },           ms = "MS_CL_21",  x = 74,  y = 93, cont = 1 },
    { id = "PhatTrien",     chu = "Lật",    ten = "Phát Triển",    keys = { "phát triển" },                    ms = "MS_CL_13",  x = 129, y = 99, cont = 1 },
    { id = "QuocPhong",     chu = "Binh",   ten = "Quốc Phòng",    keys = {},                                  ms = "",          x = 135, y = 50, cont = 1, npc = "Võ Đại Uy",
      ids = { 600031, 600032, 600033, 600034, 600044 } },
}

-- NPC vào thành bang ở 3 thành chính (iAuto: bản thường + bản phụ)
ModQBang.GATE = {
    [0] = { { x = 237, y = 236, name = "Phạm Thuần Nhân" }, { x = 140, y = 95, name = "Phạm Thuần Nhân" } },
    [1] = { { x = 322, y = 264, name = "" },                { x = 224, y = 184, name = "Phạm Thuần Tuý" } },
    [2] = { { x = 179, y = 121, name = "Phạm Thuần Lễ" },   { x = 182, y = 118, name = "Bang Hội" } },
}
-- Nơi tìm mua đồ (Thương hội / Tiền Trang) của dạng "Tìm" - iAuto: (65,40) scene 224, script 181000 dòng 4
ModQBang.SHOP_TIM = { x = 65, y = 40, scene = 224, script = 181000, opt = 4 }
ModQBang.HA_SINH_TAI = { x = 95, y = 152, scene = 0, name = "Hà Sinh Tài" }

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
local function StartsAny(lowText, list)
    for _, w in ipairs(Keys(list)) do
        if w ~= "" and string.find(lowText, w, 1, true) == 1 then return true end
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
            table.insert(out, { idx = i, name = tostring(name), memo = tostring(memo or ""), id = id, done = (v0 == 1) })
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

-- Bỏ khoảng trắng + mã màu đầu câu (#W, #R, #Y, #r ...) để nhận dạng chữ đầu như iAuto.
local function Clean(memo)
    local s = memo or ""
    for _ = 1, 10 do
        s = string.gsub(s, "^%s+", "")
        if string.sub(s, 1, 1) == "#" and string.find(string.sub(s, 2, 2), "%a") then
            s = string.sub(s, 3)
        else
            break
        end
    end
    return s
end

local function ParseAim(memo)
    local _, _, x, y, sc = string.find(memo or "", "{_INFOAIM(%-?%d+),(%-?%d+),(%-?%d+)")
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
    return scene >= 501 and scene <= 545  -- iAuto: dải scene thành bang của TLBB
end

-- Hàng đợi thao tác cách nhau ~1 s (thay cho Thread.Sleep(999) của iAuto)
local function Queue(list, nowMs)
    local st = ModQBang.State
    st.q = list
    st.qi = 1
    st.qAt = nowMs
end
local function RunQueue(nowMs)
    local st = ModQBang.State
    if not st.q then return false end
    if nowMs < (st.qAt or 0) then return true end
    local f = st.q[st.qi]
    if not f then st.q = nil return false end
    local okc, wait = pcall(f, nowMs)
    if not okc then Log("Q bang: lỗi thao tác " .. tostring(wait)) st.q = nil return false end
    if wait == "WAIT" then st.qAt = nowMs + 400 return true end
    st.qi = st.qi + 1
    st.qAt = nowMs + 1000
    return true
end

local function Options() return U().NpcOptions() end
local function ClickWhere(pred)
    for _, o in ipairs(Options()) do
        if pred(o) then U().NpcClick(o.i, o.script, o.opt) return true end
    end
    return false
end
local function ClickText(list, extra)
    return ClickWhere(function(o)
        local low = U().GL(o.text)
        return HasAny(low, list) or (extra and extra ~= "" and string.find(o.text, extra, 1, true))
    end)
end
local function ClickKind(k) return ClickWhere(function(o) return tonumber(o.kind) == k end) end
local function ClickScript(sc, op) return ClickWhere(function(o) return o.script == sc and o.opt == op end) end
local function ClickAll() for _, o in ipairs(Options()) do U().NpcClick(o.i, o.script, o.opt) end end
local function G(name) local f = _G[name] return type(f) == "function" and f or nil end
local function Call(name, a) local f = G(name) if f then pcall(f, a) end end

-- Chạy tới (x,y,scene) rồi mở hội thoại NPC (tên rỗng = NPC gần điểm nhất). Trả "OPEN" | trạng thái đang đi.
local function TalkAt(x, y, scene, name, nowMs, key)
    if U().NpcDialogOpen() then return "OPEN" end
    local px, py = U().GetPos()
    local cur = U().GetScene()
    if cur ~= scene or U().Dist(px, py, x, y) > 4 then
        local _, st = GAutoAdapter.MoveTo(x, y, scene, nowMs, 3)
        if st ~= "ARRIVED" then return "DI_" .. tostring(st) end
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
    st.beforeCity = scene
    if ClickText({ "vào thành" }, "BHCS_090219_07") then
        st.waitCityFrom = scene
        return "VAO_THANH"
    end
    U().NpcClose()
    return "GATE_KHONG_CO_DONG_VAO_THANH"
end

-- ---------------------------------------------------------------------------
-- Nhận / trả ở NPC của chữ (iAuto: nhánh Done/None)
-- ---------------------------------------------------------------------------
local function GiverCycle(chu, nowMs)
    local scene = U().GetScene()
    local key = "qb_" .. chu.id
    local nm = chu.npc and U().ToGame(chu.npc) or ""
    local function talk(n)
        local r = TalkAt(chu.x, chu.y, scene, nm, n, key)
        if r == "OPEN" then return nil end
        return "WAIT"
    end
    if chu.ids then -- Quốc Phòng
        Queue({
            talk,
            function() ClickKind(2) end,
            function() Call("QuestFrameMissionContinue", 1) end,
            function() Call("QuestFrameMissionComplete", 1) end,
            function() ClickKind(3) end,
            function() Call("QuestFrameMissionContinue", 1) end,
            function() Call("QuestFrameMissionComplete", 1) end,
            function() U().NpcClose() end,
            talk,
            function() ClickKind(1) end,
            function() ClickKind(3) end,
            function() Call("QuestFrameAcceptClicked") end,
            function() U().NpcClose() end,
        }, nowMs)
        return
    end
    local function pick() if not ClickText(chu.keys, chu.ms) then return nil end ClickKind(1) end
    local list = {
        talk, pick,
        function() Call("QuestFrameMissionContinue", chu.cont) end,
        function() Call("QuestFrameMissionComplete", 0) end,
        function() U().NpcClose() end,
        talk, pick,
    }
    if chu.twice then table.insert(list, pick) end
    table.insert(list, function() Call("QuestFrameAcceptClicked") end)
    table.insert(list, function() U().NpcClose() end)
    Queue(list, nowMs)
end

-- Nói với NPC #R..#W tại INFOAIM rồi bấm dòng nhiệm vụ (dạng B/C/Thông báo)
local function TalkTarget(chu, aim, npcName, nowMs, kinds)
    local key = "qb_t_" .. chu.id
    Queue({
        function(n)
            if TalkAt(aim.x, aim.y, aim.scene, npcName or "", n, key) == "OPEN" then return nil end
            return "WAIT"
        end,
        function()
            if not ClickText(chu.keys, chu.ms) then ClickKind(1) end
            ClickKind(1)
            for _, k in ipairs(kinds or {}) do ClickKind(k) end
        end,
        function() Call("QuestFrameMissionContinue", 1) end,
        function() U().NpcClose() end,
    }, nowMs)
end

local function Fight(aim, nowMs)
    local sc = (aim.scene and aim.scene >= 0) and aim.scene or U().GetScene()
    __KL3D_OUT = nil
    pcall(U().FightStep, true, 15, sc, aim.x, aim.y, nowMs)
    return "DANH_" .. tostring(__KL3D_OUT or "")
end

local function Stop(why)
    local st = ModQBang.State
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    Log("Q bang: DỪNG - " .. why)
    return "QB_DUNG_" .. why
end

local function BagSlotByName(nameGame)
    local ui = U()
    for i = 0, ui.BagMax() - 1 do
        local act = ui.BagAction(i)
        if ui.ActionId(act) > 0 and ui.BagItemName(act, i) == nameGame then return i, act end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Q đang làm: tách dạng theo chữ đầu câu / từ khoá (iAuto)
-- ---------------------------------------------------------------------------
local function DoProgress(chu, m, nowMs)
    local st = ModQBang.State
    local memo = m.memo
    local low = U().GL(Clean(memo))
    local aim = ParseAim(memo)
    local target = Between(memo, "#R", "#W")

    -- Hà Sinh Tài: chưa bật (Sandy 05/12) - TODO: mua món #Y..# ở NPC Hà Sinh Tài (Lạc Dương 95,152)
    if HasAny(U().GL(memo), { "hà sinh tài" }) or string.find(memo, "95,152", 1, true) then
        if not C.MuaHaSinhTai then return Stop("CAN_MUA_HA_SINH_TAI(" .. tostring(Between(memo, "#Y", "#")) .. ")") end
    end

    if chu.ids then -- Quốc Phòng
        if m.id == 600032 and C.HuyQP600032 then
            pcall(function() DataPool:Mission_Abnegate_Popup(m.idx, m.name) end)
            Log("Q bang: hủy Quốc Phòng 600032 (tuỳ chọn iAuto)")
            return "QP_HUY_600032"
        end
        if m.id == 600031 then
            if st.qpAim then
                return Fight(st.qpAim, nowMs)
            end
            local slot, act = BagSlotByName(U().ToGame("Tuần La Lệnh"))
            if not slot then return Stop("THIEU_TUAN_LA_LENH") end
            if not st.tllAt or nowMs - st.tllAt > 3000 then
                st.tllAt = nowMs
                U().ActivateBagItem(act, slot)
                return "QP_DUNG_TUAN_LA_LENH"
            end
            local txt = ""
            for _, o in ipairs(Options()) do txt = txt .. o.text end
            local _, _, a, b = string.find(txt, "%[(%d+),(%d+)")
            if a then st.qpAim = { x = tonumber(a), y = tonumber(b), scene = U().GetScene() } end
            return "QP_DOC_TOA_DO"
        end
        if m.id == 600044 then return Fight(aim or { x = chu.x, y = chu.y, scene = U().GetScene() }, nowMs) end
        if aim then
            local k = (m.id == 600034) and { 10 } or ((m.id == 600033) and { 2 } or { 10, 2 })
            TalkTarget(chu, aim, "", nowMs, k)
            return "QP_NOI_CHUYEN"
        end
        return "QP_CHO"
    end

    -- Thương Nghiệp riêng
    if chu.id == "ThuongNghiep" then
        if StartsAny(low, { "thông báo" }) and aim then TalkTarget(chu, aim, target, nowMs) return "TN_THONG_BAO" end
        if string.find(memo, U().ToGame("#YSổ Sách#W"), 1, true) and aim then return Fight(aim, nowMs) end
        if HasAny(low, { "mục dịch", "mộc dịch" }) and not StartsAny(low, { "tìm" }) then GiverCycle(chu, nowMs) return "TN_MOC_DICH" end
    end

    -- B / C: Lấy / Đem / Sau đó / thư mật / Mật tín / Đến / Nhận được -> nói với NPC #R..#W
    if aim and (StartsAny(low, { "lấy", "đem", "sau đó", "đi đến", "đến", "mật tín", "mật thư", "nhận được" }) or HasAny(low, { "thư mật" })) then
        TalkTarget(chu, aim, target, nowMs, { 10 })
        return "NOI_" .. tostring(target or "")
    end
    -- D: Từ ... / Tiêu diệt tất cả -> đánh hết tại điểm
    if aim and (StartsAny(low, { "từ" }) or (HasAny(low, { "diệt" }) and HasAny(low, { "tất cả" }))) then
        return Fight(aim, nowMs)
    end
    -- G: Hộ tống / Bảo hộ (DEMO: như iAuto - nói với NPC của chữ, bấm hết dòng)
    if HasAny(low, { "hộ tống", "bảo hộ" }) then
        Queue({
            function(n) if TalkAt(chu.x, chu.y, U().GetScene(), "", n, "qb_ht") == "OPEN" then return nil end return "WAIT" end,
            function() ClickText(chu.keys, chu.ms) end,
            function() ClickAll() end,
        }, nowMs)
        return "HO_TONG_DEMO"
    end
    -- I: chỉ điểm đệ tử (DEMO)
    if HasAny(low, { "chỉ điểm", "help train" }) then
        return Stop("CHI_DIEM_DE_TU_DEMO_LAM_TAY")
    end
    -- F / H: Tìm (không INFOAIM) / Đáp đúng (DEMO: mở Thương hội như iAuto, chưa tự mua)
    if (StartsAny(low, { "tìm" }) and not aim) or StartsAny(low, { "đáp đúng" }) then
        if m.done then return "XONG" end
        local s = ModQBang.SHOP_TIM
        if not st.timOpened then
            if TalkAt(s.x, s.y, s.scene, "", nowMs, "qb_tim") ~= "OPEN" then return "TIM_DI" end
            ClickScript(s.script, s.opt)
            st.timOpened = true
            Log("Q bang (demo): đã mở Thương hội cho Q \"" .. Clean(memo) .. "\" - chưa tự mua, hãy mua tay.")
            return "TIM_MO_THUONG_HOI"
        end
        return Stop("TIM_MUA_THUONG_HOI_DEMO_LAM_TAY")
    end
    -- A: có INFOAIM -> có NPC #R..#W ở đó thì nói chuyện, không thì đánh quanh điểm
    if aim then
        if target and U().NpcFind(target, aim.x, aim.y, 12) and U().GetScene() == aim.scene then
            TalkTarget(chu, aim, target, nowMs)
            return "NOI_" .. target
        end
        return Fight(aim, nowMs)
    end
    return "KHONG_RO_DANG"
end

-- Xem nhanh (không thao tác): Q nào trong sổ khớp chữ nào, dạng gì
function ModQBang.Scan()
    local out = {}
    local list = ReadMissions()
    for _, chu in ipairs(ModQBang.CHU) do
        local m = MissionOf(chu, list)
        if m then
            local aim = ParseAim(m.memo)
            table.insert(out, chu.id .. ":id=" .. m.id .. (m.done and ":XONG" or "") .. (aim and (":aim=" .. aim.x .. "," .. aim.y .. "," .. aim.scene) or ""))
        end
    end
    return "scene=" .. tostring(U().GetScene()) .. " city=" .. tostring(InCity(U().GetScene())) .. " missions=" .. table.getn(list) .. " " .. table.concat(out, " ; ")
end

-- ---------------------------------------------------------------------------
function ModQBang.Reset()
    ModQBang.State = {}
    Log("Q bang: đã xoá trạng thái.")
end

function ModQBang.Step(nowMs)
    nowMs = tonumber(nowMs) or 0
    local st = ModQBang.State
    if not C.Enabled then return "QB_TAT" end
    if U().IsDead() then return Stop("CHET") end

    -- vừa bấm "Vào thành": ghi nhớ scene thành bang
    local scene = U().GetScene()
    if st.waitCityFrom and scene ~= st.waitCityFrom and scene >= 0 then
        st.cityScene = scene
        st.waitCityFrom = nil
        Log("Q bang: đã vào thành bang (scene " .. scene .. ")")
    end

    if RunQueue(nowMs) then return "QB_THAO_TAC" end

    local enabled = {}
    for _, chu in ipairs(ModQBang.CHU) do
        if C.Chu[chu.id] then table.insert(enabled, chu) end
    end
    if table.getn(enabled) == 0 then return "QB_CHUA_CHON_CHU" end

    local list = ReadMissions()
    st.out = st.out or {}
    st.tries = st.tries or {}

    -- 1. Đang giữ Q của chữ nào -> làm tiếp / trả
    for _, chu in ipairs(enabled) do
        local m = MissionOf(chu, list)
        if m then
            st.tries[chu.id] = 0
            if m.memo ~= st.lastMemo then st.lastMemo = m.memo st.memoAt = nowMs st.qpAim = nil st.timOpened = nil end
            if nowMs - (st.memoAt or nowMs) > 900000 then return Stop("QUA_15_PHUT_CUNG_1_Q") end
            if m.done then
                KL3DUI.SetAutoTrain(false)
                if not InCity(scene) then return "QB_TRA_" .. GoCity(nowMs) end
                GiverCycle(chu, nowMs)
                return "QB_TRA_" .. chu.id
            end
            return "QB_" .. chu.id .. "_" .. tostring(DoProgress(chu, m, nowMs))
        end
    end

    -- 2. Chưa giữ Q: nhận ở chữ kế tiếp còn lượt
    KL3DUI.SetAutoTrain(false)
    for _, chu in ipairs(enabled) do
        if not st.out[chu.id] then
            if not InCity(scene) then return "QB_NHAN_" .. GoCity(nowMs) end
            local t = (st.tries[chu.id] or 0) + 1
            st.tries[chu.id] = t
            if t > 2 then
                st.out[chu.id] = true
                Log("Q bang: chữ " .. chu.chu .. " (" .. chu.ten .. ") không nhận thêm được - coi như hết lượt.")
            else
                GiverCycle(chu, nowMs)
                return "QB_NHAN_" .. chu.id
            end
        end
    end
    return Stop("HET_LUOT")
end

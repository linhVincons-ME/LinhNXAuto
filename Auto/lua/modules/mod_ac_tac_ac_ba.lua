-- ============================================================================
-- Ác Tặc & Ác Bá (06/12, Sandy: "đi liên map bằng sơ đồ mới, kiểm lại điểm tuần tra theo Kiếm Long")
--
-- Ác Bá = phó bản môn phái. Dữ liệu Kiếm Long (Tiên nhân chỉ lộ, bin/kl_map_graph_raw.txt):
--   * Scene 182..190 là phó bản của 9 phái; mỗi scene có 1 cổng ra đúng toạ độ "Exit" của bảng GAuto
--     PhuBanRaVao và 3 điểm quái (VD 183 Cái Bang: Phục Cừu / Cường Tráng / Tinh Tráng Ác Hầu).
--   * NPC đưa vào đứng ở map phái, khớp toạ độ PhuBanRaVao (VD Thiếu Lâm: Huyền Chứng "Cao tăng hộ tự" 98,145).
-- Luồng Ác Bá:
--   trong phó bản  -> tuần tra 3 điểm quái của Kiếm Long (thiếu thì dùng điểm ATAB của GAuto cho phái đó),
--                     mỗi điểm bật auto-train của game DwellMs;
--   ngoài phó bản  -> đi tới map phái (phái của nhân vật, hoặc map phái đang đứng) bằng sơ đồ Tiên nhân chỉ lộ,
--                     nói với NPC vào phó bản, bấm dòng có script GAuto (VD 9035) hoặc chữ "ác bá"/"phó bản".
--                     Không thấy dòng nào khớp: ghi các dòng ra log, chờ 60 s rồi thử lại (demo - chưa thử trên KL).
-- Ác Tặc = điểm ATAB của GAuto ở map 48 ("Dã ngoại trại phỉ" trên Kiếm Long). Tiên nhân chỉ lộ không có cổng
--   hay NPC vào map này => chỉ tuần tra khi đã đứng trong map; ở ngoài thì đứng yên, báo trạng thái
--   (bản cũ cố tìm đường tới map 48 nên kẹt lộ trình).
-- Không dùng các điểm Ác Bá GAuto ở map 521 (Đường Gia Bảo - KL 521 là "Lôi đài"), 1101 (không có trên KL),
--   195 (Mộ Dung - Tiên nhân chỉ lộ không có NPC vào phó bản Mộ Dung): chỉ lấy điểm GAuto theo 9 map phái.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModAcTacAcBa = ModAcTacAcBa or {}
ModAcTacAcBa.Config = ModAcTacAcBa.Config or {}
local C = ModAcTacAcBa.Config
if C.EnabledAcTac == nil then C.EnabledAcTac = false end
if C.EnabledAcBa == nil then C.EnabledAcBa = false end
C.DwellMs = C.DwellMs or 20000

ModAcTacAcBa.VER = "ATAB-2 (06/12)"
ModAcTacAcBa.Patrol = ModAcTacAcBa.Patrol or GAutoAdapter.Patrol.New("ATAB")
ModAcTacAcBa.State = { ab = "GO", tries = 0 }

local function U() return KL3DUI end
local function Log(msg, raw)
    if not (GAutoAdapter and GAutoAdapter.Log) then return end
    local s = tostring(msg or "")
    if KL3DUI and KL3DUI.ToGame then s = KL3DUI.ToGame(s) end
    GAutoAdapter.Log(s .. tostring(raw or ""))
end

-- Map phái -> NPC vào phó bản (toạ độ Kiếm Long), script dòng hội thoại (GAuto NPCMenuTypeID1), phó bản
ModAcTacAcBa.SECT = {
    [9]  = { ten = "Thiếu Lâm",  npc = "Huyền Chứng",       x = 98,  y = 145, script = 9035,  inst = 182 },
    [10] = { ten = "Cái Bang",   npc = "Trương Toàn Tường", x = 95,  y = 120, script = 10035, inst = 183 },
    [11] = { ten = "Minh Giáo",  npc = "Thạc Cang",         x = 95,  y = 161, script = 11035, inst = 184 },
    [12] = { ten = "Võ Đang",    npc = "Tiêu Thiên Dật",    x = 100, y = 181, script = 12035, inst = 185 },
    [13] = { ten = "Thiên Long", npc = "Hộ tự trưởng lão",  x = 99,  y = 142, script = 13035, inst = 186 },
    [14] = { ten = "Tiêu Dao",   npc = "Công Dã Tử Trưởng", x = 44,  y = 125, script = 14035, inst = 187 },
    [15] = { ten = "Nga My",     npc = "Liễu Tam Muội",     x = 94,  y = 147, script = 15035, inst = 188 },
    [16] = { ten = "Tinh Túc",   npc = "Thiên Toàn Tử",     x = 100, y = 143, script = 16035, inst = 189 },
    [17] = { ten = "Thiên Sơn",  npc = "Đặng Bà",           x = 96,  y = 148, script = 17035, inst = 190 },
}
-- Điểm quái trong phó bản (Tiên nhân chỉ lộ của Kiếm Long)
ModAcTacAcBa.INST_POINTS = {
    [182] = { { 96, 110 }, { 96, 80 }, { 40, 98 } },
    [183] = { { 92, 140 }, { 92, 110 }, { 44, 114 } },
    [184] = { { 98, 124 }, { 98, 90 }, { 98, 72 } },
    [185] = { { 86, 170 }, { 76, 130 }, { 46, 58 } },
    [186] = { { 96, 120 }, { 96, 90 }, { 54, 72 } },
    [187] = { { 120, 140 }, { 52, 72 }, { 146, 58 } },
    [188] = { { 96, 86 }, { 142, 102 }, { 38, 46 } },
    [189] = { { 96, 126 }, { 118, 112 }, { 96, 86 } },
    [190] = { { 96, 110 }, { 96, 86 }, { 96, 50 } },
}
-- Phó bản -> map phái: scene Tiên nhân chỉ lộ 182..190 và scene GAuto PhuBanRaVao 139..147
ModAcTacAcBa.INST_SECT = {}
for sc, s in pairs(ModAcTacAcBa.SECT) do ModAcTacAcBa.INST_SECT[s.inst] = sc end
for _, p in ipairs({ { 139, 9 }, { 140, 10 }, { 141, 11 }, { 142, 12 }, { 143, 13 }, { 144, 14 }, { 145, 15 }, { 146, 16 }, { 147, 17 } }) do
    ModAcTacAcBa.INST_SECT[p[1]] = p[2]
end
-- Player:GetData("MEMPAI") -> map phái (TLBB: 0 TL, 1 MG, 2 CB, 3 VĐ, 4 NM, 5 TT, 6 TLong, 7 TS, 8 TD)
ModAcTacAcBa.MENPAI_MAP = { [0] = 9, [1] = 11, [2] = 10, [3] = 12, [4] = 15, [5] = 16, [6] = 13, [7] = 17, [8] = 14 }
ModAcTacAcBa.AC_TAC_MAP = 48

local function SceneName(id)
    local s = ""
    pcall(function() s = tostring(GetCurrentSceneNameById(id) or "") end)
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end
local function CurName()
    local s = ""
    pcall(function() s = tostring(GetCurrentSceneName() or "") end)
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end

--- Đang ở phó bản phái nào? Trả map phái hoặc nil. Ngoài bảng id thì so tên scene với tên map phái
--- (bảng tên scene của client có nhiều bản sao "Thiếu Lâm Tự"... cho phó bản).
function ModAcTacAcBa.InstSect(scene)
    local s = ModAcTacAcBa.INST_SECT[scene]
    if s then return s end
    if ModAcTacAcBa.SECT[scene] then return nil end
    local nm = CurName()
    if nm == "" then return nil end
    for sc, _ in pairs(ModAcTacAcBa.SECT) do
        if SceneName(sc) == nm then return sc end
    end
    return nil
end

local function InAcTacMap(scene)
    if scene == ModAcTacAcBa.AC_TAC_MAP then return true end
    local nm = CurName()
    return nm ~= "" and nm == SceneName(ModAcTacAcBa.AC_TAC_MAP) and ModAcTacAcBa.SECT[scene] == nil
end

local function MySect()
    local mp = -1
    pcall(function() mp = tonumber(Player:GetData("MEMPAI")) or -1 end)
    return ModAcTacAcBa.MENPAI_MAP[mp]
end

local function Patrol(pts, nowMs, tag)
    local s = GAutoAdapter.Patrol.Step(ModAcTacAcBa.Patrol, pts, C.DwellMs, nowMs,
        function() KL3DUI.SetAutoTrain(true) end,
        function() KL3DUI.SetAutoTrain(false) end)
    if s ~= "AT_POINT" then KL3DUI.SetAutoTrain(false) return "ATAB_" .. tag .. "_" .. s end
    -- đang đứng đánh ở điểm: báo DANH_TRAIN để GUI bật xoay kỹ năng F theo cấu hình đánh quái
    return "ATAB_" .. tag .. "_DANH_TRAIN"
end

-- Điểm tuần tra trong phó bản của phái `sect`, toạ độ dùng scene đang đứng
local function InstPoints(sect, scene)
    local out = {}
    local s = ModAcTacAcBa.SECT[sect]
    local kl = s and ModAcTacAcBa.INST_POINTS[s.inst]
    if kl then
        for _, p in ipairs(kl) do table.insert(out, { map = scene, x = p[1], y = p[2] }) end
        return out
    end
    if GAutoSpecs and GAutoSpecs.ATAB then
        for _, p in ipairs(GAutoSpecs.ATAB.AcBa or {}) do
            if p.map == sect then table.insert(out, { map = scene, x = p.x, y = p.y }) end
        end
    end
    return out
end

-- Ngoài phó bản: tới NPC phái, mở hội thoại, bấm dòng vào phó bản
local function EnterInst(sect, nowMs)
    local st = ModAcTacAcBa.State
    local s = ModAcTacAcBa.SECT[sect]
    local ui = U()
    KL3DUI.SetAutoTrain(false)
    if st.waitUntil and nowMs < st.waitUntil then return "ATAB_AB_CHO_THU_LAI" end
    if st.ab == "CLICKED" then
        -- đã bấm dòng: chờ đổi scene tối đa 12 s; hộp hội thoại hiện tiếp dòng khớp thì bấm tiếp (2 cấp)
        if nowMs - (st.clickAt or 0) > 12000 then
            ui.NpcClose()
            st.ab = "GO"
            st.tries = st.tries + 1
            Log("Ác Bá: đã bấm dòng nhưng chưa vào phó bản (lần " .. st.tries .. "). Có thể cần tổ đội / hết lượt / ngoài giờ.")
            st.waitUntil = nowMs + 30000
            return "ATAB_AB_CHUA_VAO_DUOC"
        end
        if ui.NpcDialogOpen() and nowMs - (st.clickAt or 0) > 1500 and (st.clicks or 0) < 3 then
            local o = ModAcTacAcBa.PickOption(s)
            if o then
                ui.NpcClick(o.i, o.script, o.opt)
                st.clicks = (st.clicks or 0) + 1
                st.clickAt = nowMs
            end
        end
        return "ATAB_AB_CHO_VAO_PB"
    end
    if ui.NpcDialogOpen() then
        local o = ModAcTacAcBa.PickOption(s)
        if o then
            ui.NpcClick(o.i, o.script, o.opt)
            st.ab = "CLICKED"
            st.clicks = 1
            st.clickAt = nowMs
            Log("Ác Bá: bấm dòng vào phó bản " .. s.ten .. ": ", o.text)
            return "ATAB_AB_BAM_DONG"
        end
        local parts = {}
        for _, x in ipairs(ui.NpcOptions()) do table.insert(parts, tostring(x.i) .. ":" .. tostring(x.script) .. "," .. tostring(x.opt) .. " " .. tostring(x.text)) end
        Log("Ác Bá: NPC " .. s.ten .. " không có dòng vào phó bản. Các dòng: ", table.concat(parts, " / "))
        ui.NpcClose()
        st.waitUntil = nowMs + 60000
        return "ATAB_AB_KHONG_THAY_DONG_VAO"
    end
    local px, py = ui.GetPos()
    if ui.GetScene() ~= sect or ui.Dist(px, py, s.x, s.y) > 4 then
        local _, m = GAutoAdapter.MoveTo(s.x, s.y, sect, nowMs, 3)
        if m ~= "ARRIVED" then return "ATAB_AB_DI_" .. tostring(m) end
    end
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "ATAB_AB_XUONG_NGUA" end
    end
    local npc = ui.NpcFind(ui.ToGame(s.npc), s.x, s.y, 8)
    if not npc then npc = ui.NpcFind("", s.x, s.y, 4) end
    if not npc then
        st.waitUntil = nowMs + 30000
        Log("Ác Bá: không thấy NPC " .. s.npc .. " ở (" .. s.x .. "," .. s.y .. ") map " .. sect)
        return "ATAB_AB_KHONG_THAY_NPC"
    end
    local okt, why = ui.NpcTalk(npc, nowMs, "atab_ab")
    if okt then return "ATAB_AB_MO_HOI_THOAI" end
    return "ATAB_AB_NOI_" .. tostring(why)
end

--- Dòng hội thoại vào phó bản: script GAuto (VD 9035) trước, sau đó dòng có chữ "ác bá" / "phó bản"
function ModAcTacAcBa.PickOption(s)
    local ui = U()
    local opts = ui.NpcOptions()
    for _, o in ipairs(opts) do
        if s and o.script == s.script then return o end
    end
    local keys = ui.K({ "ác bá", "phó bản", "phụ bản" })
    for _, o in ipairs(opts) do
        local low = ui.GL(o.text)
        for _, w in ipairs(keys) do
            if w ~= "" and string.find(low, w, 1, true) then return o end
        end
    end
    return nil
end

function ModAcTacAcBa.Reset()
    ModAcTacAcBa.State = { ab = "GO", tries = 0 }
    ModAcTacAcBa.Patrol = GAutoAdapter.Patrol.New("ATAB")
end

function ModAcTacAcBa.Step(nowMs, force)
    -- force = "AT" / "AB": gọi từ Lv28-40 (mod_chinh_tuyen) khi Q chính tuyến là Ác Tặc / Ác Bá
    local cfg = ModAcTacAcBa.Config
    local enAT = cfg.EnabledAcTac or force == "AT"
    local enAB = cfg.EnabledAcBa or force == "AB"
    if not enAT and not enAB then return "ATAB_OFF" end
    local st = ModAcTacAcBa.State
    local scene = U().GetScene()
    if scene ~= st.lastScene then
        -- đổi scene: tuần tra lại từ điểm đầu của scene mới
        st.lastScene = scene
        ModAcTacAcBa.Patrol = GAutoAdapter.Patrol.New("ATAB")
        if st.ab == "CLICKED" then st.ab = "GO" st.tries = 0 st.waitUntil = nil end
    end

    if enAT and InAcTacMap(scene) then
        local pts = {}
        if GAutoSpecs and GAutoSpecs.ATAB then
            for _, p in ipairs(GAutoSpecs.ATAB.AcTac or {}) do table.insert(pts, { map = scene, x = p.x, y = p.y }) end
        end
        return Patrol(pts, nowMs, "AT")
    end

    if enAB then
        local sect = ModAcTacAcBa.InstSect(scene)
        if sect then return Patrol(InstPoints(sect, scene), nowMs, "AB") end
        local target = MySect()
        if ModAcTacAcBa.SECT[scene] and not target then target = scene end
        if not target then
            KL3DUI.SetAutoTrain(false)
            return "ATAB_AB_KHONG_RO_MON_PHAI"
        end
        return EnterInst(target, nowMs)
    end

    KL3DUI.SetAutoTrain(false)
    return "ATAB_AT_CHUA_VAO_TRAI_PHI"
end

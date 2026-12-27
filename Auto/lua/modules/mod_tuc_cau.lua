-- ============================================================================
-- Túc Cầu - Hoành Tảo Mẫu Đơn Uyển (PB-01d, 26/12, theo iAuto method_54 + SPEC PB-01 Phần A-C).
-- Kiếm Long (Tiên nhân chỉ lộ): Vu Thiên Thiên "Túc cầu đặc sứ", Tô Châu (187,147).
-- Nhận phó bản động qua KLQuest.InstCheck (không cố định số map).
-- Vào: mở hội thoại, kiểm tra từ chối FBJR_091019_13 (vừa mở bảng và suốt thời gian chờ => TC_DUNG_HET_LUOT),
--      log dòng, sau 1 s bấm CHỈ dòng "hoành tảo mẫu đơn uyển" (dự phòng "mẫu đơn").
--      Không bấm cấp 2, không QuestFrameAccept. Chờ vào 12 s.
--      Dự phòng: 5 lần bấm liền (cách nhau >= 3 s, không có dòng cũng tính 1 lần) không vào => TC_DUNG_CHUA_VAO_DUOC.
-- Trong phó bản: KLQuest.WanderFight(..., true) (không đi lang thang).
-- Ra (37,31) "Đưa ta về Tô Châu": chỉ chạy khi Config.TuVe == true (mặc định false).
-- Ra khỏi phó bản: KHÔNG dừng; ghi "xong lượt N", xoá state (giữ số lượt), quay lại Vu Thiên Thiên đi lượt nữa.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModTucCau = ModTucCau or {}
ModTucCau.Config = ModTucCau.Config or {}
local C = ModTucCau.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15
if C.TuVe == nil then C.TuVe = false end

ModTucCau.VER = "PB-01d (26/12)"
ModTucCau.NPC = { scene = 1, npc = "Vu Thiên Thiên", x = 187, y = 147 }
ModTucCau.KEYS1 = { { "hoành tảo mẫu đơn uyển" }, { "mẫu đơn" } }
ModTucCau.EXIT_KEYS = { "đưa ta về tô châu", "về tô châu", "trở về" }
ModTucCau.REFUSE_CODES = { "FBJR_091019_13" }
ModTucCau.State = {}

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Túc Cầu: " .. tostring(msg or ""), raw) end

local function Stop(why)
    local st = ModTucCau.State
    KL3DUI.SetAutoTrain(false)
    if U().NpcDialogOpen and U().NpcDialogOpen() then U().NpcClose() end
    if st.instScene ~= nil and U().ClearInstScene then U().ClearInstScene() end
    st.q = nil
    Log("DỪNG - ", why)
    ModTucCau.State = {}
    return "TC_DUNG_" .. why
end

function ModTucCau.Reset() ModTucCau.State = {} end

local function CaptureReply(st, ui)
    local dlg = (ui.NpcDialogOpen and ui.NpcDialogOpen()) and Q.OptionsText() or ""
    if dlg ~= "" then st.lastReply = dlg end
    local sm = ui._lastSysMsg
    if st.markSysMsg ~= nil and type(sm) == "table" and sm ~= st.markSysMsg and sm.text and sm.text ~= "" then
        st.lastReply = tostring(sm.text)
    end
end

local function CheckRefused(st, ui)
    local ref, raw = Q.InstRefused(st, ModTucCau.REFUSE_CODES)
    if ref then
        Log("NPC từ chối (hết lượt): ", raw)
        return Stop("HET_LUOT")
    end
    return nil
end

local function RecordEnterFail(st, ui, nowMs, reply)
    st.enterFails = (st.enterFails or 0) + 1
    st.clickAt = nil
    st.q = nil
    if ui.NpcDialogOpen and ui.NpcDialogOpen() then ui.NpcClose() end
    local rtxt = tostring(reply or st.lastReply or st.lastOpts or "")
    if st.enterFails >= 5 then
        Log("bấm 5 lần liền không vào được. Trả lời lần cuối: ", rtxt)
        return Stop("CHUA_VAO_DUOC")
    end
    st.retryAt = nowMs + 3000
    Log("chưa vào được (lần " .. tostring(st.enterFails) .. "/5), thử lại sau 3 s. Trả lời: ", rtxt)
    return "TC_CHO_THU_LAI"
end

local function StepExit(st, ui, nowMs)
    ui.SetAutoTrain(false)
    if Q.RunQueue(st, nowMs, "Túc Cầu") then return "TC_" .. tostring(st.qTag or "THAO_TAC") end
    if st.exitTryAt and nowMs >= st.exitTryAt and nowMs - st.exitTryAt < 3000 then
        return "TC_CHO_THU_RA"
    end
    if (st.exitTries or 0) >= 5 then
        return Stop("KHONG_RA_DUOC")
    end
    local r = Q.TalkAt(37, 31, st.instScene, "", nowMs, "tuc_cau_ra", 5)
    if r == "KHONG_THAY_NPC" then
        local mobs = Q.ListMobs()
        local parts, seen = {}, {}
        if mobs then
            for _, mb in ipairs(mobs) do
                local k = tostring(mb.name or "")
                if k ~= "" and not seen[k] then
                    seen[k] = true
                    local ix = math.floor((tonumber(mb.x) or 0) + 0.5)
                    local iy = math.floor((tonumber(mb.y) or 0) + 0.5)
                    table.insert(parts, k .. "(" .. tostring(ix) .. "," .. tostring(iy) .. ")")
                    if table.getn(parts) >= 20 then break end
                end
            end
        end
        local txt = table.concat(parts, ", ")
        if string.len(txt) > 400 then txt = string.sub(txt, 1, 400) end
        Log("không thấy NPC ở (37,31). Các NPC đang thấy: ", txt)
        return Stop("KHONG_THAY_NPC_RA")
    end
    if r == "KET_CUNG" then
        st.exitTries = (st.exitTries or 0) + 1
        st.exitTryAt = nowMs
        return "TC_VE_RA_KET_CUNG"
    end
    if r ~= "OPEN" then
        return "TC_VE_RA_" .. tostring(r)
    end
    st.exitTries = (st.exitTries or 0) + 1
    st.exitTryAt = nowMs
    Log("dòng NPC ra: ", Q.OptionsText())
    Q.ClickQuest(nil, { ModTucCau.EXIT_KEYS })
    Q.Queue(st, {
        function() if ui.NpcDialogOpen() then ui.NpcClose() end end,
    }, nowMs, "RA_TUC_CAU")
    return "TC_RA_TUC_CAU"
end

function ModTucCau.Step(nowMs)
    if not C.Enabled then return "TC_OFF" end
    local st = ModTucCau.State
    local ui = U()

    if Q.InstCheck(st, "TC", nowMs) then
        if not st.inside then
            st.inside = true
            st.q = nil
            st.clickAt = nil
            st.enterFails = 0
            st.retryAt = nil
            Log("đã vào Túc Cầu (scene " .. tostring(st.instScene) .. ").")
        end
        Q.InstLog(st, "TC", nowMs)
        if C.TuVe == true then
            return StepExit(st, ui, nowMs)
        end
        return Q.WanderFight(st, st.instScene, tonumber(C.BanKinh) or 15, nowMs, "TC", true)
    end

    if st.inside then
        local turns = (st.turns or 0) + 1
        KL3DUI.SetAutoTrain(false)
        if ui.ClearInstScene then ui.ClearInstScene() end
        Log("xong lượt " .. tostring(turns) .. ", quay lại Vu Thiên Thiên đi lượt nữa.")
        ModTucCau.State = { turns = turns }
        return "TC_XONG_LUOT_" .. tostring(turns)
    end

    if st.q then
        local refStop = CheckRefused(st, ui)
        if refStop then return refStop end
    end
    if Q.RunQueue(st, nowMs, "Túc Cầu") then
        local refStop = CheckRefused(st, ui)
        if refStop then return refStop end
        return "TC_" .. tostring(st.qTag or "THAO_TAC")
    end
    if st.refusedRaw then
        local raw = st.refusedRaw
        st.refusedRaw = nil
        Log("NPC từ chối (hết lượt): ", raw)
        return Stop("HET_LUOT")
    end
    if st.noOptReply then
        local rep = st.noOptReply
        st.noOptReply = nil
        return RecordEnterFail(st, ui, nowMs, rep)
    end
    ui.SetAutoTrain(false)

    if st.clickAt then
        Q.LogNpcReply(st, "Túc Cầu")
        CaptureReply(st, ui)
        local refStop = CheckRefused(st, ui)
        if refStop then return refStop end
        if nowMs >= st.clickAt and nowMs - st.clickAt < 12000 then return "TC_CHO_VAO" end
        local after = ui.NpcDialogOpen() and Q.OptionsText() or ""
        local reply = (after ~= "" and after) or st.lastReply
        return RecordEnterFail(st, ui, nowMs, reply)
    end

    if st.retryAt then
        if nowMs < st.retryAt and (st.retryAt - nowMs) <= 60000 then
            return "TC_CHO_THU_LAI"
        end
        st.retryAt = nil
    end

    local r = Q.TalkAt(ModTucCau.NPC.x, ModTucCau.NPC.y, ModTucCau.NPC.scene, ModTucCau.NPC.npc, nowMs, "tuc_cau")
    if r == "KET_CUNG" then return "TC_KET_CUNG" end
    if r ~= "OPEN" then return "TC_DI_" .. tostring(r) end
    st.lastOpts = Q.OptionsText()
    st.lastReply = st.lastOpts
    Log("dòng NPC: ", st.lastOpts)
    local refOpen = CheckRefused(st, ui)
    if refOpen then return refOpen end
    Q.Queue(st, {
        function(t)
            local ref, raw = Q.InstRefused(st, ModTucCau.REFUSE_CODES)
            if ref then st.refusedRaw = raw return "STOP" end
            if ui.NpcDialogOpen() then
                st.lastOpts = Q.OptionsText()
                st.lastReply = st.lastOpts
                Q.InstMark(st, t)
                local o = Q.ClickQuest(nil, ModTucCau.KEYS1)
                if not o then
                    Log("không thấy dòng 'Hoành Tảo Mẫu Đơn Uyển'. Các dòng: ", st.lastOpts)
                    ui.NpcClose()
                    st.noOptReply = st.lastOpts
                    return "STOP"
                end
                Q.LogNpcReply(st, "Túc Cầu")
            end
            st.clickAt = t
        end,
    }, nowMs, "BAM_VAO")
    st.qAt = nowMs + 1000
    return "TC_BAM_VAO"
end

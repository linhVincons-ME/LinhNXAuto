-- ============================================================================
-- Kỳ Cuộc - Trân Long Kỳ Cuộc (PB-01c, 26/12, theo iAuto method_62 + SPEC PB-01 Phần A-C).
-- Kiếm Long (Tiên nhân chỉ lộ): Vương Tích Tân Lạc Dương (271,88); nhận phó bản động qua KLQuest.InstCheck.
-- Làm:
--   1. Ngoài phó bản: tới Vương Tích Tân (271,88), mỗi lượt 1 bước qua Queue cách >= 1 s:
--      - Kiểm tra từ chối FBJR_091019_13 (vừa mở bảng, giữa các bước và suốt thời gian chờ vào) => KC_DUNG_HET_LUOT.
--      - Log dòng NPC; bấm script 401001 opt 110 (dự phòng: chữ "kỳ cuộc" / "trân long").
--      - Chờ 1 s, log dòng cấp 2; chọn tốc độ theo C.Nhanh:
--        Nhanh = script 90 opt 112 (dự phòng: "siêu tốc");
--        Chậm = script 90 opt 113 (dự phòng: "kỳ cuộc"/"bình thường"/"chậm"/"tiến vào" không chứa "siêu tốc").
--      - Chờ 1 s; có dòng 401001/-1 thì bấm, rồi NpcClose(). Chờ vào tối đa 12 s.
--      - Dự phòng: bấm 5 lần liền (cách nhau >= 3 s, không thấy dòng cũng tính 1 lần) không vào => KC_DUNG_CHUA_VAO_DUOC.
--   2. Trong phó bản: KLQuest.WanderFight (đánh, nhặt bọc, rảnh 20 s đi ±40 ô, rảnh 60 s vòng tròn 40).
--   3. Boss chết: chỉ nhận quái tên chứa "Viễn Cổ Kỳ Hồn" có hp == 0; chờ 20 s rồi tới Tế Thánh (40,40),
--      MỞ bảng rồi bấm script 44000 opt 0 (không thấy trong danh sách thì gọi QuestFrameOptionClicked(-1, 44000, 0)
--      khi bảng đang mở, rồi mới tới tìm chữ rời/ra/về). Thử tối đa 5 lần mỗi 3 s.
--   4. Ra khỏi phó bản: KHÔNG dừng; ghi "xong lượt N", xoá state (giữ số lượt), quay lại NPC đi lượt nữa.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModKyCuoc = ModKyCuoc or {}
ModKyCuoc.Config = ModKyCuoc.Config or {}
local C = ModKyCuoc.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15
if C.Nhanh == nil then C.Nhanh = false end

ModKyCuoc.VER = "PB-01c (26/12)"
ModKyCuoc.NPC = { scene = 0, npc = "Vương Tích Tân", x = 271, y = 88 }
ModKyCuoc.KEYS = { { "kỳ cuộc", "trân long" }, { "tiến vào", "vào" } }
ModKyCuoc.BOSS_KEYS = { "viễn cổ kỳ hồn" }
ModKyCuoc.EXIT_KEYS = { "rời", "ra khỏi", "trở về", "về thành", "rời khỏi" }
ModKyCuoc.REFUSE_CODES = { "FBJR_091019_13" }
ModKyCuoc.State = {}

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Kỳ Cuộc: " .. tostring(msg or ""), raw) end

local function LogBossDead(nm)
    Log("boss chết, 20 s nữa tới Tế Thánh: ", tostring(nm or ""))
end

local function Stop(why)
    local st = ModKyCuoc.State
    KL3DUI.SetAutoTrain(false)
    if U().NpcDialogOpen and U().NpcDialogOpen() then U().NpcClose() end
    if st.instScene ~= nil and U().ClearInstScene then U().ClearInstScene() end
    st.q = nil
    Log("DỪNG - ", why)
    ModKyCuoc.State = {}
    return "KC_DUNG_" .. why
end

function ModKyCuoc.Reset() ModKyCuoc.State = {} end

local function PickNpc()
    return ModKyCuoc.NPC
end

local function CaptureReply(st, ui)
    local dlg = (ui.NpcDialogOpen and ui.NpcDialogOpen()) and Q.OptionsText() or ""
    if dlg ~= "" then st.lastReply = dlg end
    local sm = ui._lastSysMsg
    if st.markSysMsg ~= nil and type(sm) == "table" and sm ~= st.markSysMsg and sm.text and sm.text ~= "" then
        st.lastReply = tostring(sm.text)
    end
end

local function CheckRefused(st, ui)
    local ref, raw = Q.InstRefused(st, ModKyCuoc.REFUSE_CODES)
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
    local rtxt = tostring(reply or st.lastReply or st.lastOpts2 or st.lastOpts or "")
    if st.enterFails >= 5 then
        Log("bấm 5 lần liền không vào được. Trả lời lần cuối: ", rtxt)
        return Stop("CHUA_VAO_DUOC")
    end
    st.retryAt = nowMs + 3000
    Log("chưa vào được (lần " .. tostring(st.enterFails) .. "/5), thử lại sau 3 s. Trả lời: ", rtxt)
    return "KC_CHO_THU_LAI"
end

local function UpdateBoss(st, nowMs)
    if st.bossDeadAt ~= nil then return end
    local mobs = Q.ListMobs()
    if not mobs then return end
    for _, mb in ipairs(mobs) do
        if mb.name and mb.name ~= "" and mb.hp == 0 and Q.HasKey(mb.name, ModKyCuoc.BOSS_KEYS) then
            st.bossDeadAt = nowMs
            st.bossName = mb.name
            LogBossDead(st.bossName)
            return
        end
    end
end

local function StepExitTeThanh(st, ui, nowMs)
    ui.SetAutoTrain(false)
    if Q.RunQueue(st, nowMs, "Kỳ Cuộc") then return "KC_" .. tostring(st.qTag or "THAO_TAC") end
    if st.exitTryAt and nowMs >= st.exitTryAt and nowMs - st.exitTryAt < 3000 then
        return "KC_CHO_THU_RA"
    end
    if (st.exitTries or 0) >= 5 then
        Log("đã thử nói chuyện Tế Thánh 5 lần vẫn còn trong phó bản.")
        return Stop("KHONG_RA_DUOC")
    end
    local instSc = st.instScene
    local px, py = ui.GetPos()
    if px == nil or py == nil or ui.Dist(px, py, 40, 40) >= 8 then
        local _, m = GAutoAdapter.MoveTo(40, 40, instSc, nowMs, 3)
        if m == "KET_CUNG" then
            st.exitTries = (st.exitTries or 0) + 1
            st.exitTryAt = nowMs
            Log("không di chuyển tới Tế Thánh (40,40) được (KET_CUNG), lần " .. tostring(st.exitTries) .. "/5")
        end
        return "KC_VE_TE_THANH_" .. tostring(m)
    end
    local tx, ty = 40, 40
    local npc = ui.NpcFind(ui.ToGame("Tế Thánh"), 40, 40, 60)
    if npc and npc.x and npc.y then
        tx, ty = npc.x, npc.y
    end
    local r = Q.TalkAt(tx, ty, instSc, "Tế Thánh", nowMs, "ky_cuoc_ra", 6)
    if r == "KHONG_THAY_NPC" or r == "KET_CUNG" then
        st.exitTries = (st.exitTries or 0) + 1
        st.exitTryAt = nowMs
        Log("không nói chuyện được với Tế Thánh (" .. r .. "), lần " .. tostring(st.exitTries) .. "/5")
        return "KC_VE_TE_THANH_" .. tostring(r)
    end
    if r ~= "OPEN" then return "KC_VE_TE_THANH_" .. tostring(r) end
    st.exitTries = (st.exitTries or 0) + 1
    st.exitTryAt = nowMs
    Log("dòng Tế Thánh: ", Q.OptionsText())
    local clicked = Q.ClickWhere(function(x) return x.script == 44000 and x.opt == 0 end)
    if not clicked then
        Q.Call("QuestFrameOptionClicked", -1, 44000, 0)
    end
    Q.Queue(st, {
        function()
            if (not clicked) and ui.NpcDialogOpen() then
                Q.ClickQuest(nil, { ModKyCuoc.EXIT_KEYS, { "ra", "về" } })
            end
        end,
        function() if ui.NpcDialogOpen() then ui.NpcClose() end end,
    }, nowMs, "RA_KY_CUOC")
    return "KC_RA_KY_CUOC"
end

function ModKyCuoc.Step(nowMs, force)
    -- force: gọi từ Lv28-40 (mod_chinh_tuyen) khi Q chính tuyến là đánh cờ
    if not C.Enabled and not force then return "KC_OFF" end
    local st = ModKyCuoc.State
    local ui = U()

    if Q.InstCheck(st, "KC", nowMs) then
        if not st.inside then
            st.inside = true
            st.q = nil
            st.clickAt = nil
            st.enterFails = 0
            st.retryAt = nil
            Log("đã vào Trân Long Kỳ Cuộc.")
        end
        Q.InstLog(st, "KC", nowMs)
        if st.bossDeadAt ~= nil and nowMs - st.bossDeadAt >= 20000 then
            return StepExitTeThanh(st, ui, nowMs)
        end
        local wf = Q.WanderFight(st, st.instScene, tonumber(C.BanKinh) or 15, nowMs, "KC")
        if st.bossDeadAt == nil then
            UpdateBoss(st, nowMs)
            return wf
        end
        return "KC_CHO_RA"
    end
    if st.inside then
        local turns = (st.turns or 0) + 1
        KL3DUI.SetAutoTrain(false)
        if st.instScene ~= nil and ui.ClearInstScene then ui.ClearInstScene() end
        Log("xong lượt " .. tostring(turns) .. ", quay lại NPC đi lượt nữa.")
        ModKyCuoc.State = { turns = turns }
        return "KC_XONG_LUOT_" .. tostring(turns)
    end

    if st.q then
        local refStop = CheckRefused(st, ui)
        if refStop then return refStop end
    end
    if Q.RunQueue(st, nowMs, "Kỳ Cuộc") then
        local refStop = CheckRefused(st, ui)
        if refStop then return refStop end
        return "KC_" .. tostring(st.qTag or "THAO_TAC")
    end
    if st.refusedRaw then
        local raw = st.refusedRaw
        st.refusedRaw = nil
        Log("NPC từ chối (hết lượt): ", raw)
        return Stop("HET_LUOT")
    end
    KL3DUI.SetAutoTrain(false)

    if st.clickAt then
        Q.LogNpcReply(st, "Kỳ Cuộc")
        CaptureReply(st, ui)
        local refStop = CheckRefused(st, ui)
        if refStop then return refStop end
        if nowMs >= st.clickAt and nowMs - st.clickAt < 12000 then return "KC_CHO_VAO" end
        local after = ui.NpcDialogOpen() and Q.OptionsText() or ""
        local reply = (after ~= "" and after) or st.lastReply
        return RecordEnterFail(st, ui, nowMs, reply)
    end

    if st.retryAt then
        if nowMs < st.retryAt and (st.retryAt - nowMs) <= 60000 then
            return "KC_CHO_THU_LAI"
        end
        st.retryAt = nil
    end

    st.npc = st.npc or PickNpc()
    local n = st.npc
    local r = Q.TalkAt(n.x, n.y, n.scene, n.npc, nowMs, "ky_cuoc")
    if r ~= "OPEN" then return "KC_DI_" .. r end
    st.lastOpts = Q.OptionsText()
    st.lastReply = st.lastOpts
    Log("dòng NPC: ", st.lastOpts)
    local refOpen = CheckRefused(st, ui)
    if refOpen then return refOpen end
    Q.InstMark(st, nowMs)
    local o1 = Q.ClickWhere(function(x) return x.script == 401001 and x.opt == 110 end)
    if not o1 then
        o1 = Q.ClickQuest(nil, { ModKyCuoc.KEYS[1] })
    end
    if not o1 then
        Log("NPC không có dòng Kỳ Cuộc. Các dòng: ", st.lastOpts)
        return RecordEnterFail(st, ui, nowMs, st.lastOpts)
    end
    Q.LogNpcReply(st, "Kỳ Cuộc")
    Q.Queue(st, {
        function(t)
            local ref, raw = Q.InstRefused(st, ModKyCuoc.REFUSE_CODES)
            if ref then st.refusedRaw = raw return "STOP" end
            if ui.NpcDialogOpen() then
                st.lastOpts2 = Q.OptionsText()
                st.lastReply = st.lastOpts2
                Log("dòng cấp 2: ", st.lastOpts2)
                Q.InstMark(st, t)
                if C.Nhanh then
                    local o = Q.ClickWhere(function(x) return x.script == 90 and x.opt == 112 end)
                    if not o then
                        Q.ClickWhere(function(x) return Q.HasKey(x.text, { "siêu tốc" }) end)
                    end
                else
                    local o = Q.ClickWhere(function(x) return x.script == 90 and x.opt == 113 end)
                    if not o then
                        Q.ClickWhere(function(x)
                            return Q.HasKey(x.text, { "kỳ cuộc", "bình thường", "chậm", "tiến vào" })
                                and (not Q.HasKey(x.text, { "siêu tốc" }))
                        end)
                    end
                end
                Q.LogNpcReply(st, "Kỳ Cuộc")
            end
        end,
        function(t)
            local ref, raw = Q.InstRefused(st, ModKyCuoc.REFUSE_CODES)
            if ref then st.refusedRaw = raw return "STOP" end
            if ui.NpcDialogOpen() then
                CaptureReply(st, ui)
                Q.InstMark(st, t)
                Q.ClickWhere(function(x) return x.script == 401001 and x.opt == -1 end)
                Q.LogNpcReply(st, "Kỳ Cuộc")
                local ref2, raw2 = Q.InstRefused(st, ModKyCuoc.REFUSE_CODES)
                if ref2 then st.refusedRaw = raw2 return "STOP" end
                ui.NpcClose()
            end
            st.clickAt = t
        end,
    }, nowMs, "BAM_VAO")
    st.qAt = nowMs + 1000
    return "KC_BAM_VAO"
end

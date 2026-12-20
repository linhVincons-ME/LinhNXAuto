-- ============================================================================
-- Túc Cầu - Hoành Tảo Mẫu Đơn Uyển (TC-2, 20/12, theo iAuto method_54).
-- Kiếm Long (Tiên nhân chỉ lộ): Vu Thiên Thiên "Túc cầu đặc sứ", Tô Châu (187,147).
-- Mẫu Đơn Uyển = scene 516 (GAuto); vẫn giữ học scene tự động nếu server cấp id khác.
-- Vào: mở hội thoại, log dòng, sau 1 s bấm CHỈ dòng "hoành tảo mẫu đơn uyển" (dự phòng "mẫu đơn").
--      Không bấm cấp 2, không QuestFrameAccept. Chờ vào 12 s.
-- Trong scene: KLQuest.WanderFight(..., true) (không đi lang thang).
-- Ra (37,31) "Đưa ta về Tô Châu": chỉ chạy khi Config.TuVe == true (mặc định false).
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModTucCau = ModTucCau or {}
ModTucCau.Config = ModTucCau.Config or {}
local C = ModTucCau.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15
if C.TuVe == nil then C.TuVe = false end

ModTucCau.VER = "TC-2 (20/12, theo iAuto)"
ModTucCau.SCENE = 516
ModTucCau.NPC = { scene = 1, npc = "Vu Thiên Thiên", x = 187, y = 147 }
ModTucCau.KEYS1 = { { "hoành tảo mẫu đơn uyển" }, { "mẫu đơn" } }
ModTucCau.EXIT_KEYS = { "đưa ta về tô châu", "về tô châu", "trở về" }
ModTucCau.LearnedScene = ModTucCau.LearnedScene
ModTucCau.State = {}

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Túc Cầu: " .. tostring(msg or ""), raw) end

local function Stop(why)
    local st = ModTucCau.State
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    Log("DỪNG - ", why)
    ModTucCau.State = {}
    return "TC_DUNG_" .. why
end

function ModTucCau.Reset() ModTucCau.State = {} end

local function IsInside(ui)
    local sc = ui.GetScene()
    if sc == ModTucCau.SCENE then
        return true
    end
    if ModTucCau.LearnedScene ~= nil and sc == ModTucCau.LearnedScene then
        return true
    end
    local nm = Q.CurSceneName()
    if nm ~= "" and Q.HasKey(nm, { "mẫu đơn" }) then
        return true
    end
    return false
end

local function StepExit(st, ui, nowMs)
    ui.SetAutoTrain(false)
    if Q.RunQueue(st, nowMs, "Túc Cầu") then return "TC_" .. tostring(st.qTag or "THAO_TAC") end
    if st.exitTryAt and nowMs - st.exitTryAt < 3000 then
        return "TC_CHO_THU_RA"
    end
    if (st.exitTries or 0) >= 5 then
        return Stop("KHONG_RA_DUOC")
    end
    local r = Q.TalkAt(37, 31, st.inScene, "", nowMs, "tuc_cau_ra", 5)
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
    local sc = ui.GetScene()

    if not IsInside(ui) and st.clickAt and sc >= 0 and sc ~= 1 and sc ~= st.clickScene then
        ModTucCau.LearnedScene = sc
        Log("học scene Túc Cầu = " .. tostring(sc) .. " (", Q.CurSceneName() .. ")")
    end

    if IsInside(ui) then
        if not st.inside then
            st.inside = true
            st.q = nil
            st.clickAt = nil
            st.inScene = sc
            Log("đã vào Túc Cầu (scene " .. tostring(st.inScene) .. ").")
        else
            st.inScene = sc
        end
        if C.TuVe == true then
            return StepExit(st, ui, nowMs)
        end
        return Q.WanderFight(st, st.inScene, tonumber(C.BanKinh) or 15, nowMs, "TC", true)
    end

    if st.inside then
        Log("đã ra khỏi Túc Cầu => xong")
        return Stop("XONG")
    end

    if Q.RunQueue(st, nowMs, "Túc Cầu") then return "TC_" .. tostring(st.qTag or "THAO_TAC") end
    if st.failEnter then
        st.failEnter = nil
        return Stop("CHUA_VAO_DUOC")
    end
    ui.SetAutoTrain(false)

    if st.clickAt then
        if nowMs - st.clickAt < 12000 then return "TC_CHO_VAO" end
        local after = ui.NpcDialogOpen() and Q.OptionsText() or ""
        Log("bấm vào nhưng không vào được. Dòng lúc bấm: ", tostring(st.lastOpts or "") .. " || hiện tại: " .. after)
        if ui.NpcDialogOpen() then ui.NpcClose() end
        return Stop("CHUA_VAO_DUOC")
    end

    st.clickScene = sc
    local r = Q.TalkAt(ModTucCau.NPC.x, ModTucCau.NPC.y, ModTucCau.NPC.scene, ModTucCau.NPC.npc, nowMs, "tuc_cau")
    if r == "KET_CUNG" then return "TC_KET_CUNG" end
    if r ~= "OPEN" then return "TC_DI_" .. tostring(r) end
    st.lastOpts = Q.OptionsText()
    Log("dòng NPC: ", st.lastOpts)
    Q.Queue(st, {
        function(t)
            if ui.NpcDialogOpen() then
                st.lastOpts = Q.OptionsText()
                local o = Q.ClickQuest(nil, ModTucCau.KEYS1)
                if not o then
                    Log("không thấy dòng 'Hoành Tảo Mẫu Đơn Uyển'. Các dòng: ", st.lastOpts)
                    ui.NpcClose()
                    st.failEnter = true
                    return "STOP"
                end
            end
            st.clickAt = t
        end,
    }, nowMs, "BAM_VAO")
    st.qAt = nowMs + 1000
    return "TC_BAM_VAO"
end

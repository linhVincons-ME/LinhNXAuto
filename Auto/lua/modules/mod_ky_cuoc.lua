-- ============================================================================
-- Kỳ Cuộc - Trân Long Kỳ Cuộc (KC-3, 20/12, theo iAuto method_62).
-- Kiếm Long (Tiên nhân chỉ lộ): Vương Tích Tân Lạc Dương (271,88); scene Trân Long kỳ cuộc = 44.
-- Làm:
--   1. Ngoài scene 44: tới Vương Tích Tân (271,88), mỗi lượt 1 bước qua Queue cách >= 1 s:
--      - Log dòng NPC; bấm script 401001 opt 110 (dự phòng: chữ "kỳ cuộc" / "trân long").
--      - Chờ 1 s, log dòng cấp 2; chọn tốc độ theo C.Nhanh:
--        Nhanh = script 90 opt 112 (dự phòng: "siêu tốc");
--        Chậm = script 90 opt 113 (dự phòng: "kỳ cuộc"/"bình thường"/"chậm"/"tiến vào" không chứa "siêu tốc").
--      - Chờ 1 s; có dòng 401001/-1 thì bấm, rồi NpcClose(). Chờ vào scene 44 tối đa 12 s.
--   2. Trong scene 44: KLQuest.WanderFight (đánh, nhặt bọc, rảnh 20 s đi ±40 ô, rảnh 60 s vòng tròn 40).
--   3. Boss chết: chờ 20 s rồi MoveTo(40,40,44); cách < 8 ô gọi QuestFrameOptionClicked(-1, 44000, 0)
--      và TalkAt Tế Thánh để bấm dòng rời/ra/về. Thử tối đa 5 lần mỗi 3 s.
--   4. Bị đưa ra khỏi scene 44 (xong / hết giờ) => DỪNG KC_DUNG_XONG.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModKyCuoc = ModKyCuoc or {}
ModKyCuoc.Config = ModKyCuoc.Config or {}
local C = ModKyCuoc.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15
if C.Nhanh == nil then C.Nhanh = false end
if C.BossKeys == nil then C.BossKeys = {} end

ModKyCuoc.VER = "KC-3 (20/12, theo iAuto)"
ModKyCuoc.SCENE = 44
ModKyCuoc.NPC = { scene = 0, npc = "Vương Tích Tân", x = 271, y = 88 }
ModKyCuoc.KEYS = { { "kỳ cuộc", "trân long" }, { "tiến vào", "vào" } }
-- Boss Kỳ Cuộc Kiếm Long = "Viễn Cổ Kỳ Hồn" (Sandy 20/12 20:07); các khoá sau là dự phòng
ModKyCuoc.BOSS_KEYS = { "viễn cổ kỳ hồn", "kỳ hồn", "kỳ thánh", "ky thanh", "thủ lĩnh", "boss" }
ModKyCuoc.EXIT_KEYS = { "rời", "ra khỏi", "trở về", "về thành", "rời khỏi" }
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
    st.q = nil
    Log("DỪNG - ", why)
    ModKyCuoc.State = {}
    return "KC_DUNG_" .. why
end

function ModKyCuoc.Reset() ModKyCuoc.State = {} end

local function PickNpc()
    return ModKyCuoc.NPC
end

local function AllBossKeys()
    local out = {}
    for _, k in ipairs(ModKyCuoc.BOSS_KEYS) do table.insert(out, k) end
    if type(C.BossKeys) == "table" then
        for _, k in ipairs(C.BossKeys) do
            if type(k) == "string" and k ~= "" then table.insert(out, k) end
        end
    end
    return out
end

local function IsMobDead(mb)
    if not mb then return false end
    if mb.flag ~= nil and mb.flag ~= 0 then return true end
    if mb.hp ~= nil and mb.hp == 0 then return true end
    return false
end

local function UpdateBoss(st, ui, nowMs)
    if st.bossDeadAt ~= nil then return end
    local mobs = Q.ListMobs()
    if not mobs then return end
    if st.bossSid == nil then
        local keys = AllBossKeys()
        for _, mb in ipairs(mobs) do
            if mb.name and mb.name ~= "" and Q.HasKey(mb.name, keys) then
                st.bossSid = mb.sid
                st.bossName = mb.name
                st.bossX = mb.x
                st.bossY = mb.y
                if IsMobDead(mb) then
                    st.bossDeadAt = nowMs
                    LogBossDead(st.bossName)
                end
                break
            end
        end
    else
        local found = nil
        for _, mb in ipairs(mobs) do
            if mb.sid == st.bossSid then
                found = mb
                break
            end
        end
        if found then
            st.bossX = found.x
            st.bossY = found.y
            if IsMobDead(found) then
                st.bossDeadAt = nowMs
                LogBossDead(st.bossName)
            end
        elseif st.bossX ~= nil and st.bossY ~= nil then
            local px, py = ui.GetPos()
            if px ~= nil and py ~= nil and ui.Dist(px, py, st.bossX, st.bossY) <= 15 then
                st.bossDeadAt = nowMs
                LogBossDead(st.bossName)
            end
        end
    end
end

local function StepExitTeThanh(st, ui, nowMs)
    ui.SetAutoTrain(false)
    if Q.RunQueue(st, nowMs, "Kỳ Cuộc") then return "KC_" .. tostring(st.qTag or "THAO_TAC") end
    if st.exitTryAt and nowMs - st.exitTryAt < 3000 then
        return "KC_CHO_THU_RA"
    end
    if (st.exitTries or 0) >= 5 then
        Log("đã thử nói chuyện Tế Thánh 5 lần vẫn còn trong scene 44.")
        return Stop("KHONG_RA_DUOC")
    end
    local px, py = ui.GetPos()
    if px == nil or py == nil or ui.Dist(px, py, 40, 40) >= 8 then
        local _, m = GAutoAdapter.MoveTo(40, 40, ModKyCuoc.SCENE, nowMs, 3)
        if m == "KET_CUNG" then
            st.exitTries = (st.exitTries or 0) + 1
            st.exitTryAt = nowMs
            Log("không di chuyển tới Tế Thánh (40,40) được (KET_CUNG), lần " .. tostring(st.exitTries) .. "/5")
        end
        return "KC_VE_TE_THANH_" .. tostring(m)
    end
    local curTry = st.exitTries or 0
    if st.exitOptSentTry ~= curTry then
        st.exitOptSentTry = curTry
        Q.Call("QuestFrameOptionClicked", -1, 44000, 0)
    end
    local tx, ty = 40, 40
    local npc = ui.NpcFind(ui.ToGame("Tế Thánh"), 40, 40, 60)
    if npc and npc.x and npc.y then
        tx, ty = npc.x, npc.y
    end
    local r = Q.TalkAt(tx, ty, ModKyCuoc.SCENE, "Tế Thánh", nowMs, "ky_cuoc_ra", 6)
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
    Q.ClickQuest(nil, { ModKyCuoc.EXIT_KEYS, { "ra", "về" } })
    Q.Queue(st, {
        function() if ui.NpcDialogOpen() then ui.NpcClose() end end,
    }, nowMs, "RA_KY_CUOC")
    return "KC_RA_KY_CUOC"
end

function ModKyCuoc.Step(nowMs, force)
    -- force: gọi từ Lv28-40 (mod_chinh_tuyen) khi Q chính tuyến là đánh cờ
    if not C.Enabled and not force then return "KC_OFF" end
    local st = ModKyCuoc.State
    local ui = U()

    if Q.InScene(ModKyCuoc.SCENE) then
        if not st.inside then
            st.inside = true
            st.q = nil
            Log("đã vào Trân Long Kỳ Cuộc.")
        end
        if st.bossDeadAt ~= nil and nowMs - st.bossDeadAt >= 20000 then
            return StepExitTeThanh(st, ui, nowMs)
        end
        local wf = Q.WanderFight(st, ModKyCuoc.SCENE, tonumber(C.BanKinh) or 15, nowMs, "KC")
        if st.bossDeadAt == nil then
            UpdateBoss(st, ui, nowMs)
            return wf
        end
        return "KC_CHO_RA"
    end
    if st.inside then
        Log("đã ra khỏi kỳ cuộc => xong")
        return Stop("XONG")
    end

    if Q.RunQueue(st, nowMs, "Kỳ Cuộc") then return "KC_" .. tostring(st.qTag or "THAO_TAC") end
    KL3DUI.SetAutoTrain(false)

    if st.clickAt then
        if nowMs - st.clickAt < 12000 then return "KC_CHO_VAO" end
        local after = ui.NpcDialogOpen() and Q.OptionsText() or ""
        Log("bấm vào nhưng không vào được (chưa tới giờ / cần tổ đội?). Dòng lúc bấm: ", tostring(st.lastOpts) ..
            " || sau khi bấm: " .. tostring(st.lastOpts2 or "") .. " || hiện tại: " .. after)
        ui.NpcClose()
        return Stop("CHUA_VAO_DUOC")
    end

    st.npc = st.npc or PickNpc()
    local n = st.npc
    local r = Q.TalkAt(n.x, n.y, n.scene, n.npc, nowMs, "ky_cuoc")
    if r ~= "OPEN" then return "KC_DI_" .. r end
    st.lastOpts = Q.OptionsText()
    Log("dòng NPC: ", st.lastOpts)
    local o1 = Q.ClickWhere(function(x) return x.script == 401001 and x.opt == 110 end)
    if not o1 then
        o1 = Q.ClickQuest(nil, { ModKyCuoc.KEYS[1] })
    end
    if not o1 then
        Log("NPC không có dòng Kỳ Cuộc. Các dòng: ", st.lastOpts)
        ui.NpcClose()
        return Stop("KHONG_THAY_DONG")
    end
    Q.Queue(st, {
        function()
            if ui.NpcDialogOpen() then
                st.lastOpts2 = Q.OptionsText()
                Log("dòng cấp 2: ", st.lastOpts2)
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
            end
        end,
        function(t)
            if ui.NpcDialogOpen() then
                Q.ClickWhere(function(x) return x.script == 401001 and x.opt == -1 end)
                ui.NpcClose()
            end
            st.clickAt = t
        end,
    }, nowMs, "BAM_VAO")
    st.qAt = nowMs + 1000
    return "KC_BAM_VAO"
end

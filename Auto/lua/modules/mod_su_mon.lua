-- ============================================================================
-- Quest Sư Môn - SM-02 bản chính thức (19/12/2026, Sandy).
-- Đặc tả: SUA_LOI/2026-12-19_SPEC_SM02_Q_SU_MON_BAN_CHINH_THUC.md
--   * Nhận diện Q theo mã script phái (SECT[mp].script), dự phòng 229000..229008 / tên "Nhiệm vụ Sư Môn".
--   * Phân loại theo Variable(i, 1):
--       1 Tìm vật | 2 Đưa thư | 3 Dùng vật phẩm tại vùng | 4 Phó bản phái | 5 Bắt thú (thử nghiệm)
--       6 Thu thập 5 món | 7 Khai quang | 8 Phó bản phái khác | 9 Diệt quái
--     (v1 <= 0 thì đoán theo từ khoá memo như iAuto.)
--   * Hủy Q: ưu tiên Core KL3DUI.MissionAbandon(script), dự phòng Mission_Abnegate_Popup + MessageBox_Self_OK_Clicked.
--   * Bấm dòng NPC: thử Core KL3DUI.EventRequest(npc.sid, script, opt) 1 lần (ghi ModSuMon.Mem.coreEvt),
--     không đổi hộp thoại / sổ Q sau 1,5 s thì dùng QuestFrameOptionClicked.
--   * Mua đồ: dùng chung ModQBang._BuyBooth / ModQBang._BoothOpen (Core KL3D_ShopBuy).
--   * Nhận / Tiếp / Trả: giữ QuestFrameAcceptClicked / QuestFrameMissionContinue / QuestFrameMissionComplete.
--   * Chờ 15 phút (khi game báo "15 phút" hoặc sau khi hủy Q): thử lại mỗi 60 s, tối đa 16 phút.
-- Lua 5.0.1: không dùng #, toán tử %, gmatch/match, ..., s:method(), biến L[, backslash trong chuỗi.
-- ============================================================================
ModSuMon = ModSuMon or {}
ModSuMon.Config = ModSuMon.Config or {}
local C = ModSuMon.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15
if C.SoVong == nil then C.SoVong = 0 end
if C.TuMua == nil then C.TuMua = true end
if C.BatThu == nil then C.BatThu = false end
if C.Huy == nil then C.Huy = true end
if C.TienToiThieu == nil then C.TienToiThieu = 10000 end
C.SKIP_AIM_NPC = C.SKIP_AIM_NPC or { "Dương Tứ Nương", "Nhắc nhở" }

ModSuMon.VER = "SM-02 (19/12)"
ModSuMon.GIVER = {
    [9]  = { npc = "Tuệ Phương",        x = 96,  y = 82 },
    [10] = { npc = "Hồng Thông",        x = 92,  y = 77 },
    [11] = { npc = "Lâm Nham",          x = 98,  y = 105 },
    [12] = { npc = "Trương Trung Hành", x = 78,  y = 95 },
    [13] = { npc = "Bản Phàm",          x = 95,  y = 88 },
    [14] = { npc = "Tần Quán",          x = 119, y = 152 },
    [15] = { npc = "Mãnh Long",         x = 95,  y = 86 },
    [16] = { npc = "Vương Ngạn",        x = 96,  y = 92 },
    [17] = { npc = "Phù Mẫn Nghi",      x = 95,  y = 60 },
}

-- [mã MEMPAI] = { sc = map phái, script, mission, fb = {x,z,script}, item = món loại 3, sj = {3 món loại 6}, area = {{x1,z1,x2,z2},...} }
ModSuMon.SECT = {
  [0] = { sc = 9,  script = 229000, mission = 1060, fb = { 61, 61, 220901 }, item = 40002124, sj = { 40002125, 40002126, 40002127 },
          area = { {84,64,108,86}, {122,132,146,159}, {89,110,102,137}, {54,52,83,71} } },
  [1] = { sc = 11, script = 229001, mission = 1070, fb = { 89, 56, 222901 }, item = 40003011, sj = { 40003016, 40003017, 40003018 },
          area = { {32,32,66,64}, {129,130,147,148}, {32,130,66,160}, {128,32,160,64} } },
  [2] = { sc = 10, script = 229008, mission = 1065, fb = { 41, 144, 221901 }, item = 40003003, sj = { 40003008, 40003009, 40003010 },
          area = { {33,141,48,156}, {124,106,137,115}, {41,32,53,42}, {48,83,62,93} } },
  [3] = { sc = 12, script = 229002, mission = 1075, fb = { 58, 73, 223901 }, item = 40003019, sj = { 40003021, 40003022, 40003023 },
          area = { {72,39,100,65}, {36,170,52,190}, {70,127,86,149}, {42,64,50,89} } },
  [4] = { sc = 15, script = 229003, mission = 1090, fb = { 96, 73, 226901 }, item = 40003030, sj = { 40003031, 40003032, 40003033 },
          area = { {39,32,57,46}, {134,33,157,54}, {32,139,46,160}, {132,148,160,160} } },
  [5] = { sc = 16, script = 229007, mission = 1095, fb = { 128, 78, 227901 }, item = 40003034, sj = { 40003035, 40003036, 40003037 },
          area = { {88,50,103,60}, {82,94,94,102}, {98,94,110,102}, {119,69,132,79} } },
  [6] = { sc = 13, script = 229004, mission = 1080, fb = { 35, 86, 224901 }, item = 40003024, sj = { 40003000, 40003001, 40003002 },
          area = { {54,87,75,99}, {81,82,90,88}, {101,81,110,88}, {120,85,140,100} } },
  [7] = { sc = 17, script = 229006, mission = 1100, fb = { 99, 45, 228901 }, item = 40003038, items = { 40003038, 40003039, 40003040, 40003041 },
          sj = { 40003042, 40003043, 40003044 },
          area = { {54,31,67,45}, {70,57,77,69}, {117,85,130,96}, {123,46,135,57} } },
  [8] = { sc = 14, script = 229005, mission = 1085, fb = { 62, 68, 225901 }, item = 40003026, sj = { 40003027, 40003028, 40003029 },
          area = { {39,140,60,160}, {135,142,162,157}, {37,46,59,66}, {135,52,150,64} } },
}

ModSuMon.ACCEPT_KEYS = { { "sư môn" }, { "nhiệm vụ môn phái", "nhiệm vụ phái", "nhiệm vụ sư" }, { "nhiệm vụ" } }
ModSuMon.FIGHT_KEYS = { "cướp", "đoạt lại", "tiêu diệt", "đánh bại", "trừng trị", "giết", "dạy dỗ", "thu phục", "đánh" }
ModSuMon.SHOP_OPEN_KEYS = { "mua", "cửa hàng", "buôn bán", "giao dịch", "tạp hóa", "thương điếm", "bán" }
ModSuMon.VAN_HAM_NHI = { scene = 0, x = 183, y = 155, npc = "Vân Hàm Nhi" }
ModSuMon.HVD_SCENE = 112
ModSuMon.HVD_PATROL = { { 60, 60 }, { 120, 60 }, { 180, 60 }, { 180, 140 }, { 120, 180 }, { 60, 180 }, { 120, 120 } }
-- Bảng nhớ mã loại điểm thu thập (d0) cho Q loại 6 (sống qua các Q)
ModSuMon.GatherType = ModSuMon.GatherType or {}
ModSuMon.GatherBad = ModSuMon.GatherBad or {}

-- Bảng mã điểm thu thập cố định (d0 của KL3D_ListTrippers) cho cả 9 phái
-- Nguồn: GrowPoint.txt của server TLBB (Public/Config), cột 4 = 26 là điểm Q sư môn
ModSuMon.GATHER_GP = {
    -- Thiếu Lâm (sc 9)
    [40002125] = { gp = 93,  sc = 9 },
    [40002126] = { gp = 94,  sc = 9 },
    [40002127] = { gp = 95,  sc = 9 },
    -- Cái Bang (sc 10)
    [40003008] = { gp = 574, sc = 10 },
    [40003009] = { gp = 575, sc = 10 },
    [40003010] = { gp = 576, sc = 10 },
    -- Minh Giáo (sc 11)
    [40003016] = { gp = 577, sc = 11 },
    [40003017] = { gp = 578, sc = 11 },
    [40003018] = { gp = 579, sc = 11 },
    -- Võ Đương (sc 12)
    [40003021] = { gp = 580, sc = 12 },
    [40003022] = { gp = 581, sc = 12 },
    [40003023] = { gp = 582, sc = 12 },
    -- Thiên Long (sc 13)
    [40003000] = { gp = 96,  sc = 13 },
    [40003001] = { gp = 97,  sc = 13 },
    [40003002] = { gp = 98,  sc = 13 },
    -- Tiêu Dao (sc 14)
    [40003027] = { gp = 583, sc = 14 },
    [40003028] = { gp = 584, sc = 14 },
    [40003029] = { gp = 585, sc = 14 },
    -- Nga My (sc 15): điểm "Tiểu hoàng hầu" / "Tiểu hắc hầu" / "Tiểu bạch hầu"
    [40003031] = { gp = 586, sc = 15 }, -- Trang sức bị mất ("Tiểu hoàng hầu")
    [40003032] = { gp = 587, sc = 15 }, -- Tế phẩm bị mất ("Tiểu hắc hầu")
    [40003033] = { gp = 588, sc = 15 }, -- Châu báu bị mất ("Tiểu bạch hầu")
    -- Tinh Túc (sc 16)
    [40003035] = { gp = 589, sc = 16 },
    [40003036] = { gp = 590, sc = 16 },
    [40003037] = { gp = 591, sc = 16 },
    -- Thiên Sơn (sc 17)
    [40003042] = { gp = 592, sc = 17 },
    [40003043] = { gp = 593, sc = 17 },
    [40003044] = { gp = 594, sc = 17 },
}

-- Bộ nhớ bền qua lần nạp lại module (coreEvt, byChar)
ModSuMon.Mem = ModSuMon.Mem or {}
ModSuMon.State = { tries = 0, rounds = 0 }

local SECT_BY_SC = {}
for _, info in pairs(ModSuMon.SECT) do
    SECT_BY_SC[info.sc] = info
end

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Sư Môn: " .. tostring(msg or ""), raw) end

local function Trim(s)
    s = string.gsub(tostring(s or ""), "^%s+", "")
    return (string.gsub(s, "%s+$", ""))
end

local function Today()
    if os and type(os.date) == "function" then
        local ok, d = pcall(os.date, "%Y%m%d")
        if ok and type(d) == "string" and d ~= "" then return d end
    end
    return nil
end

local function CharKey()
    local ok, nm = pcall(function() return Player:GetName() end)
    if ok and type(nm) == "string" then
        nm = Trim(nm)
        if nm ~= "" then return nm end
    end
    return "?"
end

local function CharRec()
    local mem = ModSuMon.Mem
    mem.byChar = mem.byChar or {}
    local k = CharKey()
    local rec = mem.byChar[k]
    if not rec then
        rec = { day = nil, rounds = 0 }
        mem.byChar[k] = rec
    end
    return rec
end

local function SyncDay()
    local d = Today()
    if not d then return nil end
    local rec = CharRec()
    if rec.day ~= d then
        rec.day = d
        rec.rounds = 0
    end
    return rec
end

local function CurrentRounds()
    local rec = SyncDay()
    if rec then
        return tonumber(rec.rounds) or 0
    end
    return tonumber(ModSuMon.State.rounds) or 0
end

local function AddRound()
    local st = ModSuMon.State
    st.rounds = (st.rounds or 0) + 1
    local rec = SyncDay()
    if rec then
        rec.rounds = (tonumber(rec.rounds) or 0) + 1
    end
end

local function Stop(why)
    local st = ModSuMon.State
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    st.stopReason = nil
    Log("DỪNG - ", why)
    return "SM_DUNG_" .. tostring(why or "")
end

function ModSuMon.Reset()
    ModSuMon.State = { tries = 0, rounds = 0 }
end

-- ---------------------------------------------------------------------------
-- Tiện ích chung: sổ Q, hộp thoại, Core EventRequest, túi đồ, tiền, pet
-- ---------------------------------------------------------------------------
local function BookSig(list)
    local parts = {}
    for _, m in ipairs(list or {}) do
        table.insert(parts, tostring(m.idx) .. ":" .. tostring(m.id) .. ":" .. (m.done and "1" or (m.fail and "2" or "0")))
    end
    return table.concat(parts, "|")
end

local function FindSM(list, sect)
    local info = sect and SECT_BY_SC[sect] or nil
    local wantScript = info and info.script or -1
    if wantScript > 0 then
        for _, m in ipairs(list) do
            if m.id == wantScript then return m end
        end
    end
    for _, m in ipairs(list) do
        if m.id and m.id >= 229000 and m.id <= 229008 then return m end
    end
    local wantName = U().GL(U().ToGame("Nhiệm vụ Sư Môn"))
    for _, m in ipairs(list) do
        if Trim(U().GL(m.name)) == wantName then return m end
    end
    return nil
end

local function LogNewQuest(m, qType)
    Log("[SM] Q mới loại=" .. tostring(qType) ..
        " script=" .. tostring(m.id) ..
        " v2=" .. tostring(m.v2) ..
        " v5=" .. tostring(m.v5) ..
        " v6=" .. tostring(m.v6) ..
        " v7=" .. tostring(m.v7) ..
        " memo=", tostring(m.memo or ""))
end

local function ReadDialogText()
    -- Không gọi ModQBang._ReadQuestWindowText / GetMissionInfo_*: gây C++ SEH 0xE06D7363 (19/12).
    return Q.OptionsText()
end

local function ConsumeSysMsg(keyUtf8, maxSec)
    local ui = U()
    if ui and ui.HasRecentSysMsg and ui.HasRecentSysMsg(keyUtf8, maxSec or 10) then
        if ui._lastSysMsg then ui._lastSysMsg.text = "" end
        return true
    end
    return false
end

local function CheckRefusal(nowMs)
    local txt = ReadDialogText()
    if Q.HasKey(txt, { "60 lần" }) or ConsumeSysMsg("60 lần", 10) then
        return "HET_LUOT_NGAY"
    end
    if Q.HasKey(txt, { "15 phút" }) or ConsumeSysMsg("15 phút", 10) then
        return "CHO_15_PHUT"
    end
    return nil
end

local function EnterWait15(nowMs, why)
    local st = ModSuMon.State
    if not st.wait15Until or nowMs >= st.wait15Until then
        st.wait15Until = nowMs + 960000
        Log("chờ 15 phút (" .. tostring(why or "game") .. "), thử lại mỗi 60 s (tối đa 16 phút).")
    end
    st.wait15TryAt = nowMs
    st.accepting = nil
end

local function ClickOption(npc, o, nowMs)
    if not o then return false end
    local ui = U()
    local mem = ModSuMon.Mem
    local st = ModSuMon.State
    if mem.coreEvt ~= false and npc and npc.sid and npc.sid >= 0 and ui.EventRequest then
        local isProbe = (mem.coreEvt == nil)
        local beforeOpts = isProbe and Q.OptionsText() or nil
        local beforeBook = isProbe and BookSig(Q.ReadMissions()) or nil
        local okEvt, resEvt = ui.EventRequest(npc.sid, o.script, o.opt)
        if okEvt then
            if isProbe and not st.evtProbe then
                st.evtProbe = { at = nowMs, opts = beforeOpts, book = beforeBook }
            end
            return true
        elseif isProbe then
            mem.coreEvt = false
            Log("Core EventRequest không chạy (" .. tostring(resEvt) .. "), chuyển sang QuestFrameOptionClicked.")
        end
    end
    return ui.NpcClick(o.i, o.script, o.opt)
end

local function CheckEvtProbe(nowMs)
    local st = ModSuMon.State
    local p = st.evtProbe
    if not p then return end
    if nowMs >= p.at and (nowMs - p.at) < 1500 then return end
    st.evtProbe = nil
    local ui = U()
    local changed = (not ui.NpcDialogOpen())
        or (Q.OptionsText() ~= p.opts)
        or (BookSig(Q.ReadMissions()) ~= p.book)
    if changed then
        ModSuMon.Mem.coreEvt = true
        Log("Core EventRequest hoạt động.")
    else
        ModSuMon.Mem.coreEvt = false
        Log("Core EventRequest không đổi hộp thoại/sổ Q sau 1,5 s, chuyển sang QuestFrameOptionClicked.")
    end
end

local function ClickWhereOpt(npc, pred, nowMs)
    for _, o in ipairs(U().NpcOptions()) do
        if pred(o) then
            ClickOption(npc, o, nowMs)
            return o
        end
    end
    return nil
end

local function ClickScriptOrKeys(npc, scriptId, rawName, keyGroups, nowMs)
    if scriptId and scriptId > 0 then
        local o = ClickWhereOpt(npc, function(x) return x.script == scriptId end, nowMs)
        if o then return o end
    end
    if rawName and rawName ~= "" then
        local o = ClickWhereOpt(npc, function(x) return string.find(x.text or "", rawName, 1, true) ~= nil end, nowMs)
        if o then return o end
    end
    for _, g in ipairs(keyGroups or {}) do
        local o = ClickWhereOpt(npc, function(x) return Q.HasKey(x.text or "", g) end, nowMs)
        if o then return o end
    end
    return nil
end

local function ExtractTag(memo, openTag, closeTag)
    local v = Q.Between(memo, openTag, closeTag)
    if not v or v == "" then
        v = Q.Between(memo, openTag, "#")
    end
    return v and Trim(v) or ""
end

local function FindBagByDefId(defId)
    if not defId or defId <= 0 then return nil, nil end
    if ModQBang and type(ModQBang._FindItemAllBags) == "function" then
        local ok, slot, act = pcall(ModQBang._FindItemAllBags, defId, nil, nil)
        if ok and slot ~= nil then return slot, act end
    end
    local ui = U()
    local mx = (ui.BagMax and ui.BagMax()) or 60
    for i = 0, mx - 1 do
        local act = ui.BagAction(i)
        if act and ui.ActionId(act) > 0 and ui.BagItemDefId and ui.BagItemDefId(act, i) == defId then
            return i, act
        end
    end
    return nil, nil
end

local function CountBagByDefId(defId)
    if not defId or defId <= 0 then return 0 end
    local ui = U()
    local bagMax = (ui.BagMax and ui.BagMax()) or 60
    local hasCore = (type(KL3D_BagItemParam) == "function")
    local lim = hasCore and 254 or math.max(bagMax - 1, 149)
    local total = 0
    for i = 0, lim do
        local def = 0
        local act = nil
        local skip = false
        if hasCore then
            local ok, raw = pcall(KL3D_BagItemParam, tostring(i))
            if ok and type(raw) == "string" then
                if string.sub(raw, 1, 3) == "OK|" then
                    local _, _, idStr = string.find(raw, "^OK|(%-?%d+)|")
                    if idStr then def = tonumber(idStr) or 0 end
                elseif raw == "EMPTY" or string.sub(raw, 1, 5) == "EMPTY" then
                    skip = true
                elseif i >= bagMax then
                    skip = true
                end
            elseif i >= bagMax then
                skip = true
            end
        end
        if not skip then
            if def == defId then
                act = ui.BagAction(i)
                local k = (act and ui.ItemNum and ui.ItemNum(act)) or 1
                if k < 1 then k = 1 end
                total = total + k
            elseif def == 0 and i < bagMax then
                act = ui.BagAction(i)
                if act and ui.ActionId(act) > 0 and ui.BagItemDefId and ui.BagItemDefId(act, i) == defId then
                    local k = (ui.ItemNum and ui.ItemNum(act)) or 1
                    if k < 1 then k = 1 end
                    total = total + k
                end
            end
        end
    end
    return total
end

local function MyMoney()
    if ModQBang and type(ModQBang._TienCo) == "function" then
        local ok, total = pcall(ModQBang._TienCo)
        if ok and total ~= nil then return total end
    end
    if not (Player and type(Player.GetData) == "function") then return nil end
    local ok1, m1 = pcall(function() return tonumber(Player:GetData("MONEY")) end)
    local ok2, m2 = pcall(function() return tonumber(Player:GetData("MONEY_JZ")) end)
    local v1 = (ok1 and m1 and m1 >= 0) and m1 or nil
    local v2 = (ok2 and m2 and m2 >= 0) and m2 or nil
    if v1 == nil and v2 == nil then return nil end
    return (v1 or 0) + (v2 or 0)
end

local function BoothOpen()
    if ModQBang and type(ModQBang._BoothOpen) == "function" then
        local ok, v = pcall(ModQBang._BoothOpen)
        if ok then return v and true or false end
    end
    if type(EnumAction) == "function" then
        local ok, act = pcall(EnumAction, 0, "boothitem")
        if ok and act ~= nil and U().ActionId(act) > 0 then return true end
    end
    return false
end

local function BuyBoothItem(matchFn, qty)
    if ModQBang and type(ModQBang._BuyBooth) == "function" then
        return ModQBang._BuyBooth(matchFn, qty)
    end
    local ui = U()
    local buyQty = math.max(1, tonumber(qty) or 1)
    local itemsRead = 0
    for i = 0, 59 do
        local ok, act = pcall(EnumAction, i, "boothitem")
        if not ok or act == nil then break end
        if ui.ActionId(act) > 0 then
            itemsRead = itemsRead + 1
            local nm = ""
            pcall(function() nm = tostring(act:GetName() or "") end)
            if nm ~= "" and matchFn(nm) then
                if type(KL3D_ShopBuy) == "function" then
                    local okb, rb = pcall(KL3D_ShopBuy, tostring(i), tostring(buyQty))
                    if okb and type(rb) == "string" and string.sub(rb, 1, 2) == "OK" then return nm, itemsRead, nil end
                end
                local clicked = false
                for _ = 1, buyQty do
                    if ui.ClickAction and ui.ClickAction(act, "Sub") then clicked = true end
                end
                if clicked then return nm, itemsRead, nil end
            end
        end
    end
    return nil, itemsRead, nil
end

local function PetCountSafe()
    if not (Pet and type(Pet.GetPet_Count) == "function") then return 0 end
    local n = 0
    pcall(function() n = tonumber(Pet:GetPet_Count()) or 0 end)
    if n < 0 then n = 0 end
    if n > 10 then n = 10 end
    return n
end

local function PetMaxSafe()
    if Pet and type(Pet.GetPet_MaxCount) == "function" then
        local ok, m = pcall(function() return tonumber(Pet:GetPet_MaxCount()) end)
        if ok and m and m > 0 then return m end
    end
    return 10
end

local function FindPetIndexByName(rawName)
    local want = Trim(rawName or "")
    if want == "" then return -1 end
    local wantLow = U().GL(want)
    local cnt = PetCountSafe()
    for i = 0, cnt - 1 do
        local nm = ""
        pcall(function()
            if Pet and type(Pet.GetPetList_Appoint) == "function" then
                nm = tostring(Pet:GetPetList_Appoint(i) or "")
            end
        end)
        if nm == "" then
            pcall(function()
                if Pet and type(Pet.GetName) == "function" then
                    nm = tostring(Pet:GetName(i) or "")
                end
            end)
        end
        local nmTrim = Trim(nm)
        if nmTrim ~= "" then
            if nmTrim == want or U().GL(nmTrim) == wantLow or string.find(U().GL(nmTrim), wantLow, 1, true) then
                return i
            end
        end
    end
    return -1
end

local function HasPetNamed(rawName)
    if not rawName or Trim(rawName) == "" then return false end
    local wantLow = U().GL(Trim(rawName))
    if U().MyPetNames then
        local names = U().MyPetNames()
        for nm, _ in pairs(names) do
            if string.find(U().GL(nm), wantLow, 1, true) then return true end
        end
    end
    return FindPetIndexByName(rawName) >= 0
end

local function ListMobsRaw()
    if type(KL3D_ListMobs) ~= "function" then return nil end
    local ok, s = pcall(KL3D_ListMobs)
    if not ok or type(s) ~= "string" or s == "" then return {} end
    local out = {}
    local pos, n = 1, string.len(s)
    while pos <= n do
        local sep = string.find(s, ";", pos, true)
        local seg = sep and string.sub(s, pos, sep - 1) or string.sub(s, pos)
        pos = sep and (sep + 1) or (n + 1)
        local _, _, sid, sx, sy, shp, sflag, nm = string.find(seg, "^(%-?%d+),([%d%.%-]+),([%d%.%-]+),(%-?%d+),(%-?%d+),(.*)$")
        if sid and nm ~= "" then
            table.insert(out, {
                sid = tonumber(sid),
                x = tonumber(sx) or 0,
                y = tonumber(sy) or 0,
                hp = tonumber(shp) or -1,
                flag = tonumber(sflag) or 0,
                name = nm,
            })
        end
    end
    return out
end

local function SafeTalk(x, y, scene, nameUtf8OrRaw, raw, nowMs, key, near)
    local ui = U()
    if ui.NpcDialogOpen() then
        local curSc = ui.GetScene()
        local px, py = ui.GetPos()
        local isOther = false
        if curSc ~= scene then
            isOther = true
        elseif px == 0 and py == 0 then
            local info = SECT_BY_SC[scene]
            local sectScript = info and info.script or -1
            local hasSect, hasDichTram = false, false
            for _, o in ipairs(ui.NpcOptions()) do
                if sectScript > 0 and o.script == sectScript then hasSect = true end
                if o.script == 990010 then hasDichTram = true end
            end
            if hasDichTram and not hasSect then
                isOther = true
            end
        elseif ui.Dist(px, py, x, y) > ((near or 6) + 2) then
            isOther = true
        end
        if isOther then
            local npcG = nil
            if nameUtf8OrRaw and nameUtf8OrRaw ~= "" then
                npcG = raw and nameUtf8OrRaw or ui.ToGame(nameUtf8OrRaw)
            end
            local _, m = GAutoAdapter.MoveTo(x, y, scene, nowMs, 3, npcG)
            if m == "KET_CUNG" then return "KET_CUNG" end
            if m ~= "ARRIVED" then return "DI_" .. tostring(m) end
            return "HOP_KHAC"
        end
    end
    if raw then
        return Q.TalkAtRaw(x, y, scene, nameUtf8OrRaw, nowMs, key, near)
    end
    return Q.TalkAt(x, y, scene, nameUtf8OrRaw, nowMs, key, near)
end

local function TalkGiver(sect, nowMs)
    local g = ModSuMon.GIVER[sect]
    local r = SafeTalk(g.x, g.y, sect, g.npc, false, nowMs, "su_mon")
    local npc = nil
    if r == "OPEN" then
        local info = SECT_BY_SC[sect]
        local sectScript = info and info.script or -1
        local hasSect, hasDichTram = false, false
        for _, o in ipairs(U().NpcOptions()) do
            if sectScript > 0 and o.script == sectScript then hasSect = true end
            if o.script == 990010 then hasDichTram = true end
        end
        if not hasSect and hasDichTram then
            return "HOP_KHAC", nil
        end
        npc = U().NpcFind(U().ToGame(g.npc), g.x, g.y, 10) or U().NpcFind("", g.x, g.y, 6)
    end
    return r, npc
end

local function AbandonSM(m, why, nowMs)
    local st = ModSuMon.State
    KL3DUI.SetAutoTrain(false)
    local okCore = false
    if m and m.id and m.id > 0 and U().MissionAbandon then
        okCore = U().MissionAbandon(m.id)
    end
    if not okCore and m and DataPool and type(DataPool.Mission_Abnegate_Popup) == "function" then
        pcall(function() DataPool:Mission_Abnegate_Popup(m.idx, m.name) end)
        Q.Call("MessageBox_Self_OK_Clicked")
    end
    Log("hủy Q (" .. tostring(why) .. (okCore and ", Core" or ", UI") .. "): ", m and m.name or "")
    st.curKey = nil
    st.seenKey = nil
    st.qState = nil
    st.returning = nil
    st.retTries = 0
    EnterWait15(nowMs, "sau hủy Q " .. tostring(why))
    return "SM_HUY_" .. tostring(why)
end

local function AbandonOrStop(m, why, detail, nowMs)
    if C.Huy then
        return AbandonSM(m, why, nowMs)
    end
    if detail and detail ~= "" then Log(detail, "") end
    return Stop(why)
end

local function IsSkipAim(aim, sect)
    if not aim or not aim.name or aim.name == "" then return false end
    local lowName = U().GL(aim.name)
    for _, sk in ipairs(C.SKIP_AIM_NPC or {}) do
        local skG = U().GL(U().ToGame(sk))
        if skG ~= "" and string.find(lowName, skG, 1, true) then return true end
    end
    if GAutoAdapter and GAutoAdapter.MON_PHAI then
        for _, mp in pairs(GAutoAdapter.MON_PHAI) do
            if mp and mp.name then
                local mpG = U().GL(U().ToGame(mp.name))
                if mpG ~= "" and string.find(lowName, mpG, 1, true) then return true end
            end
        end
    end
    local g = sect and ModSuMon.GIVER[sect] or nil
    if g and g.npc then
        local gLow = U().GL(U().ToGame(g.npc))
        if gLow ~= "" and string.find(lowName, gLow, 1, true) then return true end
    end
    return false
end

local function FilterAims(memo, sect)
    local all = Q.AllAims(memo)
    local kept = {}
    for _, a in ipairs(all) do
        if not IsSkipAim(a, sect) then
            if a.scene < 0 then a.scene = sect end
            table.insert(kept, a)
        end
    end
    return kept, all
end

local function SpecialAimOverride(memo, aim, sect)
    if string.find(memo or "", "#{GGSM_160624_10}", 1, true) then
        return { x = 96, y = 52, scene = (aim and aim.scene >= 0) and aim.scene or sect, name = aim and aim.name or "" }
    end
    if string.find(memo or "", "#{THSM_190727_1}", 1, true) then
        return { x = 160, y = 51, scene = (aim and aim.scene >= 0) and aim.scene or sect, name = aim and aim.name or "" }
    end
    return aim
end

-- ---------------------------------------------------------------------------
-- Phân loại Q theo Variable(i, 1), dự phòng từ khoá memo như iAuto
-- ---------------------------------------------------------------------------
local function ClassifyQuest(m)
    local v1 = tonumber(m.v1) or -1
    if v1 >= 1 and v1 <= 9 then return v1 end
    local memo = m.memo or ""
    if Q.HasKey(memo, { "tìm và thu thập", "điểm nhắc nhở màu vàng", "tìm điểm chỉ dẫn màu vàng", "tìm được điểm nhắc nhở màu vàng", "tìm điểm chỉ thị màu vàng" }) then return 6 end
    if Q.HasKey(memo, { "có thể dùng kỹ năng" }) then return 0 end
    if Q.HasKey(memo, { "tưới nước", "công cụ vẽ vật thực" }) then return 3 end
    if Q.HasKey(memo, { "phó bản", "phuban" }) then return 4 end
    if Q.HasKey(memo, { "huyền vũ đảo" }) then return 5 end
    if Q.HasKey(memo, { "có thể mua tại", "mua tại" }) then return 1 end
    if Q.HasKey(memo, { "đã lâu không gặp", "đưa thư", "giao thư", "gửi thư" }) then return 2 end
    if Q.HasKey(memo, ModSuMon.FIGHT_KEYS) or Q.HasKey(m.name or "", ModSuMon.FIGHT_KEYS) then return 9 end
    if Q.ParseAim(memo) then return 2 end
    return -1
end

-- ---------------------------------------------------------------------------
-- Nhận Q
-- ---------------------------------------------------------------------------
local function Accept(sect, list, nowMs)
    local st = ModSuMon.State
    local info = SECT_BY_SC[sect]
    KL3DUI.SetAutoTrain(false)

    -- Kiểm tra giới hạn số vòng đặt trên GUI
    local limit = tonumber(C.SoVong) or 0
    if limit > 0 and CurrentRounds() >= limit then
        return Stop("DU_VONG")
    end

    -- Đang chờ khung 15 phút
    if st.wait15Until then
        if nowMs < st.wait15Until then
            if st.wait15TryAt and nowMs >= st.wait15TryAt and (nowMs - st.wait15TryAt) < 60000 then
                return "SM_CHO_15_PHUT"
            end
            st.wait15TryAt = nowMs
        else
            st.wait15Until = nil
            st.wait15TryAt = nil
            st.tries = (st.tries or 0) + 1
            Log("hết 16 phút chờ nhận lại Q (lần hụt " .. tostring(st.tries) .. "/2).")
            if st.tries >= 2 then return Stop("KHONG_NHAN_DUOC") end
        end
    end

    local r, npc = TalkGiver(sect, nowMs)
    if r ~= "OPEN" then return "SM_NHAN_" .. r end

    local ref = CheckRefusal(nowMs)
    if ref == "HET_LUOT_NGAY" then
        U().NpcClose()
        return Stop("HET_LUOT_NGAY")
    elseif ref == "CHO_15_PHUT" then
        U().NpcClose()
        EnterWait15(nowMs, "NPC báo 15 phút")
        return "SM_CHO_15_PHUT"
    end

    st.before = Q.Snapshot(list)
    st.lastOpts = Q.OptionsText()
    st.lastOpts2 = nil
    local clicked = ClickScriptOrKeys(npc, info and info.script or -1, nil, ModSuMon.ACCEPT_KEYS, nowMs)
    if not clicked then
        U().NpcClose()
        if st.wait15Until and nowMs < st.wait15Until then
            st.wait15TryAt = nowMs
            return "SM_CHO_15_PHUT"
        end
        st.tries = (st.tries or 0) + 1
        Log("NPC không có dòng nhận Q (lần " .. tostring(st.tries) .. "/2). Các dòng: ", st.lastOpts)
        if st.tries >= 2 then return Stop("KHONG_THAY_DONG_Q") end
        return "SM_NHAN_THU_LAI"
    end

    Q.Queue(st, {
        function(t)
            if U().NpcDialogOpen() then
                st.lastOpts2 = Q.OptionsText()
                local ref2 = CheckRefusal(t)
                if ref2 == "HET_LUOT_NGAY" then
                    U().NpcClose()
                    st.stopReason = "HET_LUOT_NGAY"
                    return "STOP"
                elseif ref2 == "CHO_15_PHUT" then
                    U().NpcClose()
                    EnterWait15(t, "sau bấm dòng Q")
                    return "STOP"
                end
                local npc2 = U().NpcFind(U().ToGame(ModSuMon.GIVER[sect].npc), ModSuMon.GIVER[sect].x, ModSuMon.GIVER[sect].y, 10)
                    or npc
                ClickScriptOrKeys(npc2, info and info.script or -1, nil, { ModSuMon.ACCEPT_KEYS[1], ModSuMon.ACCEPT_KEYS[2] }, t)
            end
        end,
        function() Q.Call("QuestFrameAcceptClicked") end,
        function() U().NpcClose() end,
        function(t)
            st.accepting = true
            st.acceptAt = t
        end,
    }, nowMs, "NHAN_Q")
    return "SM_NHAN_Q"
end

-- ---------------------------------------------------------------------------
-- Trả Q (4.5)
-- ---------------------------------------------------------------------------
local function ReturnQuest(sect, m, qType, nowMs)
    local st = ModSuMon.State
    local info = SECT_BY_SC[sect]
    KL3DUI.SetAutoTrain(false)
    local r, npc = TalkGiver(sect, nowMs)
    if r ~= "OPEN" then return "SM_TRA_" .. r end
    local clicked = ClickScriptOrKeys(npc, info and info.script or -1, m.name, { ModSuMon.ACCEPT_KEYS[1], ModSuMon.ACCEPT_KEYS[2] }, nowMs)
    if not clicked then
        Log("không thấy dòng trả Q. Các dòng: ", Q.OptionsText())
        U().NpcClose()
        return Stop("KHONG_THAY_DONG_TRA")
    end
    local addedPet = false
    local isPetQ = (qType == 5) or (m.v1 == 5) or Q.HasKey(m.memo or "", { "huyền vũ đảo" })
    Q.Queue(st, {
        function() Q.Call("QuestFrameMissionContinue", 1) end,
        function() Q.Call("QuestFrameMissionComplete", 0) end,
        function()
            if U().EnvVisible and U().EnvVisible("MissionReply_Env") == true then
                if isPetQ then
                    local petName = ExtractTag(m.memo, "#R", "#W")
                    local idx = FindPetIndexByName(petName)
                    if idx >= 0 and Exchange and type(Exchange.AddPet) == "function" then
                        pcall(function() Exchange:AddPet(idx) end)
                        addedPet = true
                        Log("khung trả Q pet: đặt pet chỉ số " .. tostring(idx) .. " ", petName)
                        return nil
                    end
                    Log("khung trả Q pet nhưng không tìm thấy pet trùng tên: ", petName)
                    st.stopReason = "TRA_KHONG_THAY_PET"
                    return "STOP"
                else
                    Log("cần đặt trang bị bằng tay")
                    st.stopReason = "TRA_CAN_DAT_DO"
                    return "STOP"
                end
            end
        end,
        function()
            if addedPet then
                Q.Call("MissionReply_Accept_Clicked")
            end
        end,
        function(t)
            U().NpcClose()
            st.returning = true
            st.returnAt = t
            st.returnType = qType
        end,
    }, nowMs, "TRA_Q")
    return "SM_TRA_Q"
end

-- ---------------------------------------------------------------------------
-- Xử lý từng loại Q (4.4)
-- ---------------------------------------------------------------------------
local function WorkType1(sect, m, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local defId = tonumber(m.v5) or -1
    local itemName = ExtractTag(m.memo, "#Y", "#W")

    if defId > 0 and FindBagByDefId(defId) ~= nil then
        if not qs.foundItemAt then
            qs.foundItemAt = nowMs
            Log("đã có vật phẩm Q (defId=" .. tostring(defId) .. ") trong túi, chờ server cập nhật xong.")
        end
        if nowMs - qs.foundItemAt >= 4000 then
            return ReturnQuest(sect, m, 1, nowMs)
        end
        return "SM_TIM_VAT_CHO_XONG"
    end
    qs.foundItemAt = nil

    if not C.TuMua then
        return AbandonOrStop(m, "TIM_VAT_TAT_TU_MUA", "ô Tự mua tắt, cần mua: " .. tostring(itemName), nowMs)
    end
    local money = MyMoney()
    local minMoney = tonumber(C.TienToiThieu) or 10000
    if money ~= nil and money < minMoney then
        return AbandonOrStop(m, "TIM_VAT_THIEU_TIEN", "không đủ tiền (" .. tostring(money) .. " < " .. tostring(minMoney) .. ") mua " .. tostring(itemName), nowMs)
    end
    if not Q.HasKey(m.memo, { "có thể mua tại", "mua tại" }) then
        Log("loại 1 không có nơi mua, món: ", itemName .. " | memo=" .. tostring(m.memo))
        return AbandonOrStop(m, "TIM_VAT_KHONG_CO_CHO_MUA", nil, nowMs)
    end

    local aims, all = FilterAims(m.memo, sect)
    local aim = aims[1] or all[1]
    if not aim then
        Log("loại 1 không đọc được toạ độ mua, món: ", itemName .. " | memo=" .. tostring(m.memo))
        return AbandonOrStop(m, "TIM_VAT_KHONG_CO_DIEM", nil, nowMs)
    end
    aim = SpecialAimOverride(m.memo, aim, sect)
    if (qs.buyTries or 0) >= 3 then
        Log("loại 1 mua hụt 3 lần, món: ", itemName)
        return AbandonOrStop(m, "TIM_VAT_MUA_HUT", nil, nowMs)
    end

    if qs.boughtAt and nowMs >= qs.boughtAt and (nowMs - qs.boughtAt) < 4000 then
        return "SM_TIM_VAT_CHO_MUA"
    end
    local npcName = (aim.name and aim.name ~= "") and aim.name or ExtractTag(m.memo, "#R", "#W")
    local wantTrim = Trim(itemName)
    local wantLow = U().GL(wantTrim)
    local gotItem = nil
    local itemsRead = 0
    KL3DUI.SetAutoTrain(false)
    Q.Queue(st, {
        function(t)
            if BoothOpen() then return nil end
            local r = SafeTalk(aim.x, aim.y, aim.scene, npcName, true, t, "sm_buy", 4)
            if r == "OPEN" or BoothOpen() then return nil end
            if r == "KET_CUNG" then st.stopReason = "KET_CUNG" return "STOP" end
            if r == "KHONG_THAY_NPC" then qs.buyTries = (qs.buyTries or 0) + 1 return "STOP" end
            return "WAIT"
        end,
        function(t)
            if BoothOpen() then return nil end
            local seller = U().NpcFind(npcName, aim.x, aim.y, 10) or U().NpcFind("", aim.x, aim.y, 6)
            local hit = ClickScriptOrKeys(seller, -1, nil, { ModSuMon.SHOP_OPEN_KEYS }, t)
            if not hit then
                Log("NPC bán đồ không có dòng mở shop: ", Q.OptionsText())
                qs.buyTries = (qs.buyTries or 0) + 1
                U().NpcClose()
                return "STOP"
            end
        end,
        function(t)
            if not BoothOpen() then
                qs.buyTries = (qs.buyTries or 0) + 1
                Log("chưa mở được cửa hàng NPC để mua: ", wantTrim)
                U().NpcClose()
                return "STOP"
            end
            gotItem, itemsRead = BuyBoothItem(function(nm)
                local tn = Trim(nm)
                if wantTrim == "" then return false end
                return tn == wantTrim or U().GL(tn) == wantLow or string.find(U().GL(tn), wantLow, 1, true) ~= nil
            end, 1)
            if gotItem then
                Log("đã gửi mua vật phẩm Q (slot shop đọc=" .. tostring(itemsRead) .. "): ", gotItem)
                qs.boughtAt = t
            else
                Log("shop NPC không có món (đã đọc " .. tostring(itemsRead) .. " ô): ", wantTrim)
                qs.buyTries = (qs.buyTries or 0) + 1
            end
        end,
        function()
            if U().ShopClose then U().ShopClose() end
            U().NpcClose()
        end,
    }, nowMs, "TIM_VAT_MUA")
    return "SM_TIM_VAT_MUA"
end

local function WorkType2(sect, m, qType, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local info = SECT_BY_SC[sect]
    local aims = FilterAims(m.memo, sect)
    local aim = aims[1]
    if not aim then
        Log("loại " .. tostring(qType) .. " không có điểm hợp lệ. Memo: ", m.memo)
        return AbandonOrStop(m, qType == 7 and "KHAI_QUANG_KHONG_CO_DIEM" or "DUA_THU_KHONG_CO_DIEM", nil, nowMs)
    end
    aim = SpecialAimOverride(m.memo, aim, sect)
    if (qs.talkTries or 0) >= 3 then
        Log("loại " .. tostring(qType) .. " nói NPC 3 lần chưa xong. Memo: ", m.memo)
        return AbandonOrStop(m, qType == 7 and "KHAI_QUANG_HUT" or "DUA_THU_HUT", nil, nowMs)
    end
    local npcName = (aim.name and aim.name ~= "") and aim.name or ExtractTag(m.memo, "#R", "#W")
    local r = SafeTalk(aim.x, aim.y, aim.scene, npcName, true, nowMs, "sm_t2", 6)
    if r == "KET_CUNG" then return Stop("KET_CUNG") end
    if r == "KHONG_THAY_NPC" then
        qs.talkTries = (qs.talkTries or 0) + 1
        return "SM_NOI_KHONG_THAY_NPC"
    end
    if r ~= "OPEN" then return "SM_DUA_THU_" .. r end
    KL3DUI.SetAutoTrain(false)
    local npc = U().NpcFind(npcName, aim.x, aim.y, 10) or U().NpcFind("", aim.x, aim.y, 6)
    Log("nói NPC loại " .. tostring(qType) .. ". Các dòng: ", Q.OptionsText())
    local hit = ClickScriptOrKeys(npc, info and info.script or -1, m.name, { ModSuMon.ACCEPT_KEYS[1], ModSuMon.ACCEPT_KEYS[2], ModSuMon.ACCEPT_KEYS[3] }, nowMs)
    if not hit then
        U().NpcClose()
        qs.talkTries = (qs.talkTries or 0) + 1
        return "SM_DUA_THU_KHONG_THAY_DONG"
    end
    Q.Queue(st, {
        function()
            if U().EnvVisible and U().EnvVisible("MissionReply_Env") == true then
                Log("cần đặt trang bị bằng tay")
                st.stopReason = "TRA_CAN_DAT_DO"
                return "STOP"
            end
        end,
        function() Q.Call("QuestFrameMissionContinue", 1) end,
        function() Q.Call("QuestFrameMissionComplete", 0) end,
        function()
            U().NpcClose()
            qs.talkTries = (qs.talkTries or 0) + 1
        end,
    }, nowMs, "DUA_THU")
    return "SM_DUA_THU"
end

local function WorkType3(sect, m, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local info = SECT_BY_SC[sect]
    if not info then return Stop("KHONG_RO_MON_PHAI") end

    local itemId, areaIdx = info.item, tonumber(m.v2) or -1
    local slot, act = nil, nil
    if info.items then
        for idx, candId in ipairs(info.items) do
            local s, a = FindBagByDefId(candId)
            if s ~= nil then
                slot, act, itemId, areaIdx = s, a, candId, idx
                break
            end
        end
    else
        slot, act = FindBagByDefId(itemId)
    end
    if slot == nil then
        Log("không có vật phẩm dùng tại vùng (id=" .. tostring(itemId) .. ") trong túi.")
        return AbandonSM(m, "MAT_VAT_PHAM_LOAI_3", nowMs)
    end
    if areaIdx < 1 or areaIdx > table.getn(info.area) then
        areaIdx = 1
        Log("loại 3: v2=" .. tostring(m.v2) .. " ngoài 1..4, tạm dùng vùng 1.")
    end
    local rect = info.area[areaIdx]
    local cx = math.floor((rect[1] + rect[3]) / 2 + 0.5)
    local cz = math.floor((rect[2] + rect[4]) / 2 + 0.5)

    local ui = U()
    local px, py = ui.GetPos()
    local inArea = (ui.GetScene() == sect) and px >= rect[1] and px <= rect[3] and py >= rect[2] and py <= rect[4]
    if not inArea or ui.Dist(px, py, cx, cz) > 4 then
        KL3DUI.SetAutoTrain(false)
        local _, mv = GAutoAdapter.MoveTo(cx, cz, sect, nowMs, 2)
        if mv == "KET_CUNG" then return Stop("KET_CUNG") end
        if mv ~= "ARRIVED" and not inArea then return "SM_VP_DI_" .. tostring(mv) end
    end

    if qs.usedAt and nowMs >= qs.usedAt and (nowMs - qs.usedAt) < 3000 then
        return "SM_VP_CHO"
    end
    if (qs.useTries or 0) >= 3 then
        return AbandonOrStop(m, "DUNG_VP_HUT", "dùng vật phẩm tại vùng 3 lần chưa xong.", nowMs)
    end
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "SM_VP_XUONG_NGUA" end
    end
    KL3DUI.SetAutoTrain(false)
    local okUse = ui.ActivateBagItem(act, slot)
    qs.usedAt = nowMs
    qs.useTries = (qs.useTries or 0) + 1
    Log("dùng vật phẩm loại 3 (id=" .. tostring(itemId) .. ", vùng " .. tostring(areaIdx) .. ", lần " .. tostring(qs.useTries) .. ") => " .. tostring(okUse))
    return "SM_DUNG_VP"
end

local function WorkFuBen(sect, m, list, targetSc, fbX, fbZ, fbScript, qType, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local ui = U()

    if qs.fbAbandonWait then
        if ui.GetScene() == sect then
            qs.fbAbandonWait = nil
            qs.fbWaitDone = nil
            if m.done then return ReturnQuest(sect, m, qType, nowMs) end
            return "SM_FB_DA_VE"
        end
        if nowMs - qs.fbAbandonWait >= 20000 then
            Log("hủy Q phó bản " .. tostring(fbScript) .. " sau 20 s vẫn ở scene " .. tostring(ui.GetScene()))
            qs.fbAbandonWait = nil
            if m.done then return ReturnQuest(sect, m, qType, nowMs) end
            return Stop("FB_KHONG_VE_MAP_PHAI")
        end
        return "SM_FB_CHO_VE"
    end

    if qs.fbWaitDone then
        local fbM = Q.ById(list, fbScript)
        if m.done or (fbM and ui.GetScene() ~= targetSc) then
            if fbM then
                local okCore = U().MissionAbandon and U().MissionAbandon(fbScript) or false
                if not okCore and DataPool and type(DataPool.Mission_Abnegate_Popup) == "function" then
                    pcall(function() DataPool:Mission_Abnegate_Popup(fbM.idx, fbM.name) end)
                    Q.Call("MessageBox_Self_OK_Clicked")
                end
                Log("hủy Q phó bản " .. tostring(fbScript) .. (okCore and " (Core)" or " (UI)"))
                qs.fbAbandonWait = nowMs
                qs.fbWaitDone = nil
                return "SM_FB_HUY"
            end
            qs.fbWaitDone = nil
            if m.done then return ReturnQuest(sect, m, qType, nowMs) end
        end
        if nowMs - qs.fbWaitDone < 8000 then
            return "SM_FB_CHO_XONG"
        end
        qs.fbWaitDone = nil
        qs.fbTries = (qs.fbTries or 0) + 1
        if qs.fbTries >= 2 then
            return AbandonOrStop(m, "FB_KHONG_XONG", "vào phó bản 2 lần nhưng Q sư môn chưa xong.", nowMs)
        end
    end

    local r = SafeTalk(fbX, fbZ, targetSc, "", true, nowMs, "sm_fb", 6)
    if r == "KET_CUNG" then return Stop("KET_CUNG") end
    if r ~= "OPEN" then return "SM_FB_" .. r end
    KL3DUI.SetAutoTrain(false)
    local npc = ui.NpcFind("", fbX, fbZ, 10)
    Log("nói NPC phó bản (" .. tostring(fbScript) .. "). Các dòng: ", Q.OptionsText())
    local hit = ClickWhereOpt(npc, function(o) return o.t == 10 or o.script == fbScript end, nowMs)
    if not hit then
        ui.NpcClose()
        qs.fbTries = (qs.fbTries or 0) + 1
        if qs.fbTries >= 2 then
            return AbandonOrStop(m, "FB_KHONG_THAY_DONG", "NPC phó bản không có dòng loại 10 / script " .. tostring(fbScript), nowMs)
        end
        return "SM_FB_KHONG_THAY_DONG"
    end
    Q.Queue(st, {
        function() Q.Call("QuestFrameAcceptClicked") end,
        function(t)
            ui.NpcClose()
            qs.fbWaitDone = t
        end,
    }, nowMs, "VAO_FB")
    return "SM_FB_VAO"
end

local function WorkType5(sect, m, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local petName = ExtractTag(m.memo, "#R", "#W")
    if HasPetNamed(petName) then
        return ReturnQuest(sect, m, 5, nowMs)
    end
    if not C.BatThu then
        return AbandonSM(m, "BO_Q_BAT_THU", nowMs)
    end
    if PetCountSafe() >= PetMaxSafe() then
        return Stop("PET_DAY")
    end
    local ui = U()
    local curSc = ui.GetScene()
    if curSc ~= ModSuMon.HVD_SCENE then
        local vhn = ModSuMon.VAN_HAM_NHI
        local r = SafeTalk(vhn.x, vhn.y, vhn.scene, vhn.npc, false, nowMs, "sm_hvd", 6)
        if r == "KET_CUNG" then return Stop("KET_CUNG") end
        if r ~= "OPEN" then return "SM_BAT_THU_DI_" .. r end
        local npc = ui.NpcFind(ui.ToGame(vhn.npc), vhn.x, vhn.y, 10) or ui.NpcFind("", vhn.x, vhn.y, 6)
        local optsTxt = Q.OptionsText()
        local hit = ClickScriptOrKeys(npc, -1, nil, { { "huyền vũ" } }, nowMs)
        if not hit then
            ui.NpcClose()
            Log("(thử nghiệm) Vân Hàm Nhi không có dòng Huyền Vũ. Các dòng: ", optsTxt)
            return Stop("BAT_THU_KHONG_VAO_112")
        end
        Log("(thử nghiệm) bấm dòng vào Huyền Vũ Đảo.")
        return "SM_BAT_THU_VAO_112"
    end

    -- Trong Huyền Vũ Đảo (scene 112)
    if qs.captureAt and nowMs >= qs.captureAt and (nowMs - qs.captureAt) < 6000 then
        return "SM_BAT_THU_CHO"
    end
    qs.badSid = qs.badSid or {}
    qs.missCnt = qs.missCnt or {}

    local px, py = ui.GetPos()
    local mob = nil
    local wantLow = ui.GL(petName)
    local mobs = ListMobsRaw()
    if mobs ~= nil then
        local bestD = 9999
        for _, x in ipairs(mobs) do
            if x.flag == 0 and x.hp ~= 0 and not qs.badSid[x.sid] then
                if wantLow == "" or x.name == petName or string.find(ui.GL(x.name), wantLow, 1, true) then
                    local d = ui.Dist(px, py, x.x, x.y)
                    if d < bestD then bestD = d mob = x end
                end
            end
        end
    else
        local found = ui.NpcFind(petName, px, py, 40)
        if found and not qs.badSid[found.sid] then mob = found end
    end

    if not mob then
        KL3DUI.SetAutoTrain(false)
        qs.hvdIdx = qs.hvdIdx or 1
        local pt = ModSuMon.HVD_PATROL[qs.hvdIdx]
        if ui.Dist(px, py, pt[1], pt[2]) <= 4 then
            qs.hvdIdx = qs.hvdIdx + 1
            if qs.hvdIdx > table.getn(ModSuMon.HVD_PATROL) then qs.hvdIdx = 1 end
            pt = ModSuMon.HVD_PATROL[qs.hvdIdx]
        end
        local _, mv = GAutoAdapter.MoveTo(pt[1], pt[2], ModSuMon.HVD_SCENE, nowMs, 3)
        if mv == "KET_CUNG" then return Stop("KET_CUNG") end
        return "SM_BAT_THU_TIM"
    end

    if ui.Dist(px, py, mob.x, mob.y) > 3 then
        KL3DUI.SetAutoTrain(false)
        local _, mv = GAutoAdapter.MoveTo(mob.x, mob.y, ModSuMon.HVD_SCENE, nowMs, 2)
        if mv == "KET_CUNG" then return Stop("KET_CUNG") end
        return "SM_BAT_THU_TIEP_CAN"
    end
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "SM_BAT_THU_XUONG_NGUA" end
    end
    KL3DUI.SetAutoTrain(false)
    if Player and Player.TalkToNpc then pcall(function() Player:TalkToNpc(mob.sid) end) end
    local okCast, via = false, ""
    if ui.FindAndCastSkill then
        okCast, via = ui.FindAndCastSkill(nil, 1, true, nowMs)
    end
    qs.captureAt = nowMs
    local miss = (qs.missCnt[mob.sid] or 0) + 1
    qs.missCnt[mob.sid] = miss
    if miss >= 3 then qs.badSid[mob.sid] = true end
    Log("(thử nghiệm) dùng kỹ năng bắt thú (1) lên sid=" .. tostring(mob.sid) .. " ok=" .. tostring(okCast) .. " via=" .. tostring(via) .. " (" .. tostring(miss) .. "/3) tên=", tostring(mob.name))
    return "SM_BAT_THU_CAST"
end

-- Chuyển byte VISCII chữ thường có dấu sang ASCII không dấu (phục vụ so tên map loại 6)
local VASCII = {
    [161]="a",[162]="a",[163]="a",[164]="a",[165]="a",[166]="a",[167]="a",[198]="a",[199]="a",[213]="a",[224]="a",[225]="a",[226]="a",[227]="a",[228]="a",[229]="a",[231]="a",
    [168]="e",[169]="e",[170]="e",[171]="e",[172]="e",[173]="e",[174]="e",[232]="e",[233]="e",[234]="e",[235]="e",
    [184]="i",[236]="i",[237]="i",[238]="i",[239]="i",
    [175]="o",[176]="o",[177]="o",[178]="o",[181]="o",[182]="o",[183]="o",[189]="o",[190]="o",[222]="o",[242]="o",[243]="o",[244]="o",[245]="o",[246]="o",[247]="o",[254]="o",
    [209]="u",[215]="u",[216]="u",[223]="u",[230]="u",[241]="u",[248]="u",[249]="u",[250]="u",[251]="u",[252]="u",
    [207]="y",[214]="y",[219]="y",[220]="y",[253]="y",
    [240]="d",
}

local function FoldMapName(s)
    local low = U().GL(tostring(s or ""))
    if low == "" then return "" end
    local out = {}
    local n = string.len(low)
    for i = 1, n do
        local b = string.byte(low, i)
        table.insert(out, VASCII[b] or string.sub(low, i, i))
    end
    local r = table.concat(out)
    r = string.gsub(r, "^%s+", "")
    r = string.gsub(r, "%s+$", "")
    r = string.gsub(r, "%d+$", "")
    r = string.gsub(r, "%s+$", "")
    r = string.gsub(r, "%s+", " ")
    return r
end

local function ExtractGatherItemName(memo)
    local s = tostring(memo or "")
    local pG = string.find(s, "#G", 1, true)
    if not pG then return "" end
    local pEnd = string.find(s, "#G", pG + 2, true)
    if not pEnd then pEnd = string.find(s, "#W", pG + 2, true) end
    local chunk = pEnd and string.sub(s, pG + 2, pEnd - 1) or string.sub(s, pG + 2)
    local u = Q.Between(chunk, "#u", "#u")
    if u and u ~= "" then return Trim(u) end
    chunk = string.gsub(chunk, "{[^}]*}", "")
    chunk = string.gsub(chunk, "#a[a-zA-Z]", "")
    chunk = string.gsub(chunk, "#[a-zA-Z]", "")
    return Trim(chunk)
end

local function ResolveGatherMap(memo, sect, fallbackSc)
    local s = tostring(memo or "")
    local low = U().GL(s)
    local taiG = U().GL(U().ToGame("tại"))
    local pTai = (taiG ~= "") and string.find(low, taiG, 1, true) or nil
    if pTai then
        local pY = nil
        local searchPos = pTai
        while searchPos do
            local tryY = string.find(s, "#Y", searchPos, true)
            if not tryY then break end
            if (tryY - searchPos) <= 20 then
                pY = tryY
                break
            end
            local nextTai = string.find(low, taiG, searchPos + string.len(taiG), true)
            if nextTai and nextTai < tryY then
                searchPos = nextTai
            else
                pY = tryY
                break
            end
        end
        if pY then
            local pW = string.find(s, "#W", pY + 2, true)
            local rawMap = pW and string.sub(s, pY + 2, pW - 1) or string.sub(s, pY + 2)
            local want = FoldMapName(rawMap)
            if want ~= "" then
                for sc = 9, 17 do
                    local nm = FoldMapName(Q.SceneName(sc))
                    if nm ~= "" and nm == want then return sc end
                end
                for sc = 9, 17 do
                    local nm = FoldMapName(Q.SceneName(sc))
                    if nm ~= "" and (string.find(want, nm, 1, true) or string.find(nm, want, 1, true)) then
                        return sc
                    end
                end
            end
        end
    end
    if fallbackSc ~= nil then return fallbackSc end
    return sect
end

local function ListGatherTrippers()
    if type(KL3D_ListTrippers) ~= "function" then return nil end
    local ok, raw = pcall(KL3D_ListTrippers)
    if not ok or type(raw) ~= "string" then return nil end
    if raw == "" then return {} end
    local out = {}
    local pos, n = 1, string.len(raw)
    while pos <= n do
        local sep = string.find(raw, ";", pos, true)
        local seg = sep and string.sub(raw, pos, sep - 1) or string.sub(raw, pos)
        pos = sep and (sep + 1) or (n + 1)
        if seg ~= "" then
            local f = {}
            local fp, fn = 1, string.len(seg)
            while fp <= fn do
                local c = string.find(seg, ",", fp, true)
                local tok = c and string.sub(seg, fp, c - 1) or string.sub(seg, fp)
                table.insert(f, tok)
                if not c then break end
                fp = c + 1
            end
            if table.getn(f) >= 5 and f[2] == "R" then
                table.insert(out, {
                    sid = tonumber(f[1]) or -1,
                    kind = f[2],
                    x = tonumber(f[3]) or 0,
                    y = tonumber(f[4]) or 0,
                    abil = tonumber(f[5]) or -1,
                    d0 = tonumber(f[6]) or -1,
                    d1 = tonumber(f[7]) or -1,
                })
            end
        end
    end
    return out
end

local function ReadActionState()
    if type(KL3D_ActionState) ~= "function" then return -1 end
    local ok, v = pcall(KL3D_ActionState)
    if not ok then return -1 end
    return tonumber(v) or -1
end

local function AutoMountEnabled()
    return (ModKyNangSong and ModKyNangSong.Config and ModKyNangSong.Config.UseMount == true)
        or (GAutoAdapter and GAutoAdapter.Config and (tonumber(GAutoAdapter.Config.RideDist) or 0) > 0)
end

local function RandInt(a, b)
    a = tonumber(a) or 0
    b = tonumber(b) or 0
    if a > b then a, b = b, a end
    if a == b then return a end
    return math.random(a, b)
end

local function BumpGatherSidMiss(qs, sid)
    qs.gSidMiss = qs.gSidMiss or {}
    local n = (qs.gSidMiss[sid] or 0) + 1
    qs.gSidMiss[sid] = n
    if n >= 3 then
        qs.gBadSid = qs.gBadSid or {}
        qs.gBadSid[sid] = true
        if qs.gTarget and qs.gTarget.sid == sid then
            qs.gTarget = nil
        end
        Log("[SM] bo diem sid=" .. tostring(sid) .. " (hut 3 lan)")
        return true
    end
    return false
end

local function RecordGatherMiss(qs, defId, pk)
    if defId > 0 and ModSuMon.GATHER_GP[defId] == nil and ModSuMon.GatherType[defId] == nil then
        qs.gMiss = qs.gMiss or {}
        local rec = qs.gMiss[pk.d0]
        if not rec then
            qs.gMiss[pk.d0] = { count = 1, lastSid = pk.sid }
        elseif rec.lastSid ~= pk.sid then
            rec.count = rec.count + 1
            rec.lastSid = pk.sid
            if rec.count >= 2 then
                ModSuMon.GatherBad[defId] = ModSuMon.GatherBad[defId] or {}
                if not ModSuMon.GatherBad[defId][pk.d0] then
                    ModSuMon.GatherBad[defId][pk.d0] = true
                    Log("[SM] bo ma diem thu thap sai " .. tostring(defId) .. " d0=" .. tostring(pk.d0))
                end
            end
        end
    end
    if BumpGatherSidMiss(qs, pk.sid) then
        return
    end
    if qs.gTarget and qs.gTarget.sid == pk.sid then
        qs.gTarget.lastAt = nil
        if (qs.gTarget.nearMs or 0) >= 15000 then
            qs.gBadSid = qs.gBadSid or {}
            qs.gBadSid[pk.sid] = true
            qs.gTarget = nil
            Log("[SM] bo diem sid=" .. tostring(pk.sid) .. " d0=" .. tostring(pk.d0) .. " (qua 15 s chua nhat duoc)")
        end
    end
end

local function WorkType6(sect, m, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local info = SECT_BY_SC[sect]
    local ui = U()
    local defId = tonumber(m.v6) or -1
    local gp = (defId > 0) and ModSuMon.GATHER_GP[defId] or nil
    local cnt = (defId > 0) and CountBagByDefId(defId) or 0
    if cnt >= 5 or m.done then
        return ReturnQuest(sect, m, 6, nowMs)
    end
    if qs.gatherLastCnt == nil or cnt > qs.gatherLastCnt then
        qs.gatherLastCnt = cnt
        qs.gatherLastIncAt = nowMs
    elseif nowMs >= (qs.gatherLastIncAt or nowMs) and (nowMs - (qs.gatherLastIncAt or nowMs)) >= 1200000 then
        return AbandonOrStop(m, "THU_THAP_QUA_20_PHUT", "20 phút không tăng món thu thập (id=" .. tostring(defId) .. ", đang có " .. tostring(cnt) .. "/5).", nowMs)
    end

    if not qs.gGpLogged then
        qs.gGpLogged = true
        if gp then
            Log("[SM] thu thap " .. tostring(defId) .. " dung bang GrowPoint: ma diem " .. tostring(gp.gp) .. " map " .. tostring(gp.sc))
        else
            Log("[SM] thu thap " .. tostring(defId) .. " khong co trong bang, tu hoc ma")
        end
    end

    if not qs.gTargetMap then
        qs.gTargetMap = ResolveGatherMap(m.memo, sect, gp and gp.sc or nil)
        qs.gItemName = ExtractGatherItemName(m.memo)
        if not qs.gInitLogged then
            qs.gInitLogged = true
            local showName = (qs.gItemName and qs.gItemName ~= "") and qs.gItemName or tostring(defId)
            Log("[SM] thu thap ", showName .. " x5 tai map " .. tostring(qs.gTargetMap))
        end
    end
    local targetMap = qs.gTargetMap
    local curSc = ui.GetScene()

    -- Chưa ở map cần nhặt => đi tới NPC giao Q (nếu là map mình) hoặc tâm vùng đầu tiên của map đó
    if curSc ~= targetMap then
        KL3DUI.SetAutoTrain(false)
        qs.gTarget = nil
        qs.gPick = nil
        local destX, destY = 95, 95
        if targetMap == sect and ModSuMon.GIVER[sect] then
            destX = ModSuMon.GIVER[sect].x
            destY = ModSuMon.GIVER[sect].y
        else
            local tInfo = SECT_BY_SC[targetMap]
            if tInfo and tInfo.area and tInfo.area[1] then
                local r = tInfo.area[1]
                destX = math.floor((r[1] + r[3]) / 2 + 0.5)
                destY = math.floor((r[2] + r[4]) / 2 + 0.5)
            end
        end
        local _, mv = GAutoAdapter.MoveTo(destX, destY, targetMap, nowMs, 3)
        if mv == "KET_CUNG" then return Stop("KET_CUNG") end
        return "SM_TT_DI_MAP"
    end

    local actState = ReadActionState()

    -- Máy trạng thái sau khi bấm KL3D_TripperActive: THAO_TAC -> BANG -> DEM
    -- Trong cả 3 phase: không chạy, không lên ngựa, không bật auto train.
    if qs.gPick then
        local pk = qs.gPick
        if nowMs < pk.at then pk.at = nowMs end
        if qs.gTarget and qs.gTarget.sid == pk.sid then
            qs.gTarget.lastAt = nil
        end
        local lootOpen = (ui.LootOpen and ui.LootOpen() == true) or false

        if pk.phase == "THAO_TAC" then
            if lootOpen then
                pk.phase = "BANG"
                pk.pickCount = 0
                pk.lastPickAt = nil
            elseif actState == 8 then
                pk.saw8 = true
                if (nowMs - pk.at) >= 15000 then
                    pk.phase = "DEM"
                    pk.demAt = nowMs
                end
                return "SM_TT_CHO"
            elseif pk.saw8 then
                if pk.end8At == nil or nowMs < pk.end8At then
                    pk.end8At = nowMs
                end
                if (nowMs - pk.end8At) >= 3000 or (nowMs - pk.at) >= 15000 then
                    pk.phase = "DEM"
                    pk.demAt = nowMs
                end
                return "SM_TT_CHO"
            else
                if (nowMs - pk.at) >= 3000 then
                    Log("[SM] nhat sid=" .. tostring(pk.sid) .. " => tui " .. tostring(pk.cnt0) .. " -> " .. tostring(cnt))
                    qs.gPick = nil
                    RecordGatherMiss(qs, defId, pk)
                    return "SM_TT_NHAT"
                end
                return "SM_TT_CHO"
            end
        end

        if pk.phase == "BANG" then
            if not lootOpen then
                pk.phase = "DEM"
                pk.demAt = nowMs
                return "SM_TT_CHO"
            end
            if (pk.pickCount or 0) >= 3 then
                if pk.lastPickAt == nil or nowMs < pk.lastPickAt or (nowMs - pk.lastPickAt) >= 1000 then
                    pk.phase = "DEM"
                    pk.demAt = nowMs
                    return "SM_TT_CHO"
                end
                return "SM_TT_NHAT"
            end
            if pk.lastPickAt == nil or nowMs < pk.lastPickAt or (nowMs - pk.lastPickAt) >= 1000 then
                if ui.PickAll then pcall(ui.PickAll) end
                pk.pickCount = (pk.pickCount or 0) + 1
                pk.lastPickAt = nowMs
            end
            return "SM_TT_NHAT"
        end

        if pk.phase == "DEM" then
            if pk.demAt == nil or nowMs < pk.demAt then pk.demAt = nowMs end
            if (nowMs - pk.demAt) < 1500 then
                return "SM_TT_CHO"
            end
            Log("[SM] nhat sid=" .. tostring(pk.sid) .. " => tui " .. tostring(pk.cnt0) .. " -> " .. tostring(cnt))
            qs.gPick = nil
            if cnt > pk.cnt0 then
                if not gp and defId > 0 and ModSuMon.GatherType[defId] ~= pk.d0 then
                    ModSuMon.GatherType[defId] = pk.d0
                    Log("[SM] hoc ma diem thu thap " .. tostring(defId) .. " = " .. tostring(pk.d0))
                end
                if qs.gMiss then qs.gMiss[pk.d0] = nil end
                if qs.gSidMiss then qs.gSidMiss[pk.sid] = nil end
                qs.gTarget = nil
            else
                RecordGatherMiss(qs, defId, pk)
                if lootOpen and ui.LootClose then
                    pcall(ui.LootClose)
                end
            end
            return "SM_TT_CHO"
        end

        qs.gPick = nil
        return "SM_TT_CHO"
    end

    if actState == 8 then
        return "SM_TT_CHO"
    end

    local trippers = ListGatherTrippers()
    if trippers == nil then
        if not qs.gNoListLogged then
            qs.gNoListLogged = true
            Log("[SM] Core chua co KL3D_ListTrippers, khong nhat duoc.")
        end
        return "SM_TT_TIM"
    end

    -- Log danh sách R lần đầu vào map, và log lại mỗi 60 s nếu danh sách sid đổi (tối đa 10 lần mỗi Q)
    qs.gMapLog = qs.gMapLog or { count = 0, lastAt = nil, lastSig = nil, lastMap = nil }
    local nR = table.getn(trippers)
    if nR > 0 and qs.gMapLog.count < 10 then
        local sids = {}
        for i = 1, nR do
            table.insert(sids, trippers[i].sid)
        end
        table.sort(sids)
        local sigParts = {}
        for i = 1, table.getn(sids) do
            table.insert(sigParts, tostring(sids[i]))
        end
        local sig = tostring(targetMap) .. ":" .. table.concat(sigParts, ",")
        local firstMap = (qs.gMapLog.lastMap ~= targetMap)
        if qs.gMapLog.lastAt and nowMs < qs.gMapLog.lastAt then
            qs.gMapLog.lastAt = nowMs
        end
        local needLog = firstMap or (qs.gMapLog.lastAt and (nowMs - qs.gMapLog.lastAt) >= 60000 and sig ~= qs.gMapLog.lastSig)
        if needLog then
            qs.gMapLog.count = qs.gMapLog.count + 1
            qs.gMapLog.lastAt = nowMs
            qs.gMapLog.lastSig = sig
            qs.gMapLog.lastMap = targetMap
            local parts = {}
            local chunkIdx = 0
            for i = 1, nR do
                local t = trippers[i]
                table.insert(parts, string.format("sid=%d(%.1f,%.1f,a=%d,d0=%d,d1=%d)", t.sid, t.x, t.y, t.abil, t.d0, t.d1))
                if table.getn(parts) >= 8 or i == nR then
                    chunkIdx = chunkIdx + 1
                    Log("[SM] R map=" .. tostring(targetMap) .. " lan=" .. tostring(qs.gMapLog.count) .. " #" .. tostring(chunkIdx) .. " (" .. tostring(nR) .. "): " .. table.concat(parts, "; "))
                    parts = {}
                end
            end
        end
    end

    -- Chọn ứng viên R hợp lệ (có gp thì chỉ chọn d0 == gp.gp; không có gp giữ cách học 46t/46u)
    qs.gBadSid = qs.gBadSid or {}
    local knownD0 = (gp and gp.gp) or ((defId > 0) and ModSuMon.GatherType[defId] or nil)
    local badMap = (not gp and defId > 0) and ModSuMon.GatherBad[defId] or nil
    local px, py = ui.GetPos()
    local best, bestPrio, bestD = nil, 99, 1e9
    for i = 1, nR do
        local t = trippers[i]
        if t.sid >= 0 and not qs.gBadSid[t.sid] then
            local okCand = false
            if knownD0 ~= nil then
                okCand = (t.d0 == knownD0)
            else
                okCand = not (badMap and badMap[t.d0])
            end
            if okCand then
                local prio = (knownD0 == nil) and ((t.abil <= 0) and 0 or 1) or 0
                local d = ui.Dist(px, py, t.x, t.y)
                if prio < bestPrio or (prio == bestPrio and d < bestD) then
                    bestPrio = prio
                    bestD = d
                    best = t
                end
            end
        end
    end

    if best then
        if not qs.gTarget or qs.gTarget.sid ~= best.sid then
            qs.gTarget = { sid = best.sid, nearMs = 0, lastAt = nil }
        end

        if bestD > 2.5 then
            qs.gTarget.lastAt = nil
            KL3DUI.SetAutoTrain(false)
            if not qs.gMoveAt or nowMs < qs.gMoveAt or (nowMs - qs.gMoveAt) >= 1500 then
                qs.gMoveAt = nowMs
                if type(AutoRunToTarget) == "function" then
                    pcall(AutoRunToTarget, best.x, best.y, targetMap)
                elseif GAutoAdapter and GAutoAdapter.MoveTo then
                    GAutoAdapter.MoveTo(best.x, best.y, targetMap, nowMs, 2)
                end
            end
            return "SM_TT_TOI"
        end

        -- Đồng hồ 15 s bỏ điểm: chỉ tính khi đã đứng gần điểm (<= 2.5) và không có gPick
        if qs.gTarget.lastAt ~= nil then
            if nowMs < qs.gTarget.lastAt then
                qs.gTarget.lastAt = nowMs
            else
                qs.gTarget.nearMs = (qs.gTarget.nearMs or 0) + (nowMs - qs.gTarget.lastAt)
                qs.gTarget.lastAt = nowMs
            end
        else
            qs.gTarget.lastAt = nowMs
        end
        if (qs.gTarget.nearMs or 0) >= 15000 then
            qs.gBadSid[best.sid] = true
            qs.gTarget = nil
            Log("[SM] bo diem sid=" .. tostring(best.sid) .. " d0=" .. tostring(best.d0) .. " (qua 15 s chua nhat duoc)")
            return "SM_TT_TIM"
        end

        KL3DUI.SetAutoTrain(false)
        if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
            if GAutoAdapter.Ride(false, nowMs) == "CASTING" then
                return "SM_TT_NHAT"
            end
        end
        if type(KL3D_TripperActive) ~= "function" then
            if not qs.gNoActLogged then
                qs.gNoActLogged = true
                Log("[SM] Core chua co KL3D_TripperActive, khong nhat duoc.")
            end
            return "SM_TT_TIM"
        end
        local okAct, resAct = pcall(KL3D_TripperActive, tostring(best.sid))
        local resStr = okAct and tostring(resAct or "") or "ERR"
        local isKnown = (resStr == "OK" or resStr == "BUSY" or resStr == "NOTFOUND" or resStr == "BADTYPE")
        local shouldLogClick = true
        if resStr == "BUSY" then
            if qs.gLastBusyLogAt and nowMs >= qs.gLastBusyLogAt and (nowMs - qs.gLastBusyLogAt) < 2000 then
                shouldLogClick = false
            else
                qs.gLastBusyLogAt = nowMs
            end
        else
            qs.gLastBusyLogAt = nil
            if not isKnown then
                if qs.gLastUnkLogAt and nowMs >= qs.gLastUnkLogAt and (nowMs - qs.gLastUnkLogAt) < 5000 then
                    shouldLogClick = false
                else
                    qs.gLastUnkLogAt = nowMs
                end
            end
        end
        if shouldLogClick then
            Log(string.format("[SM] bam diem sid=%d d0=%d a=%d (%.1f,%.1f) => %s",
                best.sid, best.d0, best.abil, best.x, best.y, resStr))
        end
        if resStr == "BUSY" then
            return "SM_TT_CHO"
        end
        if resStr == "NOTFOUND" or resStr == "BADTYPE" then
            qs.gBadSid[best.sid] = true
            qs.gTarget = nil
            return "SM_TT_TIM"
        end
        if resStr == "OK" then
            qs.gPick = {
                sid = best.sid,
                d0 = best.d0,
                cnt0 = cnt,
                at = nowMs,
                phase = "THAO_TAC",
                saw8 = false,
                end8At = nil,
                pickCount = 0,
                lastPickAt = nil,
                demAt = nil,
            }
            if qs.gTarget and qs.gTarget.sid == best.sid then
                qs.gTarget.lastAt = nil
            end
            return "SM_TT_NHAT"
        end
        qs.gSidUnkAt = qs.gSidUnkAt or {}
        local lastUnk = qs.gSidUnkAt[best.sid]
        if lastUnk == nil or nowMs < lastUnk or (nowMs - lastUnk) >= 5000 then
            qs.gSidUnkAt[best.sid] = nowMs
            if BumpGatherSidMiss(qs, best.sid) then
                return "SM_TT_TIM"
            end
        end
        return "SM_TT_CHO"
    end

    -- Không có ứng viên: lên ngựa (nếu Auto bật cưỡi ngựa) và tuần tra điểm ngẫu nhiên trong SECT_BY_SC[map].area
    qs.gTarget = nil
    KL3DUI.SetAutoTrain(false)
    local pInfo = SECT_BY_SC[targetMap] or info
    local areas = pInfo and pInfo.area or {}
    if table.getn(areas) == 0 then
        return AbandonOrStop(m, "THU_THAP_KHONG_CO_DIEM", "không có vùng thu thập.", nowMs)
    end
    local needNew = false
    if not qs.gPatrol then
        needNew = true
    else
        if nowMs < qs.gPatrol.at then qs.gPatrol.at = nowMs end
        if ui.Dist(px, py, qs.gPatrol.x, qs.gPatrol.y) <= 4 or (nowMs - qs.gPatrol.at) >= 30000 then
            needNew = true
        end
    end
    if needNew then
        local idx = RandInt(1, table.getn(areas))
        local rect = areas[idx]
        qs.gPatrol = { x = RandInt(rect[1], rect[3]), y = RandInt(rect[2], rect[4]), at = nowMs }
    end
    if AutoMountEnabled() and GAutoAdapter and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(true, nowMs) == "CASTING" then
            return "SM_TT_TUAN_TRA"
        end
    end
    local _, mv = GAutoAdapter.MoveTo(qs.gPatrol.x, qs.gPatrol.y, targetMap, nowMs, 3)
    if mv == "KET_CUNG" then return Stop("KET_CUNG") end
    return "SM_TT_TUAN_TRA"
end

local function WorkType8(sect, m, list, nowMs)
    local aim = Q.ParseAim(m.memo)
    if not aim then
        Log("loại 8 không có toạ độ phó bản. Memo: ", m.memo)
        return AbandonOrStop(m, "FB_KHAC_KHONG_CO_DIEM", nil, nowMs)
    end
    local targetSc = (aim.scene >= 0) and aim.scene or sect
    local fbInfo = SECT_BY_SC[targetSc]
    if not fbInfo then
        local bestD = 9999
        for _, info in pairs(ModSuMon.SECT) do
            local d = U().Dist(aim.x, aim.y, info.fb[1], info.fb[2])
            if d < bestD then bestD = d fbInfo = info end
        end
    end
    local fbScript = fbInfo and fbInfo.fb[3] or 0
    return WorkFuBen(sect, m, list, targetSc, aim.x, aim.y, fbScript, 8, nowMs)
end

local function WorkType9(sect, m, nowMs)
    local st = ModSuMon.State
    local aim = Q.ParseAim(m.memo)
    if not aim then
        KL3DUI.SetAutoTrain(false)
        if st.memoLogged ~= m.memo then
            st.memoLogged = m.memo
            Log("sổ Q không có toạ độ diệt quái. Nội dung: ", m.memo)
        end
        return "SM_KHONG_DOC_DUOC_DIEM"
    end
    if aim.scene < 0 then aim.scene = sect end
    aim = SpecialAimOverride(m.memo, aim, sect)
    return "SM_" .. Q.Fight(st, m.memo, aim, C.BanKinh, nowMs)
end

local function WorkType0(sect, m, nowMs)
    local lv = 0
    if Player and type(Player.GetData) == "function" then
        pcall(function() lv = tonumber(Player:GetData("LEVEL")) or 0 end)
    end
    if lv >= 150 then
        local r, npc = TalkGiver(sect, nowMs)
        if r ~= "OPEN" then return "SM_KHO_" .. r end
        if ClickScriptOrKeys(npc, -1, nil, { { "đồng môn tương trợ" } }, nowMs) then
            U().NpcClose()
            return "SM_KHO_TUONG_TRO"
        end
        U().NpcClose()
    end
    return AbandonOrStop(m, "NHIEM_VU_KHO", "Q yêu cầu kỹ năng sống.", nowMs)
end

local function Work(sect, m, list, qType, nowMs)
    local st = ModSuMon.State
    local aimCheck = Q.ParseAim(m.memo)
    if aimCheck and aimCheck.x == 183 and aimCheck.y == 231 and aimCheck.scene == 0 then
        return AbandonSM(m, "DIEM_183_231_0", nowMs)
    end
    local key = tostring(m.id) .. "|" .. tostring(m.memo or "")
    if st.curKey ~= key then
        st.curKey = key
        st.qState = {}
    end

    if qType == 1 then return WorkType1(sect, m, nowMs) end
    if qType == 2 then return WorkType2(sect, m, 2, nowMs) end
    if qType == 3 then return WorkType3(sect, m, nowMs) end
    if qType == 4 then
        local info = SECT_BY_SC[sect]
        if not info then return Stop("KHONG_RO_MON_PHAI") end
        return WorkFuBen(sect, m, list, sect, info.fb[1], info.fb[2], info.fb[3], 4, nowMs)
    end
    if qType == 5 then return WorkType5(sect, m, nowMs) end
    if qType == 6 then return WorkType6(sect, m, nowMs) end
    if qType == 7 then return WorkType2(sect, m, 7, nowMs) end
    if qType == 8 then return WorkType8(sect, m, list, nowMs) end
    if qType == 9 then return WorkType9(sect, m, nowMs) end
    if qType == 0 then return WorkType0(sect, m, nowMs) end

    -- Không rõ loại: thử nói NPC ở điểm nếu có, không thì đánh như cũ
    KL3DUI.SetAutoTrain(false)
    if st.memoLogged ~= m.memo then
        st.memoLogged = m.memo
        Log("không rõ loại Q, nội dung: ", m.memo)
    end
    if aimCheck then return WorkType9(sect, m, nowMs) end
    return "SM_KHONG_DOC_DUOC_DIEM"
end

-- ---------------------------------------------------------------------------
-- Vòng chính
-- ---------------------------------------------------------------------------
function ModSuMon.Step(nowMs)
    if not C.Enabled then return "SM_OFF" end
    local st = ModSuMon.State
    CheckEvtProbe(nowMs)
    if Q.RunQueue(st, nowMs, "Sư Môn") then return "SM_" .. tostring(st.qTag or "THAO_TAC") end
    if st.stopReason then
        local why = st.stopReason
        st.stopReason = nil
        return Stop(why)
    end

    local sect = Q.MySectMap()
    if not sect or not ModSuMon.GIVER[sect] or not SECT_BY_SC[sect] then
        return Stop("KHONG_RO_MON_PHAI")
    end
    if GAutoAdapter then GAutoAdapter.MySect = sect end

    local list = Q.ReadMissions()
    local m = FindSM(list, sect)

    if st.returning then
        if not m then
            st.returning = nil
            st.retTries = 0
            st.curKey = nil
            st.seenKey = nil
            st.qState = nil
            AddRound()
            Log("trả Q xong, vòng " .. tostring(CurrentRounds()) .. " (loại " .. tostring(st.returnType or "?") .. ")")
        elseif nowMs - (st.returnAt or 0) >= 3000 then
            st.returning = nil
            st.retTries = (st.retTries or 0) + 1
            if st.retTries >= 3 then
                Log("trả Q 3 lần chưa xong. Các dòng: ", Q.OptionsText())
                return Stop("TRA_Q_KHONG_XONG")
            end
        else
            return "SM_TRA_CHO"
        end
    end

    if st.accepting then
        if m then
            st.accepting = nil
            st.wait15Until = nil
            st.wait15TryAt = nil
            st.tries = 0
            st.curKey = nil
            st.qState = nil
            st.seenKey = tostring(m.id) .. "|" .. tostring(m.memo or "")
            LogNewQuest(m, ClassifyQuest(m))
        elseif nowMs - (st.acceptAt or 0) < 3000 then
            return "SM_CHO_NHAN"
        else
            st.accepting = nil
            local ref = CheckRefusal(nowMs)
            if ref == "HET_LUOT_NGAY" then
                return Stop("HET_LUOT_NGAY")
            elseif ref == "CHO_15_PHUT" then
                EnterWait15(nowMs, "hệ thống báo 15 phút")
                return "SM_CHO_15_PHUT"
            end
            if st.wait15Until and nowMs < st.wait15Until then
                st.wait15TryAt = nowMs
                return "SM_CHO_15_PHUT"
            end
            st.tries = (st.tries or 0) + 1
            Log("nhận hụt lần " .. tostring(st.tries) .. ". Dòng hội thoại: ", tostring(st.lastOpts) .. " || cấp 2: " .. tostring(st.lastOpts2 or ""))
            if st.tries >= 2 then return Stop("KHONG_NHAN_DUOC") end
        end
    end

    if not m then return Accept(sect, list, nowMs) end

    if m.fail then
        return AbandonSM(m, "Q_THAT_BAI", nowMs)
    end

    local qType = ClassifyQuest(m)
    local seenKey = tostring(m.id) .. "|" .. tostring(m.memo or "")
    if st.seenKey ~= seenKey then
        st.seenKey = seenKey
        LogNewQuest(m, qType)
    end

    if m.done then
        -- Riêng loại 4 / 8: nếu còn Q phó bản trong sổ hoặc chưa về map phái thì xử lý thoát phó bản trước
        if (qType == 4 or qType == 8) and st.qState and (st.qState.fbAbandonWait or st.qState.fbWaitDone) then
            return Work(sect, m, list, qType, nowMs)
        end
        return ReturnQuest(sect, m, qType, nowMs)
    end

    return Work(sect, m, list, qType, nowMs)
end

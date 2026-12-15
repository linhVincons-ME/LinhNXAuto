-- ============================================================================
-- Mở Tàng Bảo Đồ (demo, 06/12, Sandy). Kiểm kê: PHAN_TICH_NHIEM_VU.md mục 6.
-- GAutoFree (NhiemVuDaoBTD, "Auto mở Bảo Tàng Đồ từ A -> Z"): dùng bản đồ, tới chỗ đào (phù về + xa phu), đánh quái
--   hiện ra, nhặt đồ (chìa khóa / dược phẩm / thực phẩm / đạo cụ trân thú), 6 chìa khóa thì báo động; đếm "vòng BTĐ".
-- Kiếm Long: chưa xác nhận server có rơi Tàng Bảo Đồ (câu Q3). Có bản đồ Bảo Tàng Động (cổng ở Đôn Hoàng 149,38).
-- Vòng làm (với mỗi bản đồ trong túi, tên có "tàng bảo đồ" / "bảo tàng đồ" / "bảo đồ"):
--   1. Đọc mô tả vật phẩm (hàm GetItemDesc của game) tìm "x,y" và tên bản đồ => đi tới đó (sơ đồ Tiên nhân chỉ lộ).
--      Không đọc được toạ độ => dùng tại chỗ (game thường báo vị trí đúng), ghi mô tả ra log.
--   2. Dùng bản đồ (hàm dùng vật phẩm của game), 40 s đánh quái quanh chỗ đứng + nhặt bọc.
--   3. Hết bản đồ => DỪNG. Dùng 2 lần mà số bản đồ không giảm => DỪNG (ghi mô tả để Sandy gửi lại).
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModTangBaoDo = ModTangBaoDo or {}
ModTangBaoDo.Config = ModTangBaoDo.Config or {}
local C = ModTangBaoDo.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15

ModTangBaoDo.VER = "BTD-2 server-id (15/12)"
ModTangBaoDo.ITEM_KEYS = { "tàng bảo đồ", "bảo tàng đồ", "bảo đồ" }
-- Dữ liệu chuẩn trích từ server gốc (event_chengxiongdatu.lua / event_diaorubaozang.lua)
ModTangBaoDo.SCRIPT_TRUNG_HUNG = 229020
ModTangBaoDo.MISSION_TRUNG_HUNG = 1200
ModTangBaoDo.SCRIPT_KHO_BAU = 229021
ModTangBaoDo.MAP_ITEM_IDS = { [30000000] = true, [30505205] = true }
ModTangBaoDo.State = { rounds = 0, noDrop = 0 }

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Tàng Bảo Đồ: " .. tostring(msg or ""), raw) end

local function Stop(why)
    KL3DUI.SetAutoTrain(false)
    Log("DỪNG - ", why)
    ModTangBaoDo.State = { rounds = 0, noDrop = 0 }
    return "BTD_DUNG_" .. why
end

function ModTangBaoDo.Reset() ModTangBaoDo.State = { rounds = 0, noDrop = 0 } end

local function ItemDesc(act, slot)
    local d = ""
    local tries = {
        function() return act:GetItemDesc() end,
        function() return act:GetDesc() end,
        function() return PlayerPackage:GetItemDesc(slot) end,
        function() return GetItemDesc(slot) end,
    }
    for _, f in ipairs(tries) do
        local ok, r = pcall(f)
        if ok and r and tostring(r) ~= "" then d = tostring(r) break end
    end
    return d
end

--- Tìm toạ độ trong mô tả: "#{_INFOAIMx,y,scene}" hoặc "<tên bản đồ> ... x,y" / "(x,y)"
local function ParseDesc(desc)
    local aim = Q.ParseAim(desc)
    if aim and aim.scene >= 0 then return aim end
    local _, _, x, y = string.find(desc, "(%d+)%s*[,/]%s*(%d+)")
    if not x then return nil end
    -- tên bản đồ: scene thế giới chính có tên nằm trong mô tả
    if KLMapGraph and KLMapGraph.Known then
        for sc, _ in pairs(KLMapGraph.Known) do
            local nm = Q.SceneName(sc)
            if nm ~= "" and string.find(desc, nm, 1, true) then
                return { x = tonumber(x), y = tonumber(y), scene = sc }
            end
        end
    end
    return nil
end

local function IsMapItem(ui, act, i)
    if not act or ui.ActionId(act) <= 0 then return false end
    if ui.BagItemDefId then
        local def = ui.BagItemDefId(act, i)
        if def and ModTangBaoDo.MAP_ITEM_IDS[def] then return true end
    end
    return Q.HasKey(ui.BagItemName(act, i), ModTangBaoDo.ITEM_KEYS)
end

local function FindMapInBag()
    local ui = U()
    local mx = 60
    if ui.BagMax then mx = ui.BagMax() end
    for i = 0, mx - 1 do
        local act = ui.BagAction(i)
        if IsMapItem(ui, act, i) then
            return i, act, ui.BagItemName(act, i)
        end
    end
    return nil, nil, ""
end

local function CountMaps()
    local ui = U()
    local n = 0
    local mx = 60
    if ui.BagMax then mx = ui.BagMax() end
    for i = 0, mx - 1 do
        local act = ui.BagAction(i)
        if IsMapItem(ui, act, i) then
            local k = ui.ItemNum(act)
            if k < 1 then k = 1 end
            n = n + k
        end
    end
    return n
end

function ModTangBaoDo.Step(nowMs)
    if not C.Enabled then return "BTD_OFF" end
    local st = ModTangBaoDo.State
    local ui = U()

    -- Đang đánh sau khi dùng bản đồ
    if st.fightUntil then
        if nowMs < st.fightUntil then
            if ui.NpcDialogOpen() then ui.NpcClose() end
            if ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
                KL3DUI.SetAutoTrain(false)
                if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "BTD_XUONG_NGUA" end
            end
            __KL3D_OUT = nil
            pcall(ui.FightStep, false, tonumber(C.BanKinh) or 15, -1, st.cx, st.cy, nowMs)
            if not st.pickAt or nowMs - st.pickAt >= 2500 then
                st.pickAt = nowMs
                if ui.PickAll then pcall(ui.PickAll) end
            end
            return "BTD_DANH_" .. tostring(__KL3D_OUT or "")
        end
        st.fightUntil = nil
        KL3DUI.SetAutoTrain(false)
        local left = CountMaps()
        if left >= (st.countBefore or 0) then st.noDrop = st.noDrop + 1 else st.noDrop = 0 st.rounds = st.rounds + 1 end
        Log("xong lượt, còn " .. left .. " bản đồ, đã mở " .. st.rounds)
        if st.noDrop >= 2 then
            Log("dùng 2 lần mà bản đồ không giảm. Mô tả: ", tostring(st.desc or ""))
            return Stop("DUNG_KHONG_DUOC")
        end
        st.target = nil
        return "BTD_XONG_LUOT"
    end

    local slot, act, nm = FindMapInBag()
    if not slot then return Stop("HET_BAN_DO") end
    KL3DUI.SetAutoTrain(false)

    if not st.target then
        st.desc = ItemDesc(act, slot)
        st.target = ParseDesc(st.desc) or { here = true }
        if st.target.here then
            Log("không đọc được toạ độ, dùng tại chỗ. Vật phẩm ", nm .. " | mô tả: " .. st.desc)
        else
            Log("tới " .. st.target.x .. "," .. st.target.y .. " scene " .. st.target.scene .. " để mở ", nm)
        end
    end
    local t = st.target
    if not t.here then
        local px, py = ui.GetPos()
        if ui.GetScene() ~= t.scene or ui.Dist(px, py, t.x, t.y) > 2 then
            local _, m = GAutoAdapter.MoveTo(t.x, t.y, t.scene, nowMs, 1)
            return "BTD_DI_" .. tostring(m)
        end
        if ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
            if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "BTD_XUONG_NGUA" end
        end
    end
    st.countBefore = CountMaps()
    local ok = ui.ActivateBagItem(act, slot)
    Log("dùng ", nm .. (ok and "" or " (chưa dùng được)"))
    st.cx, st.cy = ui.GetPos()
    st.fightUntil = nowMs + 40000
    return "BTD_MO_BAN_DO"
end

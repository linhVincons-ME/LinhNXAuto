-- ============================================================================
-- Ưu tiên 1: Chạy Thương Nhân
-- Viết lại theo hành vi của GAutoFree (AutoAccount.RunningTrade, AIModes.THUONGNHAN,
-- CharStatuses.RUNNING_THUONGNHAN, TraderModes Chạy đi / Chạy về / IDLE / SellBuy).
--
-- Chu trình của GAutoFree:
--  1. Cần ID bản đồ thành bang mình và thành bang bạn (thiếu thì báo và dừng).
--  2. Chưa có Ngân phiếu (vật phẩm 40002000): về thành bang mình, tới NPC thương nhân
--     (149,56), chọn dòng "nhận phiếu" (script 805012, lựa chọn 2). Không bật "Tự nhận
--     phiếu" thì dừng.
--  3. Tới thành đích, đứng cạnh NPC (<= 3 ô): mở cửa hàng (lựa chọn 5), bán hàng có lãi,
--     rồi mua hàng mới (mua 3 cái mỗi lần) cho tới khi hết tiền phiếu hoặc không còn món hợp.
--       - Tự chọn: món có chênh lệch giá lịch sử cao nhất; chưa có lịch sử thì món đắt
--         nhất còn mua được.
--       - Theo chỉ định: chỉ mua món đã chọn của thành đó, giá >= "giá cao hơn" (nếu tích).
--  4. Đổi chiều: tới thành bạn thì quay về, về thành mình thì đi tiếp.
--  5. Về tới thành mình mà tiền phiếu >= mức cần: chọn "trả phiếu" (lựa chọn 3), cộng 1
--     lượt. Đủ số lượt thì dừng.
--  "Chỉ chạy": chỉ chạy qua lại, không mua bán.
-- ============================================================================
ModThuongNhan = ModThuongNhan or {}
ModThuongNhan.Config = ModThuongNhan.Config or {}
local C = ModThuongNhan.Config
if C.Enabled == nil then C.Enabled = false end
C.HomeCityMapId   = C.HomeCityMapId or -1   -- ID bản đồ thành bang mình (tboxIDBang)
C.FriendCityMapId = C.FriendCityMapId or -1 -- ID bản đồ thành bang bạn (tBoxIDFriend)
C.Turns           = C.Turns or 8            -- numTNRounds (0 = không giới hạn)
C.FixKetThanh     = C.FixKetThanh or false
C.TuNhanPhieu     = C.TuNhanPhieu or false  -- cboTNTuNhanPhieu
C.RunOnly         = C.RunOnly or false      -- cboxTNRunOnly
C.BuyMode         = C.BuyMode or 0          -- TNBuyingMode: 0 tự chọn, 1 theo chỉ định
C.HomeItem        = C.HomeItem or 0         -- cboTNMinhItem (ID hàng)
C.FriendItem      = C.FriendItem or 0       -- cboTNFriendItem
C.HomeMinPrice    = C.HomeMinPrice or 0     -- txtTNMinhGiaHigher (0 = không giới hạn)
C.FriendMinPrice  = C.FriendMinPrice or 0   -- txtTNFriendGia
C.NpcX            = C.NpcX or 149           -- GlobalSettings.TNNPC_X
C.NpcY            = C.NpcY or 56            -- GlobalSettings.TNNPC_Y
C.NpcName         = C.NpcName or ""         -- tên NPC (để mở hội thoại bằng TalkToNpc)
C.BuyClick        = C.BuyClick or "Sub"     -- cách bấm mua trong cửa hàng: "Sub" / "Do"
-- Sandy 05/12: chạy Thương nhân thì KHÔNG lên ngựa (Khai khoáng vẫn dùng ngựa).
if C.SellPacket == nil then C.SellPacket = true end -- bán bằng gói CGShopSell (Core: KL3D_ShopSell); false = chuột phải
ModThuongNhan.TN_VER = "TN-13 ban goi tin, khong ngua (05/12)"

local NOTE_ID = 40002000                    -- Ngân phiếu thương nhân
local GOODS_MIN, GOODS_MAX = 20400001, 20400999 -- Hàng thương nhân (bảng TNItem)
local SCRIPT_TN = 805012
local OPT_NHAN, OPT_SHOP, OPT_TRA = 2, 5, 3

-- Từ khóa dòng hội thoại (UTF-8, đổi sang mã game khi dùng)
local KEY_NHAN = { "nhận ngân phiếu", "nhận phiếu", "lĩnh phiếu" }
local KEY_SHOP = { "mua bán", "giao dịch", "mua hàng", "buôn bán", "cửa hàng" }
-- Kiếm Long: "Nhận ngân phiếu", "Hoàn trả ngân phiếu", "Giao ngân phiếu quá hạn" (dòng cuối KHÔNG được bấm)
local KEY_TRA  = { "hoàn trả ngân phiếu", "hoàn trả phiếu" }
local KEY_NEVER = { "quá hạn" }

ModThuongNhan.State = ModThuongNhan.State or {}
local function NewState()
    return { mode = "GO", doneTurns = 0, phase = "", last = {}, prices = {}, origin = {}, buyFloor = nil, msg = "" }
end
if not ModThuongNhan.State.mode then ModThuongNhan.State = NewState() end

function ModThuongNhan.Reset() ModThuongNhan.State = NewState() end
function ModThuongNhan.GoHome()
    ModThuongNhan.State.mode = "BACK"
    ModThuongNhan.State.phase = ""
end

local function U() return KL3DUI end
local function K(list) return (KL3DUI and KL3DUI.K) and KL3DUI.K(list) or list end
local function GL(s) return (KL3DUI and KL3DUI.GL) and KL3DUI.GL(s) or string.lower(s or "") end
local function Log(msg)
    local s = (KL3DUI and KL3DUI.ToGame) and KL3DUI.ToGame(msg) or msg
    GAutoAdapter.Log(s)
    ModThuongNhan.State.msg = s
end
local function Every(key, nowMs, ms)
    local st = ModThuongNhan.State
    local t = st.last[key]
    if t == nil or nowMs < t or (nowMs - t) >= ms then st.last[key] = nowMs return true end
    return false
end
local function Scene()
    local s = -1
    pcall(function() s = tonumber(GetSceneID()) or -1 end)
    return s
end
local function Pos()
    if KL3DUI and KL3DUI.GetPos then return KL3DUI.GetPos() end
    local x, y = 0, 0
    pcall(function() x, y = Player:GetPos() end)
    return (tonumber(x) or 0) / 1.6, (tonumber(y) or 0) / 1.6
end

-- ---------------------------------------------------------------------------
-- Túi đồ: ngân phiếu và hàng thương nhân
-- ---------------------------------------------------------------------------
local NOTE_KEYS = nil
local function FindNote()
    local ui = U()
    if not NOTE_KEYS then NOTE_KEYS = K({ "ngân phiếu", "ngan phieu" }) end
    for i = 0, ui.BagMax() - 1 do
        local act = ui.BagAction(i)
        if ui.ActionId(act) > 0 then
            local def = ui.BagItemDefId(act, i)
            if def == NOTE_ID or ui.MatchAny(GL(ui.BagItemName(act, i)), NOTE_KEYS) then
                return i, act
            end
        end
    end
    return nil
end

-- Tiền hiện có / mức cần của ngân phiếu: đọc từ mô tả vật phẩm (2 số lớn đầu tiên).
-- Trả nil nếu không đọc được.
local function NoteMoney(slot, act)
    local desc = ""
    pcall(function() if act and act.GetDesc then desc = tostring(act:GetDesc() or "") end end)
    if desc == "" and type(GetItemDesc) == "function" then pcall(function() desc = tostring(GetItemDesc(slot) or "") end) end
    -- Ghi mô tả phiếu 1 lần mỗi phiên để đối chiếu cách game ghi số tiền.
    if desc ~= "" and not ModThuongNhan._noteDescLogged then
        ModThuongNhan._noteDescLogged = true
        GAutoAdapter.Log("Thuong nhan: mo ta ngan phieu = " .. string.sub(desc, 1, 200))
    end
    -- Bỏ mã màu "#cFFFFFF", "#{...}" và gộp tiền dạng "94·50" / "94.50" (vàng·bạc) thành 9450.
    desc = string.gsub(desc, "#{[^}]*}", " ")
    desc = string.gsub(desc, "#c%x%x%x%x%x%x", " ")
    desc = string.gsub(desc, "#%a", " ")
    desc = string.gsub(desc, "(%d+)[%.," .. string.char(183) .. "](%d%d)", "%1%2")
    local nums = {}
    for n in string.gfind(desc, "(%d+)") do
        local v = tonumber(n)
        if v and v >= 100 then table.insert(nums, v) end
        if table.getn(nums) >= 2 then break end
    end
    if table.getn(nums) >= 2 then return nums[1], nums[2] end
    return nil, nil
end

local function GoodsInBag()
    local ui, out = U(), {}
    for i = 0, ui.BagMax() - 1 do
        local act = ui.BagAction(i)
        if ui.ActionId(act) > 0 then
            local def = ui.BagItemDefId(act, i)
            if def >= GOODS_MIN and def <= GOODS_MAX then
                table.insert(out, { slot = i, act = act, def = def, name = ui.BagItemName(act, i) })
            end
        end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- NPC: mở hội thoại và chọn dòng
-- ---------------------------------------------------------------------------
local function DialogCount()
    local n = 0
    local f = U().Fn("GetNPCEventList_Num")
    if f then pcall(function() n = tonumber(f()) or 0 end) end
    return n
end

-- Mở hội thoại NPC thương nhân bằng hàm của chính game (Core.dll: KL3D_FindNpc + KL3D_TalkNpc).
-- Không gọi TalkToNpc với tham số đoán / thiếu tham số.
local function OpenDialog(nowMs)
    if DialogCount() > 0 then return true end
    if not (U().NpcApiReady and U().NpcApiReady()) then
        if Every("warnCore", nowMs, 20000) then Log("Thương nhân: Core.dll cũ, chưa tự mở được NPC. Tắt game, chạy Build_Auto.bat rồi mở lại.") end
        return false
    end
    local name = (C.NpcName ~= "" and U().ToGame) and U().ToGame(C.NpcName) or C.NpcName
    local npc = U().NpcFind(name, C.NpcX, C.NpcY, 4.0)
    if not npc and name ~= "" then npc = U().NpcFind("", C.NpcX, C.NpcY, 3.0) end
    if not npc then
        if Every("warnNpc", nowMs, 15000) then Log(string.format("Thương nhân: không thấy NPC cạnh (%d,%d).", C.NpcX, C.NpcY)) end
        return false
    end
    local open = U().NpcTalk(npc, nowMs, "tn")
    return open
end

-- Chọn dòng hội thoại: ưu tiên dòng có script 805012 + đúng lựa chọn, sau đó theo chữ.
-- Không bao giờ bấm dòng "quá hạn" (lựa chọn 7). Luôn bấm đủ 3 tham số (dòng, script, lựa chọn).
local OPT_NEVER = 7
local function ChooseOption(optIndex, keys)
    local opts = U().NpcOptions()
    if table.getn(opts) == 0 then return false end
    local gk, never = K(keys), K(KEY_NEVER)
    local byText = nil
    for _, o in ipairs(opts) do
        local lt = GL(o.text)
        local bad = U().MatchAny(lt, never) or (o.script == SCRIPT_TN and o.opt == OPT_NEVER)
        if not bad then
            if o.script == SCRIPT_TN and o.opt == optIndex then return U().NpcClick(o.i, o.script, o.opt) end
            if byText == nil and o.kind == "id" and U().MatchAny(lt, gk) then byText = o end
        end
    end
    if byText ~= nil then return U().NpcClick(byText.i, byText.script, byText.opt) end
    return false
end

local function TalkOption(optIndex, keys, nowMs)
    if not OpenDialog(nowMs) then return false end
    return ChooseOption(optIndex, keys)
end

-- ---------------------------------------------------------------------------
-- Cửa hàng thương nhân
-- ---------------------------------------------------------------------------
-- Kiếm Long: "Cửa hàng thương nhân" mở cửa sổ Hiệu buôn thành thị; hàng đọc bằng EnumAction(i, "cityshop")
local function CityShopAct(i)
    if type(EnumAction) ~= "function" then return nil end
    local ok, a = pcall(EnumAction, i, "cityshop")
    if ok and a and U().ActionId(a) > 0 then return a end
    return nil
end

local function ShopOpen()
    if CityShopAct(0) then return true end
    local f = U().Fn("IsNpcShopOpen")
    if not f then return false end
    local open = false
    pcall(function() local v = f() open = (v == true or v == 1) end)
    return open
end

local function ActPrice(act)
    local p = 0
    pcall(function() if act.GetPrice then p = tonumber(act:GetPrice()) or 0 end end)
    return p
end

-- Giá trong Hiệu buôn: City:GetCityShopInfo(chỉ số, "tprice"), chỉ số bắt đầu từ 1 (log TN-9: 1=9450, 2=5100,
-- khớp giá trên màn hình 94·50, 51). Món thứ i của EnumAction(i, "cityshop") (đếm từ 0) là chỉ số i+1.
-- Luôn gọi đủ 2 tham số: gọi thiếu tham số làm hỏng lệnh trong game. Gọi qua CallAll để có cơ chế tự bỏ qua.
local function CityPrice(i, act)
    local total = tonumber(U().CallAll("GetCityShopInfo", 1, "total") or "") or 0
    if i + 1 <= total then
        local v = tonumber(U().CallAll("GetCityShopInfo", i + 1, "tprice") or "")
        if v and v > 1 then return v end
    end
    return ActPrice(act)
end

local function ShopItems()
    local out = {}
    if type(EnumAction) ~= "function" then return out end
    if CityShopAct(0) then
        for i = 0, 35 do
            local act = CityShopAct(i)
            if not act then break end
            local def = 0
            pcall(function() def = tonumber(act:GetDefineID()) or 0 end)
            local nm = ""
            pcall(function() nm = tostring(act:GetName() or "") end)
            table.insert(out, { idx = i, act = act, def = def, price = CityPrice(i, act), amount = 1, name = nm, city = true })
        end
        return out
    end
    for i = 0, 59 do
        local ok, act = pcall(EnumAction, i, "boothitem")
        if not ok or act == nil then break end
        local id = U().ActionId(act)
        if id > 0 then
            local def = 0
            pcall(function() if act.GetDefineID then def = tonumber(act:GetDefineID()) or 0 end end)
            local num = U().ItemNum(act)
            table.insert(out, { idx = i, act = act, def = def, price = ActPrice(act), amount = (num < 0) and 1 or num,
                                name = (function() local n = "" pcall(function() n = tostring(act:GetName() or "") end) return n end)() })
        end
    end
    return out
end

-- Lịch sử chênh lệch giá theo cặp thành (thay cho GA.GetItemSpread / UpdateTNItem)
local function PriceKey(def, scene) return tostring(def) .. "@" .. tostring(scene) end
local function RememberPrice(def, scene, price)
    if def > 0 and price > 0 then ModThuongNhan.State.prices[PriceKey(def, scene)] = price end
end
local function HistSpread(def, here, other)
    local p = ModThuongNhan.State.prices
    local buy, sell = p[PriceKey(def, here)], p[PriceKey(def, other)]
    if buy and sell and buy > 0 then return (sell - buy) / buy end
    return nil
end

-- Bán: chỉ bán hàng mua ở thành kia. Hàng không rõ nơi mua (mua tay) thì bán ở thành bạn.
-- Ở thành mình chỉ bán khi có lãi so với giá đã mua (GAutoFree: SellingPrice > BuyingPrice).
-- Bán 1 món: gói tin (Core KL3D_ShopSell, cùng nội dung gói Booth_SellItem của game) hoặc chuột phải.
local function SellOne(g)
    local st = ModThuongNhan.State
    if C.SellPacket and type(KL3D_ShopSell) == "function" and not st.packetOff then
        local ok, res, why = pcall(KL3D_ShopSell, tostring(g.slot))
        res = ok and tostring(res or "") or "ERR"
        if string.sub(res, 1, 2) == "OK" then
            if not st.packetLogged then
                st.packetLogged = true
                Log("Thương nhân: bán bằng gói tin (" .. res .. ")")
            end
            return true
        end
        if res == "OFF" then
            st.packetOff = true
            Log("Thương nhân: Core không dùng được bán gói tin (" .. tostring(why) .. ") - chuyển sang chuột phải.")
        elseif res == "NO_SHOP" then
            return false
        else
            Log("Thương nhân: bán gói tin lỗi " .. res .. " ô " .. tostring(g.slot))
            return false
        end
    elseif C.SellPacket and type(KL3D_ShopSell) ~= "function" and not st.packetWarned then
        st.packetWarned = true
        Log("Thương nhân: Core.dll cũ chưa có KL3D_ShopSell - tắt game, chạy Build_Auto.bat rồi mở lại. Tạm bán bằng chuột phải.")
    end
    return U().ActivateBagItem(g.act, g.slot)
end

local function SellGoods(here, other)
    local sold = 0
    local st = ModThuongNhan.State
    st.origin = st.origin or {}
    for _, g in ipairs(GoodsInBag()) do
        local from = st.origin[g.def]
        local paid = st.prices[PriceKey(g.def, from or other)]
        local now = st.prices[PriceKey(g.def, here)]
        local good
        if from == here then good = false
        elseif from == nil then good = (here == C.FriendCityMapId)
        else good = (here == C.FriendCityMapId) or paid == nil or now == nil or now > paid end
        if good and SellOne(g) then
            sold = sold + 1
            if paid and now then
                Log(string.format("Thương nhân: bán %s, mua %d, bán %d", g.name, paid, now))
            end
        end
    end
    return sold
end

local function PickBuy(items, here, other, cash)
    local isHome = (here == C.HomeCityMapId)
    if C.BuyMode == 1 then
        local want = isHome and C.HomeItem or C.FriendItem
        local floor = ModThuongNhan.State.buyFloor or (isHome and C.HomeMinPrice or C.FriendMinPrice) or 0
        for _, it in ipairs(items) do
            if it.def == want and it.amount > 0 and (cash == nil or it.price <= cash) and it.price >= floor then return it end
        end
        return nil
    end
    local best, bestSpread, bestPrice = nil, nil, -1
    for _, it in ipairs(items) do
        if it.amount > 0 and (cash == nil or it.price <= cash) then
            local s = HistSpread(it.def, here, other)
            if s ~= nil then
                if bestSpread == nil or s > bestSpread then best, bestSpread = it, s end
            elseif bestSpread == nil and it.price > bestPrice then
                best, bestPrice = it, it.price
            end
        end
    end
    return best
end

local function BuyGoods(here, other, cash)
    local items = ShopItems()
    for _, it in ipairs(items) do RememberPrice(it.def, here, it.price) end
    local it = PickBuy(items, here, other, cash)
    if not it then return 0 end
    local n = 0
    if it.city then
        -- Hàm của game City:DoCityShop(ô) - 1 tham số số, ô đếm từ 1 (đọc từ KL3DClient.exe: GuildCity DoCityShop).
        -- Mỗi lần gửi 1 yêu cầu mua; game tự chặn lệnh tiếp theo cho tới khi server trả lời.
        local f = U().Fn("DoCityShop")
        if f and pcall(f, it.idx + 1) then n = 1 end
    else
        for k = 1, 3 do
            if U().ClickAction(it.act, C.BuyClick) then n = n + 1 end
        end
    end
    ModThuongNhan.State.origin = ModThuongNhan.State.origin or {}
    if n > 0 then ModThuongNhan.State.origin[it.def] = here end
    if C.BuyMode == 1 and it.price > (ModThuongNhan.State.buyFloor or 0) then ModThuongNhan.State.buyFloor = it.price end
    return n, it
end

-- ---------------------------------------------------------------------------
-- Vòng lặp chính
-- ---------------------------------------------------------------------------
local function NearNpc()
    local x, y = Pos()
    return U().Dist(x, y, C.NpcX, C.NpcY) <= 3
end

local function GoNpc(mapId, nowMs)
    if Scene() ~= mapId then
        local ok, st = GAutoAdapter.GoToMap(mapId, nowMs)
        if C.FixKetThanh and st == "STUCK" and type(DoConfirm) == "function" then pcall(DoConfirm) end
        return false, st
    end
    local ok, st = GAutoAdapter.MoveTo(C.NpcX, C.NpcY, mapId, nowMs)
    return (st == "ARRIVED") or NearNpc(), st
end

function ModThuongNhan.Step(nowMs)
    local cfg = ModThuongNhan.Config
    if not cfg.Enabled then return "TN_OFF" end
    local st = ModThuongNhan.State
    if cfg.HomeCityMapId < 0 or cfg.FriendCityMapId < 0 or cfg.HomeCityMapId == cfg.FriendCityMapId then
        if Every("warnId", nowMs, 10000) then Log("Thương nhân: hãy nhập ID bản đồ thành bang mình và thành bang bạn.") end
        return "TN_THIEU_ID"
    end
    if cfg.Turns and cfg.Turns > 0 and st.doneTurns >= cfg.Turns then
        return "TN_XONG " .. st.doneTurns .. "/" .. cfg.Turns
    end
    GAutoAdapter.Config.UseRunFast = true
    GAutoAdapter.Config.StuckTimeoutMs = cfg.FixKetThanh and 2500 or 4500

    local scene = Scene()
    local home, friend = cfg.HomeCityMapId, cfg.FriendCityMapId

    -- 1. Ngân phiếu
    local noteSlot, noteAct = nil, nil
    if not cfg.RunOnly then
        noteSlot, noteAct = FindNote()
        if not noteSlot then
            if not cfg.TuNhanPhieu then
                if Every("warnNote", nowMs, 10000) then Log("Thương nhân: chưa có ngân phiếu. Bật \"Tự nhận phiếu\" hoặc tự nhận ở NPC.") end
                return "TN_CHUA_PHIEU"
            end
            local at, mv = GoNpc(home, nowMs)
            if not at then return "TN_VE_NHAN_PHIEU_" .. tostring(mv) end
            if Every("nhan", nowMs, 3000) then
                if TalkOption(OPT_NHAN, KEY_NHAN, nowMs) then Log("Thương nhân: đã chọn nhận ngân phiếu.")
                else Log("Thương nhân: chưa chọn được dòng nhận phiếu. Hãy bấm Hồi phục khi đang mở hội thoại NPC để xem Chẩn đoán.") end
            end
            st.mode = "GO"
            return "TN_NHAN_PHIEU"
        end
    end

    -- 2. Đổi chiều khi đã tới thành đích (GAutoFree: TraderMode -> SellBuy)
    local target = (st.mode == "GO") and friend or home
    -- Vừa nhận phiếu ở thành mình (hoặc bật Auto khi đang ở 1 trong 2 thành): giao dịch tại đây trước
    -- (GAutoFree: TraderMode = SellBuy)
    if not cfg.RunOnly and (scene == home or scene == friend) and st.tradedAt ~= scene then target = scene end
    local at, mv = GoNpc(target, nowMs)
    if not at then return "TN_" .. st.mode .. "_" .. tostring(mv) end

    if cfg.RunOnly then
        if st.mode == "BACK" then
            st.doneTurns = st.doneTurns + 1
            Log("Thương nhân: xong lượt " .. st.doneTurns)
        end
        st.mode = (st.mode == "GO") and "BACK" or "GO"
        return "TN_DOI_CHIEU"
    end

    -- 3. Tại NPC: trả phiếu nếu đủ tiền (ở thành mình)
    local cash, need = NoteMoney(noteSlot, noteAct)
    if scene == home and cash and need and cash >= need then
        if Every("tra", nowMs, 3000) and TalkOption(OPT_TRA, KEY_TRA, nowMs) then
            st.doneTurns = st.doneTurns + 1
            st.buyFloor = nil
            Log(string.format("Thương nhân: trả phiếu %d/%d, xong lượt %d", cash, need, st.doneTurns))
        end
        st.mode = "GO"
        return "TN_TRA_PHIEU"
    end

    if scene == home and not cash and Every("warnCash", nowMs, 60000) then
        Log("Thương nhân: chưa đọc được số tiền trên ngân phiếu nên Auto chưa tự trả phiếu. Hãy gửi dòng Chẩn đoán để bổ sung.")
    end

    -- 4. Mở cửa hàng, bán rồi mua
    if not ShopOpen() then
        if Every("shop", nowMs, 2500) then TalkOption(OPT_SHOP, KEY_SHOP, nowMs) end
        if (st.shopWait or 0) == 0 then st.shopWait = nowMs end
        if nowMs - st.shopWait > 15000 then
            Log("Thương nhân: không mở được cửa hàng NPC, đổi chiều.")
            st.shopWait = 0
            st.tradedAt = scene
            st.mode = (scene == home) and "GO" or "BACK"
            return "TN_KHONG_MO_SHOP"
        end
        return "TN_MO_SHOP"
    end
    st.shopWait = 0
    local other = (scene == home) and friend or home
    if Every("trade", nowMs, 1200) then  -- DoCityShop: chờ server trả lời lệnh mua trước
        st.sellRounds = st.sellRounds or 0
        if st.sellRounds < 4 then
            local sold = SellGoods(scene, other)
            if sold > 0 then st.sellRounds = st.sellRounds + 1 st.noGain = 0 return "TN_BAN" end
        end
        -- Lần mua trước không làm tăng số hàng trong túi (hết tiền / túi đầy) => thôi mua
        local goodsNow = 0
        for _, g in ipairs(GoodsInBag()) do
            local n = U().ItemNum(g.act)
            goodsNow = goodsNow + ((n > 0) and n or 1)
        end
        if st.buyCount ~= nil then
            if goodsNow <= st.buyCount then st.noGain = (st.noGain or 0) + 1 else st.noGain = 0 end
        end
        st.buyCount = nil
        local bought, it = 0, nil
        if (st.noGain or 0) < 2 then bought, it = BuyGoods(scene, other, cash) end
        if bought and bought > 0 then
            st.buyCount = goodsNow
            return "TN_MUA " .. tostring(it and it.name or "")
        end
        st.noGain = 0
        -- Không còn gì để mua/bán: đóng shop và đổi chiều
        local cs = U().Fn("CloseShop")
        if cs then pcall(cs) end
        st.tradedAt = scene
        st.sellRounds = 0
        st.mode = (scene == home) and "GO" or "BACK"
        if st.mode == "GO" then st.buyFloor = nil end
        return "TN_DOI_CHIEU"
    end
    return "TN_GIAODICH"
end

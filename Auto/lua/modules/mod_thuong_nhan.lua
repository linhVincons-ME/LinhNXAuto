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
if C.SellRatio == nil then C.SellRatio = 3.0 end    -- tỷ lệ bán max giá (sellPrice / buyPrice > 3.0, giống iAuto)
ModThuongNhan.TN_VER = "TN-28 chon thanh theo ten (30/12)"
ModThuongNhan.REOPEN_MS = 30000

-- Bảng 3 mức giá (thấp / giữa / cao) đã biết từ iAuto & ảnh game (TN-25).
ModThuongNhan.PRICE_LEVELS = {
    { 4900,  7140,  9450  }, -- Lương Thực
    { 7350,  10710, 14175 },
    { 9800,  14280, 18900 },
    { 12250, 17850, 23625 },
    { 14700, 21420, 28350 },
}
ModThuongNhan.PeakSeen = ModThuongNhan.PeakSeen or {}

function ModThuongNhan.UpdatePeakSeen(items)
    if type(items) ~= "table" then return end
    ModThuongNhan.PeakSeen = ModThuongNhan.PeakSeen or {}
    for _, it in ipairs(items) do
        local d = it and it.def
        local p = tonumber(it and it.price) or 0
        if d ~= nil and d ~= 0 and p > 0 then
            local old = tonumber(ModThuongNhan.PeakSeen[d]) or 0
            if p > old then ModThuongNhan.PeakSeen[d] = p end
        end
    end
end

function ModThuongNhan.PriceKnown(price)
    local p = tonumber(price) or 0
    if p <= 0 then return false end
    for _, lv in ipairs(ModThuongNhan.PRICE_LEVELS) do
        if p == lv[1] or p == lv[2] or p == lv[3] then
            return true
        end
    end
    return false
end

function ModThuongNhan.PricePeak(def, price)
    local p = tonumber(price) or 0
    for _, lv in ipairs(ModThuongNhan.PRICE_LEVELS) do
        if p == lv[1] or p == lv[2] or p == lv[3] then
            return lv[3]
        end
    end
    local seen = (def ~= nil and def ~= 0 and ModThuongNhan.PeakSeen) and ModThuongNhan.PeakSeen[def] or 0
    seen = tonumber(seen) or 0
    local est = (p > 0) and math.floor(p * 9450 / 7140 + 0.5) or 0
    if est > seen then return est end
    return seen
end

function ModThuongNhan.PriceIsLow(price)
    local p = tonumber(price) or 0
    if p <= 0 then return false end
    for _, lv in ipairs(ModThuongNhan.PRICE_LEVELS) do
        if p == lv[1] then return true end
    end
    return false
end

local NOTE_ID = 40002000                    -- Ngân phiếu thương nhân
local GOODS_MIN, GOODS_MAX = 20400001, 20400999 -- Hàng thương nhân (bảng TNItem)
local SCRIPT_TN = 805012
local OPTS_NHAN = { 2, 192 }                -- iAuto method_473
local OPTS_SHOP = { 5, 22024 }              -- iAuto method_474
local OPTS_TRA  = { 3, 193 }                -- iAuto method_472

-- Bảng giá nhóm hàng chính theo cấp shop (iAuto). Nâng cấp shop thì sửa bảng; giá ngoài bảng log 'TN-23 gia la'.
local BUY_PRICES_LV1 = {
    [4900] = true, [14700] = true, [21420] = true, [28350] = true,
    [7140] = true, [9450] = true, [7350] = true, [17010] = true,
    [14175] = true, [12250] = true, [17850] = true, [23625] = true,
    [9800] = true, [14280] = true, [18900] = true,
}
local BUY_PRICES_LV2 = {
    [14700] = true, [21420] = true, [28350] = true,
    [7140] = true, [9450] = true, [7350] = true, [17010] = true,
    [14175] = true, [12250] = true, [17850] = true, [23625] = true,
    [9800] = true, [14280] = true, [18900] = true,
}
local LE_MSG_KEYS = { "đạt ngưỡng", "vượt ngưỡng", "hạn mức cao nhất", "ngân phiếu không đủ", "tay nải đã đầy", "túi đã đầy" }

-- Từ khóa dòng hội thoại (UTF-8, đổi sang mã game khi dùng)
local KEY_NHAN = { "nhận ngân phiếu", "lĩnh ngân phiếu", "nhận phiếu", "lĩnh phiếu" }
local KEY_SHOP = { "cửa hàng thương nhân", "hiệu buôn", "mua bán", "giao dịch", "mua hàng", "buôn bán", "cửa hàng" }
-- Kiếm Long: "Nhận ngân phiếu", "Hoàn trả ngân phiếu", "Giao ngân phiếu quá hạn" (dòng cuối KHÔNG được bấm)
local KEY_TRA  = { "hoàn trả ngân phiếu", "hoàn trả phiếu", "trả ngân phiếu" }
local KEY_NEVER = { "quá hạn" }
local TRADE_NPC_NAMES = { "tiền vi nhất", "thương nhân", "chưởng quỹ" }

local function TodayKey()
    if os and os.date then
        local ok, d = pcall(os.date, "%Y-%m-%d")
        if ok and type(d) == "string" and d ~= "" then return d end
    end
    return "today"
end

ModThuongNhan.State = ModThuongNhan.State or {}
local function NewState()
    return { mode = "GO", doneTurns = 0, todayTurns = 0, sessionTurns = 0, todayDate = TodayKey(),
             phase = "", last = {}, prices = {}, origin = {}, extra = {}, mainBought = {},
             cityGoods = {}, buyFloor = nil, msg = "" }
end
if not ModThuongNhan.State.mode then ModThuongNhan.State = NewState() end
ModThuongNhan.State.cityGoods = ModThuongNhan.State.cityGoods or {}
ModThuongNhan.State.extra = ModThuongNhan.State.extra or {}
ModThuongNhan.State.mainBought = ModThuongNhan.State.mainBought or {}
ModThuongNhan.State.todayTurns = ModThuongNhan.State.todayTurns or 0
ModThuongNhan.State.sessionTurns = ModThuongNhan.State.sessionTurns or 0
ModThuongNhan.State.todayDate = ModThuongNhan.State.todayDate or TodayKey()
-- Mỗi lần nạp lại file Lua: bỏ đánh dấu đã giao dịch và buộc kiểm tra/suy luận lại chiều đi-về
ModThuongNhan.State.tradedAt = nil
ModThuongNhan.State.shopEmptyAt = nil
ModThuongNhan.State.inferred = nil

local SaveState -- khai báo trước, định nghĩa bên dưới

function ModThuongNhan.Reset()
    ModThuongNhan.State = NewState()
    ModThuongNhan.State.loaded = true
    if SaveState then SaveState() end
end

local function ResetSellState(st)
    st.sellRounds = 0
    st.sellTry = nil
    st.sellTryDef = nil
    st.sellTryNum = nil
    st.sellLogged = nil
    st.sellSwitch = 0
    st.sellStuck = false
    st.pendingBuy = nil
    st.buyMiss = 0
    st.buyWaitUntil = nil
    st.buyWaitScene = nil
    st.buyWaitStart = nil
    st.shopReopenCount = 0
    st.shopReopenAt = nil
    st.mainSoldHere = nil
    st.mainBought = {}
    st.targetLogKey = nil
    st.traLogKey = nil
    st.soldHomeVisit = nil
    st.waitPriceItem = nil
    st.waitMainReason = nil
    st.waitMainItem = nil
    st.waitMainSince = nil
    st.strangePriceLogged = nil
    st.enoughForFull = nil
end

--- Dọn bước tạm (đích đang chạy, đếm kẹt, lần thử shop), KHÔNG xoá phiếu/lượt hay lịch sử giá.
function ModThuongNhan.ResetTam()
    local st = ModThuongNhan.State
    if not st then return end
    st.phase = ""
    st.tradedAt = nil
    st.shopEmptyAt = nil
    st.inferred = nil
    ResetSellState(st)
    st.maxAfford = nil
    st.shopWait = 0
    st.shopClickAt = nil
    st.shopFailRounds = 0
    st.shopStoppedScene = nil
    st.shopStoppedFriend = nil
    st.shopDiagScene = nil
    st.sellStoppedScene = nil
    st.sellStoppedFriend = nil
    st.cityStop = nil
    if GAutoAdapter and GAutoAdapter.QuenCong then GAutoAdapter.QuenCong() end
    st.shopOpenedAt = nil
    st.sellProbe = nil
    st.sellVerifiedAt = nil
    st.sellFreshChecked = nil
    st.tra = nil
    st.traFailStop = nil
    st.nhanPending = nil
    st.nhanTry = 0
    st.nhanMiss = 0
    st.nhanFailStop = nil
    st.nhanRound = nil
    st.nhanWaitUntil = nil
    st.nhanWaitStart = nil
end

function ModThuongNhan.StartGo()
    local st = ModThuongNhan.State
    st.mode = "GO"
    st.phase = ""
    st.tradedAt = nil
    st.shopEmptyAt = nil
    st.inferred = true
    st.sessionTurns = 0
    ResetSellState(st)
    st.maxAfford = nil
    st.shopWait = 0
    st.shopClickAt = nil
    st.shopFailRounds = 0
    st.shopStoppedScene = nil
    st.shopStoppedFriend = nil
    st.shopDiagScene = nil
    st.sellStoppedScene = nil
    st.sellStoppedFriend = nil
    st.cityStop = nil
    if GAutoAdapter and GAutoAdapter.QuenCong then GAutoAdapter.QuenCong() end
    st.tra = nil
    st.traFailStop = nil
    st.nhanPending = nil
    st.nhanTry = 0
    st.nhanMiss = 0
    st.nhanFailStop = nil
    st.nhanRound = nil
    st.nhanWaitUntil = nil
    st.nhanWaitStart = nil
    if SaveState then SaveState() end
end

function ModThuongNhan.StartBack()
    local st = ModThuongNhan.State
    st.mode = "BACK"
    st.phase = ""
    st.tradedAt = nil
    st.shopEmptyAt = nil
    st.inferred = true
    st.sessionTurns = 0
    ResetSellState(st)
    st.maxAfford = nil
    st.shopWait = 0
    st.shopClickAt = nil
    st.shopFailRounds = 0
    st.shopStoppedScene = nil
    st.shopStoppedFriend = nil
    st.shopDiagScene = nil
    st.sellStoppedScene = nil
    st.sellStoppedFriend = nil
    st.cityStop = nil
    if GAutoAdapter and GAutoAdapter.QuenCong then GAutoAdapter.QuenCong() end
    st.tra = nil
    st.traFailStop = nil
    st.nhanPending = nil
    st.nhanTry = 0
    st.nhanMiss = 0
    st.nhanFailStop = nil
    st.nhanRound = nil
    st.nhanWaitUntil = nil
    st.nhanWaitStart = nil
    if SaveState then SaveState() end
end

-- Trả "MODE|todayTurns|sessionTurns|targetTurns" cho GUI hiển thị riêng từng account trên tab Thương nhân
function ModThuongNhan.GuiInfo()
    local st = ModThuongNhan.State
    if st.todayDate ~= TodayKey() then st.todayDate = TodayKey() st.todayTurns = 0 end
    local m = (st.mode == "BACK") and "BACK" or "GO"
    local tgt = tonumber(ModThuongNhan.Config.Turns) or 8
    return string.format("%s|%d|%d|%d", m, tonumber(st.todayTurns) or 0, tonumber(st.sessionTurns) or 0, tgt)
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
-- Túi đồ: ngân phiếu và hàng thương nhân (nằm ở ngăn Nhiệm vụ: ô 60..89 của packageitem,
-- trong khi BagMax() = GetBaseBag_MaxNum() chỉ trả 30 ô ngăn Đạo cụ => phải quét đủ 90 ô).
local NOTE_KEYS = nil
local function TradeBagMax()
    local m = U().BagMax()
    if m < 150 then m = 150 end
    return m
end

local function NowSec()
    local t = 0
    if os and type(os.time) == "function" then pcall(function() t = tonumber(os.time()) or 0 end) end
    return t
end

local function BagReadable()
    local ui = U()
    if not ui or type(ui.BagAction) ~= "function" or type(ui.ActionId) ~= "function" then return false end
    if type(ui.BagMax) == "function" then
        local okM, m = pcall(ui.BagMax)
        if not okM or not m or tonumber(m) <= 0 then return false end
    end
    if type(GetBaseBag_MaxNum) == "function" then
        local okG, n = pcall(GetBaseBag_MaxNum)
        if not okG or not n or tonumber(n) <= 0 then return false end
    end
    local okA = pcall(ui.BagAction, 0)
    if not okA then return false end
    return true
end

local function FreeTradeBagSlots()
    local ui = U()
    if not ui or type(ui.BagAction) ~= "function" or type(ui.ActionId) ~= "function" then return -1 end
    local free = 0
    for i = 60, 89 do
        if ui.ActionId(ui.BagAction(i)) <= 0 then
            free = free + 1
        end
    end
    return free
end

local function FindNote()
    local ui = U()
    if not NOTE_KEYS then NOTE_KEYS = K({ "ngân phiếu", "ngan phieu" }) end
    local mx = TradeBagMax()
    for i = 0, mx - 1 do
        local act = ui.BagAction(i)
        if ui.ActionId(act) > 0 then
            local def = ui.BagItemDefId(act, i)
            if def == NOTE_ID or ui.MatchAny(GL(ui.BagItemName(act, i)), NOTE_KEYS) then
                if not ModThuongNhan._noteSlotLogged then
                    ModThuongNhan._noteSlotLogged = true
                    GAutoAdapter.Log(string.format("Thuong nhan: thay ngan phieu o slot %d (def=%d)", i, def))
                end
                return i, act
            end
        end
    end
    return nil
end

--- PB-01b: kiểm tra đang cầm ngân phiếu (nhớ kết quả 1 s, xử lý đồng hồ lùi).
function ModThuongNhan.DangCamPhieu(nowMs)
    nowMs = tonumber(nowMs) or 0
    local st = ModThuongNhan.State
    if st and st._phieuCacheAt ~= nil and nowMs >= st._phieuCacheAt and (nowMs - st._phieuCacheAt) < 1000 then
        return st._phieuCacheVal == true
    end
    local ok, slot = pcall(FindNote)
    local has = (ok and slot ~= nil)
    if st then
        st._phieuCacheAt = nowMs
        st._phieuCacheVal = has
    end
    return has
end

local function NoteNeedByLevel()
    local lv = 0
    pcall(function() if Player and Player.GetData then lv = tonumber(Player:GetData("LEVEL")) or 0 end end)
    if lv >= 100 then return 600000 end
    if lv >= 85 then return 550000 end
    if lv >= 70 then return 450000 end
    if lv >= 55 then return 350000 end
    if lv > 0 then return 250000 end
    return nil
end

-- Đọc (defId, param0, param1) trực tiếp từ CObject_Item qua Core.dll (KL3D_BagItemParam):
--   - Ngân phiếu (40002000): param0 = tiền hiện có, param1 = mức cần trả.
--   - Hàng thương nhân: param0 = giá mua, param1 = giá bán hiện tại.
local function BagItemParam(slot)
    if type(KL3D_BagItemParam) ~= "function" then return nil, nil, nil end
    local ok, res = pcall(KL3D_BagItemParam, tostring(slot))
    -- [LOG CHAN DOAN - TAT 12/12, CLEAN-01] ghi giá trị thô defId/param0/param1 Core trả về cho từng ô, dùng khi giá/tiền phiếu đọc sai. Bật lại: bỏ "-- " ở các dòng bên dưới.
    -- if not ModThuongNhan._rawParamLog then ModThuongNhan._rawParamLog = {} end
    -- if not ModThuongNhan._rawParamLog[slot] then
    --     ModThuongNhan._rawParamLog[slot] = true
    --     GAutoAdapter.Log(string.format("Thuong nhan [DIAG] KL3D_BagItemParam(%d) => %s", tonumber(slot) or -1, tostring(ok and res or "PCALL_ERR")))
    -- end
    if not ok or type(res) ~= "string" then return nil, nil, nil end
    if string.sub(res, 1, 3) ~= "OK|" then return nil, nil, nil end
    local _, _, d, p0, p1 = string.find(res, "^OK|(%-?%d+)|(%-?%d+)|(%-?%d+)$")
    if d and p0 and p1 then return tonumber(d), tonumber(p0), tonumber(p1) end
    return nil, nil, nil
end

-- Tiền hiện có / mức FULL phiếu / mức tối thiểu: ưu tiên KL3D_BagItemParam (Core.dll).
-- Luôn dùng mức FULL phiếu theo cấp (iAuto: <55: 25v, 55-69: 35v, 70-84: 45v, 85-99: 55v, 100+: 60v).
local function NoteMoney(slot, act)
    local _, p0, p1 = BagItemParam(slot)
    if p0 and p0 > 0 then
        local fullNeed = NoteNeedByLevel() or (p1 and p1 > 0 and p1) or nil
        local minNeed = (p1 and p1 > 0) and p1 or nil
        if not ModThuongNhan._noteParamLogged then
            ModThuongNhan._noteParamLogged = true
            GAutoAdapter.Log(string.format("Thuong nhan: tien ngan phieu (Core) = %d / full=%s (min=%s)", p0, tostring(fullNeed), tostring(minNeed)))
        end
        return p0, fullNeed, minNeed
    end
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
    if table.getn(nums) == 1 then return nums[1], NoteNeedByLevel() end
    -- Chẩn đoán 1 lần các hàm có thể chứa tiền phiếu (GetPrice / GetDesc1..3 / GetMoney)
    if act and not ModThuongNhan._noteApiLogged then
        ModThuongNhan._noteApiLogged = true
        local info = {}
        local fns = { "GetPrice", "GetMoney", "GetMoney1", "GetMoney2", "GetDesc1", "GetDesc2", "GetDesc3", "GetNum", "GetDefineID" }
        for _, fn in ipairs(fns) do
            if type(act[fn]) == "function" then
                local ok, v = pcall(act[fn], act)
                if ok and v ~= nil and tostring(v) ~= "" then
                    table.insert(info, fn .. "=" .. string.sub(tostring(v), 1, 40))
                end
            end
        end
        GAutoAdapter.Log("Thuong nhan [DIAG] Note act: " .. table.concat(info, ", "))
    end
    return nil, nil
end

local function GoodsInBag()
    local ui, out = U(), {}
    local mx = TradeBagMax()
    for i = 0, mx - 1 do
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

local function GoodsCountInBag()
    local total = 0
    for _, g in ipairs(GoodsInBag()) do
        local n = U().ItemNum(g.act)
        total = total + ((n > 0) and n or 1)
    end
    return total
end

-- ---------------------------------------------------------------------------
-- Lưu / khôi phục trạng thái bền vững theo nhân vật (sống sót qua out game / tắt bật Auto)
-- ---------------------------------------------------------------------------
local function StateFilePath()
    if not (io and io.open) then return nil end
    local dir = (KL3DUI and KL3DUI.DumpDir) or nil
    if not dir and os and os.getenv then dir = os.getenv("TEMP") or os.getenv("TMP") end
    if not dir or dir == "" then return nil end
    local nm = "char"
    pcall(function() if Player and Player.GetName then nm = tostring(Player:GetName() or "char") end end)
    local safe = string.gsub(nm, "[^A-Za-z0-9_%-]", "_")
    if safe == "" then safe = "char" end
    return string.gsub(dir, string.char(92), "/") .. "/kl3d_tn_" .. safe .. ".txt"
end

SaveState = function()
    local path = StateFilePath()
    if not path then return end
    local st = ModThuongNhan.State
    if st.todayDate ~= TodayKey() then st.todayDate = TodayKey() st.todayTurns = 0 end
    local nl = string.char(10)
    pcall(function()
        local f = io.open(path, "w")
        if not f then return end
        f:write("mode=" .. tostring(st.mode or "GO") .. nl)
        f:write("date=" .. tostring(st.todayDate or TodayKey()) .. nl)
        f:write("today=" .. tostring(tonumber(st.todayTurns) or 0) .. nl)
        f:write("done=" .. tostring(tonumber(st.doneTurns) or 0) .. nl)
        if st.sellM and tonumber(st.sellM) then
            f:write("sellM=" .. tostring(math.floor(tonumber(st.sellM))) .. nl)
        end
        if type(st.traTay) == "table" and tonumber(st.traTay.at) and tonumber(st.traTay.at) > 0 then
            local line = "traTay=" .. tostring(math.floor(tonumber(st.traTay.at)))
                .. ":" .. tostring(math.floor(tonumber(st.traTay.cash) or 0))
                .. ":" .. tostring(st.traTay.date or st.todayDate or TodayKey())
            if tonumber(st.traTay.goods) ~= nil then
                line = line .. ":" .. tostring(math.floor(tonumber(st.traTay.goods)))
            end
            f:write(line .. nl)
        end
        local op = {}
        for def, sc in pairs(st.origin or {}) do
            table.insert(op, tostring(def) .. ":" .. tostring(sc))
        end
        f:write("origin=" .. table.concat(op, ",") .. nl)
        local ep = {}
        for def, ex in pairs(st.extra or {}) do
            if type(ex) == "table" then
                table.insert(ep, tostring(def) .. ":" .. tostring(tonumber(ex.qty) or 1) .. ":" .. tostring(tonumber(ex.city) or 0) .. ":" .. tostring(tonumber(ex.buyP) or 0))
            end
        end
        f:write("extra=" .. table.concat(ep, ",") .. nl)
        for sc, tbl in pairs(st.cityGoods or {}) do
            local gp = {}
            for def, v in pairs(tbl) do
                if v then table.insert(gp, tostring(def)) end
            end
            if table.getn(gp) > 0 then
                f:write("cg_" .. tostring(sc) .. "=" .. table.concat(gp, ",") .. nl)
            end
        end
        f:close()
    end)
end

local function LoadState()
    local st = ModThuongNhan.State
    st.loaded = true
    local path = StateFilePath()
    if not path then return false end
    local okLoad = false
    local savedDate, savedToday = nil, 0
    pcall(function()
        local f = io.open(path, "r")
        if not f then return end
        st.origin = st.origin or {}
        st.extra = {}
        st.cityGoods = st.cityGoods or {}
        for line in f:lines() do
            local _, _, k, v = string.find(line, "^([^=]+)=(.*)$")
            if k == "mode" and (v == "GO" or v == "BACK") then
                st.savedMode = v
                st.mode = v
                okLoad = true
            elseif k == "date" and v ~= "" then
                savedDate = v
            elseif k == "today" and tonumber(v) then
                savedToday = tonumber(v)
            elseif k == "done" and tonumber(v) then
                st.doneTurns = tonumber(v)
            elseif k == "sellM" and tonumber(v) then
                local sm = math.floor(tonumber(v))
                if sm >= 1 and sm <= 5 then st.sellM = sm end
            elseif k == "traTay" and v ~= "" then
                local _, _, atS, cashS, dtS, goodsS = string.find(v, "^(%d+):(%d+):([^:]*):(%d+)$")
                if atS then
                    st.traTay = { at = tonumber(atS) or 0, cash = tonumber(cashS) or 0, goods = tonumber(goodsS), date = (dtS ~= "" and dtS) or nil }
                else
                    local _, _, at2, cash2, dt2 = string.find(v, "^(%d+):(%d+):(.*)$")
                    if at2 then
                        st.traTay = { at = tonumber(at2) or 0, cash = tonumber(cash2) or 0, goods = nil, date = (dt2 ~= "" and dt2) or nil }
                    end
                end
            elseif k == "origin" and v ~= "" then
                for d, s in string.gfind(v, "(%d+):(%d+)") do
                    st.origin[tonumber(d)] = tonumber(s)
                end
            elseif k == "extra" then
                st.extra = {}
                if v ~= "" then
                    for d, q, c, p in string.gfind(v, "(%d+):(%d+):(%d+):(%d+)") do
                        local dn = tonumber(d)
                        if dn then
                            st.extra[dn] = { qty = tonumber(q) or 1, city = tonumber(c) or 0, buyP = tonumber(p) or 0 }
                        end
                    end
                end
            elseif k and string.sub(k, 1, 3) == "cg_" then
                local sc = tonumber(string.sub(k, 4))
                if sc then
                    st.cityGoods[sc] = st.cityGoods[sc] or {}
                    for d in string.gfind(v, "(%d+)") do
                        st.cityGoods[sc][tonumber(d)] = true
                    end
                end
            end
        end
        f:close()
    end)
    local curDate = TodayKey()
    if savedDate == curDate then
        st.todayDate = curDate
        st.todayTurns = savedToday
        if type(st.traTay) == "table" and st.traTay.date and st.traTay.date ~= curDate then
            st.traTay = nil
        end
    else
        st.todayDate = curDate
        st.todayTurns = 0
        st.traTay = nil
    end
    return okLoad
end

-- ---------------------------------------------------------------------------
-- NPC: tìm linh hoạt (theo tên + bán kính rộng như iAuto), mở hội thoại và chọn dòng
-- ---------------------------------------------------------------------------
local function FindTradeNpc()
    if not (U().NpcApiReady and U().NpcApiReady()) then return nil end
    local name = (C.NpcName ~= "" and U().ToGame) and U().ToGame(C.NpcName) or C.NpcName
    if name ~= "" then
        local n1 = U().NpcFind(name, C.NpcX, C.NpcY, 18.0)
        if n1 then return n1 end
    end
    for _, nm in ipairs(TRADE_NPC_NAMES) do
        local gn = (U().ToGame) and U().ToGame(nm) or nm
        local n2 = U().NpcFind(gn, C.NpcX, C.NpcY, 18.0)
        if n2 then return n2 end
    end
    return U().NpcFind("", C.NpcX, C.NpcY, 6.0)
end

-- Mở hội thoại NPC thương nhân bằng hàm của chính game (Core.dll: KL3D_FindNpc + KL3D_TalkNpc).
local function OpenDialog(nowMs)
    -- PHẢI kiểm tra cửa sổ hội thoại thực sự đang hiển thị (NpcDialogOpen = Quest_Env.this:IsVisible()),
    -- vì GetNPCEventList_Num() vẫn giữ cache hội thoại NPC cũ (vd NPC cổng thành bang ở map trước) sau khi đã đóng!
    if U().NpcDialogOpen and U().NpcDialogOpen() then
        local hasTn = false
        for _, o in ipairs(U().NpcOptions()) do
            if o.script == SCRIPT_TN then hasTn = true break end
        end
        if hasTn then return true end
        -- Đang mở hộp thoại khác (bảng chào mừng / NPC khác) => đóng ngay để nói chuyện với Tiền Vi Nhất
        if U().NpcClose then U().NpcClose() end
    end
    if not (U().NpcApiReady and U().NpcApiReady()) then
        if Every("warnCore", nowMs, 20000) then Log("Thương nhân: Core.dll cũ, chưa tự mở được NPC. Tắt game, chạy Build_Auto.bat rồi mở lại.") end
        return false
    end
    local npc = FindTradeNpc()
    if not npc then
        if Every("warnNpc", nowMs, 15000) then Log(string.format("Thương nhân: không thấy NPC quanh (%d,%d).", C.NpcX, C.NpcY)) end
        return false
    end
    local open = U().NpcTalk(npc, nowMs, "tn")
    return open
end

-- Chọn dòng hội thoại: ưu tiên dòng có script 805012 + đúng danh sách opt (iAuto), sau đó theo chữ.
-- Không bao giờ bấm dòng "quá hạn" (lựa chọn 7). Luôn bấm đủ 3 tham số (dòng, script, lựa chọn).
local OPT_NEVER = 7
local function OptInList(opt, optList)
    if type(optList) == "number" then return opt == optList end
    for _, v in ipairs(optList) do if opt == v then return true end end
    return false
end

local function ChooseOption(optList, keys)
    local opts = U().NpcOptions()
    if table.getn(opts) == 0 then return false end
    local gk, never = K(keys), K(KEY_NEVER)
    local byText = nil
    for _, o in ipairs(opts) do
        local lt = GL(o.text)
        local bad = U().MatchAny(lt, never) or (o.script == SCRIPT_TN and o.opt == OPT_NEVER)
        if not bad then
            if o.script == SCRIPT_TN and OptInList(o.opt, optList) then return U().NpcClick(o.i, o.script, o.opt) end
            if byText == nil and o.kind == "id" and U().MatchAny(lt, gk) then byText = o end
        end
    end
    if byText ~= nil then return U().NpcClick(byText.i, byText.script, byText.opt) end
    return false
end

local function TalkOption(optList, keys, nowMs)
    if not OpenDialog(nowMs) then return false end
    return ChooseOption(optList, keys)
end

-- FIX-27 F1.1/F1.2: Bọc QuestFrameOptionClicked (1 lần kể cả khi Lua nạp lại) để ghi dấu trả phiếu ngoài Auto.
function ModThuongNhan._OnQuestOptionClicked(a1, a2, a3, a4)
    if ModThuongNhan._inAutoTra then return end
    if tonumber(a2) ~= SCRIPT_TN or not OptInList(tonumber(a3), OPTS_TRA) then return end
    local st = ModThuongNhan.State
    if not st then return end
    if not st.loaded then LoadState() end
    local home = ModThuongNhan.Config and ModThuongNhan.Config.HomeCityMapId or -1
    if home < 0 or Scene() ~= home then return end
    local ns, na = FindNote()
    if not ns then return end
    local cash = NoteMoney(ns, na)
    st.traTay = { at = NowSec(), cash = tonumber(cash) or 0, goods = GoodsCountInBag(), date = TodayKey() }
    st.traTayGoneAt = nil
    st.traTayGoneScene = nil
    SaveState()
end

function ModThuongNhan._HookQuestOpt()
    if ModThuongNhan._questOptHooked then return end
    local orig = _G["QuestFrameOptionClicked"]
    if type(orig) ~= "function" then return end
    ModThuongNhan._questOptHooked = true
    _G["QuestFrameOptionClicked"] = function(a1, a2, a3, a4)
        if type(ModThuongNhan._OnQuestOptionClicked) == "function" then
            pcall(ModThuongNhan._OnQuestOptionClicked, a1, a2, a3, a4)
        end
        return orig(a1, a2, a3, a4)
    end
end
pcall(ModThuongNhan._HookQuestOpt)

-- ---------------------------------------------------------------------------
-- Cửa hàng thương nhân
-- ---------------------------------------------------------------------------
-- Kiếm Long: "Cửa hàng thương nhân" mở cửa sổ Hiệu buôn thành thị.
-- Ưu tiên City:EnumCityShop(ô_từ_1) (iAuto) để đọc chính xác số lượng tồn kho (>0 mới còn hàng);
-- fallback về EnumAction(i, "cityshop") nếu không gọi được.
local function CityShopEntry(slot1)
    if type(City) == "table" and type(City.EnumCityShop) == "function" then
        local ok, a, stock = pcall(City.EnumCityShop, City, slot1)
        if ok and a and U().ActionId(a) > 0 then
            local n = tonumber(stock)
            return a, (n ~= nil) and n or 1
        end
    end
    return nil, 0
end

local function CityShopAct(i)
    if type(EnumAction) ~= "function" then return nil end
    local ok, a = pcall(EnumAction, i, "cityshop")
    if ok and a and U().ActionId(a) > 0 then return a end
    return nil
end

local function EnvVisible(name)
    local env = _G[name]
    if type(env) ~= "table" or not env.this then return false end
    local vis = false
    pcall(function() local v = env.this:IsVisible() vis = (v == true or v == 1) end)
    return vis
end

local function IsNpcShopOpenSafe()
    local f = U().Fn("IsNpcShopOpen")
    if not f then return false end
    local open = false
    pcall(function() local v = f() open = (v == true or v == 1) end)
    return open
end

local function ShopOpen()
    -- PHẢI kiểm tra cửa sổ thực sự đang hiển thị (IsVisible), vì City:EnumCityShop / EnumAction("cityshop")
    -- vẫn giữ cache hàng cũ ngay cả khi shop đã đóng (+0xBFCC == 0 khiến City:DoCityShop bỏ qua lệnh mua).
    if EnvVisible("CityShop_Env") then return true, "city" end
    if EnvVisible("NpcShop_Env") or EnvVisible("Shop_Env") then return true, "npc" end
    if IsNpcShopOpenSafe() then return true, "npc" end
    return false, nil
end

local function ShopDiagSummary(clickRes)
    local hasCity = (CityShopEntry(1) ~= nil) and 1 or 0
    local hasBooth = 0
    if type(EnumAction) == "function" then
        local okb, ab = pcall(EnumAction, 0, "boothitem")
        if okb and ab and U().ActionId(ab) > 0 then hasBooth = 1 end
    end
    local mounted = (U().IsMounted and U().IsMounted()) and 1 or 0
    return string.format("click=%s CityShop=%d NpcShop=%d Shop=%d Quest=%d IsNpcShop=%d CityItem=%d BoothItem=%d Mount=%d",
        tostring(clickRes),
        EnvVisible("CityShop_Env") and 1 or 0,
        EnvVisible("NpcShop_Env") and 1 or 0,
        EnvVisible("Shop_Env") and 1 or 0,
        EnvVisible("Quest_Env") and 1 or 0,
        IsNpcShopOpenSafe() and 1 or 0,
        hasCity, hasBooth, mounted)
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
    -- Ưu tiên City:EnumCityShop(1..20) để lấy chính xác tồn kho (stock = 0 là đã bán hết)
    if CityShopEntry(1) then
        local total = tonumber(U().CallAll("GetCityShopInfo", 1, "total") or "") or 16
        if total < 12 then total = 12 end
        if total > 36 then total = 36 end
        for slot1 = 1, total do
            local act, stock = CityShopEntry(slot1)
            if act then
                local def = 0
                pcall(function() def = tonumber(act:GetDefineID()) or 0 end)
                local nm = ""
                pcall(function() nm = tostring(act:GetName() or "") end)
                table.insert(out, { idx = slot1 - 1, act = act, def = def, price = CityPrice(slot1 - 1, act), amount = stock, name = nm, city = true })
            end
        end
        ModThuongNhan.UpdatePeakSeen(out)
        return out
    end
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
        ModThuongNhan.UpdatePeakSeen(out)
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
    ModThuongNhan.UpdatePeakSeen(out)
    return out
end

-- Ghi nhớ giá theo thành
local function PriceKey(def, scene) return tostring(def) .. "@" .. tostring(scene) end
local function RememberPrice(def, scene, price)
    if def > 0 and price > 0 then ModThuongNhan.State.prices[PriceKey(def, scene)] = price end
end

local SELL_METHODS_FALLBACK = { "goc:DoAction", "goc:DoSubAction", "tam:DoAction", "tam:DoSubAction", "Packet_Use_Clicked" }
local function SellMethodName(m)
    local idx = tonumber(m) or 1
    local tbl = (KL3DUI and KL3DUI.USE_METHODS) or SELL_METHODS_FALLBACK
    return tbl[idx] or ("cach_" .. tostring(idx))
end

local function HasMaxPriceGoods()
    local ratioNeed = C.SellRatio or 3.0
    for _, g in ipairs(GoodsInBag()) do
        local _, buyP, sellP = BagItemParam(g.slot)
        if buyP and buyP > 0 and sellP and sellP > 0 and (sellP / buyP) > ratioNeed then
            return true
        end
    end
    return false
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
            -- Hiệu buôn thành thị (CityShop_Env) không phải NPC Booth thường nên KL3D_ShopSell trả NO_SHOP:
            -- fallback ngay sang chuột phải (ActivateBagItem) giống iAuto.
            if not st.citySellFallbackLogged then
                st.citySellFallbackLogged = true
                Log("Thương nhân: Hiệu buôn thành thị dùng chuột phải (ActivateBagItem) để bán.")
            end
        else
            Log("Thương nhân: bán gói tin lỗi " .. res .. " ô " .. tostring(g.slot) .. " - thử chuột phải.")
        end
    elseif C.SellPacket and type(KL3D_ShopSell) ~= "function" and not st.packetWarned then
        st.packetWarned = true
        Log("Thương nhân: Core.dll cũ chưa có KL3D_ShopSell - tắt game, chạy Build_Auto.bat rồi mở lại. Tạm bán bằng chuột phải.")
    end
    if KL3DUI and type(KL3DUI.RightClickBagItem) == "function" then
        return KL3DUI.RightClickBagItem(g.act, g.slot, st.sellM or 1)
    end
    return U().ActivateBagItem(g.act, g.slot)
end

local function TrySellItem(st, g, logMsg)
    st.sellTry = st.sellTry or {}
    st.sellTryDef = st.sellTryDef or {}
    st.sellTryNum = st.sellTryNum or {}
    st.sellLogged = st.sellLogged or {}
    if (st.sellTry[g.slot] or 0) == 2 and st.sellTryDef[g.slot] == g.def then
        st.sellNeedReopen = true
    end
    if (st.sellTry[g.slot] or 0) >= 3 and st.sellTryDef[g.slot] == g.def then
        local oldM = tonumber(st.sellM) or 1
        if oldM < 1 or oldM > 5 then oldM = 1 end
        local newM = (oldM >= 5) and 1 or (oldM + 1)
        st.sellSwitch = (st.sellSwitch or 0) + 1
        st.sellM = newM
        st.sellTry = {}
        st.sellTryDef = {}
        st.sellTryNum = {}
        if st.sellSwitch >= 5 then
            st.sellStuck = true
            return "STUCK"
        end
        Log(string.format("Thương nhân: bán ô %d chưa được (cách %s) - thử cách %s", g.slot, SellMethodName(oldM), SellMethodName(newM)))
    end
    local okSell, mName = SellOne(g)
    if mName and mName ~= "" then
        st.sellLastName = mName
    elseif okSell then
        st.sellLastName = "goi_tin"
    end
    st.sellTry[g.slot] = (st.sellTry[g.slot] or 0) + 1
    st.sellTryDef[g.slot] = g.def
    st.sellTryNum[g.slot] = U().ItemNum(g.act)
    if okSell and st.sellLogged[g.slot] ~= g.def and logMsg then
        st.sellLogged[g.slot] = g.def
        Log(logMsg)
    end
    return "SOLD"
end

-- Xác định nơi mua của món hàng (def): ưu tiên st.origin[def], không có thì dùng st.cityGoods (TN-24).
function ModThuongNhan.ItemOrigin(def, home, friend)
    local st = ModThuongNhan.State
    if not st or not def then return nil end
    local org = st.origin and st.origin[def]
    if org == home or org == friend then return org end
    local cgH = st.cityGoods and st.cityGoods[home]
    local cgF = st.cityGoods and st.cityGoods[friend]
    local inH = (cgH and cgH[def]) and true or false
    local inF = (cgF and cgF[def]) and true or false
    if inH and not inF then return home end
    if inF and not inH then return friend end
    if inH then return home end
    return nil
end

-- Ước tính tổng tiền khi về thành mình (chuyến cuối tại thành bạn, TN-24):
-- tiền còn lại + tổng (giá mua x C.SellRatio) của hàng đang cầm mua ở thành bạn.
function ModThuongNhan.EstFriendReturn(cash, home, friend)
    local total = tonumber(cash) or 0
    if not (U() and U().BagMax and U().BagAction) then return total end
    local st = ModThuongNhan.State
    local ratio = C.SellRatio or 3.0
    for _, g in ipairs(GoodsInBag()) do
        if ModThuongNhan.ItemOrigin(g.def, home, friend) == friend then
            local _, buyP = BagItemParam(g.slot)
            if not (buyP and buyP > 0) then
                buyP = st and st.prices and st.prices[PriceKey(g.def, friend)]
            end
            if buyP and buyP > 0 then
                local n = (U().ItemNum and g.act) and U().ItemNum(g.act) or 1
                if not n or n <= 0 then n = 1 end
                total = total + (buyP * n * ratio)
            end
        end
    end
    return total
end

-- Bán hàng thương nhân (TN-24, giống iAuto - không bán lỗ):
-- - Khi có KL3D_BagItemParam (Core.dll mới): đọc trực tiếp buyPrice (param0) & sellPrice (param1) từ CObject_Item.
--   - Mọi món (chính/mua thêm, kể cả rau): bán khi sellPrice / buyPrice > C.SellRatio (3.0);
--     có lãi nhưng chưa đạt (sellPrice > buyPrice) => waiting (chờ giá mãi);
--     không lãi (sellPrice <= buyPrice) => mang theo, không bán. Bỏ luật bán kèm lỗ của TN-23.
-- - Khi Core.dll cũ (chưa có KL3D_BagItemParam): cảnh báo 1 lần và fallback bán như cũ.
local function SellGoods(here, other, nowMs)
    local sold, waiting = 0, false
    local st = ModThuongNhan.State
    st.origin = st.origin or {}
    st.extra = st.extra or {}
    local hasParamApi = (type(KL3D_BagItemParam) == "function")
    if not hasParamApi and not st.paramWarned then
        st.paramWarned = true
        Log("Thương nhân: Core.dll cũ chưa có KL3D_BagItemParam (đọc giá bán max & tiền phiếu) - tắt game, chạy Build_Auto.bat rồi mở lại.")
    end
    -- Đọc danh sách đặc sản của thành đang mở shop để nhận diện chính xác hàng mua từ thành kia (kể cả mua tay)
    st.cityGoods = st.cityGoods or {}
    if not st.cityGoods[here] then
        local curItems = ShopItems()
        if table.getn(curItems) > 0 then
            local cg = {}
            for _, it in ipairs(curItems) do
                if it.def > 0 then cg[it.def] = true end
                RememberPrice(it.def, here, it.price)
            end
            st.cityGoods[here] = cg
            SaveState()
        end
    end
    local cgHere = st.cityGoods[here]
    local bagGoods = GoodsInBag()
    -- Dọn st.extra: def nào không còn trong bagGoods => xoá (B "bán xong")
    local inBagDef = {}
    for _, g in ipairs(bagGoods) do inBagDef[g.def] = true end
    local extraChanged = false
    for def, _ in pairs(st.extra) do
        if not inBagDef[def] then
            st.extra[def] = nil
            extraChanged = true
        end
    end
    if extraChanged then SaveState() end
    -- Xác nhận các ô đã từng thử bán: ô nào không còn hàng / đổi def / giảm số lượng => bán thật sự thành công
    if st.sellTry then
        local curDef, curNum = {}, {}
        for _, g in ipairs(bagGoods) do
            curDef[g.slot] = g.def
            curNum[g.slot] = U().ItemNum(g.act)
        end
        local anyConfirmed = false
        for slot, cnt in pairs(st.sellTry) do
            if cnt and cnt > 0 then
                local oldDef = st.sellTryDef and st.sellTryDef[slot]
                local oldNum = st.sellTryNum and st.sellTryNum[slot]
                local nowDef = curDef[slot]
                local nowNum = curNum[slot]
                if nowDef == nil or (oldDef and nowDef ~= oldDef) or (oldNum and oldNum > 0 and nowNum and nowNum >= 0 and nowNum < oldNum) then
                    anyConfirmed = true
                    if st.sellLogged then st.sellLogged[slot] = nil end
                end
            end
        end
        if anyConfirmed then
            st.sellRounds = 0
            st.sellSwitch = 0
            st.shopReopenCount = 0
            st.sellTry = {}
            st.sellTryDef = {}
            st.sellTryNum = {}
            if st.sellLastName ~= "goi_tin" then
                st.sellM = st.sellM or 1
            end
            local usedName = st.sellLastName or SellMethodName(st.sellM or 1)
            if st.sellConfirmedName ~= usedName then
                st.sellConfirmedName = usedName
                Log("Thương nhân: bán được bằng " .. usedName)
            end
            SaveState()
        end
    end
    local ratioNeed = C.SellRatio or 3.0
    local waitItemName = nil
    local needProbe = (st.sellProbeCash ~= nil and st.sellVerifiedAt ~= st.shopOpenedAt)
    for _, g in ipairs(bagGoods) do
        local _, buyP, sellP = BagItemParam(g.slot)
        if buyP and buyP > 0 and sellP and sellP > 0 then
            -- Có giá thật từ Core.dll (KL3D_BagItemParam): mọi món áp dụng chung luật max giá, không bán lỗ (TN-24)
            local ratio = sellP / buyP
            if ratio > ratioNeed then
                local res = TrySellItem(st, g, string.format("Thương nhân: bán MAX %s (mua %d, bán %d, x%.2f)", g.name, buyP, sellP, ratio))
                if res == "STUCK" then return 0, false end
                st.mainSoldHere = true
                sold = sold + 1
                -- TN-26 Lớp 2: bán thăm dò 1 món đầu tiên rồi kiểm tra tiền thực nhận ở nhịp sau để phát hiện server vừa refresh tụt giá
                if needProbe then
                    st.sellProbe = {
                        cashBefore = st.sellProbeCash,
                        buyP = buyP,
                        sellP = sellP,
                        name = g.name,
                        at = nowMs or 0,
                    }
                    break
                end
            elseif sellP > buyP then
                waiting = true
                if not waitItemName then waitItemName = g.name end
                if Every("waitPrice", nowMs or 0, 15000) then
                    Log(string.format("Thương nhân: chờ max giá %s (mua %d, bán %d, x%.2f / cần >%.1f)", g.name, buyP, sellP, ratio, ratioNeed))
                end
            end
        else
            local from = st.origin[g.def]
            local isLocalGood = (from == here) or (from == nil and cgHere and cgHere[g.def])
            if not isLocalGood then
                local paid = st.prices[PriceKey(g.def, from or other)]
                local now = st.prices[PriceKey(g.def, here)]
                -- Nếu thành đang đứng KHÔNG bán món này (not cgHere[g.def]) thì chắc chắn là hàng từ thành kia mang về => bán!
                local good
                if cgHere and not cgHere[g.def] then good = true
                elseif from == nil then good = (here == C.FriendCityMapId)
                else good = (here == C.FriendCityMapId) or paid == nil or now == nil or now > paid end
                if good and SellOne(g) then
                    sold = sold + 1
                    if paid and now then
                        Log(string.format("Thương nhân: bán %s, mua %d, bán %d", g.name, paid, now))
                    else
                        Log(string.format("Thương nhân: bán %s (hàng thành kia)", g.name))
                    end
                end
            end
        end
    end
    st.waitPriceItem = waitItemName
    return sold, waiting
end

-- [TN-23] Bảng giá cũ IAUTO_BUY_PRICES đã tách thành BUY_PRICES_LV1 / BUY_PRICES_LV2 ở đầu file.
-- local IAUTO_BUY_PRICES = { [4900] = true, [7140] = true, ... }

-- Tính ngưỡng giaMin / giaChinhMin / giaChinhAllMin theo shop đang mở (TN-23 mục 2.2 + TN-24 F+.3)
local function ShopThresholds(items, scene, cash)
    local isHome = (scene == C.HomeCityMapId)
    local lvTbl = isHome and BUY_PRICES_LV1 or BUY_PRICES_LV2
    local hasValidPrice = false
    local giaMin, giaChinhMin, giaChinhAllMin = nil, nil, nil
    local strangeLogged = {}
    if type(items) == "table" then
        for _, it in ipairs(items) do
            local p = tonumber(it.price) or 0
            local amt = tonumber(it.amount) or 0
            if p > 1 then hasValidPrice = true end
            if p > 0 and lvTbl[p] then
                if giaChinhAllMin == nil or p < giaChinhAllMin then giaChinhAllMin = p end
            end
            if amt > 0 and p > 0 then
                if giaMin == nil or p < giaMin then giaMin = p end
                if lvTbl[p] then
                    if giaChinhMin == nil or p < giaChinhMin then giaChinhMin = p end
                else
                    if not strangeLogged[p] then
                        strangeLogged[p] = true
                        Log(string.format("TN-23 gia la %d tai %d", p, tonumber(scene) or -1))
                    end
                end
            end
        end
    end
    local fallback = false
    if type(items) ~= "table" or table.getn(items) == 0 or not hasValidPrice then
        fallback = true
        giaChinhMin = isHome and 4900 or 9450
        giaChinhAllMin = giaChinhMin
        giaMin = 4900
        Log("TN-23 dung nguong du phong")
    end
    Log(string.format("TN-23 shop %d giaMin=%s giaChinhMin=%s giaChinhAll=%s tien=%s",
        tonumber(scene) or -1, tostring(giaMin), tostring(giaChinhMin), tostring(giaChinhAllMin), tostring(cash)))
    return { scene = scene, giaMin = giaMin, giaChinhMin = giaChinhMin, giaChinhAllMin = giaChinhAllMin, fallback = fallback }
end

local function HasLeSysMsg()
    if not (U() and U().HasRecentSysMsg) then return nil end
    for _, k in ipairs(LE_MSG_KEYS) do
        if U().HasRecentSysMsg(k, 5) then
            if KL3DUI and KL3DUI._lastSysMsg then KL3DUI._lastSysMsg.text = "" end
            return k
        end
    end
    return nil
end

local function PickBuy(items, here, other, cash, fullNeed)
    local isHome = (here == C.HomeCityMapId)
    local st = ModThuongNhan.State
    st.waitMainReason = nil
    st.waitMainItem = nil
    st.enoughForFull = nil
    -- TN-25 mục C: bỏ dừng mua sớm theo EstFriendReturn; chỉ giữ trường hợp tiền >= fullNeed và túi không còn hàng.
    if cash ~= nil and fullNeed ~= nil and fullNeed > 0 and cash >= fullNeed then
        local bagEmpty = true
        if U() and U().BagMax and U().BagAction then
            bagEmpty = (table.getn(GoodsInBag()) == 0)
        end
        if bagEmpty then
            st.enoughForFull = true
            return nil
        end
    end
    if C.BuyMode == 1 then
        local want = isHome and C.HomeItem or C.FriendItem
        local floor = st.buyFloor or (isHome and C.HomeMinPrice or C.FriendMinPrice) or 0
        for _, it in ipairs(items) do
            if it.def == want and it.amount > 0 and it.price > 0 and (cash == nil or it.price <= cash) and it.price >= floor then return it end
        end
        return nil
    end
    -- TN-25 / TN-25b (BuyMode 0): chọn món đích có PricePeak cao nhất trên toàn bộ shop (kể cả hết hàng);
    -- bằng nhau lấy giá hiện tại cao hơn (bằng cả hai ưu tiên món còn hàng). Không mua món rẻ hơn bằng tiền lẻ.
    if type(items) ~= "table" or table.getn(items) == 0 then
        return nil
    end
    ModThuongNhan.UpdatePeakSeen(items)
    st.strangePriceLogged = st.strangePriceLogged or {}
    local bestAll, bestAllPeak, bestAllPrice = nil, -1, -1
    for _, it in ipairs(items) do
        local p = tonumber(it.price) or 0
        if p > 0 then
            if not ModThuongNhan.PriceKnown(p) then
                local sKey = tostring(here) .. "|" .. tostring(p)
                if not st.strangePriceLogged[sKey] then
                    st.strangePriceLogged[sKey] = true
                    Log(string.format("TN-25 gia la %d tai %d", p, tonumber(here) or -1))
                end
            end
            local pk = ModThuongNhan.PricePeak(it.def, p)
            local amt = tonumber(it.amount) or 0
            if pk > bestAllPeak
                or (pk == bestAllPeak and p > bestAllPrice)
                or (pk == bestAllPeak and p == bestAllPrice and bestAll and (tonumber(bestAll.amount) or 0) <= 0 and amt > 0) then
                bestAll, bestAllPeak, bestAllPrice = it, pk, p
            end
        end
    end
    if not bestAll then
        return nil
    end
    local target, targetPeak = bestAll, bestAllPeak
    local tPrice = tonumber(target.price) or 0
    local tAmt = tonumber(target.amount) or 0
    local tKey = tostring(here) .. "|" .. tostring(target.def or 0) .. "|" .. tostring(tPrice) .. "|" .. tostring(targetPeak)
    if st.targetLogKey ~= tKey then
        st.targetLogKey = tKey
        Log(string.format("TN-25 mon dich %s gia %d (muc cao %d) tai %d",
            tostring(target.name or ""), tPrice, tonumber(targetPeak) or 0, tonumber(here) or -1))
    end
    -- Thứ tự xét (TN-25b): (1) tiền đầy phiếu + túi rỗng => về (ở trên); (2) cash < giá => đi luôn;
    -- (3) lượt về mức thấp => chờ; (4) hết hàng => chờ.
    if cash ~= nil and cash < tPrice then
        return nil
    end
    local ma = st.maxAfford
    if cash == nil and ma ~= nil and ma < tPrice then
        return nil
    end
    local leMsg = HasLeSysMsg()
    if leMsg and not (leMsg == "ngân phiếu không đủ" and cash ~= nil and cash >= tPrice) then
        return nil
    end
    -- Lượt về (thành bạn): món đích đang mức thấp => đứng chờ tới khi lên mức giữa/cao.
    -- Lượt đi (thành mình): không xét mức thấp, mua ở mọi mức.
    if not isHome and ModThuongNhan.PriceIsLow(tPrice) then
        st.waitMainReason = "gia thap"
        st.waitMainItem = target.name
        return nil
    end
    -- Hết hàng (hoặc maxAfford < giá / "ngân phiếu không đủ" khi cash >= giá) => chờ.
    if tAmt <= 0 or (ma ~= nil and ma < tPrice) or (leMsg == "ngân phiếu không đủ" and cash ~= nil and cash >= tPrice) then
        st.waitMainReason = "het hang chinh"
        st.waitMainItem = target.name
        return nil
    end
    target.isExtra = false
    return target
end

local function BuyGoods(here, other, cash, fullNeed)
    local items = ShopItems()
    local st = ModThuongNhan.State
    st.shopLogged = st.shopLogged or {}
    if table.getn(items) > 0 and not st.shopLogged[here] then
        st.shopLogged[here] = true
        local parts = {}
        for _, it in ipairs(items) do
            table.insert(parts, string.format("%s=%d(sl:%d)", tostring(it.name), tonumber(it.price) or 0, tonumber(it.amount) or 0))
        end
        GAutoAdapter.Log("Thuong nhan: hieu buon map " .. tostring(here) .. " => " .. table.concat(parts, ", "))
    end
    st.cityGoods = st.cityGoods or {}
    if table.getn(items) > 0 then
        local cg = st.cityGoods[here]
        local changed = false
        if not cg then cg = {} st.cityGoods[here] = cg changed = true end
        for _, it in ipairs(items) do
            if it.def > 0 and not cg[it.def] then cg[it.def] = true changed = true end
        end
        if changed then SaveState() end
    end
    for _, it in ipairs(items) do RememberPrice(it.def, here, it.price) end
    local it = PickBuy(items, here, other, cash, fullNeed)
    if not it then return 0 end
    local n = 0
    local slot1 = 0
    if it.city then
        -- Hàm của game City:DoCityShop(ô) - phải gọi với self = City (như iAuto), ô đếm từ 1.
        slot1 = it.idx + 1
        local okCall = false
        if type(City) == "table" and type(City.DoCityShop) == "function" then
            okCall = pcall(City.DoCityShop, City, slot1)
        else
            local f = U().Fn("DoCityShop")
            if f then okCall = pcall(f, slot1) end
        end
        if okCall then n = 1 end
    else
        slot1 = it.idx + 1
        for k = 1, 3 do
            if U().ClickAction(it.act, C.BuyClick) then n = n + 1 end
        end
    end
    return n, it, slot1
end

-- ---------------------------------------------------------------------------
-- Vòng lặp chính
-- ---------------------------------------------------------------------------
local function GoNpc(mapId, nowMs)
    local cur = Scene()
    if cur ~= mapId then
        local _, st = GAutoAdapter.GoToMap(mapId, nowMs)
        if st == "GATE_KHONG_CON_THANH" or st == "GATE_KHONG_VAO_DUOC" then
            local mSt = ModThuongNhan.State
            local home, friend = C.HomeCityMapId, C.FriendCityMapId
            local ma = (st == "GATE_KHONG_CON_THANH") and "TN_DUNG_THANH_KHONG_CON" or "TN_DUNG_KHONG_VAO_DUOC_THANH"
            mSt.cityStop = { map = mapId, home = home, friend = friend, ma = ma }
            local toG = (KL3DUI and KL3DUI.ToGame) and KL3DUI.ToGame or function(x) return x end
            local loai = (mapId == home) and "thành mình" or "thành bạn"
            local tenGame = nil
            if GAutoAdapter and GAutoAdapter._cityNames and type(GAutoAdapter._cityNames[mapId]) == "string" and GAutoAdapter._cityNames[mapId] ~= "" then
                tenGame = GAutoAdapter._cityNames[mapId]
            elseif GAutoAdapter and GAutoAdapter.CITY_NAMES and type(GAutoAdapter.CITY_NAMES[mapId]) == "string" and GAutoAdapter.CITY_NAMES[mapId] ~= "" then
                tenGame = toG(GAutoAdapter.CITY_NAMES[mapId])
            end
            local tenPart = tenGame and (toG(" (") .. tenGame .. toG(")")) or ""
            local key = tostring(cur) .. ">" .. tostring(mapId)
            local cacThanh = (GAutoAdapter and GAutoAdapter.CacThanhOCong) and GAutoAdapter.CacThanhOCong(key) or ""
            local congPart = (cacThanh ~= "") and (toG(", ở cổng đang có: ") .. cacThanh) or toG(", ở cổng không thấy tên thành nào")
            local soHang = GoodsCountInBag()
            local head = (st == "GATE_KHONG_CON_THANH")
                and toG("Thương nhân: không còn " .. loai .. " " .. tostring(mapId))
                or toG("Thương nhân: không vào được " .. loai .. " " .. tostring(mapId))
            local mid = (st == "GATE_KHONG_CON_THANH")
                and toG(" ở cổng (có thể thành đã sập)")
                or toG(" ở cổng (chưa kết luận thành sập)")
            local tail = toG(string.format("; đang cầm %d hàng, giữ nguyên phiếu, hàng, tiền. Hãy đổi ô ID thành bạn rồi tích lại Thương nhân.", soHang))
            local line = head .. tenPart .. mid .. congPart .. tail
            GAutoAdapter.Log(line)
            mSt.msg = line
            return false, ma
        end
        if st == "NO_PATH" and Every("warnNoPath", nowMs, 10000) then
            Log(string.format("Thương nhân: không có đường đi từ map %d -> map %d.", cur, mapId))
        end
        if C.FixKetThanh and st == "STUCK" and type(DoConfirm) == "function" then pcall(DoConfirm) end
        return false, st
    end
    local tx, ty = C.NpcX, C.NpcY
    local npc = FindTradeNpc()
    if npc and npc.x and npc.y and npc.x > 0 and npc.y > 0 then
        tx, ty = npc.x, npc.y
    end
    local x, y = Pos()
    if U().Dist(x, y, tx, ty) <= 3 then return true, "ARRIVED" end
    local _, st = GAutoAdapter.MoveTo(tx, ty, mapId, nowMs, nil, (npc and npc.name and npc.name ~= "") and npc.name or nil)
    if st == "KET_CUNG" then
        return false, "KET_CUNG"
    end
    if st == "KET_HAN" then
        if Every("tn_ket_han", nowMs, 30000) then
            Log(string.format("Thương nhân: kẹt hẳn khi đi tới NPC (%d,%d) map %d, dừng thử đi vòng.", math.floor(tx), math.floor(ty), tonumber(mapId) or -1))
        end
        return false, "KET_HAN"
    end
    return (st == "ARRIVED") or (U().Dist(x, y, tx, ty) <= 3), st
end

-- Suy luận chiều Đi (GO) / Về (BACK) sau khi vào lại game hoặc bật lại Auto:
-- Ưu tiên: (1) thiếu phiếu / đủ tiền trả phiếu -> BACK; (2) đối chiếu hàng trong túi với origin / cityGoods;
-- (3) thành đang đứng; (4) chiều đã lưu trong file trạng thái.
local function InferMode(scene, home, friend, noteSlot, noteAct)
    local st = ModThuongNhan.State
    st.inferred = true
    if not noteSlot then
        st.mode = "BACK"
        Log("Thương nhân: khôi phục chiều VỀ thành mình (chưa có ngân phiếu).")
        return
    end
    local cash, need = NoteMoney(noteSlot, noteAct)
    local goods = GoodsInBag()
    local fromHome, fromFriend = 0, 0
    if table.getn(goods) > 0 then
        local cgH = st.cityGoods and st.cityGoods[home]
        local cgF = st.cityGoods and st.cityGoods[friend]
        for _, g in ipairs(goods) do
            local org = st.origin and st.origin[g.def]
            if org == home or (org == nil and cgH and cgH[g.def] and not (cgF and cgF[g.def])) then
                fromHome = fromHome + 1
            elseif org == friend or (org == nil and cgF and cgF[g.def] and not (cgH and cgH[g.def])) then
                fromFriend = fromFriend + 1
            end
        end
    end
    if cash and need and cash >= need then
        if fromHome > 0 and fromFriend == 0 then
            st.mode = "GO"
            Log(string.format("Thương nhân: khôi phục chiều ĐI thành %d (phiếu đầy %d/%d nhưng còn %d hàng thành mình cần bán).", friend, cash, need, fromHome))
        else
            st.mode = "BACK"
            Log(string.format("Thương nhân: khôi phục chiều VỀ thành mình (đủ tiền trả phiếu %d/%d).", cash, need))
        end
        SaveState()
        return
    end
    if table.getn(goods) > 0 then
        if fromHome > fromFriend then
            st.mode = "GO"
            Log(string.format("Thương nhân: khôi phục chiều ĐI thành %d (đang cầm %d hàng thành mình).", friend, fromHome))
            SaveState()
            return
        elseif fromFriend > fromHome then
            st.mode = "BACK"
            Log(string.format("Thương nhân: khôi phục chiều VỀ thành %d (đang cầm %d hàng thành bạn).", home, fromFriend))
            SaveState()
            return
        elseif scene == home then
            st.mode = "GO"
            Log("Thương nhân: đang ở thành mình có hàng -> chiều ĐI thành " .. tostring(friend))
            SaveState()
            return
        elseif scene == friend then
            st.mode = "BACK"
            Log("Thương nhân: đang ở thành bạn có hàng -> chiều VỀ thành " .. tostring(home))
            SaveState()
            return
        end
    end
    if st.savedMode == "GO" or st.savedMode == "BACK" then
        st.mode = st.savedMode
        Log("Thương nhân: khôi phục chiều đã lưu = " .. st.mode .. ".")
    elseif scene == friend then
        st.mode = "BACK"
    else
        st.mode = "GO"
    end
end

-- Trả phiếu có xác nhận (TN-23 mục 2.6):
-- Cũ (TN-21c): chỉ trả khi túi rỗng, bấm mù, đếm lượt ngay khi TalkOption trả true.
-- TN-23: trả cả trước khi bán, xác nhận 5 lần (nghỉ >= 1333 ms mỗi lần, đọc lại túi xác nhận phiếu đã đổi),
-- thất bại 5 lần thì dừng rõ ràng (st.traFailStop = true). Nhận phiếu mới để bước 1 làm ở tick sau (S6).
local function TraPhieu(nowMs, cash, fullNeed, why)
    local st = ModThuongNhan.State
    if st.tra and nowMs >= st.tra.at and (nowMs - st.tra.at) < 1333 then
        return "TN_TRA_PHIEU_CHO"
    end
    if st.tra then
        local ns, na = FindNote()
        local newCash = nil
        if ns then newCash = NoteMoney(ns, na) end
        local okDone = (ns == nil) or (newCash ~= nil and st.tra.cash0 ~= nil and newCash < st.tra.cash0)
        if okDone then
            local lan = st.tra.lan or 1
            local origCash = st.tra.cash0 or cash or 0
            local origFull = st.tra.full or fullNeed or 0
            st.doneTurns = (st.doneTurns or 0) + 1
            st.sessionTurns = (st.sessionTurns or 0) + 1
            st.todayTurns = (st.todayTurns or 0) + 1
            st.buyFloor = nil
            st.tradedAt = nil
            st.shopEmptyAt = nil
            st.forceSubmit = nil
            st.mode = "GO"
            st.soldHomeVisit = nil
            ResetSellState(st)
            st.traTay = nil
            st.traTayGoneAt = nil
            st.traTayGoneScene = nil
            st.hadNote = nil
            st.lastNoteCash = nil
            st.noteLostAt = nil
            st.noteLostScene = nil
            st.noteLostLogged = nil
            Log(string.format("TN-23 tra/nhan lan %d/5 ket qua OK cash=%s full=%s", lan, tostring(newCash), tostring(origFull)))
            Log(string.format("Thương nhân: hoàn trả phiếu %d/%d -> xong lượt %d (hôm nay %d/8)", origCash, origFull, st.sessionTurns, st.todayTurns))
            st.tra = nil
            SaveState()
            return "TN_TRA_PHIEU_XONG"
        end
        if (st.tra.lan or 0) >= 5 then
            Log(string.format("TN-23 TRA_PHIEU_THAT_BAI cash=%s full=%s", tostring(newCash or cash), tostring(st.tra.full or fullNeed)))
            st.traFailStop = true
            st.tra = nil
            SaveState()
            return "TN_DUNG_TRA_PHIEU_THAT_BAI"
        end
        if (st.tra.miss or 0) >= 10 then
            Log(string.format("TN-23 TRA_PHIEU_THAT_BAI (khong bam duoc dong tra) cash=%s full=%s", tostring(newCash or cash), tostring(st.tra.full or fullNeed)))
            st.traFailStop = true
            st.tra = nil
            SaveState()
            return "TN_DUNG_TRA_PHIEU_THAT_BAI"
        end
        st.tra.at = nowMs
    else
        st.tra = { lan = 0, miss = 0, at = nowMs, cash0 = cash, full = fullNeed, why = why }
    end
    ModThuongNhan._inAutoTra = true
    local okClick, clicked = pcall(TalkOption, OPTS_TRA, KEY_TRA, nowMs)
    ModThuongNhan._inAutoTra = false
    if not okClick then clicked = false end
    if clicked then
        if type(DoConfirm) == "function" then pcall(DoConfirm) end
        st.tra.lan = (st.tra.lan or 0) + 1
        Log(string.format("TN-23 tra/nhan lan %d/5 ket qua da bam", st.tra.lan))
    else
        st.tra.miss = (st.tra.miss or 0) + 1
        Log(string.format("TN-23 tra/nhan lan %d/5 ket qua khong bam duoc dong tra (miss %d/10)", st.tra.lan or 0, st.tra.miss))
        if st.tra.miss >= 10 then
            Log(string.format("TN-23 TRA_PHIEU_THAT_BAI (khong bam duoc dong tra) cash=%s full=%s", tostring(cash), tostring(st.tra.full or fullNeed)))
            st.traFailStop = true
            st.tra = nil
            SaveState()
            return "TN_DUNG_TRA_PHIEU_THAT_BAI"
        end
    end
    return "TN_TRA_PHIEU"
end

-- FIX-22.4 / KEEP-01 (mục 14): ghi nguyên văn nội dung hộp thoại NPC nhận phiếu
function ModThuongNhan._LogNhanOpts()
    local ui = U()
    if not (ui and ui.NpcOptions) then return end
    local opts = ui.NpcOptions()
    if table.getn(opts) == 0 then return end
    local parts = {}
    for _, o in ipairs(opts) do
        table.insert(parts, string.format("%s(%s/%s)", tostring(o.text or ""), tostring(o.script or ""), tostring(o.opt or "")))
    end
    GAutoAdapter.Log("Thuong nhan [hop nhan phieu]: " .. table.concat(parts, " | "))
end

-- KEEP-01 (mục 14): chưa đủ 8/8 phiếu thì nhận phiếu thất bại / nghi hết lượt thử lại 60/120/300 s,
-- tối đa 5 lần mới dừng hẳn; ghi nguyên văn hộp thoại NPC trước khi đóng.
function ModThuongNhan._NhanRoundFail(st, nowMs, why)
    ModThuongNhan._LogNhanOpts()
    local r = (st.nhanRound or 0) + 1
    st.nhanRound = r
    if KL3DUI and KL3DUI.NpcClose then pcall(KL3DUI.NpcClose) end
    st.nhanPending = nil
    st.nhanTry = 0
    st.nhanMiss = 0
    local turns = tonumber(st.todayTurns) or 0
    if turns < 8 and r < 5 then
        local waitSec = (r == 1 and 60) or (r == 2 and 120) or 300
        st.nhanWaitStart = nowMs
        st.nhanWaitUntil = nowMs + waitSec * 1000
        Log(string.format("Thương nhân: nhận phiếu thất bại lần %d/5 (%s, hôm nay %d/8), đóng hộp và chờ %d s thử lại.", r, tostring(why or ""), turns, waitSec))
        return string.format("TN_CHO_NHAN_LAI_%d_%ds", r, waitSec)
    end
    st.nhanWaitStart = nil
    st.nhanWaitUntil = nil
    if why == "bấm 5 lần không có phiếu" and turns >= 7 then
        Log(string.format("Thương nhân: có thể đã hết lượt hôm nay sau %d lần thử (đếm được %d/8)", r, turns))
        st.nhanFailStop = "TN_DUNG_CO_THE_HET_LUOT"
        return "TN_DUNG_CO_THE_HET_LUOT"
    end
    Log(string.format("TN-23 NHAN_PHIEU_THAT_BAI sau %d lần (%s)", r, tostring(why or "")))
    st.nhanFailStop = "TN_DUNG_NHAN_PHIEU_THAT_BAI"
    return "TN_DUNG_NHAN_PHIEU_THAT_BAI"
end

local function CompleteTraTay(st, hasNote, scene, newCash)
    st.doneTurns = (st.doneTurns or 0) + 1
    st.sessionTurns = (st.sessionTurns or 0) + 1
    st.todayTurns = (st.todayTurns or 0) + 1
    st.buyFloor = nil
    st.tradedAt = nil
    st.shopEmptyAt = nil
    st.forceSubmit = nil
    st.mode = "GO"
    st.soldHomeVisit = nil
    ResetSellState(st)
    st.traTay = nil
    st.traTayGoneAt = nil
    st.traTayGoneScene = nil
    if hasNote then
        st.hadNote = true
        st.hadNoteScene = scene
        st.lastNoteCash = newCash
    else
        st.hadNote = nil
        st.hadNoteScene = nil
        st.lastNoteCash = nil
    end
    st.noteLostAt = nil
    st.noteLostScene = nil
    st.noteLostLogged = nil
    Log(string.format("Thương nhân: phiếu được trả ngoài Auto, tính 1 lượt (hôm nay %d/8)", st.todayTurns))
    SaveState()
    return "TN_TRA_PHIEU_XONG"
end

function ModThuongNhan.Step(nowMs)
    pcall(ModThuongNhan._HookQuestOpt)
    local cfg = ModThuongNhan.Config
    local st = ModThuongNhan.State
    if not st.loaded then LoadState() end
    if st.todayDate ~= TodayKey() then
        st.todayDate = TodayKey()
        st.todayTurns = 0
        st.traTay = nil
        st.traTayGoneAt = nil
        st.traTayGoneScene = nil
        SaveState()
    end
    if not cfg.Enabled then
        -- Khi dừng: GIỮ NGUYÊN st.mode (Chiều ĐI hay Chiều VỀ) để bấm tiếp không nhầm lẫn
        return "TN_OFF"
    end
    -- FIX-22.4: tích lại ô Thương nhân sau khi đã dừng -> xoá các cờ dừng để chạy lại
    if st.lastStepAt and (nowMs < st.lastStepAt or (nowMs - st.lastStepAt) > 3000) then
        if st.nhanFailStop or st.traFailStop or st.shopStoppedScene or st.sellStoppedScene or st.cityStop then
            st.nhanFailStop = nil
            st.traFailStop = nil
            st.shopStoppedScene = nil
            st.shopStoppedFriend = nil
            st.sellStoppedScene = nil
            st.sellStoppedFriend = nil
            st.cityStop = nil
            if GAutoAdapter and GAutoAdapter.QuenCong then GAutoAdapter.QuenCong() end
            st.nhanRound = nil
            st.nhanWaitUntil = nil
            st.nhanWaitStart = nil
            st.nhanTry = 0
            st.nhanMiss = 0
            st.nhanPending = nil
            st.shopFailRounds = 0
            ResetSellState(st)
            Log("Thương nhân: tích lại ô, xoá cờ dừng để chạy tiếp.")
        end
    end
    st.lastStepAt = nowMs
    if cfg.HomeCityMapId < 0 or cfg.FriendCityMapId < 0 or cfg.HomeCityMapId == cfg.FriendCityMapId then
        if Every("warnId", nowMs, 10000) then Log("Thương nhân: hãy nhập ID bản đồ thành bang mình và thành bang bạn.") end
        return "TN_THIEU_ID"
    end
    -- Giới hạn tối đa 8 lượt/ngày và dừng khi chạy đủ số lượt chọn trong đợt này
    if (st.todayTurns or 0) >= 8 then
        return "TN_XONG_NGAY " .. tostring(st.todayTurns) .. "/8"
    end
    if cfg.Turns and cfg.Turns > 0 and (st.sessionTurns or 0) >= cfg.Turns then
        return "TN_XONG " .. tostring(st.sessionTurns) .. "/" .. tostring(cfg.Turns)
    end
    GAutoAdapter.Config.UseKLGraph = true
    GAutoAdapter.Config.UseRunFast = true
    GAutoAdapter.Config.StuckTimeoutMs = cfg.FixKetThanh and 2500 or 4500

    local scene = Scene()
    local home, friend = cfg.HomeCityMapId, cfg.FriendCityMapId
    if st.cityStop then
        if st.cityStop.home == home and st.cityStop.friend == friend then
            return st.cityStop.ma
        end
        st.cityStop = nil
        if GAutoAdapter and GAutoAdapter.QuenCong then GAutoAdapter.QuenCong() end
    end
    if st.shopStoppedScene then
        if st.shopStoppedFriend == friend then
            return "TN_DUNG_KHONG_MO_SHOP"
        end
        st.shopStoppedScene = nil
        st.shopStoppedFriend = nil
        st.shopFailRounds = 0
        st.shopDiagScene = nil
        st.shopWait = 0
        st.shopClickAt = nil
    end
    if st.sellStoppedScene then
        if st.sellStoppedFriend == friend then
            return "TN_DUNG_KHONG_BAN_DUOC"
        end
        st.sellStoppedScene = nil
        st.sellStoppedFriend = nil
        ResetSellState(st)
    end
    if st.traFailStop then
        return "TN_DUNG_TRA_PHIEU_THAT_BAI"
    end
    if st.nhanFailStop then
        if type(st.nhanFailStop) == "string" then return st.nhanFailStop end
        return "TN_DUNG_NHAN_PHIEU_THAT_BAI"
    end
    if cfg.RunOnly then
        if Every("warnRunOnly", nowMs, 60000) then
            Log("Thương nhân: đang tích \"Chỉ chạy\" => KHÔNG lĩnh phiếu, KHÔNG mua bán, KHÔNG trả phiếu.")
        end
    end

    -- 1. Ngân phiếu (và tiếp tục máy trạng thái trả phiếu nếu đang chờ xác nhận tại thành nhà)
    local noteSlot, noteAct = nil, nil
    if not cfg.RunOnly then
        if st.tra then
            if scene == home then
                return TraPhieu(nowMs, st.tra.cash0, st.tra.full, st.tra.why)
            else
                st.tra = nil
            end
        end
        noteSlot, noteAct = FindNote()
        -- FIX-27 F1.3/F1.4/F1.5: Xác nhận trả phiếu ngoài Auto (traTay) hoặc ghi nhận phiếu mất không rõ lý do
        local curDate = TodayKey()
        local tNowSec = NowSec()
        if type(st.traTay) == "table" then
            local tt = st.traTay
            local expired = false
            if tt.date and tt.date ~= curDate then
                expired = true
            elseif tNowSec > 0 and tonumber(tt.at) and tonumber(tt.at) > 0 then
                local age = tNowSec - tonumber(tt.at)
                if age > 600 or age < -60 then expired = true end
            end
            if expired then
                st.traTay = nil
                st.traTayGoneAt = nil
                st.traTayGoneScene = nil
                SaveState()
            end
        end
        if type(st.traTay) == "table" then
            local tt = st.traTay
            local bagOk = BagReadable()
            if noteSlot then
                st.traTayGoneAt = nil
                st.traTayGoneScene = nil
                local newCash = NoteMoney(noteSlot, noteAct)
                local ttGoods = tonumber(tt.goods)
                local cashDropped = (scene == home and bagOk and newCash ~= nil
                    and tonumber(tt.cash) and tonumber(tt.cash) > 0 and newCash < tonumber(tt.cash)
                    and ttGoods ~= nil and GoodsCountInBag() <= ttGoods)
                if cashDropped then
                    return CompleteTraTay(st, true, scene, newCash)
                else
                    local tickBack = (tt.stillSinceMs ~= nil and nowMs < tt.stillSinceMs)
                    if not tt.stillSinceMs then tt.stillSinceMs = nowMs end
                    local waitedSec = (tNowSec > 0 and tonumber(tt.at) and tonumber(tt.at) > 0 and (tNowSec - tonumber(tt.at)) >= 10)
                    local waitedMs = (nowMs >= tt.stillSinceMs and (nowMs - tt.stillSinceMs) >= 10000)
                    if waitedSec or waitedMs or tickBack then
                        st.traTay = nil
                        st.traTayGoneAt = nil
                        st.traTayGoneScene = nil
                        SaveState()
                    elseif scene == home and bagOk then
                        return "TN_CHO_XAC_NHAN_TRA_TAY"
                    end
                end
            else
                if scene == home and bagOk then
                    if not st.traTayGoneAt or st.traTayGoneScene ~= scene or nowMs < st.traTayGoneAt then
                        st.traTayGoneAt = nowMs
                        st.traTayGoneScene = scene
                        return "TN_CHO_XAC_NHAN_TRA_TAY"
                    end
                    if (nowMs - st.traTayGoneAt) < 1000 then
                        return "TN_CHO_XAC_NHAN_TRA_TAY"
                    end
                    return CompleteTraTay(st, false)
                else
                    st.traTayGoneAt = nil
                    st.traTayGoneScene = nil
                end
            end
        end
        if noteSlot then
            st.hadNote = true
            st.hadNoteScene = scene
            local cSeen = NoteMoney(noteSlot, noteAct)
            if cSeen and cSeen > 0 then st.lastNoteCash = cSeen end
            st.noteLostAt = nil
            st.noteLostScene = nil
            st.noteLostLogged = nil
        elseif st.hadNote and not st.tra and not st.traTay and not st.noteLostLogged then
            if scene > 0 and scene == st.hadNoteScene and BagReadable() then
                if not st.noteLostAt or st.noteLostScene ~= scene or nowMs < st.noteLostAt then
                    st.noteLostAt = nowMs
                    st.noteLostScene = scene
                    return "TN_CHO_XAC_NHAN_MAT_PHIEU"
                elseif (nowMs - st.noteLostAt) >= 1000 then
                    Log(string.format("Thương nhân: phiếu mất, chưa rõ lý do, không tính lượt (tiền lần cuối %s)", tostring(st.lastNoteCash or 0)))
                    st.noteLostLogged = true
                    st.hadNote = nil
                    st.noteLostAt = nil
                    st.noteLostScene = nil
                else
                    return "TN_CHO_XAC_NHAN_MAT_PHIEU"
                end
            else
                st.noteLostAt = nil
                st.noteLostScene = nil
            end
        end
        if noteSlot then
            st.nhanRound = nil
            st.nhanWaitUntil = nil
            st.nhanWaitStart = nil
            st.nhanFailStop = nil
        end
        if noteSlot and st.nhanPending then
            st.nhanPending = nil
            st.nhanTry = 0
            st.nhanMiss = 0
            local cNew = NoteMoney(noteSlot, noteAct)
            Log(string.format("TN-23 nhan phieu moi cash=%s", tostring(cNew)))
            -- S7: khi nhận phiếu mới, xoá st.extra[def] nào không còn trong túi; món còn trong túi giữ dấu
            st.extra = st.extra or {}
            local bagDefs = {}
            for _, g in ipairs(GoodsInBag()) do bagDefs[g.def] = true end
            local exCh = false
            for def, _ in pairs(st.extra) do
                if not bagDefs[def] then
                    st.extra[def] = nil
                    exCh = true
                end
            end
            if exCh then SaveState() end
        end
        if not st.inferred then InferMode(scene, home, friend, noteSlot, noteAct) end
        if not noteSlot then
            if not cfg.TuNhanPhieu then
                if Every("warnNote", nowMs, 10000) then Log("Thương nhân: chưa có ngân phiếu. Bật \"Tự nhận phiếu\" hoặc tự nhận ở NPC.") end
                return "TN_CHUA_PHIEU"
            end
            -- KEEP-01 (mục 14): chờ 60/120/300 s giữa các lần thử nhận phiếu (xử lý đồng hồ quay lại)
            if st.nhanWaitUntil then
                if st.nhanWaitStart and nowMs < st.nhanWaitStart then
                    st.nhanWaitStart = nil
                    st.nhanWaitUntil = nil
                elseif nowMs < st.nhanWaitUntil and (st.nhanWaitUntil - nowMs) <= 360000 then
                    local rem = math.floor((st.nhanWaitUntil - nowMs + 999) / 1000)
                    if rem < 1 then rem = 1 end
                    return string.format("TN_CHO_NHAN_LAI_%d_%ds", tonumber(st.nhanRound) or 1, rem)
                else
                    st.nhanWaitStart = nil
                    st.nhanWaitUntil = nil
                end
            end
            local at, mv = GoNpc(home, nowMs)
            if mv == "KET_CUNG" then return "TN_DUNG_KET_CUNG" end
            if mv == "TN_DUNG_THANH_KHONG_CON" or mv == "TN_DUNG_KHONG_VAO_DUOC_THANH" then return mv end
            if not at then return "TN_VE_NHAN_PHIEU_" .. tostring(mv) end
            if Every("nhan", nowMs, 3000) then
                if st.nhanPending then
                    ModThuongNhan._LogNhanOpts()
                    st.nhanTry = (st.nhanTry or 0) + 1
                    if st.nhanTry >= 5 then
                        return ModThuongNhan._NhanRoundFail(st, nowMs, "bấm 5 lần không có phiếu")
                    end
                end
                if TalkOption(OPTS_NHAN, KEY_NHAN, nowMs) then
                    if type(DoConfirm) == "function" then pcall(DoConfirm) end
                    st.nhanPending = true
                    Log("Thương nhân: đã chọn nhận ngân phiếu (Chiều ĐI).")
                else
                    st.nhanPending = nil
                    st.nhanMiss = (st.nhanMiss or 0) + 1
                    Log("Thương nhân: chưa chọn được dòng nhận phiếu.")
                    if st.nhanMiss >= 10 then
                        return ModThuongNhan._NhanRoundFail(st, nowMs, "không bấm được dòng nhận")
                    end
                end
            end
            st.mode = "GO"
            st.tradedAt = nil
            st.forceSubmit = nil
            SaveState()
            return "TN_NHAN_PHIEU"
        end
    end

    -- 2. Xác định thành đích theo Chiều ĐI (GO) / Chiều VỀ (BACK)
    -- - Chiều ĐI: ở thành mình chưa mua đủ hàng -> giao dịch tại thành mình trước, xong chạy sang thành bạn.
    -- - Chiều VỀ: luôn chạy về thành mình (kể cả đang đứng ở thành bạn).
    local target = (st.mode == "GO") and friend or home
    if not cfg.RunOnly and st.mode == "GO" and scene == home then
        local hasGoods = table.getn(GoodsInBag()) > 0
        if st.tradedAt ~= home or (not hasGoods and st.shopEmptyAt ~= home) then
            target = home
        end
    end
    local at, mv = GoNpc(target, nowMs)
    if mv == "KET_CUNG" then return "TN_DUNG_KET_CUNG" end
    if mv == "TN_DUNG_THANH_KHONG_CON" or mv == "TN_DUNG_KHONG_VAO_DUOC_THANH" then return mv end
    if not at then return "TN_" .. st.mode .. "_" .. tostring(mv) end

    if cfg.RunOnly then
        if st.mode == "BACK" then
            st.doneTurns = (st.doneTurns or 0) + 1
            st.sessionTurns = (st.sessionTurns or 0) + 1
            st.todayTurns = (st.todayTurns or 0) + 1
            Log(string.format("Thương nhân: xong lượt %d (hôm nay %d/8)", st.sessionTurns, st.todayTurns))
            SaveState()
        end
        st.mode = (st.mode == "GO") and "BACK" or "GO"
        SaveState()
        return "TN_DOI_CHIEU"
    end

    -- 3. Đọc tiền trên Ngân phiếu (cash, fullNeed theo cấp, minNeed tối thiểu)
    -- TN-24 F.1 / F+.7: chỉ trả phiếu khi GoodsInBag() rỗng.
    -- TN-26 (Kiểu 1 theo iAuto): khi đã bán sạch túi tại thành nhà (Chiều VỀ) mà cash >= minNeed -> trả phiếu luôn (tránh treo khi refresh giá làm thiếu ít so với fullNeed).
    local cash, fullNeed, minNeed = NoteMoney(noteSlot, noteAct)
    local goodsInBag = GoodsInBag()
    local bagEmpty = (table.getn(goodsInBag) == 0)
    local canSubmitFull = (scene == home and bagEmpty and cash and fullNeed and cash >= fullNeed)
    local canSubmitMin = (scene == home and st.mode == "BACK" and bagEmpty and cash and minNeed and cash >= minNeed)
    local canSubmitFallback = (scene == home and st.forceSubmit and bagEmpty and cash and minNeed and cash >= minNeed)

    if canSubmitFull or canSubmitMin or canSubmitFallback then
        if ShopOpen() and U().ShopClose then U().ShopClose() end
        st.shopOpenedAt = nil
        st.sellProbe = nil
        st.sellVerifiedAt = nil
        st.sellFreshChecked = nil
        local whyTag = st.soldHomeVisit and "sau_ban" or "tui_rong"
        if not st.tra and st.traLogKey ~= whyTag then
            st.traLogKey = whyTag
            if canSubmitFull then
                if st.soldHomeVisit then
                    Log(string.format("TN-23 tra phieu day sau ban cash=%d full=%d", cash, fullNeed))
                else
                    Log(string.format("TN-24 tra phieu day (tui rong) cash=%d full=%d", cash, fullNeed))
                end
            else
                Log(string.format("TN-26 tra phieu du muc toi thieu (%s) cash=%d min=%d full=%s",
                    whyTag, cash, minNeed, tostring(fullNeed)))
            end
        end
        return TraPhieu(nowMs, cash, fullNeed or minNeed, canSubmitFull and whyTag or "min")
    end

    if scene == home and not cash and Every("warnCash", nowMs, 60000) then
        Log("Thương nhân: chưa đọc được số tiền trên ngân phiếu (cần build Core.dll mới).")
    end

    -- 4. Mở Hiệu buôn thành thị, bán MAX giá rồi mua FULL phiếu
    -- FIX-27 F4.2: Chờ mở lại shop khi mua hụt liên tiếp (không chặn trả phiếu, bán hàng, dừng, đổi map; tự hết nếu tick lùi)
    if st.buyWaitUntil then
        if st.buyWaitScene ~= scene
            or nowMs >= st.buyWaitUntil
            or (st.buyWaitStart and nowMs < st.buyWaitStart)
            or (st.buyWaitUntil - nowMs) > 60000
            or HasMaxPriceGoods() then
            st.buyWaitUntil = nil
            st.buyWaitScene = nil
            st.buyWaitStart = nil
        else
            if ShopOpen() and U().ShopClose then U().ShopClose() end
            return "TN_CHO_MUA_LAI"
        end
    end
    if not ShopOpen() then
        st.shopOpenedAt = nil
        st.sellProbe = nil
        st.sellVerifiedAt = nil
        st.strangePriceLogged = nil
        if Every("shop", nowMs, 4000) then
            local okClick = TalkOption(OPTS_SHOP, KEY_SHOP, nowMs)
            if okClick then
                st.shopClickAt = nowMs
                st.shopClickRes = okClick
            end
        end
        if st.shopClickAt and st.shopDiagScene ~= scene and nowMs >= st.shopClickAt and (nowMs - st.shopClickAt) >= 1500 then
            st.shopDiagScene = scene
            st.lastShopDiag = ShopDiagSummary(st.shopClickRes)
            GAutoAdapter.Log(string.format("Thuong nhan [DIAG_SHOP] map %d: %s", scene, st.lastShopDiag))
        end
        if (st.shopWait or 0) == 0 then st.shopWait = nowMs end
        if nowMs < st.shopWait then st.shopWait = nowMs end
        if nowMs - st.shopWait > 15000 then
            st.shopFailRounds = (st.shopFailRounds or 0) + 1
            local diag = st.lastShopDiag or ShopDiagSummary(st.shopClickRes)
            local x, y = Pos()
            local opts = U().NpcOptions()
            local op = {}
            for _, o in ipairs(opts) do
                table.insert(op, string.format("[%d:%s/%d/%d=%s]", o.i, tostring(o.kind), o.script, o.opt, string.sub(tostring(o.text or ""), 1, 40)))
            end
            GAutoAdapter.Log(string.format("Thuong nhan [DIAG] Khong mo duoc shop map %d tai (%d,%d) vong %d/3, %s, opts(%d): %s",
                scene, math.floor(x), math.floor(y), st.shopFailRounds, diag, table.getn(opts), table.concat(op, " | ")))
            if U().NpcClose then U().NpcClose() end
            st.shopWait = 0
            st.shopClickAt = nil
            if st.shopFailRounds >= 3 then
                st.shopStoppedScene = scene
                st.shopStoppedFriend = friend
                if scene == friend then
                    Log(string.format("Thương nhân: thành bạn %d không mở cửa hàng cho mình, hãy đổi thành bạn. (%s)", scene, diag))
                else
                    Log(string.format("Thương nhân: thành %d không mở được cửa hàng sau 3 vòng, tạm dừng. (%s)", scene, diag))
                end
                return "TN_DUNG_KHONG_MO_SHOP"
            end
            return "TN_KHONG_MO_SHOP"
        end
        return "TN_MO_SHOP"
    end
    st.shopWait = 0
    st.shopClickAt = nil
    st.shopFailRounds = 0
    st.shopStoppedScene = nil
    st.shopDiagScene = nil
    if not st.shopOpenedAt or nowMs < st.shopOpenedAt then
        st.shopOpenedAt = nowMs
    end
    local other = (scene == home) and friend or home
    -- T2 helper: đóng cửa hàng + nói chuyện lại NPC + mở lại cửa hàng (tối đa 10 lần liên tiếp, cách >= 1s)
    local function ReopenShop(whyTag)
        if st.shopReopenAt and nowMs >= st.shopReopenAt and (nowMs - st.shopReopenAt) < 1000 then
            return true
        end
        st.shopReopenCount = (st.shopReopenCount or 0) + 1
        st.shopReopenAt = nowMs
        if st.shopReopenCount > 10 then
            if st.shopReopenCount == 11 and GAutoAdapter and GAutoAdapter.LogLoi then
                local pb = st.pendingBuy
                local freeBag = FreeTradeBagSlots()
                GAutoAdapter.LogLoi("TN_MUA_HUT", string.format(
                    "Mua hut qua 10 lan mo lai, gia=%s, tien=%s, o_trong=%d, ton=%s, buyMiss=%d, map=%d, mon=",
                    tostring(pb and pb.price), tostring(cash), tonumber(freeBag) or 0,
                    tostring(pb and pb.stock), tonumber(st.buyMiss) or 0, tonumber(scene) or -1) .. tostring((pb and pb.name) or "?"))
            end
            Log("Thương nhân: đã mở lại cửa hàng quá 10 lần liên tiếp (" .. tostring(whyTag or "") .. "), đi bước kế.")
            return false
        end
        if U().ShopClose then U().ShopClose() end
        if U().NpcClose then U().NpcClose() end
        if KL3DUI and KL3DUI._lastSysMsg then KL3DUI._lastSysMsg.text = "" end
        st.pendingBuy = nil
        st.shopOpenedAt = nil
        st.sellProbe = nil
        st.sellVerifiedAt = nil
        st.shopWait = 0
        st.shopClickAt = nil
        st.maxAfford = nil
        st.targetLogKey = nil
        st.strangePriceLogged = nil
        if st.shopLogged then st.shopLogged[scene] = nil end
        Log(string.format("Thương nhân: nội dung cửa hàng thay đổi (%s) -> mở lại cửa hàng (lần %d/10)", tostring(whyTag or "mua/bán hụt"), st.shopReopenCount))
        TalkOption(OPTS_SHOP, KEY_SHOP, nowMs)
        return true
    end

    -- T3: nếu vừa bắt được câu thông báo "thay đổi" từ game trong 5s gần nhất -> mở lại shop ngay rồi xoá câu đã xử lý
    if U().HasRecentSysMsg and U().HasRecentSysMsg("thay đổi", 5) then
        if KL3DUI and KL3DUI._lastSysMsg then KL3DUI._lastSysMsg.text = "" end
        if not st.shopReopenAt or nowMs < st.shopReopenAt or (nowMs - st.shopReopenAt) >= 1500 then
            if ReopenShop("thông báo game") then return "TN_MO_LAI_SHOP" end
        end
    end

    if Every("trade", nowMs, 600) then
        -- TN-26 Lớp 2: kiểm chứng tiền phiếu thực nhận sau món bán thăm dò đầu tiên
        if st.sellProbe then
            local sp = st.sellProbe
            local cCheck = NoteMoney(noteSlot, noteAct)
            if cCheck and sp.cashBefore and cCheck > sp.cashBefore then
                local delta = cCheck - sp.cashBefore
                local minExp = math.floor((sp.buyP or 0) * (C.SellRatio or 3.0))
                st.sellProbe = nil
                if minExp > 0 and delta < minExp then
                    st.sellVerifiedAt = nil
                    st.sellFreshChecked = nil
                    Log(string.format("TN-26 phát hiện giá vừa refresh tụt khi bán %s (thực nhận %d < kỳ vọng %d, RAM cũ %d) -> dừng bán, mở lại Hiệu buôn cập nhật giá!",
                        tostring(sp.name or ""), delta, minExp, tonumber(sp.sellP) or 0))
                    if ReopenShop("giá vừa refresh tụt") then return "TN_MO_LAI_SHOP" end
                else
                    st.sellVerifiedAt = st.shopOpenedAt
                end
            elseif nowMs < sp.at or (nowMs - sp.at) >= 1800 then
                st.sellProbe = nil
            else
                return "TN_BAN_KIEM_CHUNG"
            end
        end

        -- Bước A: Bán hết hàng mang từ thành kia với GIÁ MAX (sellPrice / buyPrice > 3.0)
        -- TN-26 Lớp 1 (theo iAuto): nếu Hiệu buôn đã mở > 12s trước khi bắt đầu bán -> làm mới shop 1 lần để chắc chắn sellP mới nhất
        st.sellRounds = st.sellRounds or 0
        st.sellNeedReopen = nil
        if not st.sellStuck and st.sellRounds < 25 then
            if HasMaxPriceGoods() and st.shopOpenedAt and (nowMs - st.shopOpenedAt) >= 12000 and not st.sellFreshChecked and st.sellVerifiedAt ~= st.shopOpenedAt then
                st.sellFreshChecked = true
                if ReopenShop("làm mới giá trước khi bán") then return "TN_MO_LAI_SHOP" end
            end
            st.sellProbeCash = NoteMoney(noteSlot, noteAct)
            local sold, waiting = SellGoods(scene, other, nowMs)
            st.sellProbeCash = nil
            if st.sellNeedReopen then
                st.sellNeedReopen = nil
                if ReopenShop("bán hụt") then return "TN_MO_LAI_SHOP" end
            end
            if not st.sellStuck and sold > 0 then
                if scene == home then st.soldHomeVisit = true end
                st.sellRounds = st.sellRounds + 1
                st.noGain = 0
                st.waitPriceSince = nil
                return "TN_BAN"
            end
            if not st.sellStuck and waiting then
                st.sellFreshChecked = nil
                if not st.waitPriceSince then st.waitPriceSince = nowMs end
                if nowMs < st.waitPriceSince then st.waitPriceSince = nowMs end
                if scene == home and cash and fullNeed and cash >= fullNeed and Every("waitPriceFull", nowMs, 300000) then
                    Log(string.format("Thương nhân: còn %s chưa đạt giá, chưa trả phiếu", tostring(st.waitPriceItem or "hàng")))
                end
                if nowMs - st.waitPriceSince >= ModThuongNhan.REOPEN_MS then
                    st.waitPriceSince = nowMs
                    if U().ShopClose then U().ShopClose() end
                end
                return "TN_CHO_GIA"
            end
        end
        if (st.sellStuck or st.sellRounds >= 25) and HasMaxPriceGoods() then
            if U().ShopClose then U().ShopClose() end
            st.sellStoppedScene = scene
            st.sellStoppedFriend = friend
            st.waitPriceSince = nil
            Log("Thương nhân: được giá nhưng KHÔNG bán được hàng (đã thử 5 cách kích hoạt) - DỪNG để bán tay, không đổi chiều.")
            return "TN_DUNG_KHONG_BAN_DUOC"
        end

        -- Đã bán xong tại thành mình: kiểm tra tiền phiếu & hàng còn lại trong túi (TN-24 F.1 / F.4 / TN-26 Kiểu 1)
        if scene == home then
            local cNow, fNow, mNow = NoteMoney(noteSlot, noteAct)
            local remGoods = GoodsInBag()
            if table.getn(remGoods) == 0 and cNow and ((fNow and cNow >= fNow) or (st.mode == "BACK" and mNow and cNow >= mNow)) then
                st.waitPriceSince = nil
                if U().ShopClose then U().ShopClose() end
                st.shopOpenedAt = nil
                st.sellProbe = nil
                st.sellVerifiedAt = nil
                st.sellFreshChecked = nil
                ResetSellState(st)
                if fNow and cNow >= fNow then
                    Log(string.format("TN-23 tra phieu day sau ban cash=%d full=%d", cNow, fNow))
                    return TraPhieu(nowMs, cNow, fNow, "sau_ban")
                end
                Log(string.format("TN-26 tra phieu du muc toi thieu sau ban cash=%d min=%d full=%s", cNow, mNow, tostring(fNow)))
                return TraPhieu(nowMs, cNow, fNow or mNow, "min")
            end
            if cNow and fNow and cNow >= fNow then
                -- Còn hàng khi phiếu đã đầy: phân loại theo nơi mua (st.origin -> st.cityGoods)
                local firstFriendName = nil
                for _, g in ipairs(remGoods) do
                    if ModThuongNhan.ItemOrigin(g.def, home, friend) ~= home then
                        firstFriendName = g.name
                        break
                    end
                end
                if firstFriendName ~= nil then
                    -- Hàng mua ở thành bạn chưa đạt giá hoặc chưa lãi => chờ tại thành mình, không trả phiếu
                    if not st.waitPriceSince then st.waitPriceSince = nowMs end
                    if nowMs < st.waitPriceSince then st.waitPriceSince = nowMs end
                    if Every("waitPriceFull", nowMs, 300000) then
                        Log(string.format("Thương nhân: còn %s chưa đạt giá, chưa trả phiếu", tostring(firstFriendName)))
                    end
                    if nowMs - st.waitPriceSince >= ModThuongNhan.REOPEN_MS then
                        st.waitPriceSince = nowMs
                        if U().ShopClose then U().ShopClose() end
                    end
                    return "TN_CHO_GIA"
                end
                -- Chỉ còn hàng mua ở thành mình (không bao giờ có lãi ở thành mình) => đi lại thành bạn bán rồi về trả
                st.waitPriceSince = nil
                if U().ShopClose then U().ShopClose() end
                st.tradedAt = home
                st.shopEmptyAt = nil
                ResetSellState(st)
                st.mode = "GO"
                st.buyFloor = nil
                Log("Thương nhân: phiếu đầy nhưng còn hàng mua ở thành mình -> đi thành " .. tostring(friend) .. " bán hết rồi về trả phiếu")
                SaveState()
                return "TN_DOI_CHIEU"
            end
        elseif scene == friend then
            local cNow, fNow = NoteMoney(noteSlot, noteAct)
            if cNow and fNow and cNow >= fNow then
                local remGoods = GoodsInBag()
                local firstHomeName = nil
                for _, g in ipairs(remGoods) do
                    if ModThuongNhan.ItemOrigin(g.def, home, friend) == home then
                        firstHomeName = g.name or "hàng"
                        break
                    end
                end
                if firstHomeName ~= nil then
                    if not st.waitPriceSince then st.waitPriceSince = nowMs end
                    if nowMs < st.waitPriceSince then st.waitPriceSince = nowMs end
                    if Every("waitPriceFull", nowMs, 300000) then
                        Log(string.format("Thương nhân: còn %s chưa đạt giá, chưa về trả phiếu", tostring(firstHomeName)))
                    end
                    if nowMs - st.waitPriceSince >= ModThuongNhan.REOPEN_MS then
                        st.waitPriceSince = nowMs
                        if U().ShopClose then U().ShopClose() end
                    end
                    return "TN_CHO_GIA"
                end
            end
        end
        st.waitPriceSince = nil

        -- Bước B: Mua đồ FULL phiếu + xác nhận mua thật (T1) + mở lại shop khi mua hụt (T2)
        local goodsNow = 0
        for _, g in ipairs(GoodsInBag()) do
            local n = U().ItemNum(g.act)
            goodsNow = goodsNow + ((n > 0) and n or 1)
        end
        if st.pendingBuy then
            local pb = st.pendingBuy
            if nowMs >= pb.at and (nowMs - pb.at) < 900 then
                return "TN_CHO_XAC_NHAN_MUA"
            end
            st.pendingBuy = nil
            local confirmed = (goodsNow > pb.count) or (pb.cash ~= nil and cash ~= nil and cash < pb.cash)
            if confirmed then
                st.buyMiss = 0
                st.buyWaitUntil = nil
                st.buyWaitScene = nil
                st.buyWaitStart = nil
                st.noGain = 0
                st.shopReopenCount = 0
                st.origin = st.origin or {}
                st.extra = st.extra or {}
                st.mainBought = st.mainBought or {}
                if pb.def and pb.def > 0 then
                    st.origin[pb.def] = pb.here
                    if pb.extra then
                        if not st.mainBought[pb.def] then
                            local old = st.extra[pb.def]
                            local q = (old and tonumber(old.qty) or 0) + 1
                            st.extra[pb.def] = { qty = q, city = pb.here, buyP = tonumber(pb.price) or 0 }
                            Log(string.format("TN-23 danh dau do mua them %s gia %d tai %d", tostring(pb.name), tonumber(pb.price) or 0, tonumber(pb.here) or -1))
                        end
                    else
                        st.mainBought[pb.def] = true
                        if st.extra[pb.def] and st.extra[pb.def].city == pb.here then
                            st.extra[pb.def] = nil
                        end
                    end
                end
                if C.BuyMode == 1 and pb.price and pb.price > (st.buyFloor or 0) then st.buyFloor = pb.price end
                Log(string.format("Thương nhân: mua %s giá %d (ô %d)", tostring(pb.name), tonumber(pb.price) or 0, tonumber(pb.slot1) or 0))
                SaveState()
            else
                st.buyMiss = (st.buyMiss or 0) + 1
                -- FIX-27 F4.1: Đọc câu thông báo game TRƯỚC khi ReopenShop xoá; không đổi mã hai lần.
                local sysText = nil
                local mSys = KL3DUI and KL3DUI._lastSysMsg
                if type(mSys) == "table" and type(mSys.text) == "string" and mSys.text ~= "" then
                    local mAt = tonumber(mSys.at) or 0
                    local pbAtSec = tonumber(pb.atSec) or 0
                    if mAt >= pbAtSec and (pbAtSec == 0 or (mAt - pbAtSec) <= 15) then
                        sysText = mSys.text
                    end
                end
                local freeBag = FreeTradeBagSlots()
                local toG = (KL3DUI and KL3DUI.ToGame) and KL3DUI.ToGame or function(x) return x end
                local head = toG("Thương nhân: mua hụt ") .. tostring(pb.name or "") .. toG(string.format(
                    " | giá=%s tiền=%s ô_trống=%d sl_shop=%s buyMiss=%d | báo=",
                    tostring(pb.price), tostring(cash), freeBag, tostring(pb.stock), st.buyMiss))
                local tail = (sysText and sysText ~= "") and sysText or toG("không có")
                local missLine = head .. tail
                GAutoAdapter.Log(missLine)
                ModThuongNhan.State.msg = missLine
                -- TN-26 phá deadlock: tại thành nhà, túi rỗng, cash >= minNeed mà mua hụt >= 2 lần (game chặn mua khi phiếu gần đầy) -> trả phiếu ngay!
                if scene == home and goodsNow == 0 and cash and minNeed and cash >= minNeed and st.buyMiss >= 2 then
                    if U().ShopClose then U().ShopClose() end
                    st.forceSubmit = true
                    st.buyMiss = 0
                    ResetSellState(st)
                    Log(string.format("TN-26 mua hụt %d lần tại thành nhà khi cash=%d >= min=%d (game chặn mua) -> hoàn trả ngân phiếu ngay.",
                        2, cash, minNeed))
                    return "TN_TRA_PHIEU_MIN"
                end
                local canAfford = (cash == nil) or (pb.price == nil) or (cash >= pb.price)
                if canAfford then
                    if st.buyMiss >= 3 then
                        -- FIX-27 F4.2: Hụt liên tiếp từ lần 3 -> đóng shop, chờ 5/10/20/30s (vẫn giữ nhánh sau 10 lần).
                        st.shopReopenCount = (st.shopReopenCount or 0) + 1
                        st.shopReopenAt = nowMs
                        if st.shopReopenCount <= 10 then
                            local waitMs = 30000
                            if st.buyMiss == 3 then waitMs = 5000
                            elseif st.buyMiss == 4 then waitMs = 10000
                            elseif st.buyMiss == 5 then waitMs = 20000
                            end
                            if U().ShopClose then U().ShopClose() end
                            if U().NpcClose then U().NpcClose() end
                            if KL3DUI and KL3DUI._lastSysMsg then KL3DUI._lastSysMsg.text = "" end
                            st.pendingBuy = nil
                            st.shopWait = 0
                            st.shopClickAt = nil
                            st.maxAfford = nil
                            st.targetLogKey = nil
                            st.strangePriceLogged = nil
                            if st.shopLogged then st.shopLogged[scene] = nil end
                            st.buyWaitStart = nowMs
                            st.buyWaitUntil = nowMs + waitMs
                            st.buyWaitScene = scene
                            Log(string.format("Thương nhân: mua hụt lần %d (mở lại %d/10), đóng cửa hàng chờ %ds mở lại.",
                                st.buyMiss, st.shopReopenCount, math.floor(waitMs / 1000)))
                            return "TN_CHO_MUA_LAI"
                        else
                            if st.shopReopenCount == 11 and GAutoAdapter and GAutoAdapter.LogLoi then
                                GAutoAdapter.LogLoi("TN_MUA_HUT", string.format(
                                    "Mua hut qua 10 lan mo lai, gia=%s, tien=%s, o_trong=%d, ton=%s, buyMiss=%d, map=%d, mon=",
                                    tostring(pb.price), tostring(cash), tonumber(freeBag) or 0,
                                    tostring(pb.stock), tonumber(st.buyMiss) or 0, tonumber(scene) or -1) .. tostring(pb.name or "?"))
                            end
                            Log("Thương nhân: đã mở lại cửa hàng quá 10 lần liên tiếp (mua hụt " .. tostring(pb.name) .. "), đi bước kế.")
                        end
                    elseif ReopenShop("mua hụt " .. tostring(pb.name)) then
                        return "TN_MO_LAI_SHOP"
                    end
                end
                st.noGain = (st.noGain or 0) + 1
                if C.BuyMode == 0 and pb.price and pb.price > 0 then
                    st.maxAfford = pb.price - 1
                    st.noGain = 0
                end
            end
        end
        st.waitMainReason = nil
        st.waitMainItem = nil
        st.enoughForFull = nil
        local bought, it, slot1 = 0, nil, 0
        if (st.noGain or 0) < 2 then bought, it, slot1 = BuyGoods(scene, other, cash, fullNeed) end
        if bought and bought > 0 and it then
            st.waitMainSince = nil
            st.pendingBuy = {
                count = goodsNow,
                cash = cash,
                name = it.name,
                price = it.price,
                stock = tonumber(it.amount) or 0,
                slot1 = slot1,
                def = it.def,
                here = scene,
                at = nowMs,
                atSec = NowSec(),
                extra = (it.isExtra == true),
            }
            return "TN_MUA " .. tostring(it.name or "")
        end
        if st.waitMainReason then
            if not st.waitMainSince then st.waitMainSince = nowMs end
            if nowMs < st.waitMainSince then st.waitMainSince = nowMs end
            if Every("waitMain", nowMs, 300000) then
                if st.waitMainReason == "gia thap" then
                    Log(string.format("Thương nhân: chờ %s lên giá (đang mức thấp)", tostring(st.waitMainItem or "hàng")))
                else
                    Log(string.format("Thương nhân: chờ hàng chính (%s, tiền %s) tại map %d",
                        tostring(st.waitMainReason), tostring(cash), tonumber(scene) or -1))
                end
            end
            if nowMs - st.waitMainSince >= ModThuongNhan.REOPEN_MS then
                st.waitMainSince = nowMs
                st.maxAfford = nil
                st.targetLogKey = nil
                st.strangePriceLogged = nil
                st.shopReopenCount = 0
                st.noGain = 0
                st.pendingBuy = nil
                if st.shopLogged then st.shopLogged[scene] = nil end
                if U().ShopClose then U().ShopClose() end
            end
            return "TN_CHO_HANG_CHINH"
        end
        st.waitMainSince = nil
        if st.enoughForFull then
            st.enoughForFull = nil
            Log(string.format("Thương nhân: phiếu đã đầy và túi rỗng (tiền %s / đầy %s) -> về thành mình.", tostring(cash), tostring(fullNeed)))
        end
        st.noGain = 0
        st.maxAfford = nil

        -- Bước C: Đã mua xong full phiếu (hoặc không mua thêm được nữa) -> đóng shop & chuyển chiều
        if U().ShopClose then U().ShopClose() end
        local finalGoods = table.getn(GoodsInBag())
        -- Ở thành mình (Chiều VỀ), chưa full phiếu nên thử mua đi vòng nữa nhưng KHÔNG mua được món nào
        -- mà đã đủ mức tối thiểu (minNeed) => trả phiếu luôn!
        if scene == home and st.mode == "BACK" and finalGoods == 0 and cash and minNeed and cash >= minNeed then
            st.forceSubmit = true
            ResetSellState(st)
            Log(string.format("Thương nhân: không mua thêm được hàng để đi vòng nữa (%d/%d) -> hoàn trả phiếu.", cash, fullNeed or minNeed))
            return "TN_TRA_PHIEU_MIN"
        end

        st.tradedAt = scene
        if finalGoods == 0 then st.shopEmptyAt = scene else st.shopEmptyAt = nil end
        ResetSellState(st)
        if scene == home then
            st.mode = "GO"
            st.buyFloor = nil
            Log("Thương nhân: mua xong tại thành mình -> Chiều ĐI thành " .. tostring(friend))
        else
            st.mode = "BACK"
            Log("Thương nhân: mua xong tại thành bạn -> Chiều VỀ thành " .. tostring(home))
        end
        SaveState()
        return "TN_DOI_CHIEU"
    end
    return "TN_GIAODICH"
end

-- Xuất các hàm/bảng thuần phục vụ harness kiểm thử (TN-23 mục 2.8 + TN-24 + TN-25)
ModThuongNhan._T = {
    ShopThresholds = ShopThresholds,
    PickBuy = PickBuy,
    SellGoods = SellGoods,
    TraPhieu = TraPhieu,
    SaveState = SaveState,
    LoadState = LoadState,
    BUY_PRICES_LV1 = BUY_PRICES_LV1,
    BUY_PRICES_LV2 = BUY_PRICES_LV2,
    ItemOrigin = ModThuongNhan.ItemOrigin,
    EstFriendReturn = ModThuongNhan.EstFriendReturn,
    PricePeak = ModThuongNhan.PricePeak,
    PriceIsLow = ModThuongNhan.PriceIsLow,
    PRICE_LEVELS = ModThuongNhan.PRICE_LEVELS,
    REOPEN_MS = ModThuongNhan.REOPEN_MS,
}

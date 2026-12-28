-- FIT-06: kiểm thử đơn vị tab Thời trang (PreviewOutfit, ClosePreviewOutfit, FitWatch) trong Lua 5.0.1.
local S

local function ResetFit(opts)
    opts = opts or {}
    S = {
        coreCalls = {},
        selfCalls = {},
        restoreCalls = 0,
        bindCalls = {},
        showCalls = 0,
        hideCalls = 0,
        rsCalls = 0,
        dressVal = opts.dressVal ~= nil and opts.dressVal or 1,
        dressSetCalls = {},
        visible = opts.visible ~= nil and opts.visible or false,
        visErr = opts.visErr or false,
        coreRes = opts.coreRes or "OK",
        selfRes = opts.selfRes or "OK:-1",
    }
    KL3DUI._fitBound = nil
    KL3DUI._fitSeen = nil
    KL3DUI._fitSelfOn = nil
    KL3DUI._fitDressOld = nil
    KL3DUI._fitDiagLast = nil
    __KL3D_OUT = nil

    Get_Display_Dress = function() return S.dressVal end
    Set_Display_Dress = function(v)
        table.insert(S.dressSetCalls, v)
        S.dressVal = v
    end

    if opts.noFrame then
        Shop_Fitting_Env = nil
        Shop_Fitting_FakeObject = nil
    else
        local fo = nil
        if not opts.noFo then
            fo = {
                SetFakeObject = function(self, name)
                    table.insert(S.bindCalls, name)
                end
            }
        end
        Shop_Fitting_Env = {
            this = {
                IsVisible = function()
                    if S.visErr then error("vis_err") end
                    return S.visible
                end,
                Show = function()
                    S.showCalls = S.showCalls + 1
                    S.visible = true
                end,
                Hide = function()
                    S.hideCalls = S.hideCalls + 1
                    S.visible = false
                end
            },
            Shop_Fitting_FakeObject = fo,
            RestoreShopFitting = function()
                S.rsCalls = S.rsCalls + 1
            end
        }
        Shop_Fitting_FakeObject = nil
    end

    if opts.coreCu then
        KL3D_PreviewOutfit = nil
        KL3D_PreviewOutfitSelf = nil
        KL3D_PreviewOutfitSelfRestore = nil
    else
        KL3D_PreviewOutfit = function(itemId, raceId, visId)
            table.insert(S.coreCalls, itemId .. ":" .. raceId .. ":" .. visId)
            return S.coreRes
        end
        KL3D_PreviewOutfitSelf = function(visId)
            table.insert(S.selfCalls, visId)
            return S.selfRes
        end
        KL3D_PreviewOutfitSelfRestore = function()
            S.restoreCalls = S.restoreCalls + 1
            return "OK:-1"
        end
    end
end

-- 1. Thử thành công: gọi Core 2 lần, gắn khung 1 lần, bỏ ẩn thời trang, mặc thử ngoài
ResetFit({ dressVal = 1, visible = false })
local r1 = KL3DUI.PreviewOutfit(10124001, 0, 250)
EQ("FIT06-01 thu thanh cong tra OK", r1, "OK")
EQ("FIT06-02 goi Core 2 lan", table.getn(S.coreCalls), 2)
EQ("FIT06-03 gan FakeObject 1 lan", table.getn(S.bindCalls), 1)
EQ("FIT06-04 gan dung EquipChange_Player", S.bindCalls[1], "EquipChange_Player")
EQ("FIT06-05 doi Display_Dress ve 0", S.dressVal, 0)
EQ("FIT06-06 goi Self 1 lan", table.getn(S.selfCalls), 1)
EQ("FIT06-07 danh dau _fitSelfOn", KL3DUI._fitSelfOn, true)

-- Thử tiếp bộ thứ 2 khi khung đã gắn: không gắn lại FakeObject, vẫn gọi Core 2 lần
local r1b = KL3DUI.PreviewOutfit(10124002, 1, 252)
EQ("FIT06-08 thu bo 2 tra OK", r1b, "OK")
EQ("FIT06-09 khong gan lai FakeObject", table.getn(S.bindCalls), 1)
EQ("FIT06-10 tong goi Core la 4", table.getn(S.coreCalls), 4)

-- 2. SIG_SAI và VIS_KHONG_CO: trả luôn lỗi, không Show khung, không đổi Display_Dress, không gọi Self
ResetFit({ dressVal = 1, coreRes = "SIG_SAI:F1(0)" })
local r2 = KL3DUI.PreviewOutfit(10124001, 0, 250)
EQ("FIT06-11 SIG_SAI tra nguyen ma", r2, "SIG_SAI:F1(0)")
EQ("FIT06-12 SIG_SAI chi goi Core 1 lan", table.getn(S.coreCalls), 1)
EQ("FIT06-13 SIG_SAI khong doi Display_Dress", table.getn(S.dressSetCalls), 0)
EQ("FIT06-14 SIG_SAI khong goi Self", table.getn(S.selfCalls), 0)
EQ("FIT06-14b SIG_SAI khong goi Show", S.showCalls, 0)

ResetFit({ dressVal = 1, coreRes = "VIS_KHONG_CO:999" })
local r3 = KL3DUI.PreviewOutfit(10131999, 0, 999)
EQ("FIT06-15 VIS_KHONG_CO tra nguyen ma", r3, "VIS_KHONG_CO:999")
EQ("FIT06-16 VIS_KHONG_CO khong doi Display_Dress", table.getn(S.dressSetCalls), 0)
EQ("FIT06-17 VIS_KHONG_CO khong goi Self", table.getn(S.selfCalls), 0)
EQ("FIT06-17b VIS_KHONG_CO khong goi Show", S.showCalls, 0)

-- 3. Không có khung: vẫn mặc thử ngoài nhưng trả NO_KHUNG
ResetFit({ noFrame = true, dressVal = 1 })
local r4 = KL3DUI.PreviewOutfit(10124001, 0, 250)
EQ("FIT06-18 khong co khung tra NO_KHUNG", r4, "NO_KHUNG")
EQ("FIT06-19 khong co khung van goi Self", table.getn(S.selfCalls), 1)

-- 4. Đóng: gọi Restore đúng 1 lần và trả Display_Dress cũ
ResetFit({ dressVal = 1, visible = false })
KL3DUI.PreviewOutfit(10124001, 0, 250)
local r5 = KL3DUI.ClosePreviewOutfit()
EQ("FIT06-20 Dong tra OK", r5, "OK")
EQ("FIT06-21 Dong goi Restore 1 lan", S.restoreCalls, 1)
EQ("FIT06-22 Dong tra Display_Dress ve 1", S.dressVal, 1)
-- Đóng lần 2 không gọi lại Restore
KL3DUI.ClosePreviewOutfit()
EQ("FIT06-23 Dong lan 2 khong goi Restore them", S.restoreCalls, 1)

-- 5. FitWatch 4 trạng thái
ResetFit({ dressVal = 1, visible = false })
EQ("FIT06-24 FitWatch khi chua thu -> NGHI", KL3DUI.FitWatch(), "NGHI")

KL3DUI.PreviewOutfit(10124001, 0, 250)
S.visible = false
EQ("FIT06-25 FitWatch khung chua tung hien -> DANG_THU", KL3DUI.FitWatch(), "DANG_THU")
EQ("FIT06-26 chua dong khi khung chua hien", S.restoreCalls, 0)

S.visible = true
EQ("FIT06-27 FitWatch khung dang hien -> DANG_THU", KL3DUI.FitWatch(), "DANG_THU")

S.visErr = true
EQ("FIT06-28 FitWatch loi IsVisible coi la con hien", KL3DUI.FitWatch(), "DANG_THU")
S.visErr = false

S.visible = false
EQ("FIT06-29 FitWatch khung da hien roi an -> DA_DONG", KL3DUI.FitWatch(), "DA_DONG")
EQ("FIT06-30 FitWatch DA_DONG da goi Restore", S.restoreCalls, 1)
EQ("FIT06-31 FitWatch DA_DONG da tra Display_Dress", S.dressVal, 1)
EQ("FIT06-32 FitWatch sau DA_DONG -> NGHI", KL3DUI.FitWatch(), "NGHI")

-- 6. Core cũ: không có KL3D_PreviewOutfit -> CORE_CU
ResetFit({ coreCu = true })
EQ("FIT06-33 Core cu tra CORE_CU", KL3DUI.PreviewOutfit(10124001, 0, 250), "CORE_CU")

print("TONG dat " .. OKN .. " hong " .. BADN .. " da_biet " .. KDN)

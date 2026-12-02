-- ============================================================================
-- Vòng điều phối theo thứ tự ưu tiên: Thương nhân > Kỹ năng sống > Ác Tặc/Ác Bá
-- Chỉ chạy MỘT module mỗi chu kỳ (bản cũ chạy cả 3 cùng lúc => tranh nhau lệnh di chuyển).
-- KL3DAuto.Step(nowMs) trả trạng thái qua __KL3D_OUT để hiện ở cột "T.Thái".
-- ============================================================================
KL3DAuto = KL3DAuto or {}
function KL3DAuto.Init()
    if GAutoAdapter and GAutoAdapter.Log then GAutoAdapter.Log("KL3DAuto Ready") end
end

function KL3DAuto.Step(nowMs)
    nowMs = tonumber(nowMs) or 0
    local status = "IDLE"
    if KL3DUI and KL3DUI.IsDead and KL3DUI.IsDead() then
        __KL3D_OUT = "DEAD"
        return __KL3D_OUT
    end
    if ModThuongNhan and ModThuongNhan.Config.Enabled then
        status = ModThuongNhan.Step(nowMs)
    elseif ModKyNangSong and (ModKyNangSong.Config.Enabled or ModKyNangSong.Config.KhaiKhoang or ModKyNangSong.Config.HaiDuoc or ModKyNangSong.Config.TrongTrot) then
        GAutoAdapter.Config.UseRunFast = false
        status = ModKyNangSong.Step(nowMs)
    elseif ModAcTacAcBa and (ModAcTacAcBa.Config.EnabledAcTac or ModAcTacAcBa.Config.EnabledAcBa) then
        GAutoAdapter.Config.UseRunFast = false
        status = ModAcTacAcBa.Step(nowMs)
    end
    __KL3D_OUT = tostring(status)
    return __KL3D_OUT
end

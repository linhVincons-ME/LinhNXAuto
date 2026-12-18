# Báo cáo thực hiện 46o sửa 1: Kinh Mạch Nghịch Hành (theo mục 6)

## 1. Các file và dòng đã sửa

### 1.1 `src/KL3DAuto.Gui/MainForm.cs`
- **Gỡ bỏ phần cấu hình theo nhân vật trong `grpPet`:**
  - Gỡ khai báo `_cboxKMNH`, `_numKMNHKhi`, `_numKMNHMau`.
  - Gỡ các ô/nhãn/tooltip KMNH khỏi `BuildTabTongHop` (`grpPet.Controls` dòng 707 trở về danh sách control gốc).
  - Gỡ `if KL3DUI then KL3DUI._kmnh = nil end` khỏi `SwitchProfile` (dòng 2805–2809).
  - Gỡ `KMNH`, `KMNHKhi`, `KMNHMau` khỏi `AccountRuntimeConfig` (dòng 3631–3678), `ReadConfigFromUi` (dòng 3680–3708) và `ReadConfigFromDict` (dòng 3939–3940).
- **Thêm mục menu dùng chung trong `Thiết lập`:**
  - **Dòng 32–34:** Khai báo `_mKMNH` cùng dòng các field menu (`_mLightMode, _mUseF1Skill, _mAutoConfirmScene, _mKMNH, _mHideNames, _mShowLog`) và hằng `private const int KMNH_KHI = 70;`, `private const int KMNH_MAU = 70;`.
  - **Dòng 344–353 (`BuildMenu`):** Tạo `_mKMNH = new ToolStripMenuItem("Kinh Mạch Nghịch Hành (Tinh Túc)")` với `CheckOnClick = true` (mặc định không tích), `ToolTipText` đúng theo mục 6 spec, thêm vào `mCfg.DropDownItems` ngay sau `_mAutoConfirmScene` và trước `new ToolStripSeparator()`.
  - **Dòng 2202–2203 (`HookSettingEvents`):** Thêm `_mKMNH` vào mảng `foreach (var mi in new[] { _mUseF1Skill, _mLightMode, _mAutoConfirmScene, _mKMNH, _mShowLog })` để đánh dấu `_settingsDirty = true` khi thay đổi.
  - **Dòng 2841 (`SaveSettings`):** Ghi `menu.kmnh=` ngay sau `menu.confirm=`.
  - **Dòng 2941 (`LoadSettings`):** Đọc `menu.kmnh` ngay sau `menu.confirm`.
- **Dòng 4568–4596 (`TickAccount`):**
  - Đổi điều kiện sang `_mKMNH.Checked && (_tickCount % 3 == 0)`, truyền hằng `KMNH_KHI, KMNH_MAU, now` vào `KL3DUI.KMNHStep({0}, {1}, {2})`.
  - Bỏ qua không log khi kết quả rỗng hoặc `"KMNH_CHUA_TINH_TUC"`.
  - Bỏ nhánh thông báo `KMNH_BAT_THUY_DON` và `KMNH_THIEU_446`; giữ định dạng log cho `KMNH_DUNG`, `KMNH_KHI_KHONG_TANG`, `KMNH_THIEU_447` và các dòng khác (`KMNH_BUFF|...`, `KMNH_LOI|...`).

### 1.2 `lua/kl3d_ui_helpers.lua`
- **Dòng 1393–1568 (`KL3DUI.KMNHStep` và các hàm local hỗ trợ):**
  - Bỏ toàn bộ phần bấm 446 / học icon / `tdUntil` / `tdIcon` / `noAutoTd` / `THIEU_446`; không gọi `FindAndCastSkill` với 446 trong bất cứ trường hợp nào.
  - Khi chưa học 447 (`not KmnhHasSkill(st, 447, nowMs)`): trả `""` im lặng, cache 60 s rồi kiểm lại (không đặt `st.off = true`).
  - Đọc buff qua `GAutoAdapter.BuffList()` (`KmnhReadBuffs`): lần đầu đọc được danh sách buff có phần tử (`buffs ~= nil and table.getn(buffs) > 0 and not st.buffLogged`) trả 1 lần `"KMNH_BUFF|" .. KmnhFormatBuffs(buffs)` (`<icon>|<tip 40 ký tự>; ...`) để GUI log.
  - Nhận biết Thủy Độn (`KmnhInThuyDon(buffs)`): kiểm tooltip chứa `"thủy độn"` / `"thuy don"` (hạ thường bằng `GL`).
  - Đọc được buff và có Thủy Độn (`inTd == true`): xóa `st.fails` / `st.lastMp` / `st.lastCastAt`, bấm 447 khi `Ready("kmnh", nowMs, 1500)`, trả `"KMNH_DUNG|khi=x%"`.
  - Không đọc được buff (`buffs == nil`) hoặc không thấy chữ Thủy Độn (`not inTd`): vẫn thử bấm 447 khi `Ready("kmnh", nowMs, 1500)` với chặn 2 lần liên tiếp khí không tăng → đặt `restUntil = nowMs + 30000`, `fails = 0`; hàm `KmnhNoIncResult(st, nowMs)` trả `"KMNH_KHI_KHONG_TANG"` tối đa 1 lần / 10 phút (`600000` ms), các lần khác trả `""`.

### 1.3 `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
- **Dòng 2903–2919:** Cập nhật mục `46o. [KMNH]` theo thay đổi mới (menu `Thiết lập`, không bấm 446, ngưỡng cố định 70/70).

## 2. Tuân thủ quy tắc
- **Lua 5.0.1:** Không dùng `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, backslash trong chuỗi, biến `L[`; dùng `table.getn`, `string.find`, `string.sub`, `string.len`.
- **C# .NET 4.0:** Không dùng `?.`, `$""`, `nameof`.
- Không sửa `lua/gauto_adapter.lua` hay các file khác ngoài 3 file được chỉ định + file báo cáo; không chạy lệnh terminal.

## 3. Lưu ý cho bước kiểm thử / review
1. Trong `KL3DUI.KMNHStep`, điều kiện log `KMNH_BUFF|...` yêu cầu `buffs ~= nil and table.getn(buffs) > 0` (sau khi đã qua ngưỡng khí `< 70%`, máu `> 70%` và kiểm có kỹ năng 447) để tránh trường hợp nhân vật không phải Tinh Túc, chưa đủ điều kiện hoặc chưa có buff nào lại tiêu mất lượt log duy nhất trong phiên trước khi bật Thủy Độn.
2. Ở `SwitchProfile` trong `MainForm.cs` đã gỡ `if KL3DUI then KL3DUI._kmnh = nil end` đúng theo brief; cache thiếu 447 trong Lua tự hết hạn sau 60 s nếu đổi sang nhân vật khác trong cùng cửa sổ game.

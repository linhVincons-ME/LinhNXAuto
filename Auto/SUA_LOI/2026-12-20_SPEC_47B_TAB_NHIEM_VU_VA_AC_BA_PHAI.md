# 47b: Sắp xếp tab Nhiệm vụ + ô chọn phái Ác Bá + boss Kỳ Cuộc (20/12/2026)

Yêu cầu Sandy:
- 20:05 (ảnh tab Nhiệm vụ):
  1. "Bắt thú (thử)" màu vàng.
  2. Số vòng SM mặc định = tối đa 1 ngày, vẫn sửa tay được.
  3. "Cầu Phúc (demo)" bỏ chữ demo, chuyển màu vàng.
  4. Xếp lại: mục TRẮNG (chạy thật) trên cùng, rồi mục (demo), cuối cùng mục VÀNG. Ô phụ đi cùng mục chính. Đặt lịch / Auto PK giữ trên đầu.
- 20:07:
  - Boss Kỳ Cuộc = "Viễn Cổ Kỳ Hồn".
  - Ác Bá thêm ô chọn phái.

## 1. Đã làm tay (Claude)
- `mod_ky_cuoc.lua`: `BOSS_KEYS = { "viễn cổ kỳ hồn", "kỳ hồn", <dự phòng cũ> }`. Chuỗi này không có trong iAuto/GAuto/REA (đã grep), lấy theo Sandy.

## 2. "Màu vàng" là gì
- `Off(control, _toolTip, lý do)` (MainForm ~1506): chữ `PendingTextColor` (195,135,0), `AutoCheck=false`, `Checked=false`, tooltip ghi lý do.
- Mục vàng = chưa mở / không chạy.

## 3. Số vòng SM tối đa/ngày
- Server TLBB gốc: "Nhiệm vụ sư môn 1 ngày chỉ có thể làm 60 lần" (SPEC SM02 mục 3; `mod_su_mon.lua` CheckRefusal bắt "60 lần").
- iAuto: không có số tối đa, chỉ có ô dừng sau N vòng (`Class226.Int32_27`).
- GAuto: không có.
- → `_numSMSoVong`: `Maximum = 100` (phòng Kiếm Long cho nhiều hơn), **`Value = 60`**, vẫn sửa tay được. 0 vẫn = chạy tới khi game báo hết lượt.
- Tooltip: "Mặc định 60 = tối đa 1 ngày (server). 0 = tới khi game báo hết lượt."
- Nhân vật đã lưu giá trị cũ (0) giữ nguyên giá trị đã lưu.

## 4. Bố cục mới `BuildTabNhiemVu` (MainForm.cs ~1074-1126)
Giữ nguyên:
- tên mọi field, nên khoá .ini `ui.<tên field>` không đổi (ini hiện tại `ini.version=2` lưu theo tên);
- mọi tooltip, mọi `Off(...)` trong `locked`;
- nút [+] Kỹ năng sống gắn vào hàng có `_cboxTrongTrot` ở (396,2);
- `_pnlKnsDetail` / `_pnlQBDetail` ở (2,55): hàng 1 phải là hàng Khoáng;
- hàng Q Bang hội (`BuildQBangUi`) nằm sau cùng phần TRẮNG như cũ (gọi tại chỗ cũ, cuối hàm).

Thêm helper riêng `AddRowPanel(TabPage tab, ref int y, bool gray, int height)` trả `Panel` (Location (2,y), Size (420,height), cùng màu như `AddQuestRow`, `y += height + 1`). Tạo checkbox bằng `new CheckBox { Text, Location, AutoSize = true }` rồi thêm vào panel. `AddQuestRow` cũ giữ lại (BuildQBangUi còn dùng).

Thứ tự hàng (x là toạ độ trong panel, hàng cao 24, hàng có dòng 2 cao 48). Màu nền xen kẽ trắng/xám theo thứ tự hàng mới.

| # | Hàng | Ô (x) |
|---|---|---|
| 0 | Đặt lịch / Auto PK | giữ nguyên trên đầu (y=6) |
| — | **TRẮNG** | |
| 1 | Khoáng | `_cboxKhoangDuoc` "Khoáng + Dược" 24, `_cboxDungIm` "Đứng im" 140, `_cboxTrongTrot` "Trồng Trọt" 225, nút [+] 396 |
| 2 | Ác Tặc / Ác Bá | `_cboxAcTac` "Ác Tặc" 24, `_cboxAcBa` "Ác Bá" 140, **`_cboAcBaPhai`** ComboBox mới (x 200, y 1, Width 150, DropDownList) |
| 3 | Kỳ Cuộc / Túc Cầu | `_cboxKyCuoc` "Kỳ Cuộc (Thường)" 24, `_cboxKCSieuToc` "Siêu tốc" 150, `_cboxTucCau` "Túc Cầu" 268 |
| 4 | Sư Môn (cao 48) | dòng 1: `_cboxQSM` "Quest Sư Môn" 24. Dòng 2 (y 25-28, như cũ): `lblSMVong` 8, `_numSMSoVong` 32 (Width 42), `lblSMVongUnit` 76, `_cboxSMTuMua` 110, `_cboxSMBatThu` 188, `_cboxSMHuy` 274 |
| 5 | Tàng Bảo Đồ (cao 48) | dòng 1: `_cboxBTD` "Tàng Bảo Đồ" 24. Dòng 2: `lblBTDVong` 24, `_numBTDSoVong` 56, `lblBTDVongUnit` 100, `_cboxBTDMoBanDo` 140 |
| 6 | Q1-Q3 | như cũ: `_cboxQ1` 24, `_cboxQ2` 70, `_cboxQ3` 116, `_cboxQ12Nhan` 172, `_cboxQ12Tra` 268, `_numQ12SoVong` 340, `lblQ12Vong` 383 |
| 7 | Q Bang hội | `BuildQBangUi` (giữ chỗ gọi cuối hàm; đổi để hàng này nằm ngay sau hàng 6: gọi `BuildQBangUi(tab, ref y)` ngay sau hàng 6 thay vì cuối hàm, phần panel chi tiết vẫn (2,55)) |
| — | **DEMO** | |
| 8 | Linh Thú | `_cboxLinhThu` "Linh Thú (demo)" 24 |
| — | **VÀNG** | |
| 9 | | `_cboxNhatTuyet` "Nhặt tuyết" 24, `_cboxTanThu` "Q Tân Thủ" 120, `_cboxLuyenKim` "Luyện Kim" 216, `_cboxTuBaoBon` "Tụ Bảo Bồn" 312 |
| 10 | | `_cboxBachHoaDuyen` "Bách Hoa Duyên" 24, `_cboxTuDuongCon` "Tu Dưỡng Con" 150, `_cboxTangKinhCac` "Tàng Kinh Các" 268 |
| 11 | | `_cboxPHLM` "PHLM" 24, `_cboxCauPhuc` **"Cầu Phúc"** 120, `_cboxCauNguyen` "Cầu Nguyện" 216, `_cboxYTO` "YTO" 312 |
| 12 | | `_cboxDoatBaoRuong` "Đoạt Bảo Rương" 24, `_cboxPMP` "Phiêu Miễu Phong" 150, `_cboxLLTB` "LL Tầm Bảo" 290 |

- Ô ẩn `_cboxTrungAc`, `_cboxXayDung`: vẫn tạo, `Visible=false`, `Checked=false`, đặt vào hàng 9 / 10 (không hiện).
- Thêm vào `locked` (màu vàng):
  - `{ _cboxCauPhuc, "Cầu Phúc: chưa chạy được trên Kiếm Long (đang làm)." }`;
  - `{ _cboxSMBatThu, "Bắt thú Sư Môn: tạm khóa — số map Huyền Vũ Đảo của Kiếm Long là 39, không phải 112 (SM-04); Q bắt thú sẽ tự hủy như iAuto." }`.
  - Bỏ 2 dòng `SetToolTip` cũ của 2 ô này (Off đã gán tooltip), hoặc đặt `SetToolTip` trước vòng `locked`.

## 5. Ô chọn phái Ác Bá `_cboAcBaPhai`
- Field mới `private ComboBox _cboAcBaPhai;` (khai báo cạnh `_cboxAcTac, _cboxAcBa, _cboxLinhThu`). Khoá ini tự sinh `ui.cboAcBaPhai`, theo nhân vật.
- Items, thứ tự như danh sách dịch trạm:
  - "Theo tin hệ thống" (index 0, mặc định);
  - "Tinh Túc", "Tiêu Diêu", "Thiếu Lâm", "Thiên Sơn", "Thiên Long", "Nga Mi", "Võ Đương", "Minh Giáo", "Cái Bang".
- Map tương ứng: 0, 16, 14, 9, 17, 13, 15, 12, 11, 10. Mảng `static readonly int[] AcBaPhaiMap`.
- Mộ Dung / Đường Môn **không đưa vào**: Kiếm Long chưa có phó bản Ác Bá và điểm tìm NPC cho 2 phái này (GAuto ATAB chỉ có map 9..17, phó bản 139..147).
- Tooltip: "Ác Bá đi phái nào: 'Theo tin hệ thống' = nghe tin Giang hồ tà đạo, chưa có tin thì về phái mình. Chọn phái = đi thẳng tới phái đó (dịch trạm) tìm Giang hồ tà đạo."
- Cấu hình (theo `KCSieuToc`): thêm `public int AcBaPhai;` vào lớp cấu hình (cùng chỗ khai báo int khác). Dựng từ UI: `AcBaPhai = AcBaPhaiMap[Math.Max(0, _cboAcBaPhai.SelectedIndex)]`. Dựng từ hồ sơ: cách đọc ComboBox đang dùng cho ô ComboBox khác (VD `_cboTNMinhItem`), tìm hàm `GetI`/`GetIdx` có sẵn.
- Chuỗi Lua dòng ModAcTacAcBa (~5296): thêm `c.AbPhai = {n}` (số map, 0 = theo tin).

## 6. Lua `mod_ac_tac_ac_ba.lua`
- `if C.AbPhai == nil then C.AbPhai = 0 end`.
- `StepAcBaOutside`: `local sect = (tonumber(C.AbPhai) or 0) > 0 and tonumber(C.AbPhai) or (st.abSect or ModAcTacAcBa.MySect())`.
- Log 1 lần khi đổi: "Ác Bá: đi phái chọn trên GUI (map N)".
- Khi `C.AbPhai > 0` vẫn gọi `CheckSysMsg` (chỉ để log), không đổi đích.

## 7. Kiểm tra (review)
- So danh sách field trước/sau: không field nào bị mất / đổi tên. Mọi checkbox vẫn được thêm vào 1 panel trên `tab`.
- `HookSettingEvents` tự lấy ô theo field: `_cboAcBaPhai` có khoá.
- Không chồng ô: kiểm x + độ rộng chữ ước lượng (Tahoma 8.25 ≈ 6 px/ký tự + 18 px ô tích) < x ô kế tiếp.
- Lua 5.0.1 như CLAUDE.md. Không build, không commit.

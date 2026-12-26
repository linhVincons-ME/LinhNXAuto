# Báo cáo SM-13: Q Sư Môn loại 3 (đốt đuốc Minh Giáo)

Thực hiện theo `.ai/briefs/SM13_dot_duoc_minh_giao.md` và `SUA_LOI/2026-12-25_SPEC_SM13_DOT_DUOC_MINH_GIAO.md`. Không chạy lệnh terminal, không sửa `lua/modules/mod_su_mon.lua`, không commit.

## 1. File đã sửa

### `.ai/work/mod_su_mon.lua`
- **Dòng 32:** đổi `ModSuMon.VER` thành `"SM-13 (25/12)"`.
- **Dòng 1704–1815 (hàm `WorkType3`, từ sau kiểm `KL3D_ActionState == 8` tới hết hàm):**
  - Giữ nguyên phần chọn vùng, chọn món, và kiểm `KL3D_ActionState == 8` (dòng 1564–1702).
  - **Dòng 1704–1706 (R2):** đưa đoạn chờ `qs.usedAt` 4000 ms (`return "SM_VP_CHO"`) lên trước phần di chuyển.
  - **Dòng 1708–1730 (mục 1 / R5):** tính `cx, cz`, `dist`, `inRect` (`rect ~= nil and curSc == targetSc and px >= rect[1] and px < rect[3] and py >= rect[2] and py < rect[4]`, dùng số thực không làm tròn) và `inArea` (có `rect` thì `inArea = inRect`; không có `rect` thì `curSc == targetSc and dist <= 5`).
  - **Dòng 1732–1748 (R1 + xóa mốc ngoài vùng):** khi `inRect` thì xóa `qs.vpNgoaiAt` và theo dõi đứng yên bằng `qs.vpX, qs.vpY, qs.vpAt` (đặt lại nếu chưa có, `nowMs < qs.vpAt`, hoặc cách mốc `>= 0.8` ô); khi không `inRect` thì xóa `qs.vpX/vpY/vpAt` (và xóa `qs.vpNgoaiAt` nếu không có `rect` hoặc khác map).
  - **Dòng 1750–1753 (R3 + `standOk`):** nếu `qs.vpStandUsed` và `(qs.useTries or 0) >= 2` thì `qs.vpGan = true`; `standOk = inRect and (not qs.vpGan) and (qs.vpAt ~= nil) and ((nowMs - qs.vpAt) >= 2500)`.
  - **Dòng 1755–1787 (mục 5 di chuyển + chống treo):**
    - Bỏ qua di chuyển hoàn toàn khi `standOk`.
    - `tol`: `inArea` -> 5 (nếu `dist <= 5` không gọi `MoveTo`, dùng món luôn); có `rect` mà chưa `inRect` -> 3 (nếu đúng map và `dist <= 3` thì 1), luôn gọi `MoveTo` dù `dist <= 5`; không có `rect` -> 3 khi chưa tới, 5 khi đã tới.
    - `KET_CUNG` ngoài vùng -> `Stop("KET_CUNG")`; `KET_HAN` ngoài vùng -> `return "SM_VP_DI_KET_HAN"`; trong vùng -> tiếp tục dùng món như cũ.
    - Nếu `MoveTo` trả `ARRIVED` mà vẫn `rect and not inRect`: không dùng món, lưu `qs.vpNgoaiAt` lần đầu (xử lý đồng hồ lùi `nowMs < qs.vpNgoaiAt`), quá 20000 ms liên tục thì `return AbandonOrStop(m, "KHONG_VAO_DUOC_VUNG", ..., nowMs)`, ngược lại `return "SM_VP_CHUA_VAO_VUNG"`.
  - **Dòng 1789–1791:** giữ nguyên giới hạn `qs.useTries >= 4` -> `AbandonOrStop(m, "DUNG_VP_HUT", ...)`.
  - **Dòng 1792–1796 (R4):** khi `standOk and dist > 5 and not qs.vpStandLogged`, log 1 lần mỗi Q: map, vùng (`areaIdx` và tọa độ `rect`), vị trí đứng, điểm Q, khoảng cách.
  - **Dòng 1797–1815 (R6):** đọc `actState` (`KL3D_ActionState` qua `pcall`, không có thì `-1`) và `cuoi` (`0`/`1`) ngay trước `ui.ActivateBagItem(act, slot)`; đánh dấu `qs.vpStandUsed = true` khi bấm dưới `standOk`; giữ nguyên phần đầu dòng log `"dùng vật phẩm loại 3 ..."` và nối cuối `pos=(%.1f,%.1f) d=%.1f act=%d cuoi=%d`.
  - **SM-13b (điểm Q ngoài mọi vùng):** khi `aim` không nằm trong vùng nào mà phải đoán vùng gần nhất (`bestD`), đặt `rectDoan = true` (vẫn giữ `rect`/`areaIdx` để chọn món) và dùng `vung = nil` cho mọi bước kiểm vùng (`inRect`, `inArea`, `tol`, `needMove`, `vpNgoaiAt`, log R4) để chạy theo khoảng cách `<= 5` ô như phái không có vùng.

### `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
- Thêm mục `## SM-13 (25/12): Q Sư Môn loại 3 (đốt đuốc Minh Giáo)` ở cuối file (dòng 3316–3325), ghi rõ "Chưa thử trong game".

## 2. Kiểm tra ràng buộc
- Tuân thủ Lua 5.0.1: không dùng `#`, toán tử `%`, `string.match/gmatch`, `...`, `s:method()`, biến `L[`, dấu gạch chéo ngược trong chuỗi.
- Giữ nguyên các hàm khác trong `.ai/work/mod_su_mon.lua` và giữ nguyên kiểu xuống dòng của file.
- Chưa chạy kiểm biên dịch/giả lập do brief cấm chạy lệnh terminal.

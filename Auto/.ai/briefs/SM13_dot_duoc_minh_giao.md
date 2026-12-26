# Brief SM-13: Q Sư Môn loại 3 (đốt đuốc Minh Giáo)

Đọc trước: `CLAUDE.md`, `SUA_LOI/2026-12-25_SPEC_SM13_DOT_DUOC_MINH_GIAO.md`.
Đây là công cụ hỗ trợ cho game MMORPG của chính chủ dự án.

## File được sửa
- `.ai/work/mod_su_mon.lua` (BẢN SAO làm việc). **KHÔNG sửa `lua/modules/mod_su_mon.lua`**: Auto đang chạy và nạp nóng file đó vào game. Claude sẽ chép vào sau khi review.
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: thêm 1 mục SM-13 ở cuối, theo kiểu các mục gần nhất. Ghi "chưa thử trong game".
- Tạo `.ai/briefs/SM13_bao_cao.md`: đã sửa gì, dòng nào; có gì vướng thì ghi mục "CÂU HỎI CHO CLAUDE", không tự sửa ngoài brief.

Không chạy lệnh terminal, chỉ đọc/tìm/sửa file. Không commit.

## Việc cần làm (chỉ hàm WorkType3, từ đoạn "Nếu đang vận công" tới hết hàm)
Giữ nguyên phần chọn vùng, chọn món, và kiểm `KL3D_ActionState == 8`.

1. `inRect` = có `rect` và đúng map `targetSc` và `rect[1] <= px < rect[3]` và `rect[2] <= py < rect[4]` (px, py là số thực, không làm tròn).
   `inArea`: có `rect` thì `inArea = inRect`; không có `rect` (có `aim`) thì `inArea` = đúng map và cách điểm <= 5 ô như cũ.
2. R2: đưa đoạn chờ `qs.usedAt` 4000 ms (`return "SM_VP_CHO"`) lên TRƯỚC phần di chuyển.
3. R1: khi `inRect`, theo dõi đứng yên bằng `qs.vpX, qs.vpY, qs.vpAt`: chưa có mốc, hoặc cách mốc >= 0.8 ô, hoặc `nowMs < qs.vpAt` thì đặt lại mốc = vị trí và giờ hiện tại. Không `inRect` thì xóa mốc. `standOk` = `inRect` và mốc đã >= 2500 ms và không `qs.vpGan`.
4. R3: nếu `standOk` đã được dùng để bấm món mà `qs.useTries` >= 2 (Q chưa xong) thì `qs.vpGan = true`: từ đó bỏ R1 cho Q này, đi gần điểm hơn theo cách thường. Giới hạn 4 lần rồi `DUNG_VP_HUT` giữ nguyên.
5. Di chuyển: bỏ qua hoàn toàn khi `standOk`. Còn lại:
   - khi `inArea`: dung sai 5 như cũ (đủ gần thì dùng món luôn, không cần chờ 2,5 giây);
   - khi có `rect` mà CHƯA `inRect`: phải gọi `MoveTo` dù cách điểm <= 5 ô, dung sai 3, nếu khoảng cách đã <= 3 mà vẫn ngoài vùng thì dung sai 1. `MoveTo` trả `ARRIVED` mà vẫn ngoài vùng thì KHÔNG dùng món: `return "SM_VP_CHUA_VAO_VUNG"`.
   - không có `rect`: như cũ (3 khi chưa tới, 5 khi đã tới).
   - `KET_CUNG` ngoài vùng: `Stop("KET_CUNG")` như cũ; `KET_HAN` ngoài vùng: `return "SM_VP_DI_KET_HAN"` như cũ; `KET_CUNG`/`KET_HAN` trong vùng: dùng món như cũ.
   - Không được để treo vô hạn ở `SM_VP_CHUA_VAO_VUNG`: lưu `qs.vpNgoaiAt` lần đầu, quá 20000 ms liên tục thì `return AbandonOrStop(m, "KHONG_VAO_DUOC_VUNG", <chữ log>, nowMs)`; vào được vùng thì xóa mốc; xử lý đồng hồ lùi.
6. R4: khi `standOk` được dùng thay cho việc đi tới điểm (cách điểm > 5 ô), log 1 lần cho mỗi Q: map, vùng, vị trí đứng, điểm Q, khoảng cách.
7. R6: dòng log "dùng vật phẩm loại 3" thêm vào CUỐI: vị trí đứng (1 số lẻ), khoảng cách tới điểm, `act=` (KL3D_ActionState qua pcall, không có thì -1), `cuoi=` (0/1, đọc ngay trước khi bấm). Giữ nguyên phần đầu dòng.
8. `ModSuMon.VER = "SM-13 (25/12)"`.

## Ràng buộc
Lua 5.0.1: không `#`, toán tử `%`, `string.match/gmatch`, `...`, `s:method()`; chuỗi không chứa dấu gạch chéo ngược. `string.format` dùng được. Giữ kiểu xuống dòng của file. Không đổi hàm khác.

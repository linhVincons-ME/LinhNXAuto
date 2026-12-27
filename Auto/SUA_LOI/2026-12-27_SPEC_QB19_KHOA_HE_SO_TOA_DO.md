# SPEC QB-19: không đổi sai hệ số toạ độ khi kẹt trong phó bản (27/12/2026)

Chỉ sửa `lua/gauto_adapter.lua` và `lua/modules/mod_q_bang.lua`. Lua 5.0.1 (xem CLAUDE.md mục 4).

## Lỗi
27/12 16:33:46 đo từ Core ra hệ số 5 (đúng). 16:34:26-35 kẹt 3 lần ở (46,44) khi đi tới (53,50). Nhánh QB-10 trong `MoveTo` thấy 46/53 ~ 44/50 ~ 0,88 nên đổi 5,00 -> 4,41, trong khi vị trí đọc đang đúng. Nhân vật lạc tới 16:39:04.
Điểm (53,50) là điểm tuần tra (48,48) bị `AwayFromDoor` đẩy ra khỏi cửa (45,47).

## A + B. Đối chiếu vị trí với Core (`gauto_adapter.lua`)
Thêm một hàm dùng chung `GAutoAdapter.SoViTriCore(p)`:
1. Đọc `KL3D_SelfPos` (pcall, chuỗi "x|y" như `ReadCoreSelfPos` trong `kl3d_ui_helpers.lua`). Không có hàm, lỗi, sai dạng, hay cả hai bằng 0: trả `"KHONG_DOC"`.
2. Khoảng cách giữa (p.X, p.Y) và vị trí Core <= 1,5 ô: trả `"KHOP"`.
3. Còn lại là lệch thật: lấy vị trí thô = `Player:GetPos()` / `KL3DUI.COORD_SCALE` (chưa chia hệ số map), tính `fx = thoX / coreX`, `fy = thoY / coreY`.
   - Trục có toạ độ Core < 5 thì không dùng để tính. Không còn trục nào: `"KHONG_RO"`.
   - Hai trục lệch nhau quá 10%: `"KHONG_RO"`.
   - Lấy trung bình; gần 1 / 1,66 / 2,5 / 5 / 8 trong 5% thì lấy đúng số đó.
   - Kết quả < 0,95, hoặc khác hệ số hiện tại chưa tới 2%: `"KHONG_RO"`.
   - Ngược lại: trả `"LECH", heSoMoi`.

Dùng kết quả ở cả 3 chỗ trong `MoveTo` (bỏ hệ số sau 2 KET_HAN ~1015; QB-10 mở khoá ~1072; tự học ~1112):

| Kết quả | Làm gì |
|---|---|
| KHOP | Giữ nguyên hệ số và khoá, coi đích là không tới được; chạy tiếp các cách đi vòng / KET_HAN / KET_CUNG như cũ |
| LECH | Đặt hệ số mới lấy từ Core (`SetSceneScale`), trước đó đang khoá thì khoá lại, `ResetStuck`, trả `true, "HOC_TOA_DO"` |
| KHONG_RO | Giữ nguyên hệ số, chạy tiếp như KHOP |
| KHONG_DOC | Đúng cách cũ, không đổi một điều kiện nào |

- Chỉ đối chiếu khi `stuck` và `mv.stuckCount >= 2`, hoặc tại chỗ KET_HAN; không gọi Core mỗi tick.
- `KL3DUI.UsingCorePos(scene)` đúng (map cố định, map Q3): hai nhánh học vẫn bị bỏ qua như cũ.
- Log một lần cho mỗi đích: `QB-19 giu he so map 93 = 5.00: vi tri khop Core (46.0,44.0), dich (53,50) khong toi duoc`. Khi đổi: `QB-19 he so map 435 lay tu Core: 1.00 -> 1.66 (tho .. / Core ..)`.

## C. Điểm tuần tra bị đẩy ra khỏi cửa (`mod_q_bang.lua`, nhánh tuần tra 2 bên, chỉ Khuếch Trương)
1. Sau `AwayFromDoor(P, tx, ty, 8)`, nếu điểm bị dời (> 0,01 ô) thì ngưỡng bỏ điểm là kẹt 2 lần, không phải 6. Điểm không bị dời giữ 6 lần / 45 giây như cũ.
2. Ngưỡng 2 lần chỉ tính khi `GAutoAdapter._mv.destKey` đúng là đích này (cùng scene, lệch mỗi trục <= 1 ô). Số lần kẹt còn lại từ đích khác (đuổi quái, tới đệ tử) không được tính.
3. Đếm số điểm Khuếch Trương bỏ liên tiếp mà chưa tới được điểm nào (`P.boLienTiep`); tới được một điểm (vào trong `rad`) thì về 0. Bỏ liên tiếp đủ 2 vòng (2 x số điểm): ngừng tuần tra, đánh quanh chỗ vào, giống nhánh một điểm sẵn có (`P.cfg = nil`, `P.cfgDisabled = true`), ghi 1 dòng log. Không được lặp vô hạn.
4. `P.boLienTiep` đặt lại khi nạp cấu hình điểm mới. Các chữ khác Khuếch Trương không đổi hành vi.

## Kiểm
Ca 27/12 giữ hệ số 5 và khoá; map 435 ngày 20/12 đọc (43,286), thật (26,172) học ra 1,66; hệ số khoá sai thì sửa được; Core không đọc được thì y như cũ; đang đứng gần gốc map; mọi điểm không tới được; chạy lại giả lập Q3-01.

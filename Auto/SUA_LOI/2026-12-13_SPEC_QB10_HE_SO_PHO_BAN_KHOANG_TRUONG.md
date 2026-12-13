# 2026-12-13 SPEC QB-10: Phó bản Khoáng trường đoán sai hệ số toạ độ → chạy vòng, không đánh

> Claude chỉ phân tích, **agy viết code**. Changelog mục mới **45f (QB-10)**. Tuân thủ Lua 5.0.1 (không `#`, không toán tử `%`,
> không `gmatch`/`match`, không `...`, không `s:method()`, không tên `L[`, chuỗi không chứa dấu `\`).
> KK-02 (Khai khoáng tự vệ) và CLEAN-01 **không liên quan** tới lỗi này.
> File được sửa: `lua/modules/mod_q_bang.lua`, `lua/kl3d_ui_helpers.lua`, `lua/gauto_adapter.lua` (+ `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, `KL3DUI.Version`).

## 1. Hiện tượng
Nhân vật ZzHàNhizZ (13/12, PID 8088) nhận Q bang **Công Trình 600004**: "Trong hầm mỏ giết chết 12 tên cướp nổi loạn".
Vào phó bản **Khoáng trường** (scene 38, 64x64), Auto chạy qua lại giữa 2 điểm (34,24) ↔ (30,27) suốt nhiều phút, không chọn mục tiêu,
không đánh quái. Nhân vật bị quái (Đảo Loạn Tiểu Tặc) đánh, uống thuốc liên tục.

## 2. Bằng chứng (`bin/logs/Auto_2026-12-13.log`, trích ở `D:\DevV2\LogFolder\hanhi_khoangtruong_log.txt`)
```
10:45:09 [ZzHàNhizZ] Map 38: GetPos cu (85.0,75.0) / Core (17.0,15.0)
10:45:09 [ZzHàNhizZ] Q bang: scene 38 => phó bản, tên đang hiện / tên theo ID: Khoáng trường / Nhất phẩm đường
10:45:09 [ZzHàNhizZ] Q bang: phó bản - đoán hệ số toạ độ 1.66 theo kích thước map
10:45:09 [ZzHàNhizZ] Q bang: phó bản - tên map / kích thước / hệ số: Khoáng trường / 64x64 / 1.66
10:45:09 [ZzHàNhizZ] Q bang: vào phó bản scene 38 tại (51,45), quái dò thấy=3 - Đảo Loạn Tiểu Tặc
10:45:09 [ZzHàNhizZ] Q bang: phó bản - bắt đầu từ điểm gần nhất (34,24)
10:45:19 [ZzHàNhizZ] Ket tai (102,72) map 38 -> dich (34,24), lan 1 act=0 cuoi=0
10:45:24 [ZzHàNhizZ] Khong hoc he so map 38: da khoa (pho ban)
...       (lan 2..6, thử AutoRunToTarget (34,24) / (62,62) / (62,62,38) / (34,62) / (62,24))
10:45:54 [ZzHàNhizZ] Q bang: phó bản - bỏ điểm (34,24) không tới được, sang điểm (30,27)
10:46:10 [ZzHàNhizZ] Ket tai (90,81) map 38 -> dich (30,27), lan 1 act=0 cuoi=0
10:46:40 [ZzHàNhizZ] Q bang: phó bản - bỏ điểm (30,27) không tới được, sang điểm (34,24)
...       lặp mãi tới 10:50+, không có dòng TRAIN / chọn mục tiêu nào
```
Chứng minh hệ số đúng là **5**, không phải 1.66:
- Core (17,15) × 5 = GetPos cũ (85,75) → hệ số thật của map = 5.
- Vị trí đọc / điểm đích: 102/34 = 72/24 = 90/30 = 81/27 = **3 đúng tuyệt đối** = 5 / 1.66.
- Nghĩa là nhân vật **đã đứng đúng điểm**, nhưng Lua đọc ra toạ độ gấp 3 → cách điểm ~84 ô > bán kính 15 → không bao giờ "tới nơi".
- Toạ độ lúc vào (51,45) = Core (17,15) × 3, cùng lỗi.

## 3. Nguyên nhân
1. `lua/modules/mod_q_bang.lua:1803-1819` (`InstanceFight`): lấy `rx = Player:GetPos()/1.6`; nếu `rx > w` thì duyệt `{1.66, 5, 8}`
   và chọn **hệ số nhỏ nhất** làm `rx/f <= w`. Ở đây 85 > 64, mà 85/1.66 = 51 ≤ 64 → chọn 1.66, dù 5 mới đúng.
   Luật "nhỏ nhất vừa khung map" không đủ thông tin để phân biệt.
2. `mod_q_bang.lua:1820-1822`: `U().LockSceneScale(scene)` khoá luôn giá trị sai.
3. `lua/gauto_adapter.lua:924-955` (MoveTo khi kẹt): khối tự học hệ số lẽ ra tính được `f = 1.66 × 3 = 5`, nhưng bị chặn bởi
   `KL3DUI.IsSceneScaleLocked` → chỉ log "Khong hoc he so map 38: da khoa (pho ban)".
4. `lua/kl3d_ui_helpers.lua:409`: `KL3DUI.SCALE_BY_NAME` có "công địa", "công trường", "gongdi", "tiền trang" nhưng **thiếu "khoáng trường"**.
5. `kl3d_ui_helpers.lua:518-536` (`IsFixedSceneForCorePos`): trả `false` khi scene bị khoá và khi tên map ≠ tên theo ID
   (scene 38 theo ID = "Nhất phẩm đường") → `KL3DUI.GetPos()` (:566) không dùng toạ độ Core (vốn đúng 17,15) mà dùng `ReadOldPos` chia 1.66.
6. Hệ quả ở `mod_q_bang.lua:2100` (`Dist(px,py,tx,ty) <= rad` luôn sai) → nhánh :2127-2150 bỏ điểm sau 45 s / `stuckCount >= 6`;
   `Fight` (:1098) thấy `inside = false` nên `FightStep` không ra `TRAIN`, không gọi `FindNearestMob` / `Player:TalkToNpc`.

## 4. Sửa đề xuất

### 4.1 (chính, qua Core DLL) Đoán hệ số phó bản theo toạ độ Core
Trong `InstanceFight` (`mod_q_bang.lua`, khối :1803-1819), **trước** luật cũ:
- Đọc toạ độ Core: `KL3D_SelfPos()` (chuỗi `"x|y"`, như `ReadCoreSelfPos` trong `kl3d_ui_helpers.lua`) → `cx, cy`. Gọi trong `pcall`,
  kiểm tra `type(KL3D_SelfPos) == "function"`.
- Nếu `cx > 0` và `cy > 0` và `rx > 0`, `ry > 0` (rx, ry = `Player:GetPos()/1.6` như hiện tại):
  - `fx = rx / cx`, `fy = ry / cy`.
  - Chọn trong `{ 1, 1.66, 5, 8 }` hệ số `f` gần `fx` nhất (cũng gần `fy`).
  - Chấp nhận khi **cả hai** `math.abs(fx - f) <= 0.1 * f` và `math.abs(fy - f) <= 0.1 * f`.
  - Chấp nhận thì `U().SetSceneScale(scene, f)` (f = 1 thì không cần đặt), `scalePicked = true`, log:
    `"QB-10 he so tu Core: rx/cx=<fx> ry/cy=<fy> -> <f>"` (2 chữ số thập phân).
- Không có Core hoặc không khớp 10%: giữ nguyên luật cũ (1.66 / 5 / 8 nhỏ nhất vừa map), nhưng log cảnh báo
  `"QB-10 doan he so khong co Core, co the sai"` (kèm fx, fy nếu có).
- Sau đó `LockSceneScale(scene)` như cũ.
- Lưu ý: khối này chạy cả khi `U().SceneScale(scene) ~= 1` từ SCALE_BY_NAME? **Không**, giữ điều kiện hiện có: chỉ đoán khi scene chưa có hệ số
  (để Công địa / Công trường / Tiền trang theo tên vẫn y nguyên).

### 4.2 Thêm "khoáng trường" = 5 vào `KL3DUI.SCALE_BY_NAME`
`lua/kl3d_ui_helpers.lua:409`: thêm `{ k = "khoáng trường", f = 5 }`, **cùng cách viết** với các mục đang có (chuỗi tiếng Việt UTF-8 thường,
so qua `GL(ToGame(e.k))`). Lưu ý dòng có dạng `KL3DUI.SCALE_BY_NAME = KL3DUI.SCALE_BY_NAME or {...}`: khi nạp lại Lua nóng, bảng cũ vẫn giữ
→ thêm đoạn chèn bổ sung nếu bảng chưa có khoá "khoáng trường" (duyệt bảng, không có thì `table.insert`).

### 4.3 Lưới an toàn trong `GAutoAdapter.MoveTo` (`gauto_adapter.lua:924-955`)
Khi scene **đã khoá** và kẹt **≥ 3 lần liên tiếp** cùng một đích mà tỉ lệ ổn định:
- `k = (p.X/nx + p.Y/ny) / 2`, yêu cầu `math.abs(p.X/nx - k) <= 0.05` và `math.abs(p.Y/ny - k) <= 0.05`, và `k < 0.9` hoặc `k > 1.1`
  (lưu k của lần kẹt trước; 3 lần liền cùng k ±0.05 mới tính).
- Thì mở khoá và học lại **1 lần cho mỗi scene** (`GAutoAdapter._qb10Relearned[scene] = true`):
  `fNew = SceneScale(scene) * k`, `ClearSceneScaleLearned(scene)` → `SetSceneScale(scene, fNew)` → `LockSceneScale(scene)`,
  `ResetStuck()`, log `"QB-10 mo khoa hoc lai he so map <X>: <cu> -> <moi> (ti le <k>)"`, trả `true, "HOC_TOA_DO"`.
- Lần thứ 2 trong cùng scene vẫn giữ hành vi cũ ("Khong hoc he so ... da khoa"). Xoá cờ `_qb10Relearned[scene]` khi đổi scene / ra phó bản
  (hoặc khi `InstanceFight` tạo `st.pb` mới).

## 5. Cách test
1. Nhận Q Công Trình "giết 12 tên cướp nổi loạn", vào phó bản Khoáng trường.
2. Log phải có `QB-10 he so tu Core: rx/cx=5.0x ry/cy=5.0x -> 5` (hoặc hệ số theo tên = 5) và `Khoáng trường / 64x64 / 5`.
3. Vị trí in ra lúc vào gần Core (≈17,15), sau đó gần (34,24) / (30,27); có dòng `DANH_TRAIN_<tên quái>` / chọn mục tiêu, nhân vật đánh quái.
4. **Không** còn `bỏ điểm … không tới được` lặp lại; Q đủ 12 tên rồi game đưa ra.
5. Thử lưới an toàn 4.3: tạm ép `SetSceneScale(38, 1.66)` + khoá → sau 3 lần kẹt có log `QB-10 mo khoa hoc lai he so map 38: 1.66 -> 5.00 (ti le 3.0x)`.
6. Hồi quy: Công địa / Công trường (5), Tiền trang (2.5), thành bang (1.66), Thị tập và các phó bản Q bang khác giữ hệ số như trước;
   Khai khoáng / Tuần tra không đổi.

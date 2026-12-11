# Rà soát code KiemLongAuto (bản trên máy E:, các mục 42j → 43z, 10/12/2026)

Người rà: Claude (chỉ phân tích). Người sửa: agy.
Nguồn: `E:\TLBB\KiemLong\Auto_free_mk_123456\Auto` (file sửa lúc 10/12). Log: `bin\logs\Auto_2026-12-10.log`. Cấu hình: `bin\KL3DAuto.ini`.
Lưu ý: không thấy thư mục worktree `Auto_free_mk_123456_v2` trong các thư mục Claude được phép đọc, nên rà bản E: (changelog ghi đã đồng bộ 2 bên).

## Kiểm tra tự động

- Biên dịch cú pháp tất cả `lua/*.lua` và `lua/modules/*.lua` bằng `luac -p`: **0 lỗi**.
- Quét luật Lua 5.0.1 (`#`, `%`, `gmatch/match`, `...`, `s:method()`, `L[`, `\\` trong chuỗi): **0 vi phạm**.
- Mọi hàm `KL3D_*` Lua gọi đều đã đăng ký trong `dllmain.cpp` (dòng 1307–1324).
- Biến toàn cục chưa định nghĩa: chỉ còn API của game/Core, không thấy tên gõ sai.
- Chưa build C# / C++ (máy cloud không có MSVC). agy nên chạy `Build_Auto.bat` sau khi sửa.

## Lỗi cần sửa

### L1. (Cao) Thương nhân không chạy lộ trình Lĩnh phiếu → … → Trả phiếu: do ô "Chỉ chạy"
- `bin\KL3DAuto.ini` dòng 102 và 303: `ui.cboxTNRunOnly=1` ở cả 2 nhân vật. Dòng 293: ZzTiểuLinhzZ `cboxTNTuNhanPhieu=0`.
- `lua/modules/mod_thuong_nhan.lua`: dòng 905 bỏ qua bước Ngân phiếu, dòng 935 bỏ qua bước mua ở thành mình, dòng 944–955 tới nơi là đổi chiều, không mở shop, không trả phiếu.
- Người dùng: bỏ tích "Chỉ chạy", tích "Tự nhận phiếu".
- Sửa code (để không nhầm lần sau):
  1. `mod_thuong_nhan.lua`, trong `ModThuongNhan.Step` ngay sau dòng 901 (`local home, friend = ...`): nếu `cfg.RunOnly` thì `if Every("warnRunOnly", nowMs, 60000) then Log("Thương nhân: đang tích \"Chỉ chạy\" => KHÔNG lĩnh phiếu, KHÔNG mua bán, KHÔNG trả phiếu.") end`. Nâng `TN_VER` (dòng 43) lên `TN-19`.
  2. `MainForm.cs`, nút ĐI (dòng 852–861) và VỀ (dòng 873–882): nếu `_cboxTNRunOnly.Checked` thì `LogT(...)` cảnh báo tương tự. Cần build lại GUI.

### L2. (Cao) Khai khoáng/Hái dược đứng kẹt 1 giờ ở một chỗ, không bỏ bọc
- Log: ZzTiểuLinhzZ đứng ở (105,268) map 18, đích (42,266), từ 22:16:50 tới 23:15:59, **771 lần "Ket tai"**, bộ đếm chạy tới 249 rồi lặp lại.
- Nguyên nhân: `lua/modules/mod_ky_nang_song.lua` dòng 568 gọi `GAutoAdapter.MoveTo(...)` rồi bỏ qua kết quả và trả `"DEN_BOC_"` (dòng 569). Bọc không tới được thì không bao giờ `MarkTaken`, nên vòng sau chọn lại đúng bọc đó.
- Sửa:
  - Lấy kết quả: `local okm, mvs = GAutoAdapter.MoveTo(...)`.
  - Nếu `mvs == "DI_VONG"` hoặc `mvs == "STUCK"` thì tăng bộ đếm cho bọc đó, ví dụ `G.stuck[TakenKey(target)]`. Hoặc dùng thẳng `GAutoAdapter._mv.stuckCount` khi `_mv.destKey` khớp đích.
  - Khi bộ đếm `>= 6` (khoảng 30 s), hoặc đứng cùng 1 bọc quá 60 s, thì `MarkTaken(target, nowMs)`, `G.cur = nil`, `Claim(nil)` nếu có `opts.claim`, ghi log "bỏ bọc không tới được", rồi trả `"BO_BOC_KET"`.
  - Làm tương tự cho nhánh Trồng trọt ở dòng 573–574 và dòng 1259–1262 (Người Rơm).

### L3. (Cao) Q bang phó bản Khuếch Trương kẹt 14 phút vì điểm tuần tra không tới được
- Log 22:12:21 → 22:26:13: scene 58 (Trường võ / Huyệt mộ), đích (48,48), kẹt 181 lần ở (42,15) rồi (57,26). Chỉ dừng nhờ chốt `QUA_15_PHUT_CUNG_1_Q` (`mod_q_bang.lua` dòng 2017), làm mất trọn 1 Q.
- Nguyên nhân 1: `mod_q_bang.lua` dòng 1606, `PB_POINT.KhuyechTruong` là 5 điểm của Tháp Lâm, nhưng được áp cho mọi phó bản của Q Khuếch Trương, kể cả scene 58.
- Nguyên nhân 2: vòng "2 bên" (dòng 1769–1801) chỉ chuyển điểm khi đã đứng trong bán kính điểm (`Dist <= rad`). `PB_MAX_MS` chỉ tính khi đã tới nơi, nên điểm không tới được thì kẹt mãi.
- Sửa:
  - Trong nhánh `else` ở dòng 1798 (chưa tới điểm), thêm bộ đếm thời gian đi tới điểm, ví dụ `P.goSince`. Quá 45 s, hoặc `GAutoAdapter._mv.stuckCount >= 6`, thì bỏ điểm đó: `P.pi = P.pi + 1` (vòng lại 1 khi vượt `n`), ghi log "bỏ điểm (x,y) không tới được".
  - Đặt lại `P.goSince = nil` khi đã tới điểm, hoặc khi đổi điểm.
  - Chỉ dùng `PB_POINT.KhuyechTruong` khi scene là Tháp Lâm (48/53). Với scene khác, bỏ cấu hình điểm cố định (đánh quanh vị trí vào `P.x, P.y` với `rad=30`), hoặc khai báo bảng điểm riêng cho scene 58 khi Sandy cho tọa độ.

### L4. (Trung bình) `GAutoAdapter.MoveTo` cùng map đi vòng vô hạn, không báo cho module
- `lua/gauto_adapter.lua` dòng 567–616: mỗi lần kẹt trả `true, "DI_VONG"`, còn `stuckCount` tăng mãi không có trần. Đây là gốc chung của L2 và L3. Memory dự án ghi Sandy muốn "kẹt thì dừng chứ không đi lung tung".
- Sửa: khi `mv.stuckCount >= GAutoAdapter.Config.MaxStuck` (thêm cấu hình, mặc định 12, tức khoảng 1 phút) thì ghi log 1 lần và trả `false, "KET_HAN"`. Giữ nguyên hành vi cũ khi `MaxStuck <= 0`.
  - Kiểm các nơi gọi `MoveTo` có so `mv ~= "ARRIVED"`: chúng sẽ coi `KET_HAN` là chưa tới, vẫn an toàn.
  - Module nào muốn bỏ đích thì bắt `KET_HAN`: Khai khoáng (L2), phó bản (L3), Thương nhân `GoNpc` (dòng 805).

### L5. (Thấp) Log Q bang bị lỗi font ("thÃÕnh ẢỔÃễch")
- `mod_q_bang.lua` dòng 613 để chữ UTF-8 `"thành đích="`, `", dòng: "` và `GAutoAdapter.CITY_NAME[...]` trong tham số `raw`. Tham số này không được đổi sang mã game (hàm `Log` ở dòng 39–44 chỉ đổi `msg`).
- Sửa: đưa các chữ UTF-8 và tên thành vào `msg`. Chỉ để `c.name` và `pick.text`, vốn đã là chữ của game, trong `raw`. Ví dụ: tách thành 2 lời gọi `Log`, hoặc nối `KL3DUI.ToGame(phần UTF-8) .. c.name ..` rồi gọi thẳng `GAutoAdapter.Log`.

### L6. (Thấp) Phiên bản KL3DUI báo sai
- `lua/kl3d_ui_helpers.lua` dòng 12: `KL3DUI.Version = "QB-5 / khong chay map linh tinh (05/12)"`. Log lúc 22:10:35 vẫn in bản 05/12 dù file đã sửa nhiều lần, nên không biết game đang chạy bản nào.
- Sửa: cập nhật chuỗi theo mục changelog mới nhất, và nâng mỗi lần sửa file này.

### L7. (Thấp) `KL3D_BagItemParam` phụ thuộc vào phần dò của bán gói tin
- `dllmain.cpp` dòng 798–816: chỉ chạy khi `g_sellInit == 1`. Nếu mẫu byte của `CGShopSell` lệch sau khi game cập nhật, thì hàm đọc tiền ngân phiếu cũng trả `OFF`. Khi đó Thương nhân không biết lúc nào đủ tiền để trả phiếu, dù hàm đọc tiền không cần gói bán.
- Sửa (tùy chọn): tách phần dò `g_sellPoolPtr` và vtable item thành `PoolInit()` riêng; `BagItemParam` chỉ cần `PoolInit() == 1`.

## Không thấy lỗi
- Luồng Thương nhân khi tắt "Chỉ chạy" (dòng 903–1092): Lĩnh phiếu → mua ở thành mình → sang thành bạn bán/mua → về bán → đủ tiền thì Trả phiếu. Thứ tự đúng.
- Thương nhân và Q bang không chạy chồng nhau: `kl3d_auto_main.lua` dòng 34–47 ưu tiên Q bang, `elseif` mới tới Thương nhân.
- `KL3D_BagItemParam` / `KL3D_ShopSell` đều bọc `__try`, kiểm tham số 0..254.

## Sau khi agy sửa
- Ghi từng mục vào `THAY_DOI_VA_SUA_LOI.md` (mục 44a trở đi).
- Gửi Claude review diff.
- Thử trong game: Khai khoáng ở map 18 gần (105,268); Q Khuếch Trương ở scene 58; Thương nhân đã bỏ "Chỉ chạy".

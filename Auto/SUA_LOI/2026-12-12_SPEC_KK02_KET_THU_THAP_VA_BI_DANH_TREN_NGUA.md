# Đặc tả cho agy: KK-02, đào khoáng kẹt khi đang thu thập và khi bị đánh trên ngựa (12/12/2026)

Mục changelog: 45d (KK-02). Chỉ sửa Lua, Auto tự nạp lại, không cần build.

## Bối cảnh (log Tiểu Linh, Nhạn Nam map 18, chiều 11/12, máy DevV2)
KK-01 (44n) đã xử lý kẹt dưới vực. Chiều 11/12 còn 2 kiểu kẹt khác chưa có code xử lý:

1. **16:35 tại (104,173), bị đánh khi đang cưỡi.** Máu tụt 91% → 86%. Auto gọi xuống ngựa nhưng game báo "bị ngắt / đang chiến đấu". `AutoRunToTarget` bị bỏ qua 8 phút, tới 16:43:48 mới thoát.
2. **16:58 tại (136,108), kẹt trong trạng thái thu thập.** `KL3D_ActionState()` = 8 suốt 14 phút, vị trí và máu (95%) không đổi, mọi lệnh đi bị bỏ qua. Sau đó tự hết.

## Vì sao code hiện tại không thoát được
- `StepGather` chỉ canh trạng thái 8 khi còn `G.cur` (bỏ bọc sau `GATHER_MAX_MS` = 12 s, trả `BOC_QUA_GIO`). Bỏ bọc xong thì không có gì ngắt trạng thái 8. Tuần tra và `GAutoAdapter.Unstick` tiếp tục gọi `AutoRunToTarget`, mà game bỏ qua khi đang ở trạng thái 8.
- `GAutoAdapter.Ride(true)` cố ý trả `READY` khi `act == 8`, nên lệnh gọi ngựa (một kỹ năng, có thể ngắt thu thập) không bao giờ được bấm lúc này.
- Khai khoáng không có bước tự vệ. Khi quái đánh lúc đang cưỡi, Auto chỉ gọi lệnh đi (bị bỏ qua) và uống thuốc, không đánh lại.

## Sửa: chỉ trong `lua/modules/mod_ky_nang_song.lua`
Không sửa `gauto_adapter.lua` (file đang có thay đổi khác). Không thêm hàm Core: mọi thao tác dùng hàm của chính game đã có (`KL3D_ActionState`, `KL3DUI.ToggleMount`, `KL3DUI.SetAutoTrain` = `AutoHit` của game, `PickAll`). Lý do không dùng Core: chưa dò được hàm "dừng hành động" của `CAI_MySelf`. Nếu bước 1 bên dưới vẫn không ngắt được trạng thái 8, bước sau mới là dò hàm đó trong Core (ghi vào changelog là còn mở).

### 1. Canh "kẹt trạng thái thu thập" (KK-02a)
Thêm hàm cục bộ `GatherStateWatch(nowMs)`, gọi ở đầu `StepKhoangDuoc`, ngay sau đoạn chuyển map (chỉ khi `curScene == map`). Trả `nil` khi không can thiệp, hoặc một chuỗi trạng thái để `StepKhoangDuoc` trả `"KNS_" .. s` ngay.

- Đọc `act = ActionState()`. Nếu `act ~= 8`: xoá `ModKyNangSong._st8` (nếu đang có, ghi log 1 lần `Khai khoang: da thoat trang thai thu thap sau %d giay (buoc %s).`) rồi trả `nil`.
- Nếu `act == 8`: lần đầu thấy thì `_st8 = { since = nowMs, step = 0, stepAt = nowMs }` rồi trả `nil`. Thu bình thường dài tối đa khoảng 9 s.
- Chỉ can thiệp khi `nowMs - since >= 20000` (20 s). Không đụng vào lúc thu bình thường.
- Khi đã quá 20 s, mỗi 5 s làm một bước, theo thứ tự, ghi log mỗi bước:
  1. `step 1`: huỷ bọc đang làm (`MarkTaken(G.cur.n)` nếu có, `G.cur = nil`, `Claim(nil)`), `PickAll()` nếu bảng "Vật phẩm" mở. Log: `Khai khoang: ket trang thai thu thap (act=8) %d giay tai (x,y), thu ngat: nhat do.`
  2. `step 2`: bấm kỹ năng thú cưỡi bằng `KL3DUI.ToggleMount()` (gọi thẳng, không qua `GAutoAdapter.Ride`, vì `Ride(true)` bỏ qua khi act=8). Một kỹ năng mới sẽ ngắt thu thập. Log `... thu ngat: bam ky nang thu cuoi (%s).` kèm kết quả trả về.
  3. `step 3`: `KL3DUI.SetAutoTrain(true)` (bật tự đánh của game). Sau 4 s, ở lượt kế tiếp, `KL3DUI.SetAutoTrain(false)`. Log `... thu ngat: bat tu danh 4 giay.`
  4. Hết 3 bước mà vẫn `act == 8`: log `Khai khoang: KET trang thai thu thap %d giay, chua ngat duoc - cho game tu het, 2 phut thu lai.` (1 lần mỗi 60 s). Đặt `step = 0`, `stepAt = nowMs + 120000` để 2 phút sau làm lại từ bước 1.
- Suốt lúc `act == 8` quá 20 s, trả `"KET_THU_THAP"` để **không** gọi tuần tra, `StepGather`, `Unstick` (tránh dồn hàng trăm lệnh `AutoRunToTarget` bị bỏ qua và tránh `Patrol` đếm `KET_HAN` thành `KET_CUNG` sai).
- Khi thoát được (act ≠ 8): `ModKyNangSong._noRideUntil = nowMs + 8000`, `GAutoAdapter._noRideUntil = nowMs + 8000`, `GAutoAdapter.ResetStuck()`. Nếu bước 2 đã làm cho nhân vật lên ngựa thì để nguyên, `StepGather` tự xuống ngựa khi tới bọc.

### 2. Tự vệ khi bị đánh và không đi được (KK-02b)
Thêm hàm cục bộ `DefendWatch(nowMs)`, gọi ngay sau `GatherStateWatch` (khi watch 1 trả `nil`). Trả `nil` hoặc chuỗi trạng thái.

- Mỗi 1 s lưu mẫu `{ at, hp, x, y }`, với `hp` là phần trăm máu từ `GAutoAdapter.GetPlayerInfo().HPPercent` (giữ khoảng 12 mẫu gần nhất). Không có `GetPlayerInfo` hoặc chết (`KL3DUI.IsDead()`) thì trả `nil`.
- **Bị đánh mà đứng yên**: trong 10 s gần nhất máu giảm ≥ 3 điểm phần trăm, **và** vị trí dịch < 1,5 ô trong 6 s gần nhất, **và** `act ~= 8` (trường hợp 8 đã có watch 1), **và** không có bọc đang làm (`G.cur == nil`) hoặc bọc đang làm chưa vào thanh thu.
- Khi điều kiện đúng (và không ở trong 60 s chờ sau lần tự vệ trước):
  - `_def = { since = nowMs, lastDrop = nowMs }`, log `Khai khoang: bi danh tai (x,y), HP %d%% -> %d%%, dung yen %d giay (cuoi=%d) - bat tu danh de danh tra.`
  - Huỷ bọc đang nhắm (`G.cur = nil`, `Claim(nil)`), đặt `_noRideUntil` (cả `ModKyNangSong` và `GAutoAdapter`) = `nowMs + 20000`.
  - `KL3DUI.SetAutoTrain(true)`.
- Đang tự vệ: trả `"TU_VE"` mỗi lượt (không tuần tra, không thọc bọc). Cập nhật `lastDrop` mỗi khi máu còn giảm. Kết thúc khi **một** trong các điều kiện sau đúng:
  - máu không giảm 8 s liên tục: log `Khai khoang: het bi danh, tat tu danh, dao tiep.`;
  - đã tự vệ 45 s: log `Khai khoang: tu ve 45 giay van bi danh - tat tu danh, thu thoat ket.`, đặt `ModKyNangSong.Patrol.unsticking = true`, `GAutoAdapter._unstick = nil` để vòng sau chạy `Unstick`;
  - nhân vật chết.
  Kết thúc thì `KL3DUI.SetAutoTrain(false)`, `GAutoAdapter.ResetStuck()`, nhặt đồ nếu bảng "Vật phẩm" mở, giữ `_noRideUntil = nowMs + 8000`, và ghi `_defCooldownUntil = nowMs + 60000`.
- Khi người dùng bấm Dừng hoặc tắt Khai khoáng giữa lúc tự vệ: phải tắt tự đánh. Đặt việc này ở chỗ module đang reset trạng thái khi dừng (tìm hàm Stop/Reset của `ModKyNangSong`; nếu chưa có thì làm trong `StepKhoangDuoc` khi `C.Enabled` false và `_def` còn).

### 3. Phiên bản và changelog
- Nâng `KL3DUI.Version` trong `lua/kl3d_ui_helpers.lua` thành `"45d / KK-02 ket thu thap + tu ve khi bi danh (12/12)"`. Chỉ đổi dòng này, file đang có sửa khác chưa commit.
- Ghi mục `### 45d. [KK-02] ...` cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, ghi rõ: dùng hàm game (`ToggleMount`, `AutoHit`) chứ không qua Core, lý do, và việc còn mở (dò hàm dừng hành động `CAI_MySelf` trong Core nếu bước 1 không ngắt được).

## Ràng buộc
- Lua 5.0.1: không dùng `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, chuỗi chứa `\`; không đặt biến `L` rồi `[`. Dùng `table.getn`, `math.mod`, `string.find`.
- Mọi gọi hàm game bọc trong `pcall`.
- Không đổi hành vi thu bình thường: 20 s đầu của trạng thái 8 và khi máu không tụt thì giữ nguyên luồng cũ.
- Không commit.

## Kiểm tra (Claude làm sau khi agy xong)
- Rà diff theo đặc tả và luật Lua 5.0.
- Biên dịch thử trong game (io.open + loadstring) hoặc bằng `luac` nếu có.
- Dựng tình huống trên game: đang đào thì quái đánh, hoặc đứng trong thanh thu quá 20 s. Log phải có các dòng `ket trang thai thu thap` / `bi danh` ở trên.

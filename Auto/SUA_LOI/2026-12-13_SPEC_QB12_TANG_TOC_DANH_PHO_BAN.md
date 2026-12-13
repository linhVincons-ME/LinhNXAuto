# SPEC QB-12: Tăng tốc đánh quái trong phó bản Q bang (Khoáng trường và các phó bản tương tự)

- Ngày: 2026-12-13 · Người yêu cầu: Sandy · Phân tích: Claude · Người code: agy
- Mục changelog: **45l** (45k = XP-01, 45m = PHU-01)
- Trạng thái: **Sandy duyệt 13/12 18:22: "Lua trước, Core sau"**. Đợt 1 giao agy = mục 4 bước 1 (chỉ Lua).
- Sandy 18:22: không rõ phó bản nào khác kiểu đứng chờ → `stay` tự bật khi mọi điểm cách nhau ≤ 10 ô; KHÔNG nhặt đồ trong phó bản.
- Code đọc ở máy công ty, main = 94f6012 (45i), không có file .lua/.cs sửa dở

## 1. Hiện tượng

Sandy: "tốc độ chờ chuyển mục tiêu đang quá chậm", "map này hầu như không di chuyển, đa phần là chờ quái bâu vào".

Log `bin/logs/Auto_2026-12-13.log`, phó bản Khoáng trường scene 66, chữ Công Trình (2 điểm 34,24 / 30,27, rad 15):

- 18:11:19 vào phó bản, quái dò thấy = 3 (Đảo Loạn Tiểu Tặc).
- 18:12:34 → 18:15:04: cứ ~4 s lại "sang điểm / quay lại điểm - het quai 3s" giữa 2 điểm chỉ cách nhau ~5 ô. Từ 18:13:33 tới 18:15:04 không có dòng đánh nào.

## 2. Nguyên nhân (theo code)

| # | Chỗ | Vấn đề |
|---|---|---|
| N1 | `mod_q_bang.lua` Fight ~1131: `if not st.fightAt or nowMs - st.fightAt >= 2000` | Chọn/bấm mục tiêu tối đa **1 lần / 2 s**, bất kể con trước đã chết hay chưa. Con chết → đứng chờ tới hết 2 s. |
| N2 | `kl3d_auto_main.lua` / `MainForm.cs` 4019-4023 | `KL3DAuto.Step` chỉ chạy mỗi 3 tick (~540 ms ở tốc độ 8, ~1080 ms nếu Chế độ nhẹ). Cộng với N1, độ trễ đổi mục tiêu thực tế 2–3 s. |
| N3 | Core `KL3D_ListNpcs` (dllmain.cpp:1289) | Trả `sid,x,y,tên` cho mọi NPC/quái/pet, **không có HP, không biết đã chết**. `FindNearestMob` có thể chọn xác quái → `TalkToNpc` vô ích, mất thêm một chu kỳ 2 s. `PbMobsNear` cũng đếm xác. |
| N4 | InstanceFight 2206-2216 gọi `Fight({x,y,scene})` **không truyền `aim.name`** | Trong phó bản không lọc tên quái theo Q (QB-11 chỉ áp dụng ngoài phó bản). |
| N5 | `kl3d_ui_helpers.lua` FightStep: `_lootBusyUntil` | Mỗi lần nhặt bọc, dừng đánh tới 4 s. Fight còn gọi `PickAll` mỗi lần bấm mục tiêu. |
| N6 | PB_POINT.CongTrinh 2 điểm cách ~5 ô, PB_IDLE_MS = 3000 | Hết quái 3 s là chạy sang điểm kia, rồi lại quay về. Quái ở map này tự kéo tới, nên chạy qua lại không được gì mà còn cắt auto đánh. |

So sánh iAuto (Class106.cs 25100-25140 method_307, 27360-27395 method_328, 32386 method_423):
- Đổi mục tiêu **ngay** khi mục tiêu cũ mất hoặc HP ≤ 0, và kiểm tra lại mỗi **0,4 s**.
- Danh sách quái chỉ gồm con còn sống (HP > 0), ưu tiên tên trong danh sách; 10 s không có con khớp tên thì đánh bất kỳ con tấn công được nào gần nhất.
- Chỉ đi điểm tiếp khi nhân vật **đứng yên > 2 s** (Stopwatch_3), và tối đa 1 phút ở chỗ đánh.

## 3. Đề xuất sửa (ưu tiên qua Core DLL)

### 3.1 Core: export mới `KL3D_ListMobs()` (N3) — cần RE

- Trả `sid,x,y,hp,flag,tên;...` (giữ nguyên `KL3D_ListNpcs` để không vỡ code cũ).
  - `hp` = phần trăm máu 0–100 lấy từ dữ liệu nhân vật của `CObject_Character` (TLBB: `CCharacterData` HP percent). agy tìm offset bằng cách: chọn 1 quái, so `Target:GetHPPercent()` (API có trong `kl3d_lua_apis.txt`) với giá trị đọc ở Core khi quái mất máu; kiểm tra lại khi client tự cập nhật (tìm theo RTTI/pattern như mọi chỗ khác, `__try`, không khớp thì trả `-1`).
  - `flag` = 1 nếu đã chết (HP = 0 hoặc trạng thái logic chết), ngược lại 0.
- Nếu không đọc được HP: trả `-1` và Lua coi như "không biết", chạy theo 3.2 bản dự phòng.
- Lưu ý: Core mới **không gỡ được** khỏi game đang chạy, phải tắt game rồi mở lại sau khi build.

### 3.2 Lua Fight: đổi mục tiêu theo sự kiện thay vì 2 s cố định (N1)

Trong `Fight` (mod_q_bang.lua ~1131), thay điều kiện 2000 ms bằng:

```
cần chọn mới khi MỘT trong các điều sau đúng (và đã ≥ 300 ms từ lần bấm trước):
  a) chưa có st.lastSid
  b) st.lastSid không còn trong KL3D_ListMobs, hoặc hp == 0 / flag chết
  c) KL3D_MainTargetNpc() rỗng hoặc khác st.lastSid (game đã bỏ mục tiêu)
  d) HP mục tiêu không giảm trong 4 s (kẹt, không đánh được) -> thêm sid vào badSid tạm 30 s
```

- Lưu `st.lastSid` (sid) chứ không chỉ tên.
- Bản dự phòng khi `hp = -1`: dùng (a), (b theo sid biến mất khỏi danh sách), (c), và giữ trần 2000 ms như cũ.
- `FindNearestMob` và `PbMobsNear` bỏ con có hp == 0 hoặc flag chết, bỏ sid trong badSid.

### 3.3 Nhịp gọi khi đang đánh phó bản (N2)

- `MainForm.cs` 4019-4023: nếu trạng thái Q bang lần trước bắt đầu bằng `QB_` và chứa `_PB_DANH`, gọi `KL3DAuto.Step` **mỗi tick** (~180 ms) thay vì mỗi 3 tick. Các trạng thái khác giữ nguyên.
- Chế độ nhẹ vẫn nhân đôi như cũ.

### 3.4 Lọc tên quái trong phó bản (N4)

- InstanceFight 2206-2216 truyền `name = aim.name` (tên `#R…#W` trong memo) vào Fight.
- Theo iAuto: nếu 10 s liền không có con nào khớp tên trong bán kính thì bỏ lọc tên, đánh con sống gần nhất (trừ skip set/đệ tử/badMob). Tránh rủi ro QB-11 (tên Q khác tên quái thật thì chờ mãi).

### 3.5 KHÔNG nhặt đồ trong phó bản (N5) — Sandy 18:22

- Trong phó bản: **không gọi `PickAll`** và bỏ qua `_lootBusyUntil` (không dừng đánh vì nhặt bọc).
- Ngoài phó bản giữ nguyên.

### 3.6 Đứng yên chờ quái ở map quái tự kéo tới (N6)

- `stay` **tự bật** khi mọi điểm trong `PB_POINT[chu.id].pts` cách nhau ≤ 10 ô (hôm nay chỉ Công Trình), hoặc khi `cfg.stay = true`.
- Khi `stay`: đứng ở điểm gần nhất, không chạy qua lại; chỉ đổi điểm khi **không có quái sống quanh 60 s** (`PB_WAIT_IDLE_MS`).
- Các chữ không `stay`: đổi `PB_IDLE_MS` từ 3000 thành "hết quái sống 3 s **và** nhân vật đứng yên > 2 s" như iAuto.

## 4. Thứ tự giao agy

1. 3.2 (bản dự phòng, không cần Core) + 3.4 + 3.5 + 3.6 → có thể thử trong game ngay (Auto tự nạp lại lua).
2. 3.3 (sửa GUI, build lại Gui).
3. 3.1 (Core, cần RE offset HP, build Core, khởi động lại game) → bật đủ điều kiện (b)(d) của 3.2.

## 5. Log cần thêm để kiểm tra

- Mỗi lần đổi mục tiêu: `QB doi muc tieu ly do=<a|b|c|d> sau=<ms> tu lan bam truoc, sid=…, ten=…, hp=…`.
- Thống kê mỗi 60 s trong phó bản: số lần đổi mục tiêu, thời gian trung bình giữa 2 lần, số giây "không có quái sống".

## 6. Cách test

- Vào Khoáng trường chữ Công Trình: thời gian từ lúc quái chết tới lúc bấm con mới (log 5) phải < 1 s (trước đây 2–3 s).
- Không còn dòng "sang điểm/quay lại điểm - het quai 3s" lặp mỗi 4 s.
- Regression: Xây Dựng (5 điểm), Khuếch Trương (đệ tử), đánh Q ngoài phó bản (QB-11) vẫn chạy.

## 7. Câu hỏi cho Sandy

1. Đồng ý làm thêm export Core `KL3D_ListMobs` (cần build Core và mở lại game) hay chỉ làm phần Lua trước? → **Lua trước, Core sau** (13/12 18:22).
2. "Các map liên quan" là những chữ/phó bản nào ngoài Công Trình (Khoáng trường)? Chữ nào cũng là "đứng chờ quái tới" để bật `stay`? → **Sandy không rõ** (18:22) → `stay` tự bật khi mọi điểm cách nhau ≤ 10 ô (mục 3.6).
3. Trong phó bản có cần nhặt đồ không, hay bỏ nhặt hẳn để đánh nhanh hơn? → **Không cần** (18:22) → không nhặt đồ trong phó bản (mục 3.5).

## 8. Tiến độ (13/12)

- **Đợt 1 (Lua: 3.2 dự phòng, 3.4, 3.5, 3.6)**: xong, đã chạy trong game. Sửa nóng lỗi `ipairs(GetMobList())` (Lua 5.0: `ipairs` 2 tham số chạy kiểu "bước" và trả số -> "attempt to call a number value").
  Log 18:33: chỉ có lý do `t` (trần 2 s); `KL3D_MainTargetNpc()` dùng cùng sid với `KL3D_ListNpcs` (`lastSid=89042 maintarget=89042|...`).
- **Sandy 18:35 chọn "Core đọc máu quái + GUI"** -> đợt 2 + 3 làm chung:
  - Đợt 2 (3.3): `MainForm.cs` ~4020-4025 gọi `KL3DAuto.Step` mỗi nhịp khi trạng thái `QB_..._PB_DANH`.
  - Đợt 3 (3.1): `dllmain.cpp` export `KL3D_ListMobs()`. Offset máu dò theo mã hàm Lua `GetHPPercent`
    (RE trên KL3DClient.exe hiện tại: đăng ký `C7 00 <fn=0x4BC8E0> 6A 01 68 <thunk> 68 <"GetHPPercent"=0x6026F0>`;
    tại fn+0x46: `8B 86 1C 01 00 00 83 EC 08 8B 75 08 8B 40 08 F3 0F 10 40 3C` => obj+0x11C -> +0x08 -> float +0x3C, khớp REA cũ `leaf_0x4bc040.json`).
    Không khớp mẫu => `hp=-1`, trạng thái `HP_TAT: ...`.
  - Lua: lý do `b` dùng hp == 0, `d` (HP không giảm 4 s), thêm `c2` (mục tiêu game khác lastSid: con hợp lệ thì nhận luôn, không bấm), log `QB-12 kiem tra HP: sid=.. core=.. target=..` mỗi 10 s để đối chiếu với `Target:GetHPPercent()`.
  - Build thử vào `bin\_staging_qb12\` (Core.dll + Gui.exe) vì game và Auto đang chạy; build gộp với thay đổi Core của PHU-01 (`KL3D_BagItemRaw`).

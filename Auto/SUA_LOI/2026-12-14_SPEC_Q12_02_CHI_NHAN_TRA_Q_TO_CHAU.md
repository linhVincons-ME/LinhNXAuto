# SPEC Q12-02: Q1/Q2/Q3 Tô Châu: chỉ tự nhận Q và tự trả Q, có bước kiểm tra trạng thái

- Ngày: 2026-12-14. Yêu cầu: Sandy (15:26). Phân tích: Claude. Người code: agy.
- File: `lua/modules/mod_q12_to_chau.lua` (bản demo 06/12), `lua/modules/kl_quest.lua` (dùng lại), `src/KL3DAuto.Gui/MainForm.cs` (dòng 996, 1029-1030, 4041-4044, 4175).
- Tham khảo: `SUA_LOI/2026-12-14_PHANTICH_IAUTO_Q123_TO_CHAU.md`.
- Mục changelog đề xuất: số tiếp theo còn trống (sau 45n QB-13).

## 1. Yêu cầu của Sandy (nguyên ý)
- Bản đang chơi là private, không phải bản VNG.
- Nhân vật **không phải chủ nhóm**. Key (chủ nhóm) dẫn vào và làm phó bản. Auto **không** kéo Q, chạy cầu, lùa quái hay đánh.
- Ra khỏi phó bản: tích "Trả Q" thì Auto tự trả. Tích "Nhận Q" thì Auto tự nhận Q tiếp.
- Trước khi trả và trước khi nhận đều **phải kiểm tra trạng thái**.

## 2. Giao diện (MainForm.cs)
Đổi dòng "Q1 Tô Châu (demo) / Q2 Tô Châu (demo)" thành:
- 3 ô chọn Q: `Q1`, `Q2`, `Q3` (mỗi nhân vật lưu riêng trong ini như các ô khác).
- 2 ô hành động: `Tự nhận Q` (mặc định BẬT), `Tự trả Q` (mặc định BẬT).
- Đẩy xuống Lua: `ModQ12.Config.Q1/Q2/Q3/Nhan/Tra`. Bỏ `BanKinh` khỏi chế độ này.
- Tooltip: "Chỉ nhận/trả Q ở NPC Tô Châu. Không vào phó bản, không đánh. Chủ nhóm tự dẫn đội."

## 3. NPC (Sandy 14/12 16:20: KL có Q3, Q3 ở cùng vị trí NPC Q1, làm **đúng theo iAuto bản private**; script id vẫn xác nhận bằng log bước 5.1)
| Q | NPC | Toạ độ | Dòng nhận (iAuto) |
|---|---|---|---|
| Q1 | Tiền Hoành Vũ | Tô Châu (scene 1) 62,162 | script 50100 |
| Q2 | Hoa Kiếm Vũ **hoặc** Hoa Kiếm Ảnh (nhận cả 2 tên như iAuto) | 251,108 | script 50101 |
| Q3 | Tiền Hoành Vũ | 62,162 | script 50102 |
Tìm NPC theo tên **không dấu** (`U().GL` + bỏ dấu) hoặc NPC đứng trong 3 ô quanh toạ độ. Gọi `KL3D_FindNpc` / `ListNpcs` của Core.

## 4. Vòng chạy mới: `ModQ12.Step` khi `C.CheDo == "NHAN_TRA"` (mặc định)
Chạy 2 s một lần. Mỗi lượt làm theo thứ tự:

**B0. Vị trí**
- Đang trong phó bản (scene khác 1 và không có trong sơ đồ map, `KLQuest.InScene`): trả `Q12_TRONG_PB_CHO` và **không làm gì**, không bật auto đánh.
- Không ở Tô Châu (scene ≠ 1): trả `Q12_KHONG_O_TO_CHAU_CHO`, không chạy đi đâu.
- Đang ở Tô Châu thì sang B1.

**B1. Kiểm tra trạng thái (bắt buộc, đọc sổ Q)**
`KLQuest.ReadMissions()` → tìm Q của từng ô Q1/Q2/Q3 đang tích:
- Theo **id** nếu đã học được (`ModQ12.IDS.Q1` …, lưu cả vào ini qua GUI như `CITY_SCENES`).
- Chưa có id: so tên Q với từ khoá (lấy từ log bước 5.1). Học id ở lần nhận đầu tiên bằng `Snapshot` trước khi nhận và `NewMission` sau khi nhận.
Mỗi Q có một trong các trạng thái sau:
| Trạng thái | Điều kiện | Việc làm |
|---|---|---|
| `KHONG_CO` | không có trong sổ | tích Nhận thì sang B3 |
| `DANG_LAM` | có trong sổ, `done=false`, `fail=false` | **không làm gì** (chờ chủ nhóm dẫn vào) |
| `XONG` | `done=true` (biến 0 = 1) | tích Trả thì sang B2 |
| `THAT_BAI` | `fail=true` (biến 0 = 2) | ghi log, KHÔNG tự hủy, trả `Q12_<Q>_THAT_BAI_CHO_TAY` |
Ghi log trạng thái **khi đổi**, không ghi mỗi tick.

**B2. Trả Q** (chỉ khi `XONG` và có tích Trả)
1. `TalkAt` NPC của Q đó → `LogOptions` (lần đầu mỗi NPC).
2. Bấm dòng mang tên Q (`ClickQuest(m.name, ...)`) → `QuestFrameMissionContinue(1)` → `QuestFrameMissionComplete(0)` → đóng.
3. **Kiểm tra lại:** trong 5 s Q phải biến khỏi sổ, hoặc id cũ không còn `done`. Được thì log "đã trả Q<n>". Không được thì thử lại tối đa 2 lần, rồi `Stop("Q12_TRA_KHONG_DUOC_<Q>")` và log các dòng hội thoại.

**B3. Nhận Q** (chỉ khi `KHONG_CO` và có tích Nhận)
1. Chụp `Snapshot` sổ Q.
2. `TalkAt` NPC → bấm dòng nhận: theo **script id** (50100/50101/50102) nếu dòng có id đó, không có thì theo chữ (`KEYS1`) → `QuestFrameAcceptClicked()` → đóng.
3. **KHÔNG** bấm dòng loại 10 / "tiến vào" / "vào phó bản" (đó là việc của chủ nhóm).
4. **Kiểm tra lại:** trong 5 s `NewMission` phải có. Có thì học id, log "đã nhận Q<n> (id …)". Không có thì log các dòng hội thoại và lời NPC (hết lượt, chưa đủ cấp…), đánh dấu `st.hetLuot[Q] = true` để không nói lại mãi. Hết lượt cả 3 Q thì `Stop("Q12_HET_LUOT")`.

Trả rồi nhận ở cùng một lần ghé NPC (giống iAuto): sau B2 thành công thì lượt sau vào B3 luôn.

## 5. Bước làm
5.1 **Chẩn đoán trước** (1 lần trong game): đứng cạnh Tiền Hoành Vũ và Hoa Kiếm Vũ/Ảnh, ghi log mọi dòng (kind/script/opt/chữ), và ghi tên + id Q trong sổ trước và sau khi nhận tay. Ghi kết quả vào spec này, mục 3.
5.2 Code vòng mới ở mục 4. Vòng cũ (vào phó bản, đánh, theo điểm Q) **giữ nguyên** dưới `C.CheDo == "DEMO"`, không xoá (theo quy tắc dọn code: phần liên quan chức năng thì hỏi Sandy trước).
5.3 GUI ở mục 2. Sửa `StopQuestBox` (4041-4044) cho Q3.

## 6. Ràng buộc
- Lua 5.0.1: không `#`, `%`, `gmatch`. Mọi lệnh game (`QuestFrame*`, `DataPool`) chạy trong tiến trình qua Core (quy tắc tiêm DLL).
- Không bật `SetAutoTrain`, không lên/xuống ngựa ngoài việc đi bộ tới NPC trong Tô Châu.

## 7. Kiểm tra
- Mock: sổ rỗng + Nhận → nhận, học id; sổ có Q `done` + Trả → trả rồi nhận; sổ có Q `DANG_LAM` → không làm gì; trong phó bản → không làm gì; nhận không ra Q mới → hết lượt, không lặp.
- Trong game: nhân vật đi theo key vào phó bản, ra Tô Châu tự trả và nhận, không tự vào phó bản.

## 8. Câu hỏi cho Sandy
- ~~Có Q3 không / NPC Q2~~: đã trả lời 14/12 16:20, có Q3 ở vị trí Q1, theo iAuto private.
- Nhận lại khi đã trả mà nhân vật **không ở cạnh NPC**, ví dụ khi game đưa ra chỗ khác trong Tô Châu: có cho Auto đi bộ tới NPC không? Spec đang cho phép.

### 45o. [Q12-02] Q1/Q2/Q3 Tô Châu: chỉ tự nhận Q và tự trả Q, có bước kiểm tra trạng thái sổ Q (`SUA_LOI/2026-12-14_SPEC_Q12_02_CHI_NHAN_TRA_Q_TO_CHAU.md`, 14/12/2026)
- **Nguyên nhân:**
  1. Bản `mod_q12_to_chau.lua` cũ (demo 06/12) luôn tự bấm dòng vào phó bản, bật auto đánh (`FightStep`) và theo điểm Q, không phù hợp cho nhân vật đi theo chủ nhóm (key dẫn đội làm phó bản).
  2. Chưa có Q3 (Tiền Hoành Vũ 62,162, script 50102), chưa nhận cả hai tên NPC Q2 (`Hoa Kiếm Vũ` / `Hoa Kiếm Ảnh`), chưa chọn dòng theo script id `50100/50101/50102`, và chưa kiểm tra trạng thái sổ Q (`KHONG_CO` / `DANG_LAM` / `XONG` / `THAT_BAI`) trước khi trả/nhận.
  3. Giao diện mới chỉ có 2 ô `Q1 Tô Châu (demo)` / `Q2 Tô Châu (demo)`, chưa có `Q3` và 2 ô bật/tắt `Tự nhận Q` / `Tự trả Q`.
- **Sửa:**
  - `lua/modules/mod_q12_to_chau.lua`:
    - **Cấu hình & dữ liệu (`ModQ12.Config`, `ModQ12.NPC`, `ModQ12.IDS`, `ModQ12.ORDER`, `ModQ12.FORBID_KEYS`):** nâng `ModQ12.VER = "Q12-02 nhan/tra Q To Chau (14/12)"`; thêm `C.Q3 = false`, `C.Nhan = true`, `C.Tra = true`, `C.CheDo = "NHAN_TRA"` (mặc định); giữ `C.BanKinh` cho chế độ `DEMO`. Bổ sung NPC `Q3` (Tiền Hoành Vũ 62,162, script `50102`), gắn script `50100`/`50101`/`50102` và danh sách tên không dấu (`tien hoanh vu`/`tien hong vu`, `hoa kiem vu`/`hoa kiem anh`) + `qKeys`.
    - **Khớp tên không dấu & NPC (`GetAccentMap`, `StripAccent`, `FindNpcFor`, `TalkToNpcNhanTra`, `FormatOptionsDetail`, `LogNpcOptionsOnce`):** bỏ dấu VISCII qua bảng `KL3DUI.ToGame` + `KL3DUI.GL`; tìm NPC bằng `KL3DUI.ListNpcs()` theo tên không dấu hoặc đứng trong 3 ô quanh toạ độ, dự phòng `KL3DUI.NpcFind` (cả 2 tên Q2 và bán kính 3 ô); đặt `GAutoAdapter.Config.RideDist = 0` để chỉ đi bộ trong Tô Châu; lần đầu mở hội thoại mỗi NPC (`TIEN`/`HOA`) ghi log đầy đủ mọi dòng `i:kind/t/script/opt text`.
    - **Chặn dòng vào phó bản (`IsEnterOption`, `ClickReturnOption`, `ClickAcceptOption`):** không bao giờ bấm dòng có `t == 10` / `kind == "10"` hoặc chứa `"tiến vào"` / `"vào phó bản"` / `"vào"`.
    - **Vòng mới `StepNhanTra` (chạy mặc định khi `C.CheDo ~= "DEMO"`):**
      - **B0 (vị trí):** không ở Tô Châu (`not KLQuest.InScene(1)`) thì xoá thao tác dở, KHÔNG bật `SetAutoTrain`, trả `Q12_TRONG_PB_CHO` (khi đang trong phó bản / scene ngoài `KLMapGraph.Known` hoặc scene 79/80/81) hoặc `Q12_KHONG_O_TO_CHAU_CHO`.
      - **B1 (kiểm tra sổ Q — `FindMissionFor`, `MissionState`):** đọc `KLQuest.ReadMissions()` cho từng Q đang tích, tra theo `ModQ12.IDS[Q]` (nếu đã học) hoặc `qKeys`; phân loại `KHONG_CO` / `DANG_LAM` / `XONG` / `THAT_BAI` và chỉ ghi log khi trạng thái đổi. `DANG_LAM` không làm gì (`Q12_CHO_CHU_NHOM`); `THAT_BAI` ghi log, KHÔNG tự hủy, trả `Q12_<Q>_THAT_BAI_CHO_TAY`. Nhịp chờ 2 s (`SetIdleWait`).
      - **B2 (trả Q):** khi `XONG` và `C.Tra`: nói NPC → bấm dòng tên Q (dự phòng script / `KEYS1`, loại dòng vào) → `QuestFrameMissionContinue(1)` → `QuestFrameMissionComplete(0)` → đóng → xác nhận trong 5 s Q đã mất hoặc không còn `done` thì log `"đã trả Q<n>"` và ưu tiên sang B3 nhận ngay tại cùng NPC. Thất bại thử lại tối đa 2 lần rồi `Stop("Q12_TRA_KHONG_DUOC_<Q>")` kèm log các dòng hội thoại.
      - **B3 (nhận Q):** khi `KHONG_CO`, `C.Nhan` và chưa `hetLuot`: `Snapshot` → nói NPC → bấm dòng theo `script` (`50100`/`50101`/`50102`), không có thì theo `KEYS1` (hỗ trợ bấm tiếp menu con cùng script nếu có, loại hẳn loại 10 / `"vào"`) → `QuestFrameAcceptClicked()` → đóng → xác nhận trong 5 s có `NewMission` thì học `ModQ12.IDS[Q]` và log `"đã nhận Q<n> (id=...)"`. Không có Q mới thì ghi log các dòng / lời NPC, đặt `st.hetLuot[Q] = true`; mọi Q đang tích đều hết lượt thì `Stop("Q12_HET_LUOT")`.
    - **Giữ vòng cũ (`PickQDemo`, `StepDemo`, `ModQ12.Step`):** giữ nguyên toàn bộ vòng demo 06/12 dưới `C.CheDo == "DEMO"`, không xoá.
  - `src/KL3DAuto.Gui/MainForm.cs`:
    - Khai báo thêm `_cboxQ3`, `_cboxQ12Nhan`, `_cboxQ12Tra` (dòng 134); trên hàng Q1/Q2 (dòng 996–1001) đổi nhãn thành `Q1`, `Q2` và thêm `Q3`, `Tự nhận Q` (mặc định BẬT), `Tự trả Q` (mặc định BẬT) vào **cuối** nhóm cha `_cboxQ1.Parent.Controls` (đúng quy tắc 5, mỗi nhân vật lưu riêng qua `_controlKeys`).
    - Cập nhật tooltip cho 5 ô (dòng 1034–1039).
    - Thêm `Q3`, `Q12Nhan` (mặc định `true`), `Q12Tra` (mặc định `true`) vào `AccountRuntimeConfig` (kèm `AnyModuleOn`), `ReadConfigFromUi` và `ReadConfigFromDict`.
    - `StopQuestBox` khi `Q12_DUNG` bỏ tích cả `_cboxQ1`, `_cboxQ2`, `_cboxQ3` và tắt `ModQ12.Config.Q1/Q2/Q3` (dòng 4053–4059).
    - `BuildModuleConfigLua` đẩy `ModQ12.Config.Q1`, `Q2`, `Q3`, `Nhan`, `Tra`, `CheDo = "NHAN_TRA"` xuống Lua, bỏ `BanKinh` khỏi chế độ này (dòng 4189).
- **Kiểm tra:** Đã rà soát thủ công toàn bộ `mod_q12_to_chau.lua` theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()`, không `L[`, không dấu `\` trong chuỗi; cân khối `if/for/function/end`) và kiểm tra cú pháp C# `MainForm.cs`. Không chạy lệnh terminal / không build theo yêu cầu; chờ Claude bổ sung `ModQ12.Config.Q3` ở `lua/kl3d_auto_main.lua:82` (xem mục bên dưới) rồi chạy mock và kiểm tra trong game.

---

## BÁO CÁO AGY

### Tóm tắt thay đổi
1. `lua/modules/mod_q12_to_chau.lua` (dòng 1–460):
   - Cấu hình & bảng NPC/IDS: dòng 13–64 (`ModQ12.Config`, `ModQ12.ORDER`, `ModQ12.IDS`, `ModQ12.NPC` gồm Q1/Q2/Q3, `ModQ12.FORBID_KEYS`, `NewState`, `Stop`, `ModQ12.Reset`).
   - Bỏ dấu & tìm/nói chuyện NPC + chặn dòng vào phó bản: dòng 84–200 (`GetAccentMap`, `StripAccent`, `FormatOptionsDetail`, `LogNpcOptionsOnce`, `IsEnterOption`, `FindNpcFor`, `TalkToNpcNhanTra`).
   - Đọc trạng thái sổ Q & chọn dòng trả/nhận: dòng 202–289 (`IsIdOwnedByOther`, `FindMissionFor`, `MissionState`, `AllEnabledOut`, `ClickReturnOption`, `ClickAcceptOption`, `SetIdleWait`).
   - Vòng chạy mới `StepNhanTra`: dòng 294–466 (B0 vị trí, xác nhận 5 s cho B2/B3, nhịp chờ 2 s, B1 kiểm tra sổ Q, B2 trả Q tối đa 2 lần thử lại, B3 nhận Q học id & đánh dấu hết lượt).
   - Giữ nguyên vòng demo cũ: `PickQDemo` / `StepDemo` (dòng 471–571) và bộ điều phối `ModQ12.Step` (dòng 573–578).
2. `src/KL3DAuto.Gui/MainForm.cs`:
   - Dòng 134: khai báo `_cboxQ3`, `_cboxQ12Nhan`, `_cboxQ12Tra`.
   - Dòng 996–1001: bố trí 5 ô `Q1`, `Q2`, `Q3`, `Tự nhận Q`, `Tự trả Q` (3 ô mới thêm vào cuối `_cboxQ1.Parent.Controls`).
   - Dòng 1034–1039: tooltip cho 5 ô.
   - Dòng 3152–3167, 3276–3277, 3496–3497: `AccountRuntimeConfig` (`Q3`, `Q12Nhan`, `Q12Tra`, `AnyModuleOn`), `ReadConfigFromUi`, `ReadConfigFromDict`.
   - Dòng 4053–4059: `StopQuestBox` thêm `_cboxQ3` và `ModQ12.Config.Q3 = false`.
   - Dòng 4189: `BuildModuleConfigLua` đẩy `Q1/Q2/Q3/Nhan/Tra/CheDo = "NHAN_TRA"` xuống `ModQ12.Config`.

### CÂU HỎI CHO CLAUDE
1. **Cần sửa `lua/kl3d_auto_main.lua` dòng 82 (ngoài phạm vi file agy được phép sửa):**
   Hiện dòng 82 đang là:
   ```lua
   elseif ModQ12 and (ModQ12.Config.Q1 or ModQ12.Config.Q2) then
   ```
   Nếu người dùng **chỉ tích Q3** (bỏ tích Q1 và Q2) thì `KL3DAuto.Step` sẽ không gọi `ModQ12.Step(nowMs)`. Cần bổ sung `or ModQ12.Config.Q3` tại dòng 82 của `lua/kl3d_auto_main.lua`. (Ngoài ra, trong nhánh này `kl3d_auto_main.lua:85` đang đặt `GAutoAdapter.Config.RideDist = rideDist`; `StepNhanTra` đã tự ép `RideDist = 0` bên trong `mod_q12_to_chau.lua` nên không bị lên ngựa.)
2. **Lưu `ModQ12.IDS` vào `.ini` (spec mục 4 B1):**
   Hiện `ModQ12.IDS` giữ id Q đã học trong bộ nhớ Lua (không mất khi nạp lại file Lua nhờ `ModQ12.IDS = ModQ12.IDS or {}`). Nếu Claude muốn đồng bộ 3 id này hai chiều lên `KL3DAuto.ini` giống `CITY_SCENES` thì cần thống nhất tên khóa `.ini` / luồng poll từ `MainForm.cs` (hiện chưa thấy `CITY_SCENES` được poll lưu tự động vào `.ini` trong `MainForm.cs` ngoài `_numQBCityScene`).
- **[Q12-02b]** Đã sửa `lua/kl3d_auto_main.lua` dòng 82: bổ sung `or ModQ12.Config.Q3` vào điều kiện gọi `ModQ12.Step(nowMs)`.
- **[Q12-02c]** Đã sửa `lua/modules/mod_q12_to_chau.lua`: (1) bỏ `"liên hoàn"` khỏi `qKeys` của Q1/Q2/Q3; (2) thêm `MissionMatchesKeys` và chặn trong `FindMissionFor` không gán Q nếu khớp từ khoá > 1 ô Q đang tích (log 1 lần `Q12: Q <tên> khớp nhiều ô, chờ học id`); (3) học `ModQ12.IDS[p.q] = p.misId` khi B2 trả Q thành công; (4) thêm biến `LOGGED_SO_Q` (reset mỗi lần nạp lua) để log 1 dòng `Q12 so Q: id:tên:XONG/-` trong lần đầu `StepNhanTra` chạy ở Tô Châu. Không có câu hỏi cho Claude.

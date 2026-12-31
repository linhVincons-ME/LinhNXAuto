# REVIEW QB-21 GUI lần 1 (31/12/2026)

Test lượt 1: 56 bộ, 1757 đạt, chỉ hỏng `CORE-SIG-13` có sẵn. Phải sửa:

- **R1 (chặn build):** `Build_Auto.bat` và `Build_Standalone.bat` liệt kê từng file `.cs`. Thêm `"%~dp0src\KL3DAuto.Gui\IdleGuard.cs"` ngay sau `AccountContext.cs` trong cả hai. Giữ CRLF, không đổi gì khác.
- **R2:** được sửa `src/KL3DAuto.Gui/AccountContext.cs`: xoá `IdleSince`, `IdleSig`, `IdleAlarmed`, thêm `public readonly IdleGuard Idle = new IdleGuard();` (nếu `AccountContext` là lớp công khai thì dùng `internal`). Bỏ `_idleGuards` / `GetIdleGuard` và các chỗ dọn từ điển trong `MainForm.cs`; `ResetIdleTrack` về lại `static`.
- **R3 (nặng) `KL3DAuto.TuGo`:** xoá `State.q` của Q12 mà để lại `pending` / `activeOp` thì trạng thái nửa vời có thể treo. Chính `mod_q12_to_chau.lua` khi bỏ hàng đợi luôn xoá cả ba (`st.q`, `st.pending`, `st.activeOp`). Làm y như vậy cho Q12. Với mỗi module còn lại (SM, KC, TC, CD, TA, CT, CP, LT, BTD, ATAB) đọc chỗ module tự bỏ hàng đợi và xoá đúng các trường đi kèm mà module đó xoá khi bỏ dở; module không có hàng đợi thì chỉ làm bước chung. Không xoá đếm lượt, vòng, Q đang giữ.
- **R4:** `StopActiveModulesForIdle` với `keys` khác null mà có việc khác đang bật: thêm test chạy qua `MainForm` thật (xem cách `TestSeq01` / `TestHotkeyMainForm` dựng form `f` và `_controlKeys`), nhóm `GUI-QB21-19..23`:
  19. Q bang + Sư Môn đang bật, khoá `QB`: ô Q bang về "0", Sư Môn vẫn "1", `IsAutoEnabled` vẫn đúng, `SeqStopReasons["QB"]` có lý do;
  20. gọi tiếp khoá `SM`: hết việc thì `IsAutoEnabled` sai;
  21. `keys = null`: tắt hết như cũ;
  22. khoá không khớp ô nào đang bật: tắt hết;
  23. Q1 + Q2 + Q3, khoá `Q1`: chỉ Q1 về "0".
  Nếu không dựng được `AccountContext` an toàn trong test thì ghi rõ lý do vào câu hỏi, không bỏ qua im lặng.
- **R5:** test Lua: `TuGo` với Q12 xoá cả `q`, `pending`, `activeOp` và giữ số vòng / Q đang giữ; Sư Môn giữ số vòng trong ngày.
- Cập nhật số phép thử tối thiểu và tài liệu.

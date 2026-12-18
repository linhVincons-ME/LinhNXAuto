# Báo cáo thực hiện SAFE-01: Báo động & đứng im (changelog 46c)

## 1. Tóm tắt thay đổi

### `src/KL3DAuto.Gui/AccountContext.cs`
- **Dòng 76–83 (`AccountContext`):** thêm các trường trạng thái theo từng nhân vật: `IdleSince`, `IdleSig`, `IdleAlarmed`, `WasInGame`, `DisconnectAlarmed`, `DeathAlarmed`, `LastAlarmSoundAt`.

### `src/KL3DAuto.Gui/GLogin.cs`
- **Dòng 53 (`GLoginManager`):** thêm callback `OnDisconnected` (`Action<int, string, bool>`).
- **Dòng 94–101 (`HasAutoRelogForPid`):** kiểm tra PID có đang thuộc 1 profile L-Login ở trạng thái `GLPhase.Playing` với `Profile.AutoRelog == true`.
- **Dòng 350–360 (`TickPlaying`):** khi `r.LostSince == 0` (vừa rớt từ `Playing`), gọi `OnDisconnected(r.Pid, who, alive)` đúng 1 lần, không gọi lại ở các lần thử đăng nhập lại.

### `src/KL3DAuto.Gui/MainForm.cs`
- **Dòng 156–160 (`MainForm` fields):** thêm `_cboxAlarmOn`, `_cboxAlarmDisconnect`, `_cboxAlarmDead`, `_cboxAlarmIdle`, `_cboxAlarmMute`, `_numAlarmIdleMin`, `_cboAlarmIdleAction`, `_pnlAlarms`.
- **Dòng 270 (`MainForm()`):** gọi `BuildAlarmPanel()` sau `BuildLegacyKeyMaps()` và `BuildEditingBar()` để không làm lệch chỉ số ô `.ini` kiểu cũ.
- **Dòng 1590–1609 (`BuildTabTienIch`):** thêm nhóm `Báo động` (`gAlarm`, `TiGroup("Báo động", 118, true, true)`) vào **cuối** tab Tiện ích (sau `gKhac`), giữ nguyên toàn bộ các ô đang `Off(...)` (`Báo động câu hỏi`, `Báo động PK`). Toàn bộ ô tự động được `BuildControlKeyIndex` / `CaptureDefaults` / `HookSettingEvents` lưu riêng theo từng nhân vật (`ui.cboxAlarm*`, `ui.numAlarmIdleMin`, `ui.cboAlarmIdleAction`); `.ini` cũ thiếu khoá tự nhận mặc định của spec.
- **Dòng 1756–1767 (`RelayoutForm`):** đặt khung `_pnlAlarms` ở góc dưới form (dưới `_txtLog`, trên `_statusStrip`), tự ẩn khi không có dòng báo động nào.
- **Dòng 2682–2685 (`SwitchProfile`):** đặt lại `IdleSince`, `IdleSig`, `IdleAlarmed`, `DeathAlarmed` khi đổi nhân vật trong cùng cửa sổ game.
- **Dòng 3207–3208 (`AccountRuntimeConfig`), 3369–3375 (`ReadConfigFromUi`), 3600–3606 (`ReadConfigFromDict`):** đọc/ánh xạ đủ 7 cấu hình báo động với giá trị mặc định đúng spec.
- **Dòng 3670–3691 (`TickCore` — gỡ PID):** trước khi `Dispose()`, nếu `goneAcc.WasInGame && !goneAcc.DisconnectAlarmed` thì gọi `NotifyDisconnected(goneAcc, goneCfg)` (báo `MẤT KẾT NỐI` 1 lần).
- **Dòng 3795–3806 (`TickCore` — về màn đăng nhập):** theo dõi `inGameNow` cập nhật `WasInGame`/`DisconnectAlarmed`; khi chuyển từ trong game ra màn đăng nhập thì gọi `NotifyDisconnected(acc, cfg)`.
- **Dòng 3944, 3951–3955, 3967, 4000, 4003, 4265 (`TickAccount`):**
  - Đặt lại `ResetIdleTrack(acc)` khi ở màn đăng nhập, `Tạm dừng`, hoặc đang chết.
  - Gọi `CheckDeathAlarm(acc, cfg)` sau `PollGameStatus` và sau `HandleDeath` (giữ nguyên chế độ `Sau khi chết`).
  - Gọi `CheckIdleAlarm(acc, cfg)` ở cuối `TickAccount` (sau bước `KL3DAuto.Step`).
- **Dòng 5018 (`InitGLogin`):** nối `OnDisconnected = GLoginOnDisconnected`.
- **Dòng 5023–5337 (khối SAFE-01):**
  - `IdleWhitelistPrefixes` (9 tiền tố từ `mod_q_bang.lua`, `mod_ky_nang_song.lua`, `mod_thuong_nhan.lua`, `mod_tang_bao_do.lua`) & `IsIdleWhitelisted`.
  - `BuildAlarmPanel`, `AddAlarmRow`, `RelayoutAlarmRows`, `SelectAccountForAlarm`: danh sách báo động nhỏ góc dưới form (tối đa 20 dòng, bấm chọn nhân vật, nút `x` xoá dòng, không dùng `MessageBox`).
  - `RaiseAlarm`: ghi `[BÁO ĐỘNG][<tên NV>] <lý do>`, thêm dòng vào `_pnlAlarms`, phát `System.Media.SystemSounds.Exclamation.Play()` tối đa 1 lần / 30 s mỗi nhân vật nếu chưa tắt âm.
  - `NotifyDisconnected`, `GLoginOnDisconnected`, `CheckDeathAlarm`, `ResetIdleTrack`, `CheckIdleAlarm`, `HandleIdleAction`, `StopActiveModulesForIdle`.

### `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
- **Dòng 2641–2672:** thêm mục `### 46c. [SAFE-01] ...` ở cuối file (sau 46a), kèm bảng `IdleWhitelistPrefixes`, nguồn từng mã và cách kiểm tra.

### Không sửa
- Không thêm file `.cs` mới (toàn bộ đặt trong `MainForm.cs` nên `Build_Auto.bat` và `KL3DAuto.Gui.csproj` không cần sửa).
- Không sửa `lua/modules/*.lua` và không sửa các ô `Off(...)`.
- Không chạy lệnh terminal theo yêu cầu brief.

## 2. CÂU HỎI CHO CLAUDE
1. **Về hành động `Thoát game` khi đứng im:** hiện tại code kiểm tra `HasAutoRelogForPid(acc.Pid)` yêu cầu cửa sổ game đang ở `GLPhase.Playing` với `Profile.AutoRelog == true` (vì `GLoginManager.TickPlaying` chỉ tự đăng nhập lại các cửa sổ đang ở `GLPhase.Playing`). Nếu người chơi đăng nhập bằng tay rồi muốn ghép theo tên nhân vật với profile L-Login thì L-Login vốn cũng không tự đăng nhập lại cho PID đó — nhờ Claude xác nhận kiểm tra theo `GLPhase.Playing && AutoRelog` là đúng ý spec.
2. **Về đứng đánh quái tại chỗ (spec 2.2):** trong `mod_q_bang.lua` (`Fight`) trạng thái đổi giữa `TRAIN` và `TRAIN_<tên>` mỗi lần đổi mục tiêu (2 s ở ngoài, hoặc mỗi lần chết/đổi quái trong phó bản), còn `mod_tang_bao_do.lua` đánh 1 boss rồi xong Q; vì brief dặn tránh sửa Lua nếu được nên chưa nối số đếm vào trạng thái đánh. Nếu Claude muốn phòng trường hợp 1 con quái đánh liên tục > 3 phút (khi người dùng đặt N = 3) mà nhân vật không nhúc nhích, có thể bổ sung nối HP/số quái ở vòng sau.
3. **Về `TT_DOI_*` khi chạy song song Khai khoáng:** khi Trồng trọt chờ chín và bật kèm Khai khoáng, `ModKyNangSong.Step` trả `"TT_DOI_<n>s+" .. StepKhoangDuoc()`. Hiện `IsIdleWhitelisted` so `StartsWith("TT_DOI_")` nên sẽ bỏ qua đứng im cả khi Khai khoáng chạy kèm bị kẹt; nếu muốn vẫn giám sát phần Khai khoáng sau dấu `+`, có thể sửa `IsIdleWhitelisted` chỉ whitelist `"TT_DOI_"` khi `!status.Contains("+")`.

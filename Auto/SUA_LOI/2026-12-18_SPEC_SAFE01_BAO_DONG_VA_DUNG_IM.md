# SPEC SAFE-01: Báo động và xử lý khi đứng im / tử vong / mất kết nối (theo iAuto)

- Ngày: 2026-12-18. Người yêu cầu: Sandy ("Theo đề xuất", 18/12 14:20). Phân tích: Claude. Người code: agy.
- Mục changelog đề xuất: **46c** (đặt tạm; nếu máy E: đã dùng 46c thì lấy số kế tiếp).
- Nguồn đối chiếu: iAuto `Setting.cs` (Báo Động, Thoát Game Khi → Đứng im), `Class106.cs:14424` (đứng im N phút), `Class106.cs:25437-25455` + `Alarm.cs` (dòng báo động + âm thanh). Code mình: bản máy công ty D: 17/12 (`MainForm.cs`, `GLogin.cs`).
- Thứ tự lộ trình: làm **sau** khi sửa xong QB-18 (45z) và review 46b.

## 1. Hiện trạng (đã kiểm tra code)

| Việc | Đã có | Thiếu |
|---|---|---|
| Tử vong | `TickAccount` mục "0. Sau khi chết": `KL3DUI.HandleDeath` + chế độ Treo / Out game / Lên bãi, Thoát xác sau N s; Q bang dừng `QB_DUNG_CHET` | Không có âm thanh / thông báo nổi; chỉ 1 dòng log dễ trôi |
| Mất kết nối | `TickCore` log "Đã ngắt kết nối"; G-Login `TickPlaying` log "Nhân vật thoát khỏi game (rớt mạng?)" và tự đăng nhập lại nếu tích | Không báo động |
| Đứng im | Q bang có kẹt 15 phút chuyển chữ (45w), BTĐ chống tự ngắt (45x) | **Không có giám sát chung** cho mọi module (QB-18 17/12 đứng im 90 s rồi dừng mà không ai biết) |
| Ô "Báo động câu hỏi", "Báo động PK" ở tab Tiện ích | Đang tắt (`Off(...)`, chưa hỗ trợ) | Giữ nguyên, không đụng |

## 2. Yêu cầu

### 2.1 GUI (tab Tiện ích, nhóm mới "Báo động", thêm vào CUỐI nhóm cha theo CLAUDE.md mục 5; cấu hình theo từng nhân vật)
- [ ] `Báo động` (ô tổng, mặc định **bật**).
  - [ ] `Mất kết nối` (mặc định bật)
  - [ ] `Tử vong` (mặc định bật)
  - [ ] `Đứng im quá [N] phút` (mặc định bật, N = 10, cho chọn 3–60)
- [ ] Khi đứng im quá N phút thì: combobox `Chỉ báo` (mặc định) / `Dừng module` / `Thoát game` (thoát game chỉ có tác dụng khi profile G-Login có tích tự đăng nhập lại; nếu không thì coi như `Dừng module` và ghi log lý do).
- [ ] `Tắt âm báo động` (mặc định tắt = có âm).

### 2.2 Định nghĩa "đứng im" (GUI C#, trong `TickAccount`, chỉ khi `acc.IsAutoEnabled && cfg.AnyModuleOn && !acc.IsDead`)
Lưu mốc `acc.IdleSince` và chữ ký `acc.IdleSig = LastSceneId|LastPosX|LastPosY|ModuleStatus`. Mỗi tick so chữ ký:
- Khác → đặt lại `IdleSince = now`.
- Giống quá N phút → báo động 1 lần (cờ `acc.IdleAlarmed`), làm hành động đã chọn. Đổi chữ ký thì xoá cờ.
- **Không tính đứng im** khi: dòng Tạm dừng, nhân vật đang ở màn đăng nhập (`snap.PlayerMySelfPtr == IntPtr.Zero`), đang chết, `ModuleStatus` chứa trạng thái chờ hợp lệ có thời hạn do module tự báo (ví dụ chờ lượt Q bang `QB_CHO_*`, trồng trọt chờ chín, thương nhân chờ phiếu). agy liệt kê đúng các mã chờ hiện có trong `mod_q_bang.lua`, `mod_ky_nang_song.lua`, `mod_thuong_nhan.lua`, `mod_tang_bao_do.lua` vào một mảng `IdleWhitelistPrefixes` và ghi vào changelog.
- Đứng đánh quái tại chỗ (`ModuleStatus` đổi theo số quái / HP quái) tự nhiên không bị coi là đứng im vì chữ ký đổi. Nếu module ghi trạng thái cố định khi đánh, agy cho module nối thêm số đếm vào trạng thái, không sửa định nghĩa.

### 2.3 Báo động (GUI)
- Ghi log nổi bật: `[BÁO ĐỘNG][<tên NV>] <lý do>` (lý do: `MẤT KẾT NỐI`, `TỬ VONG tại <map> (x,y)`, `ĐỨNG IM <N> phút tại <map> (x,y), trạng thái <ModuleStatus>`).
- Hiện dòng trong danh sách báo động nhỏ (giống `AlarmContainer` của iAuto) ở góc dưới form: tên NV, lý do, giờ; bấm vào dòng thì chọn nhân vật đó; nút `x` xoá dòng. Không dùng `MessageBox` (chặn luồng UI).
- Âm thanh: `System.Media.SystemSounds.Exclamation.Play()` tối đa 1 lần / 30 s cho mỗi nhân vật. Không phát nếu `Tắt âm báo động`.
- Mất kết nối: lấy từ 2 nơi đã có (gỡ PID trong `TickCore`, và nhân vật về màn đăng nhập khi trước đó đang trong game). Chống báo trùng khi G-Login đang tự đăng nhập lại: báo 1 lần lúc rớt, không báo lại ở mỗi lần thử.

### 2.4 Hành động
- `Dừng module`: gọi đúng hàm dừng sẵn có của module đang chạy (Q bang `StopQBang(acc, "SAFE_DUNG_IM")`, các module khác dùng đường dừng đang có), để dòng ở Tạm dừng.
- `Thoát game`: đóng tiến trình game của nhân vật đó bằng cách game tự thoát nếu có (ví dụ lệnh Lua thoát mà G-Login/HandleDeath chế độ "Out game" đang dùng); chỉ khi không có mới `Process.Kill`. Ghi log rõ cách đã dùng.

## 3. Không làm
- Không tự trả lời câu hỏi xác minh, không làm "Báo động PK" (game chưa có hàm đọc người đang đánh mình).
- Không gửi thông báo ra ngoài máy (Telegram, email…) trong bản này.

## 4. Kiểm tra
- [ ] Biên dịch GUI sạch; ô mới lưu/đọc lại đúng trong .ini theo từng nhân vật.
- [ ] Trong game: bật Q bang, cho nhân vật kẹt (ví dụ đứng trong phó bản không có quái) → sau N phút có 1 dòng báo động + âm, đúng 1 lần.
- [ ] Tắt game bằng tay → báo "MẤT KẾT NỐI" 1 lần.
- [ ] Cho chết → báo "TỬ VONG", chế độ Sau khi chết vẫn chạy như cũ.
- [ ] Trồng trọt chờ chín 70 phút không bị báo đứng im.

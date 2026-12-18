# Báo cáo SAFE-02 (46d) & sửa phụ SAFE-01 (46c)

## 1. Tóm tắt thay đổi

### SAFE-02: Tự chạy tiếp auto sau khi G-Login tự đăng nhập lại (changelog 46d)
1. **`src/KL3DAuto.Gui/LoginProfiles.cs`** *(lưu ý: `LoginProfile` và `LoginProfileStore` nằm trong file này, không nằm trong `GLogin.cs`)*:
   - `LoginProfile` (dòng 34): thêm `public bool ResumeAutoOnRelog = false;` (mặc định tắt; `Clone()` dùng `MemberwiseClone()` tự sao chép).
   - `LoginProfileStore.Load` (dòng 91): đọc `case "ResumeAutoOnRelog": cur.ResumeAutoOnRelog = v == "1"; break;` (file `bin\KL3DAuto.accounts` cũ không có trường này mặc định `false`).
   - `LoginProfileStore.Save` (dòng 115): ghi `ResumeAutoOnRelog=0/1` vào cuối mỗi bản ghi (sau `AutoRelog=`), giữ nguyên hoàn toàn `Pass` / DPAPI `Protect`/`Unprotect`.
2. **`src/KL3DAuto.Gui/GLogin.cs`**:
   - `GLRun` (dòng 40–43): thêm `PendingResume`, `PendingResumeChar`, `ResumeReadySince`.
   - `GLoginManager` (dòng 56, 65–67): thêm `public Action<int> ResumeRow;`, hằng `RESUME_WAIT_MS = 10000`, và `Dictionary<string, bool> _wasAutoByChar` (không phân biệt hoa thường) nhớ trạng thái `IsAutoEnabled` gần nhất theo tên nhân vật trước khi rớt.
   - `StopAll` / `BeginLogin` / `Stop` (dòng 127, 141, 472): xoá cờ chờ `PendingResume` / `PendingResumeChar` / `ResumeReadySince`.
   - `EnterPlaying` (dòng 425–453): chỉ đặt `PendingResume = true` khi `r.Relogs > 0 && r.Profile != null && r.Profile.ResumeAutoOnRelog` và `_wasAutoByChar[acc.CharName] == true`. Lần đăng nhập đầu (`r.Relogs == 0`) hoặc trước khi rớt đang Tạm dừng thì giữ nguyên Tạm dừng và ghi log cũ.
   - `TickPlaying` (dòng 353–399):
     - Khi `PendingResume == false`: cập nhật liên tục `_wasAutoByChar[acc.CharName] = acc.IsAutoEnabled` (để kể cả khi game tắt hẳn và `TickCore` gỡ `acc` trước `_glogin.Tick()`, trạng thái trước khi rớt vẫn được giữ nguyên).
     - Khi `PendingResume == true`: chờ `acc.HasLoadedSavedProfile && acc.Mem != null && acc.Mem.IsCoreInjected()`, bắt đầu đếm `10 s` (`RESUME_WAIT_MS`), hết `10 s` gọi `ResumeRow(acc.Pid)` và ghi log `[<profile>] Đăng nhập lại xong, tự chạy tiếp auto (trước khi rớt đang chạy).`. Nếu người chơi tự tích trước hoặc đổi nhân vật khác thì huỷ chờ.
   - `LoginProfileEditForm` (dòng 769, 814–816, 830, 905): thêm `_chkResumeAuto` (`"Đăng nhập lại do rớt thì tự chạy tiếp auto"`, mặc định tắt) ngay dưới `_chkRelog`, nạp/lưu với `p.ResumeAutoOnRelog`.
3. **`src/KL3DAuto.Gui/MainForm.cs`**:
   - `InitGLogin` (dòng 5018): nối `ResumeRow = GLoginResumeRow`.
   - `GLoginResumeRow(int pid)` (dòng 5359–5371): đặt `acc.IsAutoEnabled = true`, gọi `ResetTempMemory(acc, "bat")`, và tích lại `row.Checked = true` (bọc `_suppressPauseLog = true` để không đổi vùng chọn nhân vật đang chỉnh và không ghi log trùng).

### Sửa phụ SAFE-01 (46c)
- **`src/KL3DAuto.Gui/MainForm.cs`** — `IsIdleWhitelisted` (dòng 5038–5046): tiền tố `TT_DOI_` chỉ trả `true` khi `status.IndexOf('+') < 0` (khi có `+` là Khai khoáng/Hái dược chạy kèm, phần sau `+` vẫn bị giám sát đứng im).
- **`SUA_LOI/THAY_DOI_VA_SUA_LOI.md`**: thêm 1 dòng ghi chú sửa phụ cuối mục `46c` và thêm mục `46d. [SAFE-02]` ở cuối file.

---

## 2. Kết quả kiểm tra module Lua (`lua/modules/*.lua`)

*(Chỉ đọc toàn bộ 12 module trong `EnsureAutoLuaLoaded` + thư viện `kl_quest.lua`, không sửa file Lua nào.)*

| File | Module | Lưu/đọc lượt trong ngày từ file/`.ini`? | Tiến độ mất khi game tắt hẳn |
|---|---|---|---|
| `mod_thuong_nhan.lua` | Thương nhân | **CÓ** (`SaveState`/`LoadState` → `kl3d_tn_<tênNV>.txt`: `date`, `today`, `done`, `mode`, `origin`, `extra`, `cityGoods`, `sellM`) | **Mất `sessionTurns`** (số lượt của đợt hiện tại so với ô `Số lượt` về `0`; lượt ngày `todayTurns/8` vẫn giữ). |
| `mod_q12_to_chau.lua` | Q1/Q2/Q3 Tô Châu | **CÓ** (`MainForm.cs` lưu `Q12Dem=yyyy-MM-dd\|q1\|q2\|q3` trong `KL3DAuto.ini` → đẩy vào `ModQ12.Config.Dem1/2/3`) | Mất `ModQ12.State` tạm (`rounds`, `hetLuot`, `wait30pUntil`, `missCount`, `traRetry`); số vòng trong ngày và sổ Q vẫn giữ. |
| `mod_q_bang.lua` | Q Bang hội | **KHÔNG** | **Mất toàn bộ `ModQBang.State`**: cờ hết lượt từng chữ (`out`/`outLyDo`), chờ sau huỷ/nghỉ (`huyAt`/`rest`), chữ kẹt 15p (`stuck`), chữ thiếu món (`thieu`), câu thơ (`tho`), `cityScene`, `pb`. (Q đang giữ trong sổ Q vẫn đọc lại từ server.) |
| `mod_tang_bao_do.lua` | Tàng Bảo Đồ | **KHÔNG** | **Mất `State.rounds`** (về `0`, sẽ chạy lại đủ `SoVong`), `mapRounds`, `huyAt` (chờ 960 s sau huỷ), `cmdUsedAt`, `mobsBefore`. (Q `229020` đang giữ vẫn đọc lại từ sổ Q.) |
| `mod_ky_nang_song.lua` | Khai khoáng / Hái dược / Trồng trọt | **KHÔNG** (Khai khoáng/Hái dược chỉ lưu file tạm `%TEMP%\KL3DAuto_BocDangLay.txt` 25 s và `KL3DAuto_BocKhongToi.txt` 30p) | Không có bộ đếm ngày; **Trồng trọt mất** toàn bộ `TTState.slots` (`plantedAt`, `ripeAt`, `status`), `count`, `harvested`, `stopped`. |
| `mod_trung_ac.lua` | Trừng Ác (demo) | **KHÔNG** | Mất `State.rounds`, `misId` (Q đang nhận vẫn khớp lại theo từ khoá). |
| `mod_su_mon.lua` | Quest Sư Môn (demo) | **KHÔNG** | Mất `State.rounds` và `Mem.misId`. |
| `mod_cau_phuc.lua` | Cầu Phúc (demo) | **KHÔNG** | Mất `State.rounds`, `miss`, `phase`. |
| `mod_ky_cuoc.lua` | Kỳ Cuộc (demo) | **KHÔNG** | Không có đếm ngày; mất `State` (`inside`, `cx/cy`). |
| `mod_linh_thu.lua` | Linh Thú (demo) | **KHÔNG** | Không có đếm ngày; mất `State`. |
| `mod_ac_tac_ac_ba.lua` | Ác Tặc / Ác Bá | **KHÔNG** | Không có đếm ngày; mất `State` (`ab`, `tries`, `waitUntil`) và `Patrol`. |
| `mod_chinh_tuyen.lua` | Lv28–40 (demo) | **KHÔNG** | Không có đếm ngày; đọc tiến độ trực tiếp từ sổ Q (`KLQuest.ReadMissions`). |

*(Ngoài ra `kl_quest.lua` là hàm dùng chung, không lưu tiến độ.)*

---

## 3. CÂU HỎI CHO CLAUDE

1. **Vị trí lớp profile khác brief:** Brief ghi `LoginProfile` và `LoginProfileStore` nằm trong `GLogin.cs`, thực tế code đang tách riêng trong `src/KL3DAuto.Gui/LoginProfiles.cs`. Đã sửa trực tiếp `LoginProfiles.cs` (không đổi định dạng mật khẩu DPAPI).
2. **Câu log `EnterPlaying` khi sắp tự chạy tiếp:** Khi `wasRunning == true`, ở `EnterPlaying` mình đổi câu log vào game thành `[<profile>] Đã vào game: <CharName> (PID <pid>). Sẽ tự chạy tiếp auto sau 10 giây.` (thay vì câu `Auto để Tạm dừng, tích ô để chạy.`), rồi đủ 10 s sau nạp hồ sơ + Core thì ghi đúng câu trong spec `[<profile>] Đăng nhập lại xong, tự chạy tiếp auto (trước khi rớt đang chạy).`. Nếu muốn giữ nguyên câu cũ ở `EnterPlaying` thì báo để chỉnh lại.
3. **Sửa phụ `IsIdleWhitelisted` với `TT_DOI_...+<KNS>`:** Hiện theo đúng chỉ dẫn brief, mọi trạng thái bắt đầu bằng `TT_DOI_` có chứa `+` đều trả `false` (kể cả trường hợp hiếm `TT_DOI_0s+KNS_CHO_TINH_LUC`, vì thực tế khi còn đếm giây `TT_DOI_<n>s+...` đổi chuỗi mỗi giây nên chữ ký `IdleSig` vẫn thay đổi; chỉ khi `left` đứng ở `0s` + phần KNS kẹt cứng mới tính đứng im). Nếu muốn tách phần sau `+` để miễn riêng `KNS_CHO_TINH_LUC` khi chạy kèm thì báo để bổ sung.

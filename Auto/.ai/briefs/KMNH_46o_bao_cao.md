# Báo cáo thực hiện 46o: Kinh Mạch Nghịch Hành

## 1. Các file và dòng đã sửa

### 1.1 `lua/gauto_adapter.lua`
- **Dòng 247–260:** Thêm hàm public `GAutoAdapter.BuffList()` ngay sau `GAutoAdapter.DispelRide()`.
  - Dùng `BuffGuarded`, `BuffCount`, `BuffText` sẵn có (giới hạn vòng lặp tối đa 64 buff).
  - Trả bảng `{ { tip = t, icon = ic }, ... }`, hoặc `nil` nếu `BuffGuarded` trả `nil` (đọc buff bị tắt).

### 1.2 `lua/kl3d_ui_helpers.lua`
- **Dòng 1393–1619:** Thêm cụm hàm KMNH và hàm public `KL3DUI.KMNHStep(mpBelow, hpAbove, nowMs)` ngay sau `KL3DUI.CastBuffKey`.
  - Trạng thái phiên lưu trong `KL3DUI._kmnh`.
  - `HasSkillDefId(skillId)` (dòng 1398–1417): hàm local duyệt `EnumAction(i, "skill")` so `GetDefineID()` theo mẫu `FindAndCastSkill`, không gọi `DoAction`; cache 60 s trong `KmnhHasSkill` (dòng 1419–1428).
  - `KmnhReadBuffs()` (dòng 1430–1436): gọi `GAutoAdapter.BuffList()` trong `pcall`, trả `nil` nếu không có hoặc đọc buff tắt.
  - `KmnhInThuyDon(buffs, tdIcon)` (dòng 1438–1451): khớp icon đã học `tdIcon` hoặc tooltip (`GL`) chứa `"thủy độn"` / `"thuy don"` (`KMNH_TD_KEYS = K{ "thủy độn", "thuy don" }`).
  - `KmnhFormatBuffs(buffs)` (dòng 1453–1466): rút gọn danh sách buff dạng `icon|tooltip` để log khi không thấy icon mới sau 7 s.
  - `KL3DUI.KMNHStep(mpBelow, hpAbove, nowMs)` (dòng 1468–1619): bọc toàn bộ thân trong `pcall`, lỗi trả `"KMNH_LOI|..."`, luôn gán `__KL3D_OUT` và `return`.
    - Bỏ qua (`""`) khi: `st.off`, chết (`IsDead`), mở hội thoại NPC (`NpcDialogOpen`), cưỡi ngựa (`IsMounted`), `mpPct <= 0`, `mpPct >= mpBelow`, `hpPct <= hpAbove`.
    - So khí sau lần bấm 447 trước (`>= 1,5 s` và `<= 15 s`): khí tăng (`> prevMp + 0.1`) thì `fails = 0`; không tăng thì `fails = fails + 1`, đạt `>= 2` thì đặt `restUntil = nowMs + 30000`, `fails = 0`, trả `"KMNH_KHI_KHONG_TANG"`.
    - Thiếu 447: đặt `st.off = true`, trả `"KMNH_THIEU_447"` một lần.
    - Chờ 7 s (`tdUntil`) sau khi bấm 446: hết 7 s học icon mới (`st.tdIcon`, log 1 lần); không có icon mới thì đặt `st.noAutoTd = true` và log danh sách buff rút gọn.
    - Nghỉ (`restUntil > nowMs`): trả `""`.
    - Kiểm Thủy Độn: `BuffList()` trả `nil` → không bao giờ bấm 446, log 1 lần `"không đọc được buff, không tự bật Thủy Độn"`, chỉ dùng 447; chưa ở Thủy Độn và được phép tự bật → kiểm 446 (thiếu thì đặt `noAutoTd = true`, trả `"KMNH_THIEU_446"` một lần), qua 30 s từ lần bấm 446 trước thì chụp icon, gọi `FindAndCastSkill(nil, 446, nil, nowMs)`, đặt `tdUntil = nowMs + 7000`, trả `"KMNH_BAT_THUY_DON"`.
    - Bấm 447 khi `Ready("kmnh", nowMs, 1500)`: gọi `FindAndCastSkill(nil, 447, nil, nowMs)`, `Mark("kmnh", nowMs)`, lưu `lastMp`/`lastCastAt`, trả `"KMNH_DUNG|khi=x%"`.

### 1.3 `src/KL3DAuto.Gui/MainForm.cs`
- **Dòng 66–67:** Khai báo `_cboxKMNH`, `_numKMNHKhi`, `_numKMNHMau`.
- **Dòng 700–711 (`BuildTabTongHop`, `grpPet`):** Thêm vào CUỐI `grpPet.Controls` trên hàng dưới cùng (`y=71..74`, `x=208..404`, không tràn bề rộng 416): `_cboxKMNH` ("KMNH", mặc định tắt), `lblKMNHKhi` ("Khí<"), `_numKMNHKhi` (mặc định 70, 1..99), `lblKMNHMau` ("Máu>"), `_numKMNHMau` (mặc định 70, 1..99), gắn tooltip cho cả 3 ô đúng spec.
- **Dòng 2814 (`SwitchProfile`):** Thêm `if KL3DUI then KL3DUI._kmnh = nil end` khi đổi nhân vật.
- **Dòng 3643–3644 (`AccountRuntimeConfig`), 3713–3715 (`ReadConfigFromUi`), 3948–3950 (`ReadConfigFromDict`):** Thêm `KMNH`, `KMNHKhi`, `KMNHMau` (đọc/ghi theo hồ sơ từng nhân vật qua `_controlKeys` tự động).
- **Dòng 4579–4614 (`TickAccount`, ngay trước khối `1. Tự ăn máu / mana / máu pet`):** Khi `cfg.KMNH && (_tickCount % 3 == 0)`, đảm bảo nạp `AutoLua` nếu chưa nạp (`EnsureAutoLuaLoaded` để có `GAutoAdapter.BuffList`), gọi `QueryLua("if KL3DUI and KL3DUI.KMNHStep then KL3DUI.KMNHStep(X, Y, now) end")`, ánh xạ mã kết quả sang log `[KMNH][tên] ...` đúng mục 4 spec.

### 1.4 `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
- **Cuối file:** Thêm mục `46o. [KMNH]`.

## 2. Tuân thủ quy tắc
- **Lua 5.0.1:** Không dùng `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, backslash trong chuỗi, biến `L[`; dùng `table.getn`, `string.find`, `string.sub`, `string.len`.
- **C# .NET 4.0:** Không dùng `?.`, `$""`, `nameof`.
- Không sửa file nào khác ngoài 4 file trong brief, không gửi gói, không chạy lệnh terminal.

## 3. Câu hỏi / Lưu ý cho bước review & kiểm thử
1. Trong `TickAccount`, khối KMNH có gọi `if (!acc.LuaBootstrapped) EnsureAutoLuaLoaded(acc);` để bảo đảm `GAutoAdapter.BuffList()` đã nạp kể cả khi nhân vật chỉ bật Đánh quái (không bật module nào). Nếu không muốn tự nạp cả `AutoLua` chỉ vì KMNH, có thể bỏ dòng đó (khi `GAutoAdapter` chưa nạp thì `KMNHStep` vẫn an toàn: log 1 lần "không đọc được buff, không tự bật Thủy Độn" và chỉ bấm 447).
2. Chuỗi trả về của bước 6 đang dùng ASCII `"KMNH_DUNG|khi=" .. mpInt .. "%"` (tránh lệch mã VISCII/UTF-8 khi test thuần Lua), phía C# tách phần sau `=` để log `"dùng Kinh Mạch Nghịch Hành (khí x%)"` đúng spec.

# Báo cáo SM-02g: bỏ sid hụt 3 lần + log kết quả lạ + changelog 46u

Chỉ sửa `lua/modules/mod_su_mon.lua` và `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, tạo báo cáo `.ai/briefs/SM02g_bao_cao.md` (không chạy lệnh terminal, không sửa `LootClose`, không sửa file khác, không commit).

## Các thay đổi

| Mục brief | Vị trí (`file:dòng`) | Nội dung |
|---|---|---|
| Hàm phụ `BumpGatherSidMiss(qs, sid)` | `lua/modules/mod_su_mon.lua:1358-1372` | Dùng `qs.gSidMiss = qs.gSidMiss or {}`, cộng số lần hụt cho `sid`. Đủ `>= 3` => đặt `qs.gBadSid[sid] = true`, xoá `qs.gTarget = nil` nếu đang nhắm `sid` đó, log `"[SM] bo diem sid=<sid> (hut 3 lan)"`, trả `true`. |
| Gọi `BumpGatherSidMiss` trong `RecordGatherMiss` | `lua/modules/mod_su_mon.lua:1374-1403` (dòng gọi: `1391-1393`) | Giữ nguyên logic `GatherBad` (2 `sid` khác nhau cùng `d0` hụt khi chưa biết `GatherType`), sau đó gọi `BumpGatherSidMiss(qs, pk.sid)`. Nếu đã đủ 3 lần thì `return` sớm (tránh log trùng thông báo `qua 15 s chua nhat duoc`). |
| 2 chỗ gọi `RecordGatherMiss` | `lua/modules/mod_su_mon.lua:1494` (`THAO_TAC` quá 3 s không state 8 / không bảng), `lua/modules/mod_su_mon.lua:1539` (`DEM` túi không tăng) | Cả 2 chỗ đều đi qua `RecordGatherMiss` nên đều tăng `qs.gSidMiss[pk.sid]`. |
| Xoá `qs.gSidMiss[pk.sid]` khi nhặt thành công | `lua/modules/mod_su_mon.lua:1536` | Trong `DEM` khi `cnt > pk.cnt0`: thêm `if qs.gSidMiss then qs.gSidMiss[pk.sid] = nil end`. |
| Log kết quả `KL3D_TripperActive` lạ thưa 5 s | `lua/modules/mod_su_mon.lua:1681-1701` | Thêm `isKnown` kiểm tra `OK` / `BUSY` / `NOTFOUND` / `BADTYPE`. Giữ giãn log `BUSY` tối thiểu 2 s (`qs.gLastBusyLogAt`). Với kết quả lạ (`not isKnown`): giãn log `"[SM] bam diem ..."` tối đa 1 lần / 5 s qua `qs.gLastUnkLogAt` (có xử lý `nowMs < lastAt`). |
| Tính hụt cho kết quả lạ tối đa 1 lần / 5 s mỗi `sid` | `lua/modules/mod_su_mon.lua:1728-1736` | Dùng `qs.gSidUnkAt[best.sid]`: nếu `nil` hoặc `nowMs < lastUnk` hoặc `nowMs - lastUnk >= 5000` thì cập nhật `nowMs` và gọi `BumpGatherSidMiss(qs, best.sid)` (cùng bộ đếm `qs.gSidMiss`, cùng ngưỡng 3 => `gBadSid`, trả `"SM_TT_TIM"` khi bỏ điểm, không đụng `GatherBad`). Chưa tới 5 s hoặc chưa đủ 3 lần thì trả `"SM_TT_CHO"`. |
| Changelog `### 46u. [SM-02f] ...` | `SUA_LOI/THAY_DOI_VA_SUA_LOI.md:3042-3054` | Thêm mục cuối theo định dạng các mục trước, mô tả đầy đủ cả SM-02f (máy trạng thái `THAO_TAC`/`BANG`/`DEM`, bỏ lọc `abil` chỉ xếp ưu tiên, đồng hồ 15 s chỉ tính khi đứng `<= 2.5` và dừng khi có `gPick`, log danh sách `R` lại mỗi 60 s khi `sid` đổi tối đa 10 lần/Q, log `[SM] bam diem`/`[SM] nhat sid`) và SM-02g (bỏ `sid` hụt 3 lần, log/đếm hụt kết quả lạ thưa 5 s). Ghi chú rõ chưa có hàm đóng bảng Vật phẩm (`LootClose`). |

## Kiểm tra cú pháp Lua 5.0.1 (rà tay)
- Không chạy terminal theo yêu cầu brief, chưa chạy `luac` 5.0.1 / giả lập.
- Đã rà toàn bộ các đoạn sửa trong `lua/modules/mod_su_mon.lua`:
  - Không dùng `#`, toán tử `%`, `string.gmatch`/`string.match`, `...`, `s:method()`, `L[`, dấu `\` trong chuỗi.
  - Đã đối chiếu cân đủ `if`/`elseif`/`else`/`function`/`end`.
- Lưu ý trong lúc sửa `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: lần `edit_file` đầu tiên bị khớp chuỗi `Kiểm tra` ở cuối cả 46r, 46s, 46t; đã xoá ngay 2 bản dư sau 46r và 46s, kiểm lại bằng `read_file` xác nhận `### 46u.` chỉ nằm duy nhất ở cuối file (`3042-3054`).

## CAU HOI CHO CLAUDE
1. **Giãn log kết quả lạ (`qs.gLastUnkLogAt`)**: hiện dùng chung toàn Q (tối đa 1 dòng `[SM] bam diem ...` / 5 s cho mọi kết quả lạ) trong khi đếm hụt dùng theo từng `sid` (`qs.gSidUnkAt[best.sid]`, tối đa 1 lần / 5 s mỗi `sid`). Nếu muốn log theo từng `sid` (1 dòng / 5 s mỗi `sid`) thì đổi `qs.gLastUnkLogAt` sang bảng theo `best.sid`.
2. **Làm sạch `qs.gSidUnkAt[pk.sid]` khi nhặt thành công**: hiện chỉ xoá `qs.gSidMiss[pk.sid] = nil` theo đúng brief, giữ `qs.gSidUnkAt` để tránh lỗi lạ thoáng qua ngay sau khi nhặt bị tính sớm trong vòng 5 s.
3. **`KL3DUI.LootClose()`**: vẫn để nguyên chưa làm theo brief; khi cần có thể bổ sung sau cùng đợt kiểm trong game.

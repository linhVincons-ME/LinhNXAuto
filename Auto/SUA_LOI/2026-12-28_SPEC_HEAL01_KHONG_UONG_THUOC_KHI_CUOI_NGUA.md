# HEAL-01: Không uống thuốc khi đang cưỡi ngựa

- Ngày: 28/12/2026. Sandy yêu cầu và đã thử tay trong game.
- Nền: nhánh `test/kt01-kiem-thu-va-don-code` (sau ITEM-01).
- Claude viết đặc tả, testcase và duyệt. agy sửa code.

## 1. Bằng chứng
- Sandy tự bấm bình Kim Đan Hồ Lô: **đứng đất** thì máu tăng, số trên bình giảm; **cưỡi ngựa** thì máu không tăng.
- Log 20-27/12, số lần Auto dùng thuốc máu (trạng thái ngựa suy ra từ dòng "Len ngua" / "Xuong ngua" gần nhất):

| Trạng thái | Tổng | Bị ghi không có tác dụng |
|---|---|---|
| Cưỡi ngựa | 7.512 | 7.376 |
| Đứng đất | 203 | 123 |

- Mỗi lần hỏng, `VerifyUse` đổi sang cách bấm khác, nên cách đúng đã tìm được cũng bị bỏ. Có đợt thử 1.720 lần trong 80 phút.
- Đồ ăn thú cũng làm đổi cách bấm: `VerifyUse` không đo được tác dụng lên thú, chỉ xem số lượng.

## 2. Quyết định của Sandy
Đang cưỡi ngựa thì không bấm thuốc và không đổi cách bấm. Xuống ngựa mà máu còn thấp thì uống ngay. **Không** tự xuống ngựa để uống.

## 3. Sửa

### 3.1. `lua/kl3d_ui_helpers.lua`, `KL3DUI.AutoEat`
- Sau khối `ItemWindowOpen`, thêm `local mounted = KL3DUI.IsMounted()`. `IsMounted` khai báo phía dưới file nhưng là trường của `KL3DUI` nên gọi được lúc chạy.
- Tách `needHp`, `needMp` (đang tính trong khối cửa hàng) lên trước khối đó để dùng chung, không tính hai lần.
- Khi `mounted`: bỏ qua khối thuốc máu và khối thuốc mana, kể cả `force`. **Không** `Mark("hp")` hay `Mark("mp")`, để xuống ngựa là uống ngay.
- Khi `mounted` và (`needHp` hoặc `needMp`): nếu `Ready("eatmount", nowMs, 300000)` thì `Mark` và ghi `GAutoAdapter.Log` (kiểm tra tồn tại) câu "Đang cưỡi ngựa: chờ xuống ngựa mới uống thuốc".
- Khối đồ ăn thú giữ nguyên: chưa có bằng chứng game chặn đồ ăn thú khi cưỡi ngựa.
- Cuối hàm: nếu `force`, `mounted`, có `needHp` hoặc `needMp`, và `out` rỗng thì `__KL3D_OUT = "MOUNTED"`; còn lại như cũ.

### 3.2. `lua/kl3d_ui_helpers.lua`, `KL3DUI.VerifyUse`
Nhánh `worked` giữ nguyên. Nhánh hỏng (`elseif p.m == KL3DUI._useMethod`) chỉ được tính khi:
- không đang cưỡi ngựa (`not KL3DUI.IsMounted()`); và
- không phải (`kind == "pet"` và `KL3DUI._useConfirmed`).

Ngoài hai trường hợp đó, đếm và đổi cách như cũ.

### 3.3. `src/KL3DAuto.Gui/MainForm.cs`, nút "Hồi phục"
Nếu `used == "MOUNTED"` thì ghi "Đang cưỡi ngựa, xuống ngựa rồi mới uống được thuốc." Hai câu cũ giữ nguyên cho các trường hợp còn lại.

### 3.4. Vì sao dùng Lua
Chỉ thêm điều kiện chặn trước đoạn dùng thuốc đang có. Trạng thái ngựa đọc bằng `GetMountID()` của chính game. Không cần hàm mới trong Core.

## 4. Quy tắc
Lua 5.0.1: không dùng `#`, `%`, `gmatch`, `match`, `...`, `s:method()`, dấu gạch chéo ngược trong chuỗi, tên biến `L`. Giữ CRLF và bảng mã. Không định dạng lại chỗ khác.

## 5. Testcase
| Mã | Điều kiện | Mong đợi |
|---|---|---|
| LUA-HEAL-01 | Cưỡi ngựa, máu và mana thấp | Không dùng món nào |
| LUA-HEAL-02 | Xuống ngựa ngay nhịp sau | Uống ngay |
| LUA-HEAL-03 | Cưỡi ngựa, bấm nút "Hồi phục" | Không dùng, trả `MOUNTED` |
| LUA-HEAL-04 | Uống lúc đứng đất rồi lên ngựa trước khi kiểm tra | Giữ nguyên cách bấm |
| LUA-HEAL-05 | Đứng đất, đồ ăn thú không giảm số lượng 5 lần | Giữ nguyên cách bấm đã xác nhận |
| LUA-HEAL-06 | Đứng đất, thuốc máu hỏng 3 lần | Vẫn dò cách khác như cũ |
| LUA-HEAL-07 | `GetMountID` trả 0 / -1 / không có hàm | Cưỡi / đứng đất / đứng đất |

## 6. Còn lại
- 123 lần hỏng khi đứng đất chưa giải thích hết. Có thể do đang bị đánh nên máu không tăng, hoặc log thiếu lần lên ngựa tay.
- "Dùng item theo thời gian" khi cưỡi ngựa: chưa biết game có chặn không, nên giữ nguyên.
- Bản sửa chưa chạy thử trong game.

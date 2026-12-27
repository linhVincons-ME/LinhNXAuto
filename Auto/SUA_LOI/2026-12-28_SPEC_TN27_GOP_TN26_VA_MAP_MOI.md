# TN-27: Gộp TN-26 và map Mạn Đà, Đường Môn vào nhánh chung

- Ngày: 28/12/2026. Sandy: "gộp vào luồng TN và xử lý đồng thời".
- Nền: nhánh `test/kt01-kiem-thu-va-don-code` (FIX-27, KEY-01, PB-01, ITEM-01, HEAL-01).
- Nguồn gộp: thay đổi chưa commit trong thư mục `Auto` trên máy: TN-26 (28/12 04:14) và 47h bản sửa map (28/12 01:31).
- Claude gộp ba chiều, viết đặc tả, testcase và duyệt. agy xử lý chỗ xung đột.

## 1. Kết quả gộp tự động
| File | Xung đột |
|---|---|
| `gauto_adapter.lua`, `kl_map_graph.lua`, `kl_quest.lua`, `mod_su_mon.lua` | Không |
| `mod_thuong_nhan.lua` | 1 chỗ: xử lý mua hụt, FIX-27 F4.1 và TN-26 cùng chèn sau `st.buyMiss = (st.buyMiss or 0) + 1` |
| `mod_ac_tac_ac_ba.lua` | 1 chỗ: PB-01 đã chuyển `SECT_KEYS` sang `KLQuest.SECT_KEYS` |

## 2. Sửa

### 2.1. `mod_thuong_nhan.lua`, chỗ xung đột (giữ CẢ HAI phần, đúng thứ tự)
1. Trước tiên là khối FIX-27 F4.1: ghi dòng "Thương nhân: mua hụt ...". Log phải có cả khi trả phiếu sớm.
2. Tiếp theo là khối TN-26: tại thành nhà, túi rỗng, `cash >= minNeed`, `buyMiss >= 2` thì trả phiếu, `return "TN_TRA_PHIEU_MIN"`.
3. Sau đó là FIX-27 F4.2 (đóng cửa hàng chờ 5/10/20/30 giây), giữ nguyên.

Lý do thứ tự: đủ tiền trả phiếu thì trả luôn, không chờ 5-30 giây của F4.2. Các trường hợp còn lại vẫn chờ như FIX-27.

### 2.2. `mod_thuong_nhan.lua`, chờ kiểm chứng tiền không được treo
Khối `if st.sellProbe then`: điều kiện hết hạn hiện là `nowMs >= sp.at and (nowMs - sp.at) >= 1800`. Khi đồng hồ lùi (`nowMs < sp.at`) thì trả `TN_BAN_KIEM_CHUNG` mãi. Đổi thành `nowMs < sp.at or (nowMs - sp.at) >= 1800`.

### 2.3. `mod_thuong_nhan.lua`, trạng thái cửa hàng của TN-26 dọn ở một chỗ
Bốn trường `shopOpenedAt`, `sellProbe`, `sellVerifiedAt`, `sellFreshChecked` không được sót khi bắt đầu lại module. Trong `ModThuongNhan.ResetTam()`, đặt cả bốn về `nil`. Không đổi các chỗ khác.

### 2.4. `mod_thuong_nhan.lua`, phiên bản
`ModThuongNhan.TN_VER = "TN-27 gop TN-26 + FIX-27 (28/12)"`.

### 2.5. `mod_ac_tac_ac_ba.lua`, chỗ xung đột
Giữ phần nhánh (`PruneAbNews`). Bỏ `SECT_KEYS` và `GetNowHM` của bản kia, vì cả hai đã nằm trong `kl_quest.lua`.

### 2.6. Đường Môn 495, Mạn Đà 184 trong phần PB-01 mới thêm
- `kl_quest.lua`, `KLQuest.SECT_KEYS`: Đường Môn `521` thành `495`; Mạn Đà `-1` thành `184`, bỏ chú thích "chưa rõ scene".
- `mod_ac_tac_ac_ba.lua`: khoá `[521]` ở hai bảng điểm thành `[495]`. Giữ nguyên toạ độ.
- Không đụng `gauto_specs_data.lua` (dữ liệu xuất từ GAuto) và `GAutoAdapter.KL_SECT[521] = nil`.

### 2.7. `MainForm.cs`, Đường Môn trên giao diện (bổ sung đợt 2)
- `AcBaPhaiMap`: số `521` thành `495`. Nếu để 521, chọn phái Đường Môn trong Ác Bá sẽ không khớp với Lua.
- Danh sách map: dòng `"521 - Đường Gia Bảo"` thành `"495 - Đường Gia Bảo"`, giữ nguyên vị trí.

## 3. Quy tắc
Lua 5.0.1: không dùng `#`, `%`, `gmatch`, `match`, `...`, `s:method()`, dấu gạch chéo ngược trong chuỗi, tên biến `L`. Giữ kiểu xuống dòng và bảng mã. Không định dạng lại chỗ khác. Không còn dấu `<<<<<<<`, `|||||||`, `=======`, `>>>>>>>`.

## 4. Testcase
| Mã | Điều kiện | Mong đợi |
|---|---|---|
| LUA-TN-01 | Thành nhà, túi rỗng, đủ tối thiểu, mua hụt 2 lần | Ghi log mua hụt, trả phiếu, không chờ |
| LUA-TN-02 | Thành nhà, chưa đủ tối thiểu, mua hụt 3 lần | Chờ 5 giây như FIX-27 |
| LUA-TN-03 | Thành bạn, đủ tối thiểu, mua hụt 3 lần | Chờ 5 giây, không trả phiếu |
| LUA-TN-04 | Bán thăm dò, tiền nhận đủ | Bán tiếp các món còn lại |
| LUA-TN-05 | Bán thăm dò, tiền nhận thấp | Dừng bán, mở lại cửa hàng |
| LUA-TN-06 | Đang chờ kiểm chứng thì đồng hồ lùi | Không treo |
| LUA-TN-07 | Chiều về, túi rỗng, đủ tối thiểu | Trả phiếu |
| LUA-MAP-01 | Các bảng map phái mới | Đường Môn 495, Mạn Đà 184 ở mọi bảng, không còn 521 |

## 5. Còn lại
- Người đã lưu map "521 - Đường Gia Bảo" trong cấu hình phải chọn lại.
- NPC giao Q Sư Môn của phái Mạn Đà chưa xác minh.
- Toạ độ boss Đường Môn lấy từ iAuto, chưa đối chiếu trong game.

# SM-02g: bỏ sid hụt 3 lần + log kết quả lạ + changelog 46u

Tiếp SM-02f (đọc .ai/briefs/SM02f_nhat_bang_vat_pham.md và SM02f_bao_cao.md). Lua 5.0.1: không #, %, gmatch/match, ..., s:method(), backslash trong chuỗi. Không chạy terminal, không commit.
Chỉ sửa: lua/modules/mod_su_mon.lua (WorkType6 / RecordGatherMiss) và SUA_LOI/THAY_DOI_VA_SUA_LOI.md. Báo cáo: .ai/briefs/SM02g_bao_cao.md (có mục CAU HOI CHO CLAUDE nếu cần).

## Lỗi
Một sid mà lần nào KL3D_TripperActive cũng trả "OK" nhưng vẫn hụt (THAO_TAC 3 s không state 8/không bảng, hoặc DEM túi không tăng) thì đồng hồ 15 s không bao giờ chạy (gPick đặt lastAt = nil) => Auto bấm mãi đúng sid đó tới hết 20 phút.

## Sửa
1. Mỗi sid đếm số lần hụt: qs.gSidMiss = qs.gSidMiss or {}; mỗi lần hụt (cả 2 chỗ gọi RecordGatherMiss) cộng qs.gSidMiss[sid]. Đủ 3 lần => qs.gBadSid[sid] = true, qs.gTarget = nil nếu đang nhắm sid đó, log "[SM] bo diem sid=.. (hut 3 lan)". Nhặt thành công (túi tăng) => xoá qs.gSidMiss[sid].
2. Kết quả KL3D_TripperActive lạ (không phải OK/BUSY/NOTFOUND/BADTYPE): log "[SM] bam diem ..." thưa tối đa 1 lần/5 s (không log mỗi tick), và tính là 1 lần hụt cho sid đó (cùng bộ đếm qs.gSidMiss, cùng ngưỡng 3 => gBadSid). Để không đếm 3 lần trong 3 tick liền, chỉ tính hụt do kết quả lạ tối đa 1 lần/5 s mỗi sid.
3. KHÔNG làm LootClose lần này.
4. Thêm mục cuối SUA_LOI/THAY_DOI_VA_SUA_LOI.md theo đúng kiểu các mục trước: "### 46u. [SM-02f] ..." mô tả cả 46u: Q Sư Môn loại 6 bấm điểm -> máy trạng thái THAO_TAC/BANG/DEM (chờ "Đang thao tác" state 8, bảng Vật phẩm LootPacket_Env, KL3DUI.PickAll tối đa 3 lần, đếm túi sau 1.5 s, học GatherType); bỏ điều kiện abil (chỉ xếp ưu tiên); đồng hồ 15 s chỉ tính khi đứng gần <= 2.5 và dừng khi đang nhặt; log danh sách R lại mỗi 60 s khi sid đổi (tối đa 10 lần/Q); log "[SM] bam diem"/"[SM] nhat sid"; và phần sửa này (bỏ sid hụt 3 lần, log kết quả lạ thưa 5 s). Ghi chú: chưa có hàm đóng bảng Vật phẩm.

## Kiểm
Ghi file:dòng từng chỗ trong báo cáo.

# SM-02f: Q Sư Môn loại 6: bấm điểm -> chờ "Đang thao tác" -> bảng Vật phẩm -> Nhặt hết

Changelog: 46u (cuối SUA_LOI/THAY_DOI_VA_SUA_LOI.md). Lua 5.0.1: không #, %, gmatch/match, ..., s:method(), backslash trong chuỗi. Không chạy terminal, không commit. Chỉ sửa lua/modules/mod_su_mon.lua (WorkType6 và hàm phụ của 46t). Báo cáo: .ai/briefs/SM02f_bao_cao.md.

## Sandy làm tay (ảnh 19/12 16:53, Núi Võ Đương)
1. Bấm vào vật trên đất (điểm thu thập, hiện tên khi rê chuột).
2. Thanh "Đang thao tác" chạy vài giây (action state 8).
3. Mở bảng "Vật phẩm" (LootPacket_Env) có dòng "Võ Đương Thủ Ô" và nút "Nhặt hết".
4. Bấm "Nhặt hết" => vật vào túi.
Sandy: Auto phải nhận đúng vật, bấm vào và nhặt.

## Lỗi của 46t
- Chưa biết mã thì chỉ lấy điểm có abil <= 0. Log 16:40: map 12 chỉ có 1 điểm R: sid=8943 (102.2,130.5) a=26 d0=582 => bị loại, rất có thể đó chính là điểm Võ Đương Thủ Ô. BỎ điều kiện abil (abil chỉ dùng để xếp ưu tiên: abil <= 0 trước, rồi tới abil > 0).
- Sau khi bấm chỉ chờ 8 s rồi đếm túi; không mở bảng Vật phẩm, không Nhặt hết => túi không bao giờ tăng.

## Sửa
Thay bước "sau khi bấm" bằng máy trạng thái trong qs.gPick = { sid, d0, cnt0, at, phase }:
- phase "THAO_TAC": sau khi KL3D_TripperActive trả "OK": chờ tới khi action state (KL3D_ActionState) == 8 rồi hết 8, hoặc KL3DUI.LootOpen() == true. Tối đa 15 s; không thấy state 8 trong 3 s đầu mà cũng không có bảng => coi như bấm hụt (miss).
- phase "BANG": KL3DUI.LootOpen() true => gọi KL3DUI.PickAll() (tối đa 1 lần/1 s, tối đa 3 lần). Bảng đóng hoặc sau 3 lần => phase "DEM".
  Không thấy bảng trong 3 s sau khi hết state 8 => cũng sang "DEM" (có thể vật vào thẳng túi).
- phase "DEM": chờ 1.5 s rồi đếm CountBagByDefId(v6): tăng => ModSuMon.GatherType[itemId] = d0 (log "[SM] hoc ma diem thu thap ..."), xoá gPick, sang vật tiếp. Không tăng => miss như 46t (2 sid khác nhau cùng d0 hụt => GatherBad), và nếu bảng Vật phẩm vẫn mở thì đóng nó (hàm đóng có sẵn nếu có, không thì bỏ qua).
- Trong cả 3 phase: không ra lệnh chạy, không lên ngựa, không bật auto train. Trả "SM_TT_NHAT" / "SM_TT_CHO".
- Log mỗi lần bấm: "[SM] bam diem sid=.. d0=.. a=.. (x,y) => <kết quả TripperActive>" và kết thúc: "[SM] nhat sid=.. => tui <cnt0> -> <cnt1>".
- Đồng hồ 15 s bỏ điểm (gBadSid): chỉ bắt đầu tính khi đã đứng gần điểm (<= 2.5), không tính lúc đang chạy tới; và dừng khi đang có gPick.
- Danh sách R log lần đầu vào map: nay log lại mỗi 60 s nếu danh sách sid thay đổi (để thấy điểm mới mọc), tối đa 10 lần mỗi Q.

## Kiểm
Cú pháp Lua 5.0 mod_su_mon.lua. Ghi file:dòng từng chỗ trong báo cáo.

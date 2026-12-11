# REVIEW lần 3 (44x/44y/44z) – Claude, 11/12 22:3x
Đã kiểm: diff 4 file Lua + MainForm.cs/AccountContext.cs; luac -p OK cả 5 file; quét quy tắc Lua 5.0: KHÔNG có lỗi mới.
Build 22:29 có đủ thay đổi (Gui/Core/Bridge mới hơn mọi file nguồn). Changelog 44x–44z có.
Đạt: KET_CUNG (2 vòng tại chỗ <3 ô, xuống ngựa vòng 1, Q bang/TN dừng), B1 log chẩn đoán, B2 thử nói chuyện NPC khi kẹt lần 1,
B3 bỏ hệ số học sai, tách SCENE_SCALE_LEARNED, ModQBang.ResetTam giữ out/cityScene/citySpawn, ModThuongNhan.ResetTam giữ phiếu/lượt,
ẩn kiểu dời ra ngoài màn hình + khôi phục khi hiện/thoát, log Ẩn/Hiện, bỏ nén RAM định kỳ, Ngũ Thần Động tuần tra sau 60 s.

## Cần sửa
### R5-1 (QUAN TRỌNG) Dọn bộ nhớ tạm đang xoá ruộng đã trồng
KL3DUI.ResetTamThoi (kl3d_ui_helpers.lua ~2800) gọi ModKyNangSong.ResetTrongTrot() → slots về EMPTY, mất plantedAt/ripeAt.
Mỗi lần Bắt đầu/Dừng/tick ô Auto, Auto quên cây đang lớn (trồng đè / bỏ lỡ giờ thu). Ruộng là trạng thái THẬT, không phải tạm.
Sửa: thêm ModKyNangSong.ResetTrongTrotTam() chỉ xoá tt.last, tt.stopped, tt.hv, tt.verify, tt.fails=0, tt.talkTries=0,
tt.noReply=0, tt.pauseUntil; GIỮ slots, activeIdx. ResetTamThoi gọi hàm này thay cho ResetTrongTrot. Nút Reset riêng của Trồng trọt giữ nguyên.

### R5-2 (TRUNG BÌNH) Đo "game ngủ" sẽ báo sai
KL3DUI.HiddenSleepProbe (~2833): game Kiếm Long không có hàm Lua GetTickCount → rơi xuống os.clock() = thời gian CPU của tiến trình,
không phải đồng hồ vòng lặp game. Game bình thường cũng dùng < 50% một nhân → dòng "Game ngủ khi ẩn" sẽ hiện cả khi game chạy tốt.
Sửa: bỏ điều kiện dGame < dReal/2 trong MainForm.cs (TickAccount ~3725); chỉ báo "Game ngủ khi ẩn" theo act=2 mà vị trí không đổi 2 lần.
Đổi chữ log thành "cpu +X ms" để khỏi hiểu nhầm.

### R5-3 (NHỎ) CoreSelf trong log chẩn đoán không bao giờ có
KL3D_ListNpcs chỉ liệt kê CObject_PlayerNPC (dllmain.cpp ~1218), không có nhân vật mình → luôn rỗng. Bỏ đoạn đó (gauto_adapter.lua ~873-889)
hoặc để nguyên (vô hại).

Sau khi sửa: luac -p, Build_Auto.bat, ghi changelog 44z1.

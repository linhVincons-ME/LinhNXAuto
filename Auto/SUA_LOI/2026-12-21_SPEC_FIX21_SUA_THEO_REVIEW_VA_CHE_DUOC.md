# SPEC FIX-21: sửa theo review 21/12 và làm lại Chế Dược kiểu Trồng trọt

Nguồn: `2026-12-21_REVIEW_RA_SOAT_CODE_21_12.md` và yêu cầu của Sandy (21/12 14:57):
> "Sửa tất cả... chế dược cần thay đổi, tôi cần list chế giống như là trồng trọt, chọn vật phẩm và bấm chế là tới đúng vị trí được phép chế (nếu cần đúng vị trí)."

Chia làm 3 brief, chạy agy lần lượt:
- `.ai/briefs/FIX21a_core_nguoi_choi_va_lo.md` (C++ Core)
- `.ai/briefs/FIX21b_che_duoc_kieu_trong_trot.md` (Chế Dược)
- `.ai/briefs/FIX21c_loi_con_lai.md` (các lỗi còn lại)

---

## 1. Dữ liệu đã kiểm (Config.axp)

- `ability.txt`: chỉ **Chế dược (id 2)** cần "bàn phụ trợ" **ID 1 = lò luyện đan**, khoảng cách hợp lệ **5**. Câu mô tả trong game nói "cầm thảo dược đến lò luyện đan bên cạnh". 13 nghề môn phái (11-19, 52, 56, 58, 60) có bàn = -1 và khoảng cách = -1, nên **chế ở đâu cũng được**.
- `itemcompound.txt`: 289 công thức của 14 nghề. Mỗi lần chế mất **3000 ms**, tốn hoạt lực (cột 活力需求). Cột `index` chính là id công thức (PrescrId).
- Claude đã trích sẵn thành **`lua/data/che_duoc_recipes.txt`** (UTF-8). Mỗi dòng: `id|nghe|ten_nghe|cap|hoat_luc|tinh_luc|thoi_gian_ms|can_lo|ten`. Dòng đầu bắt đầu bằng `#` là chú thích.
- Exe game có RTTI `.?AVCTripperObject_Platform@@` (lò/bàn chế, cùng họ với Resource/Transport mà Core đang quét) và `.?AVCObject_PlayerOther@@` (người chơi khác).

## 2. Chế Dược mới (brief b)

Giao diện giống nhóm "Trồng trọt" trong panel Kỹ năng sống:
- Ô tích **"Chế Dược"**: là một module thật, nằm trong `AnyModuleOn`, cấu hình lưu theo nhân vật. Bỏ tích thì dừng.
- Combo **Nghề**: "Chế Dược" và 13 nghề môn phái, lấy từ file dữ liệu.
- Combo **Vật phẩm**: các công thức của nghề đang chọn, hiện `Tên (Cấp N, HL x)`, xếp theo cấp. Nút **"Đọc từ game"** đánh dấu ✓ các công thức nhân vật đã học (`ModCheDuoc.ListLearned`).
- **Số lượng** (0 = tới khi hết nguyên liệu hoặc hoạt lực).
- **Lò luyện đan** (chỉ hiện và chỉ dùng khi nghề = Chế Dược): `Thành` (combo như Trồng trọt), `X`, `Y`, nút **"Lấy lò"**. Đứng cạnh lò rồi bấm: Core tìm lò gần nhất (≤ 8) và lưu map + toạ độ của lò. Nếu Core không tìm được lò thì lưu vị trí nhân vật và log rõ.
- Hành vi khi chạy:
  1. Công thức `can_lo = 1`: nếu chưa ở map lò hoặc cách lò > 3 thì đi tới lò bằng `GAutoAdapter.MoveTo` (đi được khác map). Chưa lưu lò thì thử Core tìm lò quanh nhân vật trong map hiện tại; vẫn không có thì dừng với `CD_DUNG_CHUA_CO_LO`.
  2. Đứng yên, xuống ngựa nếu cần, rồi gọi chế 1 lần. Chờ hết trạng thái 8 hoặc tối thiểu `thoi_gian_ms + 800`.
  3. Đếm thành công bằng số lượng vật phẩm kết quả hoặc `GetPrescr_Item_Maximum` giảm sau lần chế. Ba lần liên tiếp không giảm thì dừng `CD_DUNG_KHONG_CHE_DUOC` (thiếu hoạt lực, sai vị trí...).
  4. Đủ số lượng: `CD_XONG`. Hết nguyên liệu: `CD_DUNG_HET_NL`. C# dùng `StopQuestBox` để bỏ tích.

## 3. Các lỗi còn lại (brief c)

| Mục review | Sửa |
|---|---|
| A3 Đánh theo Key | Lua dùng `KL3D_FindPlayer` (brief a). Key là nhân vật được đặt bằng menu chuột phải "Đặt làm Key nhóm" (lưu `group.key.<nhóm>=Tên`, mặc định trống). Không có Key thì không theo, log 1 lần. Bản thân là Key thì đánh bình thường. |
| A4 Tự thoát game | Chỉ thoát khi sau lần dừng này nhân vật **không còn module nào đang bật**. Thoát mềm (`CloseMainWindow`, chờ 10 s, rồi mới Kill). Hai menu "Tự thoát" và "Tự chạy lại 00:05" loại trừ nhau. Cờ chạy lại lưu vào `acc.Settings`. |
| A5 Đổi pet | Thành máy trạng thái: thu → chờ ≥ 3 s → xuất pet mới, thử tối đa 3 lần cách nhau 5 s. Thất bại thì xuất lại pet cũ và log. |
| B1 Trị liệu/sửa | `RepairAll` chỉ khi shop NPC đang mở (`IsNpcShopOpen`), cách nhau ≥ 60 s. Đi bằng `GAutoAdapter.MoveTo`. C#: không phụ thuộc `ModuleStatus` rỗng mà dùng `!cfg.AnyModuleOn`. |
| B2 Triệu tập | C# lưu đích triệu tập theo acc (map, x, y, hết hạn 3 phút). Mỗi nhịp gọi `MoveTo` cho tới ARRIVED, tạm dừng đánh quái. Chỉ gọi acc cùng nhóm. |
| B3 Gom | Chọn mục tiêu bằng `Player:TalkToNpc(sid)` như code cũ. Lọc Bỏ qua, ưu tiên danh sách Ưu tiên, chỉ lấy quái trong Tâm đánh và trong bán kính bãi, xếp theo khoảng cách. |
| B4 Scene 184 | Bỏ Mạn Đà = 184 (184 là Lôi đài theo SoDoMap). Mạn Đà để **chưa rõ scene**: SM/AT-AB phái Mạn Đà dừng với `KHONG_RO_MAP` cho tới khi Sandy xác minh. |
| B5 Core/Lua nhúng | Chỉ ưu tiên bản nhúng khi chạy từ `LinhNXAuto.exe` (đã giải nén payload). Chạy `bin\KL3DAuto.Gui.exe` thì dùng `bin\` và `lua\` như cũ. |
| B6 Sắp túi | Dùng `nowMs` thay `os.clock`. |
| C1 | Sửa `px, py` trong log TalkGiver. |
| C2 | `FindSM` chỉ nhận đúng các script SM trong bảng SECT. |
| C7 | Split View: số cửa sổ vượt lưới thì tự tăng số hàng. |
| C9 | Xoá ghi chú cũ "chưa làm vì chỉ chơi Tinh Túc". |

Không làm trong FIX-21 (cần Sandy quyết hoặc cần dữ liệu): C3 (mission 1060, vùng loại 3 phái mới), C5/C6 (chạy thật để xác nhận).

## 4. Quy tắc
- DLL trước: tìm người chơi và lò chế đi qua Core (RTTI, kiểm tra trước khi dùng, không khớp thì trả lý do).
- Lua 5.0.1, ô GUI mới thêm cuối nhóm cha, changelog mục FIX-21 trong `THAY_DOI_VA_SUA_LOI.md`.

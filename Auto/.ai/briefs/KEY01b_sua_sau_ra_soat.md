# Brief KEY-01b: sửa sau rà soát lần 1

Đọc `CLAUDE.md` và `.ai/briefs/KEY01_danh_theo_doi_truong.md`. Vẫn CHỈ sửa trong `.ai/key01/`:
`src/KL3DAuto.Core/dllmain.cpp`, `lua/kl3d_ui_helpers.lua`. Giữ BOM, CRLF, Lua 5.0.1. Không commit, không chạy/tắt Auto hay game.

1. **Đòn kế tiếp.** Hiện chỉ ra đòn một lần lúc đổi mục tiêu; đã chọn đúng con mà nhân vật đứng yên thì không đánh lại (nhất là khi không bật Skill, hoặc Key đánh lại cùng con sau khi nghỉ).
   - Core `KL3D_KeyTarget`: thêm trường thứ 15 ở CUỐI chuỗi = `*(int*)(me + OFF_MYSELF_ACTION)` (hành động của mình). Không đổi 14 trường cũ.
   - Lua: ở nhánh `sidMinhChon == st.sid`, nếu không `onlyPet`, trường 15 có giá trị và khác 7, và `Ready("key_atk", nowMs, 1500)` thì `Mark` rồi `pcall(SetMainTargetFromList, st.sid, true, true)`. Khi chọn mới thành công và đã gọi ra đòn thì cũng `Mark("key_atk", nowMs)`. Vẫn trả `TRAIN`.
2. **Lỗi tạm thời của Core không được biến thành tự đánh.** `KL3D_KeyTarget` trả `TAT` cả khi lỗi tạm (chưa có MySelf/DataPool/ObjMgr lúc chuyển map, SEH), Lua đang rơi về 1:1 và bật AutoHit đánh quái gần nhất.
   - Core: lỗi tạm trả trường đầu `TAM` (giá trị thứ hai là lý do); `TAT` chỉ dùng khi `g_keyInit != 1` hoặc OM không khớp M1.
   - Lua: `TAM` thì `KeyCallAutoHitOff`, giữ nguyên `st`, trả `KEY_CHO`, log kind `key_tam` 10 giây một lần.
3. **Tên trong log.** Tên Key đã là bảng mã game. Không đưa tên qua `ToGame`: chỉ `ToGame` phần chữ cố định rồi nối tên vào.
4. **`KHONG_KEY`**: log một lần "Đánh theo Key: chưa có tổ đội và nhóm chưa đặt Key, đánh như 1:1", chỉ log lại sau khi đã từng có Key. `LA_KEY` không log.
5. Ghi `.ai/briefs/KEY01b_bao_cao.md` ngắn gọn (file:dòng, điểm chưa chắc).

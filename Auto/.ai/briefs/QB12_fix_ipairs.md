# FIX GẤP QB-12: lỗi "mod_q_bang.lua:1938: attempt to call a number value"

Nguyên nhân: trong Lua 5.0.1, `ipairs(t, x)` khi có tham số thứ 2 thì chạy kiểu "bước" và trả về số.
`GetMobList()` (mod_q_bang.lua ~1104) trả 2 giá trị `mobs, true` / `ListNpcs(), false`, nên ở dòng 1938
`for _, n in ipairs(GetMobList()) do` thành `ipairs(list, false)` -> vòng for gọi số -> lỗi, nhân vật đứng yên.

Sửa TỐI THIỂU, chỉ file `lua/modules/mod_q_bang.lua`:
1. Hàm `GetMobList()`: chỉ trả 1 giá trị (bỏ `, true` và `, false`). Giá trị thứ 2 không chỗ nào dùng.
2. Dòng 1938 (`PbMobsNear`): đổi thành `local mobList = GetMobList()` rồi `for _, n in ipairs(mobList) do`.
Không sửa gì khác. Đọc lại file ngay trước khi lưu (luồng khác có thể đang sửa gauto_adapter.lua; KHÔNG đụng file đó).
Thêm 1 dòng vào cuối mục 45l trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: "- Sửa nóng: `ipairs(GetMobList())` gây lỗi Lua 5.0 (ipairs 2 tham số) -> GetMobList trả 1 giá trị.".
KHÔNG chạy lệnh terminal, chỉ đọc/sửa file. Không commit.

# BRIEF cho agy: Q12-02b, cho chạy ModQ12 khi chỉ tích Q3

Trong `lua/kl3d_auto_main.lua` dòng ~82, điều kiện gọi `ModQ12.Step` chỉ kiểm `Config.Q1 or Config.Q2`; thêm `or ModQ12.Config.Q3`.

Hiện tại:
```lua
    elseif ModQ12 and (ModQ12.Config.Q1 or ModQ12.Config.Q2) then
```
Cần thành:
```lua
    elseif ModQ12 and (ModQ12.Config.Q1 or ModQ12.Config.Q2 or ModQ12.Config.Q3) then
```

## Quy tắc
- Chỉ sửa đúng dòng đó. Không sửa dòng hay file nào khác trong `lua/kl3d_auto_main.lua`.
- Giữ Lua 5.0.1, rà cú pháp trước khi lưu (Auto tự nạp lại lua khi file đổi).
- Không chạy lệnh terminal, không build, không commit. Chỉ đọc, tìm và sửa file.

## Cuối cùng
Ghi thêm 1 dòng vào cuối `.ai/briefs/Q12_02_changelog.md`, trong mục `## BÁO CÁO AGY`, nói đã sửa dòng nào của `lua/kl3d_auto_main.lua`.

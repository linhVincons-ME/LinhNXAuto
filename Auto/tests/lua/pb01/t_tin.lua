-- C6: hang tin Ac Ba; dung viec nay khong mat state viec kia
local M = ModAcTacAcBa local g = KL3DUI.ToGame
PushDebugMessage = function() end KL3DUI.HookSysMsg()
M.Config.EnabledAcBa = true Goto(0, "Lạc Dương", 100, 100)
PushDebugMessage(g("Giang hồ tà đạo xuất hiện ở Thiếu Lâm")) PushDebugMessage(g("Giang hồ tà đạo xuất hiện ở Mộ Dung")) PushDebugMessage("xyz")
KL3DAuto.Step(W.now)
local n = M.State.abNews T("Giu 2 tin du co cau khac chen sau", n and table.getn(n) == 2, n and table.getn(n)) T("Tin moi nhat di truoc (435)", n and n[1].map == 435, n and n[1] and n[1].map) T("  dang di phai 435", M.State.abCurSect == 435, M.State.abCurSect)
M.Config.AbPhai = 521 KL3DAuto.Step(W.now + 400) T("O chon phai tren GUI thang", M.State.abCurSect == 521, M.State.abCurSect) M.Config.AbPhai = 0
Goto(83, "Mộ Dung Sơn Trang", 60, 60, 192) Main(5) T("Trong pho ban 435", M.State.instSect == 435, M.State.instSect) Goto(435, "Mộ Dung", 100, 100, 192) Main(3)
T("Xong luot: bo tin 435, sang 9", M.State.abNews and table.getn(M.State.abNews) == 1 and M.State.abNews[1].map == 9, M.State.abNews and table.getn(M.State.abNews))
W.now = W.now + 41 * 60000 Main(2) T("Tin qua 40 phut thi het", not M.State.abNews or table.getn(M.State.abNews) == 0)
for i = 1, 50 do PushDebugMessage("cau " .. i) end T("Hang toi da 30 cau", table.getn(KL3DUI._sysMsgs) == 30, table.getn(KL3DUI._sysMsgs))
print("TONG dat " .. OKN .. " hong " .. BADN)

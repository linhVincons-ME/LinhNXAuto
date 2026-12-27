-- bu gio khi pho ban chen 25 phut
local PH = 25 * 60000
local AT, SM, BT, QS, CP = ModAcTacAcBa, ModSuMon, ModTangBaoDo, ModQ12, ModCauPhuc
local realStep = {}
AT.Step = function() return "GIA_PB" end
for _, m in ipairs({ SM, BT, QS, CP }) do realStep[m] = m.Step m.Step = function() return "GIA_VIEC" end end
local function Chen(ms) -- viec chay 1 nhip, pho ban chen ms, tra luot
  Goto(0, "Lạc Dương", 100, 100) KL3DAuto.Step(W.now)
  AT.Config.EnabledAcTac = true W.now = W.now + 200 KL3DAuto.Step(W.now) local a = __KL3D_OUT
  W.now = W.now + ms KL3DAuto.Step(W.now) AT.Config.EnabledAcTac = false W.now = W.now + 200 KL3DAuto.Step(W.now) return a, __KL3D_OUT
end
-- Su Mon
SM.Config.Enabled = true local t0 = W.now
SM.State = { returnAt = t0 - 1000, acceptAt = t0 - 1000, fbOutWaitAt = t0 - 5000, wait15Until = t0 + 600000, wait15TryAt = t0 - 7, qState = { gatherLastIncAt = t0 - 60000, khoAt = t0 - 9000, vpNgoaiAt = t0 - 8000, gTarget = { progAt = t0 - 3000, moveAt = t0 - 3000, startAt = t0 - 3000, lastAt = t0 - 400 }, gPatrol = { at = t0 - 100 } } }
local a, b = Chen(PH) T("Pho ban chen roi tra luot", a == "GIA_PB" and b == "GIA_VIEC", tostring(a) .. " " .. tostring(b))
local s, q = SM.State, SM.State.qState local function gan(v, tuoi) return v and W.now - v >= tuoi and W.now - v <= tuoi + 800 end
T("SM thu thap: da dem 60 s, khong thanh 26 phut", gan(q.gatherLastIncAt, 60000), W.now - q.gatherLastIncAt)
T("SM kho/vung/cho ra/nhan/tra", gan(q.khoAt, 9000) and gan(q.vpNgoaiAt, 8000) and gan(s.fbOutWaitAt, 5000) and gan(s.acceptAt, 1000) and gan(s.returnAt, 1000))
T("SM diem dang nhat", gan(q.gTarget.moveAt, 3000) and gan(q.gTarget.lastAt, 400) and gan(q.gPatrol.at, 100))
T("SM khung 15 phut cua server: khong bu", s.wait15Until == t0 + 600000 and s.wait15TryAt == t0 - 7)
SM.State = { qState = { fbWaitDone = W.now - 2000, fbFromSc = 9, fbTries = 0 } } Chen(PH) q = SM.State.qState T("SM bi chen luc cho vao pho ban phai: bam lai, khong tinh lan", q.fbWaitDone == nil and q.fbFromSc == nil and q.fbTries == 0, tostring(q.fbWaitDone) .. " " .. tostring(q.fbFromSc))
SM.Config.Enabled = false
-- Tang Bao Do
BT.Config.Enabled = true t0 = W.now
BT.State.cmdUsedAt = t0 - 30000 BT.State.summonedAt = t0 - 20000 BT.State.abandonSince = t0 - 4000 BT.State.huyAt = t0 - 100000 BT.State.pendingAccept = { at = t0 - 900 } BT.State.dig = { usedAt = t0 - 7000 }
Chen(PH) s = BT.State T("BTD tim quai / huy / nhan / dao", gan(s.cmdUsedAt, 30000) and gan(s.summonedAt, 20000) and gan(s.abandonSince, 4000) and gan(s.pendingAccept.at, 900) and gan(s.dig.usedAt, 7000), W.now - s.cmdUsedAt)
T("BTD cho 960 s cua server: khong bu", s.huyAt == t0 - 100000) BT.Config.Enabled = false
-- Q12
QS.Config.Q1 = true t0 = W.now QS.State.pending = { q = "Q1", kind = "TRA", at = t0 - 1200 } QS.State.wait30pUntil = { Q1 = t0 + 200000 }
Chen(PH) s = QS.State T("Q12 cho tra", gan(s.pending.at, 1200)) T("Q12 cho 30 phut cua server: khong bu", s.wait30pUntil.Q1 == t0 + 200000) QS.Config.Q1 = false
-- Cau Phuc: chay Step that sau khi bi chen, khong duoc tinh hut
CP.Config.Enabled = true CP.State.phase = "CAU" CP.State.phaseAt = W.now - 10000 CP.State.used = true CP.State.rounds = 1 CP.State.miss = 2 Chen(PH)
T("CP thoi gian vong", gan(CP.State.phaseAt, 10000)) local r for i = 1, 400 do W.now = W.now + 200 r = realStep[CP](W.now) if r ~= "CP_TIM_QUA_CAU" then break end end
T("CP vong bi chen khong tinh hut", r == "CP_XONG_VONG" and CP.State.miss <= 2, tostring(r) .. " miss " .. tostring(CP.State.miss))
CP.State.phase = "CAU" CP.State.phaseAt = W.now CP.State.used = true CP.State.miss = 2 for i = 1, 400 do W.now = W.now + 200 r = realStep[CP](W.now) if r ~= "CP_TIM_QUA_CAU" then break end end
T("CP vong binh thuong van tinh hut", string.find(r, "KHONG_THAY_QUA_CAU", 1, true), r) CP.Config.Enabled = false
-- khong tich pho ban: khong bu gi
SM.Config.Enabled = true SM.State = { acceptAt = 5, qState = { khoAt = 7 } } for i = 1, 20 do W.now = W.now + 60000 KL3DAuto.Step(W.now) end T("Khong tich pho ban: khong dung dong ho", SM.State.acceptAt == 5 and SM.State.qState.khoAt == 7)
print("TONG dat " .. OKN .. " hong " .. BADN)

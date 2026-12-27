# -*- coding: utf-8 -*-
"""Kiểm thử đột biến: sửa sai có chủ ý từng dòng logic trong bản chép tạm, bộ test phải báo hỏng (đo chất lượng test)."""
import os
from concurrent.futures import ThreadPoolExecutor

CA = [
    ("nguong mau < thanh <=", "hpPct > 0 and hpPct < hpThresh", "hpPct > 0 and hpPct <= hpThresh"),
    ("hoi chieu >= thanh >", "(nowMs - last) >= cdMs", "(nowMs - last) > cdMs"),
    ("bo kiem tra chet khi an", 'if not Player or KL3DUI.IsDead() then __KL3D_OUT = "" return end', 'if not Player then __KL3D_OUT = "" return end'),
    ("dai ma thuoc sai", "{ 30001001, 30001999,", "{ 30001000, 30001999,"),
    ("nhat do: mo boc qua 2 lan", "not t or t.n < 2", "not t or t.n < 9"),
    ("loc do: vut ca do co san", "if ActionId(BagAction(i)) <= 0 then empty[i] = true end", "empty[i] = true"),
    ("loc do: dao dieu kien tru DS", "(mode == 2 and not RuleHit(nm, excRules))", "(mode == 2 and RuleHit(nm, excRules))"),
    ("huy: khong giu vu khi", "if not (keepWeapon and isWeapon) then", "if true then"),
    ("mo cua hang van an thuoc", "if KL3DUI.ItemWindowOpen() then", "if false then"),
    ("coi 0 la dang mo", "v == true or v == 1", "v"),
    ("cong cu bi coi la vu khi", "10102012", "10102999"),
    ("cuoi ngua van doi cach bam", "not KL3DUI.IsMounted() and", "true and"),
    ("ban khi shop dong", 'if not KL3DUI.NpcShopOpen() then __KL3D_OUT = "NOSHOP" return 0 end', ""),
    ("ban ca mon bao ve", "RuleHit(nameLower, rules) and not RuleHit(nameLower, protRules)", "RuleHit(nameLower, rules)"),
    ("nhat: bo qua mon bao ve", "            or RuleHit(nm, protRules)\n", "\n"),
    ("hoi sinh som", "elapsed >= (tonumber(releaseSec) or 20) * 1000", "elapsed >= (tonumber(releaseSec) or 20) * 900"),
    ("nhan loi moi nguoi la", 'if nm ~= "" and allow[nm] then', 'if nm ~= "" then'),
    ("ban kinh > thanh >=", "Dist(x, y, trainX, trainY) > radius then outside = true", "Dist(x, y, trainX, trainY) >= radius then outside = true"),
    ("uu tien nguoc thu tu", "bestPrioRank == nil or rk < bestPrioRank", "bestPrioRank == nil or rk > bestPrioRank"),
    ("danh xac chet", "if m.hp and m.hp == 0 then return true end", ""),
    ("cong nham diem", "elseif statIdx == 5 then e = pt", "elseif statIdx == 5 then d = pt"),
    ("xep tui khong cho 60 giay", "(nowMs - KL3DUI._lastPackUpAt) < 60000", "(nowMs - KL3DUI._lastPackUpAt) < 6000"),
]


def chay_het(host, dll, ui, L, tmp, chay):
    goc = open(ui, encoding="utf-8-sig").read()

    def mot(iv):
        i, (ten, a, b) = iv
        cu = goc
        if ten == "danh xac chet": cu = cu.replace("if m.flag and m.flag ~= 0 then return true end", "")
        if cu.count(a) < 1: return ten, None
        f = os.path.join(tmp, "db%d.lua" % i)
        open(f, "w", encoding="utf-8", newline="\n").write(cu.replace(a, b))
        rc, out, _ = chay([host, dll, "run", L("unit", "mock.lua"), f, L("unit", "boot.lua"), L("unit", "t_ui_helpers.lua")])
        return ten, "hong 0" not in out
    with ThreadPoolExecutor(8) as ex: kq = list(ex.map(mot, enumerate(CA)))
    chu = "\n".join(("DAT   test bat duoc: " if x else "HONG  khong thay doan ma: " if x is None else "HONG  test KHONG bat: ") + t for t, x in kq)
    d = sum(1 for _, x in kq if x)
    return ("DOT BIEN ui_helpers", "DAT" if d == len(kq) else "HONG", d, len(kq) - d, 0, 0.0, chu)

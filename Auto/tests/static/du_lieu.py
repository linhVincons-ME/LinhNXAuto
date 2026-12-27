# -*- coding: utf-8 -*-
"""So dữ liệu lua/gauto_specs_data.lua với nguồn chuẩn GAuto (TLBB.db, chỉ đọc).
Chạy: python -I tests/static/du_lieu.py [thư mục Auto] [TLBB.db]"""
import os, re, sqlite3, sys

ok = bad = kd = 0


def eq(ma, dung, tin=""):
    global ok, bad
    if dung: ok += 1; print("DAT   " + ma)
    else: bad += 1; print("HONG  %s: %s" % (ma, tin))


def biet(ma, dung, tin):
    global bad, kd
    if dung: bad += 1; print("HONG  %s: loi da biet nay da het, doi sang eq" % ma)
    else: kd += 1; print("DA_BIET %s: %s" % (ma, tin))


def khoi(s, ten):
    m = re.search(re.escape(ten) + r" = \{\n(.*?)\n\s*\}", s, re.S)
    if not m: return None
    rows = []
    for ln in m.group(1).split("\n"):
        d = {}
        for k, a, b in re.findall(r'(\w+) = (?:"((?:\\.|[^"\\])*)"|(-?[\w.]+))', ln): d[k] = b if b else a
        if d: rows.append(d)
    return rows


def main():
    root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    db = sys.argv[2] if len(sys.argv) > 2 else os.path.join(root, "..", "GAuto_Auto_Full", "TLBB.db")
    if not os.path.exists(db):
        print("BO_QUA khong co TLBB.db"); print("TONG dat 0 hong 0"); return 0
    c = sqlite3.connect("file:%s?mode=ro" % os.path.abspath(db).replace("\\", "/"), uri=True)
    s = open(root + "/lua/gauto_specs_data.lua", encoding="utf-8-sig").read()
    z = lambda v: "" if v is None else str(v).replace("\r", "").replace("\n", " ")
    so = lambda v: "0" if v is None or v == "" else str(v)

    def bang(ma, ten, cot, sql, doi):
        l = khoi(s, ten) or []
        a = sorted(tuple(d.get(k, "") or ("" if k in ("name", "menpai", "gatetype") else "0") for k in cot) for d in l)
        b = sorted(doi(r) for r in c.execute(sql))
        eq("%s %s = GAuto (%d dong)" % (ma, ten, len(b)), a == b, "Lua %d dong, GAuto %d dong, lech: %s" % (len(a), len(b), str((set(a) ^ set(b)))[:300]))

    bang("DL-01", "GAutoSpecs.AutoPaths", ("mapid", "gatetype", "gateposx", "gateposy", "tomapid", "tomapx", "tomapy", "npcmenuindex1"),
         "select mapid,gatetype,gateposx,gateposy,tomapid,tomapx,tomapy,npcmenuindex1 from auto_paths",
         lambda r: (so(r[0]), z(r[1])) + tuple(so(x) for x in r[2:7]) + (("nil",) if r[7] is None else (str(r[7]),)))
    bang("DL-02", "GAutoSpecs.RunFastTN", ("menpai", "skillId", "delay"), "select Menpai,SkillID,Delay from RunFastTN", lambda r: (z(r[0]), so(r[1]), so(r[2])))
    bang("DL-03", "GAutoSpecs.TrongTrot", ("name", "cap", "som", "muon"), "select Name,Cap,Som,Muon from TrongTrot", lambda r: (z(r[0]), so(r[1]), so(r[2]), so(r[3])))
    bang("DL-04", "GAutoSpecs.KhoangDuoc", ("map", "x", "y"), "select Map,posX,posY from KhoangDuoc", lambda r: tuple(so(x) for x in r))
    n = len(re.findall(r"map = \d+", s[s.index("GAutoSpecs.ATAB"):]))
    m = c.execute("select count(*) from ATAB").fetchone()[0]
    eq("DL-05 ATAB du so dong (%d)" % m, n == m, "Lua %d, GAuto %d" % (n, m))
    # thuốc: dải mã cứng trong AutoEat phải phủ hết bảng thuốc của GAuto
    ui = open(root + "/lua/kl3d_ui_helpers.lua", encoding="utf-8-sig").read()
    for ma, ten in (("DL-06", "HP"), ("DL-07", "MP")):
        d = [int(x) for x in re.search(ten + r"_KEYS, specs\.%sItems, \{([^}]*)\}" % ten, ui).group(1).split(",")]
        ids = [r[0] for r in c.execute("select ID from %sItem where ID is not null" % ten)]
        eq("%s dai ma thuoc %s phu het %d mon cua GAuto" % (ma, ten, len(ids)), all(any(d[i] <= x <= d[i + 1] for i in range(0, len(d), 2)) for x in ids), "co ma ngoai dai")
    biet("R11 bang thuoc HPItems/MPItems/Maps cua GAuto da duoc xuat sang Lua", all(("GAutoSpecs." + t) in s for t in ("HPItems", "MPItems", "Maps")), "file du lieu thieu 3 bang nen AutoEat phai do theo chu")
    # đồ thị map: tuyến trỏ tới map có thật
    # TN-27: Đường Môn = 495, Mạn Đà = 184 ở mọi bảng tự viết (gauto_specs_data là dữ liệu GAuto, không tính).
    sai = []
    for d, _, fs in os.walk(root + "/lua"):
        for f in fs:
            if not f.endswith(".lua") or f == "gauto_specs_data.lua": continue
            for i, ln in enumerate(open(os.path.join(d, f), encoding="utf-8-sig", errors="replace"), 1):
                if re.search(r"\b521\b", ln.split("--")[0]) and "KL_SECT[521] = nil" not in ln: sai.append("%s:%d" % (f, i))
    if re.search(r"\b521\b", open(root + "/src/KL3DAuto.Gui/MainForm.cs", encoding="utf-8-sig").read()): sai.append("MainForm.cs")
    eq("LUA-MAP-01 khong con map 521", not sai, ", ".join(sai))
    kq = open(root + "/lua/modules/kl_quest.lua", encoding="utf-8-sig").read()
    eq("LUA-MAP-02 bang phai: Duong Mon 495, Man Da 184", "[11] = 495, [12] = 184" in kq and re.search(r"map = 495, .*Đường Môn", kq) and re.search(r"map = 184, .*Mạn Đà", kq), "")
    eq("DL-08 toa do cong khong am", all(int(float(d["gateposx"])) >= 0 and int(float(d["gateposy"])) >= 0 for d in khoi(s, "GAutoSpecs.AutoPaths")), "")
    print("TONG dat %d hong %d da_biet %d" % (ok, bad, kd))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())

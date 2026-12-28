# -*- coding: utf-8 -*-
"""Kiểm tra tĩnh danh sách thời trang bin/fashion_list.txt (FIT-06).
Chạy: python -I tests/static/thoi_trang.py [thư mục Auto]"""
import os, re, sys

ok = bad = 0


def eq(ma, dung, tin=""):
    global ok, bad
    if dung:
        ok += 1
        print("DAT   " + ma)
    else:
        bad += 1
        print("HONG  %s: %s" % (ma, tin))


def main():
    root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    path = os.path.join(root, "bin", "fashion_list.txt")
    lines = None
    doc_loi = ""
    try:
        with open(path, "r", encoding="utf-8") as f:
            raw = f.read()
        lines = [ln.rstrip("\r\n") for ln in raw.splitlines() if ln.strip()]
        if not lines:
            doc_loi = "file rong"
    except Exception as e:
        doc_loi = str(e)
    eq("TT-01 doc duoc bin/fashion_list.txt bang UTF-8 (%d dong)" % (len(lines) if lines else 0), bool(lines) and not doc_loi, doc_loi)
    if not lines:
        print("TONG dat %d hong %d" % (ok, bad))
        return 1

    rows = [ln.split("|") for ln in lines]
    sai_cot = ["dong %d (%d cot)" % (i, len(r)) for i, r in enumerate(rows, 1) if len(r) not in (4, 5)]
    eq("TT-02 moi dong co 4 hoac 5 cot", not sai_cot, ", ".join(sai_cot[:10]))

    la_so_duong = lambda s: bool(re.fullmatch(r"[1-9]\d*", s))
    sai_so = ["dong %d (cot1=%r, cot3=%r)" % (i, r[0], r[2]) for i, r in enumerate(rows, 1) if len(r) >= 3 and not (la_so_duong(r[0]) and la_so_duong(r[2]))]
    eq("TT-03 cot 1 va cot 3 la so duong", not sai_so, ", ".join(sai_so[:10]))

    ten_rong = ["dong %d" % i for i, r in enumerate(rows, 1) if len(r) >= 2 and not r[1].strip()]
    eq("TT-04 ten thoi trang khong rong", not ten_rong, ", ".join(ten_rong[:10]))

    thay = set()
    trung = []
    for i, r in enumerate(rows, 1):
        ma = r[0]
        if ma in thay:
            trung.append("dong %d (%s)" % (i, ma))
        thay.add(ma)
    eq("TT-05 ma cot 1 khong trung", not trung, ", ".join(trung[:10]))

    sai_c5 = ["dong %d (%r)" % (i, r[4]) for i, r in enumerate(rows, 1) if len(r) == 5 and r[4] != "K3D"]
    eq("TT-06 cot 5 chi la K3D", not sai_c5, ", ".join(sai_c5[:10]))

    dau_k3d = len(rows[0]) >= 5 and rows[0][4] == "K3D"
    eq("TT-07 dong dau khong phai K3D", not dau_k3d, lines[0])

    vis_set = {int(r[2]) for r in rows if len(r) >= 3 and la_so_duong(r[2])}
    can_vis = (522, 523, 552, 564, 565, 566)
    thieu_vis = [str(v) for v in can_vis if v not in vis_set]
    eq("TT-08 du 6 visual chua mo (522, 523, 552, 564, 565, 566)", not thieu_vis, "thieu: " + ", ".join(thieu_vis))

    print("TONG dat %d hong %d" % (ok, bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())

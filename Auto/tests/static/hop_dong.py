# -*- coding: utf-8 -*-
"""Hợp đồng GUI <-> Lua: tên hàm, khoá cấu hình, mã trạng thái hai bên phải khớp nhau.
Chạy: python -I tests/static/hop_dong.py [thư mục Auto]"""
import glob, os, re, sys

BANG = r"(KL3DUI|GAutoAdapter|KLQuest|KL3DAuto|KL3DLogin|KLMapGraph|Mod[A-Z]\w+)"
ok = bad = 0


def eq(ma, hong):
    global ok, bad
    if hong:
        bad += 1
        print("HONG  %s: %s" % (ma, "; ".join(sorted(hong)[:12])))
    else:
        ok += 1
        print("DAT   " + ma)


def main():
    root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    doc = lambda p: open(p, encoding="utf-8-sig", errors="replace").read()
    lua = {os.path.basename(p): re.sub(r"--[^\n]*", "", doc(p)) for p in glob.glob(root + "/lua/**/*.lua", recursive=True)}
    cs = "\n".join(re.sub(r"(?m)^\s*//.*$", "", doc(p)) for p in glob.glob(root + "/src/KL3DAuto.Gui/*.cs"))
    chuoi = re.findall(r'@"((?:[^"]|"")*)"|"((?:\\.|[^"\\\n])*)"', cs)
    chuoi = [a or b for a, b in chuoi]
    all_lua = "\n".join(lua.values())
    thieu = set()
    n = 0
    for s in chuoi:
        for b, f in re.findall(r"\b" + BANG + r"\.([A-Za-z_]\w*)", s):
            if f in ("lua", "ini", "accounts", "Go", "Core", "Gui"): continue   # tên file
            n += 1
            if not re.search(r"\b%s\.%s\b|function\s+%s\.%s\b" % (b, f, b, f), all_lua) and not re.search(r"\b%s\s*=" % f, all_lua):
                thieu.add(b + "." + f)
    eq("HD-01 ham/bang Lua ma GUI goi deu ton tai (%d cho)" % n, thieu)
    # khoá cấu hình: "if ModX then local c = ModX.Config; c.A = ...; c.B = ..."
    khoi = re.split(r"if (Mod\w+) then local c = \1\.Config;", re.sub(r'"\s*\+[^"]*?\+?\s*"', "?", cs))
    la, dem = set(), 0
    for i in range(1, len(khoi), 2):
        src = [t for t in lua.values() if re.search(r"(?m)^%s\s*=" % khoi[i], t)]
        than = khoi[i + 1].split(" end")[0]
        for k in re.findall(r"\bc\.(\w+) =", than):
            dem += 1
            if not src or not re.search(r"\b%s\b" % k, "\n".join(src)): la.add(khoi[i] + "." + k)
    eq("HD-02 khoa cau hinh GUI ghi deu co module doc (%d khoa)" % dem, la)
    # mã *_DUNG* phát ra từ Lua phải có nhánh StartsWith trong GUI
    nhan = re.findall(r'StartsWith\("([A-Z0-9_]+)"', cs)
    TRONG_NUOC = {"KT_DUNG_YEN", "PHU_DUNG", "TIM_DUNG_CU", "TUAN_LA_DUNG_LENH", "TUAN_LA_DUNG_LENH_LAI", "XAY_DUNG_BANG_KHONG_CO_CONG_TRINH"}  # tên pha, khoá nội bộ
    phat = set(re.findall(r'"([A-Z][A-Z0-9]*_(?:[A-Z]+_)?DUNG[A-Z0-9_]*)', all_lua))
    eq("HD-03 ma dung *_DUNG* tu Lua deu duoc GUI xu ly (%d ma)" % len(phat), {p for p in phat - TRONG_NUOC if not any(p.startswith(x) for x in nhan) and p not in cs})
    wl = re.search(r"IdleWhitelistPrefixes =\s*\{(.*?)\};", cs, re.S).group(1)
    wl = re.findall(r'(?m)^\s*"([A-Z0-9_]+)"', wl)
    eq("HD-04 trang thai cho phep dung im con ton tai trong Lua (%d)" % len(wl), {w for w in wl if '"' + w not in all_lua})
    nap = re.search(r"private bool EnsureAutoLuaLoaded.*?string\[\] files =\s*\{(.*?)\};", doc(root + "/src/KL3DAuto.Gui/MainForm.cs"), re.S).group(1)
    nap = {x.replace("\\", "/").split("/")[-1] for x in re.findall(r'"([\w\\]+\.lua)"', nap)}
    eq("HD-05 moi file Lua deu duoc nap", set(lua) - nap - {"kl3d_ui_helpers.lua", "kl3d_glogin.lua"} | (nap - set(lua)))
    core = doc(root + "/src/KL3DAuto.Core/dllmain.cpp")
    dk = set(re.findall(r'RegisterOne\(L, "(\w+)"', core))
    eq("HD-06 ham KL3D_* Lua goi deu co trong Core (%d ham)" % len(dk), set(re.findall(r"\bKL3D_[A-Z]\w+", all_lua)) - dk)
    print("TONG dat %d hong %d" % (ok, bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())

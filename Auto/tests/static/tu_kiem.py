# -*- coding: utf-8 -*-
"""Tự kiểm lua_lint: cấy từng lỗi vào bản chép tạm, lint phải bắt được. Chạy: python -I tests/static/tu_kiem.py"""
import os, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
CAY = [
    ("dung # cua Lua 5.1", "\nfunction KL3DUI.ThuA(t) return #t end\n", "L50"),
    ("dung % cua Lua 5.1", "\nfunction KL3DUI.ThuA(t) return t % 2 end\n", "L50"),
    ("thieu end", "\nfunction KL3DUI.ThuA(t) if t then return 1\n", "CUPHAP"),
    ("goi ham khong ton tai", "\nfunction KL3DUI.ThuA() KL3DUI.KhongCoHamNay() end\n", "THIEU"),
    ("goi local truoc khi khai bao", "\nfunction KL3DUI.ThuA() ThuB9() end\nlocal function ThuB9() end\n", "THUTU"),
    ("khai bao trung ham", "\nfunction KL3DUI.AutoEat() end\n", "TRUNG"),
    ("bien cuc bo thua", "\nfunction KL3DUI.AutoEat2() local thua9 = 1 end\n", "BIEN-CB"),
    ("ham khong ai goi", "\nfunction KL3DUI.KhongAiGoi9() end\n", "KhongAiGoi9"),
    ("goi ham Core khong dang ky", "\nfunction KL3DUI.ThuA() KL3D_KhongCo9() end\n", "KL3D_KhongCo9"),
]


def lint(root):
    r = subprocess.run([sys.executable, "-I", os.path.join(HERE, "lua_lint.py"), root], capture_output=True)
    return r.returncode, r.stdout.decode("utf-8", "replace")


def thu(ca):
    ten, ma, can = ca
    with tempfile.TemporaryDirectory() as d:
        for p in ("lua", "src"): shutil.copytree(os.path.join(ROOT, p), os.path.join(d, p), ignore=shutil.ignore_patterns("bin", "obj"))
        os.makedirs(os.path.join(d, "tests", "static"))
        keep = os.path.join(HERE, "giu_lai.txt")
        if os.path.exists(keep): shutil.copy(keep, os.path.join(d, "tests", "static"))
        with open(os.path.join(d, "lua", "kl3d_ui_helpers.lua"), "a", encoding="utf-8", newline="\n") as f: f.write(ma)
        return ten, can, lint(d)


def main():
    ok = bad = 0
    nen = set(lint(ROOT)[1].split("\n"))
    with ThreadPoolExecutor(4) as ex:
        for ten, can, (rc, out) in ex.map(thu, CAY):
            if rc == 1 and can in "\n".join(set(out.split("\n")) - nen): ok += 1; print("DAT   lint bat: " + ten)
            else: bad += 1; print("HONG  lint KHONG bat: " + ten)
    print("TONG dat %d hong %d" % (ok, bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())

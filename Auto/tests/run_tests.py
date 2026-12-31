# -*- coding: utf-8 -*-
"""Chạy toàn bộ test của Auto. Không mở game, không đụng game đang chạy, chỉ ghi trong thư mục tạm.
  python -I tests/run_tests.py [--game <thư mục KiemLong3D>] [--lua <thư mục lua>] [--phu] [--dot-bien] [--ra <thư mục báo cáo>]
Thư mục game lấy theo: --game, biến KL_GAME_DIR, ô "Thư mục Kiếm Long" trong bin/KL3DAuto.ini.
Thiếu game hoặc trình biên dịch C++ thì bộ tương ứng ghi BO_QUA và kết quả chung là CHƯA ĐỦ (mã thoát 2)."""
import argparse, glob, os, re, shutil, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from xml.sax.saxutils import quoteattr

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CSC = os.path.expandvars(r"%SystemRoot%\Microsoft.NET\Framework\v4.0.30319\csc.exe")
THUA_CS = "168,169,219,414,649"   # biến/trường C# không dùng = lỗi


def chay(cmd, cwd=None, env=None, timeout=180):
    t = time.time()
    try:
        r = subprocess.run(cmd, cwd=cwd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
        return r.returncode, r.stdout.decode("utf-8", "replace").replace("\r", ""), time.time() - t
    except subprocess.TimeoutExpired:
        return -1, "QUA THOI GIAN", time.time() - t


def tim_game(a):
    ds = [a, os.environ.get("KL_GAME_DIR")]
    ini = os.path.join(ROOT, "bin", "KL3DAuto.ini")
    if os.path.exists(ini):
        m = re.search(r"(?m)^g\.txtGameDir=(.+)$", open(ini, encoding="utf-8-sig", errors="replace").read())
        if m: ds.append(m.group(1).strip().replace("\\\\", "\\"))
    for d in ds:
        if d and os.path.exists(os.path.join(d, "BinRelease", "LuaPlus.dll")): return d
    return None


def tim_vcvars():
    for r in (os.environ.get("ProgramFiles", ""), os.environ.get("ProgramFiles(x86)", "")):
        for f in sorted(glob.glob(r + r"\Microsoft Visual Studio\*\*\VC\Auxiliary\Build\vcvars32.bat"), reverse=True): return f
    return None


def thu_tu_nap(lua):
    """Danh sách file theo đúng thứ tự GUI nạp vào game."""
    s = open(os.path.join(ROOT, "src", "KL3DAuto.Gui", "MainForm.cs"), encoding="utf-8-sig").read()
    k = re.search(r"private bool EnsureAutoLuaLoaded.*?string\[\] files =\s*\{(.*?)\};", s, re.S).group(1)
    return [os.path.join(lua, "kl3d_ui_helpers.lua")] + [os.path.join(lua, f) for f in re.findall(r'"([\w\\]+\.lua)"', k)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--game"); ap.add_argument("--lua", default=os.path.join(ROOT, "lua")); ap.add_argument("--ra")
    ap.add_argument("--phu", action="store_true"); ap.add_argument("--dot-bien", action="store_true")
    ap.add_argument("--ghi-vang", action="store_true", help="ghi lại file mẫu tests/lua/pb01/vang_khongdoi.txt")
    a = ap.parse_args()
    lua, game = os.path.abspath(a.lua), tim_game(a.game)
    tmp = tempfile.mkdtemp(prefix="kl3d_test_")
    L = lambda *p: os.path.join(HERE, "lua", *p)
    T = lambda *p: os.path.join(tmp, *p)
    kq = []   # (bộ, trạng thái, đạt, hỏng, đã biết, giây, chữ)
    t0 = time.time()

    def cham(ten, rc, out, giay, it_nhat, rc_ok=True):
        m = re.findall(r"TONG dat (\d+) hong (\d+)(?: da_biet (\d+))?", out)
        d, h, k = (int(m[-1][0]), int(m[-1][1]), int(m[-1][2] or 0)) if m else (0, 0, 0)
        ly = []
        if not m: ly.append("khong co dong TONG")
        if h: ly.append("%d hong" % h)
        if d < it_nhat: ly.append("chi chay %d phep thu, can it nhat %d" % (d, it_nhat))
        if "LOI_NAP" in out: ly.append("co file khong nap duoc")
        if rc_ok and rc != 0: ly.append("ma thoat %d" % rc)
        return (ten, "HONG: " + ", ".join(ly) if ly else "DAT", d, h, k, giay, out)

    try:
        # ---- Biên dịch (song song) ----
        src = [os.path.join(ROOT, "src", "KL3DAuto.Gui", "*.cs"), os.path.join(ROOT, "src", "KL3DAuto.Bridge", "KL3DMemory.cs")]
        ref = ["-r:System.%s.dll" % x for x in ("Drawing", "Windows.Forms", "Management", "Security", "IO.Compression")]
        vc = tim_vcvars()
        with open(T("core.bat"), "w", encoding="mbcs") as f:
            f.write('@echo off\ncall "%s" >nul 2>nul\ncd /d "%s"\n' % (vc, tmp))
            f.write('cl /nologo /utf-8 /W3 /O2 /MT "%s" /Fe:core_sig.exe /Fo:core_sig.obj /link user32.lib /BASE:0x20000000 /DYNAMICBASE:NO || exit /b 1\n' % os.path.join(HERE, "core", "core_sig_test.cpp"))
            f.write('cl /nologo /utf-8 /W3 /O2 /MT "%s" /Fe:hotkey.exe /Fo:hotkey.obj /link user32.lib || exit /b 1\n' % os.path.join(HERE, "core", "hotkey_test.cpp"))
            f.write('cl /nologo /W3 /WX /O2 /LD /MT "%s" user32.lib /Fe:core.dll /Fo:core.obj\n' % os.path.join(ROOT, "src", "KL3DAuto.Core", "dllmain.cpp"))
        bd = {
            "host": [CSC, "-nologo", "-warnaserror", "-platform:x86", "-out:" + T("LuaHost.exe"), L("host", "LuaHost.cs")],
            "gui": [CSC, "-nologo", "-warnaserror:" + THUA_CS, "-platform:x86", "-main:KiemThu.GuiTests", "-out:" + T("GuiTests.exe")] + ref + src + [os.path.join(HERE, "gui", "GuiTests.cs")],
            "bridge": [CSC, "-nologo", "-warnaserror:" + THUA_CS, "-platform:x86", "-out:" + T("Bridge.exe"), src[1], os.path.join(ROOT, "src", "KL3DAuto.Bridge", "Program.cs")],
        }
        if vc: bd["core"] = ["cmd.exe", "/c", T("core.bat")]
        with ThreadPoolExecutor(4) as ex:
            rb = dict(zip(bd, ex.map(chay, bd.values())))
        for k, (rc, out, s) in rb.items(): kq.append(("BUILD " + k, "DAT" if rc == 0 else "HONG: bien dich", int(rc == 0), int(rc != 0), 0, s, out))
        if not vc: kq.append(("BUILD core", "BO_QUA: khong co Visual C++", 0, 0, 0, 0, ""))

        # ---- Danh sách bộ test ----
        nap = thu_tu_nap(lua)
        dll = os.path.join(game, "BinRelease") if game else None
        ui = nap[0]
        viec = []

        def them_lua(ten, files, it_nhat, rc_ok=True, lc=None): viec.append((ten, [T("LuaHost.exe"), dll, "run"] + files, it_nhat, rc_ok, lc))
        py = lambda f, *x: [sys.executable, "-I", os.path.join(HERE, "static", f)] + list(x)
        viec.append(("STATIC hop dong GUI-Lua", py("hop_dong.py", ROOT), 6, True, None))
        viec.append(("STATIC du lieu = GAuto", py("du_lieu.py", ROOT), 10, True, None))
        viec.append(("STATIC danh sach thoi trang", py("thoi_trang.py", ROOT), 8, True, None))
        viec.append(("STATIC tu kiem lint", py("tu_kiem.py"), 9, True, None))
        if rb["gui"][0] == 0:
            r = chay([T("GuiTests.exe"), T("gui"), lua] + ([game] if game else []))
            kq.append(cham("CSHARP don vi", *r, it_nhat=218))
        if vc and rb["core"][0] == 0:
            viec.append(("CORE phim tat HK-01", [T("hotkey.exe")], 17, True, None))
        if game and rb["host"][0] == 0:
            with open(T("ds.txt"), "w") as f: f.write("\n".join(nap + [os.path.join(lua, "kl3d_glogin.lua")]))
            r = chay([T("LuaHost.exe"), dll, "check", "@" + T("ds.txt")])
            kq.append(("LUA bien dich bang LuaPlus cua game", "DAT" if r[0] == 0 else "HONG", len(nap) + 1 - r[0], r[0], 0, r[2], r[1]))
            them_lua("LUA don vi ui_helpers", [L("unit", "mock.lua"), ui, L("unit", "boot.lua"), L("unit", "t_ui_helpers.lua")], 209)
            with open(T("item03_pre.lua"), "w") as f:
                f.write("KL3DUI = { _useMethod = 4, _useConfirmed = true, _useFails = 2, _cachedBtn = { _old = true }, _cachedBtnName = 'Packet_Env.Packet_Space_Line1_Row1_button' }\n")
            them_lua("LUA kieu bam vat pham ITEM-03", [T("item03_pre.lua"), ui, L("unit", "t_item03.lua")], 61)
            them_lua("LUA thoi trang FIT-06", [L("unit", "mock.lua"), ui, L("unit", "boot.lua"), L("unit", "t_thoi_trang.lua")], 33)
            them_lua("LUA Thuong nhan", [L("unit", "mock.lua"), ui, L("unit", "boot.lua"), os.path.join(lua, "gauto_adapter.lua"), os.path.join(lua, "modules", "mod_thuong_nhan.lua"), L("unit", "t_thuong_nhan.lua")], 21)
            nen = [L("unit", "mock.lua"), ui, L("unit", "boot.lua"), os.path.join(lua, "gauto_specs_data.lua"), os.path.join(lua, "gauto_adapter.lua")]
            them_lua("LUA hai duoc, khai khoang", nen + [os.path.join(lua, "modules", "mod_ky_nang_song.lua"), L("unit", "t_ky_nang_song.lua")], 15)
            them_lua("LUA di vong tuong Nhan Nam", nen + [os.path.join(lua, "modules", "mod_ky_nang_song.lua"), L("unit", "t_nhan_nam.lua")], 7)
            them_lua("LUA trong trot TT-01", nen + [os.path.join(lua, "modules", "mod_ky_nang_song.lua"), L("unit", "t_trong_trot.lua")], 124)
            them_lua("LUA Su Mon EventSend", nen + [os.path.join(lua, "modules", "kl_quest.lua"), os.path.join(lua, "modules", "mod_su_mon.lua"), L("unit", "t_su_mon_evt.lua")], 20)
            them_lua("LUA Su Mon KEEP-01", nen + [os.path.join(lua, "modules", "kl_quest.lua"), os.path.join(lua, "modules", "mod_su_mon.lua"), L("unit", "t_keep01_sm.lua")], 81)
            them_lua("LUA cong KEEP-01", nen + [L("unit", "t_keep01_cong.lua")], 7)
            them_lua("LUA TN-28 thanh bang sap", nen + [os.path.join(lua, "modules", "mod_thuong_nhan.lua"), L("unit", "t_tn28.lua")], 36)
            them_lua("LUA logic 01", nen + [os.path.join(lua, "modules", "kl_quest.lua"), os.path.join(lua, "modules", "mod_q12_to_chau.lua"), L("unit", "t_logic01.lua")], 49)
            them_lua("LUA ve thanh", nen + [os.path.join(lua, "modules", "mod_ve_thanh.lua"), L("unit", "t_ve_thanh.lua")], 30)
            them_lua("LUA buff Nga My", nen + [os.path.join(lua, "kl3d_auto_main.lua"), os.path.join(lua, "modules", "mod_ve_thanh.lua"), L("unit", "t_buff_nm.lua")], 45)
            them_lua("LUA buff tu dong BUFF-01", nen + [L("unit", "d_mo_ta_chieu.lua"), L("unit", "t_buff01.lua")], 135)
            them_lua("LUA danh theo Key", [ui, L("key01", "t_key.lua")], 72)
            mb = [L("pb01", "mock.lua")] + nap + [L("pb01", "boot.lua")]
            it = {"t_bugio": 14, "t_chinhtuyen": 7, "t_keep01_loi": 23, "t_keep01_qb": 27, "t_logic02": 22, "t_nhan": 16, "t_nhan13": 16, "t_qb20": 15, "t_qb21": 12, "t_qb22": 35, "t_qb23": 9, "t_seq01": 32, "t_tin": 8, "t_trong": 16, "t_tuccau": 7, "t_tuchoi": 15, "t_uutien": 52}
            for t, n in it.items(): them_lua("LUA pho ban " + t, mb + [L("pb01", t + ".lua")], n)
            for c in ("false", "true"):
                with open(T("cancel_%s.lua" % c), "w") as f: f.write("CANCEL=%s\n" % c)
                q = lambda *p: os.path.join(lua, *p)
                q3f = [L("q301", "pre.lua"), T("cancel_%s.lua" % c), ui, q("gauto_adapter.lua"), q("modules", "kl_quest.lua"), q("modules", "mod_q12_to_chau.lua"), L("q301", "mock.lua"), L("q301", "cases.lua")]
                them_lua("LUA Q3 To Chau (huy=%s, 1252)" % c, q3f, 25, lc="")
                them_lua("LUA Q3 To Chau (huy=%s, C)" % c, q3f, 25, lc="C")
            for k, ten in ((1, "binh thuong"), (2, "Core cu"), (3, "API loi")):
                with open(T("khoi%d.lua" % k), "w") as f: f.write("KHOI=%d\n" % k)
                them_lua("LUA khoi 20 module, " + ten, mb + [T("khoi%d.lua" % k), L("smoke", "t_khoi.lua")], 20)
            for c in ("bat", "tat"):
                f = T("gui", "cfg_%s.lua" % c)
                if os.path.exists(f):
                    with open(T("co_%s.lua" % c), "w") as h: h.write("CFG_BAT = %s\n" % ("true" if c == "bat" else "false"))
                    them_lua("GUI->LUA cau hinh %s" % c, mb + [f, T("co_%s.lua" % c), L("unit", "t_cau_hinh.lua")], 4)
            viec.append(("LUA vang", [T("LuaHost.exe"), dll, "run"] + mb + [L("pb01", "t_khongdoi.lua")], -1, True, None))
            if vc and rb["core"][0] == 0: viec.append(("CORE mau do tren KL3DClient.exe", [T("core_sig.exe"), os.path.join(dll, "KL3DClient.exe")], 22, True, None))
        else:
            kq.append(("LUA + CORE", "BO_QUA: khong thay thu muc game (--game)", 0, 0, 0, 0, ""))

        def lam(iv):
            i, (ten, cmd, n, ok, lc) = iv
            env = dict(os.environ)
            if lc is not None:
                if lc == "": env.pop("KL_LOCALE", None)
                else: env["KL_LOCALE"] = lc
            if a.phu and cmd[0].endswith("LuaHost.exe"): env["LUA_PHU"] = T("phu%d.txt" % i)
            return chay(cmd, env=env)
        with ThreadPoolExecutor(min(8, os.cpu_count() or 4)) as ex:
            for (ten, cmd, n, ok, _), r in zip(viec, ex.map(lam, list(enumerate(viec)))):
                if n >= 0: kq.append(cham(ten, *r, it_nhat=n, rc_ok=ok)); continue
                f = L("pb01", "vang_khongdoi.txt")
                if a.ghi_vang: open(f, "w", encoding="utf-8", newline="\n").write(r[1])
                cu = open(f, encoding="utf-8").read() if os.path.exists(f) else None
                giong = r[0] == 0 and r[1] == cu
                kq.append(("LUA vet hanh vi (so voi file mau)", "DAT" if giong else "HONG: khac vang_khongdoi.txt", int(giong), int(not giong), 0, r[2], r[1]))
        r = chay(py("lua_lint.py", ROOT))
        kq.append(("STATIC lint + ma thua Lua", "DAT" if r[0] == 0 else "HONG: " + r[1].split("\n")[0], int(r[0] == 0), int(r[0] != 0), 0, r[2], r[1]))

        if a.phu:
            tren = {}
            for f in glob.glob(T("phu*.txt")):
                for ln in open(f, errors="replace"):
                    p = ln.strip().lstrip("@").rsplit(":", 1)
                    if len(p) == 2: tren.setdefault(p[0], set()).add(int(p[1]))
            print("\nDO PHU DONG LENH (gan dung: dong co ma, tru dong chi co end/else/dau ngoac)")
            tc = tr = 0
            for f in nap[0:1] + nap[3:]:
                dong = {i for i, x in enumerate(open(f, encoding="utf-8-sig"), 1) if re.sub(r"--.*", "", x).strip() and not re.fullmatch(r"[\s(){},;]*(end|else|local|\}|\))?[\s(){},;]*", re.sub(r"--.*", "", x))}
                co = len(dong & tren.get(os.path.basename(f), set())); tc += co; tr += len(dong)
                print("  %5.1f%%  %5d/%5d  %s" % (100.0 * co / max(1, len(dong)), co, len(dong), os.path.basename(f)))
            print("  %5.1f%%  TONG" % (100.0 * tc / max(1, tr)))
        if a.dot_bien and game:
            sys.path.insert(0, HERE)
            sys.dont_write_bytecode = True
            import dot_bien
            kq.append(dot_bien.chay_het(T("LuaHost.exe"), dll, ui, L, tmp, chay))

        print("\n%-42s %6s %6s %8s %6s  %s" % ("BO TEST", "DAT", "HONG", "DA_BIET", "GIAY", "KET QUA"))
        for ten, tt, d, h, k, s, out in kq:
            print("%-42s %6d %6d %8d %6.1f  %s" % (ten, d, h, k, s, tt))
            if tt.startswith("HONG"):
                for ln in [x for x in out.split("\n") if re.match(r"(HONG|LOI|THUA|.*error)", x)][:60]: print("      " + ln)
        for ten, tt, d, h, k, s, out in kq:
            for ln in out.split("\n"):
                if ln.startswith("DA_BIET"): print("  " + ln)
        hong = [x for x in kq if x[1].startswith("HONG")]; bo = [x for x in kq if x[1].startswith("BO_QUA")]
        print("\nTONG: %d bo, %d phep thu dat, %d hong, %d loi da biet, %.0f giay -> %s" % (len(kq), sum(x[2] for x in kq), sum(x[3] for x in kq), sum(x[4] for x in kq), time.time() - t0, "HONG" if hong else "CHUA DU (co bo bi bo qua)" if bo else "DAT"))
        if a.ra:
            os.makedirs(a.ra, exist_ok=True)
            with open(os.path.join(a.ra, "junit.xml"), "w", encoding="utf-8") as f:
                f.write('<?xml version="1.0" encoding="UTF-8"?>\n<testsuites>\n')
                for ten, tt, d, h, k, s, out in kq:
                    f.write('<testsuite name=%s tests="%d" failures="%d" skipped="%d" time="%.1f">' % (quoteattr(ten), max(1, d + h + k), max(h, int(tt.startswith("HONG"))), k, s))
                    f.write('<testcase name=%s>%s</testcase></testsuite>\n' % (quoteattr(ten), "<failure message=%s/>" % quoteattr(tt) if tt.startswith("HONG") else ""))
                f.write("</testsuites>\n")
            with open(os.path.join(a.ra, "danh_sach_testcase.md"), "w", encoding="utf-8", newline="\n") as f:
                f.write("# Danh sách testcase KT-01 và kết quả lần chạy gần nhất\n\nFile này do `tests/run_tests.py --ra` sinh ra, không sửa tay. Kết quả: DAT = đúng như mong đợi, DA_BIET = lỗi thật của Auto đã ghi trong REVIEW KT-01, HONG = sai.\n")
                for ten, tt, d, h, k, s, out in kq:
                    f.write("\n## %s: %s (đạt %d, hỏng %d, đã biết %d)\n\n" % (ten, tt.split(":")[0], d, h, k))
                    rows = [m.groups() for m in (re.match(r"(DAT|HONG|DA_BIET)\s+(.*)", x) for x in out.split("\n")) if m]
                    if rows: f.write("| # | Testcase | Kết quả |\n|---|---|---|\n")
                    for i, (r, t) in enumerate(rows, 1): f.write("| %d | %s | %s |\n" % (i, t.split(" | SC=")[0].replace("|", "/").strip(), r))
        return 1 if hong else 2 if bo else 0
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.exit(main())
